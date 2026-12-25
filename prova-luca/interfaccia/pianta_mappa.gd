class_name PiantaMappa
extends Control
## La pianta della mappa, letta dalla mappa vera: muri, porte, ripari, casse e partenze. Se la mappa cambia, cambia da sola.

const CASSA := Color(1.0, 0.76, 0.28)

var _muri := PackedVector2Array()
var _pieni: Array[Vector2i] = []
var _tetti: Dictionary[Vector2i, int] = {}   # mappe a piani: quanto e alta ogni casella
var _base := 0                                # il livello del terreno: sopra e ambra, sotto (trincee, burrone) e azzurro
var _casse: Array = []
var _punti := {}                              # infermerie, armerie, vestiari e cassette: carte/punti.gd. I nascondigli non si dicono
var _via: Array = [[], []]
var _dim := Vector2(24, 18)
var _t := 0.0


func _init() -> void: mouse_filter = Control.MOUSE_FILTER_IGNORE


func leggi(m: Mappa) -> void:
	_muri.clear(); _pieni.clear(); _tetti = m.board.quote; _base = m.base; _dim = Vector2(m.dimensione); _casse = casse(m); _punti = Punti.di(m); _via = m.partenze; _t = 0.0
	if m is MappaOspedale: _tetti = _tetti.duplicate(); for c in m.alti: _tetti[c] = _base   # una tenda alta non e un primo piano
	for w in m.walls:   # il muro sta sul bordo tra due caselle
		var a := Vector2(w[0]) + Vector2(0.5, 0.5); var b := Vector2(w[1]) + Vector2(0.5, 0.5); var c := (a + b) / 2; var l := (b - a).orthogonal() / 2; _muri.append(c - l); _muri.append(c + l)
	for w in m.fessure:   # feritoie: il muro col buco
		var a := Vector2(w[0]) + Vector2(0.5, 0.5); var b := Vector2(w[1]) + Vector2(0.5, 0.5); var c := (a + b) / 2; var l := (b - a).orthogonal() / 2; _muri.append_array([c - l, c - l * 0.4, c + l, c + l * 0.4])
	for y in m.dimensione.y: for x in m.dimensione.x: if m.board.is_crate(Vector2i(x, y)): _pieni.append(Vector2i(x, y))
	queue_redraw()


static func casse(m: Mappa) -> Array: return m.casse_carte if not m.casse_carte.is_empty() else Carte.CASSE


func _process(dt: float) -> void: if is_visible_in_tree(): _t += dt; queue_redraw()


func _draw() -> void:
	var k := minf(size.x / _dim.x, size.y / _dim.y); var o := (size - _dim * k) / 2; var r := Rect2(o, _dim * k); var entra := clampf(_t / 0.5, 0.0, 1.0)
	draw_rect(r, Color(0.05, 0.075, 0.095, 0.92)); var ogni := 2 if _dim.x < 30 else 6
	for x in range(0, int(_dim.x) + 1, ogni): draw_line(o + Vector2(x * k, 0), o + Vector2(x * k, r.size.y), Color(0.5, 0.7, 0.85, 0.09))
	for y in range(0, int(_dim.y) + 1, ogni): draw_line(o + Vector2(0, y * k), o + Vector2(r.size.x, y * k), Color(0.5, 0.7, 0.85, 0.09))
	for c in _tetti: draw_rect(Rect2(o + Vector2(c) * k, Vector2.ONE * k), Color(1.0, 0.72, 0.40, 0.14 * (_tetti[c] - _base) * entra) if _tetti[c] >= _base else Color(0.25, 0.60, 0.95, 0.20 * (_base - _tetti[c]) * entra))
	for c in _pieni: draw_rect(Rect2(o + Vector2(c) * k + Vector2.ONE * k * 0.12, Vector2.ONE * k * 0.76), Color(0.45, 0.55, 0.62, 0.55 * entra))
	for i in range(0, _muri.size(), 2): draw_line(o + _muri[i] * k, o + _muri[i].lerp(_muri[i + 1], entra) * k, Color(0.80, 0.87, 0.92), maxf(1.5, k * 0.16))
	draw_rect(r, Color(0.80, 0.87, 0.92, 0.9), false, 2.0)
	for c in _casse:
		var p := o + (Vector2(c) + Vector2(0.5, 0.5)) * k; var l := maxf(k * 0.42, 3.0); var g: String = _punti.casse.get(c, "") if not _punti.is_empty() else ""
		if g == "": draw_rect(Rect2(p - Vector2(l, l), Vector2(l, l) * 2), Color(CASSA, entra))
		else: _simbolo(g, p, k, entra)
	if not _punti.is_empty(): for c: Vector2i in _punti.bende: Punti.disegna(self, Punti.BENDE, o + (Vector2(c) + Vector2(0.5, 0.5)) * k, maxf(k * 0.42, 3.5), Color(Punti.colore(Punti.BENDE), entra))
	for q in 2: for i in mini(5, _via[q].size()):
		var p := o + (Vector2(_via[q][i]) + Vector2(0.5, 0.5)) * k; var l := maxf(k * 0.42, 3.5); draw_circle(p, l + 3.0 + 1.5 * sin(_t * 2.0), Color(Stile.SQUADRA[q], 0.22), true, -1, true); draw_circle(p, l, Stile.SQUADRA[q], true, -1, true)


func _simbolo(genere: String, p: Vector2, k: float, entra: float) -> void:
	var c := Color(Punti.colore(genere), entra); var l := maxf(k * 0.78, 6.0); draw_circle(p, l, Color(0.03, 0.045, 0.06, entra), true, -1, true); draw_circle(p, l, c, false, 1.5, true); Punti.disegna(self, genere, p, l * 0.62, c)
