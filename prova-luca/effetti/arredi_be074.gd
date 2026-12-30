extends Node
## BE-074 e BE-075. Le pose e le parti che spariscono le decide solo Ripari.
const R = preload("res://effetti/ripari.gd")
const TIPI := ["scaffale","scaffale_corto","corsiaA","corsiaB","corsiaC","armadio","scrivania","tavolo","sedie","libreria","barella","letto","schedario","divano","bancone","cubicolo","banco_farmacia"]
const MAX_MOTI := 6
var moti := {}
var transizioni := {}
var oggetti := {}
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	set_process(false)

static func supporta(nome: String) -> bool:
	return nome.begins_with("p_") and nome.ends_with("_m") and nome.trim_prefix("p_").trim_suffix("_m") in TIPI

# Il mesh di arrivo conserva gli indici, i bordi spezzati e le UV finali.
# Solo i vertici sopravvissuti partono dalla posizione precedente.
func _passaggio(c: Dictionary, da: int, fine: Mesh) -> ArrayMesh:
	var chiave := [c.intera,da,c.stadio]
	if transizioni.has(chiave): return transizioni[chiave]
	var a := fine.surface_get_arrays(0)
	var s := R.smonta(c.intera)
	var prima := R.posti(c.nome,c.intera,da)
	var dopo := R.posti(c.nome,c.intera,c.stadio)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var delta := PackedVector3Array()
	delta.resize(v.size())
	var normali := PackedVector3Array()
	normali.resize(v.size())
	var movimento := false
	for i in mini(v.size(),s.di.size()):
		var k: int = s.di[i]
		if prima[k] == null or dopo[k] == null: continue
		var t: Transform3D = prima[k]
		delta[i] = t*s.dati[Mesh.ARRAY_VERTEX][i]-v[i]
		normali[i] = (t.basis*s.dati[Mesh.ARRAY_NORMAL][i]).normalized()-a[Mesh.ARRAY_NORMAL][i]
		if delta[i].length_squared() > .000001: movimento = true
	if not movimento: return null
	var inizio := []
	inizio.resize(Mesh.ARRAY_MAX)
	inizio[Mesh.ARRAY_VERTEX] = delta
	inizio[Mesh.ARRAY_NORMAL] = normali
	var m := ArrayMesh.new()
	m.blend_shape_mode = Mesh.BLEND_SHAPE_MODE_RELATIVE
	m.add_blend_shape("Prima")
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a,[inizio])
	m.custom_aabb = fine.get_aabb().merge(c.intera.get_aabb()).grow(.08)
	transizioni[chiave] = m
	return m

func piega(n: MeshInstance3D, c: Dictionary, da: int) -> void:
	if not supporta(c.nome) or c.stadio >= 3 or c.stadio <= da: return
	ferma(n)
	var fine := n.mesh
	var animata := _passaggio(c,da,fine)
	if animata == null: return
	if moti.size() >= MAX_MOTI: ferma(moti.keys()[0])
	n.mesh = animata
	n.set_blend_shape_value(0,1.)
	moti[n] = {fine=fine, animata=animata, eta=0., durata=.31 if c.stadio==1 else .43}
	set_process(true)

static func peso(t: float) -> float:
	var u := clampf(t,0.,1.)
	if u < .72: return 1.-pow(u/.72,2.)
	return .084*sin(PI*(u-.72)/.28)*(1.-u)/.28

func _process(dt: float) -> void:
	for n in moti.keys():
		var q: Dictionary = moti[n]
		q.eta += dt
		if not is_instance_valid(n) or n.mesh != q.animata or q.eta >= q.durata or not Ambiente.attiva:
			ferma(n)
		else:
			n.set_blend_shape_value(0,peso(q.eta/q.durata))
	if moti.is_empty(): set_process(false)

func ferma(n: MeshInstance3D) -> void:
	if not moti.has(n): return
	var q: Dictionary = moti[n]
	if is_instance_valid(n) and n.mesh == q.animata: n.mesh = q.fine
	moti.erase(n)

func pulisci() -> void:
	for n in moti.keys(): ferma(n)
	set_process(false)

# Un passaggio sugli indici per modello, solo alla prima rottura.
func _sezioni(m: Mesh, s: Dictionary) -> Dictionary:
	if oggetti.has(m): return oggetti[m]
	var elenco := {}
	var ix: PackedInt32Array = s.dati[Mesh.ARRAY_INDEX]
	for i in range(0,ix.size(),3):
		var id: int = s.di[ix[i]]
		if not elenco.has(id): elenco[id] = []
		elenco[id].append(i)
	oggetti[m] = {ix=elenco,forme={}}
	return oggetti[m]

func _estrai(s: Dictionary, cache: Dictionary, k: int, nastro: int) -> Mesh:
	var key := Vector2i(k,nastro)
	if cache.forme.has(key): return cache.forme[key]
	var centro: Vector3 = s.box[k].get_center()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for id in [k,nastro]:
		if id < 0: continue
		for i in cache.ix[id]:
			for j in 3:
				var v: int = s.dati[Mesh.ARRAY_INDEX][i+j]
				var col: Color = s.dati[Mesh.ARRAY_COLOR][v]
				col.a = maxf(.72,col.a)
				st.set_color(col)
				st.set_normal(s.dati[Mesh.ARRAY_NORMAL][v])
				st.set_uv(s.dati[Mesh.ARRAY_TEX_UV][v])
				st.set_uv2(s.dati[Mesh.ARRAY_TEX_UV2][v])
				st.add_vertex(s.dati[Mesh.ARRAY_VERTEX][v]-centro)
	st.index()
	cache.forme[key] = st.commit()
	return cache.forme[key]

func distacco(c: Dictionary, a: int, via: Vector3, fisica: Node3D) -> int:
	if not supporta(c.nome) or a <= c.stadio or c.has("casa"): return 0
	var s := R.smonta(c.intera)
	var prima := R.posti(c.nome,c.intera,c.stadio)
	var dopo := R.posti(c.nome,c.intera,a)
	var candidati := []
	var nastri := []
	var base: Transform3D = c.base
	var cache := _sezioni(c.intera,s)
	for k in prima.size():
		if prima[k] == null or dopo[k] != null or not cache.ix.has(k): continue
		var b: AABB = s.box[k]
		var tinta: Color = s.colore[k]
		# La compressione del modello quantizza RGB, alpha è occlusione.
		if c.nome.begins_with("p_scaffale") and Vector3(tinta.r,tinta.g,tinta.b).distance_to(Vector3(.6,.5,.34)) < .012:
			nastri.append(k)
			continue
		if b.size.length()<.09 or b.size[b.size.max_axis_index()]>.70: continue
		var priorita := b.size.length()+.11*b.get_center().y+(.17 if b.size.y>.07 else .0)
		candidati.append({k=k,priorita=priorita})
	candidati.sort_custom(func(x,y): return x.priorita>y.priorita)
	var forma: String = R.PEZZO[c.nome]
	var profilo: Variant = c.resti.get_instance_shader_parameter("officina")
	var usciti := 0
	for q in candidati.slice(0,7 if a>=3 else 5):
		var k: int = q.k
		var b: AABB = s.box[k]
		var nastro := -1
		for j in nastri:
			if b.get_center().distance_to(s.box[j].get_center()) < .055:
				nastro = j
				break
		if nastro >= 0: nastri.erase(nastro)
		var modello := _estrai(s,cache,k,nastro)
		var da: Transform3D = base*prima[k]
		var t := Transform3D(da.basis.orthonormalized(),da*b.get_center())
		var lato := (t.origin-base.origin)*Vector3(1,0,1)
		var g := (b.size*da.basis.get_scale().abs()).max(Vector3.ONE*.016)
		var leggerezza := clampf(1.-g.length(),.2,1.)
		var v := via*rng.randf_range(.32,.89)+lato.normalized()*(.65+leggerezza*.58)
		v.y = rng.randf_range(.24,.74)+.33*leggerezza
		if c.nome.begins_with("p_scaffale") or c.nome.begins_with("p_corsia"):
			var fronte: Vector3 = base.basis.z.normalized()
			var segno := via.dot(fronte)
			if c.nome.begins_with("p_corsia") and absf(b.get_center().z) > .035:
				segno = b.get_center().z
			if segno < 0: fronte = -fronte
			v = fronte*rng.randf_range(1.95,2.85)+via*.34+Vector3.UP*.32
			# Lascia gioco sui bordi del ripiano senza spostare la mesh.
			g *= .90
		var rot := Vector3(v.z,rng.randf_range(-.8,.8),-v.x)*(2.+4.*leggerezza)
		if c.nome.begins_with("p_scaffale"): rot *= .24
		fisica.originale(forma,g,s.colore[k],t,v,rot,modello,c.resti.material_override,profilo)
		usciti += 1
	return usciti
