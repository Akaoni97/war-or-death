extends Node3D
## BE-019. Le maschere toccate qui sono solo visive. TavolaCarte conserva il controllo del circuito.
const SH := preload("res://effetti/guasti.gdshader")
const FUMO := preload("res://effetti/texture/fumo.png")
const MAX_GETTI := 8
var fonte: Node3D
var mappa: Node3D
var acceso: Callable
var quadri: Node3D
var guasti := {}
var getti: Array[Dictionary] = []
var piano := QuadMesh.new()

func prepara(d: Node3D, attivo: Callable) -> void:
	fonte = d
	mappa = d.mappa
	acceso = attivo
	for n in mappa.get_children():
		if n.has_method("_accendi") and n.has_method("_modello") and "_leve" in n:
			quadri = n
			break
	d.traccia.connect(_traccia)
	d.scoppiato.connect(_scoppio)
	d.intero.connect(pulisci)
	if mappa.get("nome") == "Magazzino" and mappa.dimensione == Vector2i(24,18) and "_muri" in d:
		var rete := preload("res://effetti/condotte.gd").new()
		add_child(rete)
		rete.prepara(d,attivo,FUMO)
	process_priority = 12
	set_process(false)

func _libero(da: Vector3, p: Vector3) -> bool:
	var ost: Dictionary = fonte.ostacolo(da,p)
	return ost.is_empty() or ost.pos.distance_to(p)<=0.025

func _traccia(da: Vector3, a: Vector3) -> void:
	if not acceso.call() or da.is_equal_approx(a): return
	var scelto := {}
	var dove := Vector3.ZERO
	var minore := INF
	for q in mappa.impianti:
		if q.tipo not in ["corrente","tubo"] or (a-da).dot(q.verso)>=0.0: continue
		var p: Variant = q.box.intersects_segment(da,a)
		if p==null: continue
		var dist := da.distance_squared_to(p)
		if dist < minore:
			minore = dist
			dove = p
			scelto = q
	if not scelto.is_empty() and _libero(da,dove): _colpo(scelto,dove,false)

func _scoppio(pos: Vector3) -> void:
	if not acceso.call(): return
	var da := pos+Vector3.UP*0.45
	for q in mappa.impianti:
		if q.tipo not in ["corrente","tubo"]: continue
		var centro: Vector3 = q.box.get_center()
		if da.distance_squared_to(centro)>4.41 or (da-centro).dot(q.verso)<0.0: continue
		var p: Variant = q.box.intersects_segment(da,centro)
		if p==null: p=centro
		if _libero(da,p): _colpo(q,p,true)

func _indice(p: Vector3) -> int:
	if not is_instance_valid(quadri): return -1
	for i in quadri._leve.size():
		var c: Node3D = quadri._leve[i].get_parent()
		if c.position.distance_to(p-Vector3.UP*0.50)<0.16: return i
	return -1

func _spento(i: int) -> bool:
	var b: Object = mappa.board
	return b != null and "spenti" in b and b.spenti.has(i)

func _colpo(q: Dictionary, p: Vector3, forte: bool) -> void:
	if not fonte._udibile(p): return
	var tubo: bool = q.tipo=="tubo"
	if tubo:
		_getto(q,p,true)
		return
	var i := _indice(q.box.get_center())
	if i<0: return
	if not guasti.has(i):
		var lista: Array = quadri._luci[i].duplicate()
		lista.sort_custom(func(a,b):return a.position.distance_squared_to(p)<b.position.distance_squared_to(p))
		var nodo: Node3D = quadri._leve[i].get_parent()
		var sportello := _bruciatura(nodo)
		guasti[i] = {eta=10.0,grado=0,luci=lista,maschere={},segno=sportello,spento=_spento(i),p=p}
	var g: Dictionary = guasti[i]
	if g.eta<0.12 and not forte: return
	g.grado=mini(2,g.grado+(2 if forte else 1))
	# Una raffica non fa lampeggiare: il calo e uno solo, poi si aspetta. Mai lampi veloci, danno fastidio agli occhi.
	var nuovo: bool = g.eta>=1.2
	if nuovo: g.eta=0.0
	g.segno.rotation.y=-0.16 if g.grado==1 else -0.74
	if not _spento(i):
		for j in mini(2,g.luci.size()):
			var l: Light3D = g.luci[j]
			if is_instance_valid(l) and not g.maschere.has(l) and l.light_cull_mask!=0:
				g.maschere[l]=l.light_cull_mask
		if nuovo: _getto(q,p,false)
	set_process(true)

func _bruciatura(n: Node3D) -> Node3D:
	var bordo := Node3D.new()
	n.add_child(bordo)
	bordo.position=Vector3(-0.15,0.50,0.098)
	# Rivestimento divelto e tre conduttori esposti. La leva resta utilizzabile.
	_barra(bordo,Vector3(0.063,0.02,0),Vector3(0.135,0.35,0.014),Color("302922"),0.0)
	for j in 4:
		_barra(bordo,Vector3(0.06,0.085-0.027*j,0.012),Vector3(0.088,0.014,0.009),Color("100f0e"),0.0)
	for j in 3:
		_barra(bordo,Vector3(0.028+j*0.035,-0.123,0.018),Vector3(0.011,0.125+j*0.028,0.013),[Color("80351a"),Color("181921"),Color("dd8526")][j],0.24-j*0.19)
	return bordo

func _barra(n: Node3D,p: Vector3,s: Vector3,c: Color,a: float) -> void:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size=s
	var mat := StandardMaterial3D.new()
	mat.albedo_color=c
	mat.roughness=0.81
	mi.mesh=b
	mi.material_override=mat
	mi.position=p
	mi.rotation.z=a
	mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(mi)

func _getto(q: Dictionary,p: Vector3,tubo: bool) -> void:
	for g in getti:
		if g.box==q.box:
			g.eta=0.0
			return
	if getti.size()>=MAX_GETTI: _via(0)
	var mm := MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_custom_data=true
	mm.mesh=piano
	mm.instance_count=18 if tubo else 36
	var rng := RandomNumberGenerator.new()
	rng.seed=hash(p)
	for i in mm.instance_count:
		mm.set_instance_transform(i,Transform3D.IDENTITY)
		mm.set_instance_custom_data(i,Color(rng.randf(),rng.randf(),rng.randf(),float(i)/mm.instance_count))
	var mat := ShaderMaterial.new()
	mat.shader=SH
	mat.set_shader_parameter("tubo",tubo)
	mat.set_shader_parameter("verso",q.verso)
	mat.set_shader_parameter("fumo",FUMO)
	mat.set_shader_parameter("fog_map",mappa.fog_tex)
	mat.set_shader_parameter("map_size",Vector2(mappa.dimensione))
	var n := MultiMeshInstance3D.new()
	n.multimesh=mm
	n.material_override=mat
	n.position=p+q.verso*0.025
	n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.custom_aabb=AABB(Vector3(-3,-2,-3),Vector3(6,5,6))
	add_child(n)
	getti.append({n=n,box=q.box,eta=0.0,durata=11.0 if tubo else 1.35})
	set_process(true)

func _via(i: int) -> void:
	getti[i].n.visible=false
	getti[i].n.queue_free()
	getti.remove_at(i)

func _ripristina(i: int) -> void:
	var g: Dictionary=guasti[i]
	if not _spento(i):
		for l in g.maschere:
			if is_instance_valid(l): l.light_cull_mask=g.maschere[l]
	if is_instance_valid(g.segno):
		g.segno.visible=false
		g.segno.queue_free()
	guasti.erase(i)

func pulisci() -> void:
	var varia := not guasti.is_empty()   # a partita nuova l'atmosfera puo non avere ancora le sue luci
	for i in guasti.keys(): _ripristina(i)
	while not getti.is_empty(): _via(getti.size()-1)
	set_process(false)
	if varia and is_inside_tree(): get_tree().call_group("atmosfera","segui_luci")

func _process(dt: float) -> void:
	if not acceso.call():
		pulisci()
		return
	for i in range(getti.size()-1,-1,-1):
		var f := getti[i]
		f.eta+=dt
		if f.eta>=f.durata: _via(i)
		else: f.n.material_override.set_shader_parameter("eta",f.eta)
	var varia := false
	for i in guasti.keys():
		var g: Dictionary=guasti[i]
		if _spento(i):
			g.spento=true
			continue
		if g.spento:
			_ripristina(i)
			varia=true
			continue
		g.eta+=dt
		var t: float=g.eta
		var visibile: bool=fonte._udibile(g.p)
		g.segno.visible=visibile
		for j in mini(2,g.luci.size()):
			var l: Light3D=g.luci[j]
			if not is_instance_valid(l) or not g.maschere.has(l): continue
			var buio: bool=visibile and ((t>0.08 and t<0.39) or (t>0.76 and g.grado>=2 and j==0))
			var mask: int=0 if buio else g.maschere[l]
			if l.light_cull_mask!=mask:
				l.light_cull_mask=mask
				varia=true
	if varia: get_tree().call_group("atmosfera","segui_luci")
	if guasti.is_empty() and getti.is_empty(): set_process(false)
