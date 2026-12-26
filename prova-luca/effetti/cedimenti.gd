extends RefCounted
## I mezzi non sono ripari abbattibili. Qui si ammacca solo il modello di scena.
## Il primo impatto stabilisce quale estremità accartocciare. Le varianti si riusano.
const MEZZI := ["p_furgone_m", "p_pickup_m", "p_ambulanza_m"]
var stato := {}
var forme := {}

func impatto(r: Dictionary, scoppio: bool) -> bool:
	var nome: String = r.get("nome", "")
	if nome not in MEZZI or r.nodo == null: return false
	var n: MeshInstance3D = r.nodo
	if not stato.has(n):
		var p: Vector3 = n.transform.affine_inverse() * r.pos - n.mesh.get_aabb().get_center()
		var lato := 1 if (p.x if nome == "p_ambulanza_m" else p.z) >= 0 else -1
		stato[n] = {base=n.mesh, nome=nome, lato=lato, colpi=0, stadio=0}
	var q: Dictionary = stato[n]
	if q.stadio == 2: return false
	q.colpi += 4 if scoppio else 1
	var grado := 2 if q.colpi >= 8 else (1 if q.colpi >= 3 else 0)
	if grado == q.stadio: return false
	q.stadio = grado
	return true

func forma(n: MeshInstance3D) -> Mesh:
	var q: Dictionary = stato[n]
	var chiave := [q.base, q.lato, q.stadio]
	if not forme.has(chiave):
		forme[chiave] = _piega(q.base, q.nome == "p_ambulanza_m", q.lato, q.stadio)
	return forme[chiave]

static func _piega(m: Mesh, trasversale: bool, lato: int, grado: int) -> Mesh:
	var dati := m.surface_get_arrays(0)
	var punti: PackedVector3Array = dati[Mesh.ARRAY_VERTEX]
	var tinte: PackedColorArray = dati[Mesh.ARRAY_COLOR]
	var normali: PackedVector3Array = dati[Mesh.ARRAY_NORMAL]
	var b := m.get_aabb()
	var asse := Vector3.RIGHT if trasversale else Vector3.BACK
	var centro := b.get_center()
	var lunghezza := b.size.dot(asse)
	var intensita := 0.43 if grado == 1 else 1.0
	for i in punti.size():
		var p := punti[i]
		var l := (p - centro).dot(asse) * lato / lunghezza + 0.5
		var h := (p.y - b.position.y) / b.size.y
		var zona := smoothstep(0.35, 1.0, l)
		var alto := smoothstep(0.14, 0.83, h)
		var forza := zona * intensita
		# La lamiera si piega sulle linee della carrozzeria, senza affondare le ruote.
		var piega := sin(h * 19.0) * 0.034
		var dentro := forza * (0.10 + 0.18 * alto + piega)
		punti[i] -= asse * lato * dentro
		punti[i].y -= alto * forza * b.size.y * 0.25
		var normale := normali[i]
		normali[i] = (normale + asse * lato * normale.y * forza * alto * 0.32).normalized()
		var usura := clampf((0.16 + zona * 0.74) * intensita * (0.60 + alto * 0.40), 0.0, 0.87)
		tinte[i] = tinte[i].darkened(usura)
	dati[Mesh.ARRAY_VERTEX] = punti
	dati[Mesh.ARRAY_NORMAL] = normali
	dati[Mesh.ARRAY_COLOR] = tinte
	dati[Mesh.ARRAY_TANGENT] = null
	var esito := ArrayMesh.new()
	esito.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, dati)
	esito.surface_set_material(0, m.surface_get_material(0))
	return esito
