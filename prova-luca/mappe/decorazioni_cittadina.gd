class_name DecorazioniCittadina
extends Node3D
## Allineamento della Cittadina allo standard visivo Magazzino (regola 13,
## decisione Nicholas 23/12/2026): la mappa era gia premium (edifici, chiesa,
## veicoli, checkpoint in mappa_tavola.gd); qui si aggiungono i segni vissuti
## che nel Magazzino fanno la differenza e qui mancavano: carte e cartoni
## distanziati, olio e segni di gomme, frecce consumate sul viale, cavi che
## penzolano tra i lampioni, manifesti ai muretti della piazza, coni e
## vegetazione nei cortili verdi. Solo grafica istanziata MultiMesh: regole,
## caselle, coperture e simmetria non cambiano, a terra niente che brilli.
var totale := 0
var _m: MappaTavola
var _mat_cache := {}
var _batch := {}


func prepara(m: MappaTavola) -> void:
	_m = m
	var rng := RandomNumberGenerator.new(); rng.seed = 2312
	_terra_vissuta(rng)
	_cavi()
	_manifesti(rng)
	_flush()


# --- materiali e istanze (stesso shader vissuto di mappa_tavola.gd) ---

static var _shader: Shader
const CODICE := """
shader_type spatial;
uniform vec4 colore : source_color;
uniform float emissione = 0.0;
uniform sampler2D fog_map : filter_linear, repeat_disable, hint_default_white;
uniform vec2 map_size = vec2(60.0, 60.0);
varying vec3 wp; varying vec3 wn;
float h31(vec3 p) { p = fract(p * vec3(0.1031, 0.1030, 0.0973)); p += dot(p, p.yxz + 33.33); return fract((p.x + p.y) * p.z); }
float vn(vec3 p) { vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h31(i), h31(i + vec3(1,0,0)), f.x), mix(h31(i + vec3(0,1,0)), h31(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(h31(i + vec3(0,0,1)), h31(i + vec3(1,0,1)), f.x), mix(h31(i + vec3(0,1,1)), h31(i + vec3(1,1,1)), f.x), f.y), f.z); }
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); }
void fragment() {
	float grime = vn(wp * 5.0) * 0.55 + vn(wp * 19.0) * 0.30 + vn(wp * 47.0) * 0.15;
	float streak = vn(vec3(wp.x * 14.0, wp.y * 1.5, wp.z * 14.0));
	float seen = texture(fog_map, wp.xz / map_size).r;
	vec3 c = colore.rgb * (0.58 + 0.60 * grime);
	c *= 0.82 + 0.30 * streak * step(0.4, 1.0 - abs(wn.y));
	c *= 0.72 + 0.28 * smoothstep(0.0, 0.45, wp.y);
	ALBEDO = c * mix(0.30, 1.0, seen);
	ROUGHNESS = 0.86; SPECULAR = 0.28;
	EMISSION = colore.rgb * emissione * seen;
}
"""


func _mat(colore: Color, emissione := 0.0) -> ShaderMaterial:
	var chiave := "%s,%s" % [colore, emissione]
	if _mat_cache.has(chiave): return _mat_cache[chiave]
	if _shader == null: _shader = Shader.new(); _shader.code = CODICE   # uno per tutti i colori: prima se ne compilava uno per colore
	var mat := ShaderMaterial.new(); mat.shader = _shader
	mat.set_shader_parameter("colore", colore); mat.set_shader_parameter("emissione", emissione)
	mat.set_shader_parameter("fog_map", _m.fog_tex); mat.set_shader_parameter("map_size", Vector2(_m.dimensione))
	_mat_cache[chiave] = mat; return mat


func _ist(forma: String, pos: Vector3, size: Vector3, colore: Color, rot := Vector3.ZERO, em := 0.0) -> void:
	var chiave := "%s|%s|%s" % [forma, colore, em]
	if not _batch.has(chiave): _batch[chiave] = [forma, colore, em, []]
	var b := Basis.from_euler(Vector3(deg_to_rad(rot.x), deg_to_rad(rot.y), deg_to_rad(rot.z))) * Basis.from_scale(size)
	_batch[chiave][3].append(Transform3D(b, pos)); totale += 1


func _box(pos: Vector3, size: Vector3, colore: Color, rot_y := 0.0, em := 0.0) -> void:
	_ist("box", pos, size, colore, Vector3(0, rot_y, 0), em)


func _boxr(pos: Vector3, size: Vector3, colore: Color, rot: Vector3, em := 0.0) -> void:
	_ist("box", pos, size, colore, rot, em)


func _cil(pos: Vector3, raggio: float, altezza: float, colore: Color, em := 0.0, rot := Vector3.ZERO) -> void:
	_ist("cil", pos, Vector3(raggio * 2.0, altezza, raggio * 2.0), colore, rot, em)


func _sfera(pos: Vector3, r: float, colore: Color, sy := 0.8) -> void:
	_ist("sfera", pos, Vector3(r * 2.0, r * 2.0 * sy, r * 2.0), colore)


func _flush() -> void:
	for chiave in _batch:
		var d: Array = _batch[chiave]
		var mesh: Mesh
		if d[0] == "cil":
			var cm := CylinderMesh.new(); cm.top_radius = 0.5; cm.bottom_radius = 0.5; cm.height = 1.0; cm.radial_segments = 10; mesh = cm
		elif d[0] == "sfera":
			var sm := SphereMesh.new(); sm.radius = 0.5; sm.height = 1.0; sm.radial_segments = 10; sm.rings = 6; mesh = sm
		else:
			var bm := BoxMesh.new(); bm.size = Vector3.ONE; mesh = bm
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = mesh
		mm.instance_count = d[3].size()
		for i in d[3].size(): mm.set_instance_transform(i, d[3][i])
		var mi := MultiMeshInstance3D.new(); mi.multimesh = mm
		mi.material_override = _mat(d[1], d[2]); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		add_child(mi)
	_batch.clear()



func _terra_vissuta(rng: RandomNumberGenerator) -> void:
	# segni di gomme in curva sul viale e alle secondarie
	for k in 34:
		var z := 4.0 + k * 1.55
		var x := 30.0 + sin(k * 0.42) * 0.85
		for s in [-0.42, 0.42]:
			_box(Vector3(x + s, 0.016, z), Vector3(0.16, 0.012, 1.35), Color(0.035, 0.035, 0.04), cos(k * 0.42) * 16)
	for k in 16:
		var x2 := 6.0 + k * 1.55
		for s in [-0.42, 0.42]:
			_box(Vector3(x2, 0.016, 15.0 + s), Vector3(1.35, 0.012, 0.16), Color(0.035, 0.035, 0.04), sin(k * 0.5) * 10)
			_box(Vector3(60.0 - x2, 0.016, 45.0 + s), Vector3(1.35, 0.012, 0.16), Color(0.035, 0.035, 0.04), sin(k * 0.5) * 10)
	# frecce consumate sul viale, come quelle del Magazzino
	for z in [10.5, 24.5, 35.5, 49.5]:
		_box(Vector3(30.0, 0.02, z), Vector3(0.22, 0.015, 1.15), Color(0.55, 0.42, 0.10))
		_box(Vector3(29.72, 0.02, z - 0.72), Vector3(0.20, 0.015, 0.72), Color(0.55, 0.42, 0.10), 38)
		_box(Vector3(30.28, 0.02, z - 0.72), Vector3(0.20, 0.015, 0.72), Color(0.55, 0.42, 0.10), -38)
	# olio, cartoni e carte distanziati (a coppie specchiate 180 gradi)
	var posti := [Vector2(29.5, 17.5), Vector2(15.5, 28.5), Vector2(24.5, 44.5), Vector2(8.5, 15.5),
		Vector2(30.5, 42.5), Vector2(44.5, 31.5), Vector2(23.5, 25.5), Vector2(15.5, 44.5)]
	for q in posti:
		for p in [q, Vector2(60.0, 60.0) - q]:
			_cil(Vector3(p.x, 0.015, p.y), rng.randf_range(0.5, 0.8), 0.02, Color(0.04, 0.04, 0.045))
			_box(Vector3(p.x + 0.9, 0.05, p.y + 0.6), Vector3(0.85, 0.07, 0.8), Color(0.52, 0.40, 0.26), rng.randf() * 180)
			_box(Vector3(p.x - 0.8, 0.03, p.y - 0.5), Vector3(0.34, 0.012, 0.46), Color(0.72, 0.70, 0.64), rng.randf() * 180)
			_box(Vector3(p.x + 0.4, 0.03, p.y - 0.9), Vector3(0.34, 0.012, 0.46), Color(0.66, 0.64, 0.58), rng.randf() * 180)
	# coni rovesciati vicino ai checkpoint e vegetazione nei cortili verdi
	for p in [Vector3(27.2, 0, 45.5), Vector3(32.8, 0, 14.5), Vector3(14.2, 0, 17.5), Vector3(45.8, 0, 42.5)]:
		_cil(p + Vector3(0, 0.24, 0), 0.17, 0.48, Color(0.62, 0.28, 0.10))
		_cil(p + Vector3(0, 0.30, 0), 0.185, 0.10, Color(0.80, 0.78, 0.72))
		_box(p + Vector3(0, 0.03, 0), Vector3(0.42, 0.05, 0.42), Color(0.50, 0.24, 0.10))
	for k in 110:
		var c := Vector2i(rng.randi_range(1, 58), rng.randi_range(1, 58))
		if not _m._su_viale(c) and not _m._su_secondaria(c) and not _m._in_piazza(c):
			var p := Mappa.at(c) + Vector3(rng.randf_range(-0.35, 0.35), 0, rng.randf_range(-0.35, 0.35))
			for j in 3:
				_boxr(p + Vector3(rng.randf_range(-0.12, 0.12), 0.11, rng.randf_range(-0.12, 0.12)),
					Vector3(0.05, rng.randf_range(0.18, 0.34), 0.16),
					[Color(0.07, 0.16, 0.07), Color(0.10, 0.20, 0.08), Color(0.13, 0.19, 0.07)][rng.randi() % 3],
					Vector3(rng.randf_range(-24, 24), rng.randf() * 180, rng.randf_range(-24, 24)))


## Cavi che penzolano sul viale tra i lampioni, con la pancia.
func _cavi() -> void:
	for z in [12.5, 26.5, 33.5, 47.5]:
		var a := Vector3(27.45, 2.45, z); var b := Vector3(32.55, 2.45, z)
		for k in 10:
			var t := (k + 0.5) / 10.0
			var p := a.lerp(b, t) + Vector3(0, -sin(t * PI) * 0.45, 0)
			_box(p, Vector3(0.56, 0.035, 0.035), Color(0.05, 0.05, 0.06))


## Manifesti e cartelli ai muretti della piazza, come i cartelli del Magazzino.
func _manifesti(rng: RandomNumberGenerator) -> void:
	var colori := [Color(0.62, 0.50, 0.34), Color(0.48, 0.20, 0.14), Color(0.20, 0.36, 0.40), Color(0.55, 0.42, 0.18)]
	for i in 8:
		var x := 24.5 + i * 1.6
		_box(Vector3(x, 0.55, 22.08), Vector3(0.55, 0.75, 0.03), colori[i % 4], rng.randf_range(-4, 4))
		_box(Vector3(60.0 - x, 0.55, 37.92), Vector3(0.55, 0.75, 0.03), colori[(i + 2) % 4], rng.randf_range(-4, 4))
	for j in 6:
		var z := 25.5 + j * 1.7
		_box(Vector3(22.08, 0.55, z), Vector3(0.03, 0.75, 0.55), colori[j % 4], rng.randf_range(-4, 4))
		_box(Vector3(37.92, 0.55, 60.0 - z), Vector3(0.03, 0.75, 0.55), colori[(j + 1) % 4], rng.randf_range(-4, 4))
