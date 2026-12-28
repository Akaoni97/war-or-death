class_name SuoniMateriali
extends Node
## Il suono delle cose: assi, lamiere, coperchi, bossoli che cadono davvero, colpi sul materiale giusto, legno che cede, fuoco e generatore.
## Ascolta Danni e Rottami (che di suoni non sanno niente). Ha i suoi lettori, cosi una pioggia di schegge non taglia mai uno sparo o una voce.
## Campioni mat_*: creati da strumenti/suoni_materiali.py. Volume e muto sono quelli degli effetti.

const LETTORI := 10
const VARIANTI := {mat_asse = 3, mat_scheggia = 3, mat_sasso = 3, mat_lamiera = 3, mat_coperchio = 2, mat_bossolo = 3, mat_cartuccia = 3, mat_coccio = 3, mat_sacco = 2, mat_scatola = 2, mat_crepa = 2, mat_macerie = 2, mat_colpo_metallo = 3, mat_colpo_legno = 2, mat_colpo_muro = 2, mat_colpo_sacco = 2}
const COLPI := {muro = "mat_colpo_muro", legno = "mat_colpo_legno", metallo = "mat_colpo_metallo", sacco = "mat_colpo_sacco", terra = "impatto_cemento"}
const CEDE := {p_cassa_m = [["mat_crepa", 0.0]], p_frutta_m = [["mat_crepa", -2.0]], p_scrivania_m = [["mat_crepa", -2.0]], p_pallet_m = [["mat_sacco", 0.0], ["mat_macerie", -5.0]], p_server_m = [["mat_lamiera", 0.0], ["mat_scintilla", 0.0]],
	p_lampione_m = [["mat_vetro", 0.0], ["mat_squarcio", -7.0]], p_scaffale_m = [["mat_squarcio", -5.0], ["mat_trema", 0.0]], p_scaffale_corto_m = [["mat_squarcio", -5.0], ["mat_trema", 0.0]], p_faro_m = [["mat_vetro", 0.0], ["mat_lamiera", -5.0]],
	p_cubicolo_m = [["mat_crepa", -2.0], ["mat_vetro", -8.0]], p_ribaltata_m = [["mat_crepa", 0.0]], p_bancone_m = [["mat_crepa", 0.0], ["mat_vetro", -8.0]], p_banconeA_m = [["mat_crepa", 0.0]], p_tavolo_m = [["mat_crepa", -1.0]], p_libreria_m = [["mat_crepa", 0.0], ["mat_scatola", -4.0]],
	p_divano_m = [["mat_sacco", 0.0]], p_vaso_m = [["mat_macerie", -2.0]], p_scatoloni_m = [["mat_scatola", 0.0], ["mat_sacco", -5.0]], p_schedario_m = [["mat_lamiera", 0.0], ["mat_trema", -3.0]], p_fotocopiatrice_m = [["mat_lamiera", -2.0], ["mat_vetro", -5.0]], p_distributore_m = [["mat_vetro", 0.0], ["mat_lamiera", -3.0]],
	p_bancarella_m = [["mat_crepa", 0.0], ["mat_sacco", -4.0]], p_serbatoio_m = [["mat_squarcio", -3.0], ["mat_trema", -4.0]], p_mattoni_m = [["mat_macerie", 0.0]], p_frigo_rotto_m = [["mat_lamiera", 0.0], ["mat_trema", -4.0]], p_lavatrice_m = [["mat_lamiera", 0.0], ["mat_trema", -4.0]], p_moto_m = [["mat_lamiera", 0.0], ["mat_vetro", -6.0]],
	p_munizioni_m = [["mat_crepa", 0.0], ["mat_lamiera", -5.0]], p_carretto_m = [["mat_crepa", 0.0], ["mat_sacco", -5.0]],
	p_fieno_m = [["mat_sacco", 0.0]], p_tavola_m = [["mat_crepa", 0.0], ["mat_scatola", -4.0]], p_officina_m = [["mat_crepa", 0.0], ["mat_lamiera", -5.0]], p_cassapanca_m = [["mat_crepa", 0.0], ["mat_scatola", -3.0]], p_letto_legno_m = [["mat_crepa", 0.0], ["mat_sacco", -4.0]],
	p_letto_m = [["mat_trema", 0.0], ["mat_sacco", -2.0]], p_letto_giu_m = [["mat_trema", 0.0], ["mat_sacco", -2.0]], p_barella_m = [["mat_lamiera", 0.0], ["mat_trema", -4.0]], p_operatorio_m = [["mat_squarcio", -5.0], ["mat_vetro", -3.0]], p_armadio_m = [["mat_vetro", 0.0], ["mat_lamiera", -5.0]],
	p_monitor_m = [["mat_lamiera", 0.0], ["mat_scintilla", 0.0]], p_farmaci_m = [["mat_trema", 0.0], ["mat_scatola", -2.0]], p_banco_farmacia_m = [["mat_crepa", 0.0], ["mat_vetro", -7.0]], p_accettazione_m = [["mat_crepa", 0.0]], p_sedie_m = [["mat_lamiera", 0.0], ["mat_trema", -4.0]],
	p_corsiaA_m = [["mat_squarcio", -5.0], ["mat_scatola", 0.0]], p_corsiaB_m = [["mat_squarcio", -5.0], ["mat_scatola", 0.0]], p_corsiaC_m = [["mat_squarcio", -5.0], ["mat_vetro", -4.0]]}   # riparo che cede -> [suono, volume]
const GRANDE := {sacco = 0.38, scatola = 0.32, piastra = 0.40, asse = 0.45, scheggia = 0.17, sasso = 0.06, lamiera = 0.33, coperchio = 0.36, bossolo = 0.058, coccio = 0.065}   # misura normale: piu piccolo = piu acuto
const PAUSA := 0.045          # secondi tra due suoni uguali
const CARTUCCIA := 0.085      # un bossolo piu lungo di cosi e una cartuccia da caccia
const MINUTI := {mat_sasso = 0.13, mat_scheggia = 0.12, mat_bossolo = 0.07, mat_cartuccia = 0.07, mat_coccio = 0.08}   # i pezzi piccoli sono tanti: piu radi, non coprono gli altri
const SENTI := 13.0           # metri oltre i quali fuoco e generatore tacciono

var suonati := {}             # nome -> quante volte (per le prove)
var fiamme: Array = []        # caselle che bruciano
var _partita: Node
var _danni: Danni
var _liberi: Array[AudioStreamPlayer] = []
var _ultimo := {}
var _giri := {}               # nome -> lettore continuo
var _guasti := 0
var _tra := 0.0


func _ag() -> Node: return get_node_or_null("/root/AudioGioco")


func _pressione(pos: Vector3, chiusura: float) -> void:
	if _partita==null or _partita.rig==null: return
	_boato.emetti(chiusura,pos.distance_to(_partita.rig.goal))

var _macerie := preload("res://audio/macerie.gd").new()
var _boato := preload("res://audio/boato.gd").new()

func collega(partita: Node) -> void:
	_partita = partita; _danni = partita.effetti.danni
	for i in LETTORI: var p := AudioStreamPlayer.new(); p.bus = "Effetti"; add_child(p); _liberi.append(p)
	if _ag() != null: _ag().bossoli_veri = _danni != null
	add_child(_boato)
	partita.effetti.pressione.connect(_pressione)
	if _danni == null: return
	add_child(_macerie)
	_danni.intero.connect(_macerie.pulisci)
	_danni.intero.connect(_boato.pulisci)
	_danni.colpito.connect(func(cosa: String, dove: Vector3) -> void: suona(COLPI[cosa], dove, -3.0))
	_danni.ceduto.connect(func(nome: String, dove: Vector3, giu: bool) -> void: for s in CEDE[nome]: suona(s[0], dove, s[1] - (0.0 if giu else 4.0)))
	_danni.caduto.connect(func(_nome: String, dove: Vector3) -> void: suona("mat_macerie", dove, 1.0); suona("mat_trema", dove, -1.0); suona("mat_scatola", dove, -2.0))   # il tonfo
	_danni.franato.connect(func(dove: Vector3) -> void: suona("mat_macerie", dove, -3.0))
	_danni.tremato.connect(func(dove: Vector3) -> void: suona("mat_trema", dove, -2.0))
	_danni.saltato.connect(func(dove: Vector3) -> void: suona("mat_squarcio", dove, -4.0))
	_danni.rottami.urto.connect(_urto)
	for a in get_tree().get_nodes_in_group("atmosfera"): if a is AmbienteOspedale: a.vetrate.rotta.connect(func(dove: Vector3) -> void: suona("mat_vetro", dove, -2.0))   # le vetrate che scoppiano
	_danni.rottami.gira.connect(func(dove: Vector3) -> void: suona("mat_coperchio_gira", dove, -4.0))


func _exit_tree() -> void: if _ag() != null: _ag().bossoli_veri = false


## Un pezzo ha toccato qualcosa. forza: di quanti m/s ha cambiato velocita.
func _urto(forma: String, dove: Vector3, forza: float, misura: float) -> void:
	if is_instance_valid(_danni) and _danni.rottami.materiale_urto != "":
		if not _danni._udibile(dove): return
		var fondo: String = _danni.rottami.superficie_urto
		if fondo.begins_with("p_"): fondo = Danni.FATTO_DI.get(fondo, "metallo")
		var nome := "mat_" + ("lamiera" if forma == "piastra" else forma)
		_macerie.urto(_danni.rottami.materiale_urto, fondo, dove, forza, misura, _partita.rig.goal, nome, suonati)
		return
	if forma == "piastra": forma = "lamiera"; misura *= 0.8
	if forma == "bossolo" and misura > CARTUCCIA: forma = "cartuccia"; misura = GRANDE.bossolo   # quelle dei fucili a pompa: plastica, non ottone
	suona("mat_" + forma, dove, (-5.0 if MINUTI.has("mat_" + forma) else 0.0) + lerpf(-22.0, 0.0, clampf(log(forza / 0.7) / log(9.0), 0.0, 1.0)), clampf(pow(GRANDE.get(forma, misura) / maxf(misura, 0.01), 0.45), 0.75, 1.45))


## Un campione, scelto tra le sue varianti. Se i lettori sono tutti occupati passa solo se si sentirebbe piu del piu piano.
func suona(nome: String, dove: Vector3, db := 0.0, tono := 1.0) -> bool:
	var ag := _ag(); var ora := Time.get_ticks_msec() / 1000.0
	if ag == null or ora - float(_ultimo.get(nome, -9.0)) < MINUTI.get(nome, PAUSA): return false
	db -= clampf(dove.distance_to(_partita.rig.goal) * 0.6, 0.0, 18.0)
	if db < -34.0: return false
	var s: AudioStream = ag._stream("%s_%d" % [nome, randi_range(1, VARIANTI[nome])] if VARIANTI.has(nome) else nome)
	if s == null: return false
	var p: AudioStreamPlayer
	for q in _liberi:
		if not q.playing: p = q; break
		if p == null or q.volume_db < p.volume_db: p = q
	if p.playing and p.volume_db >= db: return false
	_ultimo[nome] = ora; suonati[nome] = suonati.get(nome, 0) + 1; p.stream = s; p.volume_db = db; p.pitch_scale = tono * randf_range(0.94, 1.06); p.play(); return true


# --- quello che si sente sempre, se ci sei vicino

func _process(dt: float) -> void:
	_tra -= dt
	if _tra > 0.0 or _partita == null or _partita.battle == null: return   # prima del via non si sente niente
	_tra = 0.1; var qui: Vector3 = _partita.rig.goal; var amb := get_tree().get_first_node_in_group("atmosfera") as Ambiente
	var vivo: bool = amb != null and Ambiente.attiva and not _partita.battle.is_over; var fuoco := INF
	for c: Vector2i in fiamme: fuoco = minf(fuoco, qui.distance_to(Mappa.at(c)))
	if vivo: fuoco = minf(fuoco, qui.distance_to(Ambiente.ROGO) + 2.0)
	_giro("mat_fuoco", fuoco, -5.0); _giro("mat_generatore", qui.distance_to(Ambiente.SCARICO) if vivo else INF, -9.0)
	if vivo and amb.guasti != _guasti: _guasti = amb.guasti; suona("mat_scintilla", Ambiente.GUASTA, -6.0)


func _giro(nome: String, lontano: float, db: float) -> void:
	var p: AudioStreamPlayer = _giri.get(nome)
	if lontano > SENTI:
		if p != null and p.playing: p.volume_db -= 4.0; if p.volume_db < -50.0: p.stop()
		return
	if p == null:
		var s: AudioStream = _ag()._stream(nome) if _ag() != null else null
		if s == null: return
		s = s.duplicate(); s.loop = true; p = AudioStreamPlayer.new(); p.bus = "Effetti"; p.stream = s; add_child(p); _giri[nome] = p
	if not p.playing: p.volume_db = -50.0; p.play()
	p.volume_db = lerpf(p.volume_db, db - 30.0 * pow(lontano / SENTI, 1.4), 0.25)
