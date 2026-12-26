class_name Cantiere
## Dove si puo costruire in DIFENDI O MUORI: dovunque, tranne le poche caselle che, chiuse, taglierebbero fuori un ingresso (Nicholas, 26/12/2026).
## Un giro solo della mappa per tutte le caselle, non uno per casella.


## Le caselle da lasciare libere: senza una di queste, da una di `servono` non si arriva piu alla `radice` (il generatore, che di suo e una casella chiusa).
static func strette(board: Board, radice: Vector2i, servono: Array) -> Dictionary[Vector2i, bool]:
	var out: Dictionary[Vector2i, bool] = {}; var arrivo: Dictionary[Vector2i, int] = {}; var basso: Dictionary[Vector2i, int] = {}
	var dentro: Dictionary[Vector2i, bool] = {}   # da qui in avanti c'e qualcuno che serve
	var prima: Dictionary[Vector2i, Vector2i] = {}; var pila: Array[Vector2i] = [radice]; var lato: Array[int] = [0]
	arrivo[radice] = 0; basso[radice] = 0
	for s: Vector2i in servono: out[s] = true
	while not pila.is_empty():
		var c := pila[-1]; var i := lato[-1]
		if i < 4:
			lato[-1] += 1; var n := c + Board.DIRS[i]
			if n != radice and not board.is_walkable(n) or board.has_wall(c, n): continue
			if arrivo.has(n): basso[c] = mini(basso[c], arrivo[n]); continue
			arrivo[n] = arrivo.size(); basso[n] = arrivo[n]; prima[n] = c; pila.append(n); lato.append(0)
			continue
		pila.pop_back(); lato.pop_back()
		if c in servono: dentro[c] = true
		if pila.is_empty(): break
		var p := prima[c]; basso[p] = mini(basso[p], basso[c])
		if dentro.has(c):
			dentro[p] = true
			if p != radice and basso[c] >= arrivo[p]: out[p] = true
	return out
