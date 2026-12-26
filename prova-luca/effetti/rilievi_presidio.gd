class_name RilieviPresidio
extends DettagliAvamposto
## Il Presidio vissuto: filo spinato e punte sul ciglio, lampadine sul campo, pali della luce e cavi strappati, l'antenna, il cartello dell'autostrada, coni, valigie, erba nelle crepe, scritte sui muri.
## Solo immagini: niente occupa una casella, sta tutto sui bordi, contro i muri o in alto. Si disegna in un oggetto per quadro da 7x5 caselle, come gli altri dettagli.

const H2 := MappaPresidio.H2
const H3 := MappaPresidio.H3
const ANTENNA := Vector3(20.55, H2 + 3.0, 0.55)          # in cima, dove lampeggia la luce rossa
const CAVO_ROTTO := Vector3(19.35, Y + 0.10, 13.98)      # il capo che scintilla per terra
const TOMBINI := [Vector2(16.55, 13.45), Vector2(7.5, 10.4), Vector2(26.4, 10.5)]
const SCURO_P := Color(0.12, 0.105, 0.09); const VERDE_P := Color(0.03, 0.16, 0.10)
var _p_m: MappaPresidio


func prepara(m: Mappa) -> void:
	_p_m = m as MappaPresidio; _m = _p_m; _caso.seed = 2612; name = "RilieviPresidio"
	_ciglio(); _lampadine(); _pali(); _antenna(); _autostrada(); _strada(); _scritte(); _verde(); _calcinacci()
	var mat := ShaderMaterial.new(); mat.shader = preload("res://effetti/dettagli.gdshader"); mat.render_priority = -2
	mat.set_shader_parameter("disegno", TEX_FATTORIA); mat.set_shader_parameter("fog_map", m.fog_tex); mat.set_shader_parameter("map_size", Vector2(m.dimensione))
	_a_quadri([_p, _n, _uv, _r, _c, _i], mat, "Scritte", false); _a_quadri([_vp, _vn, _vuv, _vuv2, _vc, _vi], m.mats[0], "Rilievi", false)   # roba sottile: l'ombra non si nota e costerebbe il doppio


## Dove la collina guarda di sotto: il filo spinato sopra lo steccato, e dal muro escono le punte.
func _ciglio() -> void:
	for c: Vector2i in _m.board.quote:
		if not MappaPresidio.COLLINA.has_point(c) or MappaPresidio.CASA.has_point(c) or _m.board.quota(c) != MappaPresidio.SU: continue
		for d in Board.DIRS:
			var f := c + d; if MappaPresidio.COLLINA.has_point(f) or not _m.board.in_bounds(f) or not _m.board._salti.has(_m.board._edge(c, f)): continue
			var n := Vector3(d.x, 0, d.y); var l := Vector3(absf(n.z), 0, absf(n.x)); var p := Vector3(c.x + 0.5, H2, c.y + 0.5) + n * 0.42
			_matassa(p - l * 0.5 + Vector3(0, 0.50, 0), p + l * 0.5 + Vector3(0, 0.50, 0), 0.105, 5)
			for k in [-0.36, -0.12, 0.13, 0.37]:
				if _caso.randf() < 0.22: continue
				var a: Vector3 = p + l * (k + _caso.randf_range(-0.05, 0.05)) + n * 0.22 + Vector3(0, -0.58 + _caso.randf_range(-0.06, 0.06), 0); _palo(a, a + n * _caso.randf_range(0.42, 0.52) + l * _caso.randf_range(-0.06, 0.06) + Vector3(0, _caso.randf_range(0.30, 0.42), 0))


## Un palo aguzzo: scuro, la punta di legno vivo e a volte sporca di sangue.
func _palo(a: Vector3, b: Vector3) -> void:
	var m := a.lerp(b, 0.72); _asse(a, m, 0.085, 0.085, _tinta(LEGNO_B), 0.95); var viva := Color(0.27, 0.050, 0.035) if _caso.randf() < 0.35 else Color(0.40, 0.31, 0.20)
	_asse(m, a.lerp(b, 0.88), 0.060, 0.060, _tinta(viva), 0.9); _asse(a.lerp(b, 0.88), b, 0.030, 0.030, _tinta(viva), 0.9)


func _matassa(a: Vector3, b: Vector3, r: float, giri: int) -> void:
	var l := (b - a).normalized(); var n := l.cross(Vector3.UP); var prima := Vector3.ZERO; var passi := giri * 9
	for i in passi + 1:
		var t := float(i) / passi; var g := t * TAU * giri; var q := r * (1.0 + 0.12 * sin(t * 23.0 + a.x)); var p := a.lerp(b, t) + n * cos(g) * q + Vector3(0, sin(g) * q, 0)
		if i > 0: _asse(prima, p, 0.012, 0.012, _tinta(Color(0.34, 0.33, 0.33)), 0.45, 0.6); if i % 4 == 0: _asse(p - Vector3(0.02, 0.02, 0), p + Vector3(0.02, 0.02, 0), 0.008, 0.008, FERRO_A, 0.45, 0.6)
		prima = p


## Le lampadine sul campo: dalla casa ai due pali sul ciglio, e su fino alla torre.
func _lampadine() -> void:
	var casa := Vector3(13.92, H3 + 0.62, 2.92); var p1 := Vector3(14.02, H2 + 1.62, 7.86); var p2 := Vector3(19.86, H2 + 1.55, 6.02); var torre := Vector3(18.95, H3 + 0.62, 2.95)
	for p in [p1, p2]: _asse(Vector3(p.x, H2, p.z), p + Vector3(0, 0.08, 0), 0.07, 0.07, _tinta(LEGNO_B)); _asse(p - Vector3(0.12, 0.02, 0), p + Vector3(0.12, -0.02, 0), 0.04, 0.04, _tinta(LEGNO_A))
	_asse(Vector3(casa.x, H3, casa.z), casa, 0.05, 0.05, FERRO_A)
	_filo(casa, p1, 0.42, 9); _filo(p1, p2, 0.36, 10); _filo(p2, torre, 0.30, 6); _filo(casa, torre, 0.40, 7)


## La linea elettrica: tre pali di legno, i cavi molli, e uno strappato che arriva a terra.
func _pali() -> void:
	var pali := [Vector3(0.18, Y, 14.30), Vector3(10.98, Y, 14.62), Vector3(19.10, Y, 14.70), Vector3(27.80, Y, 9.40)]; var storti := [0.05, -0.07, 0.10, -0.05]; var cime := []
	for i in pali.size():
		var a: Vector3 = pali[i]; var su: Vector3 = a + Vector3(storti[i] * 2.4, 2.75, 0.05); _tubo(a, su, 0.055, SCURO_P, 0.95, 0.0); cime.append(su)
		for y in [0.10, 0.34]: _asse(su - Vector3(0.05, y, 0.42), su - Vector3(0.05, y, -0.42), 0.05, 0.06, _tinta(LEGNO_B)); for k in [-0.36, 0.0, 0.36]: _tubo(su + Vector3(-0.05, 0.03 - y, k), su + Vector3(-0.05, 0.11 - y, k), 0.022, Color(0.40, 0.47, 0.46), 0.25, 0.0)
	for i in 2: for k in [-0.36, 0.36]: _filo(cime[i] + Vector3(-0.05, 0, k), cime[i + 1] + Vector3(-0.05, 0, k), 0.30 + 0.12 * absf(k) + 0.1 * i)
	_filo(cime[2] + Vector3(-0.05, 0, 0.36), cime[3] + Vector3(-0.05, 0, 0.36), 0.45)
	_tubo(cime[1] + Vector3(0.12, -0.75, 0), cime[1] + Vector3(0.12, -0.40, 0), 0.12, Color(0.20, 0.22, 0.22), 0.6, 0.4)   # il trasformatore
	var c: Vector3 = cime[2] + Vector3(-0.05, -0.02, -0.36); var q := [c, c + Vector3(0.10, -1.0, -0.06), Vector3(19.55, Y + 0.45, 14.15), Vector3(19.62, Y + 0.03, 14.05), Vector3(19.48, Y + 0.02, 13.92), CAVO_ROTTO]
	for i in q.size() - 1: _asse(q[i], q[i + 1], 0.016, 0.016, NERO_A, 0.6)


## L'antenna radio dietro la torre: un traliccio sui massi, coi tiranti.
func _antenna() -> void:
	var b := Vector3(ANTENNA.x, H2 - 1.2, ANTENNA.z); var piedi: Array[Vector3] = []; for i in 3: var a := TAU * i / 3.0 + 0.4; piedi.append(Vector3(cos(a), 0, sin(a)) * 0.26)
	var y0 := b.y; var alto := ANTENNA.y - y0; var passi := 9
	for i in passi:
		var t := float(i) / passi; var u := float(i + 1) / passi; var s := 1.0 - 0.72 * t; var v := 1.0 - 0.72 * u
		for k in 3: _asse(b + piedi[k] * s + Vector3(0, alto * t, 0), b + piedi[k] * v + Vector3(0, alto * u, 0), 0.030, 0.030, Color(0.42, 0.10, 0.07) if i % 2 else Color(0.42, 0.42, 0.40), 0.6, 0.4); _asse(b + piedi[k] * s + Vector3(0, alto * t, 0), b + piedi[(k + 1) % 3] * v + Vector3(0, alto * u, 0), 0.016, 0.016, FERRO_A, 0.6, 0.5)
	for z in [0.35, 0.8]: _tubo(ANTENNA - Vector3(0.0, z, 0.10), ANTENNA - Vector3(0.0, z, 0.16), 0.15, Color(0.45, 0.46, 0.46), 0.5, 0.2)
	_asse(ANTENNA, ANTENNA + Vector3(0, 0.45, 0), 0.016, 0.016, FERRO_A)
	for q in [Vector3(19.2, H2, 0.15), Vector3(21.9, H2 + 0.1, 0.15), Vector3(20.6, Y, 2.0)]: _asse(ANTENNA - Vector3(0, 0.6, 0), q, 0.009, 0.009, FERRO_A)


## Il portale dell'autostrada in fondo al ponte, col cartello che pende, e i lampioni spenti sul guardrail.
func _autostrada() -> void:
	var z := 0.12; for x in [22.10, 25.90]: _asse(Vector3(x, H2, z), Vector3(x, H2 + 1.95, z), 0.10, 0.10, FERRO_A, 0.6, 0.4)
	for y in [1.62, 1.92]: _asse(Vector3(22.1, H2 + y, z), Vector3(25.9, H2 + y, z), 0.05, 0.05, FERRO_A, 0.6, 0.4)
	for i in 10: _asse(Vector3(22.1 + 0.38 * i, H2 + (1.62 if i % 2 else 1.92), z), Vector3(22.48 + 0.38 * i, H2 + (1.92 if i % 2 else 1.62), z), 0.025, 0.025, FERRO_A, 0.6, 0.4)
	var o := Vector3(23.05, H2 + 1.52, z + 0.09); _asse(o + Vector3(-0.70, 0.02, 0), o + Vector3(0.70, -0.03, 0), 0.03, 0.62, VERDE_P, 0.5, 0.1); _quadro("non_aprite", o + Vector3(0, -0.02, 0.025), Vector3.RIGHT, Vector3.DOWN, Vector3.BACK, Vector2(1.24, 0.42), 1.0, 0.8)
	var s := Vector3(24.85, H2 + 1.34, z + 0.09); var g := 0.30; var x := Vector3(cos(g), -sin(g), 0); _asse(s - x * 0.55, s + x * 0.55, 0.03, 0.50, VERDE_P, 0.5, 0.1); _quadro("testa", s + Vector3(0, 0, 0.025), x, x.cross(Vector3.BACK), Vector3.BACK, Vector2(1.0, 0.26), 1.0, 0.8)
	for d in [[Vector3(25.97, H2, 3.6), -1.0, 0.0], [Vector3(22.03, H2, 6.6), 1.0, 0.25]]:   # uno dritto, uno piegato
		var p: Vector3 = d[0]; var k: float = d[1]; var su := p + Vector3(-0.35 * d[2] * 4.0 * k, 1.75 - d[2], d[2]); _tubo(p, su, 0.032, FERRO_A, 0.6, 0.5); _asse(su, su + Vector3(0.55 * k, 0.10 - d[2], 0), 0.035, 0.035, FERRO_A, 0.6, 0.5); _scatola(su + Vector3(0.62 * k, 0.09 - d[2], 0), Vector3(0.24, 0.045, 0.10), 0, Color(0.30, 0.31, 0.31), 0.5, 0.4, 0.6)


## Coni, valigie lasciate, cordoli, il lampeggiante sul furgone, i tombini.
func _strada() -> void:
	for d in [Vector2(9.12, 10.12), Vector2(8.86, 11.02), Vector2(9.10, 13.9), Vector2(17.10, 11.05), Vector2(17.92, 10.06), Vector2(16.96, 9.1), Vector2(20.05, 11.98), Vector2(24.95, 5.05), Vector2(22.95, 4.02)]: _cono(Vector3(d.x, _alto(d), d.y), _caso.randf() < 0.3)
	for d in [[Vector2(5.08, 13.10), 20], [Vector2(5.30, 13.94), -35], [Vector2(2.92, 13.05), 70], [Vector2(23.06, 1.94), 15], [Vector2(26.0 - 0.12, 3.1), 80], [Vector2(12.1, 15.9), 12], [Vector2(10.94, 12.9), -20]]:
		var p := Vector3(d[0].x, _alto(d[0]), d[0].y); var t: Color = [Color(0.27, 0.12, 0.07), Color(0.10, 0.16, 0.22), Color(0.30, 0.25, 0.15)][_caso.randi() % 3]; _scatola(p + Vector3(0, 0.07, 0), Vector3(0.27, 0.13, 0.19), d[1], t, 0.7, 0.0, 0.8); _scatola(p + Vector3(0, 0.07, 0), Vector3(0.03, 0.137, 0.196), d[1], NERO_A, 0.6, 0.2, 0.5)
	for x in 28:   # il cordolo fra strada e marciapiede, scheggiato
		for z in [9.98, 14.02]:
			if _caso.randf() < 0.12 or (z < 10.0 and (x in [22, 23, 24, 25])) or (z > 14.0 and x < 9): continue
			_scatola(Vector3(x + 0.5, Y + 0.02, z), Vector3(0.97, 0.06, 0.10), _caso.randf_range(-1.5, 1.5), _tinta(Color(0.36, 0.33, 0.12) if x in [12, 13, 14] and z > 14.0 else Color(0.25, 0.26, 0.265), 0.14), 0.7, 0.0, 0.8)
	for t in TOMBINI: _tubo(Vector3(t.x, Y - 0.02, t.y), Vector3(t.x, Y + 0.012, t.y), 0.26, Color(0.13, 0.13, 0.135), 0.5, 0.5); for i in 5: _scatola(Vector3(t.x, Y + 0.014, t.y - 0.16 + 0.08 * i), Vector3(0.36 - 0.05 * absi(i - 2), 0.006, 0.022), 0, Color(0.03, 0.03, 0.03), 0.8, 0.2, 0.2)
	var f: Vector3 = MappaPresidio.BLU; _scatola(f - Vector3(0, 0.09, 0), Vector3(0.12, 0.05, 0.62), 0, NERO_A, 0.5, 0.3, 0.4); for k in [-1, 1]: _scatola(f + Vector3(0, -0.035, 0.18 * k), Vector3(0.10, 0.07, 0.24), 0, Color(0.05, 0.13, 0.42), 0.2, 0.0, 0.2)


func _cono(p: Vector3, giu: bool) -> void:
	var su := Vector3(1, 0.24, 0.2).normalized() if giu else Vector3.UP; var o := p + Vector3(0, 0.08 if giu else 0.0, 0)
	if not giu: _scatola(p + Vector3(0, 0.012, 0), Vector3(0.19, 0.024, 0.19), 12, Color(0.10, 0.06, 0.05), 0.8, 0.0, 0.5)
	for i in 6: _tubo(o + su * (0.024 + 0.045 * i), o + su * (0.024 + 0.045 * (i + 1)), 0.070 - 0.010 * i, Color(0.55, 0.55, 0.52) if i in [2, 4] else Color(0.60, 0.15, 0.03), 0.6, 0.0)


## Le scritte: di chi ci sta, e di chi non ce l'ha fatta.
func _scritte() -> void:
	_cartello("ultima", Vector3(12.5, H2 + 0.12, 8.03), Vector3.BACK, Vector2(1.50, 0.66), 4)
	_quadro("morto", Vector3(10.012, Y + 0.72, 17.3), Vector3.FORWARD, Vector3.DOWN, Vector3.RIGHT, Vector2(1.9, 0.92), 0.95, 0.9); _quadro("testa", Vector3(14.45, Y + 0.62, 12.135), Vector3.RIGHT, Vector3.DOWN, Vector3.BACK, Vector2(1.5, 0.34), 0.0, 0.8)
	_quadro("tacche", Vector3(12.055, 0.62, 18.6), Vector3.FORWARD, Vector3.DOWN, Vector3.RIGHT, Vector2(0.6, 0.6), 0.9, 0.9); _quadro("non_aprite", Vector3(14.945, 0.72, 18.3), Vector3.BACK, Vector3.DOWN, Vector3.LEFT, Vector2(1.5, 0.38), 1.0, 0.9)
	for d in [[Vector3(12.055, 0.74, 17.6), Vector3.RIGHT, "disperso", 0.36], [Vector3(12.055, 0.66, 18.02), Vector3.RIGHT, "disperso", 0.34], [Vector3(14.945, 0.76, 17.3), Vector3.LEFT, "avviso", 0.40], [Vector3(20.5, Y + 0.60, 19.09), Vector3.BACK, "avviso", 0.42], [Vector3(21.4, Y + 0.55, 19.09), Vector3.BACK, "disperso", 0.34], [Vector3(21.8, Y + 0.58, 19.09), Vector3.BACK, "disperso", 0.36], [Vector3(1.5, Y + 0.52, 14.085), Vector3.BACK, "avviso", 0.42], [Vector3(6.4, Y + 0.52, 14.085), Vector3.BACK, "disperso", 0.36]]:
		_quadro(d[2], d[0], Vector3.UP.cross(d[1]), Vector3.DOWN, d[1], Vector2(d[3], d[3]), 1.0, 0.85)
	_quadro("raffica", Vector3(0.9, Y + 0.5, 13.915), Vector3.LEFT, Vector3.DOWN, Vector3.FORWARD, Vector2(0.9, 0.7), 1.0, 0.8); _quadro("raffica", Vector3(6.5, Y + 0.5, 13.915), Vector3.LEFT, Vector3.DOWN, Vector3.FORWARD, Vector2(0.9, 0.7), 1.0, 0.8)


## Erba alta dove nessuno passa da mesi: prato, piedi dei muri, crepe del marciapiede. E l'edera sul contenitore e in farmacia.
func _verde() -> void:
	for y in 20: for x in 28:
		var c := Vector2i(x, y); var z := _p_m._zona(c); if _m.board.quota(c) % 2 == 1 or _m.board.ponti.has(c): continue
		var quanti := _caso.randi_range(2, 4) if z == MappaPresidio.Z.ERBA else (1 if z in [MappaPresidio.Z.MARCIAPIEDE, MappaPresidio.Z.CAMPO] and _caso.randf() < 0.5 else 0)
		for i in quanti:   # sui bordi della casella: in mezzo ci sta la gente
			var a := _caso.randf_range(0.04, 0.96); var b := _caso.randf_range(0.03, 0.20); if _caso.randf() < 0.5: b = 1.0 - b
			var p := Vector2(a, b) if _caso.randf() < 0.5 else Vector2(b, a); _ciuffo(Vector3(x + p.x, _alto(Vector2(x + 0.5, y + 0.5)) - 0.02, y + p.y), _caso.randf_range(0.09, 0.24))
	for w in _m.muri:
		if w[3] == "porta" or w[2] in ["autobus", "casa"]: continue
		var a: Vector2i = w[0]; var b: Vector2i = w[1]; var n := Vector3(b.x - a.x, 0, b.y - a.y); var l := Vector3(absf(n.z), 0, absf(n.x)); var c := Vector3(a.x + b.x, 0, a.y + b.y) / 2 + Vector3(0.5, Y - 0.02, 0.5)
		for lato in [[a, -1.0], [b, 1.0]]:
			if not _m.board.in_bounds(lato[0]) or _p_m._zona(lato[0]) in [MappaPresidio.Z.FARMACIA, MappaPresidio.Z.OFFICINA]: continue
			for i in _caso.randi_range(1, 4): _ciuffo(c + n * lato[1] * _caso.randf_range(0.13, 0.22) + l * _caso.randf_range(-0.48, 0.48), _caso.randf_range(0.12, 0.30))
	_edera(Vector3(8.0, Y + 1.32, 19.01), Vector3.RIGHT, Vector3.BACK, 1.1, 0.95); _edera(Vector3(7.99, Y + 1.32, 15.2), Vector3.BACK, Vector3.LEFT, 1.9, 1.0); _edera(Vector3(22.4, Y + 0.95, 19.10), Vector3.RIGHT, Vector3.BACK, 2.4, 0.75); _edera(Vector3(0.6, Y + 0.93, 14.10), Vector3.RIGHT, Vector3.BACK, 1.8, 0.7)
	_edera(Vector3(8.4, H3 + 0.25, 3.03), Vector3.RIGHT, Vector3.BACK, 0.9, 0.9); _edera(Vector3(22.55, H2 - 0.2, 6.9), Vector3.BACK, Vector3.LEFT, 0.9, 0.7)


## Foglie che pendono da un bordo: fitte in alto, rade in basso.
func _edera(o: Vector3, l: Vector3, n: Vector3, lungo: float, alto: float) -> void:
	for i in int(lungo * 9.0):
		var x := lungo * _caso.randf(); var giu := alto * _caso.randf_range(0.25, 1.0); var q := 0.0
		while q < giu:
			var p := o + l * (x + 0.05 * sin(q * 9.0 + i)) - Vector3(0, q, 0) + n * _caso.randf_range(0.012, 0.045); var g := _caso.randf_range(0.03, 0.055) * (1.15 - 0.5 * q / alto); var t := _tinta(Color(0.085, 0.135, 0.055).lerp(Color(0.17, 0.17, 0.07), _caso.randf() * 0.5), 0.25); var k := _vp.size(); var a := _caso.randf() * TAU
			var u := l * cos(a) + Vector3.UP * sin(a); var v := l * -sin(a) + Vector3.UP * cos(a)
			for w: Vector3 in [p - u * g, p - v * g * 0.6 + n * 0.012, p + u * g, p + v * g * 0.6 + n * 0.012]: _vp.append(w); _vn.append((n + Vector3.UP * 0.4).normalized()); _vuv.append(Vector2(0.7, 0)); _vuv2.append(Vector2(0, 0)); _vc.append(Color(t, 0.92))
			_vi.append_array([k, k + 1, k + 2, k, k + 2, k + 3, k, k + 2, k + 1, k, k + 3, k + 2]); q += _caso.randf_range(0.05, 0.09)


## Pezzi di ponte e di muro caduti, ai bordi delle caselle.
func _calcinacci() -> void:
	for d in [[Rect2(22.1, 4.1, 3.8, 0.8), H2, 26], [Rect2(22.1, 6.0, 3.8, 0.9), H2, 22], [Rect2(21.7, 8.9, 4.6, 0.9), Y, 26], [Rect2(26.0, 2.6, 1.8, 6.0), Y, 34], [Rect2(20.1, 2.2, 1.8, 6.4), Y, 34], [Rect2(20.1, 19.05, 6.8, 0.8), Y, 24], [Rect2(8.0, 3.05, 5.8, 0.25), H2, 14]]:
		var r: Rect2 = d[0]
		for i in int(d[2]):
			var p := Vector2(_caso.randf_range(r.position.x, r.end.x), _caso.randf_range(r.position.y, r.end.y)); var f := p - p.floor(); if minf(minf(f.x, 1.0 - f.x), minf(f.y, 1.0 - f.y)) > 0.26: continue
			var g := _caso.randf_range(0.05, 0.15); _asse(Vector3(p.x, d[1] + g * 0.2, p.y), Vector3(p.x, d[1] + g * 0.2, p.y) + Vector3(_caso.randf_range(-1, 1), _caso.randf_range(-0.3, 0.3), _caso.randf_range(-1, 1)).normalized() * g * 1.4, g, g * 0.6, _tinta(Color(0.27, 0.275, 0.28), 0.25), 0.9)
