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
## Quadri elettrici della mappa (vedi Quadri). Vuoto = luci fisse.
var quadri: Array = []
## Chiave: cella in alto/sinistra del bordo, piu asse (0 = lato destro, 1 = lato basso).
var _walls: Dictionary[Vector3i, bool] = {}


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


func add_crate(cell: Vector2i) -> void:
	_crates[cell] = true


## Muro sul bordo tra due celle adiacenti.
func add_wall(a: Vector2i, b: Vector2i) -> void:
	_walls[_edge(a, b)] = true


func in_bounds(cell: Vector2i) -> bool:
	return Rect2i(Vector2i.ZERO, size).has_point(cell)


func is_crate(cell: Vector2i) -> bool:
	return _crates.has(cell)


func has_wall(a: Vector2i, b: Vector2i) -> bool:
	return _walls.has(_edge(a, b))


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


## C'e abbastanza luce per vedere quella casella da li? Le luci si spengono solo in TavolaCarte.
func si_distingue(_from: Vector2i, _to: Vector2i) -> bool: return true


## Vero se `target` ha un muro o una cassa sul lato da cui arriva il tiro.
## Sulla diagonale esatta contano entrambi i lati.
## Da adiacente non scatta mai: un muro in mezzo toglie gia la vista, e su una cassa non si sta.
func is_covered(target: Vector2i, shooter: Vector2i) -> bool:
	var delta := shooter - target
	var dist := delta.abs()
	if dist.x >= dist.y and _shields(target, Vector2i(signi(delta.x), 0)):
		return true
	return dist.y >= dist.x and _shields(target, Vector2i(0, signi(delta.y)))


## Gli oggetti rompibili che lo riparano da quel tiro.
func ripari(target: Vector2i, shooter: Vector2i) -> Array[Dictionary]:
	var out: Array[Dictionary] = []; var delta := shooter - target; var dist := delta.abs()
	for dir: Vector2i in [Vector2i(signi(delta.x), 0) if dist.x >= dist.y else Vector2i.ZERO, Vector2i(0, signi(delta.y)) if dist.y >= dist.x else Vector2i.ZERO]:
		if dir != Vector2i.ZERO and not has_wall(target, target + dir) and rompibili.has(target + dir) and not out.has(rompibili[target + dir]): out.append(rompibili[target + dir])
	return out


func _shields(cell: Vector2i, dir: Vector2i) -> bool:
	return is_crate(cell + dir) or has_wall(cell, cell + dir)


func _edge(a: Vector2i, b: Vector2i) -> Vector3i:
	assert((a - b).length_squared() == 1, "Un bordo sta solo tra due celle adiacenti")
	var first := a.min(b)
	return Vector3i(first.x, first.y, 0 if a.y == b.y else 1)
