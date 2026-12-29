extends Node
## Audio di gioco: passi, radio, colpi, carte, ambiente. Le armi stanno in armi.gd, gli operatori che parlano in voci.gd.
## Campioni CC0/CC-BY in res://audio/effetti/ (crediti: docs/CREDITI-AUDIO.md).
## Bus "Effetti" separato da "Musica", pool limitato per grafica integrata,
## file mancanti tollerati senza crash. Tasto M: effetti muti/riattivati.
const DIR := "res://audio/effetti/"
var CFG := "user://opzioni.cfg" ## sovrascrivibile nei test
const POOL := 12
var volume := 0.75 ## 0..1, dal menu opzioni
var muto := false
var _streams: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _ambiente := AudioStreamPlayer.new()
var _pioggia := AudioStreamPlayer.new()
var _neon := AudioStreamPlayer.new()
var _ambiente_attivo := false
var _prossimo_evento := 25.0
var _pioggia_db := -14.0
var _ultimo_hover := -1.0
var _duck_tween: Tween
var mappa := "magazzino" ## magazzino | citta | tavola: ambiente, passi e spari coerenti
var _ambiente_db := -10.0
var bossoli_veri := false ## li fa suonare SuoniMateriali, quando toccano terra
## Pacchetto A audio cinema (Nicholas, 26/12/2026): i nomi vecchi suonano i
## campioni nuovi (UI radio militare, impatti corpo, caduta) senza toccare
## chi li chiama. Derivati CC0 gia creditati, attacchi misurati <=6 ms.
const ALIAS_CINEMA := {"vittoria": "ui_radio_vittoria", "sconfitta": "ui_radio_sconfitta",
	"fine_turno": "ui_radio_conferma", "selezione": "ui_radio_click", "caduta": "caduta_corpo"}
var _passi_contati := 0
var _ultimo_suonato_armi := ""
var _musica_db_base := 0.0
var _sidechain_tween: Tween
var armi := SuoniArmi.new()
var voci := VociOperatori.new()
var narratore := Narratore.new()

func _ready() -> void:
	if AudioServer.get_bus_index("Effetti") < 0:
		AudioServer.add_bus()
		var i := AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, "Effetti")
		AudioServer.set_bus_send(i, "Master")
	var cfg := ConfigFile.new()
	if cfg.load(CFG) == OK:
		volume = clampf(float(cfg.get_value("audio", "volume_effetti", 0.75)), 0.0, 1.0)
		muto = bool(cfg.get_value("audio", "effetti_muti", false))
		voci.scegli(str(cfg.get_value("audio", "voci", "it")))
	## raffica, eco e scoppi insieme passano il massimo: qui si fermano senza gracchiare
	var effetti := AudioServer.get_bus_index("Effetti")
	if AudioServer.get_bus_effect_count(effetti) == 0:
		var tetto := AudioEffectHardLimiter.new()
		tetto.ceiling_db = -0.5
		AudioServer.add_bus_effect(effetti, tetto)
	for k in POOL:
		var p := AudioStreamPlayer.new()
		p.bus = "Effetti"
		add_child(p)
		_players.append(p)
	for q in [_ambiente, _pioggia, _neon]:
		q.bus = "Effetti"
		add_child(q)
	add_child(armi)
	add_child(voci); add_child(narratore); voci.narratore = narratore
	_apply()

func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode == KEY_M:
		set_muto(not muto)

func _apply() -> void:
	var i := AudioServer.get_bus_index("Effetti")
	if i < 0: return
	AudioServer.set_bus_volume_db(i, linear_to_db(maxf(volume, 0.0001)))
	AudioServer.set_bus_mute(i, muto or volume <= 0.001)

func set_volume(v: float) -> void:
	volume = clampf(v, 0.0, 1.0)
	_apply()
	_save()

func set_muto(m: bool) -> void:
	muto = m
	_apply()
	_save()

## Le voci degli operatori: "it", "en" oppure "no".
func set_voci(lingua: String) -> void:
	voci.scegli(lingua)
	_save()

func _save() -> void:
	var cfg := ConfigFile.new()
	cfg.load(CFG) ## carica-modifica-salva: non cancella le chiavi di Musica
	cfg.set_value("audio", "volume_effetti", volume)
	cfg.set_value("audio", "effetti_muti", muto)
	cfg.set_value("audio", "voci", voci.lingua)
	cfg.save(CFG)

func _stream(nome: String) -> AudioStream:
	if _streams.has(nome): return _streams[nome]
	var path := DIR + nome + ".ogg"
	var s: AudioStream = load(path) if ResourceLoader.exists(path) else null
	if s == null: push_warning("AudioGioco: campione mancante: " + path)
	_streams[nome] = s
	return s

## Suona un effetto. pos/rif: posizione sorgente e punto guardato dalla camera;
## la distanza attenua il volume. Senza posizioni suona pieno (UI/radio).
func suona(nome: String, pos := Vector3.INF, rif := Vector3.INF, extra_db := 0.0, variazione := 0.06) -> bool:
	if nome == "impatto_operatore": nome = "impatto_corpo_%d" % randi_range(1, 2)
	elif ALIAS_CINEMA.has(nome): nome = str(ALIAS_CINEMA[nome])
	var s := _stream(nome)
	if s == null and nome.begins_with("ui_radio_"): s = _stream("ui_click") ## mai UI muta se manca un campione
	if s == null: return false
	var p: AudioStreamPlayer = null
	for q in _players:
		if not q.playing: p = q; break
	if p == null: p = _players[0] ## pool pieno: riusa il primo, niente stream infiniti
	p.stream = s
	p.pitch_scale = randf_range(1.0 - variazione, 1.0 + variazione)
	var db := extra_db
	if pos != Vector3.INF and rif != Vector3.INF:
		db -= clampf(pos.distance_to(rif) * 0.45, 0.0, 15.0)
	p.volume_db = db
	p.play()
	return true

func suona_ritardato(nome: String, secondi: float, pos := Vector3.INF, rif := Vector3.INF) -> void:
	if secondi <= 0.0:
		suona(nome, pos, rif)
		return
	get_tree().create_timer(secondi).timeout.connect(func() -> void: suona(nome, pos, rif))

## La mappa in corso decide ambiente, superficie dei passi e riverbero spari.
func imposta_mappa(nome_mappa: String) -> void:
	var n := nome_mappa.to_lower()
	armi.prepara(nome_mappa)
	mappa = "casa" if n == "casa" else "strada" if n == "strada" else "negozietto" if "negozietto" in n else "presidio" if "presidio" in n else "banca" if "banca" in n else "favela" if "favela" in n else "avamposto" if "avamposto" in n else "trincee" if "trincee" in n else "ospedale" if "ospedale" in n else "tavola" if "cittadina" in n or "tavola" in n else ("citta" if "citta" in n else "magazzino")
	if _ambiente_attivo:
		ambiente_ferma()
		ambiente_avvia()

## Tutti i colpi di un attacco, al primo: quanti sono e ogni quanti secondi.
func sparo(ruolo: int, pos: Vector3, rif: Vector3, visibile := true, quanti := 1, ogni := 0.1, speciale := false) -> void: spara(SuoniArmi.SPECIALE if speciale else SuoniArmi.NOMI[ruolo], pos, rif, visibile, quanti, ogni)

## Lo stesso, con la voce di un'arma del roster (Armeria.ARMI, suono).
func spara(voce: String, pos: Vector3, rif: Vector3, visibile := true, quanti := 1, ogni := 0.1) -> void:
	armi.sparo(voce, pos, rif, visibile, quanti, ogni, not bossoli_veri)
	_duck_ambiente()

## Passo sulla superficie della mappa/casella: cemento e legno nel magazzino,
## asfalto, detriti ed erba in citta, asfalto, terra, erba e ghiaia in cittadina.
func passo(pos: Vector3, rif: Vector3, superficie := "") -> void:
	var sup := superficie
	if sup == "":
		var h := absi(int(pos.x) * 7 + int(pos.z) * 13) % 10
		match mappa:
			"citta": sup = "asfalto" if h < 6 else ("detriti" if h < 8 else "erba")
			"favela": sup = ("cemento" if h < 7 else "legno") if pos.y > 0.3 else ("terra" if h < 5 else ("asfalto" if h < 8 else "ghiaia"))
			"trincee": sup = MappaTrincee.superficie(pos)
			"ospedale": sup = MappaOspedale.superficie(pos)
			"avamposto": sup = MappaAvamposto.superficie(pos)
			"presidio": sup = MappaPresidio.superficie(pos)
			"banca": sup = MappaBanca.superficie(pos)
			"negozietto": sup = MappaCampagna.passi(MappaNegozietto.PIANTA, pos)
			"casa": sup = MappaCampagna.passi(MappaCasa.PIANTA, pos)
			"strada": sup = MappaCampagna.passi(MappaStrada.PIANTA, pos)
			"tavola": sup = "asfalto" if h < 5 else ("terra" if h < 7 else ("erba" if h < 9 else "ghiaia"))
			_: sup = "legno" if h == 9 else "cemento"
	if not suona("passo_%s_%d" % [sup, randi_range(1, 3)], pos, rif, -2.0):
		suona("passo_%d" % randi_range(1, 3), pos, rif, -2.0)
	## Strati cinema: equipaggiamento che si muove col soldato, respiro raro
	## e basso, scivolata sui detriti. Mai sopra il passo vero.
	_passi_contati += 1
	if _passi_contati % 2 == 0:
		suona("equip_movimento_%d" % randi_range(1, 3), pos, rif, -15.0, 0.1)
	if _passi_contati % 7 == 0:
		suona("respiro_%d" % randi_range(1, 2), pos, rif, -17.0, 0.05)
	if sup in ["detriti", "ghiaia"] and randf() < 0.35:
		suona("scivolata_detriti", pos, rif, -11.0, 0.1)

## Impatto sul materiale colpito: cemento, metallo, legno, terra.
func impatto(materiale: String, pos: Vector3, rif: Vector3) -> void:
	if not suona("impatto_" + materiale, pos, rif, -3.0):
		suona("impatto_copertura", pos, rif, -3.0)
		suona("urto_copertura", pos, rif, -9.0, 0.1) ## il corpo contro il riparo

func ui_hover() -> void:
	var ora := Time.get_ticks_msec() / 1000.0
	if ora - _ultimo_hover < 0.07: return
	_ultimo_hover = ora
	suona("ui_radio_hover", Vector3.INF, Vector3.INF, -4.0)

func ui_click() -> void:
	suona("ui_radio_click", Vector3.INF, Vector3.INF, -2.0)

## Colpo grosso (granata/esplosione): la musica si abbassa un attimo e
## risale, come al cinema. Solo bus Musica, musica.gd non si tocca.
func colpo_grosso() -> void:
	var i := AudioServer.get_bus_index("Musica")
	if i < 0: return
	if _sidechain_tween: _sidechain_tween.kill()
	else: _musica_db_base = AudioServer.get_bus_volume_db(i)
	AudioServer.set_bus_volume_db(i, _musica_db_base - 9.0)
	_sidechain_tween = create_tween()
	_sidechain_tween.tween_interval(0.35)
	_sidechain_tween.tween_method(func(db: float) -> void: AudioServer.set_bus_volume_db(i, db), _musica_db_base - 9.0, _musica_db_base, 1.1)
	_sidechain_tween.tween_callback(func() -> void: _sidechain_tween = null)

## Ambiente in loop per mappa: magazzino notturno, citta/cittadina vento e
## grilli. Basso sotto musica ed effetti, si abbassa sotto gli spari.
func _loop_su(player: AudioStreamPlayer, nome: String, db: float) -> void:
	var s := _stream(nome)
	if s == null: return
	var loop := s.duplicate() as AudioStreamOggVorbis
	if loop: loop.loop = true
	player.stream = loop if loop else s
	player.volume_db = db
	player.play()

## Strato vivo (23/12, Nicholas): pioggia su tetto/lamiere nel Magazzino,
## su asfalto in Citta/Cittadina, neon solo Magazzino, eventi rari e bassi
## (tuono, corvo, gocce, scricchiolio, raffica, guerra/sirena lontane).
## Tutto sotto spari e musica: ducking in _duck_ambiente, volumi negativi.
func ambiente_avvia() -> void:
	if _ambiente_attivo: return
	_ambiente_attivo = true
	_ambiente_db = -12.0 if mappa == "magazzino" else -9.0
	_loop_su(_ambiente, "ambiente_magazzino" if mappa == "magazzino" else "amb_vento_monte" if mappa == "trincee" else "amb_ospedale" if mappa == "ospedale" else "amb_avamposto" if mappa in ["avamposto", "presidio", "casa"] else "ambiente_citta_notte", _ambiente_db)
	_pioggia_db = -13.0 if mappa == "magazzino" else -15.0 if mappa in ["ospedale", "presidio"] else -11.0   # all'ospedale piove solo nel cortile
	if mappa not in ["favela", "trincee", "avamposto", "banca", "casa", "strada", "negozietto"]: _loop_su(_pioggia, "amb_pioggia_tetto" if mappa == "magazzino" else "amb_pioggia_asfalto", _pioggia_db)
	if mappa in ["magazzino", "ospedale"]:
		_loop_su(_neon, "amb_neon", -16.0)
	_prossimo_evento = randf_range(16.0, 34.0)

func ambiente_ferma() -> void:
	_ambiente_attivo = false
	_ambiente.stop()
	_pioggia.stop()
	_neon.stop()

func _process(delta: float) -> void:
	## Sidechain: armi.gd registra gli ultimi suoni; una granata nuova
	## abbassa la musica. Cosi non si tocca armi.gd (prenotato).
	if not armi.suonati.is_empty() and armi.suonati[-1] != _ultimo_suonato_armi:
		_ultimo_suonato_armi = armi.suonati[-1]
		if _ultimo_suonato_armi.begins_with("granata"): colpo_grosso()
	if not _ambiente_attivo: return
	_prossimo_evento -= delta
	if _prossimo_evento > 0.0: return
	_prossimo_evento = randf_range(22.0, 48.0)
	evento_ambientale()

## Un evento raro a sorte, coerente con la mappa. Ritorna il nome (test).
func evento_ambientale() -> String:
	var tabella: Array = [["amb_tuono_lontano", 18, -6.0], ["amb_corvo", 16, -8.0],
		["amb_raffica_vento", 16, -6.0], ["amb_spari_lontani", 14, -8.0],
		["amb_artiglieria_lontana", 8, -8.0], ["amb_sirena_lontana", 5, -8.0]]
	if mappa == "magazzino":
		tabella.append_array([["amb_gocce", 14, -8.0], ["amb_scricchiolio", 14, -6.0]])
	else:
		tabella.append(["amb_scricchiolio", 8, -10.0])
	if mappa == "ospedale":   # il tuono arriva coi lampi di AmbienteOspedale; qui i corridoi vuoti
		tabella = tabella.filter(func(v: Array) -> bool: return v[0] not in ["amb_tuono_lontano", "amb_corvo"])
		tabella.append_array([["amb_gocce", 14, -8.0], ["amb_interfono", 12, -9.0], ["amb_carrello", 12, -9.0]])
	if mappa == "presidio": tabella = [["amb_sirena_lontana", 14, -9.0], ["amb_lamiera", 16, -8.0], ["amb_raffica_vento", 16, -8.0], ["amb_corvo", 8, -10.0], ["amb_scricchiolio", 14, -9.0], ["amb_civetta", 8, -10.0]]   # periferia vuota: vento nelle lamiere, una sirena lontana
	if mappa == "negozietto": tabella = [["amb_sirena_lontana", 16, -10.0], ["amb_raffica_vento", 14, -9.0], ["amb_corvo", 8, -10.0], ["amb_lamiera", 10, -11.0], ["amb_interfono", 6, -12.0], ["amb_scricchiolio", 8, -10.0]]   # un angolo di periferia, di notte
	if mappa == "banca": tabella = [["amb_sirena_lontana", 14, -10.0], ["amb_lamiera", 12, -10.0], ["amb_raffica_vento", 16, -9.0], ["amb_scricchiolio", 16, -8.0], ["amb_gocce", 14, -9.0], ["amb_spari_lontani", 8, -10.0]]   # palazzo vuoto, il vento entra dal tetto
	if mappa == "casa": tabella = [["amb_civetta", 18, -8.0], ["amb_scricchiolio", 18, -8.0], ["amb_raffica_vento", 14, -9.0], ["amb_corvo", 8, -10.0], ["amb_spari_lontani", 6, -11.0]]   # periferia di notte, la casa che scricchiola
	if mappa == "strada": tabella = [["amb_sirena_lontana", 18, -9.0], ["amb_lamiera", 14, -9.0], ["amb_raffica_vento", 16, -8.0], ["amb_corvo", 8, -10.0], ["amb_interfono", 6, -12.0], ["amb_spari_lontani", 10, -9.0]]   # la città ferma, lontano qualcuno chiama ancora
	if mappa == "avamposto": tabella = [["amb_civetta", 18, -8.0], ["amb_lamiera", 16, -8.0], ["amb_raffica_vento", 14, -8.0], ["amb_corvo", 8, -10.0], ["amb_scricchiolio", 12, -9.0], ["amb_spari_lontani", 8, -10.0]]   # campagna di notte: sereno, senza sirene
	if mappa == "favela": tabella = tabella.slice(1)   # cielo sereno: niente tuoni
	if mappa == "trincee": tabella = tabella.filter(func(v: Array) -> bool: return v[0] not in ["amb_tuono_lontano", "amb_sirena_lontana", "amb_artiglieria_lontana"])   # l'artiglieria la comanda AmbienteTrincee: fa anche cadere la terra
	var totale := 0
	for v in tabella: totale += int(v[1])
	var tiro := randi_range(1, totale)
	for v in tabella:
		tiro -= int(v[1])
		if tiro <= 0:
			suona(str(v[0]), Vector3.INF, Vector3.INF, float(v[2]), 0.03)
			return str(v[0])
	return ""

func _duck_ambiente() -> void:
	if not _ambiente_attivo: return
	if _duck_tween: _duck_tween.kill()
	_ambiente.volume_db = _ambiente_db - 8.0
	_pioggia.volume_db = _pioggia_db - 7.0
	_neon.volume_db = -23.0
	_duck_tween = create_tween()
	_duck_tween.set_parallel(true)
	_duck_tween.tween_property(_ambiente, "volume_db", _ambiente_db, 1.2)
	_duck_tween.tween_property(_pioggia, "volume_db", _pioggia_db, 1.2)
	_duck_tween.tween_property(_neon, "volume_db", -16.0, 1.2)

## Per i test: quanti campioni attesi sono davvero caricabili.
func campioni_presenti() -> Array[String]:
	var attesi := ["impatto_operatore", "impatto_copertura", "caduta", "passo_1",
		"radio_click", "radio_statica", "selezione", "fine_turno", "tocca_a_te", "vittoria",
		"sconfitta", "cura", "rianima", "cassa", "carta",
		"fumogeno", "drone", "equipaggiamento", "ui_hover", "ui_click",
		"ambiente_magazzino"]
	for sup in ["cemento", "asfalto", "ghiaia", "erba", "terra", "legno", "detriti", "vetro", "neve"]:
		for v in 3: attesi.append("passo_%s_%d" % [sup, v + 1])
	attesi.append_array(["ambiente_citta_notte", "ambiente_vento", "amb_pioggia_tetto", "amb_pioggia_asfalto", "amb_tuono_lontano", "amb_corvo", "amb_sirena_lontana", "amb_artiglieria_lontana", "amb_spari_lontani", "amb_scricchiolio", "amb_neon", "amb_gocce", "amb_raffica_vento", "impatto_cemento", "impatto_metallo", "impatto_legno", "impatto_terra"])
	attesi.append_array(["ui_radio_hover", "ui_radio_click", "ui_radio_conferma", "ui_radio_vittoria", "ui_radio_sconfitta", "impatto_corpo_1", "impatto_corpo_2", "caduta_corpo", "urto_copertura", "scivolata_detriti", "equip_movimento_1", "equip_movimento_2", "equip_movimento_3", "respiro_1", "respiro_2"])
	var presenti: Array[String] = []
	for n in attesi:
		if _stream(n) != null: presenti.append(n)
	return presenti
