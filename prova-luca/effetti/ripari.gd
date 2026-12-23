class_name Ripari
extends RefCounted
## Come sono fatti i ripari quando si rompono: lo stesso modello, smontato nei suoi pezzi e rimontato rotto (stadio 1 e 2) o crollato a terra (3).
## Solo forme: quando succede lo decide BattagliaTattica, chi lo mostra e Danni.

const PEZZO := {p_cassa_m = "asse", p_pallet_m = "sacco", p_scrivania_m = "asse", p_server_m = "piastra", p_scaffale_m = "scatola", p_faro_m = "piastra"}   # cosa vola via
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
	var nomi := {}; var box: Array[AABB] = []; var colore: Array[Color] = []
	for i in v.size():
		var r := di[i]
		while capo[r] != r: r = capo[r]
		if not nomi.has(r): nomi[r] = box.size(); box.append(AABB(v[i], Vector3.ZERO)); colore.append(col[i])
		di[i] = nomi[r]; box[di[i]] = box[di[i]].expand(v[i])
	_smontati[m.resource_path] = {box = box, colore = colore, di = di, dati = a}; return _smontati[m.resource_path]


## Dove va ogni pezzo a quello stadio. null = non c'e piu.
static func posti(nome: String, m: Mesh, stadio: int) -> Array:
	var s := smonta(m); var r := RandomNumberGenerator.new(); r.seed = hash(nome); var out := []
	for i in s.box.size(): out.append(_posto(nome, s.box[i], s.box[i].get_center(), stadio, i, r))
	return out


static func mesh(nome: String, m: Mesh, stadio: int) -> Mesh:
	if stadio == 0 or (nome == "p_cassa_m" and stadio < 3): return m   # la cassa rotta la scava lo shader
	var k := [m.resource_path, stadio]
	if _montati.has(k): return _montati[k]
	var s := smonta(m); var dove := posti(nome, m, stadio); var a: Array = s.dati.duplicate(); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX].duplicate(); var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL].duplicate(); var ix := PackedInt32Array(); var col: PackedColorArray = a[Mesh.ARRAY_COLOR].duplicate(); var di: PackedInt32Array = s.di
	var giri := dove.map(func(t: Variant) -> Variant: return null if t == null else (t as Transform3D).basis.inverse().transposed())
	for i in v.size():
		var t: Variant = dove[di[i]]
		if t == null: v[i] = Vector3.ZERO
		else: v[i] = t * v[i]; n[i] = (giri[di[i]] * n[i]).normalized(); col[i].a = maxf(col[i].a, 0.72)   # quello che era coperto ora prende luce
	for i in range(0, a[Mesh.ARRAY_INDEX].size(), 3): if dove[di[a[Mesh.ARRAY_INDEX][i]]] != null: for j in 3: ix.append(a[Mesh.ARRAY_INDEX][i + j])
	a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = n; a[Mesh.ARRAY_COLOR] = col; a[Mesh.ARRAY_INDEX] = ix; a[Mesh.ARRAY_TANGENT] = null
	var nuova := ArrayMesh.new(); nuova.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); _montati[k] = nuova; return nuova


## I pezzi che si staccano passando da uno stadio all'altro: [scatola, colore].
static func persi(nome: String, m: Mesh, da: int, a: int) -> Array:
	var s := smonta(m); var prima := posti(nome, m, da); var dopo := posti(nome, m, a); var out := []
	for i in s.box.size():
		var b: AABB = s.box[i]
		if prima[i] == null or dopo[i] != null or b.size.length() < 0.2 or b.size[b.size.max_axis_index()] > 0.7 or s.colore[i].is_equal_approx(NASTRO): continue
		out.append([prima[i] * b, s.colore[i]])
	return out


# --- le forme rotte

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
			if stadio < 3: return io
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
		"p_scaffale_m":
			var ripiano := 0 if c.y < 0.6 else (1 if c.y < 1.1 else 2); var merce := b.size.x < 0.6 and b.size.y > 0.2 and b.size.y < 0.6; var montante := b.size.y > 1.4
			if stadio == 3:
				if montante: return _steso(b, Vector2(c.x * 0.45, 0.10 + 0.12 * (i % 3) - 0.2), 0.25 * caso.x + (0.12 if i % 2 == 0 else -0.2) + PI / 2 * float(b.size.min_axis_index() == 0) * 0.0, 0.05)
				if merce: return Transform3D(Basis(Vector3.UP, giro * 0.2) * Basis.from_scale(Vector3(1, 0.22, 1)), Vector3(c.x * 0.95, 0.055 + 0.03, caso.y * 0.1) - Basis(Vector3.UP, giro * 0.2) * Basis.from_scale(Vector3(1, 0.22, 1)) * c) if ripiano == 0 and i % 2 == 0 and b.size.x > 0.2 else null
				if b.size.z > 0.5: return _steso(b, Vector2(0.03, 0.05), 0.07, 0.02) if ripiano == 0 else null
				return _steso(b, Vector2(0.05 * caso.x, 0.36 * caso.y), 0.28 * caso.x, 0.045) if b.size.x > 1.0 else null
			if merce:
				if ripiano == 2 and (stadio == 2 or c.x > 0.0): return null
				if ripiano == 1 and stadio == 2 and c.x < 0.1: return null
				if ripiano == 2: return _gira(Vector3(0, 1.16, 0), Vector3.BACK, 0.07)
				return io
			if montante: return _gira(Vector3(c.x, 0, 0), Vector3.BACK, 0.05 * (stadio - 1))
			var piega := (0.07 if stadio == 1 else 0.17) if ripiano == 2 else (-0.10 if ripiano == 1 and stadio == 2 else 0.0)
			return _gira(Vector3(0, c.y, 0), Vector3.BACK, piega, Vector3(0, -0.10 * (stadio - 1) if ripiano == 2 else 0.0, 0))
		"p_faro_m":
			var testa := b.position.y > 1.2; var luce := testa and b.position.z > 0.0
			if stadio == 3:
				if luce: return null
				return _steso(b, Vector2(signf(c.x) * 0.25, 0.28), giro, 0.07) if testa else Transform3D(Basis(Vector3.UP, 0.7) * Basis.from_scale(Vector3(0.72, 0.22, 1)) * Basis(Vector3.BACK, PI / 2), Vector3(0.38, 0.055, -0.25))
			var piega2 := _gira(Vector3(0.15, 0, 0), Vector3.BACK, -0.20) if stadio == 2 else io
			if testa and c.x < 0.0: return null if stadio == 2 else _gira(Vector3(-0.15, 1.27, 0), Vector3.RIGHT, 1.0, Vector3(0, -0.05, 0.05))
			return piega2
	return io
