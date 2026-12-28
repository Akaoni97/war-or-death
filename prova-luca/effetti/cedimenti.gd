extends RefCounted
## I mezzi non sono ripari abbattibili. Qui si ammacca solo il modello di scena.
## Il primo impatto stabilisce quale estremità accartocciare. Le varianti si riusano.
const INDUSTRIALI := ["p_muletto_m","p_motrice_m","p_rimorchio_m","p_generatore_m","p_cisterna_m"]
const MEZZI := ["p_furgone_m", "p_pickup_m", "p_ambulanza_m","p_fusca_m","p_moto_m"] + INDUSTRIALI
var stato := {}
var forme := {}

func impatto(r: Dictionary, scoppio: bool) -> bool:
	var nome: String = r.get("nome", "")
	if nome not in MEZZI or r.nodo == null: return false
	var n: MeshInstance3D = r.nodo
	if not stato.has(n):
		if n.mesh == null or n.mesh.get_surface_count()!=1: return false
		var p: Vector3 = n.transform.affine_inverse() * r.pos - n.mesh.get_aabb().get_center()
		var lato := 1 if (p.x if nome in ["p_ambulanza_m","p_fusca_m"] else p.z) >= 0 else -1
		stato[n] = {base=n.mesh, nome=nome, lato=lato, colpi=0, stadio=0}
		if nome in INDUSTRIALI:
			var size := n.mesh.get_aabb().size
			# Punto locale discretizzato: al massimo due facce per asse e tre fasce.
			var asse_x := absf(p.x)*size.z > absf(p.z)*size.x
			var lato_xz := p.x if asse_x else p.z
			var sezione := (p.z/size.z) if asse_x else (p.x/size.x)
			stato[n].asse_x = asse_x
			stato[n].lato = 1 if lato_xz>=0 else -1
			stato[n].fascia = clampi(roundi(sezione*3.0),-1,1)
	var q: Dictionary = stato[n]
	if q.stadio >= (3 if nome in INDUSTRIALI else 2): return false
	q.colpi += 4 if scoppio else 1
	var grado := 2 if q.colpi >= 8 else (1 if q.colpi >= 3 else 0)
	if nome in INDUSTRIALI and q.colpi>=12: grado=3
	if grado == q.stadio: return false
	q.stadio = grado
	return true

func forma(n: MeshInstance3D) -> Mesh:
	var q: Dictionary = stato[n]
	var chiave := [q.base, q.lato, q.stadio]
	if q.nome in INDUSTRIALI:
		chiave.append_array([q.asse_x,q.fascia,q.nome])
		if not forme.has(chiave): forme[chiave]=_industriale(q)
		return forme[chiave]
	if not forme.has(chiave):
		forme[chiave] = _piega(q.base, q.nome in ["p_ambulanza_m","p_fusca_m"], q.lato, q.stadio)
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

# Mantiene indici e canali della mesh originale. Ogni stadio riparte dal modello integro.
static func _industriale(q: Dictionary) -> ArrayMesh:
	var m: Mesh = q.base
	var dati := m.surface_get_arrays(0)
	var punti: PackedVector3Array = dati[Mesh.ARRAY_VERTEX]
	var tinte: PackedColorArray = dati[Mesh.ARRAY_COLOR]
	var normali: PackedVector3Array = dati[Mesh.ARRAY_NORMAL]
	var b := m.get_aabb()
	var centro := b.get_center()
	var asse: Vector3 = (Vector3.RIGHT if q.asse_x else Vector3.BACK)*float(q.lato)
	var traversa := Vector3.BACK if q.asse_x else Vector3.RIGHT
	var ampiezza := absf(b.size.dot(asse))
	var larghezza := b.size.dot(traversa)
	var forza: float = [0.0,0.31,0.65,1.0][q.stadio]
	var cabina: bool = q.nome=="p_muletto_m"
	var serbatoio: bool = q.nome=="p_cisterna_m"
	var cassone: bool = q.nome=="p_rimorchio_m"
	var gruppo: bool = q.nome=="p_generatore_m"
	var corsa := minf(ampiezza*0.27,0.39)
	var fulcro := float(q.fascia)*0.32
	for i in punti.size():
		var p := punti[i]
		var rel := p-centro
		var h := clampf((p.y-b.position.y)/b.size.y,0.0,1.0)
		var u := rel.dot(traversa)/larghezza
		var v := rel.dot(asse)/ampiezza+0.5
		var fascia := 1.0-smoothstep(0.10,0.68,absf(u-fulcro))
		var zona := (0.18+0.82*fascia)*smoothstep(0.12,0.96,v)
		var alto := smoothstep(0.08 if gruppo or serbatoio else 0.19,0.62,h)
		var onda := sin(23.0*h+u*5.0)*0.16+sin(11.0*u)*0.07
		var piega := zona*alto*forza
		var cedimento := 0.25
		if cabina:
			# Il castello del muletto cede insieme, senza staccare le forche.
			piega = forza*alto*(0.39+0.61*zona)
			cedimento = 0.34
		elif serbatoio:
			piega *= 1.0-0.60*smoothstep(0.69,1.0,h)
			cedimento=0.16
		elif cassone:
			cedimento=0.16
		elif gruppo:
			cedimento=0.29
		var spinta := corsa*piega*(0.91+onda)
		punti[i] -= asse*spinta
		punti[i].y -= piega*cedimento*b.size.y*h
		if cabina: punti[i] += traversa*(0.075*forza*alto*h*float(q.lato))
		if i<normali.size():
			var n:=normali[i]
			normali[i]=(n+asse*piega*(n.y*0.47+onda)+traversa*piega*onda).normalized()
		if i<tinte.size():
			var bruciato := clampf(forza*(0.06+0.60*zona+0.11*alto),0.0,0.94)
			var graffio := smoothstep(0.045,0.19,onda)*piega+0.28*piega*absf(sin(h*37.0))
			var tinta := tinte[i].darkened(bruciato)
			tinte[i]=tinta.lerp(Color(0.54,0.49,0.41,tinta.a),clampf(graffio*0.78,0.0,1.0))
	dati[Mesh.ARRAY_VERTEX]=punti
	if not tinte.is_empty(): dati[Mesh.ARRAY_COLOR]=tinte
	if not normali.is_empty(): dati[Mesh.ARRAY_NORMAL]=normali
	dati[Mesh.ARRAY_TANGENT]=null
	var esito := ArrayMesh.new()
	esito.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,dati)
	esito.surface_set_material(0,m.surface_get_material(0))
	return esito
