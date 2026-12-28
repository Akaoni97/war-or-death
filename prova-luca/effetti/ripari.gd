class_name Ripari
extends RefCounted
## Come sono fatti i ripari quando si rompono: lo stesso modello, smontato nei suoi pezzi e rimontato rotto (stadio 1 e 2) o crollato a terra (3).
## Solo forme: quando succede lo decide BattagliaTattica, chi lo mostra e Danni.

const PEZZO := {p_cassa_m = "asse", p_pallet_m = "sacco", p_scrivania_m = "asse", p_server_m = "piastra", p_scaffale_m = "scatola", p_scaffale_corto_m = "scatola", p_faro_m = "piastra", p_lampione_m = "piastra", p_frutta_m = "asse",
	p_cubicolo_m = "asse", p_ribaltata_m = "asse", p_bancone_m = "asse", p_banconeA_m = "asse", p_tavolo_m = "asse", p_libreria_m = "asse", p_divano_m = "asse", p_vaso_m = "scheggia", p_schedario_m = "piastra", p_fotocopiatrice_m = "piastra", p_distributore_m = "piastra", p_scatoloni_m = "scatola",
	p_bancarella_m = "asse", p_serbatoio_m = "piastra", p_mattoni_m = "asse", p_frigo_rotto_m = "piastra", p_lavatrice_m = "piastra", p_moto_m = "piastra", p_munizioni_m = "asse", p_carretto_m = "asse", p_tavola_m = "asse", p_officina_m = "asse", p_letto_legno_m = "asse", p_cassapanca_m = "asse", p_fieno_m = "sacco",
	p_letto_m = "piastra", p_letto_giu_m = "piastra", p_barella_m = "piastra", p_operatorio_m = "piastra", p_armadio_m = "scheggia", p_monitor_m = "piastra", p_farmaci_m = "scatola", p_banco_farmacia_m = "asse", p_accettazione_m = "asse", p_sedie_m = "piastra",
	p_corsiaA_m = "scatola", p_corsiaB_m = "scatola", p_corsiaC_m = "scatola"}   # cosa vola via
## I mobili degli uffici cedono tutti allo stesso modo. Per ognuno: altezza, quanto pende al secondo stadio, da che parte.
const UFFICIO := {p_cubicolo_m = [0.78, 0.10, Vector3.RIGHT], p_ribaltata_m = [0.62, 0.22, Vector3.LEFT], p_bancone_m = [0.69, 0.10, Vector3.BACK], p_banconeA_m = [0.69, 0.08, Vector3.BACK], p_tavolo_m = [0.48, 0.20, Vector3.BACK], p_libreria_m = [1.20, 0.13, Vector3.BACK],
	p_divano_m = [0.55, 0.10, Vector3.BACK], p_vaso_m = [0.90, 0.05, Vector3.RIGHT], p_schedario_m = [1.18, 0.10, Vector3.BACK], p_fotocopiatrice_m = [0.72, 0.13, Vector3.BACK], p_distributore_m = [1.22, 0.12, Vector3.BACK], p_scatoloni_m = [0.80, 0.0, Vector3.BACK],
	p_bancarella_m = [1.18, 0.10, Vector3.BACK], p_serbatoio_m = [0.89, 0.12, Vector3.RIGHT], p_mattoni_m = [0.78, 0.0, Vector3.BACK], p_frigo_rotto_m = [1.20, 0.14, Vector3.LEFT], p_lavatrice_m = [1.19, 0.14, Vector3.BACK], p_moto_m = [0.80, 0.35, Vector3.RIGHT],
	p_munizioni_m = [0.64, 0.12, Vector3.BACK], p_tavola_m = [0.56, 0.18, Vector3.BACK], p_officina_m = [0.70, 0.12, Vector3.BACK], p_letto_legno_m = [0.55, 0.12, Vector3.RIGHT], p_cassapanca_m = [0.76, 0.12, Vector3.BACK], p_fieno_m = [0.67, 0.16, Vector3.RIGHT], p_carretto_m = [0.80, 0.14, Vector3.BACK],
	p_letto_m = [0.62, 0.11, Vector3.BACK], p_letto_giu_m = [0.92, 0.16, Vector3.RIGHT], p_barella_m = [0.60, 0.16, Vector3.BACK], p_operatorio_m = [0.62, 0.12, Vector3.RIGHT], p_armadio_m = [1.17, 0.12, Vector3.BACK], p_monitor_m = [1.05, 0.13, Vector3.RIGHT],
	p_farmaci_m = [1.20, 0.12, Vector3.BACK], p_banco_farmacia_m = [0.70, 0.10, Vector3.RIGHT], p_accettazione_m = [0.70, 0.10, Vector3.BACK], p_sedie_m = [0.58, 0.14, Vector3.RIGHT],
	p_corsiaA_m = [1.16, 0.05, Vector3.RIGHT], p_corsiaB_m = [1.16, 0.05, Vector3.RIGHT], p_corsiaC_m = [1.16, 0.05, Vector3.RIGHT]}
const NASTRO := Color(0.6, 0.5, 0.34)       # le fascette dei cartoni: seguono la scatola, non volano da sole

static var _smontati := {}    # modello -> {box: Array[AABB], colore: Array[Color], di: vertice -> pezzo, dati}
static var _montati := {}     # [modello, stadio] -> ArrayMesh


## I pezzi staccati di un modello: gruppi di triangoli che non si toccano.
static func smonta(m: Mesh) -> Dictionary:
	if _smontati.has(m.resource_path): return _smontati[m.resource_path]
	var a := m.surface_get_arrays(0); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]; var col: PackedColorArray = a[Mesh.ARRAY_COLOR]
	var visti := {}; var capo := PackedInt32Array(); var di := PackedInt32Array(); di.resize(v.size())
	for i in v.size():
		var k := Vector3i((v[i] * 2000.0).round())
		if not visti.has(k): visti[k] = capo.size(); capo.append(capo.size())
		di[i] = visti[k]
	for i in range(0, ix.size(), 3):
		var r := di[ix[i]]
		while capo[r] != r: r = capo[r]
		for j in [1, 2]:
			var q := di[ix[i + j]]
			while capo[q] != q: var su := capo[q]; capo[q] = r; q = su
			capo[q] = r
	var nomi := {}; var box: Array[AABB] = []; var colore: Array[Color] = []; var luce: Array[bool] = []; var uv2: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2]
	for i in v.size():
		var r := di[i]
		while capo[r] != r: r = capo[r]
		if not nomi.has(r): nomi[r] = box.size(); box.append(AABB(v[i], Vector3.ZERO)); colore.append(col[i]); luce.append(roundi(uv2[i].x) == 5)
		di[i] = nomi[r]; box[di[i]] = box[di[i]].expand(v[i])
	_smontati[m.resource_path] = {box = box, colore = colore, luce = luce, di = di, dati = a}; return _smontati[m.resource_path]


## Dove va ogni pezzo a quello stadio. null = non c'e piu.
static func posti(nome: String, m: Mesh, stadio: int) -> Array:
	var s := smonta(m); var r := RandomNumberGenerator.new(); r.seed = hash(nome); var out := []
	for i in s.box.size():
		if UFFICIO.has(nome): out.append(null if s.luce[i] and stadio >= 2 else _posto_ufficio(nome, s.box[i], s.box[i].get_center(), stadio, i, r))   # schermi e vetrine: al secondo colpo si spengono
		else: out.append(_posto(nome, s.box[i], s.box[i].get_center(), stadio, i, r))
	return out


static func mesh(nome: String, m: Mesh, stadio: int) -> Mesh:
	if stadio == 0: return m
	var k := [m.resource_path, stadio]
	if _montati.has(k): return _montati[k]
	var s := smonta(m); var dove := posti(nome, m, stadio); var a: Array = s.dati.duplicate(); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX].duplicate(); var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL].duplicate(); var ix := PackedInt32Array(); var col: PackedColorArray = a[Mesh.ARRAY_COLOR].duplicate(); var di: PackedInt32Array = s.di
	var giri := dove.map(func(t: Variant) -> Variant: return null if t == null else (t as Transform3D).basis.inverse().transposed())
	for i in v.size():
		var t: Variant = dove[di[i]]
		if t == null: v[i] = Vector3.ZERO
		else: v[i] = t * v[i]; n[i] = (giri[di[i]] * n[i]).normalized(); col[i].a = maxf(col[i].a, 0.72)   # quello che era coperto ora prende luce
	for i in range(0, a[Mesh.ARRAY_INDEX].size(), 3): if dove[di[a[Mesh.ARRAY_INDEX][i]]] != null: for j in 3: ix.append(a[Mesh.ARRAY_INDEX][i + j])
	if nome == "p_cassa_m" and stadio < 3: _svuota(a, v, n, col, ix, s, stadio)
	if stadio < 3 and nome in ["p_scrivania_m", "p_scaffale_m", "p_scaffale_corto_m"]:
		_cedimento(nome, stadio, a, v, n, col, ix, s)
	a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = n; a[Mesh.ARRAY_COLOR] = col; a[Mesh.ARRAY_INDEX] = ix; a[Mesh.ARRAY_TANGENT] = null
	var nuova := ArrayMesh.new(); nuova.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); _montati[k] = nuova; return nuova


## I pezzi che si staccano passando da uno stadio all'altro: [scatola, colore].
static func persi(nome: String, m: Mesh, da: int, a: int) -> Array:
	var s := smonta(m); var prima := posti(nome, m, da); var dopo := posti(nome, m, a); var out := []
	for i in s.box.size():
		var b: AABB = s.box[i]
		if prima[i] == null or dopo[i] != null or b.size.length() < 0.2 or b.size[b.size.max_axis_index()] > 0.7 or s.colore[i].is_equal_approx(NASTRO): continue
		if nome == "p_vaso_m" and b.position.y > 0.4: continue   # le foglie non sono schegge
		if nome == "p_frutta_m" and b.size.y < 0.2: continue   # la frutta e un mucchio solo: volerebbe via come un blocco
		out.append([prima[i] * b, s.colore[i]])
	return out


# --- la cassa vuota

## Quattro pareti di assi vere, sottili, con dentro il vuoto. Il lato colpito e +Z: Danni gira la cassa. Ogni fila: i pezzi rimasti, da -1 a 1.
const PARETE := [[[[-1, 1]], [[-1, 1]], [[-1, 0.15]], [[-1, -0.42], [0.55, 1]], [[-1, -0.62], [0.30, 1]]], [[[-1, 1]], [[-1, -0.1], [0.72, 1]], [[-1, -0.66]], [[-1, -0.78], [0.66, 1]], [[0.80, 1]]]]
const FIANCO := [[[-1, 1]], [[-1, 1]], [[-1, 0.35]], [[-1, -0.1]], [[-1, -0.45], [0.7, 1]]]

static func _svuota(a: Array, v: PackedVector3Array, n: PackedVector3Array, col: PackedColorArray, ix: PackedInt32Array, s: Dictionary, stadio: int) -> void:
	var r := RandomNumberGenerator.new(); r.seed = 5; var file := []   # colori delle file originali, dal basso
	for i in s.box.size(): if s.box[i].size.x > 0.7 and s.box[i].size.z > 0.7 and s.box[i].size.y < 0.2: file.append([s.box[i].position.y, s.colore[i]])
	file.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
	# il traverso del lato colpito si spezza: ne resta un moncone
	var resto := PackedInt32Array()
	for i in range(0, ix.size(), 3):
		var m := (v[ix[i]] + v[ix[i + 1]] + v[ix[i + 2]]) / 3
		if s.box[s.di[ix[i]]].size.y < 0.79 or m.z < 0.36 or absf(m.x) > 0.31 or m.y < 0.06 or m.y > 0.76: for j in 3: resto.append(ix[i + j])
	ix.clear(); ix.append_array(resto)
	var t := [v, n, col, ix, a[Mesh.ARRAY_TEX_UV].duplicate(), a[Mesh.ARRAY_TEX_UV2].duplicate(), r]
	for lato in 4:
		var fuori := Vector3(0, 0, 1).rotated(Vector3.UP, PI / 2 * lato).round(); var lungo := Vector3.UP.cross(fuori); var mezza := 0.396 if lato % 2 == 0 else 0.374
		for f in 5:
			var pezzi: Array = PARETE[stadio - 1][f] if lato == 0 else (FIANCO[f] if lato == 1 and stadio == 2 else [[-1, 1]])
			for p in pezzi: _tavola(t, fuori * 0.3865 + Vector3(0, file[f][0] + 0.075, 0), lungo, Vector3.UP, p[0] * mezza, p[1] * mezza, 0.146, 0.018, file[f][1], p[0] > -0.99, p[1] < 0.99)
	_tavola(t, Vector3(0, 0.03, 0), Vector3.RIGHT, Vector3.FORWARD, -0.375, 0.375, 0.75, 0.02, file[0][1], false, false)
	var su := Vector3(0.62, 0.62, 0).normalized(); _tavola(t, Vector3(-0.33, 0.09, 0.407), su, Vector3(0, 0, 1).cross(su), 0.0, 0.34 if stadio == 1 else 0.2, 0.085, 0.024, file[1][1], false, true)
	for x in ([0.0] if stadio == 1 else [-0.16, 0.0, 0.16]): _tavola(t, Vector3(x, 0.80, 0), Vector3.FORWARD, Vector3.RIGHT, {-0.16: 0.12, 0.0: 0.22, 0.16: 0.02}[x], 0.40, 0.146, 0.024, file[2][1], true, false)
	for q in [[Vector3(-0.16, 0.05, -0.12), 0.3, 0.42, Vector3(0.9, 0.35, 0.1)], [Vector3(0.12, 0.05, 0.05), -0.5, 0.36, Vector3(0.6, 0.1, 0.9)], [Vector3(0.05, 0.075, -0.18), 1.1, 0.30, Vector3(1, 0.3, 0.2)]]:   # assi cadute dentro
		var d := Vector3.RIGHT.rotated(Vector3.UP, q[1]); _tavola(t, q[0], d, Vector3.UP.cross(d), -q[2] / 2, q[2] / 2, 0.10, 0.018, file[4][1], true, true)
	a[Mesh.ARRAY_TEX_UV] = t[4]; a[Mesh.ARRAY_TEX_UV2] = t[5]


## Un'asse da u0 a u1 lungo `lungo`; le teste spezzate sono a denti, con il legno vivo solo sulla punta.
static func _tavola(t: Array, c: Vector3, lungo: Vector3, alto: Vector3, u0: float, u1: float, largo: float, spesso: float, colore: Color, rotta0: bool, rotta1: bool) -> void:
	var punta := minf(0.05, (u1 - u0) * 0.3); var a := u0 + (punta if rotta0 else 0.0); var b := u1 - (punta if rotta1 else 0.0); var h := largo / 2
	_lastra(t, c, lungo, alto, PackedVector2Array([Vector2(a, -h), Vector2(b, -h), Vector2(b, h), Vector2(a, h)]), spesso, colore)
	var r: RandomNumberGenerator = t[6]
	for lato in 2:
		if not (rotta1 if lato == 0 else rotta0): continue
		var via := 1.0 if lato == 0 else -1.0; var da := b if lato == 0 else a; var g := PackedVector2Array([Vector2(da, h * via), Vector2(da, -h * via)])
		for i in 7: g.append(Vector2(da + via * (r.randf_range(0.035, 0.085) if i % 2 == 0 else r.randf_range(0.004, 0.025)), lerpf(-h, h, (i + 0.5) / 7.0) * via))
		_lastra(t, c, lungo, alto, g, spesso * 0.96, colore.lightened(0.16))


static func _lastra(t: Array, c: Vector3, lungo: Vector3, alto: Vector3, g: PackedVector2Array, spesso: float, colore: Color) -> void:
	var tri := Geometry2D.triangulate_polygon(g); var norma := lungo.cross(alto)
	for faccia in [1.0, -1.0]:
		var base: int = t[0].size()
		for p in g: _vertice(t, c + lungo * p.x + alto * p.y + norma * spesso / 2 * faccia, norma * faccia, Color(colore, 0.92 if faccia > 0 else 0.6))
		for i in range(0, tri.size(), 3): _tri(t, base + tri[i], base + tri[i + 1], base + tri[i + 2])
	for i in g.size():
		var p := g[i]; var q := g[(i + 1) % g.size()]; var m := (lungo * (q.y - p.y) - alto * (q.x - p.x)).normalized(); var base: int = t[0].size()
		for w in [p, q]: for z in [1.0, -1.0]: _vertice(t, c + lungo * w.x + alto * w.y + norma * spesso / 2 * z, m, Color(colore.darkened(0.25), 0.4))
		_tri(t, base, base + 1, base + 2); _tri(t, base + 2, base + 1, base + 3)


static func _vertice(t: Array, p: Vector3, m: Vector3, c: Color) -> void:
	t[0].append(p); t[1].append(m); t[2].append(c); t[4].append(Vector2(0.85, 0)); t[5].append(Vector2(0, 0.42))


## Il giro giusto lo decide la normale.
static func _tri(t: Array, i: int, j: int, k: int) -> void:
	var gira: bool = (t[0][j] - t[0][i]).cross(t[0][k] - t[0][i]).dot(t[1][i]) > 0.0; t[3].append_array([i, k, j] if gira else [i, j, k])


# --- le forme rotte

## Primo colpo: volano le cose piccole in alto, i cassetti si aprono, qualche pannello si storce. Secondo: il mobile pende e perde pezzi. Terzo: un mucchio basso.
static func _posto_ufficio(nome: String, b: AABB, c: Vector3, stadio: int, i: int, r: RandomNumberGenerator) -> Variant:
	var caso := Vector2(r.randf_range(-1, 1), r.randf_range(-1, 1)); var giro := r.randf_range(-PI, PI); var sorte := r.randf(); var u: Array = UFFICIO[nome]; var g := b.size
	var lungo := g[g.max_axis_index()]; var fine := g[g.min_axis_index()]; var piccolo := lungo < 0.2; var alto: bool = c.y > u[0] * 0.62; var pannello := fine < 0.08 and lungo > 0.3; var foglia := nome == "p_vaso_m" and c.y > 0.45
	if stadio == 3:
		if piccolo and lungo > 0.05 and sorte < 0.45: return _steso(b, caso * 0.38, giro, 0.03)
		if piccolo or foglia and sorte < 0.55: return null
		if nome == "p_scatoloni_m" and g.y > 0.15: return Transform3D(Basis(Vector3.UP, giro * 0.3) * Basis.from_scale(Vector3(1.05, 0.3, 1.05)), Vector3(c.x * 1.1, g.y * 0.15 + 0.01, c.z * 1.1) - Basis(Vector3.UP, giro * 0.3) * Basis.from_scale(Vector3(1.05, 0.3, 1.05)) * c) if c.y < 0.3 else null
		if nome == "p_vaso_m" and c.y < 0.4: return Transform3D(Basis.from_scale(Vector3(1.15, 0.8, 1.15)), Vector3(0, -0.20, 0)) if g.x > 0.5 and g.z > 0.5 and c.y > 0.1 else _steso(b, Vector2(c.x, c.z) * 1.05 + caso * 0.05, giro * 0.15, 0.05)
		return _steso(b, Vector2(c.x, c.z) * 0.5 + caso * 0.16, giro * (0.25 if lungo > 0.7 else 1.0), 0.05 + 0.03 * sorte if pannello else 0.09, 0.95)
	# Gli accessori restano solidali con i supporti. A terra valgono i resti originali.
	if nome == "p_sedie_m" and c.x < 0:
		if c.y > 0.39 and g.y > 0.19:
			var angolo := 0.76 if stadio == 1 else 1.38
			if c.x > -0.35: angolo *= -0.76
			if c.x < -0.65 and stadio == 1: return Transform3D.IDENTITY
			return _gira(Vector3(c.x,0.28,-0.26),Vector3.RIGHT,angolo)
		if c.y > 0.30 and stadio == 2: return null
		return Transform3D.IDENTITY
	# Letto e barella quasi distrutti pendono da un lato, con le gambe di la spezzate: si deve
	# vedere da lontano che coprono meno.
	var cede := _gira(Vector3(-0.36, 0.0, 0), Vector3.BACK, -0.24) if stadio == 2 else Transform3D.IDENTITY
	if nome in ["p_barella_m", "p_letto_m"] and stadio == 2 and c.x > 0.12 and c.y < 0.30: return null
	if nome == "p_barella_m":
		if c.y > 0.61 and c.x > 0.13 and g.y>0.50:
			return cede * _gira(Vector3(0.21,0.42,-0.55),Vector3.RIGHT,0.53 if stadio == 1 else 1.30)
		if c.y > 0.61 and c.x>0.13: return null
		if c.y > 0.50 and c.z < -0.23:
			return cede * _gira(Vector3(0,0.47,-0.28),Vector3.RIGHT,0.26 if stadio == 1 else 0.54)
		if c.y > 0.43 and stadio==2 and g.y<0.035: return null
		return cede
	if nome == "p_letto_m":
		if c.x < -0.52: return Transform3D.IDENTITY   # il comodino accanto resta in piedi
		if c.z < -0.70: return cede * _gira(Vector3(0,0.21,-0.73),Vector3.RIGHT,-0.28 if stadio == 1 else -0.87)
		if c.z > 0.61 and c.y>0.24: return cede * _gira(Vector3(0,0.20,0.63),Vector3.RIGHT,0.14 if stadio == 1 else 0.89)
		if c.y > 0.34 and c.z < -0.23 and c.x> -0.21:
			return cede * _gira(Vector3(0,0.39,-0.27),Vector3.RIGHT,0.14 if stadio==1 else 0.32)
		if c.y>0.42 and stadio == 2 and g.y<0.03: return null
		return cede
	if nome == "p_tavolo_m":
		var lato := _gira(Vector3(-0.22,0.43,0), Vector3.BACK,-0.06 if stadio==1 else -0.44)
		if c.y > 0.48 and c.z > -0.27 and c.z < 0.27 and c.x > 0.1:
			if stadio == 2: return null
			return lato * _gira(Vector3(0.22,0.47,-0.07), Vector3.RIGHT,1.35)
		if c.y > 0.41 and absf(c.z)<0.28 and c.x > -0.39:
			if stadio == 2 and g.y<0.04 and g.x<0.66: return null
			return lato
		if c.z>0.28 and c.y>0.36: return _gira(Vector3(0.18,0.26,0.46),Vector3.RIGHT,0.53 * stadio)
		return Transform3D.IDENTITY
	if nome == "p_libreria_m":
		var base := _gira(Vector3(-0.44,0,0),Vector3.BACK,0.0 if stadio == 1 else 0.105)
		if c.y>1.21 and stadio==2: return null
		if c.y>0.59 and c.y<1.17 and g.y<0.32 and c.z> -0.2:
			var alto_ripiano := c.y>0.88
			var di_lato := 1.0 if alto_ripiano else -1.0
			var quota := 0.91 if alto_ripiano else 0.62
			if g.x<0.22 and (c.x * di_lato>0.09 or stadio==2 and i%3==0): return null
			return base * _gira(Vector3(-di_lato*0.42,quota,0),Vector3.BACK,-di_lato*(0.095 if stadio==1 else 0.255))
		return base
	# Cerniere del mobile sanitario. Sportello e maniglia ruotano sullo stesso perno.
	if nome == "p_armadio_m" and c.z > 0.01 and c.z < 0.26:
		var telaio := Transform3D.IDENTITY if stadio == 1 else _gira(Vector3(-0.38,0,0), Vector3.BACK, 0.18)
		if c.y < 0.42 and c.y > 0.05:
			var lato := signf(c.x)
			var fulcro := Vector3(lato * 0.38, 0.4, 0.02)
			var apertura := _gira(fulcro, Vector3.UP, lato * (0.32 if stadio == 1 else 1.18))
			return telaio * apertura * _gira(fulcro, Vector3.BACK, lato * (0.035 if stadio == 1 else 0.135))
		if c.x > 0.38 and g.y > 0.5:
			return telaio * _gira(Vector3(0.39, 1.10, 0.02), Vector3.RIGHT, 0.11 if stadio == 1 else 0.38)
		if c.x < 0 and c.y > 0.43:
			return telaio * _gira(Vector3(-0.38, 1.1, 0.02), Vector3.UP, -0.24 if stadio == 1 else -0.93)
	var cassetto := nome == "p_schedario_m" and c.z > 0.2 and g.y > 0.2
	if cassetto: return Transform3D(Basis(Vector3.RIGHT, 0.10 * sorte), Vector3(0, -0.02 * sorte, 0.0 if c.z > 0.4 else (0.03 + 0.10 * sorte) * stadio)) if stadio == 1 or sorte > 0.3 else null
	if (piccolo or alto and lungo < 0.45 and fine < 0.12) and c.y > 0.15 and sorte < 0.45 + 0.4 * (stadio - 1): return null
	if nome == "p_libreria_m" and lungo < 0.5 and g.y > 0.12 and c.z > -0.2 and sorte < 0.3 + 0.35 * stadio * (c.y / 1.2): return null
	if nome == "p_cubicolo_m" and c.x < -0.4: return _gira(Vector3(-0.44, 0.04, 0), Vector3.BACK, 0.16 if stadio == 1 else 0.55)   # i pannelli si aprono verso fuori
	if nome == "p_cubicolo_m" and c.z < -0.4 and stadio == 2: return _gira(Vector3(0, 0.04, -0.435), Vector3.RIGHT, -0.40)
	if nome in ["p_bancone_m", "p_banconeA_m"] and c.x < -0.2 and g.y > 0.5 and sorte < 0.3 * stadio: return null   # le doghe saltano
	if nome == "p_divano_m" and lungo < 0.36: return null if stadio == 2 and sorte < 0.4 else _gira(c, Vector3(caso.x, 1, caso.y).normalized(), giro * 0.18, Vector3(0, 0.03, 0.05 * stadio))
	if nome == "p_fotocopiatrice_m" and c.y > 0.66 and g.x > 0.4: return _gira(Vector3(0, 0.67, -0.27), Vector3.RIGHT, -0.75) if stadio == 1 else null   # il coperchio
	if nome == "p_fotocopiatrice_m" and c.z > 0.24 and lungo > 0.4: return Transform3D(Basis(Vector3.RIGHT, 0.2 * sorte), Vector3(0, 0, 0.16 * sorte * stadio))
	if foglia: return null if sorte < 0.35 * stadio else _gira(Vector3(0, 0.6, 0), Vector3(caso.x, 0, caso.y).normalized(), 0.35 * stadio)
	if nome == "p_scatoloni_m" and alto and (stadio == 2 or sorte < 0.5): return null
	if nome == "p_vaso_m" and stadio == 2 and pannello and c.x + c.z > 0.2: return _gira(Vector3(c.x, 0.02, c.z), Vector3(signf(roundf(c.z * 3)), 0, -signf(roundf(c.x * 3))).normalized(), 0.42)
	if pannello and stadio == 2 and sorte < 0.34 and c.y > 0.2: return null
	var storto := Transform3D.IDENTITY
	if pannello or piccolo: storto = _gira(c, Vector3(caso.x, 0.4, caso.y).normalized(), 0.24 * stadio * (sorte - 0.35), Vector3(0, -0.012 * stadio, 0))
	if stadio == 1 or u[1] == 0.0: return storto
	var asse: Vector3 = u[2]; var perno := asse.cross(Vector3.UP) * 0.38
	return _gira(Vector3(perno.x, 0, perno.z), asse, u[1] * 1.5) * storto


static func _gira(c: Vector3, asse: Vector3, ang: float, sposta := Vector3.ZERO) -> Transform3D:
	var b := Basis(asse, ang); return Transform3D(b, c - b * c + sposta)


## Steso a terra: il lato sottile in alto, schiacciato se e troppo grosso.
static func _steso(b: AABB, dove: Vector2, verso: float, alto: float, lungo := 9.0) -> Transform3D:
	var g := b.size; var k := g.min_axis_index(); var su := Basis.IDENTITY
	if k == 0: su = Basis(Vector3.BACK, PI / 2)
	elif k == 2: su = Basis(Vector3.RIGHT, PI / 2)
	var scala := Vector3(minf(1.0, lungo / g[g.max_axis_index()]), minf(1.0, alto / maxf(g[k], 0.001)), 1.0); scala.z = scala.x
	var f := Basis(Vector3.UP, verso) * Basis.from_scale(scala) * su; return Transform3D(f, Vector3(dove.x, minf(alto, g[k]) / 2 + 0.004, dove.y) - f * b.get_center())


static func _posto(nome: String, b: AABB, c: Vector3, stadio: int, i: int, r: RandomNumberGenerator) -> Variant:
	var caso := Vector2(r.randf_range(-1, 1), r.randf_range(-1, 1)); var giro := r.randf_range(-PI, PI); var io := Transform3D.IDENTITY
	if stadio == 0: return io
	match nome:
		"p_cassa_m":
			if stadio < 3:   # il blocco pieno e le file di assi le rifa _svuota; restano telaio, angoli e le assi sane del coperchio
				if b.size.x > 0.7 and b.size.z > 0.7: return io if b.size.y > 0.79 else null
				return null if b.size.y < 0.05 and (absf(c.x) < 0.02 or stadio == 2 and absf(c.x) < 0.2) else io
			if b.size.y < 0.05: return _steso(b, Vector2(-0.30 + 0.12 * (i % 6), 0) + caso * Vector2(0.05, 0.14), PI * 0.0 + caso.y * 0.7, 0.022 + 0.012 * (i % 3), 0.62)
			return _steso(b, caso * 0.36, giro, 0.04) if b.size.x < 0.11 and i % 2 == 0 else null
		"p_pallet_m":
			var fila := roundi((c.y - 0.19) / 0.125)
			if c.y < 0.1: return Transform3D(Basis.from_scale(Vector3(1, 0.45, 1)) if stadio == 3 else Basis.IDENTITY, Vector3.ZERO)
			if stadio == 3: return Transform3D(Basis(Vector3.UP, giro * 0.25) * Basis.from_scale(Vector3(1.05, 0.45, 1.05)), Vector3(c.x * 1.25, 0.09, c.z * 1.25) - Basis(Vector3.UP, giro * 0.25) * Basis.from_scale(Vector3(1.05, 0.45, 1.05)) * c) if fila == 0 and i % 3 != 0 else null
			if fila == 2 and (stadio == 2 or c.x * c.z > 0.0): return null
			if fila == 1 and stadio == 2 and c.x > 0.0: return null
			return _gira(c, Vector3.UP, giro * 0.08, Vector3(caso.x, 0, caso.y) * 0.02) if fila == 3 - stadio else io
		"p_scrivania_m":
			var sedia := b.end.z > 0.45 or c.z > 0.4; var schermo := c.y > 0.5 and c.z < 0.0 and not sedia; var cassetto := b.position.z > 0.25 and not sedia and b.size.y < 0.12; var sopra := c.y > 0.465 and not sedia
			if stadio == 3:
				if b.size.x > 0.9: return _steso(b, Vector2(0.02, 0.04), 0.22, 0.035)
				if schermo: return null if b.size.y < 0.1 else _steso(b, Vector2(-0.2, 0.30) + caso * 0.05, 0.8 + caso.x * 0.1, 0.05)
				if cassetto or b.size.x < 0.05: return _steso(b, caso * 0.36, giro, 0.03)
				return null if c.y > 0.3 or b.size.x > 0.8 or sedia else _steso(b, caso * 0.4, giro, 0.03)
			if stadio == 1:
				if schermo: return _gira(Vector3(0.02, 0.47, -0.12), Vector3.RIGHT, 1.42, Vector3(0.05, 0.03, 0.0))
				if cassetto: return Transform3D(Basis(), Vector3(0, 0, 0.05 + 0.09 * absf(caso.x)))
				return io
			if sopra: return null
			if sedia: return _gira(Vector3(0.03, 0.0, 0.42), Vector3.RIGHT, 0.35, Vector3(0, 0.0, 0.0))
			if b.size.x < 0.05: return null
			var cede := _gira(Vector3(-0.44, 0.0, 0), Vector3.BACK, -0.13 if b.size.x <= 0.9 else -0.24, Vector3(0, 0.0 if b.size.x <= 0.9 else -0.03, 0)); return cede * Transform3D(Basis(), Vector3(0, 0, 0.12 * absf(caso.x))) if cassetto else cede
		"p_server_m":
			var piano := b.size.y < 0.12 and b.position.z > 0.2 and b.size.x > 0.3
			if stadio == 3: return _steso(b, caso * 0.33, giro, 0.045) if piano and i % 4 != 0 else (_steso(b, Vector2(0.1, -0.2), 0.5, 0.04) if b.position.y > 1.2 else null)
			var storto := _gira(Vector3(0.28, 0, 0), Vector3.BACK, -0.12) if stadio == 2 else io
			if not piano: return null if b.size.y < 1.0 and (stadio == 2 and b.position.y > 1.2 or b.position.z > 0.2) else storto
			var cosa := posmod(roundi((c.y - 0.12) / 0.122) * 3, 10)
			if stadio == 2 and cosa % 2 == 0: return null
			return storto * _gira(Vector3(c.x + 0.2 * signf(caso.x), c.y, 0.28), Vector3.BACK, 0.22 * signf(caso.x), Vector3(0, -0.01, 0.11)) if cosa in [3, 6, 9, 1] else storto
		"p_scaffale_m", "p_scaffale_corto_m":
			var ripiano := 0 if c.y < 0.6 else (1 if c.y < 1.1 else 2); var merce := b.size.x < 0.6 and b.size.y > 0.2 and b.size.y < 0.6; var montante := b.size.y > 1.4
			if stadio == 3:
				if montante: return _steso(b, Vector2(c.x * 0.45, 0.10 + 0.12 * (i % 3) - 0.2), 0.25 * caso.x + (0.12 if i % 2 == 0 else -0.2) + PI / 2 * float(b.size.min_axis_index() == 0) * 0.0, 0.05)
				if merce: return Transform3D(Basis(Vector3.UP, giro * 0.2) * Basis.from_scale(Vector3(1, 0.22, 1)), Vector3(c.x * 0.95, 0.055 + 0.03, caso.y * 0.1) - Basis(Vector3.UP, giro * 0.2) * Basis.from_scale(Vector3(1, 0.22, 1)) * c) if ripiano == 0 and i % 2 == 0 and b.size.x > 0.2 else null
				if b.size.z > 0.5: return _steso(b, Vector2(0.03, 0.05), 0.07, 0.02) if ripiano == 0 else null
				return _steso(b, Vector2(0.05 * caso.x, 0.36 * caso.y), 0.28 * caso.x, 0.045) if b.size.x > 0.8 else null
			if merce:
				if ripiano == 2 and (stadio == 2 or c.x > 0.0): return null
				if ripiano == 1 and stadio == 2 and c.x < 0.1: return null
				if ripiano == 2: return _gira(Vector3(-0.94 if nome == "p_scaffale_m" else -0.44, 1.16, 0), Vector3.BACK, -0.095)
				return io
			if montante: return _gira(Vector3(c.x, 0, 0), Vector3.BACK, 0.05 * (stadio - 1))
			var piega := (0.07 if stadio == 1 else 0.17) if ripiano == 2 else (-0.10 if ripiano == 1 and stadio == 2 else 0.0)
			return _gira(Vector3(0, c.y, 0), Vector3.BACK, piega, Vector3(0, -0.10 * (stadio - 1) if ripiano == 2 else 0.0, 0))
		"p_frutta_m":   # telaio, sponda verde, quattro cassette e la frutta dentro, a mucchi
			var telaio := b.size.x > 0.8; var cassetta := not telaio and b.size.y > 0.2
			if stadio == 3:
				if telaio: return _steso(b, Vector2.ZERO, 0.12, 0.05) if b.size.y > 0.3 else _steso(b, Vector2(0.05, 0.40), 0.3, 0.03)
				if cassetta: return _steso(b, Vector2(c.x, c.z) * 0.95 + caso * 0.08, giro * 0.25, 0.10)
				return _steso(b, Vector2(c.x, c.z) * 1.1 + caso * 0.12, giro, 0.055)
			if telaio: return _gira(Vector3(-0.4, 0, 0), Vector3.BACK, -0.05) if stadio == 2 else io
			if c.x > 0.0 and (stadio == 2 or c.z > 0.0): return null
			return _gira(Vector3(-0.4, 0.4, 0), Vector3.BACK, -0.13) if stadio == 2 else io
		"p_lampione_m":   # base, fascia, palo, testa, vetro
			var su := b.position.y > 0.38
			if stadio == 3:
				if b.size.y > 1.5: var t := Basis(Vector3.UP, 0.9) * Basis(Vector3.BACK, PI / 2) * Basis.from_scale(Vector3(1, 0.42, 0.5)); return Transform3D(t, Vector3(0, 0.05, 0) - t * c)
				return _steso(b, Vector2(-0.28, 0.24), 0.7, 0.05) if su and b.size.z > 0.35 else null
			return _gira(Vector3(0, 0.40, 0), Vector3(1, 0, 0.35).normalized(), 0.07 * stadio + 0.10 * float(stadio == 2)) if su else io
		"p_faro_m":
			var testa := b.position.y > 1.2; var luce := testa and b.position.z > 0.0
			if stadio == 3:
				if luce: return null
				return _steso(b, Vector2(signf(c.x) * 0.25, 0.28), giro, 0.07) if testa else Transform3D(Basis(Vector3.UP, 0.7) * Basis.from_scale(Vector3(0.72, 0.22, 1)) * Basis(Vector3.BACK, PI / 2), Vector3(0.38, 0.055, -0.25))
			var piega2 := _gira(Vector3(0.15, 0, 0), Vector3.BACK, -0.20) if stadio == 2 else io
			if testa and c.x < 0.0: return null if stadio == 2 else _gira(Vector3(-0.15, 1.27, 0), Vector3.RIGHT, 1.0, Vector3(0, -0.05, 0.05))
			return piega2
	return io

## Rifà solo le travi alte e il piano della scrivania. Restano i materiali e gli altri
## pezzi originali. Le due estremità poggiano sui montanti anche quando il centro cede.
static func _cedimento(nome: String, stadio: int, a: Array, v: PackedVector3Array, n: PackedVector3Array, col: PackedColorArray, ix: PackedInt32Array, s: Dictionary) -> void:
	var legno := nome == "p_scrivania_m"
	if legno and stadio == 1: return
	var caso := RandomNumberGenerator.new()
	caso.seed = 713
	var t := [v, n, col, ix, a[Mesh.ARRAY_TEX_UV].duplicate(), a[Mesh.ARRAY_TEX_UV2].duplicate(), caso]
	var cambia := {}
	for i in s.box.size():
		var b: AABB = s.box[i]
		var c := b.get_center()
		if legno:
			if b.size.x < 0.89 or b.size.z < 0.54 or b.size.y > 0.07: continue
		elif b.size.x < 0.8 or b.size.y > 0.09 or c.y < 1.08: continue
		cambia[i] = true
	if cambia.is_empty(): return
	var altri := PackedInt32Array()
	for i in range(0, ix.size(), 3):
		if not cambia.has(s.di[ix[i]]):
			for k in 3: altri.append(ix[i+k])
	ix.clear()
	ix.append_array(altri)
	for i in cambia:
		var b: AABB = s.box[i]
		var c := b.get_center()
		var meta := b.size.x * 0.5
		for lato: float in [-1.0, 1.0]:
			var da := c + Vector3.RIGHT * meta * lato
			var a_terra := 0.0
			if legno:
				a_terra = 0.412 if lato > 0 else 0.02
			else:
				da.x -= 0.05 * c.y * (stadio - 1)
			da.y -= a_terra
			var calo := meta * (0.095 if stadio == 1 else 0.31)
			if legno: calo = 0.13 if lato < 0 else -0.21
			var verso := Vector3(-lato * meta, -calo, 0)
			if legno:
				for fila in 5:
					var parte := da + Vector3.BACK * (fila - 2) * b.size.z / 5.0
					_tavola(t, parte, verso.normalized(), Vector3.FORWARD, 0.0, verso.length() - caso.randf_range(0.055, 0.115), b.size.z / 5.0 - 0.002, b.size.y, s.colore[i], false, true)
			else:
				var asse := verso.normalized()
				var su := Vector3(asse.y * lato, -asse.x * lato, 0)
				_tavola(t, da, asse, su, 0.0, verso.length(), b.size.y, b.size.z, s.colore[i], false, false)
	a[Mesh.ARRAY_TEX_UV] = t[4]
	a[Mesh.ARRAY_TEX_UV2] = t[5]
