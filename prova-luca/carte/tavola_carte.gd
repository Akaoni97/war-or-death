class_name TavolaCarte
extends Board
## La stessa mappa, piu cio che cambia in partita: fumo e fuoco, barili esplosi, passaggi sbarrati.

var fumo: Dictionary[Vector2i, int] = {}   # casella -> turni di squadra rimasti
var fuoco: Dictionary[Vector2i, int] = {}  # come il fumo
var spenti: Dictionary[int, bool] = {}     # quadri staccati: posto nella lista `quadri`
var fisica := false                        # contano i materiali: la accende BattagliaFisica
var _senza_luce: Dictionary[Vector2i, bool] = {}   # caselle delle zone spente
var barricate: Dictionary[Vector3i, Array] = {}   # bordo -> tutti i bordi della stessa barricata, come coppie di caselle


static func da(b: Board) -> TavolaCarte:
	var t := TavolaCarte.new(b.size); t._crates = b._crates.duplicate(); t._walls = b._walls.duplicate(); t.barili = b.barili.duplicate(); t.quadri = b.quadri; t.quote = b.quote; t.ponti = b.ponti; t.muri_su = b.muri_su; t._salti = b._salti.duplicate(); t.feritoie = b.feritoie.duplicate(); t.cose = b.cose.duplicate(); t.suolo = b.suolo
	for c in b.rompibili: if b.rompibili[c].celle[0] == c: var o: Dictionary = b.rompibili[c].duplicate(); for q: Vector2i in o.celle: t.rompibili[q] = o
	return t


## Nel fumo o attraverso il fumo ci si vede solo da vicini.
func has_line_of_sight(from: Vector2i, to: Vector2i) -> bool:
	if not super(from, to): return false
	if fumo.is_empty(): return true
	var d := (to - from).abs()
	return maxi(d.x, d.y) <= 1 or not _nel_fumo(from, to)


## Si arriva da una casella all'altra con le mani, o con uno scoppio: niente muri e niente piano in mezzo.
func muri_liberi(from: Vector2i, to: Vector2i) -> bool:
	_mani = true; var ok := super.has_line_of_sight(from, to) and (quote.is_empty() or absi(quota(from) - quota(to)) <= 1); _mani = false; return ok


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
	for area: Dictionary in [fumo, fuoco]:
		for c: Vector2i in area.keys():
			area[c] -= 1
			if area[c] <= 0: area.erase(c)


# --- luci

## Stacca o riattacca un quadro. Restituisce se ora la luce c'e.
func gira_quadro(i: int) -> bool:
	if spenti.has(i): spenti.erase(i)
	else: spenti[i] = true
	_senza_luce.clear()
	for k in spenti: for c in Quadri.caselle(quadri[k]): _senza_luce[c] = true
	return not spenti.has(i)


func al_buio(c: Vector2i) -> bool:
	if not _senza_luce.has(c): return false
	for f: Vector2i in fuoco:
		var d := (f - c).abs()
		if maxi(d.x, d.y) <= Quadri.LUCE_FUOCO and muri_liberi(f, c): return false
	return true


func si_distingue(from: Vector2i, to: Vector2i) -> bool:
	if _senza_luce.is_empty(): return true
	var d := (to - from).abs(); return maxi(d.x, d.y) <= Quadri.VISTA_BUIO or not al_buio(to)


# --- barili e barricate

## Cartone, stoffa e piante non fermano niente.
func ripara(cell: Vector2i) -> bool: return super(cell) and not (fisica and Materiali.morbido(cose.get(cell, "")))


## Un riparo distrutto: si passa, e non copre piu.
func abbatti(o: Dictionary) -> void: for c: Vector2i in o.celle: rompibili.erase(c); _crates.erase(c)


func togli_barile(c: Vector2i) -> void: barili.erase(c); _crates.erase(c)


## Il passaggio stretto tra due caselle vicine, come bordi da sbarrare: porte e strettoie fino a `largo` caselle.
## Vuoto se li il terreno e aperto o gia chiuso.
func varco(a: Vector2i, b: Vector2i, largo: int) -> Array:
	if not is_walkable(a) or not is_walkable(b) or has_wall(a, b): return []
	var avanti := b - a; var fianco := Vector2i(avanti.y, avanti.x); var out := [[a, b]]
	for s in [1, -1]:
		var c := a
		while true:
			var n: Vector2i = c + fianco * s
			if not is_walkable(n) or not is_walkable(n + avanti) or has_wall(n, n + avanti): break
			if has_wall(c, n) and has_wall(c + avanti, n + avanti): break
			out.append([n, n + avanti]); c = n
			if out.size() > largo: return []
	return out


func sbarra(bordi: Array) -> void:
	for b in bordi: add_wall(b[0], b[1]); barricate[_edge(b[0], b[1])] = bordi


## I bordi della barricata tra due caselle vicine, vuoto se non c'e.
func barricata(a: Vector2i, b: Vector2i) -> Array:
	return barricate.get(_edge(a, b), []) if (a - b).length_squared() == 1 else []


func libera(bordi: Array) -> void:
	for b in bordi: var k := _edge(b[0], b[1]); _walls.erase(k); barricate.erase(k)
