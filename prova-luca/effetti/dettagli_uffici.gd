class_name DettagliUffici
extends DettagliSupermercato
## Gli uffici vissuti e poi sfondati: insegne, finestre rotte, fogli ovunque, porte scardinate, calcinacci, neon, ascensore guasto.
## Due oggetti in tutto: i disegni piatti e i pezzi in rilievo. Solo immagini, niente che brilli a terra. Texture: strumenti/uffici_texture.py.

const TEX_UFFICI := preload("res://effetti/texture/uffici.png")
const NUOVI_UFFICI := {insegna = Rect2(0, 4, 4, 1), stemma = Rect2(0, 5, 2, 2), archivio = Rect2(2, 5, 1, 0.5), riunioni = Rect2(3, 5, 1, 0.5), openspace = Rect2(2, 5.5, 1, 0.5), reception = Rect2(3, 5.5, 1, 0.5), scale = Rect2(2, 6, 1, 0.5), direzione = Rect2(3, 6, 1, 0.5), guasto = Rect2(2, 6.5, 1, 0.5), ascensore = Rect2(3, 6.5, 1, 0.5),
	fogli = Rect2(0, 7, 1, 1), lavagna = Rect2(1, 7, 2, 1), crepa = Rect2(3, 7, 1, 1), finestra0 = Rect2(0, 8, 2, 1), finestra1 = Rect2(2, 8, 2, 1), bacheca = Rect2(0, 9, 1, 1), quadro0 = Rect2(1, 9, 1, 1), quadro1 = Rect2(2, 9, 1, 1), orologio = Rect2(3, 9, 1, 1),
	calcinacci = Rect2(0, 10, 2, 2), alone = Rect2(2, 10, 1, 1), vetri = Rect2(3, 10, 1, 1), soffitto = Rect2(2, 11, 1, 1), cartella = Rect2(3, 11, 1, 1)}

const GRANDI := [
	["stemma", Vector2(9.0, 10.9), Vector2(2.3, 2.3), 0, 0.85], ["calcinacci", Vector2(8.0, 2.0), Vector2(2.6, 2.6), 20, 1.0], ["calcinacci", Vector2(16.0, 14.0), Vector2(2.6, 2.6), 200, 1.0], ["calcinacci", Vector2(3.2, 3.2), Vector2(2.6, 2.6), 90, 1.0], ["calcinacci", Vector2(20.8, 12.8), Vector2(2.6, 2.6), 270, 1.0],
	["calcinacci", Vector2(9.6, 5.6), Vector2(2.0, 2.0), 130, 0.8], ["calcinacci", Vector2(14.4, 10.4), Vector2(2.0, 2.0), 310, 0.8], ["calcinacci", Vector2(5.6, 9.5), Vector2(1.9, 1.9), 60, 0.9], ["calcinacci", Vector2(10.5, 13.6), Vector2(1.9, 1.9), 10, 0.9], ["calcinacci", Vector2(18.4, 6.5), Vector2(1.8, 1.8), 45, 0.9], ["calcinacci", Vector2(13.6, 2.6), Vector2(1.8, 1.8), 145, 0.9], ["calcinacci", Vector2(1.0, 13.9), Vector2(1.8, 1.8), 0, 0.9],
	["alone", Vector2(5.0, 6.8), Vector2(1.6, 1.6), 0, 1.0], ["alone", Vector2(15.6, 6.8), Vector2(1.5, 1.5), 80, 1.0], ["alone", Vector2(18.8, 9.0), Vector2(1.6, 1.6), 190, 1.0], ["alone", Vector2(11.0, 3.4), Vector2(1.2, 1.2), 40, 1.0], ["alone", Vector2(22.4, 13.9), Vector2(1.7, 1.7), 0, 1.0], ["alone", Vector2(1.4, 1.2), Vector2(1.7, 1.7), 120, 1.0],
	["soffitto", Vector2(8.6, 6.5), Vector2(0.62, 0.62), 14, 1.0], ["soffitto", Vector2(15.4, 9.3), Vector2(0.62, 0.62), -28, 1.0], ["soffitto", Vector2(15.4, 5.5), Vector2(0.62, 0.62), 66, 1.0], ["soffitto", Vector2(18.6, 3.3), Vector2(0.62, 0.62), 8, 1.0], ["soffitto", Vector2(10.4, 5.3), Vector2(0.6, 0.6), -50, 1.0], ["soffitto", Vector2(18.5, 13.4), Vector2(0.6, 0.6), 33, 1.0]]
## Finestre: centro (x o z) lungo i quattro muri esterni. Sotto ognuna un termosifone e i vetri per terra.
const VETRATE := {nord = [1.7, 5.4, 13.6, 17.4, 21.6], sud = [2.2, 6.4, 10.4, 13.2, 18.4, 22.4], ovest = [1.7, 5.4, 9.2], est = [7.0, 10.6, 14.2]}
const AI_MURI_UFFICI := [
	["insegna", Vector3(8.5, 0.62, 8), Vector3.BACK, Vector2(1.9, 0.475)], ["insegna", Vector3(4, 0.62, 8.9), Vector3.LEFT, Vector2(1.5, 0.375)], ["insegna", Vector3(20, 0.62, 7.1), Vector3.RIGHT, Vector2(1.5, 0.375)], ["reception", Vector3(4, 0.64, 11.6), Vector3.RIGHT, Vector2(0.8, 0.4)],
	["archivio", Vector3(9.4, 0.64, 4), Vector3.BACK, Vector2(0.8, 0.4)], ["direzione", Vector3(6.5, 0.64, 4), Vector3.BACK, Vector2(0.8, 0.4)], ["openspace", Vector3(12, 0.64, 5.4), Vector3.LEFT, Vector2(0.8, 0.4)], ["openspace", Vector3(16.4, 0.64, 8), Vector3.BACK, Vector2(0.8, 0.4)], ["scale", Vector3(2.5, 0.64, 12), Vector3.FORWARD, Vector2(0.8, 0.4)], ["scale", Vector3(4, 0.64, 12.5), Vector3.RIGHT, Vector2(0.8, 0.4)], ["riunioni", Vector3(17.4, 0.64, 12), Vector3.FORWARD, Vector2(0.8, 0.4)],
	["server", Vector3(20, 0.64, 3.4), Vector3.LEFT, Vector2(0.7, 0.35)], ["server", Vector3(21.4, 0.64, 4), Vector3.BACK, Vector2(0.8, 0.4)], ["volt", Vector3(23.4, 0.52, 4), Vector3.BACK, Vector2(0.46, 0.46)], ["volt", Vector3(20, 0.50, 0.6), Vector3.LEFT, Vector2(0.44, 0.44)],
	["lavagna", Vector3(14.9, 0.56, 12), Vector3.BACK, Vector2(1.3, 0.65)], ["quadro0", Vector3(4, 0.62, 2.6), Vector3.RIGHT, Vector2(0.46, 0.46)], ["quadro1", Vector3(17.5, 0.60, 12), Vector3.BACK, Vector2(0.50, 0.50)], ["quadro1", Vector3(4, 0.60, 14.6), Vector3.RIGHT, Vector2(0.5, 0.5)], ["quadro0", Vector3(12, 0.60, 12.6), Vector3.LEFT, Vector2(0.5, 0.5)],
	["bacheca", Vector3(8.5, 0.56, 4), Vector3.BACK, Vector2(0.6, 0.6)], ["bacheca", Vector3(15.4, 0.56, 8), Vector3.BACK, Vector2(0.6, 0.6)], ["bacheca", Vector3(20, 0.56, 5.4), Vector3.LEFT, Vector2(0.6, 0.6)], ["orologio", Vector3(12, 0.66, 3.4), Vector3.RIGHT, Vector2(0.38, 0.38)], ["orologio", Vector3(9.9, 0.68, 8), Vector3.BACK, Vector2(0.36, 0.36)],
	["uscita", Vector3(4, 0.66, 4.5), Vector3.RIGHT, Vector2(0.7, 0.35)], ["uscita", Vector3(20, 0.66, 11.4), Vector3.LEFT, Vector2(0.7, 0.35)], ["estintore", Vector3(4, 0.54, 6.5), Vector3.RIGHT, Vector2(0.40, 0.40)], ["estintore", Vector3(20, 0.54, 9.4), Vector3.LEFT, Vector2(0.40, 0.40)], ["fumare", Vector3(18.6, 0.54, 8), Vector3.FORWARD, Vector2(0.42, 0.42)],
	["ascensore", Vector3(0, 0.80, 12.85), Vector3.RIGHT, Vector2(0.44, 0.22)], ["guasto", Vector3(0, 0.40, 12.85), Vector3.RIGHT, Vector2(0.50, 0.25)],
	["crepa", Vector3(5.0, 0.5, 8), Vector3.BACK, Vector2(0.9, 0.8)], ["crepa", Vector3(12, 0.5, 10.6), Vector3.LEFT, Vector2(0.9, 0.8)], ["crepa", Vector3(7.6, 0.5, 0), Vector3.BACK, Vector2(0.8, 0.8)], ["crepa", Vector3(19.0, 0.5, 0), Vector3.BACK, Vector2(0.8, 0.8)], ["crepa", Vector3(18.4, 0.5, 8), Vector3.BACK, Vector2(0.9, 0.8)], ["crepa", Vector3(4, 0.5, 0.5), Vector3.LEFT, Vector2(0.8, 0.8)]]
const CAVI := [
	["cavo", 0.08, 0.5, 1.0, [Vector2(21.5, 0.95), Vector2(21.3, 1.6), Vector2(21.9, 2.2), Vector2(22.6, 1.8), Vector2(23.0, 1.2)]], ["cavo", 0.08, 0.5, 1.0, [Vector2(22.5, 0.95), Vector2(22.4, 1.5), Vector2(21.6, 2.6), Vector2(20.6, 2.4), Vector2(20.1, 1.8)]], ["cavo", 0.07, 0.5, 1.0, [Vector2(19.9, 1.4), Vector2(18.9, 2.3), Vector2(17.4, 2.5), Vector2(16.9, 3.3)]],
	["cavo", 0.07, 0.5, 1.0, [Vector2(15.4, 7.0), Vector2(15.9, 6.1), Vector2(17.1, 5.9), Vector2(17.6, 4.9), Vector2(17.0, 4.5)]], ["cavo", 0.07, 0.5, 1.0, [Vector2(7.6, 11.4), Vector2(8.4, 12.4), Vector2(7.9, 13.6), Vector2(8.7, 14.6)]], ["cavo", 0.07, 0.5, 1.0, [Vector2(5.6, 1.4), Vector2(4.9, 2.0), Vector2(4.4, 1.7), Vector2(4.1, 2.2)]]]
const PORTE := [   # cardine (x, z), gradi del battente aperto, larga
	[Vector2(4.10, 0.98), 176.0], [Vector2(3.90, 6.02), -84.0], [Vector2(5.02, 4.10), 182.0], [Vector2(10.98, 3.90), 2.0], [Vector2(6.02, 7.90), 178.0], [Vector2(4.10, 9.98), 88.0], [Vector2(0.98, 12.10), 180.0],
	[Vector2(19.90, 15.02), -4.0], [Vector2(18.98, 11.90), 2.0], [Vector2(17.98, 8.10), 2.0], [Vector2(23.02, 3.90), 4.0]]

var _caso := RandomNumberGenerator.new()


func prepara(m: Mappa) -> void:
	_caso.seed = 1507
	for d in GRANDI: _piano(d)
	_sparsi(m)
	for s in CAVI: _striscia([s[0], s[1], s[2], s[3], _morbida(s[4])])
	for d in AI_MURI_UFFICI: _quadro(d[0], d[1] + d[2] * FUORI, Vector3.UP.cross(d[2]), Vector3.DOWN, d[2], d[3], 1.0, 0.6)
	for f in _finestre(): _quadro("finestra%d" % (f[2] % 2), f[0] + f[1] * FUORI, Vector3.UP.cross(f[1]), Vector3.DOWN, f[1], Vector2(1.30, 0.50), 1.0, 0.35)
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = _p; a[Mesh.ARRAY_NORMAL] = _n; a[Mesh.ARRAY_TEX_UV] = _uv; a[Mesh.ARRAY_TEX_UV2] = _r; a[Mesh.ARRAY_COLOR] = _c; a[Mesh.ARRAY_INDEX] = _i
	var am := ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); mesh = am; cast_shadow = SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new(); mat.shader = preload("res://effetti/dettagli.gdshader"); mat.render_priority = -2
	mat.set_shader_parameter("disegno", TEX_UFFICI); mat.set_shader_parameter("fog_map", m.fog_tex); mat.set_shader_parameter("map_size", Vector2(m.dimensione)); material_override = mat
	_vissuto(m)


## Un cavo vero non fa spigoli: piu punti e un po di serpentina.
func _morbida(pt: Array) -> Array:
	var c := Curve2D.new(); var out := []
	for i in pt.size(): var t: Vector2 = (pt[mini(i + 1, pt.size() - 1)] - pt[maxi(i - 1, 0)]) / 4.0; c.add_point(pt[i], -t, t)
	var l := c.get_baked_length(); var n := maxi(4, int(l / 0.22))
	for i in n + 1: var d := l * i / n; var p := c.sample_baked(d); var v := (c.sample_baked(minf(d + 0.05, l)) - c.sample_baked(maxf(d - 0.05, 0.0))).normalized(); out.append(p + v.orthogonal() * sin(d * 3.1) * 0.10)
	return out


## [centro sul muro, da che parte guarda, numero]
func _finestre() -> Array:
	var out := []
	for x in VETRATE.nord: out.append([Vector3(x, 0.55, 0), Vector3.BACK, out.size()])
	for x in VETRATE.sud: out.append([Vector3(x, 0.55, 16), Vector3.FORWARD, out.size()])
	for z in VETRATE.ovest: out.append([Vector3(0, 0.55, z), Vector3.RIGHT, out.size()])
	for z in VETRATE.est: out.append([Vector3(24, 0.55, z), Vector3.LEFT, out.size()])
	return out


## Fogli, bolle, cartelle e vetri: tanti dove si lavorava, pochi nei corridoi.
func _sparsi(m: Mappa) -> void:
	for g in [[Rect2(4, 0, 4, 4), 9], [Rect2(8, 0, 4, 4), 13], [Rect2(12, 0, 8, 8), 24], [Rect2(12, 12, 8, 4), 12], [Rect2(4, 4, 8, 4), 6], [Rect2(12, 8, 8, 4), 6], [Rect2(4, 8, 8, 8), 12], [Rect2(0, 0, 4, 12), 5], [Rect2(20, 4, 4, 12), 5], [Rect2(0, 12, 4, 4), 3]]:
		for i in g[1]:
			var p := Vector2(_caso.randf_range(g[0].position.x + 0.45, g[0].end.x - 0.45), _caso.randf_range(g[0].position.y + 0.45, g[0].end.y - 0.45))
			if m.board.is_crate(Vector2i(p)): p += Vector2(0.7, 0.55)
			var cosa: String = ["fogli", "bolla", "bolla", "cartella", "bolla", "pianta"][_caso.randi() % 6]; var k: float = {fogli = 0.72, bolla = 0.32, cartella = 0.42, pianta = 0.38}[cosa]
			_piano([cosa, p, Vector2(k, k) * _caso.randf_range(0.9, 1.15), _caso.randf_range(0, 360), 0.95])
	for f in _finestre(): var p: Vector3 = f[0] + f[1] * 0.55; _piano(["vetri", Vector2(p.x, p.z), Vector2(0.95, 0.95), _caso.randf_range(0, 360), 1.0])


## Texture alta tre volte quella del magazzino.
func _punto(p: Vector3, n: Vector3, uv: Vector2, visto: float, ruvido: float) -> void: super(p, n, uv * Vector2(1, 2.0 / 3.0), visto, ruvido)


func _quadro(cosa: String, centro: Vector3, x: Vector3, giu: Vector3, n: Vector3, misura: Vector2, visto: float, ruvido: float) -> void:
	if not NUOVI_UFFICI.has(cosa): super(cosa, centro, x, giu, n, misura, visto, ruvido); return
	var q: Rect2 = NUOVI_UFFICI[cosa]; var k := _p.size()
	for a in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]: _punto(centro + x * (a.x - 0.5) * misura.x + giu * (a.y - 0.5) * misura.y, n, q.position + a * q.size, visto, ruvido)
	_i.append_array([k, k + 1, k + 2, k, k + 2, k + 3])


# --- in rilievo

func _vissuto(m: Mappa) -> void:
	var ferro := Color(0.42, 0.45, 0.47); var scuro := Color(0.16, 0.17, 0.18); var bianco := Color(0.60, 0.60, 0.57); var calce := Color(0.48, 0.46, 0.43); var mattone := Color(0.42, 0.20, 0.13); var legno := Color(0.38, 0.25, 0.15)
	for f in _finestre():   # davanzale, cornice e termosifone
		var c: Vector3 = f[0]; var n: Vector3 = f[1]; var lungo := n.cross(Vector3.UP).abs(); var g := func(l: float, h: float, s: float) -> Vector3: return lungo * l + Vector3(0, h, 0) + n.abs() * s
		_scatola(c + n * 0.10 + Vector3(0, -0.27, 0), g.call(1.42, 0.035, 0.12), 0, bianco, 0.7, 0.0, 0.6); _scatola(c + n * 0.075 + Vector3(0, 0.265, 0), g.call(1.38, 0.04, 0.04), 0, bianco, 0.7, 0.0, 0.6)
		for lato in [-1.0, 1.0]: _scatola(c + n * 0.075 + lungo * lato * 0.67, g.call(0.04, 0.54, 0.04), 0, bianco, 0.7, 0.0, 0.6)
		if m.board.is_crate(Vector2i(floori(c.x + n.x * 0.5), floori(c.z + n.z * 0.5))): continue
		for k in 8: _scatola(c + n * 0.105 + lungo * (k * 0.085 - 0.30) + Vector3(0, -0.40, 0), g.call(0.055, 0.20, 0.06), 0, bianco.darkened(0.12), 0.5, 0.2, 0.8)
	for p in PORTE:   # battenti aperti contro il muro, con la maniglia
		var v := Vector3(cos(deg_to_rad(p[1])), 0, -sin(deg_to_rad(p[1]))); var c := Vector3(p[0].x, 0.42, p[0].y) + v * 0.43
		_scatola(c, Vector3(0.84, 0.82, 0.035), p[1], legno, 0.6, 0.0, 0.6); _scatola(c + Vector3(0, 0.12, 0), Vector3(0.50, 0.34, 0.040), p[1], Color(0.14, 0.19, 0.22), 0.25, 0.1, 0.2); _scatola(c + v * 0.34 + Vector3(0, -0.04, 0), Vector3(0.09, 0.022, 0.09), p[1], ferro, 0.3, 0.8, 0.5)
	for d in [[Vector2(13.4, 9.6), 32.0], [Vector2(2.5, 9.9), 100.0], [Vector2(8.8, 14.0), 12.0]]:   # porte divelte, a terra
		_scatola(Vector3(d[0].x, 0.022, d[0].y), Vector3(0.84, 0.035, 0.46), d[1], legno.darkened(0.1), 0.7, 0.0, 0.8); _scatola(Vector3(d[0].x, 0.043, d[0].y), Vector3(0.52, 0.008, 0.26), d[1], Color(0.13, 0.17, 0.20), 0.4, 0.1, 0.3)
	# brecce: il muro finisce a gradini di mattoni e il resto e per terra
	for b: Rect2i in MappaUffici.BRECCE:
		var x := b.position.x + 1.0
		for lato in 2:
			var z0 := float(b.position.y) if lato == 0 else float(b.end.y); var verso := 1.0 if lato == 0 else -1.0
			for riga in 11:
				var y := 0.042 + riga * 0.083; var esce := 0.34 * pow(1.0 - riga / 11.0, 1.4) + _caso.randf_range(-0.02, 0.07)
				if esce > 0.03: _scatola(Vector3(x, y, z0 + verso * (0.05 + esce / 2)), Vector3(0.118, 0.074, esce), _caso.randf_range(-3, 3), mattone if _caso.randf() < 0.7 else calce, 0.95, 0.0, 0.7)
		for i in 34: var g := _caso.randf_range(0.05, 0.13); _scatola(Vector3(x + _caso.randfn(0, 0.42), g * 0.28, b.position.y + _caso.randf_range(-0.1, 2.1)), Vector3(g * 1.5, g * 0.65, g), _caso.randf_range(0, 180), mattone if i % 3 else calce, 0.95, 0.0, 0.7)
	# calcinacci ai piedi dei muri
	for w in m.walls:
		if _caso.randf() > 0.62: continue
		var a: Vector2i = w[0]; var b: Vector2i = w[1]; var c := (Mappa.at(a) + Mappa.at(b)) / 2; var n := Vector3(b.x - a.x, 0, b.y - a.y); var l := n.cross(Vector3.UP); var lato := 1.0 if _caso.randf() < 0.5 else -1.0
		if not m.board.in_bounds(b if lato > 0 else a): lato = -lato
		for i in _caso.randi_range(2, 5): var g := _caso.randf_range(0.025, 0.085); _scatola(c + n * lato * _caso.randf_range(0.11, 0.26) + l * _caso.randf_range(-0.45, 0.45) + Vector3(0, g * 0.32, 0), Vector3(g * 1.4, g * 0.7, g), _caso.randf_range(0, 180), calce.darkened(_caso.randf_range(0, 0.35)), 0.95, 0.0, 0.6)
	# neon appesi: sono loro la luce delle stanze
	for p in MappaUffici.NEON: _neon(Vector3(p.x, 2.2, p.z), 1.5, 0)
	_neon(Vector3(9.9, 2.1, 1.7), 1.2, 0); _neon(Vector3(14.0, 2.1, 13.8), 1.6, 0)
	for p in MappaUffici.ATRIO: _scatola(Vector3(p.x, 2.3, p.z), Vector3(0.62, 0.05, 0.62), 0, scuro, 0.5, 0.5, 0.5); _scatola(Vector3(p.x, 2.262, p.z), Vector3(0.50, 0.02, 0.50), 0, Color(0.95, 0.72, 0.42), 0.4, 0.0, 0.1, 5); _scatola(Vector3(p.x, 2.55, p.z), Vector3(0.025, 0.46, 0.025), 0, ferro, 0.4, 0.7, 0.3)
	# ascensore guasto: due ante non del tutto chiuse, architrave e pulsantiera
	_scatola(Vector3(0.075, 0.40, 13.14), Vector3(0.03, 0.80, 0.56), 0, ferro, 0.35, 0.75, 0.7); _scatola(Vector3(0.075, 0.40, 12.50), Vector3(0.03, 0.80, 0.56), 0, ferro, 0.35, 0.75, 0.7); _scatola(Vector3(0.066, 0.40, 12.82), Vector3(0.012, 0.80, 0.10), 0, Color(0.01, 0.01, 0.012), 0.9, 0.0, 0.0)
	_scatola(Vector3(0.09, 0.84, 12.82), Vector3(0.07, 0.08, 1.30), 0, scuro, 0.5, 0.6, 0.6); _scatola(Vector3(0.08, 0.46, 13.56), Vector3(0.03, 0.16, 0.08), 0, scuro, 0.4, 0.5, 0.5); _scatola(Vector3(0.098, 0.49, 13.56), Vector3(0.006, 0.025, 0.03), 0, Color(0.95, 0.30, 0.10), 0.3, 0.0, 0.0, 5)
	# canaline sopra i server e tubi nel vano scale
	_scatola(Vector3(22.0, 1.62, 0.42), Vector3(3.8, 0.05, 0.30), 0, scuro, 0.5, 0.6, 0.6); for k in 5: _scatola(Vector3(22.0, 1.665, 0.32 + k * 0.05), Vector3(3.7, 0.03, 0.035), 0, [Color(0.10, 0.22, 0.40), Color(0.45, 0.32, 0.08), scuro, Color(0.12, 0.30, 0.18), Color(0.40, 0.12, 0.08)][k], 0.7, 0.0, 0.2)
	for x in [20.4, 21.5, 22.5, 23.6]: _scatola(Vector3(x, 1.86, 0.42), Vector3(0.025, 0.46, 0.025), 0, ferro, 0.4, 0.7, 0.3)
	for x in [21.5, 22.5]: _scatola(Vector3(x, 1.45, 0.42), Vector3(0.09, 0.32, 0.09), 0, Color(0.10, 0.22, 0.40), 0.8, 0.0, 0.2)
	# zerbini agli ingressi, cestini, vassoi della lavagna, matasse
	for q in [[Vector3(4.6, 0.012, 10.5), 90.0], [Vector3(19.4, 0.012, 5.5), 90.0]]: _scatola(q[0], Vector3(0.86, 0.018, 0.56), q[1], Color(0.10, 0.10, 0.11), 1.0, 0.0, 0.5)
	for c in [Vector2(7.7, 0.25), Vector2(19.72, 7.7), Vector2(12.25, 3.75), Vector2(11.75, 15.7), Vector2(12.25, 15.7), Vector2(4.25, 7.72), Vector2(19.72, 8.3)]:
		_scatola(Vector3(c.x, 0.13, c.y), Vector3(0.20, 0.26, 0.20), _caso.randf_range(-20, 20), scuro, 0.6, 0.4, 0.8); _scatola(Vector3(c.x, 0.27, c.y), Vector3(0.14, 0.05, 0.14), _caso.randf_range(0, 90), Color(0.70, 0.68, 0.62), 0.95, 0.0, 0.3)
	_scatola(Vector3(14.9, 0.225, 12.095), Vector3(1.0, 0.02, 0.06), 0, ferro, 0.4, 0.7, 0.5); for k in 3: _scatola(Vector3(14.7 + k * 0.14, 0.243, 12.095), Vector3(0.09, 0.018, 0.018), 0, [Color(0.55, 0.10, 0.08), Color(0.10, 0.16, 0.42), Color(0.08, 0.34, 0.16)][k], 0.5, 0.0, 0.2)
	# faldoni e libri caduti in archivio e davanti alla libreria
	for i in 46:
		var z := i % 3; var p := Vector2(_caso.randf_range(8.3, 11.6), _caso.randf_range(1.1, 3.6)) if z < 2 else Vector2(_caso.randf_range(18.2, 19.7), _caso.randf_range(12.9, 13.7))
		if m.board.is_crate(Vector2i(p)): continue
		_scatola(Vector3(p.x, 0.022, p.y), Vector3(0.20, 0.038, 0.15), _caso.randf_range(0, 180), [Color(0.40, 0.13, 0.10), Color(0.13, 0.24, 0.38), Color(0.17, 0.31, 0.20), Color(0.52, 0.42, 0.24)][i % 4], 0.85, 0.0, 0.5)
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = _vp; a[Mesh.ARRAY_NORMAL] = _vn; a[Mesh.ARRAY_TEX_UV] = _vuv; a[Mesh.ARRAY_TEX_UV2] = _vuv2; a[Mesh.ARRAY_COLOR] = _vc; a[Mesh.ARRAY_INDEX] = _vi
	var am := ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	var nodo := MeshInstance3D.new(); nodo.name = "DettagliVissuti"; nodo.mesh = am; nodo.cast_shadow = SHADOW_CASTING_SETTING_OFF; nodo.material_override = m.mats[0]; add_child(nodo)
