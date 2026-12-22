class_name TavolaCarte
extends Board
## BOZZA. La stessa mappa, piu il fumo che blocca la vista.

var fumo: Dictionary[Vector2i, int] = {}   # casella -> turni di squadra rimasti


static func da(b: Board) -> TavolaCarte:
	var t := TavolaCarte.new(b.size); t._crates = b._crates.duplicate(); t._walls = b._walls.duplicate(); return t


## Nel fumo o attraverso il fumo ci si vede solo da vicini.
func has_line_of_sight(from: Vector2i, to: Vector2i) -> bool:
	if not super(from, to): return false
	if fumo.is_empty(): return true
	var d := (to - from).abs()
	return maxi(d.x, d.y) <= 1 or not _nel_fumo(from, to)


func muri_liberi(from: Vector2i, to: Vector2i) -> bool: return super.has_line_of_sight(from, to)


## Stesso percorso della linea di vista, estremi compresi.
func _nel_fumo(from: Vector2i, to: Vector2i) -> bool:
	var delta := (to - from).abs(); var passo := (to - from).sign(); var c := from; var fatti := Vector2i.ZERO
	while true:
		if fumo.has(c): return true
		if c == to: return false
		var lato := (1 + 2 * fatti.x) * delta.y - (1 + 2 * fatti.y) * delta.x
		var m := passo if lato == 0 else (Vector2i(passo.x, 0) if lato < 0 else Vector2i(0, passo.y))
		c += m; fatti += m.abs()
	return false


func passa_turno() -> void:
	for c: Vector2i in fumo.keys():
		fumo[c] -= 1
		if fumo[c] <= 0: fumo.erase(c)
