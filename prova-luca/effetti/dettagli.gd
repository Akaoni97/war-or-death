class_name Dettagli
extends MeshInstance3D
## Il magazzino vissuto: scritte, cartelli, gomme, olio, carte e cavi. Tutto piatto in un solo oggetto: un disegno in piu in tutto.
## Solo immagini: non occupa caselle. Texture: strumenti/dettagli_texture.py. Niente che brilli: quello che brilla a terra e una trappola.

const TEX := preload("res://effetti/texture/dettagli.png")
## In quarti di texture: x, y, larghezza, altezza.
const RIQUADRI := {olio = Rect2(0, 0, 1, 1), olio2 = Rect2(1, 0, 1, 1), gomme = Rect2(2, 0, 1, 1), cavo = Rect2(3, 0, 1, 1), bolla = Rect2(0, 1, 1, 1), pianta = Rect2(1, 1, 1, 1), cartone = Rect2(2, 1, 1, 1), freccia = Rect2(3, 1, 1, 1),
	riga = Rect2(0, 2.02, 2, 0.156), zebra = Rect2(0, 2.77, 0.94, 0.21), deposito = Rect2(0, 2.25, 2, 0.5), carico = Rect2(2, 2, 2, 1), volt = Rect2(0, 3, 1, 1), fumare = Rect2(1, 3, 1, 1), uscita = Rect2(2, 3, 1, 0.5), server = Rect2(2, 3.5, 1, 0.5), estintore = Rect2(3, 3, 1, 1)}
const TERRA := 0.008
const FUORI := 0.066          # dal centro del muro alla sua faccia, piu un filo

## A terra: cosa, centro (x, z), misura, gradi, quanto si vede.
const A_TERRA := [
	["riga", Vector2(8.40, 15.0), Vector2(1.5, 0.10), 0, 0.75], ["riga", Vector2(10.45, 15.0), Vector2(1.5, 0.10), 0, 0.75], ["riga", Vector2(12.50, 15.0), Vector2(1.5, 0.10), 0, 0.75], ["riga", Vector2(14.55, 15.0), Vector2(1.5, 0.10), 0, 0.75], ["riga", Vector2(16.60, 15.0), Vector2(1.5, 0.10), 0, 0.75], ["riga", Vector2(18.65, 15.0), Vector2(1.5, 0.10), 0, 0.75], ["riga", Vector2(20.70, 15.0), Vector2(1.5, 0.10), 0, 0.75], ["riga", Vector2(8.60, 17.94), Vector2(2.2, 0.09), 180, 0.7], ["riga", Vector2(10.80, 17.94), Vector2(2.2, 0.09), 180, 0.7], ["riga", Vector2(13.00, 17.94), Vector2(2.2, 0.09), 180, 0.7], ["riga", Vector2(15.20, 17.94), Vector2(2.2, 0.09), 180, 0.7], ["riga", Vector2(6.65, 16.5), Vector2(2.9, 0.10), 90, 0.75], ["riga", Vector2(7.05, 17.94), Vector2(0.9, 0.09), 180, 0.7], ["zebra", Vector2(10.5, 14.34), Vector2(0.92, 0.46), 0, 0.8], ["zebra", Vector2(17.5, 14.34), Vector2(0.92, 0.46), 0, 0.8],
	["olio", Vector2(10.5, 16.5), Vector2(1.1, 1.1), 60, 0.9], ["olio2", Vector2(9.0, 17.45), Vector2(0.9, 0.9), 10, 0.8], ["olio2", Vector2(16.4, 15.9), Vector2(1.2, 1.2), 130, 0.8], ["cartone", Vector2(16.4, 14.6), Vector2(0.85, 0.85), 30, 1.0], ["bolla", Vector2(11.7, 14.5), Vector2(0.36, 0.36), 70, 1.0], ["bolla", Vector2(16.6, 17.2), Vector2(0.36, 0.36), -20, 1.0], ["pianta", Vector2(12.3, 15.4), Vector2(0.44, 0.44), 35, 1.0],
	["olio", Vector2(11.6, 5.9), Vector2(1.5, 1.5), 20, 0.9], ["olio2", Vector2(15.6, 12.4), Vector2(1.3, 1.3), 70, 0.8], ["olio2", Vector2(8.2, 5.7), Vector2(1.1, 1.1), 0, 0.8], ["olio", Vector2(3.4, 9.8), Vector2(1.4, 1.4), 140, 0.85], ["olio2", Vector2(1.9, 11.7), Vector2(1.0, 1.0), 200, 0.85], ["olio", Vector2(15.5, 4.3), Vector2(0.9, 0.9), 250, 0.75],
	["freccia", Vector2(9.0, 8.0), Vector2(1.1, 1.1), 0, 0.7], ["freccia", Vector2(14.6, 8.0), Vector2(1.1, 1.1), 0, 0.7], ["carico", Vector2(8.6, 10.2), Vector2(2.6, 1.3), 0, 0.6],
	["cartone", Vector2(10.4, 11.3), Vector2(0.95, 0.95), 24, 1.0], ["cartone", Vector2(15.4, 6.3), Vector2(0.85, 0.85), -52, 1.0], ["cartone", Vector2(9.6, 14.7), Vector2(0.9, 0.9), 110, 1.0], ["cartone", Vector2(11.7, 3.6), Vector2(0.8, 0.8), 66, 1.0],
	["bolla", Vector2(10.3, 4.5), Vector2(0.36, 0.36), 35, 1.0], ["bolla", Vector2(14.3, 10.4), Vector2(0.36, 0.36), -70, 1.0], ["bolla", Vector2(7.7, 9.5), Vector2(0.36, 0.36), 160, 1.0],
	["bolla", Vector2(20.4, 4.4), Vector2(0.38, 0.38), 15, 1.0], ["pianta", Vector2(21.2, 4.8), Vector2(0.44, 0.44), -40, 1.0], ["bolla", Vector2(21.5, 3.6), Vector2(0.38, 0.38), 120, 1.0], ["bolla", Vector2(19.6, 5.3), Vector2(0.38, 0.38), 75, 1.0],
	["pianta", Vector2(20.7, 11.4), Vector2(0.44, 0.44), 25, 1.0], ["bolla", Vector2(21.4, 12.3), Vector2(0.38, 0.38), -15, 1.0], ["bolla", Vector2(19.7, 12.7), Vector2(0.38, 0.38), 200, 1.0], ["bolla", Vector2(21.6, 11.2), Vector2(0.38, 0.38), 80, 1.0], ["bolla", Vector2(17.6, 9.6), Vector2(0.36, 0.36), 50, 1.0]]
## Ai muri: cosa, centro sul muro, da che parte guarda, misura.
const AI_MURI := [
	["deposito", Vector3(13.7, 0.48, 14), Vector3.BACK, Vector2(3.0, 0.75)], ["deposito", Vector3(7, 0.48, 10.35), Vector3.LEFT, Vector2(2.6, 0.65)],
	["fumare", Vector3(10.6, 0.56, 3), Vector3.BACK, Vector2(0.48, 0.48)], ["estintore", Vector3(11.4, 0.56, 3), Vector3.BACK, Vector2(0.44, 0.44)], ["uscita", Vector3(15.6, 0.62, 3), Vector3.BACK, Vector2(0.8, 0.4)],
	["uscita", Vector3(17, 0.62, 6.5), Vector3.LEFT, Vector2(0.8, 0.4)], ["fumare", Vector3(17, 0.56, 9.8), Vector3.LEFT, Vector2(0.48, 0.48)], ["estintore", Vector3(17, 0.56, 10.5), Vector3.LEFT, Vector2(0.44, 0.44)],
	["server", Vector3(19, 0.62, 7.45), Vector3.LEFT, Vector2(0.8, 0.4)], ["volt", Vector3(19, 0.52, 9.5), Vector3.LEFT, Vector2(0.5, 0.5)], ["volt", Vector3(20.4, 0.52, 7), Vector3.BACK, Vector2(0.5, 0.5)],
	["volt", Vector3(7, 0.52, 5.6), Vector3.LEFT, Vector2(0.5, 0.5)], ["uscita", Vector3(20.6, 0.62, 10), Vector3.BACK, Vector2(0.8, 0.4)], ["fumare", Vector3(20.0, 0.56, 14), Vector3.BACK, Vector2(0.48, 0.48)],
	["estintore", Vector3(7, 0.56, 10.4), Vector3.RIGHT, Vector2(0.44, 0.44)], ["uscita", Vector3(13.5, 0.62, 14), Vector3.FORWARD, Vector2(0.8, 0.4)]]
## Strisce: cosa, larghezza, lunghezza del disegno, quanto si vede, punti (x, z).
const STRISCE := [
	["gomme", 0.30, 0.6, 1.0, [Vector2(5.3, 13.6), Vector2(5.5, 15.2), Vector2(6.0, 16.5), Vector2(6.9, 16.88)]], ["gomme", 0.30, 0.6, 1.0, [Vector2(6.1, 13.4), Vector2(6.15, 14.7), Vector2(6.35, 15.7), Vector2(6.93, 16.12)]],
	["gomme", 0.27, 0.5, 1.0, [Vector2(11.9, 6.2), Vector2(12.1, 7.6), Vector2(11.3, 8.7), Vector2(9.4, 8.68), Vector2(7.6, 7.92), Vector2(6.2, 7.72), Vector2(4.4, 7.7)]], ["gomme", 0.27, 0.5, 1.0, [Vector2(11.4, 6.3), Vector2(11.6, 7.5), Vector2(11.05, 8.22), Vector2(9.6, 8.2), Vector2(7.8, 7.45), Vector2(6.2, 7.27), Vector2(4.4, 7.25)]],
	["gomme", 0.27, 0.5, 0.8, [Vector2(11.4, 7.5), Vector2(13.3, 7.6), Vector2(14.6, 8.1), Vector2(15.2, 9.1), Vector2(15.4, 10.4), Vector2(15.0, 11.7)]], ["gomme", 0.27, 0.5, 0.8, [Vector2(11.4, 6.95), Vector2(13.5, 7.05), Vector2(15.05, 7.7), Vector2(15.75, 8.9), Vector2(15.95, 10.4), Vector2(15.55, 11.9)]],
	["gomme", 0.32, 0.6, 1.0, [Vector2(2.2, 10.0), Vector2(2.4, 12.0), Vector2(1.85, 14.4), Vector2(0.6, 17.2)]], ["gomme", 0.32, 0.6, 1.0, [Vector2(2.9, 10.0), Vector2(3.0, 12.0), Vector2(2.4, 14.6), Vector2(1.4, 17.4)]],
	["cavo", 0.10, 0.5, 1.0, [Vector2(1.9, 12.6), Vector2(2.8, 12.9), Vector2(4.0, 12.5), Vector2(5.2, 12.8), Vector2(6.4, 12.5)]], ["cavo", 0.10, 0.5, 1.0, [Vector2(1.8, 12.3), Vector2(3.6, 12.0), Vector2(5.0, 11.4), Vector2(5.75, 9.6), Vector2(5.8, 7.2), Vector2(6.1, 5.4), Vector2(6.4, 4.6)]],
	["cavo", 0.08, 0.5, 1.0, [Vector2(22.1, 7.4), Vector2(21.3, 7.6), Vector2(20.6, 7.25), Vector2(19.8, 7.35), Vector2(19.1, 7.2)]], ["cavo", 0.08, 0.5, 1.0, [Vector2(22.1, 9.5), Vector2(21.4, 9.25), Vector2(20.4, 9.6), Vector2(19.1, 9.7)]], ["cavo", 0.08, 0.5, 1.0, [Vector2(22.1, 8.5), Vector2(21.6, 8.6), Vector2(21.5, 9.1), Vector2(21.4, 9.25)]]]

var _p := PackedVector3Array(); var _n := PackedVector3Array(); var _uv := PackedVector2Array(); var _r := PackedVector2Array(); var _c := PackedColorArray(); var _i := PackedInt32Array()


func prepara(m: Mappa) -> void:
	for s in STRISCE: if s[0] == "gomme": _striscia(s)
	for d in A_TERRA:
		var g := deg_to_rad(d[3]); var x := Vector3(cos(g), 0, -sin(g)); _quadro(d[0], Vector3(d[1].x, TERRA, d[1].y), x, x.cross(Vector3.UP), Vector3.UP, d[2], d[4], 0.12 if d[0].begins_with("olio") else 0.85)
	for s in STRISCE: if s[0] == "cavo": _striscia(s)
	for d in AI_MURI: _quadro(d[0], d[1] + d[2] * FUORI, Vector3.UP.cross(d[2]), Vector3.DOWN, d[2], d[3], 1.0 if d[0] != "deposito" else 0.8, 0.6)
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = _p; a[Mesh.ARRAY_NORMAL] = _n; a[Mesh.ARRAY_TEX_UV] = _uv; a[Mesh.ARRAY_TEX_UV2] = _r; a[Mesh.ARRAY_COLOR] = _c; a[Mesh.ARRAY_INDEX] = _i
	var am := ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); mesh = am; cast_shadow = SHADOW_CASTING_SETTING_OFF
	var mat := ShaderMaterial.new(); mat.shader = preload("res://effetti/dettagli.gdshader"); mat.render_priority = -2   # sotto fori, fumo, anelli e fuoco
	mat.set_shader_parameter("disegno", TEX); mat.set_shader_parameter("fog_map", m.fog_tex); mat.set_shader_parameter("map_size", Vector2(m.dimensione)); material_override = mat


func _punto(p: Vector3, n: Vector3, uv: Vector2, visto: float, ruvido: float) -> void: _p.append(p); _n.append(n); _uv.append(uv / 4.0); _r.append(Vector2(ruvido, 0)); _c.append(Color(1, 1, 1, visto))


## x va a destra, giu va verso il fondo del disegno.
func _quadro(cosa: String, centro: Vector3, x: Vector3, giu: Vector3, n: Vector3, misura: Vector2, visto: float, ruvido: float) -> void:
	var q: Rect2 = RIQUADRI[cosa]; var k := _p.size()
	for a in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]: _punto(centro + x * (a.x - 0.5) * misura.x + giu * (a.y - 0.5) * misura.y, n, q.position + a * q.size, visto, ruvido)
	_i.append_array([k, k + 1, k + 2, k, k + 2, k + 3])


## Nastro morbido lungo i punti. Il disegno si ripete; agli estremi le gomme svaniscono.
func _striscia(s: Array) -> void:
	var c := Curve2D.new(); var pt: Array = s[4]
	for i in pt.size(): var t: Vector2 = (pt[mini(i + 1, pt.size() - 1)] - pt[maxi(i - 1, 0)]) / 6.0; c.add_point(pt[i], -t, t)
	var q: Rect2 = RIQUADRI[s[0]]; var l := c.get_baked_length(); var passo: float = s[2] / 4.0; var n := int(l / passo); var y := TERRA + (0.004 if s[0] == "cavo" else -0.002)
	for i in n:
		var k := _p.size(); var v := (i % 4) / 4.0
		for j in 2:
			var d := (i + j) * passo; var p := c.sample_baked(d); var lato: Vector2 = (c.sample_baked(minf(d + 0.05, l)) - c.sample_baked(maxf(d - 0.05, 0))).normalized().orthogonal() * s[1] / 2; var f: float = s[3] * (1.0 if s[0] == "cavo" else smoothstep(0.0, 1.0, minf(d, l - d)))
			for e in 2: var o: Vector2 = p + lato * (e * 2 - 1); _punto(Vector3(o.x, y, o.y), Vector3.UP, q.position + Vector2(e, clampf(v + j * 0.25, 0.01, 0.99)), f, 0.8)
		_i.append_array([k, k + 1, k + 2, k + 1, k + 3, k + 2])
