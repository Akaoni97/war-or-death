class_name MappaFavela
extends Mappa
## Favela 24x16 (tavola di Nicholas LD-WAR-FAV04, 24/12/2026): la prima mappa a piani. Regole dei piani: mappe/quota.gd.
## Vicoli e strade sotto, tetti, scale e passerelle sopra, una torretta in mezzo. Grafica: favela.gdshader, strumenti/favela.py, DettagliFavela, AmbienteFavela.
##
## Bilanciamento: girata di 180 gradi la pianta e uguale (_specchio). Qui sotto c'e la meta di sopra.

## . strada, 1 e 3 scale, 2 tetto, 4 torretta, = passerella (sotto si vede, ma non si passa)
const PIANTA := [
	"........................",
	".....2222..2234...2222..",
	"....12222==2224...2222..",
	".....2222..2221...2222..",
	"....................1...",
	".............1..........",
	".........122222.........",
	".........234422........."]
const TORRE := 4
## Case di mattoni senza tetto, con il soppalco: [caselle, specchiata].
const CASA := Rect2i(4, 6, 4, 4)
## Chi abita dove: rettangolo dell'edificio nella meta di sopra e tinte (di qua, di la). Le tinte sono in favela.gdshader.
const EDIFICI := [[Rect2i(4, 1, 5, 3), 1, 4], [Rect2i(9, 1, 2, 3), 9, 9], [Rect2i(11, 1, 4, 3), 2, 5], [Rect2i(18, 1, 4, 4), 3, 6], [Rect2i(9, 5, 6, 3), 7, 7], [Rect2i(4, 6, 4, 4), 8, 8]]


func _init() -> void:
	nome = "Favela"; stipiti = Color(0.30, 0.20, 0.12); dimensione = Vector2i(24, 16); lastra = 4
	partenze = [[Vector2i(1, 7), Vector2i(2, 5), Vector2i(2, 9), Vector2i(1, 5), Vector2i(1, 9), Vector2i(2, 7)], []]
	for c: Vector2i in partenze[0]: partenze[1].append(_specchio(c))
	for c in [Vector2i(4, 6), Vector2i(5, 1), Vector2i(12, 3), Vector2i(17, 1), Vector2i(9, 4)]: casse_carte.append_array([c, _specchio(c)])
	pattuglia = [[Vector2i(8, 5), Vector2i(12, 5), Vector2i(17, 10), Vector2i(21, 8)], [Vector2i(15, 10), Vector2i(11, 10), Vector2i(6, 5), Vector2i(2, 7)]]
	# per i tetti a nord, o per la strada a sud
	giri = [[[Vector2i(4, 2), Vector2i(9, 2), Vector2i(13, 3), Vector2i(16, 4)], [Vector2i(6, 11), Vector2i(10, 10), Vector2i(12, 9), Vector2i(15, 11)]], []]
	for k in giri[0]: giri[1].append(k.map(_specchio))


func _specchio(c: Vector2i) -> Vector2i: return dimensione - Vector2i.ONE - c


func _due(a: Vector2i, b: Vector2i, porta := false) -> void: _wall(a, b, porta); _wall(_specchio(a), _specchio(b), porta)


func _layout() -> void:
	board.quote.clear(); board.ponti.clear()
	for y in PIANTA.size(): for x in dimensione.x:
		var s: String = PIANTA[y][x]
		if s == ".": continue
		for c: Vector2i in [Vector2i(x, y), _specchio(Vector2i(x, y))]:
			board.quote[c] = 2 if s == "=" else int(s)
			if s == "=": board.ponti[c] = true
	for p in [[Vector2i(5, 9), 1], [Vector2i(6, 9), 2], [Vector2i(7, 9), 2]]: for c: Vector2i in [p[0], _specchio(p[0])]: board.quote[c] = p[1]   # il soppalco
	for x in dimensione.x: _due(Vector2i(x, -1), Vector2i(x, 0))
	for y in dimensione.y: _due(Vector2i(-1, y), Vector2i(0, y))
	var r := CASA
	for x in range(r.position.x, r.end.x): _due(Vector2i(x, r.position.y - 1), Vector2i(x, r.position.y), x == 6); _due(Vector2i(x, r.end.y - 1), Vector2i(x, r.end.y), x == 4)
	for y in range(r.position.y, r.end.y): _due(Vector2i(r.position.x - 1, y), Vector2i(r.position.x, y), y == 8); _due(Vector2i(r.end.x - 1, y), Vector2i(r.end.x, y), y == 7)
	board.chiudi_salti()


func _props() -> Array:
	# modello, caselle, rotazione, modello e rotazione dall'altra parte. Se da una parte si rompe, si deve rompere anche dall'altra
	var l := [
		["p_cassa_armi_m", [Vector2i(4, 6)], 5, "p_cassa_armi_m", -6], ["p_cassa_armi_m", [Vector2i(5, 1)], -4, "p_cassa_armi_m", 7], ["p_cassa_armi_m", [Vector2i(12, 3)], 8, "p_cassa_armi_m", -5], ["p_cassa_armi_m", [Vector2i(17, 1)], -6, "p_cassa_armi_m", 4], ["p_cassa_armi_m", [Vector2i(9, 4)], 3, "p_cassa_armi_m", 9],
		["p_sacchi_m", [Vector2i(3, 5)], 90, "p_sacchi_m", 90], ["p_sacchi_m", [Vector2i(8, 1)], 90, "p_sacchi_m", 90], ["p_fusca_m", [Vector2i(3, 2), Vector2i(3, 3)], 90, "p_fusca_m", 90],
		["p_bombole_m", [Vector2i(16, 4)], 12, "p_gomme_m", -8], ["p_barile_m", [Vector2i(15, 2)], 0, "p_barile_m", 0], ["p_divano_m", [Vector2i(6, 4)], 180, "p_frigo_rotto_m", 180],
		["p_serbatoio_m", [Vector2i(13, 7)], 0, "p_serbatoio_m", 130], ["p_cassa_m", [Vector2i(7, 3)], -5, "p_cassa_m", 7], ["p_sacchi_m", [Vector2i(20, 1)], 0, "p_sacchi_m", 0], ["p_macerie_m", [Vector2i(10, 0)], 0, "p_macerie_m", 90],
		["p_moto_m", [Vector2i(11, 5)], 78, "p_moto_m", -100], ["p_sacchi_m", [Vector2i(18, 5)], 90, "p_sacchi_m", 90], ["p_bancarella_m", [Vector2i(11, 4), Vector2i(12, 4)], 0, "p_bancarella_m", 180], ["p_mattoni_m", [Vector2i(16, 2)], 90, "p_mattoni_m", -90]]
	var out := []
	for p in l:
		for lato in 2:
			var celle: Array = p[1] if lato == 0 else p[1].map(_specchio); var n: String = p[0] if lato == 0 else p[3]; var centro := Vector3.ZERO; var o := {celle = celle, nome = n, colpi = 0}
			for q: Vector2i in celle:
				board.add_crate(q, n); centro += Vector3(q.x + 0.5, board.quota(q) * Quota.MEZZO, q.y + 0.5)
				if Ripari.PEZZO.has(n): board.rompibili[q] = o
			out.append([n, centro / celle.size(), p[2] if lato == 0 else p[4], celle])
	return out


func _cell_image(marks: Dictionary) -> Image:
	var img := Image.create(dimensione.x, dimensione.y, false, Image.FORMAT_RGBA8)
	for y in dimensione.y: for x in dimensione.x: var c := Vector2i(x, y); img.set_pixel(x, y, Color8(_zona(c), marks.get(c, 0), tinta(c), board.quota(c) * 40))
	return img


func _zona(c: Vector2i) -> int:
	var a := c if c.y < 8 else _specchio(c)
	if CASA.has_point(c) or CASA.has_point(_specchio(c)): return 3
	if a.y in [4, 5] and c.x > 2 and c.x < 21: return 1
	if c.x < 3 or c.x > 20: return 4 if c.y > 3 and c.y < 12 else 0
	return 2 if c.x in [8, 15] or a.y == 0 or (a.y < 4 and a.x in [9, 10, 15, 16, 17]) else 0


func tinta(c: Vector2i) -> int:
	for e in EDIFICI:
		if e[0].has_point(c): return e[1]
		if e[0].has_point(_specchio(c)): return e[2]
	return 0


# --- case, scale e passerelle: una mesh per edificio, tutto favela.gdshader

const M := Quota.MEZZO
var _v := PackedVector3Array(); var _n := PackedVector3Array(); var _k := PackedColorArray(); var _t := PackedInt32Array()

func build_view() -> void:
	super(); floor_mat.set_shader_parameter("is_floor", true); var mat := _arch(false)
	for e in EDIFICI:
		for lato in 2:
			_v.clear(); _n.clear(); _k.clear(); _t.clear(); var r: Rect2i = e[0]
			for x in range(r.position.x - 1, r.end.x + 1): for y in range(r.position.y, r.end.y + 1): var c := Vector2i(x, y); if (r.has_point(c) or (tinta(c) == 0 and board.quota(c) > 0)) and board.quota(c) > 0: _casella(c if lato == 0 else _specchio(c))
			var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = _v; a[Mesh.ARRAY_NORMAL] = _n; a[Mesh.ARRAY_COLOR] = _k; a[Mesh.ARRAY_INDEX] = _t
			var am := ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); var mi := MeshInstance3D.new(); mi.mesh = am; mi.material_override = mat; add_child(mi)


## Da che parte sale una scala: verso il piano di sopra, con la strada alle spalle.
func sale(c: Vector2i) -> Vector2i:
	for d in Board.DIRS: if board.quota(c + d) == board.quota(c) + 1 and board.quota(c - d) == board.quota(c) - 1: return d
	return Vector2i.ZERO


func _casella(c: Vector2i) -> void:
	var q := board.quota(c); var o := Vector3(c.x, 0, c.y)
	if board.ponti.has(c): _ponte(c); return
	if q % 2 == 1: _scala(c); return
	_faccia(o + Vector3(0, q * M, 0), Vector3.RIGHT, Vector3.BACK, Vector3.UP, 0.0)
	for d in Board.DIRS:
		var g := board.quota(c + d) if not board.ponti.has(c + d) else 0
		if g % 2 == 1: g -= 1
		var n := Vector3(d.x, 0, d.y); var l := Vector3.UP.cross(n); var spigolo := o + Vector3(0.5, 0, 0.5) + n * 0.5 - l * 0.5
		if g < q: _faccia(spigolo + Vector3(0, g * M, 0), l, Vector3.UP, n, 0.0, 1.0, (q - g) * M)
		if q >= 2 and board._salti.has(board._edge(c, c + d)) and board.quota(c + d) < q:   # il bordo del tetto: un cordolo basso
			var mezzo := o + Vector3(0.5, q * M + 0.05, 0.5) + n * 0.45; _cubo(mezzo, l.abs() + n.abs() * 0.10 + Vector3(0, 0.10, 0), 0.3)


func _scala(c: Vector2i) -> void:
	var d := sale(c); var su := Vector3(d.x, 0, d.y); var lato := su.cross(Vector3.UP).abs(); var giu := (board.quota(c) - 1) * M; var o := Vector3(c.x + 0.5, giu, c.y + 0.5) - su * 0.5
	var pezzi := [[-0.27, 0.2], [-0.12, 0.4], [0.03, 0.6], [0.18, 1.0], [0.72, 1.33], [0.82, 1.66], [0.92, 2.0]]   # da dove comincia ogni gradino, e quanto e alto in mezzi piani: in mezzo c'e il pianerottolo dove si sta
	for i in pezzi.size():
		var a: float = pezzi[i][0]; var b: float = pezzi[i + 1][0] if i + 1 < pezzi.size() else 1.0; var h: float = pezzi[i][1] * M
		_cubo(o + su * (a + b) / 2 + Vector3(0, h / 2, 0), su.abs() * (b - a) + lato * 0.96 + Vector3(0, h, 0), 0.4 if i == 3 else 0.5)


func _ponte(c: Vector2i) -> void:
	var h := board.quota(c) * M; var o := Vector3(c.x + 0.5, h, c.y + 0.5)
	_cubo(o - Vector3(0, 0.03, 0), Vector3(1.0, 0.06, 0.94), 1.0)
	for s in [-1, 1]:
		_cubo(o + Vector3(0, -0.10, 0.36 * s), Vector3(1.0, 0.10, 0.08), 1.0); _cubo(o + Vector3(0, 0.42, 0.46 * s), Vector3(1.02, 0.035, 0.035), 1.0); _cubo(o + Vector3(0, 0.22, 0.46 * s), Vector3(1.0, 0.025, 0.025), 1.0)
		for x in [-0.46, 0.0, 0.46]: _cubo(o + Vector3(x, 0.20, 0.46 * s), Vector3(0.04, 0.46, 0.04), 1.0)


func _faccia(p: Vector3, x: Vector3, y: Vector3, n: Vector3, parte: float, lx := 1.0, ly := 1.0) -> void:
	var k := _v.size()
	for a in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]: _v.append(p + x * a.x * lx + y * a.y * ly); _n.append(n); _k.append(Color(parte, 0, 0))
	if x.cross(y).dot(n) > 0: _t.append_array([k, k + 2, k + 1, k, k + 3, k + 2])
	else: _t.append_array([k, k + 1, k + 2, k, k + 2, k + 3])


func _cubo(centro: Vector3, g: Vector3, parte: float) -> void:
	for n: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.BACK, Vector3.FORWARD, Vector3.DOWN]:
		var x := Vector3.RIGHT if absf(n.y) > 0.5 else Vector3.UP.cross(n); var y := n.cross(x); _faccia(centro + n * (g * n.abs()).length() / 2 - x * (g * x.abs()).length() / 2 - y * (g * y.abs()).length() / 2, x, y, n, parte, (g * x.abs()).length(), (g * y.abs()).length())


func _arch(w: bool) -> ShaderMaterial: var m := super(w); m.shader = preload("res://mappe/favela.gdshader"); return Superfici.su(m, self)


## Il sole basso della sera, ombre lunghe; sotto, nei vicoli, le prime lampadine.
const LAMPADINE := [Vector3(8.5, 1.9, 7.4), Vector3(15.5, 1.9, 8.6), Vector3(16.4, 1.8, 1.6), Vector3(7.6, 1.8, 14.4), Vector3(9.9, 1.7, 0.8), Vector3(14.1, 1.7, 15.2)]
const CASE := [Vector3(5.6, 1.7, 7.6), Vector3(18.4, 1.7, 8.4)]
const TORRETTA := Vector3(12, 3.6, 8)

func _lights() -> void:
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.020, 0.014, 0.018)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.62, 0.56, 0.78); e.ambient_light_energy = 0.52
	e.tonemap_mode = Environment.TONE_MAPPER_ACES; e.tonemap_exposure = 1.25; e.glow_enabled = true; e.glow_intensity = 0.45; e.glow_bloom = 0.04; e.glow_hdr_threshold = 1.1
	var we := WorldEnvironment.new(); we.environment = e; add_child(we)
	var s := DirectionalLight3D.new(); s.rotation_degrees = Vector3(-38, 52, 0); s.light_color = Color(1.0, 0.70, 0.42); s.light_energy = 1.9; s.light_specular = 0.3; s.shadow_enabled = true; s.directional_shadow_max_distance = 60; s.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL; s.shadow_blur = 1.4; add_child(s)
	for p in LAMPADINE: _omni(p, Color(1.0, 0.72, 0.38), 1.3, 3.4)
	for p in CASE: _omni(p, Color(1.0, 0.78, 0.50), 1.4, 3.6)
	_omni(TORRETTA, Color(1.0, 0.70, 0.40), 0.9, 3.2)
