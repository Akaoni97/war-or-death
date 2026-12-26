class_name MappaTrincee
extends Mappa
## Trincee 24x16 (tavola di Nicholas LD-WAR-BNK06, 24/12/2026): passo di montagna, seconda mappa a piani. Regole dei piani: mappe/quota.gd.
## Due trincee di fronte, un burrone in mezzo con il ponte rotto, una collina col bunker per parte.
## Grafica: il terreno e una superficie sola calcolata dalle quote (_altezza), trincee.gdshader; strumenti/trincee.py, DettagliTrincee, AmbienteTrincee.
##
## Bilanciamento: girata di 180 gradi la pianta e uguale (_specchio). Qui sotto c'e la meta di sopra.

## 0 burrone, 1 trincea (o rampa del burrone), 2 terreno, 3 pendio, 4 collina, = ponte
const PIANTA := [
	"222224444420022222222222",
	"222224444420022222222222",
	"222234444420022222222222",
	"222224444420022222222222",
	"222222223220011111111222",
	"222522212210022212222222",
	"222222111220022112222222",
	"22222522122==22122522222"]
## 5 roccia alta: non ci si sale e non ci si vede oltre
const ROCCIA := 5
const BURRONE := 0
const TRINCEA := 1
const TERRA := 2
const CIMA := 4
## Le scalette: da quale casella della trincea si esce, e verso dove. Dal resto della trincea si vede e si spara, ma non si esce.
const SCALETTE := [[Vector2i(8, 7), Vector2i(7, 7)], [Vector2i(8, 8), Vector2i(7, 8)], [Vector2i(8, 7), Vector2i(9, 7)], [Vector2i(8, 8), Vector2i(9, 8)], [Vector2i(7, 5), Vector2i(7, 4)], [Vector2i(3, 11), Vector2i(2, 11)], [Vector2i(5, 11), Vector2i(5, 12)], [Vector2i(9, 11), Vector2i(9, 10)]]
const RAMPA := Vector2i(10, 5)              # dal terreno al fondo del burrone
const BUNKER := Rect2i(6, 0, 3, 3)
const RUDERE := Rect2i(18, 0, 4, 3)
## Filo spinato: non si passa, ma si vede, si spara e non ripara.
const FILO := [[Vector2i(9, 9), Vector2i(10, 9)], [Vector2i(9, 6), Vector2i(10, 6)], [Vector2i(9, 5), Vector2i(9, 6)]]


func _init() -> void:
	nome = "Trincee"; stipiti = Color(0.16, 0.12, 0.085); dimensione = Vector2i(24, 16); lastra = 4; base = TERRA; spessore = LARGO
	partenze = [[Vector2i(1, 7), Vector2i(2, 5), Vector2i(2, 9), Vector2i(1, 5), Vector2i(1, 9), Vector2i(2, 7)], []]
	for c: Vector2i in partenze[0]: partenze[1].append(_specchio(c))
	for c in [Vector2i(6, 0), Vector2i(21, 0), Vector2i(12, 1), Vector2i(6, 6), Vector2i(13, 6)]: casse_carte.append_array([c, _specchio(c)])
	pattuglia = [[Vector2i(9, 3), Vector2i(10, 7), Vector2i(15, 7), Vector2i(20, 8)], [Vector2i(14, 12), Vector2i(13, 8), Vector2i(8, 8), Vector2i(3, 7)]]
	# per la collina e il ponte, o giu per la trincea e il burrone
	giri = [[[Vector2i(5, 2), Vector2i(8, 3), Vector2i(10, 7), Vector2i(14, 8)], [Vector2i(4, 11), Vector2i(8, 11), Vector2i(12, 11), Vector2i(14, 11)]], []]
	for k in giri[0]: giri[1].append(k.map(_specchio))


func _specchio(c: Vector2i) -> Vector2i: return dimensione - Vector2i.ONE - c


## Muri veri, con porta o con feritoia: di qua e di la.
func _due(a: Vector2i, b: Vector2i, come := "muro") -> void:
	for p in [[a, b], [_specchio(a), _specchio(b)]]:
		if come == "porta": doors.append(p)
		elif come != "muro": board.add_feritoia(p[0], p[1]); fessure.append(p + [Vector2(0.46, 0.68) if come == "feritoia" else Vector2(0.40, 0.84)])
		else: board.add_wall(p[0], p[1]); walls.append(p)


var fili: Array = []             # i bordi col filo spinato


func in_trincea(c: Vector2i) -> bool: return board.quota(c) == TRINCEA and c != RAMPA and c != _specchio(RAMPA)


func scaletta(a: Vector2i, b: Vector2i) -> bool: return SCALETTE.any(func(s: Array) -> bool: return s in [[a, b], [b, a], [_specchio(a), _specchio(b)], [_specchio(b), _specchio(a)]])


func _layout() -> void:
	board.suolo = TERRA; board.quote.clear(); board.ponti.clear(); fessure.clear(); fili.clear()
	for y in PIANTA.size(): for x in dimensione.x:
		var s: String = PIANTA[y][x]
		for c: Vector2i in [Vector2i(x, y), _specchio(Vector2i(x, y))]:
			board.quote[c] = TERRA if s == "=" else int(s)
			if s == "=": board.ponti[c] = true
			if s == "5": board.add_crate(c, "terra")
	for x in dimensione.x: board.add_wall(Vector2i(x, -1), Vector2i(x, 0)); board.add_wall(Vector2i(x, dimensione.y - 1), Vector2i(x, dimensione.y))   # il bordo del diorama: tagliato, senza muro
	for y in dimensione.y: board.add_wall(Vector2i(-1, y), Vector2i(0, y)); board.add_wall(Vector2i(dimensione.x - 1, y), Vector2i(dimensione.x, y))
	# il bunker: porta a ovest, breccia a est in basso, feritoie verso il burrone e la trincea
	for p in [[0, "muro"], [1, "porta"], [2, "muro"]]: _due(Vector2i(5, p[0]), Vector2i(6, p[0]), p[1])
	for p in [[6, "muro"], [7, "feritoia"], [8, "muro"]]: _due(Vector2i(p[0], 2), Vector2i(p[0], 3), p[1])
	for p in [[0, "muro"], [1, "feritoia"]]: _due(Vector2i(8, p[0]), Vector2i(9, p[0]), p[1])
	# il rudere: un angolo e venuto giu
	for p in [[0, "muro"], [1, "porta"], [2, "finestra"]]: _due(Vector2i(17, p[0]), Vector2i(18, p[0]), p[1])
	for p in [[18, "muro"], [19, "porta"], [20, "finestra"]]: _due(Vector2i(p[0], 2), Vector2i(p[0], 3), p[1])
	for p in [[0, "muro"], [1, "finestra"]]: _due(Vector2i(21, p[0]), Vector2i(22, p[0]), p[1])
	for c: Vector2i in board.quote:
		if not in_trincea(c): continue
		for d in Board.DIRS: if board.in_bounds(c + d) and board.quota(c + d) == TERRA and not scaletta(c, c + d): board.add_salto(c, c + d)
	for f in FILO: for p in [f, [_specchio(f[0]), _specchio(f[1])]]: board.add_salto(p[0], p[1]); fili.append(p)
	board.chiudi_salti()


func dove(c: Vector2i) -> String:
	if BUNKER.has_point(c) or BUNKER.has_point(_specchio(c)): return "NEL BUNKER"
	if board.ponti.has(c): return "SUL PONTE"
	return {0: "NEL BURRONE", 1: "IN TRINCEA" if in_trincea(c) else "SULLA RAMPA", 3: "SUL PENDIO", 4: "IN CIMA"}.get(board.quota(c), "")


func _props() -> Array:
	# modello, caselle, rotazione, modello e rotazione dall'altra parte. Se da una parte si rompe, si deve rompere anche dall'altra
	var l := [
		["p_cassa_armi_m", [Vector2i(6, 0)], -4, "p_cassa_armi_m", 5], ["p_cassa_armi_m", [Vector2i(21, 0)], 6, "p_cassa_armi_m", -7], ["p_cassa_armi_m", [Vector2i(12, 1)], -9, "p_cassa_armi_m", 12], ["p_cassa_armi_m", [Vector2i(6, 6)], 3, "p_cassa_armi_m", 4], ["p_cassa_armi_m", [Vector2i(13, 6)], 8, "p_cassa_armi_m", -6],
		["p_sacchi_m", [Vector2i(5, 5)], 90, "p_sacchi_m", 90], ["p_sacchi_m", [Vector2i(6, 9)], 90, "p_sacchi_m", 90], ["p_sacchi_m", [Vector2i(10, 8)], 90, "p_sacchi_m", 90],
		["p_barile_m", [Vector2i(16, 2)], 0, "p_barile_m", 0], ["p_macerie_m", [Vector2i(18, 0)], 0, "p_macerie_m", 180], ["p_sacchi_m", [Vector2i(9, 0)], 90, "p_sacchi_m", 90],
		["p_cannone_m", [Vector2i(4, 4), Vector2i(5, 4)], 0, "p_cannone_m", 180], ["p_munizioni_m", [Vector2i(3, 4)], 0, "p_munizioni_m", 180], ["p_carretto_m", [Vector2i(4, 9), Vector2i(5, 9)], 0, "p_carretto_m", 180], ["p_frisia_m", [Vector2i(9, 9)], 20, "p_frisia_m", -30], ["p_frisia_m", [Vector2i(10, 6)], 60, "p_frisia_m", 10],
		["p_masso_m", [Vector2i(3, 1)], 0, "p_masso_m", 130], ["p_masso_m", [Vector2i(11, 3)], 50, "p_masso_m", 220], ["p_masso_m", [Vector2i(10, 0)], 80, "p_masso_m", 10], ["p_masso_m", [Vector2i(23, 4)], 20, "p_masso_m", 300], ["p_tronco_m", [Vector2i(14, 1), Vector2i(15, 1)], 0, "p_tronco_m", 180], ["p_cassa_m", [Vector2i(5, 13)], 6, "p_cassa_m", -5], ["p_albero_m", [Vector2i(13, 3)], 0, "p_albero_m", 90]]
	var out := []
	for p in l:
		for lato in 2:
			var celle: Array = p[1] if lato == 0 else p[1].map(_specchio); var n: String = p[0] if lato == 0 else p[3]; var centro := Vector3.ZERO; var o := {celle = celle, nome = n, colpi = 0}
			for q: Vector2i in celle:
				board.add_crate(q, n); centro += Vector3(q.x + 0.5, board.quota(q) * Quota.MEZZO, q.y + 0.5)
				if Ripari.PEZZO.has(n): board.rompibili[q] = o
			out.append([n, centro / celle.size(), p[2] if lato == 0 else p[4], celle])
	return out


# --- vista

const M := Quota.MEZZO
const FITTO := 8                  # punti del terreno per casella
const LARGO := 0.24               # spessore dei muri del bunker e del rudere
var _v := PackedVector3Array(); var _n := PackedVector3Array(); var _k := PackedColorArray(); var _t := PackedInt32Array()
var _rumore := FastNoiseLite.new()

func _arch(w: bool) -> ShaderMaterial: var m := super(w); m.shader = preload("res://mappe/trincee.gdshader"); return Superfici.su(m, self, _scavi())


## Dove finisce il campo e comincia uno scavo: li attorno la neve e calpestata e si vede il fango.
func _scavi() -> Array:
	var out := []
	for y in dimensione.y: for x in dimensione.x: for d: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN]:
		var c := Vector2i(x, y); if board.in_bounds(c + d) and (_zona(c) in [2, 3]) != (_zona(c + d) in [2, 3]): out.append([c, c + d])
	return out


## r zona (0 terreno, 1 strada, 2 trincea, 3 burrone, 4 bunker, 5 rudere, 6 roccia), g evidenziata, a quota (mezzi piani x 40).
func _cell_image(marks: Dictionary) -> Image:
	var img := Image.create(dimensione.x, dimensione.y, false, Image.FORMAT_RGBA8)
	for y in dimensione.y: for x in dimensione.x: var c := Vector2i(x, y); img.set_pixel(x, y, Color8(_zona(c), marks.get(c, 0), 0, board.quota(c) * 40))
	return img


func _zona(c: Vector2i) -> int:
	if board.quota(c) == ROCCIA: return 6
	if board.quota(c) == BURRONE or c == RAMPA or c == _specchio(RAMPA): return 3
	if in_trincea(c): return 2
	if BUNKER.has_point(c) or BUNKER.has_point(_specchio(c)): return 4
	if RUDERE.has_point(c) or RUDERE.has_point(_specchio(c)): return 5
	return 1 if c.y in [7, 8] else 0


func build_view() -> void:
	_fog_now.resize(dimensione.x * dimensione.y); _fog_goal.resize(dimensione.x * dimensione.y)
	fog_tex = ImageTexture.create_from_image(_fog_image()); cell_tex = ImageTexture.create_from_image(_cell_image({}))
	floor_mat = _arch(false); wall_mat = floor_mat
	_terreno(); _muratura(); _build_base()
	var m := make_material(BLUE)
	for p in _props():
		var n := put(p[0], p[1], p[2], m)
		if p[0] == "p_barile_m": barili_vista[Vector2i(floori(p[1].x), floori(p[1].z))] = n
	_lights()


## Da che parte sale un pendio.
func sale(c: Vector2i) -> Vector2i:
	for d in Board.DIRS: if board.quota(c + d) == board.quota(c) + 1 and board.quota(c - d) == board.quota(c) - 1: return d
	return Vector2i.ZERO


## L'altezza del terreno in un punto. Al centro della casella e sempre quella delle regole; i bordi naturali sono storti e a gradoni, quelli scavati dritti.
func _altezza(p: Vector2) -> float:
	var dritto := Vector2i(clampi(floori(p.x), 0, dimensione.x - 1), clampi(floori(p.y), 0, dimensione.y - 1)); var w := Vector2(_rumore.get_noise_2d(p.x * 9.0, p.y * 9.0), _rumore.get_noise_2d(p.x * 9.0 + 70.0, p.y * 9.0)) * 0.30
	var q := p + w; var c := Vector2i(clampi(floori(q.x), 0, dimensione.x - 1), clampi(floori(q.y), 0, dimensione.y - 1))
	if _scavata(dritto) or _scavata(c): c = dritto; q = p
	var f := (q - Vector2(c)).clamp(Vector2.ZERO, Vector2.ONE); var k := board.quota(c); var h := k * M; var gr := _rumore.get_noise_2d(p.x * 26.0 + 9.0, p.y * 26.0)
	if board.ponti.has(c): k = BURRONE; h = 0.0
	if k == ROCCIA:   # guglie: alte in mezzo al gruppo, a scaglie
		var vicino := 1.0
		for d in Board.DIRS: if board.quota(c + d) != ROCCIA: vicino = minf(vicino, (1.0 - f.x) if d.x > 0 else (f.x if d.x < 0 else ((1.0 - f.y) if d.y > 0 else f.y)))
		var s := clampf((vicino + 0.10 * _rumore.get_noise_2d(p.x * 12.0, p.y * 12.0 + 30.0)) / 0.36, 0.0, 1.0); var su := s * 3.0; s = (floorf(su) + smoothstep(0.55, 1.0, su - floorf(su))) / 3.0; return TERRA * M + (ROCCIA - TERRA) * M * s * (0.93 + 0.30 * _rumore.get_noise_2d(p.x * 9.0, p.y * 9.0 + 30.0)) - 0.01
	var d := sale(c) if k % 2 == 1 and not in_trincea(c) else Vector2i.ZERO
	if d != Vector2i.ZERO: var t := (f - Vector2(0.5, 0.5)).dot(Vector2(d)) + 0.5; return h + 2.0 * M * (t - 0.064 * sin(t * 2.0 * TAU) - 0.5) + minf(gr, 0.0) * 0.05
	if not _scavata(c): for e in Board.DIRS:   # il ciglio: un gradone piu basso, dove cede
		var giu := board.quota(c + e) if not board.ponti.has(c + e) else BURRONE
		if k - giu < 2 or not board.in_bounds(c + e) or _scavata(c + e) or board.ponti.has(c + e): continue
		var lato := (1.0 - f.x) if e.x > 0 else (f.x if e.x < 0 else ((1.0 - f.y) if e.y > 0 else f.y)); if lato < 0.13 + gr * 0.16: return giu * M + (k - giu) * M * (0.52 + 0.45 * gr)
	if k == BURRONE: return 0.008 + 0.05 * maxf(gr, 0.0)
	return h - (0.035 if in_trincea(c) else 0.012) + minf(_rumore.get_noise_2d(p.x * 14.0, p.y * 14.0), 0.0) * (0.02 if _scavata(c) else 0.055)


## Come la superficie disegnata: tra un punto e l'altro va dritta.
func in_superficie(p: Vector2) -> float:
	var q := (p * FITTO).clamp(Vector2.ZERO, Vector2(dimensione * FITTO) - Vector2(0.01, 0.01)); var i := q.floor(); var f := q - i; var h := func(x: float, y: float) -> float: return _altezza(Vector2(i.x + x + 0.02, i.y + y + 0.02) / FITTO)
	return lerpf(lerpf(h.call(0, 0), h.call(1, 0), f.x), lerpf(h.call(0, 1), h.call(1, 1), f.x), f.y)


## Il pavimento: il ponte e l'unico posto con qualcosa sotto.
func suolo(p: Vector3) -> float: var c := Vector2i(floori(p.x), floori(p.z)); return super(p) if board.ponti.has(c) else at(c).y


## I sacchi sul bordo della trincea; dalle rocce si scivola e basta.
func cordolo(c: Vector2i, d: Vector2i) -> float: return 0.17 if in_trincea(c + d) and not scaletta(c, c + d) else 0.0


## Su cosa si cammina: lo chiede l'audio dei passi.
static func superficie(p: Vector3) -> String:
	var c := Vector2i(clampi(floori(p.x), 0, 23), clampi(floori(p.z), 0, 15)); if c.y > 7: c = Vector2i(23, 15) - c
	if BUNKER.has_point(c) or PIANTA[c.y][c.x] == "=": return "cemento"
	if RUDERE.has_point(c): return "legno"
	var caso := absi(floori(p.x) * 7 + floori(p.z) * 13) % 10
	match PIANTA[c.y][c.x]:
		"0": return "ghiaia"
		"1": return "terra" if c == RAMPA or caso > 6 else "legno"
	return "ghiaia" if c.y == 7 else ("neve" if caso < 7 else "terra")


func _scavata(c: Vector2i) -> bool: return in_trincea(c) or BUNKER.has_point(c) or BUNKER.has_point(_specchio(c)) or RUDERE.has_point(c) or RUDERE.has_point(_specchio(c)) or board.ponti.has(c)


func _terreno() -> void:
	_rumore.seed = 6; _rumore.frequency = 0.1; _rumore.fractal_octaves = 3
	var nx := dimensione.x * FITTO + 1; var ny := dimensione.y * FITTO + 1; var h := PackedFloat32Array(); h.resize(nx * ny)
	for y in ny: for x in nx: h[y * nx + x] = _altezza(Vector2(x + 0.02, y + 0.02) / FITTO)
	var passo := 8 * FITTO
	for by in dimensione.y / 8: for bx in dimensione.x / 8:
		_svuota()
		for y in range(by * passo, (by + 1) * passo + 1): for x in range(bx * passo, (bx + 1) * passo + 1):
			_v.append(Vector3(float(x) / FITTO, h[y * nx + x], float(y) / FITTO)); _k.append(Color(0, 0, 0))
			_n.append(Vector3(h[y * nx + maxi(x - 1, 0)] - h[y * nx + mini(x + 1, nx - 1)], 2.0 / FITTO, h[maxi(y - 1, 0) * nx + x] - h[mini(y + 1, ny - 1) * nx + x]).normalized())
		for y in passo: for x in passo:
			var i := y * (passo + 1) + x; var j := i + passo + 1   # la diagonale segue il salto piu piccolo: i cigli non fanno i denti
			if absf(_v[i].y - _v[j + 1].y) < absf(_v[i + 1].y - _v[j].y): _t.append_array([i, i + 1, j + 1, i, j + 1, j])
			else: _t.append_array([i, i + 1, j, i + 1, j + 1, j])
		_nodo()
	_svuota()   # il taglio del diorama: si vedono gli strati
	for lato in 4:
		var quanti := (nx if lato < 2 else ny) - 1; var n: Vector3 = [Vector3.FORWARD, Vector3.BACK, Vector3.LEFT, Vector3.RIGHT][lato]
		for i in quanti:
			var a: Vector2i; var b: Vector2i
			match lato:
				0: a = Vector2i(i, 0); b = Vector2i(i + 1, 0)
				1: a = Vector2i(i, ny - 1); b = Vector2i(i + 1, ny - 1)
				2: a = Vector2i(0, i); b = Vector2i(0, i + 1)
				3: a = Vector2i(nx - 1, i); b = Vector2i(nx - 1, i + 1)
			var pa := Vector3(float(a.x) / FITTO, h[a.y * nx + a.x], float(a.y) / FITTO); var pb := Vector3(float(b.x) / FITTO, h[b.y * nx + b.x], float(b.y) / FITTO); var k := _v.size()
			for p in [pa, pb, Vector3(pb.x, -0.04, pb.z), Vector3(pa.x, -0.04, pa.z)]: _v.append(p); _n.append(n); _k.append(Color(0.25, 0, 0))
			if lato in [0, 3]: _t.append_array([k, k + 2, k + 1, k, k + 3, k + 2])
			else: _t.append_array([k, k + 1, k + 2, k, k + 2, k + 3])
	_nodo()


func _svuota() -> void: _v.clear(); _n.clear(); _k.clear(); _t.clear()


func _nodo() -> void:
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = _v; a[Mesh.ARRAY_NORMAL] = _n; a[Mesh.ARRAY_COLOR] = _k; a[Mesh.ARRAY_INDEX] = _t
	var am := ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); var mi := MeshInstance3D.new(); mi.mesh = am; mi.material_override = floor_mat; add_child(mi)


## tipo: 0.5 cemento, 0.75 pietra, 1 legno
func _blocco(centro: Vector3, g: Vector3, tipo: float, gira := 0.0) -> void:
	var b := Basis(Vector3.UP, gira)
	for n: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.BACK, Vector3.FORWARD, Vector3.DOWN]:
		var x := Vector3.RIGHT if absf(n.y) > 0.5 else Vector3.UP.cross(n); var y := n.cross(x); var k := _v.size()
		for a in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]: _v.append(centro + b * ((n + x * a.x + y * a.y) * g / 2)); _n.append(b * n); _k.append(Color(tipo, 0, 0))
		_t.append_array([k, k + 2, k + 1, k, k + 3, k + 2])


func _muratura() -> void:
	_svuota(); var r := RandomNumberGenerator.new(); r.seed = 3
	for w in walls: _muro(w[0], w[1], false, r)
	for w in fessure: _muro(w[0], w[1], true, r)
	for lato in 2:
		var g := func(p: Vector3) -> Vector3: return p if lato == 0 else Vector3(dimensione.x - p.x, p.y, dimensione.y - p.z)
		var h := CIMA * M; var y := 0.46
		_blocco(g.call(Vector3(7.5, h + y, 0.12)), Vector3(3.24, WALL_H, LARGO), 0.5)   # la parete in fondo, sul taglio
		for x in [6.0, 9.0]: for z in [0.12, 3.0]: if not (x == 9.0 and z == 3.0): _blocco(g.call(Vector3(x, h + 0.49, z)), Vector3(0.36, 0.98, 0.36), 0.5)
		for q in [[6.35, 0.75, 0.42], [7.1, 0.75, 0.30], [7.8, 0.65, 0.40], [8.55, 0.85, 0.52]]: _blocco(g.call(Vector3(q[0], h + 0.99, q[2] / 2)), Vector3(q[1], 0.14, q[2]), 0.5)   # quel che resta del tetto
		for q in [[8.95, 2.12, 0.30], [9.20, 2.55, 0.22], [8.75, 2.80, 0.20], [9.35, 2.25, 0.15], [9.05, 2.86, 0.13]]: _blocco(g.call(Vector3(q[0], h + q[2] * 0.3, q[1])), Vector3(q[2] * 1.5, q[2] * 0.9, q[2]), 0.5, q[0] * 7.0)   # la breccia
		var t := TERRA * M; _blocco(g.call(Vector3(6.5, t + 0.84, 4.12)), Vector3(1.10, 0.24, 0.52), 0.5); for x in [6.06, 6.94]: _blocco(g.call(Vector3(x, t + 0.36, 4.12)), Vector3(0.22, 0.72, 0.50), 0.5)
		_blocco(g.call(Vector3(6.5, t + 0.36, 4.02)), Vector3(0.70, 0.72, 0.30), 0.5)
		for x in [18.0, 22.0]: for z in [0.12, 3.0]: if not (x == 22.0 and z == 3.0): _blocco(g.call(Vector3(x, t + 0.52, z)), Vector3(0.34, 1.04, 0.34), 0.75)
		for i in 8: var alto := 1.05 + 0.32 * sin(i * 0.9 + 0.6); _blocco(g.call(Vector3(18.25 + i * 0.5, t + alto / 2, 0.11)), Vector3(0.5, alto, 0.22), 0.75)
		for i in 9: var s := r.randf_range(0.10, 0.24); _blocco(g.call(Vector3(21.5 + r.randf_range(-0.45, 0.6), t + s * 0.3, 2.8 + r.randf_range(-0.35, 0.45))), Vector3(s * 1.4, s * 0.8, s), 0.75, r.randf() * PI)
		# il ponte: spalle, arco, soletta e parapetti rotti
		for x in [11.06, 12.94]: _blocco(g.call(Vector3(x, 0.56, 8)), Vector3(0.20, 1.12, 1.94), 0.75)
		if lato == 1: continue
		_blocco(Vector3(12, 1.13, 8), Vector3(2.06, 0.14, 1.90), 0.5)
		for i in 8: var a := (i + 0.5) / 8.0; _blocco(Vector3(11 + a * 2, 1.06 - 0.42 * pow(absf(a - 0.5) * 2, 2.2) / 2, 8), Vector3(0.26, 0.42 * pow(absf(a - 0.5) * 2, 2.2) + 0.04, 1.80), 0.75)
	for q in [[10.75, 7.0, 0.55, 0.42], [11.35, 7.0, 0.62, 0.40], [11.85, 7.0, 0.34, 0.24], [12.95, 7.0, 0.70, 0.40], [13.25, 9.0, 0.55, 0.42], [12.65, 9.0, 0.62, 0.40], [12.15, 9.0, 0.34, 0.24], [11.05, 9.0, 0.70, 0.40]]: _blocco(Vector3(q[0], 1.20 + q[3] / 2, q[1] + (0.07 if q[1] < 8 else -0.07)), Vector3(q[2], q[3], 0.14), 0.5)
	_nodo()


## Un muro del bunker (cemento, dritto) o del rudere (pietra, mangiato in cima). Con la fessura si vede dall'altra parte.
func _muro(a: Vector2i, b: Vector2i, aperto: bool, r: RandomNumberGenerator) -> void:
	var p := (at(a) + at(b)) / 2; p.y = minf(at(a).y, at(b).y); var bunker := BUNKER.has_point(a) or BUNKER.has_point(b) or BUNKER.has_point(_specchio(a)) or BUNKER.has_point(_specchio(b)); p.y = CIMA * M if bunker else TERRA * M
	rivestimenti[a + b + Vector2i.ONE] = "cemento" if bunker else "sassi"
	var lungo := Vector3(0, 0, 1) if a.y == b.y else Vector3(1, 0, 0); var spesso := Vector3.ONE - Vector3.UP - lungo
	if bunker:
		if not aperto: _blocco(p + Vector3(0, WALL_H / 2, 0), lungo + spesso * LARGO + Vector3(0, WALL_H, 0), 0.5); return
		_blocco(p + Vector3(0, 0.23, 0), lungo + spesso * LARGO + Vector3(0, 0.46, 0), 0.5); _blocco(p + Vector3(0, 0.79, 0), lungo + spesso * LARGO + Vector3(0, 0.26, 0), 0.5)
		for s in [-1, 1]: _blocco(p + lungo * 0.44 * s + Vector3(0, 0.56, 0), lungo * 0.12 + spesso * LARGO + Vector3(0, 0.22, 0), 0.5)
		return
	if aperto:
		_blocco(p + Vector3(0, 0.20, 0), lungo + spesso * LARGO + Vector3(0, 0.40, 0), 0.75); for s in [-1, 1]: _blocco(p + lungo * 0.39 * s + Vector3(0, 0.62, 0), lungo * 0.22 + spesso * LARGO + Vector3(0, 0.46, 0), 0.75)
		_blocco(p + Vector3(0, 0.88, 0), lungo * 0.92 + spesso * 0.24 + Vector3(0, 0.08, 0), 1.0); return
	for i in 4: var h := r.randf_range(0.86, 1.18); _blocco(p + lungo * (-0.375 + 0.25 * i) + Vector3(0, h / 2, 0), lungo * 0.25 + spesso * LARGO + Vector3(0, h, 0), 0.75)


const LANTERNE := [Vector3(8.15, 3.12, 0.44), Vector3(8.74, 1.00, 6.25), Vector3(5.25, 1.00, 11.20), Vector3(18.75, 2.02, 0.40)]   # di qua; dall'altra parte uguali

## Mattina d'inverno, cielo coperto: luce fredda e larga, e le lampade a olio calde dentro bunker, trincee e rudere.
func _lights() -> void:
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.018, 0.021, 0.027)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.58, 0.69, 0.92); e.ambient_light_energy = 0.42
	e.tonemap_mode = Environment.TONE_MAPPER_ACES; e.tonemap_exposure = 1.0; e.glow_enabled = true; e.glow_intensity = 0.4; e.glow_bloom = 0.03; e.glow_hdr_threshold = 1.15
	var we := WorldEnvironment.new(); we.environment = e; add_child(we)
	var s := DirectionalLight3D.new(); s.rotation_degrees = Vector3(-36, -48, 0); s.light_color = Color(1.0, 0.90, 0.78); s.light_energy = 0.92; s.light_specular = 0.3; s.shadow_enabled = true; s.directional_shadow_max_distance = 60; s.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL; s.shadow_blur = 1.6; add_child(s)
	for p in LANTERNE: for lato in 2: _omni(p if lato == 0 else Vector3(dimensione.x - p.x, p.y, dimensione.y - p.z), Color(1.0, 0.62, 0.28), 1.15, 3.1)
