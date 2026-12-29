class_name SuoniArmi
extends Node
## La voce delle armi: raffica, eco del posto, colpo lontano, arma che si alza, bossoli, ricarica, proiettile che passa. In piu granata, coltello e dardo.
## Campioni in audio/armi/: registrazioni vere lavorate da strumenti/suoni_armi.py (fonti e licenze in docs/CREDITI-AUDIO.md).
## Una raffica e un campione solo: a colpi separati il ritmo dipenderebbe dai fotogrammi del PC, e una mitragliatrice zoppa si sente subito.

const Acustica := preload("res://audio/acustica_be.gd")
const DIR := "res://audio/armi/"
const NOMI := {Unit.Role.ASSAULT: "assalto", Unit.Role.MEDIC: "medico", Unit.Role.HEAVY: "pesante", Unit.Role.SNIPER: "cecchino", Unit.Role.ENGINEER: "genio", Unit.Role.SCOUT: "esploratore",
	Unit.Role.HANDLER: "genio", Unit.Role.GRENADIER: "pesante", Unit.Role.DOG: "cane", Unit.Role.SHADOW: "cecchino", Unit.Role.COMMANDER: "assalto", Unit.Role.BREACHER: "pesante", Unit.Role.FIELD_MEDIC: "medico", Unit.Role.RESCUER: "medico"}   # i nuovi parlano con la voce di un altro finche non ne hanno una; il cane tace
const SPECIALE := "speciale"
const LUOGHI := {"magazzino": "capannone", "uffici": "uffici", "supermercato": "sala", "trincee": "monte", "ospedale": "uffici", "banca": "sala", "negozietto": "sala", "supercolpo": "sala"}   # le altre mappe: strada
const VARIANTI := {sparo_cecchino = 3, sparo_speciale = 3, sparo_cinghiale = 3, sparo_istrice = 3, sparo_nibbio = 3, passaggio = 3, rimbalzo = 5, imbraccia = 4, granata = 3}   # raffiche 3, il resto 2
const LETTORI := 12
const LONTANO := 18.0         # metri oltre i quali si sente solo il colpo sordo
const FORTE := -3.0           # quanto sotto il massimo suona uno sparo
const RIMBALZA := 0.3         # quante volte un colpo a vuoto fischia via

var mappa := "magazzino"
var suonati: Array[String] = []   # ultimi nomi, per le prove
var _campioni := {}
var _ultima := {}
var _lettori: Array[AudioStreamPlayer] = []


func _ready() -> void:
	for i in LETTORI: var p := AudioStreamPlayer.new(); p.bus = "Effetti"; add_child(p); _lettori.append(p)
	# quattro canali spostati a sinistra e a destra: si sente da che parte dello schermo sparano
	for k in [-2, -1, 1, 2]:
		if AudioServer.get_bus_index("Lato %d" % k) >= 0: continue
		var i := AudioServer.bus_count; AudioServer.add_bus(); AudioServer.set_bus_name(i, "Lato %d" % k); AudioServer.set_bus_send(i, "Effetti"); AudioServer.set_bus_volume_db(i, -0.8 * absi(k))
		var f := AudioEffectPanner.new(); f.pan = 0.24 * k; AudioServer.add_bus_effect(i, f)


## Si caricano prima: il primo sparo non deve far saltare un fotogramma.
func prepara(nome_mappa: String) -> void:
	mappa = nome_mappa.to_lower()
	if mappa in ["magazzino","casa","strada"]:Acustica.prepara()
	carica([SPECIALE])


## Le voci delle armi in campo in questa partita.
func carica(quali: Array) -> void:
	for a: String in quali:
		for s in ["raffica_%s_1", "raffica_%s_2", "raffica_%s_3", "sparo_%s_1", "sparo_%s_2", "sparo_%s_3", "ricarica_%s"]: _campione(s % a)
		if mappa in ["magazzino","casa","strada"]:
			for zona in Acustica.CODA_DB:_campione("coda_%s_%s" % [a,zona])
			continue
		for q in [Vector3.ZERO, Vector3(12, 0, 8)]: _campione("coda_%s_%s" % [a, _posto(q)])   # dentro e fuori


func _posto(pos: Vector3) -> String:
	if mappa in ["magazzino","casa","strada"]:return Acustica.zona(pos,mappa)
	for m in LUOGHI: if m in mappa: return "uffici" if m == "trincee" and MappaTrincee.superficie(pos) == "cemento" else "strada" if m == "ospedale" and MappaOspedale.all_aperto(pos) or m == "banca" and MappaBanca.all_aperto(pos) or m == "negozietto" and MappaNegozietto.all_aperto(pos) else LUOGHI[m]   # nei bunker l'eco e corta, nel cortile dell'ospedale e aperta
	return "strada"


func _campione(nome: String) -> AudioStream:
	if not _campioni.has(nome): _campioni[nome] = load(DIR + nome + ".ogg") if ResourceLoader.exists(DIR + nome + ".ogg") else null
	return _campioni[nome]


## Una variante a caso, mai due volte di fila la stessa.
func _una(nome: String) -> String:
	var n: int = VARIANTI.get(nome, 3 if nome.begins_with("raffica") else 2); var prima: int = _ultima.get(nome, 0)
	var k := randi_range(1, n) if prima == 0 else (prima - 1 + randi_range(1, n - 1)) % n + 1
	_ultima[nome] = k; return "%s_%d" % [nome, k]


func _canale(pos: Vector3) -> String:
	var cam := get_viewport().get_camera_3d()
	if cam == null or not pos.is_finite() or cam.is_position_behind(pos): return "Effetti"
	var k := clampi(roundi((cam.unproject_position(pos).x / maxf(1.0, get_viewport().get_visible_rect().size.x) - 0.5) * 4.0), -2, 2)
	return "Effetti" if k == 0 else "Lato %d" % k


## rif: il punto guardato dalla telecamera. svela = false: si sente, ma non da che parte.
func suona(nome: String, pos := Vector3.INF, rif := Vector3.INF, db := 0.0, svela := true, vario := 0.02, grado := 0) -> bool:
	var s := _campione(nome)
	if s == null: return false
	var p := _lettori[0]
	for q in _lettori:
		if not q.playing: p = q; break
		if q.get_playback_position() > p.get_playback_position(): p = q   # tutti occupati: tace il piu vecchio, che e gia in coda
	p.stream = s; p.bus = Acustica.canale(_canale(pos),grado) if svela else &"Effetti"; p.pitch_scale = randf_range(1.0 - vario, 1.0 + vario)
	p.volume_db = db - (clampf(pos.distance_to(rif) * 0.45, 0.0, 15.0) if pos.is_finite() and rif.is_finite() else 0.0); p.play()
	suonati.append(nome); if suonati.size() > 60: suonati.pop_front()
	return true


## Tra un po', nel tempo vero: al rallentatore le raffiche non rallentano.
func _fra(secondi: float, cosa: Callable) -> void:
	if secondi <= 0.0: cosa.call()
	else: get_tree().create_timer(secondi, true, false, true).timeout.connect(cosa)


## Da chiamare al primo colpo. quanti e ogni: i colpi della raffica e quanti secondi passano tra l'uno e l'altro.
func sparo(arma: String, pos: Vector3, rif: Vector3, visibile := true, quanti := 1, ogni := 0.1, bossoli := false) -> void:
	var tipo := "raffica_" if quanti > 1 else "sparo_"
	if not visibile or pos.distance_to(rif) > LONTANO: suona(tipo + arma + "_lontano", pos, rif, FORTE - (0.0 if visibile else 5.0), visibile); return
	var zona:=_posto(pos)
	var grado:=0
	var livello:=FORTE
	var eco:=FORTE
	if mappa in ["magazzino","casa","strada"] and pos.is_finite() and rif.is_finite():
		grado=Acustica.schermo(self,pos,rif)
		var zoom_db:=Acustica.zoom(get_viewport().get_camera_3d(),rif) if is_inside_tree() else 0.
		livello+=zoom_db-Acustica.perdita(grado)
		eco+=float(Acustica.CODA_DB[zona])+zoom_db*.36-Acustica.perdita(grado)*.67
	var coda:="coda_%s_%s" % [arma,zona]
	if mappa in ["magazzino","casa","strada"] and _campione(coda)==null:coda="coda_%s_capannone" % arma
	suona(_una(tipo + arma),pos,rif,livello,true,.02,grado)
	_fra((quanti-1)*ogni,suona.bind(coda,pos,rif,eco,true,.02,grado))
	if bossoli: _fra(0.34, suona.bind(_una("bossoli_" + arma), pos, rif, -4.0))


func imbraccia(pos: Vector3, rif: Vector3) -> void: suona(_una("imbraccia"), pos, rif, -5.0, true, 0.05)


## Un cambio di caricatore sta sotto gli spari e sotto le voci.
func ricarica(arma: String, pos: Vector3, rif: Vector3, mio := true) -> void: suona("ricarica_" + arma, pos, rif, -9.0 if mio else -13.0)


## Nell'ARMERIA: la voce di un'arma, senza una stanza intorno.
func assaggio(arma: String, quanti := 1) -> void: suona(_una(("raffica_" if quanti > 1 else "sparo_") + arma), Vector3.INF, Vector3.INF, FORTE)


## Colpo a vuoto: lo schiocco vicino all'orecchio e, a volte, il rimbalzo.
func passa(pos: Vector3, rif: Vector3, mio := true) -> void:
	suona(_una("passaggio"), pos, rif, 0.0 if mio else -5.0, true, 0.06)
	if randf() < RIMBALZA: _fra(0.07, suona.bind(_una("rimbalzo"), pos, rif, -4.0, true, 0.08))


func granata(pos: Vector3, rif: Vector3) -> void: suona(_una("granata"), pos, rif, -1.5)
func coltello(pos: Vector3, rif: Vector3) -> void: suona(_una("coltello"), pos, rif, 0.0, true, 0.04)
func dardo(pos: Vector3, rif: Vector3) -> void: suona("dardo_1", pos, rif, 0.0, true, 0.04)

