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
		[Vector2i(28, 55), Vector2i(26, 53), Vector2i(33, 53), Vector2i(27, 57), Vector2i(32, 57), Vector2i(31, 55)],
		[Vector2i(31, 4), Vector2i(33, 6), Vector2i(26, 6), Vector2i(32, 2), Vector2i(27, 2), Vector2i(28, 4)],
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
	# divisori interni veri negli edifici grandi: stanze, angoli ciechi, varco
	# centrale sempre libero. Definiti sulla meta e specchiati a mano (180 gradi).
	for e in EDIFICI:
		if e[2] < 6 or e[3] < 5: continue
		if e[0] == 18 and e[1] == 38: continue  # contiene la casetta annidata: il divisore sigillerebbe le stanze
		var vx: int = e[0] + e[2] / 2
		var hy: int = e[1] + e[3] / 2
		for j in range(1, e[3] - 1):
			if j == e[3] / 2: continue
			var a := Vector2i(vx - 1, e[1] + j); var b := Vector2i(vx, e[1] + j)
			_wall(a, b); _wall(_specchio(a), _specchio(b))
		for i in range(vx + 2, e[0] + e[2] - 1):
			var a2 := Vector2i(i, hy - 1); var b2 := Vector2i(i, hy)
			_wall(a2, b2); _wall(_specchio(a2), _specchio(b2))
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
		# interni esplorabili: arredi-copertura nelle stanze divise, botteghe e case
		["p_scaffale_m", [Vector2i(9, 4), Vector2i(10, 4)], 0], ["p_cassa_m", [Vector2i(10, 9)], -6],
		["p_scrivania_m", [Vector2i(5, 20)], 90], ["p_barile_m", [Vector2i(10, 21)], 40],
		["p_scaffale_m", [Vector2i(23, 8), Vector2i(23, 9)], 90], ["p_cassa_m", [Vector2i(19, 10)], 9],
		["p_scrivania_m", [Vector2i(54, 20)], -90], ["p_cassa_m", [Vector2i(49, 21)], 5],
		["p_server_m", [Vector2i(36, 10)], 90], ["p_pallet_m", [Vector2i(39, 4)], -12],
		["p_scrivania_m", [Vector2i(20, 43)], 0], ["p_barile_m", [Vector2i(23, 40)], 65],
		["p_cassa_m", [Vector2i(4, 41)], 7], ["p_sacchi_m", [Vector2i(10, 40)], 90],
		# checkpoint e piazza: sacchi, casse, generatore, container laterali
		["p_sacchi_m", [Vector2i(26, 47)], 0], ["p_sacchi_m", [Vector2i(33, 46)], 0],
		["p_cassa_m", [Vector2i(34, 48)], -9], ["p_generatore_m", [Vector2i(25, 49)], 20],
		["p_containerB_m", _rect(35, 46, 2, 3), 0], ["p_jersey_m", [Vector2i(24, 29)], 90],
		["p_militare_m", [Vector2i(35, 30)], -90], ["p_barile_m", [Vector2i(36, 24)], 15],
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
		for q: Vector2i in p[1]: board.add_crate(q, p[0]); centro += at(q)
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
	# segni vissuti allo standard Magazzino (regola 13): carte, olio, cavi
	var d := DecorazioniCittadina.new(); add_child(d); d.prepara(self)


func _lights() -> void:
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.008, 0.010, 0.014)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.46, 0.57, 0.82); e.ambient_light_energy = 0.76
	var sky := Sky.new(); var sm := ProceduralSkyMaterial.new(); sm.sky_top_color = Color(0.05, 0.08, 0.16); sm.sky_horizon_color = Color(0.22, 0.26, 0.36); sm.ground_bottom_color = Color(0.02, 0.02, 0.03); sm.ground_horizon_color = Color(0.1, 0.1, 0.14); sky.sky_material = sm; e.sky = sky; e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.tonemap_mode = Environment.TONE_MAPPER_ACES; e.tonemap_exposure = 1.35; e.glow_enabled = true; e.glow_intensity = 0.55; e.glow_bloom = 0.04; e.glow_hdr_threshold = 1.1
	var we := WorldEnvironment.new(); we.environment = e; add_child(we)
	var s := DirectionalLight3D.new(); s.rotation_degrees = Vector3(-52, 38, 0); s.light_color = Color(0.62, 0.74, 1.0); s.light_energy = 1.12; s.shadow_enabled = true; s.directional_shadow_max_distance = 110; s.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS; s.shadow_blur = 1.2; add_child(s)
	var warm := Color(1.0, 0.66, 0.32)
	for p in [Vector3(30, 4, 30), Vector3(30, 3, 12), Vector3(30, 3, 48), Vector3(8, 3, 8), Vector3(52, 3, 52),
			Vector3(52, 3, 8), Vector3(8, 3, 52), Vector3(15, 3, 30), Vector3(45, 3, 30), Vector3(30, 3, 30)]:
		_omni(p, warm, 2.2, 11.0)
	_spot(Vector3(33, 2.0, 47), Vector3(29, 0, 50), Color(1, 0.92, 0.75), 9, 10, 38)
	_spot(Vector3(27, 2.0, 13), Vector3(31, 0, 10), Color(1, 0.92, 0.75), 9, 10, 38)


# --- decorazioni premium (stile prima mappa: diorama notturno, materiali vissuti)
# Tutte le decorazioni sono istanziate con MultiMesh raggruppate per materiale:
# migliaia di dettagli, poche decine di draw call (grafica integrata, 60 FPS).
# Solo visivo: nessuna decorazione cambia regole, coperture o simmetria.
var _mat_cache := {}
var _batch := {}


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
	var m := ShaderMaterial.new(); m.shader = _shader
	m.set_shader_parameter("colore", colore); m.set_shader_parameter("emissione", emissione)
	m.set_shader_parameter("fog_map", fog_tex); m.set_shader_parameter("map_size", Vector2(dimensione))
	_mat_cache[chiave] = m; return m


func _ist(forma: String, pos: Vector3, size: Vector3, colore: Color, rot := Vector3.ZERO, em := 0.0) -> void:
	var chiave := "%s|%s|%s" % [forma, colore, em]
	if not _batch.has(chiave): _batch[chiave] = [forma, colore, em, []]
	var b := Basis.from_euler(Vector3(deg_to_rad(rot.x), deg_to_rad(rot.y), deg_to_rad(rot.z))) * Basis.from_scale(size)
	_batch[chiave][3].append(Transform3D(b, pos))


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
			Vector3(rng.randf_range(0.18, 0.75), rng.randf_range(0.08, 0.30), rng.randf_range(0.18, 0.65)),
			toni[rng.randi() % toni.size()], Vector3(rng.randf_range(-14, 14), rng.randf() * 180, rng.randf_range(-14, 14)))


func _ciuffo(p: Vector3, rng: RandomNumberGenerator) -> void:
	var verdi := [Color(0.07, 0.16, 0.07), Color(0.10, 0.20, 0.08), Color(0.13, 0.19, 0.07)]
	for k in 3:
		_boxr(p + Vector3(rng.randf_range(-0.12, 0.12), 0.11, rng.randf_range(-0.12, 0.12)),
			Vector3(0.05, rng.randf_range(0.18, 0.34), 0.16), verdi[rng.randi() % 3],
			Vector3(rng.randf_range(-24, 24), rng.randf() * 180, rng.randf_range(-24, 24)))


func _albero(p: Vector3, rng: RandomNumberGenerator, bruciato := false) -> void:
	var h := rng.randf_range(1.25, 1.85)
	_cil(p + Vector3(0, h / 2, 0), 0.10, h, Color(0.19, 0.13, 0.09), 0, Vector3(rng.randf_range(-5, 5), 0, rng.randf_range(-5, 5)))
	for k in 3:
		var a := rng.randf() * TAU
		_cil(p + Vector3(cos(a) * 0.30, h + 0.18, sin(a) * 0.30), 0.045, 0.85, Color(0.17, 0.12, 0.09), 0,
			Vector3(sin(a) * 52, 0, -cos(a) * 52))
	if bruciato:
		_macerie(p, rng, 4, 0.5); return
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


## Finestra su facciata: cornice, vetro (a volte acceso o rotto), davanzale, persiane.
func _finestra(p: Vector3, rot_y: float, rng: RandomNumberGenerator, persiane: bool) -> void:
	var dir := Vector3(sin(deg_to_rad(rot_y)), 0, cos(deg_to_rad(rot_y)))
	var lato := Vector3(dir.z, 0, -dir.x)
	_box(p, Vector3(0.62, 0.72, 0.07), Color(0.46, 0.42, 0.37), rot_y)
	var acceso := rng.randf() < 0.16
	var vetro := Color(1.0, 0.66, 0.30) if acceso else Color(0.055, 0.085, 0.115)
	_box(p + dir * 0.025, Vector3(0.50, 0.60, 0.05), vetro, rot_y, 0.85 if acceso else 0.0)
	_box(p + dir * 0.055, Vector3(0.045, 0.60, 0.03), Color(0.30, 0.27, 0.24), rot_y)
	_box(p + dir * 0.055, Vector3(0.50, 0.045, 0.03), Color(0.30, 0.27, 0.24), rot_y)
	_box(p + Vector3(0, -0.42, 0) + dir * 0.06, Vector3(0.72, 0.08, 0.16), Color(0.40, 0.37, 0.33), rot_y)
	if rng.randf() < 0.30:  # tavola inchiodata sulla finestra rotta
		_boxr(p + dir * 0.08, Vector3(0.78, 0.13, 0.035), Color(0.34, 0.24, 0.15), Vector3(0, rot_y, rng.randf_range(24, 42)))
	if persiane:
		var col: Color = [Color(0.16, 0.28, 0.20), Color(0.20, 0.26, 0.34), Color(0.38, 0.22, 0.14)][rng.randi() % 3]
		for s in [-1.0, 1.0]:
			var q: Vector3 = p + lato * (0.48 * s) + dir * 0.03
			_boxr(q, Vector3(0.30, 0.68, 0.04), col, Vector3(0, rot_y + (rng.randf_range(8, 30) if rng.randf() < 0.3 else 0.0), 0))
			for j in 3:
				_box(q + Vector3(0, -0.20 + j * 0.20, 0) + dir * 0.03, Vector3(0.26, 0.035, 0.02), col.darkened(0.35), rot_y)


func _balcone(p: Vector3, rot_y: float, rng: RandomNumberGenerator) -> void:
	var dir := Vector3(sin(deg_to_rad(rot_y)), 0, cos(deg_to_rad(rot_y)))
	var lato := Vector3(dir.z, 0, -dir.x)
	_box(p + dir * 0.34 + Vector3(0, -0.48, 0), Vector3(1.25, 0.09, 0.72), Color(0.38, 0.35, 0.32), rot_y)
	for i in 7:
		_box(p + dir * 0.66 + lato * (-0.54 + i * 0.18) + Vector3(0, -0.22, 0), Vector3(0.035, 0.48, 0.035), Color(0.12, 0.12, 0.13), rot_y)
	_box(p + dir * 0.66 + Vector3(0, 0.03, 0), Vector3(1.25, 0.05, 0.05), Color(0.14, 0.14, 0.15), rot_y)
	if rng.randf() < 0.6:  # vaso / cassa dimenticata sul balcone
		_cil(p + dir * 0.42 + lato * 0.38 + Vector3(0, -0.34, 0), 0.11, 0.20, Color(0.44, 0.24, 0.14))
		_sfera(p + dir * 0.42 + lato * 0.38 + Vector3(0, -0.16, 0), 0.16, Color(0.09, 0.18, 0.08), 0.75)


## Interno arredato ma basso/contro le pareti: si legge esplorabile, non finge coperture.
func _interno(e: Array, rng: RandomNumberGenerator) -> void:
	var x0: float = e[0]; var y0: float = e[1]; var w: float = e[2]; var h: float = e[3]
	var centro := Vector3(x0 + w / 2.0, 0, y0 + h / 2.0)
	# tappeto / pavimento di legno consumato al centro
	_box(centro + Vector3(0, 0.018, 0), Vector3(w * 0.55, 0.03, h * 0.5),
		Color(0.34, 0.16, 0.12) if e[4] == 0 else Color(0.20, 0.23, 0.25))
	_box(centro + Vector3(0, 0.035, 0), Vector3(w * 0.55 - 0.35, 0.012, h * 0.5 - 0.35),
		Color(0.42, 0.24, 0.15) if e[4] == 0 else Color(0.26, 0.29, 0.31))
	if e[4] == 1:
		# banco bottega, scaffali a parete con merce colorata, vetrina rotta
		_box(Vector3(x0 + w * 0.30, 0.30, y0 + 1.15), Vector3(w * 0.42, 0.60, 0.55), Color(0.36, 0.25, 0.16))
		_box(Vector3(x0 + w * 0.30, 0.63, y0 + 1.15), Vector3(w * 0.46, 0.06, 0.65), Color(0.48, 0.36, 0.22))
		for sx in [x0 + 0.42, x0 + w - 0.42]:
			_box(Vector3(sx, 0.55, centro.z), Vector3(0.42, 1.10, h * 0.62), Color(0.30, 0.22, 0.15))
			for j in 9:
				_box(Vector3(sx, rng.randf_range(0.25, 0.95), y0 + 0.8 + j * (h - 1.6) / 8.0),
					Vector3(0.30, rng.randf_range(0.16, 0.30), 0.20),
					[Color(0.55, 0.32, 0.14), Color(0.20, 0.36, 0.30), Color(0.50, 0.44, 0.28), Color(0.42, 0.18, 0.16)][rng.randi() % 4])
	else:
		# letto, divano, tavolo con sedie, armadio: casa vissuta e abbandonata
		_box(Vector3(x0 + 1.05, 0.20, y0 + 0.85), Vector3(1.55, 0.34, 0.95), Color(0.40, 0.34, 0.28))
		_box(Vector3(x0 + 0.85, 0.42, y0 + 0.85), Vector3(1.05, 0.14, 0.88), Color(0.30, 0.34, 0.42))
		_box(Vector3(x0 + 1.55, 0.44, y0 + 0.85), Vector3(0.38, 0.16, 0.60), Color(0.62, 0.60, 0.54))
		_box(Vector3(x0 + w - 0.75, 0.28, y0 + h - 0.85), Vector3(1.15, 0.42, 0.62), Color(0.26, 0.32, 0.28))
		_box(Vector3(x0 + w - 0.75, 0.58, y0 + h - 0.58), Vector3(1.15, 0.55, 0.20), Color(0.22, 0.28, 0.24))
		_box(Vector3(centro.x + w * 0.18, 0.30, centro.z), Vector3(1.25, 0.08, 0.85), Color(0.42, 0.30, 0.19))
		for dx in [-0.52, 0.52]:
			for dz in [-0.32, 0.32]:
				_box(Vector3(centro.x + w * 0.18 + dx, 0.15, centro.z + dz), Vector3(0.08, 0.30, 0.08), Color(0.30, 0.21, 0.14))
		for k in 3:
			var a := rng.randf() * TAU
			_boxr(Vector3(centro.x + w * 0.18 + cos(a) * 0.95, 0.20, centro.z + sin(a) * 0.75),
				Vector3(0.38, 0.07, 0.38), Color(0.36, 0.26, 0.17), Vector3(rng.randf_range(-8, 8), rng.randf() * 180, 0))
		_box(Vector3(x0 + w - 0.45, 0.72, y0 + 1.0), Vector3(0.55, 1.45, 1.25), Color(0.33, 0.23, 0.15))
		_boxr(Vector3(x0 + w - 0.78, 0.72, y0 + 1.55), Vector3(0.05, 1.35, 0.58), Color(0.38, 0.27, 0.17), Vector3(0, rng.randf_range(28, 55), 0))
	# trave caduta, macerie e pozzanghera dentro casa
	_boxr(centro + Vector3(rng.randf_range(-1, 1), 0.16, rng.randf_range(-1, 1)),
		Vector3(minf(w, h) * 0.85, 0.16, 0.20), Color(0.24, 0.17, 0.11),
		Vector3(0, rng.randf() * 180, rng.randf_range(-6, 6)))
	_macerie(centro, rng, 7, minf(w, h) * 0.34)
	_cil(centro + Vector3(w * 0.22, 0.022, -h * 0.24), 0.55, 0.025, Color(0.06, 0.09, 0.13))


func _edificio(e: Array, rng: RandomNumberGenerator) -> void:
	var x0: float = e[0]; var y0: float = e[1]; var w: float = e[2]; var h: float = e[3]
	var centro := Vector3(x0 + w / 2.0, 0, y0 + h / 2.0)
	var tetto := Color(0.46, 0.28, 0.17) if e[4] == 0 else Color(0.27, 0.30, 0.33)
	var intonaco: Color = [Color(0.52, 0.44, 0.34), Color(0.48, 0.38, 0.30), Color(0.44, 0.42, 0.38), Color(0.50, 0.36, 0.28)][rng.randi() % 4]
	# cornice, zoccolo e pilastri d'angolo: facciata letta come casa vera
	_box(Vector3(centro.x, 1.00, y0 - 0.05), Vector3(w + 0.28, 0.14, 0.24), intonaco)
	_box(Vector3(centro.x, 1.00, y0 + h + 0.05), Vector3(w + 0.28, 0.14, 0.24), intonaco)
	_box(Vector3(x0 - 0.05, 1.00, centro.z), Vector3(0.24, 0.14, h + 0.28), intonaco)
	_box(Vector3(x0 + w + 0.05, 1.00, centro.z), Vector3(0.24, 0.14, h + 0.28), intonaco)
	_box(Vector3(centro.x, 0.10, y0 - 0.04), Vector3(w + 0.16, 0.20, 0.16), Color(0.30, 0.28, 0.26))
	_box(Vector3(centro.x, 0.10, y0 + h + 0.04), Vector3(w + 0.16, 0.20, 0.16), Color(0.30, 0.28, 0.26))
	for cx in [x0, x0 + w]:
		for cy in [y0, y0 + h]:
			_box(Vector3(cx, 0.52, cy), Vector3(0.30, 1.05, 0.30), intonaco.darkened(0.12))
	# finestre sui quattro lati (mai sopra porte/brecce: stanno a mezza altezza parete)
	for i in range(1, int(w), 2):
		_finestra(Vector3(x0 + i + 0.5, 0.60, y0 - 0.03), 180, rng, e[4] == 0)
		_finestra(Vector3(x0 + i + 0.5, 0.60, y0 + h + 0.03), 0, rng, e[4] == 0)
	for j in range(1, int(h), 2):
		_finestra(Vector3(x0 - 0.03, 0.60, y0 + j + 0.5), -90, rng, e[4] == 0)
		_finestra(Vector3(x0 + w + 0.03, 0.60, y0 + j + 0.5), 90, rng, e[4] == 0)
	if e[4] == 0 and w >= 6:
		_balcone(Vector3(x0 + w * 0.30, 0.62, y0 + h + 0.04), 0, rng)
		_balcone(Vector3(x0 + w * 0.72, 0.62, y0 - 0.04), 180, rng)
	if e[4] == 1:
		# insegna con lettere a blocchi, tenda a strisce, vetrina sfondata
		var insegna: Color = [Color(0.55, 0.34, 0.10), Color(0.16, 0.34, 0.36), Color(0.48, 0.20, 0.14)][rng.randi() % 3]
		for lato_z in [y0 - 0.18, y0 + h + 0.18]:
			var fuori := -1.0 if lato_z < centro.z else 1.0
			_box(Vector3(centro.x, 1.16, lato_z), Vector3(w * 0.72, 0.34, 0.09), insegna, 0, 0.30)
			for i in int(w * 0.72 / 0.42):
				if rng.randf() < 0.82:
					_box(Vector3(centro.x - w * 0.33 + i * 0.42, 1.16, lato_z + fuori * 0.06),
						Vector3(0.20, rng.randf_range(0.14, 0.24), 0.03), Color(0.92, 0.80, 0.52), 0, 0.55)
			for i in int(w * 0.62 / 0.45):
				_boxr(Vector3(centro.x - w * 0.29 + i * 0.45, 0.92, lato_z + fuori * 0.34),
					Vector3(0.45, 0.045, 0.78), Color(0.52, 0.30, 0.16) if i % 2 == 0 else Color(0.72, 0.64, 0.50),
					Vector3(fuori * 17, 0, rng.randf_range(-2, 2)))
			_box(Vector3(centro.x, 0.42, lato_z + fuori * 0.02), Vector3(w * 0.58, 0.72, 0.06), Color(0.07, 0.11, 0.14))
			for i in 5:
				_box(Vector3(centro.x - w * 0.29 + i * w * 0.145, 0.42, lato_z + fuori * 0.06),
					Vector3(0.07, 0.76, 0.05), Color(0.24, 0.22, 0.20))
	# tetto sfondato: solo falde parziali inclinate, interno visibile ed esplorabile
	_boxr(centro + Vector3(-w * 0.33, 1.34, -h * 0.18), Vector3(w * 0.30, 0.13, h * 0.52), tetto,
		Vector3(rng.randf_range(-5, 5), rng.randf_range(-4, 4), rng.randf_range(7, 13)))
	_boxr(centro + Vector3(w * 0.36, 1.22, h * 0.26), Vector3(w * 0.24, 0.13, h * 0.40), tetto.darkened(0.28),
		Vector3(rng.randf_range(-7, 7), rng.randf_range(-9, 9), rng.randf_range(-13, -7)))
	_boxr(centro + Vector3(w * 0.05, 1.46, -h * 0.40), Vector3(w * 0.42, 0.12, h * 0.17), tetto.darkened(0.14),
		Vector3(rng.randf_range(8, 14), rng.randf_range(-3, 3), 0))
	# tegole / lastre sul bordo delle falde
	for i in int(w * 0.30 / 0.34):
		_box(Vector3(centro.x - w * 0.47 + i * 0.34, 1.46, centro.z - h * 0.18), Vector3(0.07, 0.06, h * 0.50), tetto.darkened(0.32))
	# travature esposte sul solaio aperto + trave maestra spezzata
	for i in range(1, int(w)):
		if i % 2 == 0: continue
		_boxr(Vector3(x0 + i + 0.5, 1.16, centro.z), Vector3(0.13, 0.11, h - 0.4), Color(0.22, 0.16, 0.11),
			Vector3(rng.randf_range(-3, 3), rng.randf_range(-3, 3), 0))
	_boxr(centro + Vector3(0, 1.30, 0), Vector3(w - 0.3, 0.16, 0.20), Color(0.19, 0.14, 0.10), Vector3(0, 0, rng.randf_range(-4, 4)))
	# camino e antenna
	_box(Vector3(x0 + w * 0.78, 1.55, y0 + h * 0.22), Vector3(0.42, 0.75, 0.42), Color(0.42, 0.28, 0.20))
	_box(Vector3(x0 + w * 0.78, 1.96, y0 + h * 0.22), Vector3(0.54, 0.10, 0.54), Color(0.34, 0.31, 0.29))
	_cil(Vector3(x0 + w * 0.20, 1.85, y0 + h * 0.80), 0.025, 1.15, Color(0.16, 0.16, 0.17), 0, Vector3(0, 0, rng.randf_range(-9, 9)))
	for j in 3:
		_box(Vector3(x0 + w * 0.20, 2.05 + j * 0.18, y0 + h * 0.80), Vector3(0.62 - j * 0.14, 0.03, 0.03), Color(0.16, 0.16, 0.17))
	_interno(e, rng)
	_macerie(Vector3(centro.x, 0, y0 - 0.45), rng, 6, w / 2.0)
	_macerie(Vector3(centro.x, 0, y0 + h + 0.45), rng, 6, w / 2.0)
	# rampa di macerie alle brecce: si legge dove si puo entrare
	for p in e[6]:
		var bp := Vector3.ZERO
		if p[0] == 0: bp = Vector3(x0 - 0.35, 0, y0 + p[1] + 0.5)
		elif p[0] == 1: bp = Vector3(x0 + w + 0.35, 0, y0 + p[1] + 0.5)
		elif p[0] == 2: bp = Vector3(x0 + p[1] + 0.5, 0, y0 - 0.35)
		else: bp = Vector3(x0 + p[1] + 0.5, 0, y0 + h + 0.35)
		for i in 5:
			_boxr(bp + Vector3(0, 0.06 + i * 0.07, 0), Vector3(1.05 - i * 0.13, 0.14, 0.85 - i * 0.08),
				Color(0.38, 0.35, 0.32), Vector3(0, rng.randf_range(-12, 12), 0))
		_macerie(bp, rng, 6, 0.65)


func _chiesa(rng: RandomNumberGenerator) -> void:
	var c := CHIESA
	var cc := Vector3(c[0] + c[2] / 2.0, 0, c[1] + c[3] / 2.0)
	# falde crollate parziali e travature: navata aperta alla vista
	_boxr(cc + Vector3(-2.35, 1.72, -1.2), Vector3(2.4, 0.15, 5.6), Color(0.38, 0.23, 0.15), Vector3(0, 2, 10))
	_boxr(cc + Vector3(2.65, 1.50, 2.2), Vector3(1.8, 0.15, 4.2), Color(0.32, 0.20, 0.14), Vector3(-4, -7, -12))
	for j in range(1, c[3] - 1):
		_boxr(Vector3(cc.x, 1.58, c[1] + j + 0.5), Vector3(c[2] - 0.6, 0.12, 0.15), Color(0.21, 0.15, 0.11),
			Vector3(0, rng.randf_range(-3, 3), rng.randf_range(-3, 3)))
	# pilastri con capitelli e archi spezzati
	for j in [2, 4, 5, 7]:
		for px in [c[0] + 2.0, c[0] + 6.0]:
			_cil(Vector3(px, 0.62, c[1] + j + 0.5), 0.21, 1.24, Color(0.44, 0.40, 0.35))
			_box(Vector3(px, 1.30, c[1] + j + 0.5), Vector3(0.58, 0.16, 0.58), Color(0.50, 0.45, 0.39))
			_box(Vector3(px, 0.10, c[1] + j + 0.5), Vector3(0.56, 0.20, 0.56), Color(0.40, 0.37, 0.33))
	# vetrate alte colorate, debolmente accese dalla luce fredda
	var vetrate := [Color(0.16, 0.30, 0.62), Color(0.62, 0.36, 0.12), Color(0.48, 0.14, 0.18), Color(0.14, 0.42, 0.36)]
	for j in range(1, c[3] - 1, 2):
		for lato in [-1.0, 1.0]:
			var p := Vector3(cc.x + lato * (c[2] / 2.0 + 0.04), 0.62, c[1] + j + 0.5)
			_box(p, Vector3(0.07, 0.86, 0.56), Color(0.46, 0.42, 0.37))
			for s in 3:
				_box(p + Vector3(lato * 0.035, -0.26 + s * 0.26, 0), Vector3(0.04, 0.22, 0.42),
					vetrate[(j + s) % 4], 0, 0.38)
	# rosone sulla facciata sud
	_cil(Vector3(cc.x, 0.72, c[1] + c[3] + 0.06), 0.42, 0.07, Color(0.20, 0.32, 0.58), 0.35, Vector3(90, 0, 0))
	_cil(Vector3(cc.x, 0.72, c[1] + c[3] + 0.10), 0.16, 0.05, Color(0.68, 0.40, 0.14), 0.45, Vector3(90, 0, 0))
	# panche nelle navate laterali, corridoio centrale libero
	for j in range(3, 8):
		if j == 5: continue
		for px in [c[0] + 1.05, c[0] + 6.95]:
			_box(Vector3(px, 0.26, c[1] + j + 0.5), Vector3(1.35, 0.09, 0.42), Color(0.34, 0.23, 0.14), rng.randf_range(-3, 3))
			_box(Vector3(px, 0.48, c[1] + j + 0.78), Vector3(1.35, 0.42, 0.09), Color(0.30, 0.20, 0.12))
			for dx in [-0.55, 0.55]:
				_box(Vector3(px + dx, 0.13, c[1] + j + 0.5), Vector3(0.09, 0.26, 0.38), Color(0.26, 0.18, 0.11))
	# altare, gradini, croce e candele
	_box(Vector3(cc.x, 0.09, c[1] + 1.05), Vector3(3.4, 0.18, 1.5), Color(0.42, 0.39, 0.35))
	_box(Vector3(cc.x, 0.24, c[1] + 0.95), Vector3(2.7, 0.16, 1.05), Color(0.47, 0.43, 0.38))
	_box(Vector3(cc.x, 0.58, c[1] + 0.85), Vector3(1.75, 0.55, 0.62), Color(0.52, 0.48, 0.42))
	_box(Vector3(cc.x, 0.90, c[1] + 0.85), Vector3(1.95, 0.09, 0.78), Color(0.66, 0.62, 0.55))
	_box(Vector3(cc.x, 1.28, c[1] + 0.80), Vector3(0.09, 0.72, 0.09), Color(0.58, 0.44, 0.18), 0, 0.18)
	_box(Vector3(cc.x, 1.38, c[1] + 0.80), Vector3(0.44, 0.09, 0.09), Color(0.58, 0.44, 0.18), 0, 0.18)
	for dx in [-0.72, -0.52, 0.52, 0.72]:
		_cil(Vector3(cc.x + dx, 1.02, c[1] + 0.85), 0.035, 0.16, Color(0.82, 0.78, 0.68))
		_box(Vector3(cc.x + dx, 1.14, c[1] + 0.85), Vector3(0.045, 0.09, 0.045), Color(1.0, 0.72, 0.34), 0, 2.4)
	_macerie(cc + Vector3(0, 0, 3.6), rng, 12, 1.7)
	_macerie(cc + Vector3(-2.4, 0, -2.8), rng, 8, 1.1)
	# campanile rotto: aperture ad arco, campana, sommita frastagliata
	var torre := Vector3(c[0] + c[2] - 0.6, 0, c[1] + 0.6)
	_box(torre + Vector3(0, 1.45, 0), Vector3(1.55, 2.9, 1.55), Color(0.42, 0.38, 0.34))
	for j in 5:
		_box(torre + Vector3(0, 0.35 + j * 0.55, -0.80), Vector3(1.60, 0.07, 0.06), Color(0.34, 0.31, 0.28))
	_box(torre + Vector3(0, 2.32, -0.80), Vector3(0.62, 1.0, 0.07), Color(0.05, 0.07, 0.10))
	_box(torre + Vector3(0.80, 2.32, 0), Vector3(0.07, 1.0, 0.62), Color(0.05, 0.07, 0.10))
	_cil(torre + Vector3(0, 2.22, -0.55), 0.24, 0.42, Color(0.30, 0.26, 0.18))
	for k in 6:
		var a := k * TAU / 6.0
		_boxr(torre + Vector3(cos(a) * 0.62, 3.02 + rng.randf_range(0, 0.30), sin(a) * 0.62),
			Vector3(0.42, rng.randf_range(0.25, 0.65), 0.42), Color(0.40, 0.36, 0.32), Vector3(0, rng.randf() * 40, 0))
	_boxr(torre + Vector3(0.55, 3.28, -0.30), Vector3(1.15, 0.14, 1.0), Color(0.34, 0.21, 0.14), Vector3(9, 14, -16))
	# rampa di macerie alla breccia nord-ovest
	for i in 6:
		_boxr(Vector3(c[0] + 0.5, 0.08 + i * 0.09, c[1] - 1.7 + i * 0.32),
			Vector3(1.15 - i * 0.1, 0.16, 0.44), Color(0.38, 0.35, 0.32), Vector3(0, rng.randf_range(-9, 9), 0))


func _strade(rng: RandomNumberGenerator) -> void:
	# cordoli dei marciapiedi lungo viale e secondarie
	for y in range(1, 59):
		if y % 7 == 3: continue
		for sx in [27.88, 32.12]:
			_box(Vector3(sx, 0.055, y + 0.5), Vector3(0.22, 0.11, 0.96), Color(0.34, 0.34, 0.33))
	for x in range(1, 59):
		if x % 9 == 4 or (x >= 27 and x <= 32): continue
		for sy in [13.88, 46.12]:
			_box(Vector3(x + 0.5, 0.055, sy), Vector3(0.96, 0.11, 0.22), Color(0.34, 0.34, 0.33))
	# mezzeria consumata e strisce pedonali
	for y in range(2, 59, 2):
		if not _in_piazza(Vector2i(29, y)):
			_box(Vector3(30.0, 0.02, y + 0.5), Vector3(0.15, 0.018, 0.92), Color(0.58, 0.55, 0.46))
	for zz in [13.55, 46.45]:
		for i in 6:
			_box(Vector3(27.7 + i * 0.78, 0.02, zz), Vector3(0.44, 0.018, 1.35), Color(0.60, 0.59, 0.54))
	for xx in [13.55, 46.45]:
		for i in 6:
			_box(Vector3(xx, 0.02, 27.7 + i * 0.78), Vector3(1.35, 0.018, 0.44), Color(0.60, 0.59, 0.54))
	# tombini, caditoie, crepe e detriti sull'asfalto
	for p in [Vector2i(29, 10), Vector2i(30, 24), Vector2i(29, 37), Vector2i(30, 49), Vector2i(15, 15),
			Vector2i(44, 44), Vector2i(15, 44), Vector2i(44, 15), Vector2i(24, 29), Vector2i(35, 30)]:
		var q := at(p)
		_cil(q + Vector3(0, 0.025, 0), 0.34, 0.035, Color(0.16, 0.16, 0.17))
		_cil(q + Vector3(0, 0.045, 0), 0.26, 0.02, Color(0.22, 0.22, 0.23))
		for i in 3:
			_box(q + Vector3(0, 0.06, -0.14 + i * 0.14), Vector3(0.40, 0.015, 0.045), Color(0.10, 0.10, 0.11))
	for k in 90:
		var su_viale := rng.randf() < 0.55
		var p := Vector3(rng.randf_range(28.3, 31.7), 0.018, rng.randf_range(1.5, 58.5)) if su_viale else \
			Vector3(rng.randf_range(1.5, 58.5), 0.018, [15.0, 44.0, 29.5][rng.randi() % 3] + rng.randf_range(-1.2, 1.2))
		_box(p, Vector3(rng.randf_range(0.5, 1.5), 0.014, 0.07), Color(0.045, 0.045, 0.05), rng.randf() * 180)
	for k in 70:
		var p := Vector3(rng.randf_range(2, 58), 0, rng.randf_range(2, 58))
		if _su_viale(Vector2i(int(p.x), int(p.z))) or _su_secondaria(Vector2i(int(p.x), int(p.z))) or _in_piazza(Vector2i(int(p.x), int(p.z))):
			_macerie(p, rng, 2, 0.35)
	# vegetazione nei cortili e nelle crepe dei marciapiedi
	for k in 130:
		var c := Vector2i(rng.randi_range(1, 58), rng.randi_range(1, 58))
		if not _su_viale(c) and not _su_secondaria(c):
			_ciuffo(at(c) + Vector3(rng.randf_range(-0.35, 0.35), 0, rng.randf_range(-0.35, 0.35)), rng)
	# piazza: fioriere, panchine, plinto con statua caduta
	for p in [Vector2i(23, 23), Vector2i(36, 23), Vector2i(23, 36), Vector2i(36, 36)]:
		var q := at(p)
		_box(q + Vector3(0, 0.20, 0), Vector3(1.15, 0.40, 1.15), Color(0.38, 0.35, 0.32))
		_box(q + Vector3(0, 0.44, 0), Vector3(1.0, 0.10, 1.0), Color(0.16, 0.13, 0.10))
		_sfera(q + Vector3(0, 0.72, 0), 0.48, Color(0.08, 0.17, 0.08), 0.72)
	for p in [Vector2i(25, 22), Vector2i(34, 37), Vector2i(22, 34), Vector2i(37, 25)]:
		var q := at(p); var rot := rng.randf_range(-12, 12)
		_box(q + Vector3(0, 0.28, 0), Vector3(1.45, 0.08, 0.45), Color(0.38, 0.27, 0.17), rot)
		_boxr(q + Vector3(0, 0.52, -0.24), Vector3(1.45, 0.42, 0.07), Color(0.34, 0.24, 0.15), Vector3(-10, rot, 0))
		for dx in [-0.58, 0.58]:
			_box(q + Vector3(dx, 0.14, 0), Vector3(0.09, 0.28, 0.42), Color(0.14, 0.14, 0.15), rot)
	_box(Vector3(24.5, 0.35, 24.5), Vector3(0.85, 0.70, 0.85), Color(0.44, 0.41, 0.37))
	_boxr(Vector3(25.6, 0.22, 25.3), Vector3(1.7, 0.42, 0.55), Color(0.40, 0.42, 0.40), Vector3(0, 38, 8))
	_sfera(Vector3(26.35, 0.26, 25.95), 0.27, Color(0.42, 0.44, 0.42), 0.9)


func _checkpoint(centro: Vector3, verso: float, rng: RandomNumberGenerator) -> void:
	# sacchi impilati, sbarra a strisce, garitta, coni, faro su treppiede
	for fila in 3:
		for i in 6:
			_boxr(centro + Vector3(-1.55 + i * 0.62 + (0.18 if fila % 2 else 0.0), 0.16 + fila * 0.27, verso * 0.55),
				Vector3(0.58, 0.26, 0.42), Color(0.36, 0.33, 0.24) if (i + fila) % 2 == 0 else Color(0.31, 0.29, 0.21),
				Vector3(0, rng.randf_range(-7, 7), 0))
	_box(centro + Vector3(2.15, 0.55, 0), Vector3(0.42, 1.10, 0.42), Color(0.30, 0.31, 0.30))
	for i in 7:
		_boxr(centro + Vector3(1.85 - i * 0.52, 0.98 - i * 0.055, 0), Vector3(0.54, 0.13, 0.06),
			Color(0.62, 0.16, 0.11) if i % 2 == 0 else Color(0.78, 0.76, 0.70), Vector3(0, 0, 6))
	var g := centro + Vector3(-3.4, 0, verso * 1.6)
	_box(g + Vector3(0, 0.62, 0), Vector3(1.25, 1.24, 1.25), Color(0.34, 0.36, 0.32))
	_box(g + Vector3(0, 1.34, 0), Vector3(1.5, 0.14, 1.5), Color(0.24, 0.26, 0.24))
	_box(g + Vector3(0.64, 0.82, 0), Vector3(0.05, 0.52, 0.85), Color(0.08, 0.12, 0.15))
	_box(g + Vector3(0, 0.82, -verso * 0.64), Vector3(0.85, 0.52, 0.05), Color(1.0, 0.70, 0.36), 0, 0.7)
	for i in 4:
		var p := centro + Vector3(-1.8 + i * 1.15, 0, -verso * 1.35)
		_cil(p + Vector3(0, 0.24, 0), 0.17, 0.48, Color(0.62, 0.28, 0.10))
		_cil(p + Vector3(0, 0.30, 0), 0.185, 0.10, Color(0.80, 0.78, 0.72))
		_box(p + Vector3(0, 0.03, 0), Vector3(0.42, 0.05, 0.42), Color(0.50, 0.24, 0.10))
	var f := centro + Vector3(3.4, 0, verso * 0.8)
	for k in 3:
		var a := k * TAU / 3.0
		_cil(f + Vector3(cos(a) * 0.28, 0.55, sin(a) * 0.28), 0.035, 1.25, Color(0.15, 0.15, 0.16), 0,
			Vector3(sin(a) * 26, 0, -cos(a) * 26))
	_box(f + Vector3(0, 1.28, 0), Vector3(0.55, 0.38, 0.22), Color(0.20, 0.20, 0.21))
	_box(f + Vector3(0, 1.28, -verso * 0.13), Vector3(0.46, 0.30, 0.04), Color(1.0, 0.90, 0.70), 0, 2.6)
	# cartello di stop piegato
	_cil(centro + Vector3(-2.6, 0.75, -verso * 0.9), 0.04, 1.5, Color(0.30, 0.31, 0.32), 0, Vector3(0, 0, 7))
	_cil(centro + Vector3(-2.72, 1.62, -verso * 0.9), 0.34, 0.05, Color(0.60, 0.14, 0.10), 0.12, Vector3(90, 0, 7))
	_box(centro + Vector3(-2.72, 1.62, -verso * 0.94), Vector3(0.42, 0.11, 0.03), Color(0.85, 0.83, 0.78))


func _decorazioni() -> void:
	var rng := RandomNumberGenerator.new(); rng.seed = 2212
	for e in _edifici_tutti(): _edificio(e, rng)
	_chiesa(rng)
	_strade(rng)
	_checkpoint(Vector3(29.5, 0, 47.5), 1.0, rng)
	_checkpoint(Vector3(30.5, 0, 12.5), -1.0, rng)
	# crateri: scottatura, bordo rialzato a segmenti, ferri piegati
	for c in CRATERI:
		for q in [c, _specchio(c)]:
			var p := at(q)
			_cil(p + Vector3(0, 0.028, 0), 1.12, 0.05, Color(0.075, 0.07, 0.065))
			_cil(p + Vector3(0, 0.07, 0), 0.72, 0.10, Color(0.13, 0.11, 0.095))
			_cil(p + Vector3(0, 0.10, 0), 0.40, 0.10, Color(0.09, 0.08, 0.075))
			for k in 11:
				var a := k * TAU / 11.0
				_boxr(p + Vector3(cos(a) * 1.08, 0.13, sin(a) * 1.08),
					Vector3(rng.randf_range(0.42, 0.68), rng.randf_range(0.16, 0.34), 0.34),
					Color(0.30, 0.26, 0.22), Vector3(rng.randf_range(-16, 16), -rad_to_deg(a), rng.randf_range(-16, 16)))
			for k in 4:
				var a2 := rng.randf() * TAU
				_cil(p + Vector3(cos(a2) * 0.55, 0.30, sin(a2) * 0.55), 0.022, 0.65, Color(0.24, 0.18, 0.13), 0,
					Vector3(sin(a2) * rng.randf_range(25, 55), 0, -cos(a2) * rng.randf_range(25, 55)))
			_macerie(p, rng, 10, 1.25)
	# veicoli distrutti in proporzione tavola (casella = 2,5 m)
	for v in _veicoli():
		var celle: Array = v[1]
		var centro := Vector3.ZERO
		for q: Vector2i in celle: centro += at(q)
		centro /= celle.size()
		var dir := Vector2(celle[-1] - celle[0]).normalized()
		var rot := -rad_to_deg(dir.angle()) + rng.randf_range(-7, 7)
		if v[0] == 0: _carro(centro, rot, rng)
		elif v[0] == 1: _camion(centro, rot, rng)
		else: _auto(centro, rot, rng)
		_cil(centro + Vector3(0, 0.02, 0), 1.25, 0.03, Color(0.05, 0.05, 0.05))
		_macerie(centro, rng, 6, 1.3)
	# lampioni sul viale (qualcuno rotto) e sulle secondarie
	var n_lamp := 0
	for y in range(5, 57, 7):
		for sx in [27.45, 32.55]:
			n_lamp += 1
			_lampione(Vector3(sx, 0, y + 0.5), 1.0 if sx < 30 else -1.0, rng, n_lamp % 5 == 0)
	for x in range(6, 56, 10):
		_lampione(Vector3(x + 0.5, 0, 13.45), 1.0, rng, x % 20 == 6)
		_lampione(Vector3(x + 0.5, 0, 46.55), -1.0, rng, false)
	# alberi in piazza, cortili e lungo le strade
	for c in [Vector2i(23, 27), Vector2i(36, 32), Vector2i(24, 35), Vector2i(35, 24),
			Vector2i(8, 30), Vector2i(51, 29), Vector2i(30, 20), Vector2i(29, 39),
			Vector2i(6, 27), Vector2i(53, 32), Vector2i(27, 6), Vector2i(32, 53),
			Vector2i(12, 48), Vector2i(47, 11), Vector2i(48, 48), Vector2i(11, 11)]:
		_albero(at(c), rng, c in [Vector2i(30, 20), Vector2i(29, 39)])
	_flush()


## Veicoli: coordinate locali ruotate attorno al centro, tutto istanziato.
func _locale(centro: Vector3, rot: float, p: Vector3) -> Vector3:
	var a := deg_to_rad(rot)
	return centro + Vector3(p.x * cos(a) + p.z * sin(a), p.y, -p.x * sin(a) + p.z * cos(a))


func _pezzo(centro: Vector3, rot: float, pos: Vector3, size: Vector3, colore: Color, rot_z := 0.0, em := 0.0) -> void:
	_boxr(_locale(centro, rot, pos), size, colore, Vector3(0, rot, rot_z), em)


func _ruota(centro: Vector3, rot: float, pos: Vector3, raggio: float) -> void:
	_cil(_locale(centro, rot, pos), raggio, 0.16, Color(0.045, 0.045, 0.05), 0, Vector3(90, rot, 0))
	_cil(_locale(centro, rot, pos + Vector3(0, 0, signf(pos.z) * 0.09)), raggio * 0.48, 0.05,
		Color(0.32, 0.33, 0.34), 0, Vector3(90, rot, 0))


## Carro armato medio 6,5x3,2x2,6 m = 2,6x1,28x1,04 caselle.
func _carro(centro: Vector3, rot: float, rng: RandomNumberGenerator) -> void:
	var verde := Color(0.20, 0.25, 0.16)
	_pezzo(centro, rot, Vector3(0, 0.36, 0), Vector3(2.6, 0.52, 1.18), verde)
	_pezzo(centro, rot, Vector3(1.28, 0.30, 0), Vector3(0.35, 0.36, 1.10), verde.darkened(0.15), -16)
	for sz in [-0.56, 0.56]:
		_pezzo(centro, rot, Vector3(0, 0.24, sz), Vector3(2.78, 0.48, 0.34), Color(0.09, 0.09, 0.09))
		for i in 9:  # pattini dei cingoli
			_pezzo(centro, rot, Vector3(-1.22 + i * 0.305, 0.50, sz), Vector3(0.24, 0.07, 0.38), Color(0.16, 0.16, 0.15))
		for sx in [-1.05, -0.53, 0.0, 0.53, 1.05]:
			_ruota(centro, rot, Vector3(sx, 0.24, sz * 1.12), 0.21)
		_pezzo(centro, rot, Vector3(0, 0.62, sz), Vector3(2.55, 0.06, 0.42), verde.darkened(0.22))
	# torretta, portello aperto, cannone con freno di bocca, mitragliatrice
	_pezzo(centro, rot, Vector3(-0.28, 0.84, 0), Vector3(1.30, 0.44, 0.98), verde.darkened(0.10), rng.randf_range(-3, 3))
	_pezzo(centro, rot, Vector3(-0.92, 0.80, 0), Vector3(0.42, 0.36, 0.80), verde.darkened(0.25))
	_cil(_locale(centro, rot, Vector3(-0.45, 1.09, 0.22)), 0.24, 0.07, Color(0.16, 0.19, 0.13))
	_boxr(_locale(centro, rot, Vector3(-0.70, 1.16, 0.22)), Vector3(0.46, 0.05, 0.46), verde.darkened(0.3), Vector3(-38, rot, 0))
	_cil(_locale(centro, rot, Vector3(1.22, 0.90, 0)), 0.060, 1.85, Color(0.14, 0.16, 0.12), 0, Vector3(0, rot, 93))
	_cil(_locale(centro, rot, Vector3(2.02, 0.87, 0)), 0.095, 0.30, Color(0.11, 0.12, 0.10), 0, Vector3(0, rot, 93))
	_pezzo(centro, rot, Vector3(0.42, 0.90, 0), Vector3(0.30, 0.26, 0.34), verde.darkened(0.35))
	_cil(_locale(centro, rot, Vector3(-0.15, 1.24, -0.30)), 0.025, 0.55, Color(0.10, 0.10, 0.10), 0, Vector3(0, rot, 78))
	# mimetica a macchie, fari, casse e sacchi sullo scafo, bruciatura
	for k in 7:
		_pezzo(centro, rot, Vector3(rng.randf_range(-1.1, 1.1), 0.64, rng.randf_range(-0.45, 0.45)),
			Vector3(rng.randf_range(0.35, 0.7), 0.03, rng.randf_range(0.25, 0.45)),
			Color(0.13, 0.16, 0.10) if k % 2 == 0 else Color(0.32, 0.30, 0.20), rng.randf_range(-20, 20))
	for sz in [-0.38, 0.38]:
		_pezzo(centro, rot, Vector3(1.42, 0.48, sz), Vector3(0.10, 0.14, 0.20), Color(0.55, 0.52, 0.38), 0, 0.25)
	_pezzo(centro, rot, Vector3(-1.18, 0.72, 0.30), Vector3(0.42, 0.24, 0.42), Color(0.36, 0.33, 0.24))
	_pezzo(centro, rot, Vector3(-1.15, 0.70, -0.32), Vector3(0.46, 0.20, 0.40), Color(0.42, 0.34, 0.20))
	_cil(_locale(centro, rot, Vector3(-0.28, 1.08, -0.15)), 0.34, 0.04, Color(0.05, 0.05, 0.05))


## Camion militare 7x2,4x2,8 m = 2,8x0,96x1,12 caselle.
func _camion(centro: Vector3, rot: float, rng: RandomNumberGenerator) -> void:
	var verde := Color(0.23, 0.28, 0.18)
	_pezzo(centro, rot, Vector3(0, 0.34, 0), Vector3(2.85, 0.22, 0.82), Color(0.12, 0.12, 0.12))
	# cabina con parabrezza, griglia, paraurti, specchi, fari
	_pezzo(centro, rot, Vector3(1.02, 0.66, 0), Vector3(0.82, 0.72, 0.92), verde)
	_pezzo(centro, rot, Vector3(1.40, 0.80, 0), Vector3(0.08, 0.42, 0.80), Color(0.08, 0.12, 0.16))
	_pezzo(centro, rot, Vector3(1.02, 0.86, 0.48), Vector3(0.62, 0.36, 0.05), Color(0.08, 0.12, 0.16))
	_pezzo(centro, rot, Vector3(1.02, 0.86, -0.48), Vector3(0.62, 0.36, 0.05), Color(0.08, 0.12, 0.16))
	_pezzo(centro, rot, Vector3(1.46, 0.42, 0), Vector3(0.10, 0.34, 0.86), Color(0.16, 0.17, 0.17))
	for sz in [-0.32, 0.32]:
		_cil(_locale(centro, rot, Vector3(1.52, 0.52, sz)), 0.09, 0.06, Color(0.62, 0.58, 0.42), 0.3, Vector3(0, rot, 90))
		_pezzo(centro, rot, Vector3(1.38, 0.92, sz * 1.65), Vector3(0.05, 0.22, 0.14), Color(0.12, 0.12, 0.13))
	_pezzo(centro, rot, Vector3(1.52, 0.24, 0), Vector3(0.14, 0.16, 1.0), Color(0.24, 0.25, 0.26))
	_boxr(_locale(centro, rot, Vector3(0.95, 0.62, 0.78)), Vector3(0.68, 0.66, 0.05), verde.darkened(0.18),
		Vector3(0, rot + rng.randf_range(35, 60), 0))  # portiera spalancata
	# cassone telonato con centine e sponde a doghe
	_pezzo(centro, rot, Vector3(-0.62, 0.62, 0), Vector3(1.95, 0.55, 0.96), Color(0.28, 0.30, 0.21))
	for i in 6:
		_pezzo(centro, rot, Vector3(-1.48 + i * 0.35, 1.02, 0), Vector3(0.07, 0.42, 0.98), Color(0.20, 0.22, 0.16))
	_pezzo(centro, rot, Vector3(-0.62, 1.26, 0), Vector3(1.92, 0.09, 0.94), Color(0.32, 0.34, 0.24), rng.randf_range(-3, 3))
	_pezzo(centro, rot, Vector3(-1.62, 0.78, 0), Vector3(0.07, 0.85, 0.92), Color(0.24, 0.26, 0.19), rng.randf_range(-8, 8))
	for sz in [-0.50, 0.50]:
		for j in 3:
			_pezzo(centro, rot, Vector3(-0.62, 0.48 + j * 0.17, sz), Vector3(1.92, 0.09, 0.04), Color(0.34, 0.30, 0.20))
	for sx in [-1.08, 1.02]:
		for sz in [-0.50, 0.50]: _ruota(centro, rot, Vector3(sx, 0.27, sz), 0.27)
	_pezzo(centro, rot, Vector3(-0.4, 1.36, 0.2), Vector3(0.55, 0.16, 0.55), Color(0.42, 0.34, 0.20), rng.randf_range(-14, 14))


## Auto civile 4,5x1,9x1,9 m = 1,8x0,76x0,76 caselle.
func _auto(centro: Vector3, rot: float, rng: RandomNumberGenerator) -> void:
	var colori := [Color(0.46, 0.17, 0.11), Color(0.17, 0.26, 0.38), Color(0.42, 0.40, 0.37), Color(0.24, 0.34, 0.22), Color(0.52, 0.42, 0.20)]
	var col: Color = colori[rng.randi() % colori.size()]
	_pezzo(centro, rot, Vector3(0, 0.32, 0), Vector3(1.82, 0.40, 0.78), col)
	_pezzo(centro, rot, Vector3(0.68, 0.50, 0), Vector3(0.55, 0.10, 0.74), col.lightened(0.08), rng.randf_range(-4, 4))
	# abitacolo: montanti, vetri, tetto ammaccato
	_pezzo(centro, rot, Vector3(-0.10, 0.66, 0), Vector3(0.94, 0.34, 0.72), Color(0.07, 0.10, 0.14))
	_pezzo(centro, rot, Vector3(-0.10, 0.86, 0), Vector3(1.0, 0.08, 0.76), col.darkened(0.18), rng.randf_range(-5, 5))
	for sx in [-0.52, 0.32]:
		for sz in [-0.37, 0.37]:
			_pezzo(centro, rot, Vector3(sx, 0.66, sz), Vector3(0.09, 0.36, 0.06), col)
	# cofano aperto sul motore, portiera aperta, fari e paraurti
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
	# ruggine e vetri rotti a terra
	for k in 4:
		_pezzo(centro, rot, Vector3(rng.randf_range(-0.8, 0.8), 0.54, rng.randf_range(-0.3, 0.3)),
			Vector3(rng.randf_range(0.2, 0.45), 0.025, rng.randf_range(0.15, 0.3)), Color(0.40, 0.22, 0.12), rng.randf_range(-25, 25))
