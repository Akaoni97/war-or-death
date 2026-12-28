class_name MappaCostruita
extends Mappa
## Gli attrezzi per una mappa costruita pezzo per pezzo, a piani: terreno mosso, muri per riga e per colonna, blocchi, travi, sacchi, scale, e la vista calcolata un po' per quadro.
## Chi la estende da la pianta (_layout), cosa c'e per terra (_zona, _altezza), le costruzioni (_costruzioni) e le luci. Oggi: MappaAvamposto e MappaPresidio.

const TERRA := 2
var finestre := []       # tutti i bordi con la finestra: [casella, casella]
var vetrate: FinestreVista
var muri := []           # [casella, casella, stile, come]: per la grafica


func _shader() -> Shader: return load("res://mappe/avamposto.gdshader")
func _zona(_c: Vector2i) -> int: return 0
func _altezza(p: Vector2) -> float: return board.quota(Vector2i(p)) * M
func _costruzioni() -> void: pass
func _altri_oggetti(_m: Material) -> void: pass


# --- i muri

const SEGNI := {"#": "muro", "P": "porta", "F": "feritoia", "V": "finestra", "S": "su", "O": "feritoia su", "R": "rotto"}

func _riga(y: int, x0: int, come: String, stile: String) -> void:   # tra la riga y e la y+1, da x0 in la. Il punto: niente
	for i in come.length(): if come[i] != ".": _bordo(Vector2i(x0 + i, y), Vector2i(x0 + i, y + 1), SEGNI[come[i]], stile)


func _colonna(x: int, y0: int, come: String, stile: String) -> void:   # tra la colonna x e la x+1, da y0 in giu
	for i in come.length(): if come[i] != ".": _bordo(Vector2i(x, y0 + i), Vector2i(x + 1, y0 + i), SEGNI[come[i]], stile)


## porta: niente muro. finestra: muro per i passi, vetro per vista e colpi. "su": il muro poggia sul piano alto. rotto: parete crollata, resta il dislivello.
func _bordo(a: Vector2i, b: Vector2i, come: String, stile: String) -> void:
	muri.append([a, b, stile, come])
	match come:
		"porta": doors.append([a, b])
		"finestra": finestre.append([a, b]); board.add_finestra(a, b)
		"muro", "su": board.add_wall(a, b); walls.append([a, b])
		"feritoia", "feritoia su": board.add_feritoia(a, b); fessure.append([a, b, Vector2(0.40, 0.74)])
	if come in ["su", "feritoia su"]: board.muri_su[board._edge(a, b)] = true


## Mette gli oggetti: [modello, caselle, rotazione].
func _posa(l: Array) -> Array:
	var out := []
	for p in l:
		var centro := Vector3.ZERO; var o := {celle = p[1], nome = p[0], colpi = 0}
		for q: Vector2i in p[1]:
			board.add_crate(q, p[0]); centro += Vector3(q.x + 0.5, board.quota(q) * Quota.MEZZO, q.y + 0.5)
			if Ripari.PEZZO.has(p[0]): board.rompibili[q] = o
		out.append([p[0], centro / p[1].size(), p[2], p[1]])
	return out


# --- vista

const M := Quota.MEZZO
const G := TERRA * M              # il piano terra
const FITTO := 8                  # punti del terreno per casella
enum T {TERRENO, TAGLIO, PALI, LAMIERA, INTONACO, MATTONI, ASSI, FERRO, SACCO, PALIZZATA, ROSSO, GRIGIO}   # COLOR.r * 16 (avamposto.gdshader)
var _pezzi := {}                  # quadro da 7x5 caselle -> [punti, normali, colori, indici]: ogni oggetto prende al massimo 8 luci
var _rumore := FastNoiseLite.new()
var _tinta := 0                   # COLOR.b * 16 dei prossimi pezzi: la vernice (presidio.gdshader)


func _arch(w: bool) -> ShaderMaterial:
	var m := super(w); m.shader = _shader()
	m.set_shader_parameter("grana", _grana()); m.set_shader_parameter("piede", _piede()); return m


## I numeri a caso del materiale, gia pronti: leggerli costa molto meno che rifarli per ogni punto dello schermo.
func _grana() -> ImageTexture:
	var r := RandomNumberGenerator.new(); r.seed = 41; var d := PackedByteArray(); d.resize(256 * 256)
	for i in d.size(): d[i] = r.randi() % 256
	return ImageTexture.create_from_image(Image.create_from_data(256, 256, false, Image.FORMAT_R8, d))


## Lo sporco e l'ombra al piede di muri, staccionate e costruzioni: staccano dal terreno. 1 lontano, 0 contro il muro.
const PIEDE := 8
func _piede() -> ImageTexture:
	var g := dimensione * PIEDE; var d := PackedByteArray(); d.resize(g.x * g.y); d.fill(255)
	for w in muri:
		if w[3] == "porta" or w[2] == "cancello": continue
		var a := (Vector2(w[0]) + Vector2(w[1])) / 2.0 + Vector2(0.5, 0.5); var l := Vector2(0.5, 0) if w[0].x == w[1].x else Vector2(0, 0.5)
		for y in range(maxi(int((a.y - 1.0) * PIEDE), 0), mini(int((a.y + 1.0) * PIEDE), g.y)): for x in range(maxi(int((a.x - 1.0) * PIEDE), 0), mini(int((a.x + 1.0) * PIEDE), g.x)):
			var q := Vector2(x + 0.5, y + 0.5) / PIEDE; var v := clampf((q.distance_to(Geometry2D.get_closest_point_to_segment(q, a - l, a + l)) - 0.06) / 0.42, 0, 1)
			d[y * g.x + x] = mini(d[y * g.x + x], int(v * 255))
	return ImageTexture.create_from_image(Image.create_from_data(g.x, g.y, false, Image.FORMAT_R8, d))


func build_view() -> void:
	_fog_now.resize(dimensione.x * dimensione.y); _fog_goal.resize(dimensione.x * dimensione.y)
	fog_tex = ImageTexture.create_from_image(_fog_image()); cell_tex = ImageTexture.create_from_image(_cell_image({}))
	floor_mat = _arch(false); wall_mat = floor_mat
	_terreno(); _costruzioni(); _build_base()
	var m := make_material(BLUE)
	for p in _props():
		var n := put(p[0], p[1], p[2], m)
		if p[0] == "p_barile_m": barili_vista[Vector2i(floori(p[1].x), floori(p[1].z))] = n
	_altri_oggetti(m)
	vetrate = FinestreVista.new(); add_child(vetrate); vetrate.prepara(self)
	_lights()


## Di giorno si vede tutta la mappa, per scegliere dove costruire (Nicholas, 26/12/2026). Lo accende AmbienteAvamposto con la luce.
var scoperta := false:
	set(v):
		if scoperta and not v: _guarda_tutto()
		scoperta = v; _scopri()
var _squadra := PackedFloat32Array()      # quello che vede la squadra, per quando torna la notte

## La vista a quote costa cara (20 ms in un colpo, uno scatto a ogni passo): qui si calcola un pezzetto per quadro, e la nebbia intanto sfuma.
## Di giorno non serve: si tiene da parte la domanda e si risponde quando viene notte.
const VISTA_US := 2000            # quanto tempo per quadro
var _domanda: Array = []          # l'ultima chiesta: [chi, versi, occhi]
var _conto: Array = []            # quella che si sta calcolando
var _trovate := PackedFloat32Array()
var _punto := 0


func set_seen(viewers: Array[Vector2i], instant := false, versi: Array[Vector2i] = [], occhi: Array[Callable] = []) -> void:
	_domanda = [viewers.duplicate(), versi.duplicate(), occhi.duplicate()]
	if scoperta and not instant: return
	if instant: _conto = []; _guarda_tutto(); _fog_now = _fog_goal.duplicate(); fog_tex.update(_fog_image())


func _guarda_tutto() -> void:
	while not (_domanda.is_empty() and _conto.is_empty()): _guarda_un_po(1 << 30)


func _guarda_un_po(tempo: int) -> void:
	if _conto.is_empty():
		if _domanda.is_empty(): return
		_conto = _domanda; _domanda = []; _punto = 0; _trovate.resize(dimensione.x * dimensione.y); _trovate.fill(0.0)
	var fine := Time.get_ticks_usec() + tempo; var chi: Array = _conto[0]; var versi: Array = _conto[1]; var occhi: Array = _conto[2]
	while _punto < _trovate.size():
		var c := Vector2i(_punto % dimensione.x, _punto / dimensione.x); var ok := false
		for i in chi.size():
			var v: Vector2i = chi[i]
			if (versi.is_empty() or Vista.guarda(v, versi[i], c)) and board.si_distingue(v, c) and board.has_line_of_sight(v, c): ok = true; break
		for o: Callable in occhi: ok = ok or o.call(c)
		_trovate[_punto] = 1.0 if ok else 0.0; _punto += 1
		if Time.get_ticks_usec() > fine: return
	_conto = []; _squadra = _trovate.duplicate(); _scopri()


func _process(dt: float) -> void:
	if not scoperta: _guarda_un_po(VISTA_US)
	super(dt)


func _scopri() -> void:
	if scoperta: _fog_goal.fill(1.0)
	elif _squadra.size() == _fog_goal.size(): _fog_goal = _squadra.duplicate()


# --- terreno e pezzi

func _terreno() -> void:
	_rumore.seed = 9; _rumore.frequency = 0.1; _rumore.fractal_octaves = 3
	var nx := dimensione.x * FITTO + 1; var ny := dimensione.y * FITTO + 1; var h := PackedFloat32Array(); h.resize(nx * ny)
	for y in ny: for x in nx: h[y * nx + x] = _altezza(Vector2(x + 0.02, y + 0.02) / FITTO)
	var passo := lastra * FITTO
	for by in dimensione.y / lastra: for bx in dimensione.x / lastra:
		var v := PackedVector3Array(); var n := PackedVector3Array(); var k := PackedColorArray(); var t := PackedInt32Array()
		for y in range(by * passo, (by + 1) * passo + 1): for x in range(bx * passo, (bx + 1) * passo + 1):
			v.append(Vector3(float(x) / FITTO, h[y * nx + x], float(y) / FITTO)); k.append(Color(0, 0, 0))
			n.append(Vector3(h[y * nx + maxi(x - 1, 0)] - h[y * nx + mini(x + 1, nx - 1)], 2.0 / FITTO, h[maxi(y - 1, 0) * nx + x] - h[mini(y + 1, ny - 1) * nx + x]).normalized())
		for y in passo: for x in passo:
			var i := y * (passo + 1) + x; var j := i + passo + 1
			if absf(v[i].y - v[j + 1].y) < absf(v[i + 1].y - v[j].y): t.append_array([i, i + 1, j + 1, i, j + 1, j])
			else: t.append_array([i, i + 1, j, i + 1, j + 1, j])
		_nodo([v, n, k, t]).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_taglio()


## Il taglio del diorama.
func _taglio() -> void:
	var l := Vector3(dimensione.x, 0, dimensione.y); var alto := G - 0.03
	for q in [[Vector3(l.x / 2, alto / 2, 0.02), Vector3(l.x, alto, 0.05)], [Vector3(l.x / 2, alto / 2, l.z - 0.02), Vector3(l.x, alto, 0.05)], [Vector3(0.02, alto / 2, l.z / 2), Vector3(0.05, alto, l.z)], [Vector3(l.x - 0.02, alto / 2, l.z / 2), Vector3(0.05, alto, l.z)]]: _blocco(q[0], q[1], T.TAGLIO)


func _nodo(q: Array) -> MeshInstance3D:
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = q[0]; a[Mesh.ARRAY_NORMAL] = q[1]; a[Mesh.ARRAY_COLOR] = q[2]; a[Mesh.ARRAY_INDEX] = q[3]
	var am := ArrayMesh.new(); am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); var mi := MeshInstance3D.new(); mi.mesh = am; mi.material_override = floor_mat; add_child(mi); return mi


func _quadro(p: Vector3) -> Array:
	var k := Vector2i(clampi(int(p.x / 7), 0, 3), clampi(int(p.z / 5), 0, 3))
	if not _pezzi.has(k): _pezzi[k] = [PackedVector3Array(), PackedVector3Array(), PackedColorArray(), PackedInt32Array()]
	return _pezzi[k]


## caso: una tinta diversa per ogni pezzo.
func _blocco(centro: Vector3, g: Vector3, tipo: int, b := Basis.IDENTITY) -> void:
	var q := _quadro(centro); var col := Color(tipo / 16.0, fposmod(centro.x * 7.31 + centro.z * 3.17 + centro.y * 5.7, 1.0), _tinta / 16.0)
	for n: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.BACK, Vector3.FORWARD, Vector3.DOWN]:
		var x := Vector3.RIGHT if absf(n.y) > 0.5 else Vector3.UP.cross(n); var y := n.cross(x); var k: int = q[0].size()
		for a in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]: q[0].append(centro + b * ((n + x * a.x + y * a.y) * g / 2)); q[1].append(b * n); q[2].append(col)
		q[3].append_array([k, k + 2, k + 1, k, k + 3, k + 2])


## Una trave da un punto all'altro.
func _trave(a: Vector3, z: Vector3, s: float, tipo: int = T.PALI) -> void:
	var d := (z - a).normalized(); var su := Vector3.UP if absf(d.y) < 0.95 else Vector3.RIGHT; var x := su.cross(d).normalized()
	_blocco((a + z) / 2, Vector3(s, s, a.distance_to(z)), tipo, Basis(x, d.cross(x), d))


## Un tondo pieno: ruote, pali, cisterne. asse: dove punta.
func _tondo(centro: Vector3, raggio: float, lungo: float, asse: Vector3, tipo: int, lati := 12) -> void:
	var q := _quadro(centro); var su := Vector3.UP if absf(asse.y) < 0.9 else Vector3.RIGHT; var x := su.cross(asse).normalized(); var y := asse.cross(x); var col := Color(tipo / 16.0, fposmod(centro.x * 7.31 + centro.z * 3.17, 1.0), _tinta / 16.0)
	for i in lati:
		var a := TAU * i / lati; var b := TAU * (i + 1) / lati; var da := x * cos(a) + y * sin(a); var db := x * cos(b) + y * sin(b); var k: int = q[0].size(); var m := asse * lungo / 2
		for v in [[da, -m, da], [db, -m, db], [db, m, db], [da, m, da]]: q[0].append(centro + v[0] * raggio + v[1]); q[1].append(v[2]); q[2].append(col)
		q[3].append_array([k, k + 2, k + 1, k, k + 3, k + 2])
		for f in [-1, 1]:
			var c: int = q[0].size(); for v: Vector3 in [Vector3.ZERO, da * raggio, db * raggio]: q[0].append(centro + m * f + v); q[1].append(asse * f); q[2].append(col)
			q[3].append_array([c, c + 2, c + 1] if f == 1 else [c, c + 1, c + 2])


## Un sacco di sabbia: un cuscino tondo, lungo da una parte.
func _sacco(p: Vector3, giro: float, s := 1.0) -> void:
	var q := _quadro(p); var b := Basis(Vector3.UP, giro); var k: int = q[0].size(); var col := Color(T.SACCO / 16.0, fposmod(p.x * 7.3 + p.z * 3.1, 1.0), 0)
	for i in 6: for j in 9:
		var f := PI * i / 5.0; var t := TAU * j / 8.0; var n := Vector3(sin(f) * cos(t), cos(f), sin(f) * sin(t)); var u := Vector3(signf(n.x) * pow(absf(n.x), 0.6), n.y, signf(n.z) * pow(absf(n.z), 0.6))
		q[0].append(p + b * (u * Vector3(0.185, 0.065, 0.105) * s)); q[1].append(b * n); q[2].append(col)
	for i in 5: for j in 8: var a := k + i * 9 + j; q[3].append_array([a, a + 10, a + 1, a, a + 9, a + 10])


## La porta va avanti nella casella accanto? Allora li non c'e lo stipite.
func _porta_accanto(w: Array, _c: Vector2i, k: int) -> bool:
	var d := Vector2i(0, k) if w[0].y == w[1].y else Vector2i(k, 0); return [w[0] + d, w[1] + d] in doors


func _parapetto(p: Vector3, l: Vector3, pieno: bool) -> void:
	var s := Vector3(1, 0, 1) - l
	for k in [-1, 1]: _blocco(p + l * 0.46 * k + Vector3(0, 0.22, 0), Vector3(0.07, 0.44, 0.07), T.PALI)
	for y in ([0.10, 0.24, 0.38] if pieno else [0.40]): _blocco(p + Vector3(0, y, 0), l + s * 0.04 + Vector3(0, 0.12 if pieno else 0.06, 0), T.GRIGIO)


## Il cornicione di un piano alto dove sotto si cade: basso, ci si spara sopra.
func _bordi(area: Rect2i, y: float, disegna: Callable) -> void:
	for cx in range(area.position.x, area.end.x): for cy in range(area.position.y, area.end.y): for d in Board.DIRS:
		var c := Vector2i(cx, cy)
		if roundi(y / M) == board.quota(c) and board._salti.has(board._edge(c, c + d)) or (roundi(y / M) == board.quota(c) and not board.in_bounds(c + d)): var n := Vector3(d.x, 0, d.y); disegna.call(Vector3(cx + 0.5, y, cy + 0.5) + n * 0.45, Vector3(absf(n.z), 0, absf(n.x)), n)


## Da che parte sale una scala.
func sale(c: Vector2i) -> Vector2i:
	for d in Board.DIRS: if board.quota(c + d) == board.quota(c) + 1 and board.quota(c - d) == board.quota(c) - 1: return d
	return Vector2i.ZERO


func _scala(c: Vector2i) -> void:
	var d := sale(c); var su := Vector3(d.x, 0, d.y); var lato := su.cross(Vector3.UP).abs(); var o := Vector3(c.x + 0.5, (board.quota(c) - 1) * M, c.y + 0.5) - su * 0.5
	var pezzi := [[-0.27, 0.2], [-0.12, 0.4], [0.03, 0.6], [0.18, 1.0], [0.72, 1.33], [0.82, 1.66], [0.92, 2.0]]   # come nella Favela: in mezzo il pianerottolo dove si sta
	for i in pezzi.size():
		var a: float = pezzi[i][0]; var z: float = pezzi[i + 1][0] if i + 1 < pezzi.size() else 1.0; var h: float = pezzi[i][1] * M
		_blocco(o + su * (a + z) / 2 + Vector3(0, h - 0.03, 0), su.abs() * (z - a + 0.03) + lato * 0.94 + Vector3(0, 0.06, 0), T.ASSI); _blocco(o + su * (a + z) / 2 + Vector3(0, h / 2 - 0.03, 0), su.abs() * (z - a) + lato * 0.86 + Vector3(0, h - 0.06, 0), T.PALI)


## r zona, g evidenziata, a quota (mezzi piani x 40).
func _cell_image(marks: Dictionary) -> Image:
	var img := Image.create(dimensione.x, dimensione.y, false, Image.FORMAT_RGBA8)
	for y in dimensione.y: for x in dimensione.x: var c := Vector2i(x, y); img.set_pixel(x, y, Color8(_zona(c), marks.get(c, 0), 0, board.quota(c) * 40))
	return img
