class_name MappaCitta
extends Mappa
## Seconda mappa: piccola citta semidistrutta GRANDE, 48x36, dal layout delle foto di Nicholas
## (22/12/2026): magazzino grande a sinistra col piazzale, strada curva, diagonali che si
## incrociano, palazzine basse in file diagonali coi tetti marroni, parco centrale, incrocio
## in basso al centro. Niente nomi reali: solo il disegno del quartiere.
## Bilanciamento: simmetria rotazionale di 180 gradi (edifici, oggetti, casse, partenze),
## cosi nessuna squadra ha vantaggi di geometria.

## Edifici di meta mappa: [x, y, larghezza, altezza, tipo, porte]
## tipo: 0 palazzina, 1 magazzino, 2 supermercato. Porte: [lato, scarto] 0 ovest 1 est 2 nord 3 sud.
const EDIFICI := [
	[2, 7, 9, 14, 1, [[1, 6], [1, 7], [3, 3], [2, 6]]],
	[14, 2, 5, 4, 0, [[3, 2], [1, 1]]],
	[21, 4, 5, 4, 0, [[3, 2], [0, 1]]],
	[14, 9, 6, 4, 0, [[1, 2], [3, 4]]],
	[22, 11, 4, 4, 0, [[0, 2], [3, 1]]],
	[34, 2, 7, 5, 2, [[3, 3], [0, 2]]],
	[14, 16, 4, 4, 0, [[1, 1], [2, 2]]],
]
const PARCO := Vector3(23.5, 17.5, 0)   # centro; raggi in _nel_parco


func _init() -> void:
	dimensione = Vector2i(48, 36)
	nome = "Citta distrutta"
	raggio_vista = 18
	partenze = [
		[Vector2i(2, 26), Vector2i(4, 24), Vector2i(5, 27), Vector2i(3, 23), Vector2i(6, 25)],
		[Vector2i(45, 9), Vector2i(43, 11), Vector2i(42, 8), Vector2i(44, 12), Vector2i(41, 10)],
	]
	casse_carte = [
		Vector2i(12, 17), Vector2i(35, 18), Vector2i(23, 13), Vector2i(24, 22),
		Vector2i(18, 7), Vector2i(29, 28), Vector2i(8, 14), Vector2i(39, 21),
		Vector2i(33, 9), Vector2i(14, 26),
	]
	pattuglia = [
		[Vector2i(12, 17), Vector2i(23, 17), Vector2i(30, 12), Vector2i(40, 9)],
		[Vector2i(35, 18), Vector2i(24, 18), Vector2i(17, 23), Vector2i(7, 26)],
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
		out.append([dimensione.x - e[0] - e[2], dimensione.y - e[1] - e[3], e[2], e[3], e[4], porte])
	return out


func _layout() -> void:
	var edifici := _edifici_tutti()
	for idx in edifici.size():
		var e: Array = edifici[idx]; var specchiato := idx % 2 == 1
		var x: int = e[0]; var y: int = e[1]; var w: int = e[2]; var h: int = e[3]
		var porte := {}
		for p in e[5]: porte["%d,%d" % [p[0], p[1]]] = true
		for j in h:
			_wall(Vector2i(x - 1, y + j), Vector2i(x, y + j), porte.has("0,%d" % j))
			_wall(Vector2i(x + w - 1, y + j), Vector2i(x + w, y + j), porte.has("1,%d" % j))
		for i in w:
			_wall(Vector2i(x + i, y - 1), Vector2i(x + i, y), porte.has("2,%d" % i))
			_wall(Vector2i(x + i, y + h - 1), Vector2i(x + i, y + h), porte.has("3,%d" % i))
		# divisori interni: angoli ciechi, mai a chiudere una porta
		if e[4] == 1:
			var dx := w - 6 if specchiato else 4
			for j in range(2, h - 2):
				if j != (h - 1 - h / 2 if specchiato else h / 2): _wall(Vector2i(x + dx, y + j), Vector2i(x + dx + 1, y + j))
		elif w >= 5:
			var dx := w - 2 - w / 2 if specchiato else w / 2
			for j in (range(1, h) if specchiato else range(h - 1)):
				if j != (h - 2 if specchiato else 1): _wall(Vector2i(x + dx, y + j), Vector2i(x + dx + 1, y + j))
	# muretti e recinzioni del parco e dei cortili, con varchi
	for x in range(19, 29):
		if x not in [23, 24]: _wall(Vector2i(x, 12), Vector2i(x, 13)); _wall(Vector2i(x, 22), Vector2i(x, 23))
	for y in range(13, 23):
		if y not in [17, 18]: _wall(Vector2i(18, y), Vector2i(19, y)); _wall(Vector2i(28, y), Vector2i(29, y))


func _props() -> Array:
	# meta mappa: [modello, celle, rotazione]; l'altra meta e lo specchio ruotato
	var meta := [
		# piazzale del magazzino e strada curva
		["p_containerA_m", _rect(8, 22, 2, 3), 0], ["p_containerB_m", _rect(1, 2, 2, 3), 90],
		["p_furgone_m", [Vector2i(12, 4), Vector2i(12, 5), Vector2i(12, 6)], 0],
		["p_jersey_m", [Vector2i(11, 11)], 90], ["p_jersey_m", [Vector2i(13, 14)], 90],
		["p_sacchi_m", [Vector2i(11, 17)], 90], ["p_generatore_m", [Vector2i(1, 22)], 30],
		["p_faro_m", [Vector2i(11, 21)], 120], ["p_barile_m", [Vector2i(10, 25)], 20],
		["p_pallet_m", [Vector2i(7, 22)], 8], ["p_cassa_m", [Vector2i(12, 17)], 6],
		# dentro il magazzino: scaffali, muletto, casse
		["p_scaffale_m", [Vector2i(3, 9), Vector2i(4, 9)], 0], ["p_scaffale_m", [Vector2i(3, 12), Vector2i(4, 12)], 0],
		["p_scaffale_m", [Vector2i(8, 10), Vector2i(9, 10)], 180], ["p_scaffale_m", [Vector2i(8, 16), Vector2i(9, 16)], 180],
		["p_muletto_m", [Vector2i(6, 14)], 140], ["p_cassa_m", [Vector2i(8, 14)], 4],
		["p_barile_m", [Vector2i(3, 19)], 60], ["p_pallet_m", [Vector2i(9, 19)], -6],
		# palazzine e supermercato: scrivanie, server, casse
		["p_scrivania_m", [Vector2i(15, 3)], 180], ["p_scrivania_m", [Vector2i(24, 5)], -90],
		["p_scrivania_m", [Vector2i(18, 10)], 0], ["p_server_m", [Vector2i(23, 12)], -90],
		["p_scaffale_m", [Vector2i(35, 3), Vector2i(36, 3)], 0], ["p_scaffale_m", [Vector2i(38, 5), Vector2i(39, 5)], 180],
		["p_cassa_m", [Vector2i(33, 9)], 10], ["p_cassa_m", [Vector2i(18, 7)], -8],
		# diagonale, parco, incrocio basso
		["p_militare_m", [Vector2i(28, 11)], -35], ["p_jersey_m", [Vector2i(26, 15)], -35],
		["p_sacchi_m", [Vector2i(21, 16)], 45], ["p_sacchi_m", [Vector2i(26, 19)], -45],
		["p_cassa_m", [Vector2i(23, 13)], 12], ["p_faro_m", [Vector2i(19, 13)], 60],
		["p_jersey_m", [Vector2i(20, 26)], 0], ["p_barile_m", [Vector2i(29, 25)], 40],
		["p_cassa_m", [Vector2i(14, 26)], -10], ["p_pallet_m", [Vector2i(16, 24)], 14],
	]
	var l := []
	for p in meta:
		l.append(p)
		var celle := []
		for c: Vector2i in p[1]: celle.append(_specchio(c))
		l.append([p[0], celle, p[2] + 180])
	# macchine distrutte: coperture sulle strade (modello in _decorazioni)
	for c in _auto_celle(): board.add_crate(c)
	var out := []
	for p in l:
		var centro := Vector3.ZERO
		for q: Vector2i in p[1]: board.add_crate(q); centro += at(q)
		out.append([p[0], centro / p[1].size(), p[2]])
	return out


## Celle occupate dalle macchine distrutte, a coppie specchiate.
func _auto_celle() -> Array:
	var meta := [
		[Vector2i(31, 7), Vector2i(30, 8)], [Vector2i(24, 26), Vector2i(25, 26)],
		[Vector2i(12, 20), Vector2i(12, 21)], [Vector2i(8, 26), Vector2i(9, 26)],
		[Vector2i(17, 21), Vector2i(16, 22)],
	]
	var out := []
	for a in meta:
		out.append_array(a)
		for c: Vector2i in a: out.append(_specchio(c))
	return out


func _nel_parco(c: Vector2i) -> bool:
	var d := (Vector2(c) + Vector2(0.5, 0.5) - Vector2(PARCO.x, PARCO.y)) / Vector2(5.5, 4.5)
	return d.length() <= 1.0


func _su_strada(c: Vector2i) -> bool:
	if absf(c.x - (36.0 - 0.657 * c.y)) <= 1.6: return true            # diagonale principale
	if c.x in [12, 13] or c.x in [34, 35]: return true                  # strade curve laterali
	if c.y in [26, 27] and c.x >= 13: return true                       # strada bassa, incrocio al centro
	if c.y in [8, 9] and c.x <= 34: return true
	return false


func _cell_image(marks: Dictionary) -> Image:
	var img := Image.create(dimensione.x, dimensione.y, false, Image.FORMAT_RGBA8)
	var interni := {}
	for e in _edifici_tutti():
		for i in e[2]: for j in e[3]: interni[Vector2i(e[0] + i, e[1] + j)] = 1 if e[4] == 1 else 3
	for y in dimensione.y:
		for x in dimensione.x:
			var c := Vector2i(x, y); var z := 0
			if interni.has(c): z = interni[c]
			elif _nel_parco(c): z = 5                                   # erba del parco
			elif _su_strada(c): z = 0                                   # asfalto
			elif Board.DIRS.any(func(d): return _su_strada(c + d) or interni.has(c + d)): z = 6   # marciapiede
			else: z = 0                                                 # cortili e piazzali
			img.set_pixel(x, y, Color8(z, marks.get(c, 0), 0, 255))
	return img


func build_view() -> void:
	super()
	_decorazioni()


func _lights() -> void:
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.008, 0.010, 0.014)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.46, 0.57, 0.82); e.ambient_light_energy = 0.80
	var sky := Sky.new(); var sm := ProceduralSkyMaterial.new(); sm.sky_top_color = Color(0.05, 0.08, 0.16); sm.sky_horizon_color = Color(0.22, 0.26, 0.36); sm.ground_bottom_color = Color(0.02, 0.02, 0.03); sm.ground_horizon_color = Color(0.1, 0.1, 0.14); sky.sky_material = sm; e.sky = sky; e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.tonemap_mode = Environment.TONE_MAPPER_ACES; e.tonemap_exposure = 1.35; e.glow_enabled = true; e.glow_intensity = 0.55; e.glow_bloom = 0.04; e.glow_hdr_threshold = 1.1
	var we := WorldEnvironment.new(); we.environment = e; add_child(we)
	var s := DirectionalLight3D.new(); s.rotation_degrees = Vector3(-52, 38, 0); s.light_color = Color(0.62, 0.74, 1.0); s.light_energy = 1.20; s.shadow_enabled = true; s.directional_shadow_max_distance = 90; s.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS; s.shadow_blur = 1.2; add_child(s)
	var warm := Color(1.0, 0.66, 0.32)
	for p in [Vector3(6, 3, 14), Vector3(42, 3, 22), Vector3(24, 3, 17), Vector3(12, 3, 26), Vector3(36, 3, 9),
			Vector3(37, 3, 4), Vector3(11, 3, 32), Vector3(18, 3, 6), Vector3(30, 3, 30), Vector3(24, 3, 26), Vector3(24, 3, 9)]:
		_omni(p, warm, 2.1, 9.5)
	_spot(Vector3(11.4, 1.6, 21.4), Vector3(8, 0, 24), Color(1, 0.92, 0.75), 9, 9, 38)
	_spot(Vector3(36.6, 1.6, 14.6), Vector3(40, 0, 12), Color(1, 0.92, 0.75), 9, 9, 38)


# --- decorazioni: tetti rotti, alberi, lampioni, macerie, macchine distrutte, strisce stradali.
# Materiale con nebbia di guerra e sporco procedurale, come il resto della mappa.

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
uniform vec2 map_size = vec2(48.0, 36.0);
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
	cm.top_radius = raggio; cm.bottom_radius = raggio; cm.height = altezza; cm.radial_segments = 10
	mi.mesh = cm; mi.material_override = _mat(colore, emissione); mi.position = pos
	add_child(mi); return mi


func _decorazioni() -> void:
	var rng := RandomNumberGenerator.new(); rng.seed = 2212
	# tetti marroni semidistrutti sulle palazzine, lucernari sul magazzino: si vede dentro dai buchi
	for e in _edifici_tutti():
		var centro := Vector3(e[0] + e[2] / 2.0, 0, e[1] + e[3] / 2.0)
		if e[4] == 1:
			for i in range(1, e[2] - 1, 2):
				_box(Vector3(e[0] + i + 0.5, 1.55, centro.z), Vector3(0.16, 0.12, e[3] - 0.4), Color(0.16, 0.17, 0.19))
			_box(centro + Vector3(-2, 1.62, -3), Vector3(3.4, 0.08, 5.5), Color(0.23, 0.25, 0.28), 4)
			_box(centro + Vector3(2.2, 1.62, 3.4), Vector3(3.0, 0.08, 4.6), Color(0.20, 0.22, 0.25), -6)
		else:
			var tetto := Color(0.44, 0.27, 0.17) if e[4] == 0 else Color(0.24, 0.26, 0.28)
			_box(centro + Vector3(-e[2] * 0.22, 1.35, 0), Vector3(e[2] * 0.52, 0.14, e[3] + 0.3), tetto, rng.randf_range(-3, 3))
			_box(centro + Vector3(e[2] * 0.30, 1.28, e[3] * 0.18), Vector3(e[2] * 0.34, 0.14, e[3] * 0.6), tetto.darkened(0.25), rng.randf_range(-9, 9))
			_box(centro + Vector3(e[2] * 0.28, 1.05, -e[3] * 0.30), Vector3(1.1, 0.5, 1.1), Color(0.30, 0.28, 0.26))
		# macerie agli angoli
		for k in 5:
			var a := Vector3(e[0] + rng.randf() * e[2], 0.10, e[1] + (0.2 if k % 2 else e[3] - 0.2) + rng.randf_range(-0.5, 0.5))
			_box(a, Vector3(rng.randf_range(0.3, 0.8), rng.randf_range(0.12, 0.3), rng.randf_range(0.3, 0.7)), Color(0.34, 0.32, 0.30), rng.randf() * 180)
	# alberi del parco e lungo le strade
	var alberi := [Vector2i(21, 15), Vector2i(26, 15), Vector2i(20, 19), Vector2i(27, 19), Vector2i(23, 20),
		Vector2i(11, 8), Vector2i(14, 22), Vector2i(30, 24), Vector2i(17, 29), Vector2i(36, 28)]
	for c in alberi:
		for q in [c, _specchio(c)]:
			var p := at(q); var h := rng.randf_range(1.1, 1.7)
			_cilindro(p + Vector3(0, h / 2, 0), 0.09, h, Color(0.20, 0.14, 0.10))
			var chioma := MeshInstance3D.new(); var sm := SphereMesh.new()
			sm.radius = rng.randf_range(0.55, 0.8); sm.height = sm.radius * 1.35; sm.radial_segments = 10; sm.rings = 6
			chioma.mesh = sm; chioma.material_override = _mat(Color(0.075, 0.16, 0.085))
			chioma.position = p + Vector3(rng.randf_range(-0.15, 0.15), h + 0.45, rng.randf_range(-0.15, 0.15))
			add_child(chioma)
	# lampioni lungo diagonale e strada bassa
	for c in [Vector2i(33, 5), Vector2i(29, 11), Vector2i(25, 17), Vector2i(18, 25), Vector2i(28, 25), Vector2i(12, 12)]:
		for q in [c, _specchio(c)]:
			var p := at(q) + Vector3(0.35, 0, 0.35)
			_cilindro(p + Vector3(0, 1.1, 0), 0.045, 2.2, Color(0.14, 0.15, 0.17))
			_box(p + Vector3(0, 2.25, 0), Vector3(0.34, 0.09, 0.16), Color(1.0, 0.72, 0.38), 0, 1.6)
	# strisce stradali: mezzeria della diagonale e strisce pedonali all'incrocio basso
	for y in range(1, 35, 2):
		var x := 36.0 - 0.657 * y
		_box(Vector3(x + 0.5, 0.02, y + 0.5), Vector3(0.14, 0.015, 0.9), Color(0.55, 0.53, 0.45), 33)
	for i in 5:
		_box(Vector3(22.6 + i * 0.55, 0.02, 25.6), Vector3(0.34, 0.015, 1.5), Color(0.58, 0.57, 0.52))
		_box(Vector3(22.6 + i * 0.55, 0.02, 10.4), Vector3(0.34, 0.015, 1.5), Color(0.58, 0.57, 0.52))
	# macchine distrutte sulle celle di copertura
	var colori := [Color(0.42, 0.16, 0.10), Color(0.16, 0.24, 0.34), Color(0.38, 0.36, 0.33), Color(0.22, 0.30, 0.20), Color(0.45, 0.34, 0.14)]
	var celle := _auto_celle()
	for i in range(0, celle.size(), 2):
		var a: Vector2i = celle[i]; var b: Vector2i = celle[i + 1]
		var centro := (at(a) + at(b)) / 2
		var dir := Vector2(b - a).normalized()
		var rot := -rad_to_deg(dir.angle()) + rng.randf_range(-7, 7)
		var col: Color = colori[(i / 2) % colori.size()]
		var car := Node3D.new(); car.position = centro; car.rotation_degrees.y = rot; add_child(car)
		var corpo := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(1.85, 0.42, 0.86)
		corpo.mesh = bm; corpo.material_override = _mat(col); corpo.position.y = 0.34; car.add_child(corpo)
		var cabina := MeshInstance3D.new(); var cm := BoxMesh.new(); cm.size = Vector3(0.95, 0.38, 0.78)
		cabina.mesh = cm; cabina.material_override = _mat(Color(0.08, 0.11, 0.14))
		cabina.position = Vector3(-0.08, 0.72, 0); cabina.rotation_degrees.z = rng.randf_range(-4, 4); car.add_child(cabina)
		for sx in [-0.62, 0.62]:
			for sz in [-0.42, 0.42]:
				var ruota := MeshInstance3D.new(); var wm := CylinderMesh.new()
				wm.top_radius = 0.21; wm.bottom_radius = 0.21; wm.height = 0.14; wm.radial_segments = 10
				ruota.mesh = wm; ruota.material_override = _mat(Color(0.05, 0.05, 0.06))
				ruota.position = Vector3(sx, 0.21, sz); ruota.rotation_degrees.x = 90; car.add_child(ruota)
		_box(centro + Vector3(rng.randf_range(-0.7, 0.7), 0.06, rng.randf_range(-0.8, 0.8)),
			Vector3(0.5, 0.10, 0.4), Color(0.30, 0.28, 0.26), rng.randf() * 180)
