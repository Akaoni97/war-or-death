class_name ComandoMuri
extends Node3D
## La casa e il cortile del Comando (tavola di Nicholas, 27/12/2026): solo cio che sta fermo. Tutto finisce in pochi pezzi uniti, uno per zona e materiale, cosi si disegna in un attimo.
## Ogni zona ha il suo strato di luce: la lampada di una stanza illumina quella e basta.

enum T { INTONACO, PIETRA, ASSI, COPPI, TERRA, LEGNO, TINTA, MATTONI, PINO, BANDIERA }
enum Z { FUORI, ARMERIA, MAGAZZINO, CAMERATA, UFFICIO }
const PIANO := 2.25              # altezza di un piano
const DAVANTI := 1.9             # la facciata
const FONDO := -1.9              # il muro dietro
const TAGLIO := 1.15             # fin dove arriva il piano di sopra, aperto davanti
const SU := PIANO + 0.13         # dove si cammina di sopra
const GIU := 0.13

var zona := Z.FUORI
var ombra := true
var _pezzi := {}                 # [zona, tipo, ombra] -> {v, n, c, u}
static var _materiali := {}


static func strato(z: int) -> int: return 1 << z


static func materiale(t: int) -> ShaderMaterial:
	if not _materiali.has(t):
		var m := ShaderMaterial.new(); m.shader = preload("res://interfaccia/comando/muri.gdshader"); m.set_shader_parameter("tipo", t)
		if t == T.BANDIERA: m.set_shader_parameter("stemma", preload("res://interfaccia/comando/stemma.png"))
		_materiali[t] = m
	return _materiali[t]


# --- mattoni da costruzione

func _dove(t: int) -> Dictionary:
	var k := [zona, t, ombra]
	if not _pezzi.has(k): _pezzi[k] = {v = PackedVector3Array(), n = PackedVector3Array(), c = PackedColorArray(), u = PackedVector2Array()}
	return _pezzi[k]


func _tre(p: Dictionary, q: Array, n: Vector3, c: Color, u := [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]) -> void:
	var giusto: bool = (q[1] - q[0]).cross(q[2] - q[0]).dot(n) < 0.0   # il davanti di una faccia e in senso orario: se no la luce arriva dal lato sbagliato
	for i: int in ([0, 1, 2] if giusto else [0, 2, 1]): p.v.append(q[i]); p.n.append(n); p.c.append(c); p.u.append(u[i])


const FACCE := [[0, 1, 3, 2], [4, 6, 7, 5], [0, 4, 5, 1], [2, 3, 7, 6], [0, 2, 6, 4], [1, 5, 7, 3]]

## Un blocco: centro, misure, giro in gradi.
func blocco(centro: Vector3, mis: Vector3, t: int, c := Color(0.6, 0.6, 0.6), giro := Vector3.ZERO) -> void:
	_scatola(Transform3D(Basis.from_euler(giro * PI / 180.0), centro), mis, t, c)


func _scatola(dove: Transform3D, mis: Vector3, t: int, c: Color) -> void:
	var p := _dove(t); var l := c.srgb_to_linear(); var a: Array[Vector3] = []
	for i in 8: a.append(dove * (Vector3(-0.5 if i & 4 == 0 else 0.5, -0.5 if i & 2 == 0 else 0.5, -0.5 if i & 1 == 0 else 0.5) * mis))
	var m := dove.origin
	for f: Array in FACCE:
		var n := ((a[f[0]] + a[f[2]]) / 2 - m).normalized(); _tre(p, [a[f[0]], a[f[1]], a[f[2]]], n, l); _tre(p, [a[f[0]], a[f[2]], a[f[3]]], n, l)


## Da uno spigolo all'altro.
func da_a(a: Vector3, b: Vector3, t: int, c := Color(0.6, 0.6, 0.6)) -> void: blocco((a + b) / 2, (b - a).abs(), t, c)


func trave(a: Vector3, b: Vector3, s := 0.13, c := Color(0.34, 0.21, 0.12)) -> void:
	var d := (b - a).normalized(); _scatola(Transform3D(Basis.looking_at(d, Vector3.UP if absf(d.y) < 0.95 else Vector3.RIGHT), (a + b) / 2), Vector3(s, s, a.distance_to(b)), T.ASSI, c)


## Una falda di coppi: a, b sulla gronda; c, d sul colmo. Sotto c'e l'assito.
func falda(a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	var su := (b - a).cross(d - a).normalized(); if su.y < 0: su = -su
	var file := maxi(2, int(a.distance_to(b) * 5.5)); var corsi := maxi(2, int(((a + b) / 2).distance_to((c + d) / 2) * 3.6)); var p := _dove(T.COPPI); const LATI := 4
	for i in file * LATI:
		var u0 := i / float(file * LATI); var u1 := (i + 1) / float(file * LATI); var h0 := sin(fposmod(u0 * file, 1.0) * PI) * 0.055; var h1 := 0.0 if i % LATI == LATI - 1 else sin(fposmod(u1 * file, 1.0) * PI) * 0.055
		var g0 := a.lerp(b, u0); var g1 := a.lerp(b, u1); var k0 := d.lerp(c, u0); var k1 := d.lerp(c, u1); var x0 := u0 * file; var x1 := u1 * file - 0.001
		for j in corsi:
			var v0 := j / float(corsi); var v1 := (j + 1) / float(corsi)
			var q := [g0.lerp(k0, v0) + su * (h0 + 0.045), g1.lerp(k1, v0) + su * (h1 + 0.045), g1.lerp(k1, v1) + su * h1, g0.lerp(k0, v1) + su * h0]
			var n: Vector3 = (q[1] - q[0]).cross(q[3] - q[0]).normalized(); if n.dot(su) < 0: n = -n
			_tre(p, [q[0], q[1], q[2]], n, Color.WHITE, [Vector2(x0, j), Vector2(x1, j), Vector2(x1, j + 0.99)]); _tre(p, [q[0], q[2], q[3]], n, Color.WHITE, [Vector2(x0, j), Vector2(x1, j + 0.99), Vector2(x0, j + 0.99)])
	var sotto := _dove(T.ASSI); var l := Color(0.26, 0.17, 0.10).srgb_to_linear(); var g := su * 0.03
	_tre(sotto, [a - g, b - g, c - g], -su, l); _tre(sotto, [a - g, c - g, d - g], -su, l)


func pino(p: Vector3, h: float) -> void:
	var r := RandomNumberGenerator.new(); r.seed = int(p.x * 131 + p.z * 17); trave(p, p + Vector3(0, h * 0.9, 0), 0.13, Color(0.2, 0.13, 0.08)); var dove := _dove(T.PINO)
	for i in 230:
		var k := pow(i / 230.0, 0.85); var y := h * (0.12 + 0.88 * k); var l := ((1.0 - k) * h * 0.30 + 0.07) * r.randf_range(0.75, 1.15); var a := i * 2.39996 + r.randf() * 0.4
		var v := Vector3(cos(a), 0, sin(a)); var s := v.cross(Vector3.UP); var punta := p + Vector3(0, y - l * 0.42, 0) + v * l; var base := p + Vector3(0, y + 0.05, 0)
		for lato: float in [-1.0, 1.0]: _tre(dove, [base, base.lerp(punta, 0.6) + s * (0.05 + l * 0.20) * lato - Vector3(0, 0.07, 0), punta], (Vector3.UP * 0.8 + v * 0.6 + s * lato * 0.3).normalized(), Color.WHITE)


## Finito di costruire: ogni mucchio diventa un pezzo solo.
func chiudi() -> void:
	for k: Array in _pezzi:
		var p: Dictionary = _pezzi[k]; var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = p.v; a[Mesh.ARRAY_NORMAL] = p.n; a[Mesh.ARRAY_COLOR] = p.c; a[Mesh.ARRAY_TEX_UV] = p.u
		var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); var n := MeshInstance3D.new(); n.mesh = m; n.material_override = materiale(k[1]); n.layers = strato(k[0])
		if not k[2]: n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(n)
	_pezzi.clear()


# --- la casa

func costruisci() -> void: _terreno(); _muri(); _tetto(); _facciata(); _arredi(); _cortile(); chiudi(); _bandiera()


func _terreno() -> void:
	zona = Z.FUORI; da_a(Vector3(-10.5, -0.75, -5.0), Vector3(10.5, -0.02, 8.4), T.TERRA)
	for z: float in [-5.25, 8.65]: blocco(Vector3(0, -0.62, z), Vector3(21.9, 0.75, 0.45), T.LEGNO); blocco(Vector3(0, -0.22, z - signf(z) * 0.05), Vector3(21.6, 0.08, 0.3), T.LEGNO)
	for x: float in [-10.75, 10.75]: blocco(Vector3(x, -0.62, 1.7), Vector3(0.45, 0.75, 14.35), T.LEGNO); blocco(Vector3(x - signf(x) * 0.05, -0.22, 1.7), Vector3(0.3, 0.08, 14.0), T.LEGNO)
	var r := RandomNumberGenerator.new(); r.seed = 5; ombra = false
	for i in 260:
		var p := Vector3(r.randf_range(-10.2, 10.2), 0, r.randf_range(2.3, 8.1))
		if absf(p.x - 4.2) < 0.9 and r.randf() < 0.8: continue
		if i % 3 == 0: blocco(p, Vector3(r.randf_range(0.05, 0.16), r.randf_range(0.04, 0.09), r.randf_range(0.05, 0.14)), T.PIETRA, Color.WHITE, Vector3(r.randf() * 30, r.randf() * 360, 0)); continue
		for k in 5: blocco(p + Vector3(r.randf_range(-0.1, 0.1), 0.05, r.randf_range(-0.1, 0.1)), Vector3(0.012, r.randf_range(0.10, 0.24), 0.012), T.TINTA, Color(0.17, 0.21, 0.08), Vector3(r.randf_range(-22, 22), r.randf() * 360, r.randf_range(-22, 22)))
	ombra = true; blocco(Vector3(0, -0.60, 8.90), Vector3(5.4, 0.46, 0.04), T.TINTA, Color(0.30, 0.22, 0.10))


const VERDINO := Color(0.42, 0.44, 0.38)
const CREMA := Color(0.47, 0.43, 0.35)
const FUORI := Color(0.50, 0.44, 0.33)

func _muri() -> void:
	const S := 0.16; const H := PIANO; const HH := PIANO * 2; const F := FONDO
	zona = Z.FUORI; da_a(Vector3(-7.2, -0.1, F - 0.2), Vector3(7.2, 0.1, DAVANTI + 0.12), T.PIETRA); da_a(Vector3(-7.1, 0.1, F), Vector3(-6.94, HH, DAVANTI), T.INTONACO, FUORI)
	for x: float in [-3.48, 6.94]: da_a(Vector3(x + (0.0 if x < 0 else 0.08), 0.1, F), Vector3(x + (0.08 if x < 0 else 0.16), HH, DAVANTI if x < 0 else TAGLIO), T.INTONACO, FUORI)
	da_a(Vector3(7.02, 0.1, TAGLIO), Vector3(7.1, H - 0.3, DAVANTI - 0.2), T.INTONACO, FUORI); da_a(Vector3(-7.1, 0.1, F - S), Vector3(7.1, HH, F - S / 2), T.INTONACO, FUORI)
	# ogni stanza ha i suoi quattro lati, sul suo strato: [zona, x, x, pavimento, soffitto, tinta, muro destro fin dove]
	for q: Array in [[Z.ARMERIA, -3.40, 1.40, 0.1, H, VERDINO, DAVANTI - 0.25], [Z.MAGAZZINO, 1.40, 7.02, 0.1, H, VERDINO, DAVANTI - 0.2], [Z.CAMERATA, -3.40, 3.20, H, HH, CREMA, TAGLIO - 0.15], [Z.UFFICIO, 3.20, 7.02, H, HH, CREMA, TAGLIO]]:
		zona = q[0]; var giu: float = q[3]; var su: float = q[4]
		da_a(Vector3(q[1], giu, F - S / 2), Vector3(q[2], su, F), T.INTONACO, q[5]); da_a(Vector3(q[1], giu, F), Vector3(q[1] + 0.08, su, DAVANTI - 0.25 if giu < 1.0 else TAGLIO - 0.15), T.INTONACO, q[5]); da_a(Vector3(q[2] - 0.08, giu, F), Vector3(q[2], su, q[6]), T.INTONACO, q[5])
		if giu < 1.0:   # pavimento e soffitto con le travi
			da_a(Vector3(q[1], 0.1, F), Vector3(q[2], GIU, DAVANTI), T.ASSI if zona == Z.ARMERIA else T.PIETRA, Color(0.30, 0.21, 0.13)); da_a(Vector3(q[1], H - 0.10, F), Vector3(q[2], H - 0.02, TAGLIO - 0.22), T.INTONACO, Color(0.40, 0.38, 0.33))
			var t: float = q[1] + 0.40
			while t < q[2] - 0.1: da_a(Vector3(t, H - 0.22, F), Vector3(t + 0.12, H - 0.08, TAGLIO + 0.08 + 0.12 * sin(t * 7.0)), T.ASSI, Color(0.25, 0.16, 0.09)); t += 0.82
	zona = Z.ARMERIA; da_a(Vector3(-3.3, GIU, F), Vector3(1.32, 0.60, F + 0.02), T.TINTA, Color(0.17, 0.21, 0.17))
	zona = Z.MAGAZZINO; da_a(Vector3(1.5, GIU, F), Vector3(6.94, 0.95, F + 0.02), T.TINTA, Color(0.19, 0.20, 0.21))
	zona = Z.CAMERATA; da_a(Vector3(-3.3, SU, F), Vector3(3.1, H + 0.95, F + 0.02), T.TINTA, Color(0.20, 0.22, 0.17))
	zona = Z.UFFICIO; da_a(Vector3(3.3, SU, F), Vector3(6.94, H + 1.0, F + 0.02), T.ASSI, Color(0.27, 0.17, 0.10))
	# il pavimento di sopra, spezzato davanti
	var r := RandomNumberGenerator.new(); r.seed = 3; var x := -3.32
	while x < 6.94:
		var l := minf(r.randf_range(0.22, 0.40), 6.96 - x); zona = Z.CAMERATA if x < 3.2 else Z.UFFICIO; da_a(Vector3(x, H - 0.02, F), Vector3(x + l - 0.012, SU, TAGLIO + r.randf_range(-0.16, 0.18)), T.ASSI, Color(0.33, 0.23, 0.14)); x += l + 0.001
	# mattoni a vista dove il muro e tagliato
	for k in 16:
		var y := 0.2 + k * 0.27; var sotto := y < H - 0.3; var tagli := [[Z.FUORI, 7.02, DAVANTI - 0.2 if sotto else TAGLIO]]
		if sotto: tagli.append([Z.ARMERIA, 1.40, DAVANTI - 0.25])
		elif y > H + 0.2: tagli.append([Z.CAMERATA, 3.20, TAGLIO - 0.15])
		for t: Array in tagli: zona = t[0]; blocco(Vector3(t[1], y, t[2]), Vector3(0.18, r.randf_range(0.12, 0.25), r.randf_range(0.06, 0.30)), T.MATTONI)


func _tetto() -> void:
	const G := PIANO * 2 + 0.02; const C := G + 1.35; const D := FONDO - 0.55; const A := DAVANTI + 0.55; zona = Z.FUORI
	da_a(Vector3(-3.4, G - 0.06, FONDO), Vector3(7.0, G, FONDO + 0.3), T.ASSI, Color(0.25, 0.16, 0.09))
	falda(Vector3(-7.6, G, D), Vector3(7.6, G, D), Vector3(5.2, C, 0), Vector3(-5.2, C, 0)); falda(Vector3(-7.6, G, A), Vector3(-7.6, G, D), Vector3(-5.2, C, 0), Vector3(-5.2, C, 0.001))
	falda(Vector3(-7.6, G, A), Vector3(-3.1, G, A), Vector3(-3.1, C, 0), Vector3(-5.2, C, 0)); falda(Vector3(7.6, G, D), Vector3(7.6, G, 0.1), Vector3(5.2, C, 0), Vector3(5.2, C, -0.001))
	for t: float in [-3.1, -1.0, 1.1, 3.2, 5.1]:   # le capriate
		zona = Z.CAMERATA if t < 3.3 else Z.UFFICIO; var f := DAVANTI + 0.3 if t < -3.0 else TAGLIO + 0.1
		trave(Vector3(t, G + 0.04, FONDO), Vector3(t, G + 0.04, f)); trave(Vector3(t, G + 0.04, FONDO - 0.3), Vector3(t, C - 0.1, 0)); trave(Vector3(t, C - 0.1, 0), Vector3(t, G + 0.04, f + 0.25)); trave(Vector3(t, G, 0), Vector3(t, C - 0.1, 0), 0.11)
		trave(Vector3(t, G + 0.1, 0), Vector3(t, G + 0.72, -0.95), 0.09); trave(Vector3(t, G + 0.1, 0), Vector3(t, G + 0.72, 0.85), 0.09)
	zona = Z.FUORI; trave(Vector3(-3.1, C - 0.12, 0), Vector3(5.2, C - 0.12, 0), 0.14); trave(Vector3(-3.1, G + 0.72, 0.82), Vector3(5.1, G + 0.72, 0.82), 0.09)
	for k in 26: blocco(Vector3(-5.1 + k * 0.41, C + 0.04, 0), Vector3(0.43, 0.15, 0.17), T.TINTA, Color(0.36, 0.16, 0.09), Vector3(45, 0, 0)); blocco(Vector3(-5.1 + k * 0.41, C + 0.055, 0), Vector3(0.40, 0.16, 0.16), T.TINTA, Color(0.33, 0.15, 0.085))
	for c: Array in [[-5.6, -0.9], [4.6, -1.0]]: da_a(Vector3(c[0], G + 0.3, c[1]), Vector3(c[0] + 0.5, G + 1.75, c[1] + 0.5), T.MATTONI); da_a(Vector3(c[0] - 0.07, G + 1.75, c[1] - 0.07), Vector3(c[0] + 0.57, G + 1.84, c[1] + 0.57), T.PIETRA)
	var p := Vector3(-2.2, G + 0.9, -1.0); const FERRO := Color(0.12, 0.12, 0.12); trave(p, p + Vector3(0, 2.0, 0), 0.035, FERRO)
	for i in 4: trave(p + Vector3(-0.4 + 0.06 * i, 1.4 + 0.16 * i, 0), p + Vector3(0.4 - 0.06 * i, 1.4 + 0.16 * i, 0), 0.02, FERRO)


func _finestra(x: float, y: float) -> void:
	const Q := DAVANTI + 0.09; const LEGNO := Color(0.16, 0.10, 0.06); blocco(Vector3(x, y, Q - 0.02), Vector3(0.78, 1.0, 0.06), T.TINTA, Color(0.36, 0.33, 0.28)); blocco(Vector3(x, y, Q + 0.02), Vector3(0.60, 0.84, 0.02), T.TINTA, Color(0.03, 0.04, 0.05))
	blocco(Vector3(x, y, Q + 0.04), Vector3(0.035, 0.84, 0.02), T.TINTA, LEGNO); blocco(Vector3(x, y + 0.1, Q + 0.04), Vector3(0.60, 0.035, 0.02), T.TINTA, LEGNO); blocco(Vector3(x, y - 0.53, Q + 0.05), Vector3(0.92, 0.07, 0.18), T.PIETRA)
	for k: float in [-1.0, 1.0]:
		var o := Transform3D(Basis(Vector3.UP, deg_to_rad(-14 * k)), Vector3(x + 0.58 * k, y, Q + 0.06)); _scatola(o, Vector3(0.36, 0.96, 0.045), T.TINTA, Color(0.085, 0.13, 0.09))
		for i in 8: _scatola(o * Transform3D(Basis(Vector3.RIGHT, 0.42), Vector3(0, -0.38 + i * 0.108, 0.03)), Vector3(0.28, 0.05, 0.03), T.TINTA, Color(0.12, 0.18, 0.12))


func _facciata() -> void:
	zona = Z.FUORI; const H := PIANO; const F := DAVANTI; const PORTA := Color(0.12, 0.19, 0.13)
	da_a(Vector3(-7.1, 0.1, F), Vector3(-3.32, H * 2, F + 0.1), T.INTONACO, FUORI); da_a(Vector3(-7.14, 0, F), Vector3(-3.30, 0.55, F + 0.16), T.PIETRA); da_a(Vector3(-7.12, H - 0.06, F), Vector3(-3.32, H + 0.06, F + 0.15), T.PIETRA)
	for i in 9: da_a(Vector3(-7.16, 0.1 + i * 0.5, F - 0.1), Vector3(-6.82 if i % 2 else -6.92, 0.53 + i * 0.5, F + 0.17), T.PIETRA)
	_finestra(-6.05, H + 1.12); _finestra(-4.25, H + 1.12); _finestra(-6.2, 1.30)
	da_a(Vector3(-5.05, 0.1, F + 0.08), Vector3(-3.75, 1.88, F + 0.2), T.PIETRA); da_a(Vector3(-4.88, 0.1, F + 0.19), Vector3(-3.92, 1.72, F + 0.23), T.ASSI, PORTA); da_a(Vector3(-4.41, 0.1, F + 0.2), Vector3(-4.39, 1.72, F + 0.245), T.TINTA, Color(0.03, 0.03, 0.03)); blocco(Vector3(-4.28, 0.9, F + 0.25), Vector3(0.05, 0.14, 0.04), T.TINTA, Color(0.5, 0.38, 0.14))
	da_a(Vector3(-5.25, 0, F + 0.1), Vector3(-3.55, 0.1, F + 0.8), T.PIETRA); da_a(Vector3(-5.1, 0.1, F + 0.1), Vector3(-3.7, 0.16, F + 0.5), T.PIETRA)


## Pannelli, scaffali e targhe: vuoti. Le cose vere ce le mette comando_scena.gd.
const SCAFFALI := [1.72, 3.52]   # dove comincia ognuno
const CAMPATA := 0.82
const RIPIANI := [0.30, 0.84, 1.38]
## Le brande: cinque, o sei un po' piu vicine quando si gioca in tre.
const LETTI := -2.75
static func passo_letti() -> float: return 1.18 if Battle.IN_SQUADRA < 6 else 0.99

func _arredi() -> void:
	const F := FONDO; zona = Z.ARMERIA; da_a(Vector3(-3.18, 0.64, F), Vector3(0.10, 1.86, F + 0.05), T.ASSI, Color(0.36, 0.25, 0.15)); da_a(Vector3(0.24, 0.64, F), Vector3(1.26, 1.86, F + 0.05), T.ASSI, Color(0.36, 0.25, 0.15))
	zona = Z.MAGAZZINO; const FERRO := Color(0.10, 0.17, 0.27)
	for x: float in SCAFFALI:
		for k in 3: for z: float in [F + 0.06, F + 0.60]: da_a(Vector3(x + CAMPATA * k - 0.025, GIU, z - 0.025), Vector3(x + CAMPATA * k + 0.025, 1.98, z + 0.025), T.TINTA, FERRO)
		for y: float in RIPIANI: da_a(Vector3(x, y - 0.03, F + 0.05), Vector3(x + CAMPATA * 2, y, F + 0.62), T.ASSI, Color(0.36, 0.26, 0.17)); da_a(Vector3(x, y - 0.075, F + 0.60), Vector3(x + CAMPATA * 2, y - 0.005, F + 0.63), T.TINTA, Color(0.55, 0.24, 0.06))
	zona = Z.CAMERATA
	var passo := passo_letti(); var mezzo := 0.16 if Battle.IN_SQUADRA < 6 else 0.10
	for i in Battle.IN_SQUADRA - 1: da_a(Vector3(LETTI + (i + 0.5) * passo - mezzo - 0.04, SU, F), Vector3(LETTI + (i + 0.5) * passo + mezzo - 0.04, SU + 0.62, F + 0.34), T.ASSI, Color(0.29, 0.20, 0.12))
	zona = Z.UFFICIO; da_a(Vector3(4.20, SU + 0.92, F), Vector3(5.92, SU + 1.78, F + 0.04), T.ASSI, Color(0.40, 0.28, 0.16))
	for q: Array in [[4.16, 5.96, 0.88, 0.94], [4.16, 5.96, 1.76, 1.82]]: da_a(Vector3(q[0], SU + q[2], F), Vector3(q[1], SU + q[3], F + 0.06), T.ASSI, Color(0.24, 0.15, 0.08))


func _cortile() -> void:
	zona = Z.FUORI; const M := 7.7
	for q: Array in [[-10.1, 2.6], [5.8, 10.1]]: da_a(Vector3(q[0], -0.05, M), Vector3(q[1], 0.62, M + 0.28), T.PIETRA); da_a(Vector3(q[0], 0.62, M - 0.05), Vector3(q[1], 0.70, M + 0.33), T.PIETRA)
	for x: float in [-10.0, -5.9, -1.7, 2.6, 5.8, 10.0]: blocco(Vector3(x, 0.42, M + 0.14), Vector3(0.42, 0.98, 0.42), T.PIETRA); blocco(Vector3(x, 0.95, M + 0.14), Vector3(0.52, 0.10, 0.52), T.PIETRA)
	for x: float in [-10.1, 9.82]: da_a(Vector3(x, -0.05, -4.7), Vector3(x + 0.28, 0.95, M), T.PIETRA); da_a(Vector3(x - 0.05, 0.95, -4.7), Vector3(x + 0.33, 1.03, M), T.PIETRA)
	da_a(Vector3(-10.1, -0.05, -4.8), Vector3(10.1, 1.1, -4.5), T.PIETRA)
	var g := Vector3(1.75, 0, 6.75); const V := Color(0.20, 0.25, 0.16); blocco(g + Vector3(0, 0.85, -0.40), Vector3(0.86, 1.7, 0.05), T.ASSI, V)   # la garitta
	for k: float in [-1.0, 1.0]: blocco(g + Vector3(0.42 * k, 0.85, 0), Vector3(0.05, 1.7, 0.85), T.ASSI, V)
	blocco(g + Vector3(0, 1.78, 0.05), Vector3(1.12, 0.07, 1.12), T.ASSI, Color(0.13, 0.13, 0.12), Vector3(7, 0, 0))
	blocco(Vector3(5.62, 0.62, M - 0.25), Vector3(0.16, 1.25, 0.16), T.TINTA, Color(0.10, 0.10, 0.10))   # il palo della sbarra
	for i in 3: blocco(ASTA + Vector3(0, 0.08 + 0.16 * i, 0), Vector3(1.2 - 0.32 * i, 0.17, 1.2 - 0.32 * i), T.PIETRA)
	trave(ASTA + Vector3(0, 0.4, 0), ASTA + Vector3(0, 5.3, 0), 0.07, Color(0.55, 0.52, 0.45)); da_a(Vector3(-2.75, 0, 5.35), Vector3(-1.0, 0.30, 5.62), T.ASSI, Color(0.27, 0.19, 0.12))
	for q: Array in [[-9.1, -2.6, 4.4], [-8.4, -3.9, 5.2], [8.7, -1.8, 4.8], [9.2, 0.6, 3.7], [8.3, -3.8, 5.6], [-9.2, 1.0, 3.3]]: pino(Vector3(q[0], 0, q[1]), q[2])


const ASTA := Vector3(-8.2, 0, 4.2)
const PERNO := Vector3(5.62, 1.05, 7.45)

## La sbarra sta da sola perche si alza e si abbassa (viaggio.gd): qui e distesa verso destra, col perno nell'origine.
func costruisci_sbarra() -> void:
	for i in 10: blocco(Vector3(0.15 + i * 0.30, 0, 0), Vector3(0.30, 0.085, 0.07), T.TINTA, Color(0.52, 0.07, 0.04) if i % 2 else Color(0.62, 0.60, 0.54))
	blocco(Vector3(-0.22, 0, 0), Vector3(0.30, 0.20, 0.13), T.TINTA, Color(0.12, 0.12, 0.12)); chiudi()


## Lo stemma e nostro: nessun esercito vero.
func _bandiera() -> void:
	var f := PlaneMesh.new(); f.size = Vector2(1.7, 1.1); f.subdivide_width = 24; f.subdivide_depth = 6; f.orientation = PlaneMesh.FACE_Z; var n := MeshInstance3D.new(); n.mesh = f; n.material_override = materiale(T.BANDIERA); n.position = ASTA + Vector3(0.89, 4.65, 0); add_child(n)
	var q := QuadMesh.new(); q.size = Vector2(0.62, 0.62); var m := StandardMaterial3D.new(); m.albedo_texture = preload("res://interfaccia/comando/stemma.png"); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR; var s := MeshInstance3D.new(); s.mesh = q; s.material_override = m; s.position = Vector3(-4.4, 2.13, DAVANTI + 0.2); add_child(s)
