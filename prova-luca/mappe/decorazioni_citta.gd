class_name DecorazioniCitta
extends Node3D
## Decorazioni della Citta distrutta allo standard visivo Magazzino (regola 13,
## decisione Nicholas 23/12/2026): materiali vissuti, finestre e insegne, tetti
## rotti che lasciano vedere gli interni arredati, alberi veri, auto distrutte
## riconoscibili, segni a terra (olio, gomme, cartoni, carte, tombini, crepe),
## parco vissuto, cavi tra i lampioni. Solo grafica: regole, caselle, coperture
## e simmetria non cambiano. Tutto istanziato MultiMesh per materiale: poche
## draw call su grafica integrata (prima erano centinaia di nodi singoli).
var totale := 0
var _m: MappaCitta
var _mat_cache := {}
var _batch := {}


func prepara(m: MappaCitta) -> void:
	_m = m
	var rng := RandomNumberGenerator.new(); rng.seed = 2312
	for e in m._edifici_tutti(): _edificio(e, rng)
	_parco(rng)
	_strade(rng)
	_terra_vissuta(rng)
	# alberi del parco e lungo le strade (a coppie specchiate)
	for c in [Vector2i(21, 15), Vector2i(26, 15), Vector2i(20, 19), Vector2i(27, 19),
			Vector2i(11, 8), Vector2i(14, 22), Vector2i(30, 24), Vector2i(17, 29), Vector2i(36, 28)]:
		for q in [c, m._specchio(c)]: _albero(Mappa.at(q), rng)
	# lampioni con braccio e testa calda, qualcuno rotto
	var n := 0
	for c in [Vector2i(33, 5), Vector2i(29, 11), Vector2i(25, 17), Vector2i(18, 25),
			Vector2i(28, 25), Vector2i(12, 12), Vector2i(12, 20), Vector2i(35, 14)]:
		for q in [c, m._specchio(c)]:
			n += 1
			_lampione(Mappa.at(q) + Vector3(0.35, 0, 0.35), 1.0 if q.x < 24 else -1.0, rng, n % 5 == 0)
	_cavi()
	# macchine distrutte sulle celle di copertura, come le auto della Cittadina
	var celle := m._auto_celle()
	for i in range(0, celle.size(), 2):
		var a: Vector2i = celle[i]; var b: Vector2i = celle[i + 1]
		var centro := (Mappa.at(a) + Mappa.at(b)) / 2
		var dir := Vector2(b - a).normalized()
		_auto(centro, -rad_to_deg(dir.angle()) + rng.randf_range(-7, 7), rng)
		_cil(centro + Vector3(0, 0.02, 0), 0.95, 0.03, Color(0.045, 0.045, 0.05))
		_macerie(centro, rng, 5, 1.0)
	_flush()


# --- materiali e istanze (stesso shader vissuto della Cittadina) ---

static var _shader: Shader
const CODICE := """
shader_type spatial;
uniform vec4 colore : source_color;
uniform float emissione = 0.0;
uniform sampler2D fog_map : filter_linear, repeat_disable, hint_default_white;
uniform vec2 map_size = vec2(48.0, 36.0);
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


func _macerie(centro: Vector3, rng: RandomNumberGenerator, n: int, raggio: float) -> void:
	var toni := [Color(0.36, 0.34, 0.31), Color(0.30, 0.27, 0.24), Color(0.42, 0.36, 0.30), Color(0.26, 0.24, 0.23)]
	for k in n:
		_boxr(centro + Vector3(rng.randf_range(-raggio, raggio), rng.randf_range(0.03, 0.15), rng.randf_range(-raggio, raggio)),
			Vector3(rng.randf_range(0.18, 0.7), rng.randf_range(0.08, 0.28), rng.randf_range(0.18, 0.6)),
			toni[rng.randi() % toni.size()], Vector3(rng.randf_range(-14, 14), rng.randf() * 180, rng.randf_range(-14, 14)))


func _ciuffo(p: Vector3, rng: RandomNumberGenerator) -> void:
	var verdi := [Color(0.07, 0.16, 0.07), Color(0.10, 0.20, 0.08), Color(0.13, 0.19, 0.07)]
	for k in 3:
		_boxr(p + Vector3(rng.randf_range(-0.12, 0.12), 0.11, rng.randf_range(-0.12, 0.12)),
			Vector3(0.05, rng.randf_range(0.18, 0.34), 0.16), verdi[rng.randi() % 3],
			Vector3(rng.randf_range(-24, 24), rng.randf() * 180, rng.randf_range(-24, 24)))


func _albero(p: Vector3, rng: RandomNumberGenerator) -> void:
	var h := rng.randf_range(1.25, 1.8)
	_cil(p + Vector3(0, h / 2, 0), 0.10, h, Color(0.19, 0.13, 0.09), 0, Vector3(rng.randf_range(-5, 5), 0, rng.randf_range(-5, 5)))
	for k in 3:
		var a := rng.randf() * TAU
		_cil(p + Vector3(cos(a) * 0.30, h + 0.18, sin(a) * 0.30), 0.045, 0.85, Color(0.17, 0.12, 0.09), 0,
			Vector3(sin(a) * 52, 0, -cos(a) * 52))
	var toni := [Color(0.065, 0.15, 0.075), Color(0.085, 0.18, 0.085), Color(0.11, 0.19, 0.07)]
	for k in 4:
		_sfera(p + Vector3(rng.randf_range(-0.42, 0.42), h + rng.randf_range(0.42, 0.85), rng.randf_range(-0.42, 0.42)),
			rng.randf_range(0.48, 0.78), toni[rng.randi() % 3], 0.78)
	_ciuffo(p + Vector3(0.35, 0, 0.2), rng)


func _lampione(p: Vector3, verso: float, rng: RandomNumberGenerator, rotto := false) -> void:
	var tilt := rng.randf_range(7, 13) if rotto else 0.0
	_cil(p + Vector3(0, 0.14, 0), 0.13, 0.28, Color(0.16, 0.17, 0.19))
	_cil(p + Vector3(0, 1.25, 0), 0.045, 2.5, Color(0.13, 0.14, 0.16), 0, Vector3(0, 0, tilt))
	_box(p + Vector3(verso * 0.30, 2.48, 0), Vector3(0.68, 0.06, 0.08), Color(0.13, 0.14, 0.16))
	_box(p + Vector3(verso * 0.58, 2.42, 0), Vector3(0.34, 0.09, 0.20), Color(0.20, 0.20, 0.21))
	if not rotto:
		_box(p + Vector3(verso * 0.58, 2.36, 0), Vector3(0.27, 0.04, 0.14), Color(1.0, 0.70, 0.36), 0, 2.2)


## Cavi che penzolano tra i lampioni della diagonale: segmenti con la pancia.
func _cavi() -> void:
	var punti := [Vector3(33.85, 2.45, 5.85), Vector3(29.85, 2.45, 11.85), Vector3(25.85, 2.45, 17.85)]
	for s in punti.size() - 1:
		for k in 10:
			var t := (k + 0.5) / 10.0
			var p: Vector3 = punti[s].lerp(punti[s + 1], t) + Vector3(0, -sin(t * PI) * 0.42, 0)
			var d: Vector3 = punti[s + 1] - punti[s]
			_box(p, Vector3(0.035, 0.035, d.length() / 10.0 + 0.05), Color(0.05, 0.05, 0.06), -rad_to_deg(atan2(d.x, d.z)))


func _finestra(p: Vector3, rot_y: float, rng: RandomNumberGenerator, persiane: bool) -> void:
	var dir := Vector3(sin(deg_to_rad(rot_y)), 0, cos(deg_to_rad(rot_y)))
	var lato := Vector3(dir.z, 0, -dir.x)
	_box(p, Vector3(0.62, 0.72, 0.07), Color(0.46, 0.42, 0.37), rot_y)
	var acceso := rng.randf() < 0.18
	var freddo := rng.randf() < 0.35
	var vetro := Color(0.62, 0.80, 1.0) if (acceso and freddo) else Color(1.0, 0.66, 0.30) if acceso else Color(0.055, 0.085, 0.115)
	_box(p + dir * 0.025, Vector3(0.50, 0.60, 0.05), vetro, rot_y, 0.9 if acceso else 0.0)
	_box(p + dir * 0.055, Vector3(0.045, 0.60, 0.03), Color(0.30, 0.27, 0.24), rot_y)
	_box(p + dir * 0.055, Vector3(0.50, 0.045, 0.03), Color(0.30, 0.27, 0.24), rot_y)
	_box(p + Vector3(0, -0.42, 0) + dir * 0.06, Vector3(0.72, 0.08, 0.16), Color(0.40, 0.37, 0.33), rot_y)
	if rng.randf() < 0.30:
		_boxr(p + dir * 0.08, Vector3(0.78, 0.13, 0.035), Color(0.34, 0.24, 0.15), Vector3(0, rot_y, rng.randf_range(24, 42)))
	if persiane:
		var col: Color = [Color(0.16, 0.28, 0.20), Color(0.20, 0.26, 0.34), Color(0.38, 0.22, 0.14)][rng.randi() % 3]
		for s in [-1.0, 1.0]:
			var q: Vector3 = p + lato * (0.48 * s) + dir * 0.03
			_boxr(q, Vector3(0.30, 0.68, 0.04), col, Vector3(0, rot_y + (rng.randf_range(8, 30) if rng.randf() < 0.3 else 0.0), 0))


## Insegna con lettere a blocchi, come le scritte del Magazzino (DEPOSITO 7).
func _insegna(centro: Vector3, larghezza: float, fuori: float, colore: Color, rng: RandomNumberGenerator) -> void:
	_box(centro, Vector3(larghezza, 0.36, 0.09), colore, 0, 0.30)
	for i in int(larghezza / 0.42):
		if rng.randf() < 0.84:
			_box(centro + Vector3(-larghezza / 2 + 0.25 + i * 0.42, 0, fuori * 0.06),
				Vector3(0.20, rng.randf_range(0.15, 0.25), 0.03), Color(0.92, 0.80, 0.52), 0, 0.55)


func _interno(e: Array, rng: RandomNumberGenerator) -> void:
	var x0: float = e[0]; var y0: float = e[1]; var w: float = e[2]; var h: float = e[3]
	var centro := Vector3(x0 + w / 2.0, 0, y0 + h / 2.0)
	_box(centro + Vector3(0, 0.018, 0), Vector3(w * 0.55, 0.03, h * 0.5),
		Color(0.34, 0.16, 0.12) if e[4] == 0 else Color(0.20, 0.23, 0.25))
	_box(centro + Vector3(0, 0.035, 0), Vector3(w * 0.55 - 0.35, 0.012, h * 0.5 - 0.35),
		Color(0.42, 0.24, 0.15) if e[4] == 0 else Color(0.26, 0.29, 0.31))
	if e[4] == 1:
		# magazzino: linee gialle a terra, cartoni, olio, come il riferimento
		for dz in [-h * 0.28, h * 0.28]:
			_box(centro + Vector3(0, 0.02, dz), Vector3(w - 1.2, 0.015, 0.09), Color(0.55, 0.38, 0.05))
		for k in 6:
			_box(Vector3(x0 + rng.randf_range(1.0, w - 1.0), 0.05, y0 + rng.randf_range(1.0, h - 1.0)),
				Vector3(rng.randf_range(0.6, 0.95), 0.07, rng.randf_range(0.6, 0.9)), Color(0.52, 0.40, 0.26), rng.randf() * 180)
			_cil(Vector3(x0 + rng.randf_range(1.0, w - 1.0), 0.015, y0 + rng.randf_range(1.0, h - 1.0)),
				rng.randf_range(0.4, 0.7), 0.02, Color(0.04, 0.04, 0.045))
	elif e[4] == 2:
		# supermercato: banco, scaffali a parete con merce colorata
		_box(Vector3(x0 + w * 0.30, 0.30, y0 + 1.15), Vector3(w * 0.42, 0.60, 0.55), Color(0.36, 0.25, 0.16))
		_box(Vector3(x0 + w * 0.30, 0.63, y0 + 1.15), Vector3(w * 0.46, 0.06, 0.65), Color(0.48, 0.36, 0.22))
		for sx in [x0 + 0.42, x0 + w - 0.42]:
			_box(Vector3(sx, 0.55, centro.z), Vector3(0.42, 1.10, h * 0.62), Color(0.30, 0.22, 0.15))
			for j in 9:
				_box(Vector3(sx, rng.randf_range(0.25, 0.95), y0 + 0.8 + j * (h - 1.6) / 8.0),
					Vector3(0.30, rng.randf_range(0.16, 0.30), 0.20),
					[Color(0.55, 0.32, 0.14), Color(0.20, 0.36, 0.30), Color(0.50, 0.44, 0.28), Color(0.42, 0.18, 0.16)][rng.randi() % 4])
	else:
		# casa vissuta: letto, divano, tavolo, armadio contro le pareti
		_box(Vector3(x0 + 1.05, 0.20, y0 + 0.85), Vector3(1.55, 0.34, 0.95), Color(0.40, 0.34, 0.28))
		_box(Vector3(x0 + 0.85, 0.42, y0 + 0.85), Vector3(1.05, 0.14, 0.88), Color(0.30, 0.34, 0.42))
		_box(Vector3(x0 + 1.55, 0.44, y0 + 0.85), Vector3(0.38, 0.16, 0.60), Color(0.62, 0.60, 0.54))
		_box(Vector3(x0 + w - 0.75, 0.28, y0 + h - 0.85), Vector3(1.15, 0.42, 0.62), Color(0.26, 0.32, 0.28))
		_box(Vector3(x0 + w - 0.75, 0.58, y0 + h - 0.58), Vector3(1.15, 0.55, 0.20), Color(0.22, 0.28, 0.24))
		_box(Vector3(centro.x + w * 0.18, 0.30, centro.z), Vector3(1.25, 0.08, 0.85), Color(0.42, 0.30, 0.19))
		for dx in [-0.52, 0.52]:
			for dz in [-0.32, 0.32]:
				_box(Vector3(centro.x + w * 0.18 + dx, 0.15, centro.z + dz), Vector3(0.08, 0.30, 0.08), Color(0.30, 0.21, 0.14))
		_box(Vector3(x0 + w - 0.45, 0.72, y0 + 1.0), Vector3(0.55, 1.45, 1.25), Color(0.33, 0.23, 0.15))
	# carte sparse e trave caduta, come gli uffici del Magazzino
	for k in 5:
		_box(Vector3(x0 + rng.randf_range(0.7, w - 0.7), 0.03, y0 + rng.randf_range(0.7, h - 0.7)),
			Vector3(0.34, 0.012, 0.46), Color(0.72, 0.70, 0.64), rng.randf() * 180)
	_boxr(centro + Vector3(rng.randf_range(-1, 1), 0.16, rng.randf_range(-1, 1)),
		Vector3(minf(w, h) * 0.8, 0.16, 0.20), Color(0.24, 0.17, 0.11),
		Vector3(0, rng.randf() * 180, rng.randf_range(-6, 6)))
	_macerie(centro, rng, 6, minf(w, h) * 0.32)


func _edificio(e: Array, rng: RandomNumberGenerator) -> void:
	var x0: float = e[0]; var y0: float = e[1]; var w: float = e[2]; var h: float = e[3]
	var centro := Vector3(x0 + w / 2.0, 0, y0 + h / 2.0)
	var tetto := Color(0.46, 0.28, 0.17) if e[4] == 0 else Color(0.24, 0.26, 0.29)
	var intonaco: Color = [Color(0.52, 0.44, 0.34), Color(0.48, 0.38, 0.30), Color(0.44, 0.42, 0.38), Color(0.50, 0.36, 0.28)][rng.randi() % 4]
	# cornice, zoccolo, pilastri d'angolo
	_box(Vector3(centro.x, 1.00, y0 - 0.05), Vector3(w + 0.28, 0.14, 0.24), intonaco)
	_box(Vector3(centro.x, 1.00, y0 + h + 0.05), Vector3(w + 0.28, 0.14, 0.24), intonaco)
	_box(Vector3(x0 - 0.05, 1.00, centro.z), Vector3(0.24, 0.14, h + 0.28), intonaco)
	_box(Vector3(x0 + w + 0.05, 1.00, centro.z), Vector3(0.24, 0.14, h + 0.28), intonaco)
	_box(Vector3(centro.x, 0.10, y0 - 0.04), Vector3(w + 0.16, 0.20, 0.16), Color(0.30, 0.28, 0.26))
	_box(Vector3(centro.x, 0.10, y0 + h + 0.04), Vector3(w + 0.16, 0.20, 0.16), Color(0.30, 0.28, 0.26))
	for cx in [x0, x0 + w]:
		for cy in [y0, y0 + h]:
			_box(Vector3(cx, 0.52, cy), Vector3(0.30, 1.05, 0.30), intonaco.darkened(0.12))
	# finestre sui quattro lati, alcune accese calde o fredde
	for i in range(1, int(w), 2):
		_finestra(Vector3(x0 + i + 0.5, 0.60, y0 - 0.03), 180, rng, e[4] == 0)
		_finestra(Vector3(x0 + i + 0.5, 0.60, y0 + h + 0.03), 0, rng, e[4] == 0)
	for j in range(1, int(h), 2):
		_finestra(Vector3(x0 - 0.03, 0.60, y0 + j + 0.5), -90, rng, e[4] == 0)
		_finestra(Vector3(x0 + w + 0.03, 0.60, y0 + j + 0.5), 90, rng, e[4] == 0)
	if e[4] == 1:
		_insegna(Vector3(centro.x, 1.22, y0 - 0.20), w * 0.66, -1.0, Color(0.16, 0.30, 0.34), rng)
		_insegna(Vector3(centro.x, 1.22, y0 + h + 0.20), w * 0.66, 1.0, Color(0.16, 0.30, 0.34), rng)
		# lucernari: cornici sul tetto aperto, si vede dentro
		for i in range(1, int(w) - 1, 2):
			_box(Vector3(x0 + i + 0.5, 1.42, centro.z), Vector3(0.16, 0.12, h - 0.6), Color(0.16, 0.17, 0.19))
	elif e[4] == 2:
		for lato_z in [y0 - 0.18, y0 + h + 0.18]:
			var fuori := -1.0 if lato_z < centro.z else 1.0
			_insegna(Vector3(centro.x, 1.18, lato_z), w * 0.72, fuori, Color(0.55, 0.34, 0.10), rng)
			for i in int(w * 0.62 / 0.45):
				_boxr(Vector3(centro.x - w * 0.29 + i * 0.45, 0.94, lato_z + fuori * 0.34),
					Vector3(0.45, 0.045, 0.78), Color(0.52, 0.30, 0.16) if i % 2 == 0 else Color(0.72, 0.64, 0.50),
					Vector3(fuori * 17, 0, rng.randf_range(-2, 2)))
			_box(Vector3(centro.x, 0.42, lato_z + fuori * 0.02), Vector3(w * 0.58, 0.72, 0.06), Color(0.07, 0.11, 0.14))
	# tetto rotto: falde parziali inclinate, travature, tegole, camino, antenna
	# il magazzino resta piu aperto: lucernari e interno leggibile come il riferimento
	var kf: float = 0.55 if e[4] == 1 else 1.0
	_boxr(centro + Vector3(-w * 0.33, 1.36, -h * 0.18), Vector3(w * 0.30 * kf, 0.13, h * 0.52 * kf), tetto,
		Vector3(rng.randf_range(-5, 5), rng.randf_range(-4, 4), rng.randf_range(7, 13)))
	_boxr(centro + Vector3(w * 0.36, 1.24, h * 0.26), Vector3(w * 0.24 * kf, 0.13, h * 0.40 * kf), tetto.darkened(0.28),
		Vector3(rng.randf_range(-7, 7), rng.randf_range(-9, 9), rng.randf_range(-13, -7)))
	_boxr(centro + Vector3(w * 0.05, 1.48, -h * 0.40), Vector3(w * 0.42 * kf, 0.12, h * 0.17 * kf), tetto.darkened(0.14),
		Vector3(rng.randf_range(8, 14), rng.randf_range(-3, 3), 0))
	for i in int(w * 0.30 / 0.34):
		_box(Vector3(centro.x - w * 0.47 + i * 0.34, 1.48, centro.z - h * 0.18), Vector3(0.07, 0.06, h * 0.50), tetto.darkened(0.32))
	for i in range(1, int(w)):
		if i % 2 == 0: continue
		_boxr(Vector3(x0 + i + 0.5, 1.18, centro.z), Vector3(0.13, 0.11, h - 0.4), Color(0.22, 0.16, 0.11),
			Vector3(rng.randf_range(-3, 3), rng.randf_range(-3, 3), 0))
	_box(Vector3(x0 + w * 0.78, 1.55, y0 + h * 0.22), Vector3(0.42, 0.75, 0.42), Color(0.42, 0.28, 0.20))
	_box(Vector3(x0 + w * 0.78, 1.96, y0 + h * 0.22), Vector3(0.54, 0.10, 0.54), Color(0.34, 0.31, 0.29))
	_cil(Vector3(x0 + w * 0.20, 1.85, y0 + h * 0.80), 0.025, 1.15, Color(0.16, 0.16, 0.17), 0, Vector3(0, 0, rng.randf_range(-9, 9)))
	for j in 3:
		_box(Vector3(x0 + w * 0.20, 2.05 + j * 0.18, y0 + h * 0.80), Vector3(0.62 - j * 0.14, 0.03, 0.03), Color(0.16, 0.16, 0.17))
	_interno(e, rng)
	_macerie(Vector3(centro.x, 0, y0 - 0.45), rng, 6, w / 2.0)
	_macerie(Vector3(centro.x, 0, y0 + h + 0.45), rng, 6, w / 2.0)
	# manifesti e cartelli ai muri, come i cartelli del Magazzino
	for k in 3:
		var col: Color = [Color(0.62, 0.50, 0.34), Color(0.48, 0.20, 0.14), Color(0.20, 0.36, 0.40)][k % 3]
		_box(Vector3(x0 + rng.randf_range(1.0, w - 1.0), 0.55, y0 + h + 0.075), Vector3(0.55, 0.75, 0.03), col, rng.randf_range(-4, 4))
		_box(Vector3(x0 + rng.randf_range(1.0, w - 1.0), 0.55, y0 - 0.075), Vector3(0.55, 0.75, 0.03), col.darkened(0.15), rng.randf_range(-4, 4))


func _parco(rng: RandomNumberGenerator) -> void:
	# sentieri a croce consumati, panchine, fioriere, plinto con statua caduta
	for i in range(19, 29):
		_box(Vector3(i + 0.5, 0.015, 17.5), Vector3(0.96, 0.02, 0.8), Color(0.30, 0.29, 0.26))
	for j in range(13, 23):
		_box(Vector3(23.5, 0.015, j + 0.5), Vector3(0.8, 0.02, 0.96), Color(0.30, 0.29, 0.26))
	for p in [Vector2i(20, 14), Vector2i(27, 21), Vector2i(20, 21), Vector2i(27, 14)]:
		var q := Mappa.at(p); var rot := rng.randf_range(-12, 12)
		_box(q + Vector3(0, 0.28, 0), Vector3(1.45, 0.08, 0.45), Color(0.38, 0.27, 0.17), rot)
		_boxr(q + Vector3(0, 0.52, -0.24), Vector3(1.45, 0.42, 0.07), Color(0.34, 0.24, 0.15), Vector3(-10, rot, 0))
		for dx in [-0.58, 0.58]:
			_box(q + Vector3(dx, 0.14, 0), Vector3(0.09, 0.28, 0.42), Color(0.14, 0.14, 0.15), rot)
	for p in [Vector2i(21, 13), Vector2i(26, 22), Vector2i(21, 22), Vector2i(26, 13)]:
		var q := Mappa.at(p)
		_box(q + Vector3(0, 0.20, 0), Vector3(1.15, 0.40, 1.15), Color(0.38, 0.35, 0.32))
		_box(q + Vector3(0, 0.44, 0), Vector3(1.0, 0.10, 1.0), Color(0.16, 0.13, 0.10))
		_sfera(q + Vector3(0, 0.72, 0), 0.48, Color(0.08, 0.17, 0.08), 0.72)
	_cil(Vector3(23.5, 0.09, 17.5), 1.05, 0.18, Color(0.36, 0.34, 0.31))
	_boxr(Vector3(24.3, 0.20, 17.9), Vector3(1.5, 0.38, 0.5), Color(0.40, 0.42, 0.40), Vector3(0, 38, 8))
	_sfera(Vector3(25.0, 0.24, 18.4), 0.25, Color(0.42, 0.44, 0.42), 0.9)
	for k in 46:
		var c := Vector2i(rng.randi_range(19, 28), rng.randi_range(13, 22))
		if _m._nel_parco(c):
			_ciuffo(Mappa.at(c) + Vector3(rng.randf_range(-0.35, 0.35), 0, rng.randf_range(-0.35, 0.35)), rng)


func _strade(rng: RandomNumberGenerator) -> void:
	# mezzeria consumata: diagonale, laterali, bassa; strisce pedonali
	for y in range(1, 35, 2):
		_box(Vector3(36.5 - 0.657 * y, 0.02, y + 0.5), Vector3(0.14, 0.015, 0.9), Color(0.55, 0.53, 0.45), 33)
	for y in range(1, 35, 2):
		_box(Vector3(12.5, 0.02, y + 0.5), Vector3(0.13, 0.015, 0.85), Color(0.52, 0.50, 0.43))
		_box(Vector3(35.5, 0.02, y + 0.5), Vector3(0.13, 0.015, 0.85), Color(0.52, 0.50, 0.43))
	for x in range(14, 47, 2):
		_box(Vector3(x + 0.5, 0.02, 26.5), Vector3(0.85, 0.015, 0.13), Color(0.52, 0.50, 0.43))
	for i in 5:
		_box(Vector3(22.6 + i * 0.55, 0.02, 25.6), Vector3(0.34, 0.015, 1.5), Color(0.58, 0.57, 0.52))
		_box(Vector3(22.6 + i * 0.55, 0.02, 10.4), Vector3(0.34, 0.015, 1.5), Color(0.58, 0.57, 0.52))
	# tombini, crepe, detriti sull'asfalto
	for p in [Vector2i(12, 9), Vector2i(35, 26), Vector2i(24, 26), Vector2i(23, 9),
			Vector2i(30, 14), Vector2i(17, 21), Vector2i(12, 27), Vector2i(35, 8)]:
		var q := Mappa.at(p)
		_cil(q + Vector3(0, 0.025, 0), 0.34, 0.035, Color(0.16, 0.16, 0.17))
		_cil(q + Vector3(0, 0.045, 0), 0.26, 0.02, Color(0.22, 0.22, 0.23))
		for i in 3:
			_box(q + Vector3(0, 0.06, -0.14 + i * 0.14), Vector3(0.40, 0.015, 0.045), Color(0.10, 0.10, 0.11))
	for k in 70:
		var p := Vector3(rng.randf_range(1.5, 46.5), 0.018, rng.randf_range(1.5, 34.5))
		if _m._su_strada(Vector2i(int(p.x), int(p.z))):
			_box(p, Vector3(rng.randf_range(0.5, 1.4), 0.014, 0.07), Color(0.045, 0.045, 0.05), rng.randf() * 180)
	# cartelli di stop piegati agli incroci
	for p in [Vector3(13.8, 0, 25.2), Vector3(34.2, 0, 10.8), Vector3(20.2, 0, 12.2), Vector3(27.8, 0, 23.8)]:
		_cil(p + Vector3(0, 0.75, 0), 0.04, 1.5, Color(0.30, 0.31, 0.32), 0, Vector3(0, 0, 7))
		_cil(p + Vector3(-0.12, 1.62, 0), 0.34, 0.05, Color(0.60, 0.14, 0.10), 0.12, Vector3(90, 0, 7))
		_box(p + Vector3(-0.12, 1.62, -0.04), Vector3(0.42, 0.11, 0.03), Color(0.85, 0.83, 0.78))


## Segni vissuti a terra come nel Magazzino: olio, gomme, cartoni, carte, coni.
func _terra_vissuta(rng: RandomNumberGenerator) -> void:
	# segni di gomme in curva sulla diagonale e nel piazzale del magazzino
	for k in 26:
		var y := 3.0 + k * 1.15
		var x := 36.5 - 0.657 * y
		for s in [-0.42, 0.42]:
			_box(Vector3(x + s, 0.016, y), Vector3(0.16, 0.012, 1.05), Color(0.035, 0.035, 0.04), 33)
	for k in 12:
		var t := k / 11.0
		var p := Vector3(8.5 + sin(t * 2.4) * 2.2, 0.016, 21.5 + t * 6.5)
		for s in [-0.42, 0.42]:
			_box(p + Vector3(s, 0, 0), Vector3(0.16, 0.012, 0.7), Color(0.035, 0.035, 0.04), cos(t * 2.4) * 28)
			_box(Vector3(48.0, 0, 36.0) - p + Vector3(s, 0.016, 0), Vector3(0.16, 0.012, 0.7), Color(0.035, 0.035, 0.04), cos(t * 2.4) * 28 + 180)
	# olio, cartoni e carte distanziati sulle strade e nei cortili (a coppie specchiate)
	var posti := [Vector2(12.5, 15.5), Vector2(30.5, 9.5), Vector2(18.5, 26.5), Vector2(8.5, 24.5),
		Vector2(24.5, 8.5), Vector2(15.5, 18.5), Vector2(33.5, 20.5), Vector2(20.5, 30.5)]
	for q in posti:
		for p in [q, Vector2(48.0, 36.0) - q]:
			_cil(Vector3(p.x, 0.015, p.y), rng.randf_range(0.5, 0.8), 0.02, Color(0.04, 0.04, 0.045))
			_box(Vector3(p.x + 0.9, 0.05, p.y + 0.6), Vector3(0.85, 0.07, 0.8), Color(0.52, 0.40, 0.26), rng.randf() * 180)
			_box(Vector3(p.x - 0.8, 0.03, p.y - 0.5), Vector3(0.34, 0.012, 0.46), Color(0.72, 0.70, 0.64), rng.randf() * 180)
			_box(Vector3(p.x + 0.4, 0.03, p.y - 0.9), Vector3(0.34, 0.012, 0.46), Color(0.66, 0.64, 0.58), rng.randf() * 180)
	# coni rovesciati e vegetazione nelle crepe dei marciapiedi
	for p in [Vector3(13.2, 0, 17.5), Vector3(34.8, 0, 18.5), Vector3(22.5, 0, 25.5), Vector3(25.5, 0, 10.5)]:
		_cil(p + Vector3(0, 0.24, 0), 0.17, 0.48, Color(0.62, 0.28, 0.10))
		_cil(p + Vector3(0, 0.30, 0), 0.185, 0.10, Color(0.80, 0.78, 0.72))
		_box(p + Vector3(0, 0.03, 0), Vector3(0.42, 0.05, 0.42), Color(0.50, 0.24, 0.10))
	for k in 90:
		var c := Vector2i(rng.randi_range(1, 46), rng.randi_range(1, 34))
		if not _m._su_strada(c) and not _m._nel_parco(c):
			_ciuffo(Mappa.at(c) + Vector3(rng.randf_range(-0.35, 0.35), 0, rng.randf_range(-0.35, 0.35)), rng)


func _locale(centro: Vector3, rot: float, p: Vector3) -> Vector3:
	var a := deg_to_rad(rot)
	return centro + Vector3(p.x * cos(a) + p.z * sin(a), p.y, -p.x * sin(a) + p.z * cos(a))


func _pezzo(centro: Vector3, rot: float, pos: Vector3, size: Vector3, colore: Color, rot_z := 0.0, em := 0.0) -> void:
	_boxr(_locale(centro, rot, pos), size, colore, Vector3(0, rot, rot_z), em)


func _ruota(centro: Vector3, rot: float, pos: Vector3, raggio: float) -> void:
	_cil(_locale(centro, rot, pos), raggio, 0.16, Color(0.045, 0.045, 0.05), 0, Vector3(90, rot, 0))
	_cil(_locale(centro, rot, pos + Vector3(0, 0, signf(pos.z) * 0.09)), raggio * 0.48, 0.05,
		Color(0.32, 0.33, 0.34), 0, Vector3(90, rot, 0))


## Auto distrutta riconoscibile, come quelle della Cittadina.
func _auto(centro: Vector3, rot: float, rng: RandomNumberGenerator) -> void:
	var colori := [Color(0.46, 0.17, 0.11), Color(0.17, 0.26, 0.38), Color(0.42, 0.40, 0.37), Color(0.24, 0.34, 0.22), Color(0.52, 0.42, 0.20)]
	var col: Color = colori[rng.randi() % colori.size()]
	_pezzo(centro, rot, Vector3(0, 0.32, 0), Vector3(1.82, 0.40, 0.78), col)
	_pezzo(centro, rot, Vector3(0.68, 0.50, 0), Vector3(0.55, 0.10, 0.74), col.lightened(0.08), rng.randf_range(-4, 4))
	_pezzo(centro, rot, Vector3(-0.10, 0.66, 0), Vector3(0.94, 0.34, 0.72), Color(0.07, 0.10, 0.14))
	_pezzo(centro, rot, Vector3(-0.10, 0.86, 0), Vector3(1.0, 0.08, 0.76), col.darkened(0.18), rng.randf_range(-5, 5))
	for sx in [-0.52, 0.32]:
		for sz in [-0.37, 0.37]:
			_pezzo(centro, rot, Vector3(sx, 0.66, sz), Vector3(0.09, 0.36, 0.06), col)
	_boxr(_locale(centro, rot, Vector3(0.86, 0.72, 0)), Vector3(0.62, 0.05, 0.70), col.darkened(0.12), Vector3(0, rot, 42))
	_pezzo(centro, rot, Vector3(0.72, 0.46, 0), Vector3(0.42, 0.22, 0.56), Color(0.13, 0.13, 0.14))
	_boxr(_locale(centro, rot, Vector3(-0.05, 0.42, 0.62)), Vector3(0.72, 0.52, 0.05), col.darkened(0.15),
		Vector3(0, rot + rng.randf_range(40, 68), 0))
	for sz in [-0.28, 0.28]:
		_cil(_locale(centro, rot, Vector3(0.93, 0.40, sz)), 0.085, 0.06, Color(0.66, 0.62, 0.46), 0.25, Vector3(0, rot, 90))
		_pezzo(centro, rot, Vector3(-0.93, 0.42, sz), Vector3(0.06, 0.11, 0.20), Color(0.52, 0.12, 0.10), 0, 0.2)
	_pezzo(centro, rot, Vector3(0.95, 0.22, 0), Vector3(0.12, 0.15, 0.84), Color(0.26, 0.27, 0.28))
	_pezzo(centro, rot, Vector3(-0.95, 0.22, 0), Vector3(0.12, 0.15, 0.84), Color(0.26, 0.27, 0.28))
	for sx in [-0.62, 0.62]:
		for sz in [-0.40, 0.40]: _ruota(centro, rot, Vector3(sx, 0.20, sz), 0.20)
	for k in 4:
		_pezzo(centro, rot, Vector3(rng.randf_range(-0.8, 0.8), 0.54, rng.randf_range(-0.3, 0.3)),
			Vector3(rng.randf_range(0.2, 0.45), 0.025, rng.randf_range(0.15, 0.3)), Color(0.40, 0.22, 0.12), rng.randf_range(-25, 25))
