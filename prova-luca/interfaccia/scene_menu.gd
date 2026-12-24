class_name SceneMenu
extends Node3D
## Le scene di gioco dietro al menu (richiesta di Luca, 24/12/2026): tre operatori blu e tre nemici nel Magazzino.
## Si vede solo quello che vedono i blu, come in partita: i muri coprono, i nemici compaiono quando entrano in vista.
## Quando la scena finisce cala il buio e si riparte in un'altra stanza. Solo immagini: niente regole, niente suoni.
## Per aggiungere una scena basta una voce in SCENE. Soldati: 0-2 blu, 3-5 nemici.

## da: dove partono i sei, e da che parte guardano. centro: cosa inquadra la camera. passi, uno dopo l'altro:
##   ["vai", {chi: casella}]                 camminano insieme, aggirando muri e oggetti
##   ["spara", chi, a chi, esito]            esito: "manca", "ferisce", "abbatte"
##   ["insieme", passo, passo...]            passi nello stesso momento
##   ["guarda", chi, verso]   ["posa", chi, "kneel" o "ready"]   ["granata", chi, casella, [chi cade]]   ["pausa", secondi]
const EST := Vector2i.RIGHT
const OVEST := Vector2i.LEFT
const NORD := Vector2i.UP
const SUD := Vector2i.DOWN
const SCENE: Array[Dictionary] = [
	# entrano nell'ufficio in alto e li stavano aspettando
	{nome = "imboscata", centro = Vector3(19.0, 0.4, 5.6),
		da = [[Vector2i(14, 7), EST], [Vector2i(13, 7), EST], [Vector2i(12, 7), EST], [Vector2i(22, 4), OVEST], [Vector2i(22, 6), OVEST], [Vector2i(20, 6), NORD]],
		passi = [["posa", 3, "kneel"], ["posa", 5, "kneel"], ["pausa", 0.8], ["vai", {0: Vector2i(18, 4), 1: Vector2i(17, 4), 2: Vector2i(17, 5)}], ["pausa", 0.7],
			["vai", {0: Vector2i(20, 5), 1: Vector2i(19, 4), 2: Vector2i(19, 3)}], ["insieme", ["spara", 3, 0, "abbatte"], ["spara", 4, 1, "manca"]],
			["spara", 1, 4, "ferisce"], ["spara", 5, 1, "abbatte"], ["insieme", ["spara", 2, 3, "manca"], ["spara", 4, 2, "abbatte"]], ["pausa", 0.7]]},
	# l'ufficio in basso si apre con una granata
	{nome = "irruzione", centro = Vector3(19.0, 0.4, 10.4),
		da = [[Vector2i(17, 7), SUD], [Vector2i(17, 6), SUD], [Vector2i(18, 6), SUD], [Vector2i(21, 11), OVEST], [Vector2i(21, 13), NORD], [Vector2i(19, 10), SUD]],
		passi = [["pausa", 0.8], ["vai", {0: Vector2i(18, 12), 1: Vector2i(18, 11), 2: Vector2i(17, 11)}], ["guarda", 0, EST], ["pausa", 0.6], ["granata", 0, Vector2i(21, 12), [3, 4]], ["pausa", 0.7],
			["vai", {1: Vector2i(20, 12), 0: Vector2i(19, 12)}], ["guarda", 1, NORD], ["guarda", 0, NORD], ["spara", 5, 1, "ferisce"], ["spara", 0, 5, "abbatte"], ["pausa", 0.5],
			["vai", {2: Vector2i(19, 11), 1: Vector2i(22, 11), 0: Vector2i(21, 12)}], ["guarda", 1, EST], ["posa", 1, "kneel"], ["pausa", 1.4]]},
	# nella sala server arrivano alle spalle: il primo colpo parte dal buio
	{nome = "alle spalle", centro = Vector3(18.6, 0.4, 7.8),
		da = [[Vector2i(17, 4), SUD], [Vector2i(17, 3), SUD], [Vector2i(18, 3), SUD], [Vector2i(16, 11), NORD], [Vector2i(16, 10), SUD], [Vector2i(16, 9), SUD]],
		passi = [["pausa", 0.6], ["vai", {0: Vector2i(21, 8), 1: Vector2i(20, 7), 2: Vector2i(19, 8)}], ["guarda", 0, NORD], ["guarda", 2, EST], ["posa", 0, "kneel"], ["pausa", 0.5],
			["vai", {3: Vector2i(17, 8), 4: Vector2i(18, 9), 5: Vector2i(17, 9)}], ["spara", 3, 2, "abbatte"], ["insieme", ["guarda", 1, OVEST], ["guarda", 0, OVEST]], ["pausa", 0.3],
			["spara", 0, 3, "abbatte"], ["vai", {4: Vector2i(18, 8)}], ["insieme", ["spara", 4, 0, "abbatte"], ["spara", 1, 4, "manca"]], ["spara", 4, 1, "abbatte"], ["pausa", 0.7]]},
	# nel capannone aspettano loro: i nemici escono dal corridoio uno alla volta
	{nome = "agguato", centro = Vector3(14.6, 0.4, 10.2),
		da = [[Vector2i(12, 10), EST], [Vector2i(12, 11), EST], [Vector2i(14, 9), SUD], [Vector2i(18, 7), SUD], [Vector2i(18, 6), SUD], [Vector2i(17, 6), SUD]],
		passi = [["posa", 0, "kneel"], ["posa", 1, "kneel"], ["posa", 2, "kneel"], ["pausa", 1.2], ["vai", {3: Vector2i(15, 11), 4: Vector2i(16, 11), 5: Vector2i(17, 11)}],
			["insieme", ["spara", 1, 3, "abbatte"], ["spara", 0, 4, "ferisce"]], ["insieme", ["spara", 4, 1, "abbatte"], ["spara", 2, 4, "abbatte"]],
			["spara", 5, 0, "manca"], ["spara", 0, 5, "abbatte"], ["pausa", 0.4], ["vai", {0: Vector2i(16, 11), 2: Vector2i(15, 11)}], ["guarda", 0, EST], ["pausa", 1.2]]},
]
const RUOLI := [Unit.Role.ASSAULT, Unit.Role.MEDIC, Unit.Role.ENGINEER, Unit.Role.HEAVY, Unit.Role.ASSAULT, Unit.Role.SCOUT]
const ARMI := {Unit.Role.HEAVY: "pesante", Unit.Role.ASSAULT: "leggera"}
const DISTACCO := 0.30         # secondi tra uno e l'altro quando partono in fila
const BUIO := 1.5              # quanto resta tutto nero tra una scena e l'altra

signal cominciata(quale: Dictionary)
signal al_buio                 # la scena e finita e non si vede piu niente

var mappa: Mappa
var blu: Array[Pedina] = []
var rossi: Array[Pedina] = []
var tutti: Array[Pedina] = []
var vivi: Array[bool] = [true, true, true, true, true, true]
var effetti := Effetti.new()
var scena := 0
var prossima := 0
var _chiesta := -1            # scena voluta dalla sintonia della radio: si passa a lei appena finisce il passo in corso
var oscuro := 1.0              # 0 si gioca, 1 buio: lo legge MenuVivo per la luce
var _muri: Array[AABB] = []
var _visto := []               # chi c'era l'ultima volta che si e guardato


func prepara(m: Mappa) -> void:
	mappa = m; _muri = Danni.muri_di(m); add_child(effetti)
	var mat := [mappa.make_material(Mappa.BLUE, 0.20), mappa.make_material(Mappa.RED, 0.20, true)]
	for i in 6:
		var t := i / 3; var p := Pedina.new(); add_child(p); p.setup(Unit.new(i, t, RUOLI[i], SCENE[0].da[i][0]), mat[t], [Mappa.BLUE, Mappa.RED][t])
		tutti.append(p); (blu if t == 0 else rossi).append(p)
	_disponi(prossima)


## Senza fine: una scena, il buio, un'altra stanza.
func gira() -> void:
	while is_inside_tree():
		_disponi(prossima); prossima = (prossima + 1) % SCENE.size(); cominciata.emit(SCENE[scena])
		create_tween().tween_property(self, "oscuro", 0.0, 0.9)
		for passo: Array in SCENE[scena].passi:
			if _chiesta < 0: await _fai(passo)
		await _cala_il_buio()
		if _chiesta >= 0: prossima = _chiesta; _chiesta = -1


## Dalla radio: numero in SCENE. La stessa che si sta gia vedendo non ricomincia.
func chiedi(quale: int) -> void: _chiesta = quale if quale != scena else -1


## Tutti al loro posto, in piedi. Succede al buio.
func _disponi(quale: int) -> void:
	scena = quale; effetti.pulisci()
	for i in 6:
		var p := tutti[i]; var da: Array = SCENE[quale].da[i]; vivi[i] = true
		p.visible = false; p.fine_caduta(); p.pose("ready"); p.ring.visible = true; p.step(da[0], false); p.face(da[1])
	_visto = []; _guarda()


func _cala_il_buio() -> void:
	for i in 3: vivi[i] = false   # nessuno guarda piu: la nebbia copre tutto, come dietro un muro
	var tw := create_tween(); tw.tween_property(self, "oscuro", 1.0, 0.8); await tw.finished
	for p in tutti: p.visible = false
	al_buio.emit(); await _aspetta(BUIO)


func _aspetta(s: float) -> void: await get_tree().create_timer(s).timeout


# --- cosa si vede

func _process(_dt: float) -> void: _guarda()


## La stessa vista della partita: un cono davanti a ogni blu in piedi, fermato dai muri.
func _guarda() -> void:
	var occhi: Array[Vector2i] = []; var versi: Array[Vector2i] = []
	for i in 3: if vivi[i]: occhi.append(blu[i].cell); versi.append(blu[i].verso)
	var ora := [occhi, versi, rossi.map(func(p: Pedina) -> Vector2i: return p.cell)]
	if ora == _visto: return
	_visto = ora; mappa.set_seen(occhi, false, versi)
	for i in 3: blu[i].visible = blu[i].visible or vivi[i]
	for p in rossi:   # chi e caduto in vista resta li fino al buio
		var si := false
		for k in occhi.size(): si = si or vede(occhi[k], versi[k], p.cell)
		p.visible = si or (p.visible and not vivi[tutti.find(p)])


func vede(da: Vector2i, verso: Vector2i, c: Vector2i) -> bool: return Vista.guarda(da, verso, c) and mappa.board.has_line_of_sight(da, c)


# --- i passi

func _fai(p: Array) -> void:
	match p[0]:
		"pausa": await _aspetta(p[1])
		"guarda": tutti[p[1]].face(p[2])
		"posa": tutti[p[1]].pose(p[2])
		"vai": await _vai(p[1])
		"spara": await _spara(p[1], p[2], p[3])
		"granata": await _granata(p[1], p[2], p[3])
		"insieme":
			var restano := [p.size() - 1]
			for k in range(1, p.size()): _conta(p[k], restano)
			while restano[0] > 0: await get_tree().process_frame


func _conta(p: Array, restano: Array) -> void: await _fai(p); restano[0] -= 1


## Le strade si decidono prima di muoversi: chi resta fermo fa da ostacolo.
static func strade(b: Board, celle: Array, mete: Dictionary, fermi: Array) -> Dictionary:
	var chiuse: Dictionary[Vector2i, bool] = {}; var out := {}
	for i: int in fermi: if not mete.has(i): chiuse[celle[i]] = true
	for i: int in mete: out[i] = Board.path_to(mete[i], b.reachable(celle[i], 60, chiuse))
	return out


func _vai(mete: Dictionary) -> void:
	var vie := strade(mappa.board, tutti.map(func(p: Pedina) -> Vector2i: return p.cell), mete, range(6).filter(func(i: int) -> bool: return vivi[i]))
	var restano := [mete.size()]; var ritardo := 0.0
	for i: int in mete: _cammina(tutti[i], vie[i], ritardo, restano); ritardo += DISTACCO
	while restano[0] > 0: await get_tree().process_frame


func _cammina(p: Pedina, via: Array, ritardo: float, restano: Array) -> void:
	if ritardo > 0.0: await _aspetta(ritardo)
	for c: Vector2i in via: await p.step(c, true)
	restano[0] -= 1


func _spara(chi: int, a_chi: int, esito: String) -> void:
	var a := tutti[chi]; var b := tutti[a_chi]; if not vivi[chi]: return
	a.face(b.cell - a.cell); a.pose("aim"); await _aspetta(Pedina.MIRA)
	var dir := (b.position - a.position).normalized(); var bocca := a.position + dir * 0.75 + Vector3(0, 1.0, 0); var preso := esito != "manca"
	var dove := b.position + Vector3(0, 0.85, 0)
	if not preso: dove += dir.cross(Vector3.UP) * 0.5 + dir * 0.9; dove.y = 0.05
	var arma: String = ARMI.get(a.ruolo, "carabina"); var n: int = a.raffica[0]
	for i in n:
		if a.visible: effetti.sparo(bocca, dir, a.grosso)
		_proiettile(bocca if a.visible else dove - dir * 2.0 + Vector3(0, 0.0 if preso else 0.9, 0), dove + Vector3(randf_range(-0.09, 0.09), 0, randf_range(-0.09, 0.09)), dir, "carne" if preso else "terra", a.grosso)
		if preso and i == n - 1:
			if esito == "abbatte": vivi[a_chi] = false; b.die(0.0, arma, dir, _ingombri(b.position), false)
			else: b.accusa(dir, arma, _ingombri(b.position))
		await _aspetta(a.raffica[1])
	await _aspetta(0.55)
	if vivi[chi]: a.pose("ready")


func _proiettile(da: Vector3, a: Vector3, dir: Vector3, cosa: String, grosso: float) -> void:
	var q := MeshInstance3D.new(); var m := BoxMesh.new(); m.size = Vector3(0.03, 0.03, 0.7) * grosso; q.mesh = m; q.material_override = Pedina.glow(Color(1, 0.7, 0.3), 3.0); add_child(q); q.look_at_from_position(da, a)
	var tw := q.create_tween(); tw.tween_property(q, "position", a, 0.08); tw.tween_callback(q.queue_free); tw.tween_callback(effetti.impatto.bind(a, dir, cosa))


func _granata(chi: int, dove: Vector2i, cadono: Array) -> void:
	var p := tutti[chi]; var a := Mappa.at(dove); p.face(dove - p.cell); p.lancia(); await _aspetta(Pedina.RILASCIO)
	await effetti.lancio(p.position + Vector3(0, 1.2, 0), a, Color(0.20, 0.26, 0.16)); await _aspetta(0.25); effetti.esplosione(a)
	for i: int in cadono: vivi[i] = false; tutti[i].die(0.0, "scoppio", (tutti[i].position - a).normalized(), _ingombri(tutti[i].position), false)
	await _aspetta(0.8)


func _ingombri(p: Vector3) -> Array[AABB]: return _muri.filter(func(b: AABB) -> bool: return b.get_center().distance_to(p) < 1.8)
