extends Node3D
## BE-030/031. Reazioni locali puramente visive, senza timer esterni.
const SH:=preload("res://effetti/ricadute.gdshader")
const FUMO:=preload("res://effetti/texture/fumo.png")
const MAX_NUVOLE:=10
const MAX_CODE:=8
const MAX_MOTI:=8
var dopo := preload("res://effetti/dopobattaglia.gd").new()
var soffitto := preload("res://effetti/soffitto.gd").new()
var mappa:Node3D
var rottami:Node3D
var suoni:Node
var attivo:Callable
var visto:Callable
var ostacolo:Callable
var attese:Array[Dictionary]=[]
var moti:Array[Dictionary]=[]
var nuvole:Array[MultiMeshInstance3D]=[]
var riserva:Array[MultiMeshInstance3D]=[]
var tempo:=0.0
var prossimo:=0.0
var fine_urti:=0.0
var origine:=Vector3.ZERO
var rng:=RandomNumberGenerator.new()

func prepara(m:Node3D,r:Node3D,a:Node,abilita:Callable,visibile:Callable,tra:Callable) -> void:
	mappa=m
	rottami=r
	suoni=a
	attivo=abilita
	visto=visibile
	ostacolo=tra
	add_child(dopo)
	dopo.prepara(m,r,abilita,visibile,_libero)
	r.urto.connect(_urto)
	set_process(false)

func _libero(da:Vector3,a:Vector3) -> bool:
	var colpo:Dictionary=ostacolo.call(da,a)
	return colpo.is_empty() or a.distance_squared_to(colpo.pos)<0.0025

func _moto(n:Node3D,via:Vector3,lampada:bool) -> void:
	if via.length_squared()<0.000001: return
	for q in moti:
		if q.n==n:
			q.t=0.0
			q.v=via
			return
	if moti.size()>=MAX_MOTI:return
	moti.append({n=n,base=n.position,t=0.0,v=via,lampada=lampada})

func _ambiente(pos:Vector3) -> void:
	var da:=pos+Vector3.UP*0.42
	var porte:Node=mappa.get_meta("porte_be031",null) if mappa.has_meta("porte_be031") else null
	if is_instance_valid(porte):
		for o in porte.chiuse_be031():
			var p:Vector3=o.nodo.position+Vector3.UP*0.48
			var d:=p.distance_to(da)
			if d>2.45 or not visto.call(p) or not _libero(da,p):continue
			var verso:Vector3=o.nodo.basis.z
			if verso.dot(p-da)<0:verso=-verso
			_moto(o.nodo,verso*(0.032-0.01*d),false)
			if d>1.75 or not is_instance_valid(o.vetro) or not o.vetro.visible:continue
			var rotto:bool=d<1.12 or o.lustro.get_shader_parameter("crepe")==1.0
			if not o.vetro.has_meta("prima_be031"):
				o.vetro.set_meta("prima_be031",1.0 if o.lustro.get_shader_parameter("crepe")==1.0 else 0.0)
			o.lustro.set_shader_parameter("crepe",1.0)
			suoni.prenota("vetro",p,0.09,rotto)
			if not rotto:continue
			o.saltato_be031=true
			o.vetro.visible=false
			var centro:Vector3=mappa.to_local(o.vetro.global_position)
			for i in 9:
				var v:Vector3=verso*rng.randf_range(0.5,2.1)+Vector3.UP*rng.randf_range(-0.2,1.3)+o.nodo.basis.x*rng.randf_range(-1.2,1.2)
				rottami.lancia("coccio",Vector3(.048,.014,.078),Color("b8d5d6"),Transform3D(Basis.IDENTITY,centro+verso*.08),v,Vector3(i,7,-4))
	var luci:=0
	for n in mappa.get_children():
		if not n is OmniLight3D or not n.visible or n.light_energy<=0.0:continue
		var via:Vector3=n.position-pos
		if via.y<2.0 or via.y>3.5:continue
		via.y=0.0
		if via.length()>3.25 or not visto.call(n.position) or not _libero(da,da+via):continue
		if via.length()<0.05:via=Vector3.RIGHT*0.05
		_moto(n,via.normalized()*(0.23-0.05*via.length()),true)
		luci+=1
		if luci>=2:break

func scoppio(pos:Vector3,fronti:Array) -> void:
	if not attivo.call() or not visto.call(pos):return
	set_process(true)
	origine=pos
	fine_urti=tempo+4.0
	dopo.scoppio(pos)
	_ambiente(pos)
	soffitto.scoppio(self,pos,fronti)
	_nube(pos+Vector3.UP*0.045,true,1.0)
	var presi:=0
	var elenco:=fronti.duplicate()
	elenco.sort_custom(func(a,b):return a.peso>b.peso)
	for q in elenco:
		var r:Dictionary=q.urto
		if q.peso<0.13 or not r.get("scavato",false) or not r.has("limiti"):continue
		if absf(r.normale.y)>0.1 or not visto.call(r.pos):continue
		_accoda(r.pos,r.normale,r.limiti,q.peso)
		presi+=1
		if presi>=3:break

func _accoda(p:Vector3,n:Vector3,b:AABB,peso:float) -> void:
	for q in attese:
		if q.b==b and q.n==n:return
	if attese.size()>=MAX_CODE:return
	p.y=clampf(p.y,b.position.y+.16,b.end.y-.14)
	attese.append({p=p,n=n,b=b,peso=peso,fase=0,quando=tempo+rng.randf_range(.24,.48)})
	set_process(true)

func varco(b:AABB) -> void:
	if dopo.voli != null: dopo.varco(b)
	for i in range(attese.size()-1,-1,-1):
		if attese[i].b==b:attese.remove_at(i)

func _stacca(q:Dictionary) -> void:
	var n:Vector3=q.n
	var lato:=n.cross(Vector3.UP)
	var p:Vector3=q.p+lato*rng.randf_range(-.096,.096)+Vector3.UP*rng.randf_range(-.04,.10)
	p=p.clamp(q.b.position,q.b.end)+n*.06
	if not visto.call(p):return
	var fase:int=q.fase
	var pieno:=fase==1
	if pieno and q.peso > .48: dopo.scheggia(p-n*.06,n,q.b)
	if pieno:p.y=minf(q.b.end.y-.12,p.y+.13)
	_nube(p,false,1.36 if pieno else .84)
	if fase>0:suoni.prenota("muro",p,.075,pieno)
	for i in (4 if pieno else 2):
		var blocco:=pieno and i==0
		var s:float=rng.randf_range(.025,.069)*(0.85+q.peso*.36)
		var g:=Vector3(.134,.063,.071) if blocco else Vector3(s,.36*s,1.12*s)
		var c:=Color("784c3c") if blocco else Color("afa190").darkened(rng.randf_range(0,.35))
		var v:=n*rng.randf_range(.23,.72)+lato*rng.randf_range(-.47,.47)+Vector3.DOWN*.18
		var t:=Transform3D(Basis(lato,Vector3.UP,-n),p+lato*.027*i)
		rottami.lancia("sasso",g,c,t,v,lato*rng.randf_range(-6,6)+Vector3.UP*2.7)

func _urto(forma:String,p:Vector3,forza:float,misura:float) -> void:
	if tempo>=fine_urti or tempo<prossimo or forza<1.9 or misura<.055:return
	if forma not in ["sasso","asse","piastra","scatola"] or p.distance_squared_to(origine)>12.25:return
	if not attivo.call() or not visto.call(p):return
	prossimo=tempo+.19
	_nube(p,false,clampf(forza*.13,.38,.72))

func _nube(p:Vector3,onda:bool,peso:float) -> void:
	if nuvole.size()>=MAX_NUVOLE:return
	var n:MultiMeshInstance3D
	if riserva.is_empty():
		n=MultiMeshInstance3D.new()
		n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.custom_aabb=AABB(Vector3(-3,-1,-3),Vector3(6,3,6))
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.use_custom_data=true
		mm.mesh=QuadMesh.new()
		mm.instance_count=64
		for i in 64:mm.set_instance_transform(i,Transform3D.IDENTITY)
		n.multimesh=mm
		var shader:=ShaderMaterial.new()
		shader.shader=SH
		shader.set_shader_parameter("fog_map",mappa.fog_tex)
		shader.set_shader_parameter("dimensione",Vector2(mappa.dimensione))
		shader.set_shader_parameter("fumo",FUMO)
		n.material_override=shader
		add_child(n)
	else:n=riserva.pop_back()
	n.position=p
	var mat:ShaderMaterial=n.material_override
	mat.set_shader_parameter("eta",0.0)
	mat.set_shader_parameter("onda",onda)
	mat.set_shader_parameter("peso",peso)
	n.set_meta("eta",0.0)
	n.multimesh.visible_instance_count=64 if onda else 16
	var fase:=rng.randf()*TAU
	for i in 16:
		var via:=Vector3.RIGHT.rotated(Vector3.UP,fase+TAU*i/16.0)
		var raggio:=rng.randf_range(1.48,2.2) if onda else rng.randf_range(.02,.18)
		if onda:
			var hit:Dictionary=ostacolo.call(p,p+via*raggio)
			if not hit.is_empty():raggio=maxf(0.0,p.distance_to(hit.pos)-.14)
		for j in (4 if onda else 1):
			var v:=via*raggio*rng.randf_range(.62,1.0)
			n.multimesh.set_instance_custom_data(i+16*j,Color(v.x,v.z,rng.randf(),rng.randf()))
	n.visible=true
	nuvole.append(n)
	set_process(true)

func _riponi(i:int) -> void:
	var n:=nuvole[i]
	n.visible=false
	riserva.append(n)
	nuvole.remove_at(i)

func _process(dt:float) -> void:
	if not attivo.call():
		pulisci(false)
		return
	tempo+=dt
	soffitto.avanza(self,dt)
	for i in range(moti.size()-1,-1,-1):
		var q:=moti[i]
		q.t+=dt
		var t:float=q.t
		if not is_instance_valid(q.n):
			moti.remove_at(i)
			continue
		if t>(2.65 if q.lampada else .42) or not visto.call(q.base):
			q.n.position=q.base
			moti.remove_at(i)
			continue
		var f:=sin(t*6.8)*exp(-1.35*t) if q.lampada else sin(t*69.0)*exp(-10*t)
		q.n.position=q.base+q.v*f
	for i in range(attese.size()-1,-1,-1):
		var q:=attese[i]
		if q.quando>tempo:continue
		if not visto.call(q.p):
			attese.remove_at(i)
			continue
		_stacca(q)
		q.fase+=1
		if q.fase==3:attese.remove_at(i)
		else:q.quando=tempo+rng.randf_range(1.38,1.63) if q.fase==1 else tempo+rng.randf_range(.86,1.22)
	for i in range(nuvole.size()-1,-1,-1):
		var n:=nuvole[i]
		var t:=float(n.get_meta("eta"))+dt
		if t>1.6:
			_riponi(i)
			continue
		n.set_meta("eta",t)
		n.material_override.set_shader_parameter("eta",t)
	if attese.is_empty() and moti.is_empty() and nuvole.is_empty() and tempo>=fine_urti:set_process(false)

func pulisci(ripristina:=true) -> void:
	if ripristina and is_instance_valid(mappa) and mappa.has_meta("porte_be031"):
		var porte:Node=mappa.get_meta("porte_be031")
		if is_instance_valid(porte):porte.ripristina_be031()
	for q in moti:
		if is_instance_valid(q.n):q.n.position=q.base
	if is_instance_valid(dopo): dopo.pulisci()
	soffitto.pulisci()
	moti.clear()
	attese.clear()
	while not nuvole.is_empty():_riponi(nuvole.size()-1)
	tempo=0.0
	prossimo=0.0
	fine_urti=0.0
	set_process(false)

func _exit_tree() -> void:
	pulisci(false)
