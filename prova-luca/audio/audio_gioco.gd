extends Node
## Audio di gioco: spari reali, passi, radio, colpi, carte, ambiente.
## Campioni CC0/CC-BY in res://audio/effetti/ (crediti: docs/CREDITI-AUDIO.md).
## Bus "Effetti" separato da "Musica", pool limitato per grafica integrata,
## file mancanti tollerati senza crash. Tasto M: effetti muti/riattivati.
const DIR := "res://audio/effetti/"
var CFG := "user://opzioni.cfg" ## sovrascrivibile nei test
const POOL := 12
const RUOLI := ["assalto", "medico", "pesante", "cecchino", "genio"] ## ordine Unit.Role; l'Esploratore ha la carabina del Medico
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
var _ultima_voce := -99.0
var _voci_cooldown: Dictionary = {}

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
	for k in POOL:
		var p := AudioStreamPlayer.new()
		p.bus = "Effetti"
		add_child(p)
		_players.append(p)
	for q in [_ambiente, _pioggia, _neon]:
		q.bus = "Effetti"
		add_child(q)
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

func _save() -> void:
	var cfg := ConfigFile.new()
	cfg.load(CFG) ## carica-modifica-salva: non cancella le chiavi di Musica
	cfg.set_value("audio", "volume_effetti", volume)
	cfg.set_value("audio", "effetti_muti", muto)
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
	var s := _stream(nome)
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
	mappa = "favela" if "favela" in n else "trincee" if "trincee" in n else "tavola" if "cittadina" in n or "tavola" in n else ("citta" if "citta" in n else "magazzino")
	if _ambiente_attivo:
		ambiente_ferma()
		ambiente_avvia()

## Sparo del ruolo (Unit.Role): interno con eco magazzino, lontano se il
## tiratore e nascosto o distante, variante _1/_2 all'aperto vicino.
## Attacco immediato misurato <10ms su tutti i campioni (docs/CREDITI-AUDIO.md).
func sparo(ruolo: int, pos: Vector3, rif: Vector3, visibile := true, extra_db := 0.0) -> void:
	var r: String = RUOLI[1 if ruolo == Unit.Role.SCOUT else clampi(ruolo, 0, 4)]
	var lontano := not visibile or pos.distance_to(rif) > 18.0
	var nome := "sparo_%s_lontano" % r if lontano else ("sparo_%s_interno" % r if mappa == "magazzino" else "sparo_%s_%d" % [r, randi_range(1, 2)])
	if not suona(nome, pos, rif, extra_db + (0.0 if visibile else -6.0)):
		suona("sparo_%s_%d" % [r, randi_range(1, 2)], pos, rif, extra_db + (0.0 if visibile else -9.0))
	if extra_db == 0.0 and not (bossoli_veri and visibile): ## dove il bossolo cade davvero suona quando tocca terra (suoni_materiali.gd)
		## primo colpo della raffica: bossolo che cade a terra
		suona_ritardato("bossolo", 0.22, pos, rif)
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
			"tavola": sup = "asfalto" if h < 5 else ("terra" if h < 7 else ("erba" if h < 9 else "ghiaia"))
			_: sup = "legno" if h == 9 else "cemento"
	if not suona("passo_%s_%d" % [sup, randi_range(1, 3)], pos, rif, -2.0):
		suona("passo_%d" % randi_range(1, 3), pos, rif, -2.0)

## Voce di soldato vera (Kenney Voiceover CC0, radio): uomo/donna per
## operatore, cooldown anti-spam globale e per evento. Niente TTS.
func voce(evento: String, unit_id: int, pos := Vector3.INF, rif := Vector3.INF, visibile := true) -> bool:
	var ora := Time.get_ticks_msec() / 1000.0
	if ora - _ultima_voce < 2.2: return false
	if ora - float(_voci_cooldown.get(evento, -99.0)) < 7.0: return false
	var nome := "voce_ferito" if evento == "ferito" else "voce_%s_%s" % [evento, "f" if unit_id % 2 == 1 else "m"]
	if not ResourceLoader.exists(DIR + nome + ".ogg"):
		nome = "voce_%s_f" % evento ## fermo esiste solo donna
	if not suona(nome, pos, rif, -2.0 if visibile else -9.0, 0.02): return false
	_ultima_voce = ora
	_voci_cooldown[evento] = ora
	return true

## Impatto sul materiale colpito: cemento, metallo, legno, terra.
func impatto(materiale: String, pos: Vector3, rif: Vector3) -> void:
	if not suona("impatto_" + materiale, pos, rif, -3.0):
		suona("impatto_copertura", pos, rif, -3.0)

func ricarica(unit_id: int, pos: Vector3, rif: Vector3, visibile := true) -> void:
	suona("ricarica_arma", pos, rif, -4.0 if visibile else -10.0)
	voce("ricarica", unit_id, pos, rif, visibile)

func ui_hover() -> void:
	var ora := Time.get_ticks_msec() / 1000.0
	if ora - _ultimo_hover < 0.07: return
	_ultimo_hover = ora
	suona("ui_hover", Vector3.INF, Vector3.INF, -4.0)

func ui_click() -> void:
	suona("ui_click", Vector3.INF, Vector3.INF, -2.0)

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
	_loop_su(_ambiente, "ambiente_magazzino" if mappa == "magazzino" else "amb_vento_monte" if mappa == "trincee" else "ambiente_citta_notte", _ambiente_db)
	_pioggia_db = -13.0 if mappa == "magazzino" else -11.0
	if mappa not in ["favela", "trincee"]: _loop_su(_pioggia, "amb_pioggia_tetto" if mappa == "magazzino" else "amb_pioggia_asfalto", _pioggia_db)
	if mappa == "magazzino":
		_loop_su(_neon, "amb_neon", -16.0)
	_prossimo_evento = randf_range(16.0, 34.0)

func ambiente_ferma() -> void:
	_ambiente_attivo = false
	_ambiente.stop()
	_pioggia.stop()
	_neon.stop()

func _process(delta: float) -> void:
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
		"radio_click", "radio_statica", "selezione", "fine_turno", "vittoria",
		"sconfitta", "dardo", "cura", "rianima", "cassa", "carta", "granata",
		"fumogeno", "drone", "equipaggiamento", "ui_hover", "ui_click",
		"ambiente_magazzino"]
	for r in RUOLI:
		attesi.append("sparo_" + r + "_1")
		attesi.append("sparo_" + r + "_interno")
		attesi.append("sparo_" + r + "_lontano")
	for sup in ["cemento", "asfalto", "ghiaia", "erba", "terra", "legno", "detriti", "vetro", "neve"]:
		for v in 3: attesi.append("passo_%s_%d" % [sup, v + 1])
	for ev in ["contatto", "ricarica", "medico", "movimento", "coprimi", "giu", "cecchino", "granata", "bersaglio_giu", "rinforzi", "spalle", "fuoco_copertura", "occhio", "rpg", "andiamo", "sbrigati"]:
		attesi.append("voce_" + ev + "_m")
		attesi.append("voce_" + ev + "_f")
	attesi.append_array(["voce_fermo_f", "voce_ferito", "ambiente_citta_notte", "ambiente_vento", "amb_pioggia_tetto", "amb_pioggia_asfalto", "amb_tuono_lontano", "amb_corvo", "amb_sirena_lontana", "amb_artiglieria_lontana", "amb_spari_lontani", "amb_scricchiolio", "amb_neon", "amb_gocce", "amb_raffica_vento", "ricarica_arma", "bossolo", "impatto_cemento", "impatto_metallo", "impatto_legno", "impatto_terra"])
	var presenti: Array[String] = []
	for n in attesi:
		if _stream(n) != null: presenti.append(n)
	return presenti
