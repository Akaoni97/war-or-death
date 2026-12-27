extends Node3D
## BE-044/045. Elementi scenici locali, nessuna collisione di gioco.
const ACQUA := preload("res://effetti/perdita.gdshader")
const POZZA := preload("res://effetti/bagnato.gdshader")
const FERRO := preload("res://effetti/condotta.gdshader")
# Solo pareti libere: i cartelli di Dettagli (uscita, estintore, divieto) non si coprono.
const TRATTI := [
	[8.5,3.0,Vector3.BACK,false],[9.5,3.0,Vector3.BACK,true],
	[7.0,11.5,Vector3.RIGHT,true],[7.0,12.5,Vector3.RIGHT,false],
	[11.0,10.5,Vector3.LEFT,false],[11.0,11.5,Vector3.LEFT,true]]
var fonte: Node3D
var attivo: Callable
var fumo: Texture2D
var tratti: Array[Dictionary] = []
var verifica := 0.0

func prepara(d: Node3D, acceso: Callable, tex: Texture2D) -> void:
	fonte=d
	attivo=acceso
	fumo=tex
	var modelli := [_modello(false),_modello(true)]
	var mat := _materiale(FERRO)
	for a in TRATTI:
		var parete := Vector3(a[0],.57,a[1])
		var via: Vector3 = a[2]
		var n := MeshInstance3D.new()
		n.mesh=modelli[int(a[3])]
		n.material_override=mat
		n.position=parete+via*.146
		n.basis=Basis(Vector3.UP.cross(via),Vector3.UP,via)
		n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.visible=false
		add_child(n)
		var s := Vector3(.94,.15,.14) if via.z!=0 else Vector3(.14,.15,.94)
		var valvola := n.position + via*.105
		tratti.append({n=n,p=parete,v=via,calda=a[3],box=AABB(n.position-s*.5,s),ruota=AABB(valvola-Vector3.ONE*.094,Vector3.ONE*.188),eta=20.,getto=null,pozza=null,forza=0.,ferita=null})
	d.traccia.connect(_traccia)
	d.scoppiato.connect(_scoppio)
	d.intero.connect(pulisci)

func _materiale(sh: Shader) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader=sh
	mat.set_shader_parameter("fog_map",fonte.mappa.fog_tex)
	return mat

# Un'unica mesh condivisa per finitura. Raccordi, flange, bulloni e volantino.
func _cil(s: SurfaceTool, a: Vector3, b: Vector3, r: float, c: Color, lati:=12) -> void:
	var z := (b-a).normalized()
	var x := z.cross(Vector3.UP if absf(z.y)<.9 else Vector3.RIGHT).normalized()
	s.set_color(c)
	for i in lati:
		var u := x.rotated(z,TAU*i/lati)
		var v := x.rotated(z,TAU*(i+1)/lati)
		for j in [0,1,2,2,1,3]:
			var normal: Vector3 = u if j<2 else v
			s.set_normal(normal)
			s.add_vertex((a if j%2==0 else b)+normal*r)
		for p in [a,a+u*r,a+v*r]:
			s.set_normal(-z)
			s.add_vertex(p)
		for p in [b,b+v*r,b+u*r]:
			s.set_normal(z)
			s.add_vertex(p)

func _modello(calda: bool) -> ArrayMesh:
	var s:=SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ferro:=Color("535860").srgb_to_linear()
	var chiaro:=Color("b8ad96").srgb_to_linear()
	var vernice:=Color("d89632" if calda else "397899").srgb_to_linear()
	var rosso:=Color("c43821").srgb_to_linear()
	var x:=Vector3.RIGHT
	var z:=Vector3.BACK
	_cil(s,-x*.43,x*.43,.047,vernice,18)
	_cil(s,-x*.083,x*.083,.069,ferro)
	for k in [-1.,1.]:
		var a:Vector3=x*k
		_cil(s,a*.084,a*.103,.088,chiaro)
		_cil(s,a*.108,a*.129,.083,ferro)
		_cil(s,a*.33,a*.347,.049,chiaro)
		_cil(s,a*.415,a*.453,.061,ferro)
		_cil(s,a*.435-z*.012,a*.435-z*.094,.049,ferro)
		_cil(s,a*.435-z*.075,a*.435-z*.094,.065,ferro)
		_cil(s,a*.451,a*.477,.044,ferro)
		for i in 6:
			var p:=z.rotated(x,i*TAU/6.)*.07
			_cil(s,p+a*.128,p+a*.14,.009,chiaro,6)
	_cil(s,z*.032,z*.148,.021,chiaro)
	for i in 20:
		var a:=x.rotated(z,TAU*i/20.)*.086
		var b:=x.rotated(z,TAU*(i+1)/20.)*.086
		_cil(s,z*.145+a,z*.145+b,.009,rosso,7)
		if i%5==0:_cil(s,z*.145,z*.145+a,.006,rosso,6)
	_cil(s,z*.141,z*.162,.016,chiaro,6)
	s.index()
	return s.commit()

func _esiste(q: Dictionary) -> bool:
	for muro: AABB in fonte._muri:
		if muro.has_point(q.p):return true
	return false

func _libero(da: Vector3, p: Vector3) -> bool:
	var r: Dictionary=fonte.ostacolo(da,p)
	return r.is_empty() or r.pos.distance_to(p)<.025

func _traccia(da: Vector3, a: Vector3) -> void:
	if not attivo.call() or da.is_equal_approx(a):return
	var preso:Dictionary={}
	var vicino:=INF
	var p:=Vector3.ZERO
	for q in tratti:
		if (a-da).dot(q.v)>=0.:continue
		for b:AABB in [q.box,q.ruota]:
			var hit:Variant=b.intersects_segment(da,a)
			if hit==null or da.distance_squared_to(hit)>=vicino:continue
			p=hit
			preso=q
			vicino=da.distance_squared_to(p)
	if not preso.is_empty() and _libero(da,p):_rompi(preso,p,false)

func _scoppio(pos:Vector3) -> void:
	if not attivo.call():return
	var da:=pos+Vector3.UP*.45
	for q in tratti:
		var p:Vector3=q.n.position+q.v*.06
		if da.distance_squared_to(p)>3.24 or (da-p).dot(q.v)<=0.:continue
		if _libero(da,p):_rompi(q,p,true)

func _rompi(q:Dictionary,p:Vector3,forte:bool) -> void:
	if not _esiste(q) or not fonte._udibile(p):return
	if q.eta<.14 and not forte:return
	q.forza=1.0 if forte or q.forza>0. else .66
	var x:Vector3=q.n.basis.x
	var dx:=clampf(x.dot(p-q.n.position),-.44,.44)
	var origine:Vector3=q.n.position+x*dx+q.v*(.164 if absf(dx)<.1 else .054)
	if q.ferita==null:
		q.ferita=origine
		var foro:=MeshInstance3D.new()
		foro.mesh=SphereMesh.new()
		foro.mesh.radius=.5
		foro.mesh.height=1.
		foro.material_override=_materiale(FERRO)
		foro.material_override.set_shader_parameter("buco",true)
		q.n.add_child(foro)
		foro.position=q.n.to_local(origine)
		foro.scale=Vector3(.048,.033,.026)
	origine=q.ferita
	if q.pozza!=null:
		q.bagnato=lerpf(q.get("bagnato",0.),1.,smoothstep(0.,5.8,q.eta-.35))
	q.eta=0.
	if q.getto==null:
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.use_custom_data=true
		mm.mesh=QuadMesh.new()
		mm.instance_count=58 if q.calda else 148
		var rng:=RandomNumberGenerator.new()
		rng.seed=hash(q.p)
		for i in mm.instance_count:
			mm.set_instance_transform(i,Transform3D.IDENTITY)
			mm.set_instance_custom_data(i,Color(rng.randf(),rng.randf(),rng.randf(),float(i)/mm.instance_count))
		var n:=MultiMeshInstance3D.new()
		n.multimesh=mm
		n.custom_aabb=AABB(Vector3(-2,-1,-2),Vector3(4,4,4))
		n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.position=origine
		n.material_override=_materiale(ACQUA)
		n.material_override.set_shader_parameter("fumo",fumo)
		n.material_override.set_shader_parameter("vapore",q.calda)
		n.material_override.set_shader_parameter("via",q.v)
		add_child(n)
		q.getto=n
	var distanza:=.91
	var da:=Vector3(origine.x,.12,origine.z)
	var hit:Dictionary=fonte.ostacolo(da,da+q.v*1.12)
	if not hit.is_empty():distanza=clampf(da.distance_to(hit.pos)-.14,.06,.91)
	q.getto.material_override.set_shader_parameter("portata",distanza*q.forza)
	q.getto.material_override.set_shader_parameter("eta",0.)
	if not q.calda:
		if q.pozza==null:
			var n:=MeshInstance3D.new()
			n.mesh=PlaneMesh.new()
			n.mesh.size=Vector2(1.05,1.48)
			n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			n.material_override=_materiale(POZZA)
			n.position=da-Vector3.UP*.113+q.v*.62
			n.basis=q.n.basis
			add_child(n)
			q.pozza=n
			n.material_override.set_shader_parameter("origine",origine)
		q.pozza.material_override.set_shader_parameter("iniziale",q.get("bagnato",0.))
		q.pozza.material_override.set_shader_parameter("portata",distanza*q.forza)
		q.pozza.material_override.set_shader_parameter("eta",0.)

func _via(q:Dictionary,k:String) -> void:
	if q[k]!=null:
		q[k].visible=false
		q[k].queue_free()
		q[k]=null

func _reset(q:Dictionary) -> void:
	_via(q,"getto")
	_via(q,"pozza")
	if q.ferita!=null:
		for n in q.n.get_children():
			n.visible=false
			n.queue_free()
	q.ferita=null
	q.bagnato=0.
	q.forza=0.
	q.eta=20.

func pulisci() -> void:
	for q in tratti:_reset(q)
	verifica=0.

func _process(dt:float) -> void:
	verifica-=dt
	var controlla:=verifica<=0.
	if controlla:verifica=.14
	for q in tratti:
		if controlla:
			q.n.visible=attivo.call() and _esiste(q)
			if not q.n.visible and q.ferita!=null:_reset(q)
		if q.getto==null:continue
		q.eta+=dt
		q.getto.material_override.set_shader_parameter("eta",q.eta)
		if q.pozza!=null:q.pozza.material_override.set_shader_parameter("eta",q.eta)
		if q.eta>=11.:_via(q,"getto")
