extends Node3D
## Polvere sollevata dall'onda, pulviscolo sospeso e ricaduta. Solo eventi visivi.
const SH:=preload("res://effetti/aria.gdshader")
const FUMO:=preload("res://effetti/texture/fumo.png")
const MAX_NUBI:=4
const SETTORI:=16
var fonte:Node3D
var attivo:Callable
var nubi:Array[Dictionary]=[]
var riserva:=preload("res://effetti/riserva_fx.gd").new()
var tempo:=0.0

func prepara(d:Node3D,abilitato:Callable) -> void:
	fonte=d
	attivo=abilitato
	d.scoppiato.connect(sollevata)
	d.intero.connect(pulisci)
	set_process(false)

func vento() -> Vector2:
	return Vector2(0.63+0.17*sin(tempo*0.49),-0.18+0.25*sin(tempo*0.31))

func libero(da:Vector3,verso:Vector2,raggio:float) -> float:
	if not "_muri" in fonte: return raggio
	return _distanza(da,verso,raggio,fonte._muri)

func _distanza(da:Vector3,verso:Vector2,raggio:float,muri:Array) -> float:
	var a:=da+Vector3(verso.x,0,verso.y)*raggio
	var distanza:=raggio
	for b:AABB in muri:
		if b.position.y>da.y or b.end.y<da.y: continue
		var p:Variant=b.intersects_segment(da,a)
		if p!=null: distanza=minf(distanza,da.distance_to(p))
	return distanza

func sollevata(pos:Vector3) -> void:
	if not attivo.call() or not fonte._udibile(pos): return
	for g in nubi:
		if g.p.distance_squared_to(pos)<0.49 and g.eta<0.44: return
	if nubi.size()>=MAX_NUBI: _fine(0)
	var n:=riserva.prendi(self,SH,AABB(Vector3(-4,-0.5,-4),Vector3(8,4,8)))
	# La lunghezza utile di ogni raggio si calcola una volta, sulla muratura attuale.
	var mm:MultiMesh=n.multimesh
	if mm==null:
		mm=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.use_custom_data=true
		mm.mesh=riserva.piano
		mm.instance_count=SETTORI*4
		for i in mm.instance_count: mm.set_instance_transform(i,Transform3D.IDENTITY)
		n.multimesh=mm
	var rng:=RandomNumberGenerator.new()
	rng.seed=hash(pos)+int(tempo*10.0)
	var vicini:Array[AABB]=[]
	var centro:=pos+Vector3.UP*0.38
	if "_muri" in fonte:
		var intorno:=AABB(centro-Vector3(3.21,0.01,3.21),Vector3(6.42,0.02,6.42))
		for b:AABB in fonte._muri:
			if intorno.intersects(b): vicini.append(b)
	var chiuso:=0.0
	for i in SETTORI:
		var a:=(i+0.5)/SETTORI
		var dir:=Vector2.from_angle(a*TAU)
		var d:=_distanza(centro,dir,3.2,vicini)
		chiuso+=1.0-d/3.2
		for j in 4:
			mm.set_instance_custom_data(i+j*SETTORI,Color(a,clampf((d-0.12)/3.2,0.0,1.0),rng.randf(),float(j)/4.0))
	var mat:ShaderMaterial=n.material_override
	mat.set_shader_parameter("map_size",Vector2(fonte.mappa.dimensione))
	mat.set_shader_parameter("fog_map",fonte.mappa.fog_tex)
	mat.set_shader_parameter("fumo",FUMO)
	mat.set_shader_parameter("corrente",vento())
	mat.set_shader_parameter("chiuso",chiuso/SETTORI)
	mat.set_shader_parameter("eta",0.0)
	n.position=pos
	n.visible=true
	nubi.append({n=n,p=pos,eta=0.0})
	set_process(true)

func _fine(i:int) -> void:
	riserva.lascia(nubi[i].n)
	nubi.remove_at(i)

func pulisci() -> void:
	while not nubi.is_empty(): _fine(nubi.size()-1)
	tempo=0.0
	set_process(false)

func _process(dt:float) -> void:
	if not attivo.call():
		pulisci()
		return
	tempo+=dt
	for i in range(nubi.size()-1,-1,-1):
		var g:=nubi[i]
		g.eta+=dt
		if g.eta>=14.0:
			_fine(i)
			continue
		g.n.material_override.set_shader_parameter("eta",g.eta)
	if nubi.is_empty(): set_process(false)
