class_name MappaTavola
extends Mappa
## Terza mappa dalla tavola tecnica di Nicholas (22/12/2026): cittadina bellica
## semidistrutta 150x150 m. Una casella = 2,5 m, quindi 60x60 caselle.
## Metriche della tavola: viale principale 10 m (4 caselle), strade secondarie
## 7,5 m (3 caselle), vicoli tattici 2,5 m (1 casella), coperture basse 1 m e
## alte 2 m, crateri 5 m, carro 6,5x3,2x2,6 m, camion 7x2,4x2,8 m,
## auto 4,5x1,9x1,9 m. Piazza centrale con chiesa in rovina (landmark), zona
## commerciale a nord-ovest e sud-est, residenziale a nord-est e sud-ovest,
## posti di blocco sul viale, vicoli di fiancamento, linee di tiro interrotte.
## Simmetria rotazionale di 180 gradi: nessuna squadra ha vantaggi.

## Edifici di meta mappa: [x, y, larghezza, altezza, tipo, porte, brecce]
## tipo: 0 residenziale, 1 bottega/commerciale. Lati: 0 ovest 1 est 2 nord 3 sud.
const EDIFICI := [
	[3, 3, 9, 8, 1, [[1, 3], [3, 4]], [[1, 6]]],
	[3, 18, 9, 5, 1, [[1, 2], [2, 4]], [[3, 7]]],
	[18, 3, 7, 9, 1, [[0, 4], [3, 3]], [[1, 7]]],
	[18, 18, 4, 3, 1, [[0, 1], [2, 2]], []],
	[35, 3, 6, 9, 0, [[1, 4], [3, 2]], [[0, 7]]],
	[48, 3, 9, 8, 0, [[0, 3], [3, 4]], [[0, 6]]],
	[48, 18, 9, 5, 0, [[0, 2], [2, 4]], [[3, 1]]],
	[38, 18, 4, 3, 0, [[1, 1], [2, 1]], []],
	[3, 38, 9, 5, 0, [[1, 2], [3, 4]], [[2, 7]]],
	[18, 38, 7, 7, 0, [[0, 3], [2, 3]], [[1, 5]]],
]
const CHIESA := [26, 25, 8, 10]  # x, y, larghezza, altezza: centro esatto della mappa
const CRATERI := [Vector2i(24, 20), Vector2i(10, 30), Vector2i(20, 28), Vector2i(45, 24), Vector2i(30, 52)]


func _init() -> void:
	dimensione = Vector2i(60, 60)
	nome = "Cittadina (tavola tecnica)"
	raggio_vista = 18
	partenze = [
		[Vector2i(28, 55), Vector2i(26, 53), Vector2i(33, 53), Vector2i(27, 57), Vector2i(32, 57)],
		[Vector2i(31, 4), Vector2i(33, 6), Vector2i(26, 6), Vector2i(32, 2), Vector2i(27, 2)],
	]
	casse_carte = [
		Vector2i(29, 27), Vector2i(30, 32), Vector2i(23, 23), Vector2i(36, 36),
		Vector2i(7, 7), Vector2i(52, 52), Vector2i(52, 7), Vector2i(7, 52),
		Vector2i(15, 15), Vector2i(44, 44), Vector2i(27, 47), Vector2i(32, 12),
	]
	pattuglia = [
		[Vector2i(29, 47), Vector2i(29, 38), Vector2i(24, 30), Vector2i(29, 20), Vector2i(30, 12)],
		[Vector2i(30, 12), Vector2i(30, 21), Vector2i(35, 29), Vector2i(30, 39), Vector2i(29, 47)],
	]


func _specchio(c: Vector2i) -> Vector2i:
	return Vector2i(dimensione.x - 1 - c.x, dimensione.y - 1 - c.y)


func _edifici_tutti() -> Array:
	var out := []
	for e in EDIFICI:
		out.append(e)
		var porte := []
		for p in e[5]:
			var lato: int = [1, 0, 3, 2][p[0]]
			var scarto: int = (e[3] - 1 - p[1]) if p[0] < 2 else (e[2] - 1 - p[1])
			porte.append([lato, scarto])
		var brecce := []
		for p in e[6]:
			var lato2: int = [1, 0, 3, 2][p[0]]
			var scarto2: int = (e[3] - 1 - p[1]) if p[0] < 2 else (e[2] - 1 - p[1])
			brecce.append([lato2, scarto2])
		out.append([dimensione.x - e[0] - e[2], dimensione.y - e[1] - e[3], e[2], e[3], e[4], porte, brecce])
	return out


func _perimetro(x: int, y: int, w: int, h: int, aperture: Dictionary) -> void:
	for j in h:
		_wall(Vector2i(x - 1, y + j), Vector2i(x, y + j), aperture.has("0,%d" % j))
		_wall(Vector2i(x + w - 1, y + j), Vector2i(x + w, y + j), aperture.has("1,%d" % j))
	for i in w:
		_wall(Vector2i(x + i, y - 1), Vector2i(x + i, y), aperture.has("2,%d" % i))
		_wall(Vector2i(x + i, y + h - 1), Vector2i(x + i, y + h), aperture.has("3,%d" % i))


func _layout() -> void:
	for e in _edifici_tutti():
		var aperture := {}
		for p in e[5]: aperture["%d,%d" % [p[0], p[1]]] = true
		for p in e[6]: aperture["%d,%d" % [p[0], p[1]]] = true  # breccia passabile
		_perimetro(e[0], e[1], e[2], e[3], aperture)
		# divisori interni con varco: angoli ciechi, mai a chiudere le porte
		# angoli ciechi interni: oggetti e casse in _props, porte e brecce sfalsate
	# chiesa in rovina al centro: porte sui quattro lati, breccia a nord-ovest
	var c := CHIESA
	_perimetro(c[0], c[1], c[2], c[3], {"0,4": true, "0,5": true, "1,4": true, "1,5": true,
		"2,3": true, "2,4": true, "3,3": true, "3,4": true, "2,0": true, "3,7": true})
	# navate: due file di pilastri (muri corti) e coro in fondo
	for j in [2, 4, 5, 7]:
		_wall(Vector2i(c[0] + 1, c[1] + j), Vector2i(c[0] + 2, c[1] + j))
		_wall(Vector2i(c[0] + 5, c[1] + j), Vector2i(c[0] + 6, c[1] + j))
	for i in range(2, 6):
		if i != 3: _wall(Vector2i(c[0] + i, c[1] + 7), Vector2i(c[0] + i, c[1] + 8))
		if i != 4: _wall(Vector2i(c[0] + i, c[1] + 1), Vector2i(c[0] + i, c[1] + 2))
	# muretti bassi della piazza e dei cortili, con varchi (copertura alta 2 m in regole)
	for x in range(22, 38):
		if x not in [29, 30]: _wall(Vector2i(x, 21), Vector2i(x, 22)); _wall(Vector2i(x, 37), Vector2i(x, 38))
	for y in range(22, 38):
		if y not in [29, 30]: _wall(Vector2i(21, y), Vector2i(22, y)); _wall(Vector2i(37, y), Vector2i(38, y))

	# barricate dei posti di blocco e sul viale: varchi sfalsati, linee di tiro
	# interrotte sotto i 50 m della tavola (20 caselle)
	for x in [28, 30, 31]: _wall(Vector2i(x, 46), Vector2i(x, 47))
	for x in [28, 29, 31]: _wall(Vector2i(x, 12), Vector2i(x, 13))
	for x in [28, 29]: _wall(Vector2i(x, 19), Vector2i(x, 20))
	for x in [30, 31]: _wall(Vector2i(x, 39), Vector2i(x, 40))
	for x in [28, 31]: _wall(Vector2i(x, 33), Vector2i(x, 34)); _wall(Vector2i(x, 25), Vector2i(x, 26))
	for x in [28, 29, 30]: _wall(Vector2i(x, 8), Vector2i(x, 9))
	for x in [29, 30, 31]: _wall(Vector2i(x, 50), Vector2i(x, 51))
	for x in [29, 30, 31]: _wall(Vector2i(x, 17), Vector2i(x, 18))
	for x in [28, 29, 30]: _wall(Vector2i(x, 41), Vector2i(x, 42))
	for x in [14, 15]: _wall(Vector2i(x, 20), Vector2i(x, 21))
	for x in [44, 45]: _wall(Vector2i(x, 38), Vector2i(x, 39))
	for x in [15, 16]: _wall(Vector2i(x, 32), Vector2i(x, 33))
	for x in [43, 44]: _wall(Vector2i(x, 26), Vector2i(x, 27))
	for x in [43, 44]: _wall(Vector2i(x, 20), Vector2i(x, 21))
	for x in [15, 16]: _wall(Vector2i(x, 38), Vector2i(x, 39))
	for x in [44, 45]: _wall(Vector2i(x, 32), Vector2i(x, 33))
	for x in [14, 15]: _wall(Vector2i(x, 26), Vector2i(x, 27))
	for y in [14, 15]: _wall(Vector2i(19, y), Vector2i(20, y)); _wall(Vector2i(39, y), Vector2i(40, y))
	for y in [44, 45]: _wall(Vector2i(19, y), Vector2i(20, y)); _wall(Vector2i(39, y), Vector2i(40, y))
	for y in [14, 15]: _wall(Vector2i(7, y), Vector2i(8, y)); _wall(Vector2i(51, y), Vector2i(52, y))
	for y in [44, 45]: _wall(Vector2i(7, y), Vector2i(8, y)); _wall(Vector2i(51, y), Vector2i(52, y))
	for y in [29, 30]: _wall(Vector2i(9, y), Vector2i(10, y)); _wall(Vector2i(49, y), Vector2i(50, y))
	for y in [28, 31]: _wall(Vector2i(17, y), Vector2i(18, y)); _wall(Vector2i(41, y), Vector2i(42, y))
	for y in [29, 30]: _wall(Vector2i(13, y), Vector2i(14, y)); _wall(Vector2i(45, y), Vector2i(46, y))
	for y in [29]: _wall(Vector2i(23, y), Vector2i(24, y)); _wall(Vector2i(35, y + 1), Vector2i(36, y + 1))

## Celle occupate dai veicoli distrutti e dai crateri (coperture), a coppie specchiate.
func _veicoli() -> Array:
	# [tipo, celle] tipo: 0 carro, 1 camion, 2 auto
	var meta := [
		[0, [Vector2i(29, 19), Vector2i(30, 19), Vector2i(31, 19)]],      # carro sul viale nord
		[1, [Vector2i(15, 24), Vector2i(15, 25), Vector2i(15, 26)]],      # camion secondaria ovest
		[1, [Vector2i(44, 9), Vector2i(44, 10), Vector2i(44, 11)]],       # camion secondaria est
		[2, [Vector2i(29, 8), Vector2i(30, 8)]],                          # auto al posto di blocco
		[2, [Vector2i(8, 15), Vector2i(9, 15)]], [2, [Vector2i(50, 15), Vector2i(51, 15)]],
		[2, [Vector2i(23, 44), Vector2i(24, 44)]], [2, [Vector2i(35, 15), Vector2i(36, 15)]],
		[2, [Vector2i(15, 34), Vector2i(15, 35)]], [2, [Vector2i(44, 34), Vector2i(44, 35)]],
	]
	var out := []
	for v in meta:
		out.append(v)
		var celle := []
		for q: Vector2i in v[1]: celle.append(_specchio(q))
		out.append([v[0], celle])
	return out


func _props() -> Array:
	var meta := [
		# posti di blocco sul viale: barricate alte e sacchi bassi, varco centrale
		["p_jersey_m", [Vector2i(28, 47)], 0], ["p_jersey_m", [Vector2i(31, 47)], 0],
		["p_sacchi_m", [Vector2i(28, 46)], 0], ["p_sacchi_m", [Vector2i(31, 46)], 0],
		["p_containerA_m", _rect(24, 46, 2, 3), 0], ["p_faro_m", [Vector2i(33, 47)], 200], ["p_cassa_m", [Vector2i(27, 47)], 8],
		# commerciale: scaffali e casse nelle botteghe, container nei cortili
		["p_scaffale_m", [Vector2i(4, 4), Vector2i(5, 4)], 0], ["p_scaffale_m", [Vector2i(4, 9), Vector2i(5, 9)], 180],
		["p_cassa_m", [Vector2i(7, 7)], 6], ["p_scrivania_m", [Vector2i(20, 5)], 90],
		["p_containerB_m", _rect(5, 24, 2, 3), 90], ["p_barile_m", [Vector2i(11, 20)], 30],
		# residenziale: scrivanie, server, pallet
		["p_scrivania_m", [Vector2i(50, 5)], 180], ["p_server_m", [Vector2i(55, 8)], -90],
		["p_cassa_m", [Vector2i(52, 7)], -8], ["p_pallet_m", [Vector2i(37, 6)], 10],
		["p_sacchi_m", [Vector2i(46, 20)], 90], ["p_jersey_m", [Vector2i(13, 20)], 90],
		# piazza e chiesa: casse, sacchi, altare di macerie (cella centrale coperta)
		["p_cassa_m", [Vector2i(23, 23)], 12], ["p_sacchi_m", [Vector2i(24, 29)], 90],
		["p_cassa_m", [Vector2i(29, 27)], 4], ["p_barile_m", [Vector2i(33, 33)], 70],
		["p_militare_m", [Vector2i(20, 30)], 90], ["p_generatore_m", [Vector2i(39, 30)], 30],
		# strade secondarie e vicoli
		["p_jersey_m", [Vector2i(15, 15)], 45], ["p_cassa_m", [Vector2i(44, 20)], -10],
		["p_sacchi_m", [Vector2i(29, 14)], 0], ["p_barile_m", [Vector2i(26, 44)], 20],
		["p_pallet_m", [Vector2i(12, 33)], 14], ["p_furgone_m", [Vector2i(6, 44), Vector2i(6, 45), Vector2i(6, 46)], 0],
	]
	var l := []
	for p in meta:
		l.append(p)
		var celle := []
		for q: Vector2i in p[1]: celle.append(_specchio(q))
		l.append([p[0], celle, p[2] + 180])
	for v in _veicoli():
		for q: Vector2i in v[1]: board.add_crate(q)
	for c in CRATERI:
		board.add_crate(c); board.add_crate(_specchio(c))
	var out := []
	for p in l:
		var centro := Vector3.ZERO
		for q: Vector2i in p[1]: board.add_crate(q); centro += at(q)
		out.append([p[0], centro / p[1].size(), p[2]])
	return out


func _su_viale(c: Vector2i) -> bool: return c.x in [28, 29, 30, 31]
func _su_secondaria(c: Vector2i) -> bool:
	return c.x in [14, 15, 16, 43, 44, 45] or c.y in [14, 15, 16, 43, 44, 45]
func _in_piazza(c: Vector2i) -> bool:
	return c.x >= 22 and c.x < 38 and c.y >= 22 and c.y < 38


func _cell_image(marks: Dictionary) -> Image:
	var img := Image.create(dimensione.x, dimensione.y, false, Image.FORMAT_RGBA8)
	var interni := {}
	for e in _edifici_tutti():
		for i in e[2]: for j in e[3]: interni[Vector2i(e[0] + i, e[1] + j)] = 1 if e[4] == 1 else 3
	for i in CHIESA[2]: for j in CHIESA[3]: interni[Vector2i(CHIESA[0] + i, CHIESA[1] + j)] = 2
	for y in dimensione.y:
		for x in dimensione.x:
			var c := Vector2i(x, y); var z := 0
			if interni.has(c): z = interni[c]
			elif _in_piazza(c): z = 6                       # lastricato della piazza
			elif _su_viale(c) or _su_secondaria(c): z = 0   # asfalto
			elif Board.DIRS.any(func(d): return _su_viale(c + d) or _su_secondaria(c + d) or interni.has(c + d)): z = 6
			else: z = 5                                     # cortili, erba e macerie
			img.set_pixel(x, y, Color8(z, marks.get(c, 0), 0, 255))
	return img


func build_view() -> void:
	super()
	_decorazioni()


func _lights() -> void:
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.008, 0.010, 0.014)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.46, 0.57, 0.82); e.ambient_light_energy = 0.85
	var sky := Sky.new(); var sm := ProceduralSkyMaterial.new(); sm.sky_top_color = Color(0.05, 0.08, 0.16); sm.sky_horizon_color = Color(0.22, 0.26, 0.36); sm.ground_bottom_color = Color(0.02, 0.02, 0.03); sm.ground_horizon_color = Color(0.1, 0.1, 0.14); sky.sky_material = sm; e.sky = sky; e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.tonemap_mode = Environment.TONE_MAPPER_ACES; e.tonemap_exposure = 1.35; e.glow_enabled = true; e.glow_intensity = 0.55; e.glow_bloom = 0.04; e.glow_hdr_threshold = 1.1
	var we := WorldEnvironment.new(); we.environment = e; add_child(we)
	var s := DirectionalLight3D.new(); s.rotation_degrees = Vector3(-52, 38, 0); s.light_color = Color(0.62, 0.74, 1.0); s.light_energy = 1.25; s.shadow_enabled = true; s.directional_shadow_max_distance = 110; s.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS; s.shadow_blur = 1.2; add_child(s)
	var warm := Color(1.0, 0.66, 0.32)
	for p in [Vector3(30, 4, 30), Vector3(30, 3, 12), Vector3(30, 3, 48), Vector3(8, 3, 8), Vector3(52, 3, 52),
			Vector3(52, 3, 8), Vector3(8, 3, 52), Vector3(15, 3, 30), Vector3(45, 3, 30), Vector3(30, 3, 30)]:
		_omni(p, warm, 2.2, 11.0)
	_spot(Vector3(33, 2.0, 47), Vector3(29, 0, 50), Color(1, 0.92, 0.75), 9, 10, 38)
	_spot(Vector3(27, 2.0, 13), Vector3(31, 0, 10), Color(1, 0.92, 0.75), 9, 10, 38)


# --- decorazioni da tavola: tetti sfondati, travature, finestre, brecce con
# rampa di macerie, crateri, carro/camion/auto in proporzione, lampioni, alberi.
var _mat_cache := {}


func _mat(colore: Color, emissione := 0.0) -> ShaderMaterial:
	var chiave := "%s,%s" % [colore, emissione]
	if _mat_cache.has(chiave): return _mat_cache[chiave]
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
uniform vec4 colore : source_color;
uniform float emissione = 0.0;
uniform sampler2D fog_map : filter_linear, repeat_disable, hint_default_white;
uniform vec2 map_size = vec2(60.0, 60.0);
varying vec3 wp;
float h31(vec3 p) { p = fract(p * vec3(0.1031, 0.1030, 0.0973)); p += dot(p, p.yxz + 33.33); return fract((p.x + p.y) * p.z); }
float vn(vec3 p) { vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h31(i), h31(i + vec3(1,0,0)), f.x), mix(h31(i + vec3(0,1,0)), h31(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(h31(i + vec3(0,0,1)), h31(i + vec3(1,0,1)), f.x), mix(h31(i + vec3(0,1,1)), h31(i + vec3(1,1,1)), f.x), f.y), f.z); }
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float grime = vn(wp * 6.0) * 0.6 + vn(wp * 21.0) * 0.4;
	float seen = texture(fog_map, wp.xz / map_size).r;
	ALBEDO = colore.rgb * (0.62 + 0.55 * grime) * mix(0.30, 1.0, seen);
	ROUGHNESS = 0.88; SPECULAR = 0.25;
	EMISSION = colore.rgb * emissione * seen;
}
"""
	var m := ShaderMaterial.new(); m.shader = sh
	m.set_shader_parameter("colore", colore); m.set_shader_parameter("emissione", emissione)
	m.set_shader_parameter("fog_map", fog_tex); m.set_shader_parameter("map_size", Vector2(dimensione))
	_mat_cache[chiave] = m; return m


func _box(pos: Vector3, size: Vector3, colore: Color, rot_y := 0.0, emissione := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = size; mi.mesh = bm
	mi.material_override = _mat(colore, emissione); mi.position = pos; mi.rotation_degrees.y = rot_y
	add_child(mi); return mi


func _cilindro(pos: Vector3, raggio: float, altezza: float, colore: Color, emissione := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); var cm := CylinderMesh.new()
	cm.top_radius = raggio; cm.bottom_radius = raggio; cm.height = altezza; cm.radial_segments = 12
	mi.mesh = cm; mi.material_override = _mat(colore, emissione); mi.position = pos
	add_child(mi); return mi


func _macerie(centro: Vector3, rng: RandomNumberGenerator, n: int, raggio: float) -> void:
	for k in n:
		_box(centro + Vector3(rng.randf_range(-raggio, raggio), rng.randf_range(0.04, 0.16), rng.randf_range(-raggio, raggio)),
			Vector3(rng.randf_range(0.25, 0.8), rng.randf_range(0.1, 0.32), rng.randf_range(0.25, 0.7)),
			Color(0.34, 0.32, 0.30), rng.randf() * 180)


func _decorazioni() -> void:
	var rng := RandomNumberGenerator.new(); rng.seed = 2212
	# edifici: tetto sfondato a falde, travature esposte, finestre scure, insegne botteghe
	for e in _edifici_tutti():
		var centro := Vector3(e[0] + e[2] / 2.0, 0, e[1] + e[3] / 2.0)
		var tetto := Color(0.44, 0.27, 0.17) if e[4] == 0 else Color(0.26, 0.28, 0.30)
		_box(centro + Vector3(-e[2] * 0.24, 1.42, 0), Vector3(e[2] * 0.5, 0.14, e[3] + 0.3), tetto, rng.randf_range(-3, 3))
		_box(centro + Vector3(e[2] * 0.32, 1.30, e[3] * 0.16), Vector3(e[2] * 0.3, 0.14, e[3] * 0.55), tetto.darkened(0.3), rng.randf_range(-10, 10))
		for i in range(1, e[2] - 1, 2):  # travature sul solaio sfondato
			_box(Vector3(e[0] + i + 0.5, 1.34, centro.z), Vector3(0.13, 0.1, e[3] - 0.5), Color(0.20, 0.15, 0.11), rng.randf_range(-4, 4))
		# finestre: vani scuri con davanzale sui muri perimetrali (copertura alta in regole)
		for i in range(1, e[2], 2):
			_box(Vector3(e[0] + i + 0.5, 0.62, e[1] + 0.02), Vector3(0.52, 0.6, 0.06), Color(0.05, 0.07, 0.09))
			_box(Vector3(e[0] + i + 0.5, 0.62, e[1] + e[3] - 0.02), Vector3(0.52, 0.6, 0.06), Color(0.05, 0.07, 0.09))
		if e[4] == 1:  # insegna e tenda della bottega sfondata
			_box(Vector3(centro.x, 1.12, e[1] - 0.16), Vector3(e[2] * 0.7, 0.3, 0.08), Color(0.45, 0.30, 0.10), 0, 0.25)
			_box(Vector3(centro.x, 0.95, e[1] - 0.45), Vector3(e[2] * 0.6, 0.06, 0.8), Color(0.30, 0.18, 0.12), rng.randf_range(-3, 3))
		_macerie(Vector3(centro.x, 0, e[1] + 0.3), rng, 4, e[2] / 2.0)
		_macerie(Vector3(centro.x, 0, e[1] + e[3] - 0.3), rng, 4, e[2] / 2.0)
	# chiesa: campanile rotto, tetto a falde crollato, travature, rampa di macerie
	var cc := Vector3(CHIESA[0] + CHIESA[2] / 2.0, 0, CHIESA[1] + CHIESA[3] / 2.0)
	_box(cc + Vector3(-2.1, 1.75, 0), Vector3(3.6, 0.16, CHIESA[3] + 0.4), Color(0.36, 0.22, 0.15), 2)
	_box(cc + Vector3(2.6, 1.55, 1.5), Vector3(2.4, 0.16, 6.0), Color(0.30, 0.19, 0.13), -7)
	for j in range(1, CHIESA[3] - 1, 2):
		_box(Vector3(cc.x, 1.62, CHIESA[1] + j + 0.5), Vector3(CHIESA[2] - 0.6, 0.12, 0.14), Color(0.20, 0.15, 0.11), rng.randf_range(-3, 3))
	var torre := Vector3(CHIESA[0] + CHIESA[2] - 0.6, 0, CHIESA[1] + 0.6)
	_box(torre + Vector3(0, 1.5, 0), Vector3(1.5, 3.0, 1.5), Color(0.38, 0.34, 0.30))
	_box(torre + Vector3(0.2, 3.25, -0.1), Vector3(1.7, 0.5, 1.7), Color(0.30, 0.20, 0.14), 6)
	_box(torre + Vector3(0, 2.35, -0.78), Vector3(0.55, 0.9, 0.06), Color(0.05, 0.07, 0.09))
	for i in 6:  # rampa di macerie verso la breccia nord-ovest
		_box(Vector3(CHIESA[0] + 0.5, 0.08 + i * 0.09, CHIESA[1] - 1.6 + i * 0.32),
			Vector3(1.1 - i * 0.1, 0.16, 0.42), Color(0.36, 0.34, 0.31), rng.randf_range(-8, 8))
	_macerie(cc + Vector3(0, 0, 3.4), rng, 10, 1.6)
	# crateri: disco scuro, bordo di terra e macerie (centro = copertura bassa)
	for c in CRATERI:
		for q in [c, _specchio(c)]:
			var p := at(q)
			_cilindro(p + Vector3(0, 0.03, 0), 1.05, 0.06, Color(0.10, 0.09, 0.08))
			_cilindro(p + Vector3(0, 0.10, 0), 0.62, 0.14, Color(0.16, 0.14, 0.12))
			_macerie(p, rng, 9, 1.15)
	# veicoli distrutti in proporzione tavola (casella = 2,5 m)
	for v in _veicoli():
		var celle: Array = v[1]
		var centro := Vector3.ZERO
		for q: Vector2i in celle: centro += at(q)
		centro /= celle.size()
		var dir := Vector2(celle[-1] - celle[0]).normalized()
		var rot := -rad_to_deg(dir.angle()) + rng.randf_range(-6, 6)
		if v[0] == 0: _carro(centro, rot, rng)
		elif v[0] == 1: _camion(centro, rot, rng)
		else: _auto(centro, rot, rng)
		_macerie(centro, rng, 5, 1.2)
	# lampioni sul viale e alberi in piazza e cortili
	for y in range(6, 56, 8):
		for sx in [27.4, 32.6]:
			_cilindro(Vector3(sx, 1.15, y + 0.5), 0.05, 2.3, Color(0.14, 0.15, 0.17))
			_box(Vector3(sx, 2.35, y + 0.5), Vector3(0.36, 0.09, 0.16), Color(1.0, 0.72, 0.38), 0, 1.6)
	for c in [Vector2i(23, 27), Vector2i(36, 32), Vector2i(24, 35), Vector2i(35, 24),
			Vector2i(8, 30), Vector2i(51, 29), Vector2i(30, 20), Vector2i(29, 39)]:
		var p := at(c); var h := rng.randf_range(1.2, 1.8)
		_cilindro(p + Vector3(0, h / 2, 0), 0.09, h, Color(0.20, 0.14, 0.10))
		var chioma := MeshInstance3D.new(); var sm := SphereMesh.new()
		sm.radius = rng.randf_range(0.6, 0.85); sm.height = sm.radius * 1.35; sm.radial_segments = 10; sm.rings = 6
		chioma.mesh = sm; chioma.material_override = _mat(Color(0.075, 0.16, 0.085))
		chioma.position = p + Vector3(0, h + 0.45, 0); add_child(chioma)
	# mezzeria del viale e strisce pedonali agli incroci secondari
	for y in range(2, 59, 2):
		if not _in_piazza(Vector2i(29, y)):
			_box(Vector3(30.0, 0.02, y + 0.5), Vector3(0.14, 0.015, 0.9), Color(0.55, 0.53, 0.45))
	for i in 6:
		_box(Vector3(27.6 + i * 0.8, 0.02, 13.6), Vector3(0.42, 0.015, 1.4), Color(0.58, 0.57, 0.52))
		_box(Vector3(27.6 + i * 0.8, 0.02, 46.4), Vector3(0.42, 0.015, 1.4), Color(0.58, 0.57, 0.52))


func _nodo(centro: Vector3, rot: float) -> Node3D:
	var n := Node3D.new(); n.position = centro; n.rotation_degrees.y = rot; add_child(n); return n


func _pezzo(n: Node3D, pos: Vector3, size: Vector3, colore: Color, rot_z := 0.0) -> void:
	var mi := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = size
	mi.mesh = bm; mi.material_override = _mat(colore); mi.position = pos; mi.rotation_degrees.z = rot_z
	n.add_child(mi)


func _ruota(n: Node3D, pos: Vector3, raggio: float) -> void:
	var mi := MeshInstance3D.new(); var wm := CylinderMesh.new()
	wm.top_radius = raggio; wm.bottom_radius = raggio; wm.height = 0.14; wm.radial_segments = 12
	mi.mesh = wm; mi.material_override = _mat(Color(0.05, 0.05, 0.06))
	mi.position = pos; mi.rotation_degrees.x = 90; n.add_child(mi)


## Carro armato medio 6,5x3,2x2,6 m = 2,6x1,28x1,04 caselle.
func _carro(centro: Vector3, rot: float, rng: RandomNumberGenerator) -> void:
	var n := _nodo(centro, rot)
	var verde := Color(0.20, 0.24, 0.16)
	_pezzo(n, Vector3(0, 0.34, 0), Vector3(2.6, 0.5, 1.28), verde)
	for sz in [-0.52, 0.52]:
		_pezzo(n, Vector3(0, 0.22, sz), Vector3(2.7, 0.44, 0.3), Color(0.10, 0.10, 0.10))
		for sx in [-1.0, -0.5, 0.0, 0.5, 1.0]: _ruota(n, Vector3(sx, 0.22, sz * 1.18), 0.2)
	_pezzo(n, Vector3(-0.25, 0.78, 0), Vector3(1.25, 0.42, 0.95), verde.darkened(0.12), rng.randf_range(-3, 3))
	var canna := MeshInstance3D.new(); var cm := CylinderMesh.new()
	cm.top_radius = 0.055; cm.bottom_radius = 0.07; cm.height = 1.7; cm.radial_segments = 10
	canna.mesh = cm; canna.material_override = _mat(Color(0.14, 0.16, 0.12))
	canna.position = Vector3(1.15, 0.84, 0); canna.rotation_degrees.z = 94; n.add_child(canna)


## Camion militare 7x2,4x2,8 m = 2,8x0,96x1,12 caselle.
func _camion(centro: Vector3, rot: float, rng: RandomNumberGenerator) -> void:
	var n := _nodo(centro, rot)
	var verde := Color(0.23, 0.27, 0.18)
	_pezzo(n, Vector3(0.95, 0.52, 0), Vector3(0.85, 0.78, 0.92), verde)
	_pezzo(n, Vector3(1.28, 0.68, 0), Vector3(0.3, 0.4, 0.84), Color(0.08, 0.11, 0.14))
	_pezzo(n, Vector3(-0.55, 0.62, 0), Vector3(1.95, 1.0, 0.96), Color(0.30, 0.32, 0.22), rng.randf_range(-2, 2))
	_pezzo(n, Vector3(-0.55, 1.14, 0), Vector3(1.8, 0.08, 0.9), Color(0.24, 0.26, 0.18), rng.randf_range(-4, 4))
	for sx in [-1.05, 0.95]:
		for sz in [-0.48, 0.48]: _ruota(n, Vector3(sx, 0.26, sz), 0.26)


## Auto civile 4,5x1,9x1,9 m = 1,8x0,76x0,76 caselle.
func _auto(centro: Vector3, rot: float, rng: RandomNumberGenerator) -> void:
	var n := _nodo(centro, rot)
	var colori := [Color(0.42, 0.16, 0.10), Color(0.16, 0.24, 0.34), Color(0.38, 0.36, 0.33), Color(0.22, 0.30, 0.20)]
	var col: Color = colori[rng.randi() % colori.size()]
	_pezzo(n, Vector3(0, 0.30, 0), Vector3(1.8, 0.42, 0.76), col)
	_pezzo(n, Vector3(-0.08, 0.62, 0), Vector3(0.92, 0.36, 0.70), Color(0.08, 0.11, 0.14), rng.randf_range(-4, 4))
	for sx in [-0.6, 0.6]:
		for sz in [-0.38, 0.38]: _ruota(n, Vector3(sx, 0.19, sz), 0.19)
