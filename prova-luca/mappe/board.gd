class_name Board
extends RefCounted
## Mappa tattica: celle, muri sottili sui bordi, casse. Solo geometria, nessun nodo.
## Movimento, vista e copertura passano tutti da qui.

const DIRS: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]

var size: Vector2i
var _crates: Dictionary[Vector2i, bool] = {}
## Casse che sono barili: si possono far esplodere (vedi BattagliaTattica).
var barili: Dictionary[Vector2i, bool] = {}
## Ripari che a forza di colpi si distruggono: casella -> {celle, nome del modello, colpi presi}. Su piu caselle e sempre lo stesso.
var rompibili: Dictionary[Vector2i, Dictionary] = {}
## Cosa c'e su una casella chiusa: casella -> nome del modello. Vale solo finche la casella e chiusa.
var cose: Dictionary[Vector2i, String] = {}
## Corsie: muri fatti di scaffali che si possono buttare giu, bordo -> {bordi: coppie di caselle, celle, nome, colpi}. Su piu bordi e sempre la stessa. Per tutto il resto sono muri.
var corsie: Dictionary[Vector3i, Dictionary] = {}
## Caselle dove piove: li niente prende fuoco. Vuoto = al coperto, o non piove.
var pioggia: Dictionary[Vector2i, bool] = {}
## Quadri elettrici della mappa (vedi Quadri). Vuoto = luci fisse.
var quadri: Array = []
## Chiave: cella in alto/sinistra del bordo, piu asse (0 = lato destro, 1 = lato basso).
var _walls: Dictionary[Vector3i, bool] = {}
## Altezze (vedi Quota): casella -> mezzi piani. Vuoto = tutta in piano, e allora qui non cambia niente.
var quote: Dictionary[Vector2i, int] = {}
var vedette: Dictionary[Vector2i, bool] = {}      # caselle con una torre di guardia costruita in partita: chi ci sta e in alto (Difendi o Muori)
var suolo := 0                                    # la quota del terreno: da qui in su sono piani, sotto e scavato
var ponti: Dictionary[Vector2i, bool] = {}        # caselle alte sotto cui passa la vista
var _salti: Dictionary[Vector3i, bool] = {}       # bordi chiusi solo dal dislivello: stanno anche in _walls, ma non sono muri
var feritoie: Dictionary[Vector3i, bool] = {}     # muri con la fessura: riparano e non si passa, ma ci si vede e ci si spara. Solo sulle mappe con le quote
var muri_su: Dictionary[Vector3i, bool] = {}      # muri che poggiano sul piano alto, sopra una facciata: da li non si guarda oltre
## Muri col vetro, bordo -> Finestre.Stato: coprono e fermano il passo, ma ci si vede e ci si spara attraverso (TavolaCarte). Stanno anche in _walls.
var finestre: Dictionary[Vector3i, int] = {}
var _mani := false                                # si cerca un passaggio per le mani o per uno scoppio: le feritoie sono chiuse


func _init(board_size: Vector2i) -> void:
	size = board_size


## Mappa di prova della prima fetta (docs/proposta-architettura.md, sezione 3).
static func first_slice() -> Board:
	var board := Board.new(Vector2i(14, 10))
	for x in range(4, 10):
		board.add_wall(Vector2i(x, 4), Vector2i(x, 5))
	for y in range(1, 4):
		board.add_wall(Vector2i(2, y), Vector2i(3, y))
	for y in range(6, 9):
		board.add_wall(Vector2i(10, y), Vector2i(11, y))
	for cell: Vector2i in [Vector2i(6, 1), Vector2i(7, 1), Vector2i(9, 2),
			Vector2i(4, 7), Vector2i(6, 8), Vector2i(7, 8)]:
		board.add_crate(cell)
	return board


## nome: il modello che ci sta sopra, quando conta di cosa e fatto (carte/materiali.gd).
func add_crate(cell: Vector2i, nome := "") -> void:
	_crates[cell] = true
	if nome != "": cose[cell] = nome


## Muro sul bordo tra due celle adiacenti.
func add_wall(a: Vector2i, b: Vector2i) -> void:
	_walls[_edge(a, b)] = true


func add_finestra(a: Vector2i, b: Vector2i, stato := 0) -> void: add_wall(a, b); finestre[_edge(a, b)] = stato


func add_corsia(bordi: Array, nome: String) -> void:
	var o := {bordi = bordi, celle = bordi.map(func(b: Array) -> Vector2i: return b[0]), nome = nome, colpi = 0}
	for b: Array in bordi: add_wall(b[0], b[1]); corsie[_edge(b[0], b[1])] = o


## La corsia che sta tra due caselle vicine. Vuoto = nessuna.
func corsia(a: Vector2i, b: Vector2i) -> Dictionary: return corsie.get(_edge(a, b), {})


func in_bounds(cell: Vector2i) -> bool:
	return Rect2i(Vector2i.ZERO, size).has_point(cell)


func is_crate(cell: Vector2i) -> bool:
	return _crates.has(cell)


func has_wall(a: Vector2i, b: Vector2i) -> bool:
	return _walls.has(_edge(a, b))


func quota(cell: Vector2i) -> int: return quote.get(cell, 0)


## Chi sta in `da` e almeno un piano sopra `a`?
func dall_alto(da: Vector2i, a: Vector2i) -> bool: return (vedette.has(da) and not vedette.has(a) and quota(da) >= quota(a)) or not quote.is_empty() and quota(da) - quota(a) >= Quota.PIANO


func a_gittata(da: Vector2i, a: Vector2i, gittata: int) -> bool:
	if dall_alto(da, a): gittata += Quota.GITTATA
	return (a - da).length_squared() <= gittata * gittata


## Bordo chiuso dal dislivello (il fianco di una scala, il ciglio di un tetto): non si passa, ma sopra si vede.
func add_salto(a: Vector2i, b: Vector2i) -> void:
	var k := _edge(a, b)
	if not _walls.has(k): _walls[k] = true; _salti[k] = true


func add_feritoia(a: Vector2i, b: Vector2i) -> void: var k := _edge(a, b); _walls[k] = true; _salti.erase(k); feritoie[k] = true


## Da chiamare quando quote e muri veri sono a posto: dove la differenza e piu di mezzo piano non si passa.
func chiudi_salti() -> void:
	for c: Vector2i in quote: for d in DIRS: if absi(quota(c) - quota(c + d)) > 1: add_salto(c, c + d)


func is_walkable(cell: Vector2i) -> bool:
	return in_bounds(cell) and not is_crate(cell)


## Celle raggiungibili in al massimo `steps` passi: cella -> cella precedente.
## La partenza e inclusa e punta a se stessa. `blocked`: celle occupate.
func reachable(start: Vector2i, steps: int, blocked: Dictionary[Vector2i, bool]) -> Dictionary[Vector2i, Vector2i]:
	var previous: Dictionary[Vector2i, Vector2i] = {start: start}
	var frontier: Array[Vector2i] = [start]
	for step in steps:
		var next: Array[Vector2i] = []
		for cell in frontier:
			for dir in DIRS:
				var to := cell + dir
				if previous.has(to) or blocked.has(to) or not is_walkable(to) or has_wall(cell, to):
					continue
				previous[to] = cell
				next.append(to)
		frontier = next
	return previous


## Percorso dalla partenza (esclusa) a `target` (inclusa), dal risultato di reachable().
static func path_to(target: Vector2i, previous: Dictionary[Vector2i, Vector2i]) -> Array[Vector2i]:
	var path: Array[Vector2i] = []
	if not previous.has(target):
		return path
	var cell := target
	while previous[cell] != cell:
		path.append(cell)
		cell = previous[cell]
	path.reverse()
	return path


## Linea da centro a centro, in soli interi: uguale nei due sensi. Bloccano solo i muri.
## Se passa esattamente per uno spigolo, basta che uno dei due lati sia libero.
func has_line_of_sight(from: Vector2i, to: Vector2i) -> bool:
	if not quote.is_empty(): return _vista_in_quota(from, to)
	var delta := (to - from).abs()
	var step := (to - from).sign()
	var cell := from
	var crossed := Vector2i.ZERO
	while cell != to:
		var side := (1 + 2 * crossed.x) * delta.y - (1 + 2 * crossed.y) * delta.x
		if side == 0:
			var corner := cell + step
			var via_x := cell + Vector2i(step.x, 0)
			var via_y := cell + Vector2i(0, step.y)
			var x_blocked := has_wall(cell, via_x) or has_wall(via_x, corner)
			var y_blocked := has_wall(cell, via_y) or has_wall(via_y, corner)
			if x_blocked and y_blocked:
				return false
			cell = corner
			crossed += Vector2i.ONE
			continue
		var move := Vector2i(step.x, 0) if side < 0 else Vector2i(0, step.y)
		if has_wall(cell, cell + move):
			return false
		cell += move
		crossed += move.abs()
	return true


## La stessa linea, ma con l'altezza: l'occhio sta mezzo piano sopra i piedi, un muro e alto un piano. In soli interi, uguale nei due sensi.
func _vista_in_quota(from: Vector2i, to: Vector2i) -> bool:
	var ha := quota(from) + 1; var hb := quota(to) + 1
	var delta := (to - from).abs(); var step := (to - from).sign(); var cell := from; var crossed := Vector2i.ZERO
	var sopra := true   # la linea sta sopra il ponte su cui si trova
	while cell != to:
		var side := (1 + 2 * crossed.x) * delta.y - (1 + 2 * crossed.y) * delta.x; var in_x := side < 0 or delta.y == 0
		var den := 2 * (delta.x if in_x else delta.y); var h := ha * den + (hb - ha) * (1 + 2 * (crossed.x if in_x else crossed.y))
		if ponti.has(cell) and (h >= quota(cell) * den) != sopra: return false   # ha attraversato il tavolato
		var via := cell
		if side == 0:
			via = cell + step; var a := cell + Vector2i(step.x, 0); var b := cell + Vector2i(0, step.y)
			if not (_passa(cell, a, h, den) and _passa(a, via, h, den)) and not (_passa(cell, b, h, den) and _passa(b, via, h, den)): return false
			crossed += Vector2i.ONE
		else:
			var move := Vector2i(step.x, 0) if side < 0 else Vector2i(0, step.y); via = cell + move
			if not _passa(cell, via, h, den): return false
			crossed += move.abs()
		cell = via; sopra = h >= quota(cell) * den
	return sopra


func _passa(a: Vector2i, b: Vector2i, h: int, den: int) -> bool:
	var qa := quota(a); var qb := quota(b)
	if (h < qa * den and not ponti.has(a)) or (h < qb * den and not ponti.has(b)): return false
	var k := _edge(a, b); return not _walls.has(k) or _salti.has(k) or (feritoie.has(k) and not _mani) or h >= ((maxi(qa, qb) if muri_su.has(k) else mini(qa, qb)) + Quota.PIANO) * den   # dal soppalco si guarda oltre il muro di casa


## C'e abbastanza luce per vedere quella casella da li? Le luci si spengono solo in TavolaCarte.
func si_distingue(_from: Vector2i, _to: Vector2i) -> bool: return true


## Vero se `target` ha un muro o una cassa sul lato da cui arriva il tiro. Quanto copre lo dice Tiro.riparo (carte/tiro.gd).
## Sulla diagonale esatta contano entrambi i lati.
## Da adiacente non scatta mai: un muro in mezzo toglie gia la vista, e su una cassa non si sta.
func is_covered(target: Vector2i, shooter: Vector2i) -> bool:
	var delta := shooter - target; var dist := delta.abs()
	if dist.x >= dist.y and copre(target, Vector2i(signi(delta.x), 0), shooter): return true
	return dist.y >= dist.x and copre(target, Vector2i(0, signi(delta.y)), shooter)


## I lati di `target` da cui arriva quel tiro: uno, due sulla diagonale esatta.
static func lati_del_tiro(target: Vector2i, shooter: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []; var delta := shooter - target; var dist := delta.abs()
	if dist.x >= dist.y and dist.x > 0: out.append(Vector2i(signi(delta.x), 0))
	if dist.y >= dist.x and dist.y > 0: out.append(Vector2i(0, signi(delta.y)))
	return out


## Su quel lato c'e qualcosa che lo copre da chi spara da `shooter`?
func copre(target: Vector2i, dir: Vector2i, shooter: Vector2i) -> bool:
	if quote.is_empty(): return _shields(target, dir)
	if dir == Vector2i.ZERO: return false
	var su := quota(target); var c := target + dir; var k := _edge(target, c); var alto := dall_alto(shooter, target)
	if _walls.has(k) and ((not _salti.has(k) and su - quota(c) < Quota.PIANO) or (quota(c) > su and not alto) or (quota(c) < su and dall_alto(target, shooter))): return true
	return ripara(c) and quota(c) >= su and not alto


## Gli oggetti rompibili che lo riparano da quel tiro.
func ripari(target: Vector2i, shooter: Vector2i) -> Array[Dictionary]:
	if dall_alto(shooter, target): return []
	var out: Array[Dictionary] = []; var delta := shooter - target; var dist := delta.abs()
	for dir: Vector2i in [Vector2i(signi(delta.x), 0) if dist.x >= dist.y else Vector2i.ZERO, Vector2i(0, signi(delta.y)) if dist.y >= dist.x else Vector2i.ZERO]:
		if dir != Vector2i.ZERO and not has_wall(target, target + dir) and rompibili.has(target + dir) and not out.has(rompibili[target + dir]): out.append(rompibili[target + dir])
	return out


func _shields(cell: Vector2i, dir: Vector2i) -> bool:
	return ripara(cell + dir) or has_wall(cell, cell + dir)


## L'oggetto su quella casella ferma i colpi diretti a chi ci sta dietro?
func ripara(cell: Vector2i) -> bool: return is_crate(cell)


func _edge(a: Vector2i, b: Vector2i) -> Vector3i:
	assert((a - b).length_squared() == 1, "Un bordo sta solo tra due celle adiacenti")
	var first := a.min(b)
	return Vector3i(first.x, first.y, 0 if a.y == b.y else 1)
