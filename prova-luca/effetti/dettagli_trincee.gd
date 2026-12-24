class_name DettagliTrincee
extends DettagliFavela
## Le trincee vissute: assi e puntelli sulle pareti, passerelle nel fango, sacchi sul bordo, scalette, filo spinato, rete mimetica, porte blindate, cartelli, orme nella neve.
## Due oggetti in tutto: i disegni stesi sul terreno e i pezzi in rilievo. Solo immagini, niente che brilli a terra. Texture: strumenti/trincee_texture.py.

const TEX_TRINCEE := preload("res://effetti/texture/trincee.png")
const NUOVI_TRINCEE := {orme = Rect2(0, 4, 2, 1), cingoli = Rect2(2, 4, 2, 1), mine = Rect2(0, 5, 1, 1), passo = Rect2(1, 5, 2, 0.5), bnk = Rect2(1, 5.5, 2, 0.5), carta = Rect2(3, 5, 1, 1), botta = Rect2(0, 6, 1, 1), secca = Rect2(1, 6, 1, 1), deposito = Rect2(2, 6, 1, 0.5), lettere = Rect2(2, 6.5, 1, 0.5), gelo = Rect2(3, 6, 1, 1)}

const LEGNO := Color(0.33, 0.24, 0.16)
const SCURO := Color(0.20, 0.145, 0.10)
const TELA := Color(0.42, 0.37, 0.26)
const FERRO := Color(0.20, 0.20, 0.21)
const RUGGINE := Color(0.33, 0.16, 0.08)
const NEVE := Color(0.80, 0.84, 0.89)
const ROCCIA := Color(0.27, 0.27, 0.28)

## Stesi a terra: cosa, centro, misura, gradi, quanto si vede. Uguali dall'altra parte.
const STESI := [["orme", Vector2(2.4, 7.1), Vector2(2.4, 1.0), 8, 0.8], ["orme", Vector2(4.6, 7.9), Vector2(2.0, 0.9), -12, 0.7], ["orme", Vector2(1.6, 4.0), Vector2(2.2, 0.9), 74, 0.8], ["orme", Vector2(7.4, 3.5), Vector2(2.0, 0.8), 20, 0.7], ["orme", Vector2(9.6, 3.9), Vector2(1.8, 0.8), -70, 0.7], ["orme", Vector2(17.4, 3.4), Vector2(2.2, 0.9), 14, 0.8], ["orme", Vector2(15.0, 3.1), Vector2(2.0, 0.8), 0, 0.7], ["orme", Vector2(13.6, 2.4), Vector2(1.8, 0.8), 65, 0.7], ["orme", Vector2(22.6, 2.2), Vector2(2.2, 0.9), 95, 0.8],
	["cingoli", Vector2(1.6, 7.98), Vector2(3.0, 1.15), 0, 0.75], ["cingoli", Vector2(4.4, 7.98), Vector2(3.0, 1.15), 0, 0.6], ["cingoli", Vector2(9.7, 7.98), Vector2(1.8, 1.15), 0, 0.7],
	["botta", Vector2(9.8, 4.2), Vector2(1.5, 1.5), 20, 0.85], ["botta", Vector2(3.3, 3.2), Vector2(1.3, 1.3), 140, 0.7], ["botta", Vector2(16.6, 3.3), Vector2(1.6, 1.6), 80, 0.8], ["botta", Vector2(21.6, 5.6), Vector2(1.4, 1.4), 210, 0.75], ["botta", Vector2(6.6, 8.4), Vector2(1.2, 1.2), 300, 0.7], ["botta", Vector2(11.7, 7.5), Vector2(1.3, 1.3), 40, 0.7],
	["secca", Vector2(0.8, 2.4), Vector2(1.0, 1.0), 0, 0.9], ["secca", Vector2(4.4, 6.3), Vector2(0.8, 0.8), 50, 0.9], ["secca", Vector2(13.7, 0.7), Vector2(0.9, 0.9), 120, 0.9], ["secca", Vector2(17.3, 2.0), Vector2(0.8, 0.8), 200, 0.9], ["secca", Vector2(23.2, 4.3), Vector2(1.0, 1.0), 260, 0.9], ["secca", Vector2(5.6, 1.4), Vector2(0.7, 0.7), 10, 0.9], ["secca", Vector2(10.4, 2.2), Vector2(0.7, 0.7), 80, 0.9], ["secca", Vector2(19.5, 6.7), Vector2(0.9, 0.9), 150, 0.9],
	["gelo", Vector2(2.6, 6.4), Vector2(1.1, 1.1), 30, 0.7], ["gelo", Vector2(15.6, 2.4), Vector2(1.0, 1.0), 200, 0.7], ["gelo", Vector2(22.4, 7.4), Vector2(1.1, 1.1), 110, 0.7], ["lettere", Vector2(7.6, 1.6), Vector2(0.7, 0.35), 25, 1.0], ["lettere", Vector2(19.4, 0.9), Vector2(0.7, 0.35), -40, 1.0], ["carta", Vector2(20.4, 1.5), Vector2(0.5, 0.5), 14, 1.0]]

var _t_m: MappaTrincee


func prepara(m: Mappa) -> void:
	_caso.seed = 1917; _t_m = m
	for d in STESI: for lato in 2: _steso(d[0], d[1] if lato == 0 else Vector2(24, 16) - d[1], d[2], d[3] + 180.0 * lato, d[4])
	_scritte(); _vissuto(m)   # prima il rilievo: i cartelli aggiungono le loro scritte
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = _p; a[Mesh.ARRAY_NORMAL] = _n; a[Mesh.ARRAY_TEX_UV] = _uv; a[Mesh.ARRAY_TEX_UV2] = _r; a[Mesh.ARRAY_COLOR] = _c; a[Mesh.ARRAY_INDEX] = _i
	var am := ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); mesh = am; cast_shadow = SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new(); mat.shader = preload("res://effetti/dettagli.gdshader"); mat.render_priority = -2
	mat.set_shader_parameter("disegno", TEX_TRINCEE); mat.set_shader_parameter("fog_map", m.fog_tex); mat.set_shader_parameter("map_size", Vector2(m.dimensione)); material_override = mat


func _quadro(cosa: String, centro: Vector3, x: Vector3, giu: Vector3, n: Vector3, misura: Vector2, visto: float, ruvido: float) -> void:
	if not NUOVI_TRINCEE.has(cosa): super(cosa, centro, x, giu, n, misura, visto, ruvido); return
	var q: Rect2 = NUOVI_TRINCEE[cosa]; var k := _p.size()
	for a in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]: _punto(centro + x * (a.x - 0.5) * misura.x + giu * (a.y - 0.5) * misura.y, n, q.position + a * q.size, visto, ruvido)
	_i.append_array([k, k + 1, k + 2, k, k + 2, k + 3])


## Un disegno appoggiato al terreno: segue le gobbe, e si ferma dove il terreno salta.
func _steso(cosa: String, c: Vector2, misura: Vector2, gradi: float, visto: float) -> void:
	var q: Rect2 = NUOVI_TRINCEE[cosa]; var g := deg_to_rad(gradi); var x := Vector2(cos(g), -sin(g)); var y := Vector2(sin(g), cos(g)); var nx := maxi(2, ceili(misura.x / 0.14)); var ny := maxi(2, ceili(misura.y / 0.14)); var k := _p.size(); var su := _t_m.board.quota(Vector2i(c)) * Quota.MEZZO; if _t_m.board.ponti.has(Vector2i(c)): su = 1.2
	for j in ny + 1: for i in nx + 1:
		var f := Vector2(float(i) / nx, float(j) / ny); var p := c + x * (f.x - 0.5) * misura.x + y * (f.y - 0.5) * misura.y; var h := _t_m.in_superficie(p) + 0.012; if _t_m.board.ponti.has(Vector2i(p)): h = 1.206
		_punto(Vector3(p.x, h, p.y), Vector3.UP, q.position + f * q.size, visto if absf(h - su) < 0.16 else 0.0, 0.9)
	for j in ny: for i in nx: var a := k + j * (nx + 1) + i; _i.append_array([a, a + 1, a + nx + 2, a, a + nx + 2, a + nx + 1])


func _scritte() -> void:
	for lato in 2:
		var g: Callable = _gira if lato == 1 else _resta; var v := 1.0 if lato == 0 else -1.0
		_quadro("bnk", g.call(Vector3(6.60, 2.82, 3.123)), Vector3.RIGHT * v, Vector3.DOWN, Vector3.BACK * v, Vector2(0.72, 0.18), 0.9, 0.9)
		_quadro("deposito", g.call(Vector3(6.5, 2.06, 4.368)), Vector3.RIGHT * v, Vector3.DOWN, Vector3.BACK * v, Vector2(0.40, 0.20), 0.9, 0.9)
		_quadro("carta", g.call(Vector3(7.4, 2.92, 0.242)), Vector3.RIGHT * v, Vector3.DOWN, Vector3.BACK * v, Vector2(0.52, 0.44), 1.0, 0.9)


# --- in rilievo

func _vissuto(m: Mappa) -> void:
	_trincea(); _filo_spinato()
	for lato in 2: _cose(_gira if lato == 1 else _resta, lato)
	_sassi()
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = _vp; a[Mesh.ARRAY_NORMAL] = _vn; a[Mesh.ARRAY_TEX_UV] = _vuv; a[Mesh.ARRAY_TEX_UV2] = _vuv2; a[Mesh.ARRAY_COLOR] = _vc; a[Mesh.ARRAY_INDEX] = _vi
	var am := ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	var nodo := MeshInstance3D.new(); nodo.name = "DettagliVissuti"; nodo.mesh = am; if not m.mats.is_empty(): nodo.material_override = m.mats[0]
	add_child(nodo)


func _tinta(c: Color, quanto := 0.22) -> Color: var k := 1.0 + _caso.randf_range(-quanto, quanto); return Color(c.r * k, c.g * k, c.b * k)


## Un sacco di sabbia: cuscino schiacciato, l lungo la direzione data.
func _sacco(c: Vector3, gira: float, g: Vector3, tinta: Color) -> void:
	var k := _vp.size(); var b := Basis(Vector3.UP, gira); var giri := 8; var anelli := 4; var neve := maxf(0.0, _caso.randf() - 0.55)
	for j in anelli + 1: for i in giri + 1:
		var a := PI * j / anelli - PI / 2; var t := TAU * i / giri; var n := Vector3(cos(a) * cos(t), sin(a), cos(a) * sin(t)); var p := Vector3(signf(n.x) * pow(absf(n.x), 0.55), signf(n.y) * pow(absf(n.y), 0.7), signf(n.z) * pow(absf(n.z), 0.6))
		_vertice(c + b * (p * g / 2), (b * (n / g)).normalized(), tinta.lerp(NEVE, neve * 1.6 * smoothstep(0.55, 1.0, n.y)))
	for j in anelli: for i in giri: var q := k + j * (giri + 1) + i; _vi.append_array([q, q + 1, q + giri + 2, q, q + giri + 2, q + giri + 1])


## Pietra a facce, con la neve su quelle che guardano in alto.
func _sasso(c: Vector3, r: float) -> void:
	var b := Basis(Vector3(_caso.randf() - 0.5, 1, _caso.randf() - 0.5).normalized(), _caso.randf() * TAU); var tinta := _tinta(ROCCIA, 0.25); var punti: Array[Vector3] = []; var f := 1.618
	for d: Vector3 in [Vector3(-1, f, 0), Vector3(1, f, 0), Vector3(-1, -f, 0), Vector3(1, -f, 0), Vector3(0, -1, f), Vector3(0, 1, f), Vector3(0, -1, -f), Vector3(0, 1, -f), Vector3(f, 0, -1), Vector3(f, 0, 1), Vector3(-f, 0, -1), Vector3(-f, 0, 1)]: var p := b * d.normalized() * r * _caso.randf_range(0.72, 1.12); punti.append(c + p * Vector3(1.1, 0.75, 1.0))
	for t: Array in [[0, 11, 5], [0, 5, 1], [0, 1, 7], [0, 7, 10], [0, 10, 11], [1, 5, 9], [5, 11, 4], [11, 10, 2], [10, 7, 6], [7, 1, 8], [3, 9, 4], [3, 4, 2], [3, 2, 6], [3, 6, 8], [3, 8, 9], [4, 9, 5], [2, 4, 11], [6, 2, 10], [8, 6, 7], [9, 8, 1]]:
		var n := (punti[t[1]] - punti[t[0]]).cross(punti[t[2]] - punti[t[0]]).normalized(); var k := _vp.size(); for i: int in t: _vertice(punti[i], n, NEVE.darkened(0.25) if n.y > 0.93 else tinta)
		_vi.append_array([k, k + 2, k + 1])


## Le pareti: quattro assi, un puntello per parte, il cappello sul ciglio, i sacchi dalla parte di chi sta sopra. Sul fondo la passerella.
func _trincea() -> void:
	var b := _t_m.board
	for c: Vector2i in b.quote:
		if not _t_m.in_trincea(c): continue
		var fondo := Vector3(c.x + 0.5, b.quota(c) * Quota.MEZZO, c.y + 0.5); var aperti: Array[Vector2i] = []
		for d in Board.DIRS:
			var q := c + d
			if not b.in_bounds(q): continue
			if b.quota(q) <= b.quota(c): aperti.append(d); continue
			var n := Vector3(d.x, 0, d.y); var l := Vector3(absf(n.z), 0, absf(n.x)); var dentro := 0.135 if d.x > 0 or d.y > 0 else 0.018; var fuori := 0.13 if d.x > 0 or d.y > 0 else 0.25; var ciglio := fondo + n * 0.5 + Vector3(0, Quota.MEZZO, 0)
			for k in 4: _scatola(fondo + n * (0.5 - dentro) + l * _caso.randf_range(-0.012, 0.012) + Vector3(0, 0.075 + 0.148 * k, 0), l * 1.0 + n.abs() * _caso.randf_range(0.022, 0.034) + Vector3(0, 0.138, 0), _caso.randf_range(-0.6, 0.6), _tinta(LEGNO if k else SCURO), 0.92, 0.0, 0.8)
			for s in [-0.49, 0.01]: _scatola(fondo + n * (0.5 - dentro - 0.035) + l * s + Vector3(0, 0.32, 0), Vector3(0.062, 0.66, 0.062), _caso.randf_range(-6, 6), _tinta(SCURO), 0.95, 0.0, 0.7)
			var scala := _t_m.scaletta(c, q); _scatola(ciglio + n * (0.02 if d.x > 0 or d.y > 0 else 0.0) - n * 0.055 + Vector3(0, 0.012, 0), l * 1.0 + n.abs() * 0.17 + Vector3(0, 0.03, 0), 0, _tinta(LEGNO), 0.92, 0.0, 0.8)
			if scala:
				var a := fondo + n * 0.16; var z := ciglio + n * 0.02 + Vector3(0, 0.10, 0)
				for s in [-0.17, 0.17]: _asse(a + l * s, z + l * s, 0.042, 0.042, _tinta(LEGNO.lightened(0.10)), 0.9)
				for k in 5: var p := a.lerp(z, 0.12 + 0.19 * k); _asse(p - l * 0.18, p + l * 0.18, 0.05, 0.026, _tinta(LEGNO.lightened(0.14)), 0.9)
				continue
			if b.is_crate(q) or b.quota(q) != MappaTrincee.TERRA or _t_m.BUNKER.has_point(q): continue
			var gira := 0.0 if d.x == 0 else PI / 2; var file := 1 if _caso.randf() < 0.3 else 2
			for i in 4: _sacco(ciglio + n * fuori + l * (-0.375 + 0.25 * i) + Vector3(0, 0.045, 0), gira + _caso.randfn(0, 0.07), Vector3(0.265, 0.105, 0.185), _tinta(TELA, 0.16))
			if file == 2: for i in 3: _sacco(ciglio + n * (fuori + 0.01) + l * (-0.25 + 0.25 * i + _caso.randfn(0, 0.015)) + Vector3(0, 0.128, 0), gira + _caso.randfn(0, 0.09), Vector3(0.26, 0.10, 0.18), _tinta(TELA, 0.16))
		# la passerella corre verso dove si puo andare
		var per_x := aperti.has(Vector2i.LEFT) or aperti.has(Vector2i.RIGHT); var per_z := aperti.has(Vector2i.UP) or aperti.has(Vector2i.DOWN)
		if per_x and per_z: per_z = false
		var va := Vector3.RIGHT if per_x else Vector3.BACK; var tr := Vector3.BACK if per_x else Vector3.RIGHT
		for s in [-0.15, 0.15]: _scatola(fondo + tr * s + Vector3(0, -0.018, 0), va * 1.0 + tr * 0.05 + Vector3(0, 0.03, 0), 0, _tinta(SCURO), 0.95, 0.0, 0.8)
		for i in 8:
			if _caso.randf() < 0.07: continue
			_scatola(fondo + va * (-0.44 + 0.125 * i) + tr * _caso.randf_range(-0.012, 0.012) + Vector3(0, 0.002, 0), va * 0.088 + tr * 0.44 + Vector3(0, 0.018, 0), _caso.randf_range(-3, 3), _tinta(LEGNO, 0.3), 0.92, 0.0, 0.9)


func _filo_spinato() -> void:
	for f in _t_m.fili:
		var a := Mappa.at(f[0]); var b := Mappa.at(f[1]); var c := (a + b) / 2; var l := (b - a).cross(Vector3.UP).normalized(); var n := (b - a).normalized()
		for s in [-0.47, 0.47]:
			for k in [-1, 1]: _asse(c + l * s + n * 0.17 * k - Vector3(0, 0.02, 0), c + l * s - n * 0.12 * k + Vector3(0, 0.58, 0), 0.034, 0.034, _tinta(SCURO), 0.95)
		_asse(c - l * 0.52 + Vector3(0, 0.36, 0), c + l * 0.52 + Vector3(0, 0.36, 0), 0.030, 0.030, _tinta(SCURO), 0.95)
		var prima := Vector3.ZERO; var passi := 72
		for i in passi + 1:   # la matassa
			var t := float(i) / passi; var g := t * TAU * 6.0; var r := 0.20 + 0.025 * sin(t * 31.0); var p := c + l * (t - 0.5) * 1.04 + n * cos(g) * r + Vector3(0, 0.27 + sin(g) * r, 0)
			if i > 0: _asse(prima, p, 0.010, 0.010, _tinta(RUGGINE.lerp(FERRO, 0.5)), 0.5, 0.6); if i % 3 == 0: _asse(p - Vector3(0.018, 0.018, 0.0), p + Vector3(0.018, 0.018, 0.0), 0.007, 0.007, FERRO, 0.5, 0.6)
			prima = p


func _cose(g: Callable, lato: int) -> void:
	var v := 1.0 if lato == 0 else -1.0; var fuori := Vector3(0, 0, v); var di := Vector3(v, 0, 0)
	# il rifugio nella collina: porta blindata a due ante, catenacci, lampada
	var o: Vector3 = g.call(Vector3(6.5, 1.2, 4.30)); _scatola(o + Vector3(0, 0.36, 0) + fuori * 0.0, Vector3(0.62, 0.72, 0.05), 0, Color(0.12, 0.13, 0.12), 0.5, 0.5, 0.8)
	for s in [-1, 1]:
		_scatola(o + di * 0.152 * s + Vector3(0, 0.36, 0) + fuori * 0.03, Vector3(0.292, 0.69, 0.035), 0, Color(0.21, 0.24, 0.20), 0.5, 0.5, 0.9)
		for k in 3: _scatola(o + di * 0.152 * s + Vector3(0, 0.14 + 0.22 * k, 0) + fuori * 0.055, Vector3(0.27, 0.030, 0.022), 0, Color(0.16, 0.18, 0.155), 0.5, 0.5, 0.8)
		_scatola(o + di * 0.035 * s + Vector3(0, 0.34, 0) + fuori * 0.065, Vector3(0.022, 0.13, 0.03), 0, Color(0.42, 0.40, 0.34), 0.35, 0.8, 0.4)
	_scatola(o + Vector3(0, 0.02, 0) + fuori * 0.10, Vector3(0.70, 0.04, 0.20), 0, Color(0.33, 0.32, 0.30), 0.95, 0.0, 0.8)
	# il bunker: anta d'acciaio aperta contro il muro, architrave, canna della stufa, feritoie bordate, letto e tavolo
	var p: Vector3 = g.call(Vector3(5.86, 2.4, 0.62)); _scatola(p + Vector3(0, 0.41, 0), Vector3(0.05, 0.80, 0.74), 0, Color(0.21, 0.23, 0.20), 0.5, 0.5, 0.9); for k in 3: _scatola(p + Vector3(0, 0.16 + 0.25 * k, 0) - di * 0.032, Vector3(0.022, 0.035, 0.66), 0, Color(0.15, 0.17, 0.15), 0.5, 0.5, 0.8)
	_scatola(p - di * 0.05 + Vector3(0, 0.41, 0) - fuori * 0.24, Vector3(0.03, 0.12, 0.12), 45, Color(0.42, 0.40, 0.34), 0.35, 0.8, 0.4)
	for z in [1.04, 1.96]: _scatola(g.call(Vector3(6.0, 2.83, z)), Vector3(0.28, 0.86, 0.10), 0, Color(0.30, 0.295, 0.285), 0.95, 0.0, 0.8)
	var canna: Vector3 = g.call(Vector3(8.62, 2.4, 0.42)); _asse(canna + Vector3(0, 0.30, 0), canna + Vector3(0, 1.42, 0), 0.085, 0.085, Color(0.13, 0.13, 0.135), 0.6, 0.4); _scatola(canna + Vector3(0, 1.46, 0), Vector3(0.16, 0.03, 0.16), 0, Color(0.13, 0.13, 0.135), 0.6, 0.4, 0.6)
	_scatola(canna + Vector3(0, 0.19, 0), Vector3(0.24, 0.30, 0.22), 0, Color(0.10, 0.10, 0.105), 0.6, 0.4, 0.8); _scatola(canna + Vector3(0, 0.17, 0) - di * 0.115, Vector3(0.02, 0.10, 0.12), 0, Color(1.0, 0.42, 0.12), 0.4, 0.0, 0.0, 5); for s in [-0.08, 0.08]: _asse(canna + Vector3(s, 0, 0), canna + Vector3(s, 0.06, 0), 0.03, 0.03, FERRO)
	_scatola(g.call(Vector3(7.52, 2.78, 0.40)), Vector3(0.66, 0.035, 0.26), 0, _tinta(LEGNO), 0.9, 0.0, 0.8); for s in [-0.28, 0.28]: _asse(g.call(Vector3(7.52 + s, 2.4, 0.44)), g.call(Vector3(7.52 + s, 2.77, 0.44)), 0.035, 0.035, SCURO)
	_scatola(g.call(Vector3(7.36, 2.86, 0.38)), Vector3(0.17, 0.13, 0.12), 8, Color(0.19, 0.22, 0.16), 0.6, 0.3, 0.7); _asse(g.call(Vector3(7.30, 2.92, 0.36)), g.call(Vector3(7.30, 3.22, 0.34)), 0.009, 0.009, FERRO, 0.4, 0.6)   # la radio da campo
	# ferri che escono dal cemento rotto: bunker e ponte
	for q: Vector3 in [Vector3(9.0, 3.34, 2.0), Vector3(9.02, 3.3, 1.92), Vector3(8.9, 3.38, 0.5), Vector3(8.0, 3.40, 0.42), Vector3(7.6, 3.40, 0.33), Vector3(6.9, 3.40, 0.32)]: _ferro(g.call(q), (g.call(q + Vector3(_caso.randf_range(-0.06, 0.1), -0.03, 0.22)) - g.call(q)) + Vector3(0, _caso.randf_range(-0.10, 0.04), 0))
	for q: Vector3 in [Vector3(12.02, 1.30, 7.07), Vector3(12.02, 1.42, 7.05), Vector3(11.98, 1.24, 7.09), Vector3(12.60, 1.30, 7.07), Vector3(12.60, 1.46, 7.05)]: var s := v if q.x < 12.3 else -v; _ferro(g.call(q), Vector3(0.24 * s, _caso.randf_range(-0.10, 0.10), _caso.randf_range(-0.05, 0.05)))
	for x in [11.25, 11.7, 12.1, 12.55]: _ferro(g.call(Vector3(x, 1.08, 7.06)), Vector3(_caso.randf_range(-0.05, 0.05), -0.12 - 0.1 * _caso.randf(), -0.10 * v))
	_rete(g)
	# il cannone sta in una piazzola: assi sotto le ruote
	for k in 5: _scatola(g.call(Vector3(4.55 + 0.21 * k, 1.205, 4.5)), Vector3(0.18, 0.02, 0.94), _caso.randf_range(-2, 2), _tinta(LEGNO, 0.3), 0.92, 0.0, 0.9)
	# cartelli
	for q in [[Vector3(9.26, 1.2, 9.30), "mine", 0.30, 6.0], [Vector3(10.30, 1.2, 5.72), "mine", 0.30, -12.0], [Vector3(0.62, 1.2, 6.72), "passo", 0.92, 8.0]]: _cartello(g.call(q[0]), q[1], q[2], q[3])
	# lanterne a olio appese al palo, dove ci sono le luci
	for l: Vector3 in MappaTrincee.LANTERNE: _lanterna(g.call(l))
	# telefono da campo: pali bassi e filo lungo la trincea
	var pali: Array[Vector3] = [Vector3(9.4, 1.2, 11.72), Vector3(6.4, 1.2, 12.42), Vector3(2.6, 1.2, 11.72)]; var cime := []
	for q in pali: var b: Vector3 = g.call(q); var su := b + Vector3(_caso.randfn(0, 0.04), 0.92, _caso.randfn(0, 0.04)); _asse(b, su, 0.045, 0.045, SCURO, 0.95); _asse(su - Vector3(0.09, 0.05, 0), su + Vector3(0.09, -0.05, 0), 0.03, 0.03, SCURO, 0.95); for s in [-0.07, 0.07]: _scatola(su + Vector3(s, 0.0, 0), Vector3(0.025, 0.05, 0.025), 0, Color(0.55, 0.56, 0.52), 0.3, 0.0, 0.2); cime.append(su)
	for k in 2: _filo(cime[k], cime[k + 1], 0.14, Color(0.03, 0.03, 0.035), 0.008)
	# roba lasciata negli angoli: pale, secchi, elmetti sui sacchi, cassette, fucili alla parete
	for q in [[Vector3(4.14, 0.6, 11.84), 0.10], [Vector3(6.86, 0.6, 9.80), -0.12], [Vector3(14.3, 0.6, 4.16), 0.08]]: var b: Vector3 = g.call(q[0]); var su := b + Vector3(q[1] * v, 0.62, -0.02 * v); _asse(b + Vector3(0, 0.16, 0), su, 0.022, 0.022, LEGNO.lightened(0.15), 0.8); _asse(su - Vector3(0.05, 0, 0), su + Vector3(0.05, 0, 0), 0.022, 0.022, LEGNO, 0.8); _scatola(b + Vector3(0, 0.10, 0), Vector3(0.13, 0.19, 0.02), 0, Color(0.30, 0.31, 0.32), 0.4, 0.7, 0.8)
	for q in [Vector3(7.80, 0.6, 10.18), Vector3(15.8, 0.6, 4.82), Vector3(18.80, 0.6, 4.82)]: var b: Vector3 = g.call(q); _scatola(b + Vector3(0, 0.07, 0), Vector3(0.26, 0.13, 0.15), _caso.randf_range(-15, 15), Color(0.22, 0.25, 0.16), 0.7, 0.1, 0.8); _scatola(b + Vector3(0, 0.145, 0), Vector3(0.20, 0.02, 0.10), _caso.randf_range(-15, 15), Color(0.17, 0.19, 0.12), 0.7, 0.1, 0.8)
	for q in [Vector3(6.1, 1.42, 10.80), Vector3(17.4, 1.42, 3.82), Vector3(9.24, 1.42, 6.42)]: _elmetto(g.call(q))
	for k in 14: var q := Vector2(6.1, 4.65) + Vector2(_caso.randf_range(-0.35, 0.45), _caso.randf_range(-0.30, 0.30)); var b: Vector3 = g.call(Vector3(q.x, 1.215, q.y)); var r := _caso.randf() * TAU; _asse(b, b + Vector3(cos(r) * 0.11, 0, sin(r) * 0.11), 0.026, 0.026, Color(0.58, 0.42, 0.15), 0.35, 0.8)   # bossoli del cannone
	# il rudere: travi cadute dal tetto
	for q in [[Vector3(18.2, 1.25, 2.86), Vector3(18.6, 2.15, 0.2)], [Vector3(21.85, 1.25, 1.2), Vector3(20.9, 2.20, 0.18)], [Vector3(20.4, 1.24, 2.55), Vector3(21.5, 1.30, 2.35)]]: _asse(g.call(q[0]), g.call(q[1]), 0.085, 0.085, _tinta(SCURO), 0.95)


func _ferro(a: Vector3, d: Vector3) -> void: var m := a + d * 0.6; _asse(a, m, 0.013, 0.013, RUGGINE, 0.8, 0.4); _asse(m, m + d * 0.5 + Vector3(0, -0.05, 0), 0.013, 0.013, RUGGINE, 0.8, 0.4)


func _elmetto(c: Vector3) -> void:
	var k := _vp.size(); var tinta := Color(0.20, 0.23, 0.16)
	for j in 5: for i in 11: var a := PI / 2 * j / 4.0; var t := TAU * i / 10.0; var n := Vector3(cos(a) * cos(t), sin(a), cos(a) * sin(t)); _vertice(c + n * Vector3(0.095, 0.085, 0.11) + (Vector3(n.x, 0, n.z) * 0.018 if j == 0 else Vector3.ZERO), n, tinta)
	for j in 4: for i in 10: var q := k + j * 11 + i; _vi.append_array([q, q + 1, q + 12, q, q + 12, q + 11])


func _cartello(o: Vector3, cosa: String, largo: float, gradi: float) -> void:
	var g := deg_to_rad(gradi); var x := Vector3(cos(g), 0, -sin(g)); var n := x.cross(Vector3.UP); var alto := largo * (1.0 if cosa == "mine" else 0.25); var y := 0.62 if cosa == "mine" else 0.86
	_asse(o - Vector3(0, 0.03, 0), o + Vector3(0.01, y + alto * 0.5 + 0.03, 0), 0.042, 0.042, _tinta(SCURO), 0.95); var c := o + Vector3(0, y, 0) + n * 0.036; _scatola(c, Vector3(largo, alto, 0.022), gradi, _tinta(SCURO), 0.9, 0.0, 0.7); _quadro(cosa, c + n * 0.0125, x, Vector3.DOWN, n, Vector2(largo, alto) * 0.97, 1.0, 0.8)


func _lanterna(l: Vector3) -> void:   # appesa a una staffa sulla parete
	_scatola(l, Vector3(0.075, 0.095, 0.075), 0, Color(1.0, 0.66, 0.30), 0.3, 0.0, 0.0, 5); for y in [-0.058, 0.058]: _scatola(l + Vector3(0, y, 0), Vector3(0.10, 0.022, 0.10), 0, FERRO, 0.5, 0.5, 0.6)
	for s in [Vector3(-0.045, 0, -0.045), Vector3(0.045, 0, 0.045), Vector3(-0.045, 0, 0.045), Vector3(0.045, 0, -0.045)]: _asse(l + s - Vector3(0, 0.05, 0), l + s + Vector3(0, 0.05, 0), 0.008, 0.008, FERRO, 0.5, 0.5)
	var muro := Vector3(0, 0, -0.22)
	for d in Board.DIRS: if _t_m.in_superficie(Vector2(l.x, l.z) + Vector2(d) * 0.34) > l.y: muro = Vector3(d.x, 0, d.y) * 0.22; break
	if l.z > 8.0 and l.y > 1.5: muro = -muro
	_asse(l + Vector3(0, 0.07, 0), l + Vector3(0, 0.12, 0), 0.008, 0.008, FERRO); _asse(l + Vector3(0, 0.12, 0) + muro, l + Vector3(0, 0.12, 0) - muro * 0.1, 0.014, 0.014, FERRO)


## La rete mimetica dietro al cannone: strisce di tela rade, si vede attraverso.
func _rete(g: Callable) -> void:
	var a := Vector3(3.05, 2.32, 4.08); var lung := 2.75; var largo := 0.62
	for q: Vector3 in [Vector3(3.05, 2.32, 4.08), Vector3(5.80, 2.32, 4.08), Vector3(3.05, 2.12, 4.70), Vector3(5.80, 2.12, 4.70)]: _asse(g.call(Vector3(q.x, 1.15, q.z)), g.call(q + Vector3(0, 0.04, 0)), 0.034, 0.034, SCURO, 0.95)
	var alt := func(x: float, z: float) -> Vector3: return g.call(a + Vector3(x * lung, -0.20 * z - 0.16 * sin(PI * x) - 0.05 * sin(x * 19.0) * sin(z * 7.0), z * largo))
	for k in 5: for i in 12: _asse(alt.call(i / 12.0, k / 4.0), alt.call((i + 1) / 12.0, k / 4.0), 0.007, 0.007, Color(0.16, 0.15, 0.10), 0.95)
	for i in 14: for k in 4: _asse(alt.call(i / 13.0, k / 4.0), alt.call(i / 13.0, (k + 1) / 4.0), 0.007, 0.007, Color(0.16, 0.15, 0.10), 0.95)
	for i in 190:
		var x := _caso.randf(); var z := _caso.randf(); var p: Vector3 = alt.call(x, z); var t := _caso.randf() * TAU; var d := Vector3(cos(t), _caso.randf_range(-0.35, 0.1), sin(t)) * _caso.randf_range(0.05, 0.11); var l := Vector3(-sin(t), 0, cos(t)) * _caso.randf_range(0.022, 0.045); var tinta := _tinta([Color(0.25, 0.28, 0.16), Color(0.34, 0.30, 0.19), Color(0.18, 0.20, 0.13), Color(0.62, 0.64, 0.62)][_caso.randi() % 4], 0.2); var k := _vp.size()
		for giro in 2: for q: Vector3 in [p - d - l, p + d - l, p + d + l, p - d + l]: _vertice(q, Vector3.UP if giro == 0 else Vector3.DOWN, tinta)
		_vi.append_array([k, k + 1, k + 2, k, k + 2, k + 3, k + 4, k + 6, k + 5, k + 4, k + 7, k + 6])


## Pietre ai piedi delle pareti di roccia e nel greto.
func _sassi() -> void:
	var b := _t_m.board
	for c: Vector2i in b.quote:
		if _t_m._scavata(c) or b.ponti.has(c): continue
		for d in Board.DIRS:
			var q := c + d; if not b.in_bounds(q) or b.quota(q) - b.quota(c) < 2 or _t_m._scavata(q) and not b.quota(q) == 4: continue
			var n := Vector3(d.x, 0, d.y); var l := n.cross(Vector3.UP); for i in _caso.randi_range(1, 4): var p := Vector3(c.x + 0.5, 0, c.y + 0.5) + n * _caso.randf_range(0.30, 0.44) + l * _caso.randf_range(-0.45, 0.45); var r := _caso.randf_range(0.04, 0.13); _sasso(Vector3(p.x, _t_m.in_superficie(Vector2(p.x, p.z)) + r * 0.2, p.z), r)
	for i in 46: var p := Vector2(11.0 + (_caso.randf_range(0.12, 0.6) if i % 2 else _caso.randf_range(1.4, 1.88)), _caso.randf_range(0.2, 15.8)); var r := _caso.randf_range(0.03, 0.09); _sasso(Vector3(p.x, 0.02 + r * 0.2, p.y), r)
