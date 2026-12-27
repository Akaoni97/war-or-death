extends SceneTree
class Campo extends Node3D:
	signal traccia(da:Vector3,a:Vector3)
	signal scoppiato(p:Vector3)
	signal intero()
	var _muri:Array[AABB]=[]
	var mappa:Node3D
	var dimensione:=Vector2i(24,18)
	var fog_tex:Texture2D
	var impianti:Array=[]
	var visto:=true
	func _udibile(_p): return visto

var attivo:=true
func _initialize(): call_deferred("prova")
func prova():
	var b:=Campo.new()
	root.add_child(b)
	b.mappa=b
	var r:=preload("res://effetti/residui.gd").new()
	b.add_child(r)
	b.intero.connect(r.pulisci)
	r.prepara(null,Vector2(24,18),func():return attivo)
	var a:Node3D=r.aria
	var p:=Vector3(3,0,4)
	b.visto=false
	b.scoppiato.emit(p)
	assert(a.nubi.is_empty())
	b.visto=true
	r.fusto(p+Vector3.RIGHT*2)
	r._process(2.0)
	b._muri.append(AABB(Vector3(4,0,2),Vector3(0.12,0.92,4)))
	assert(is_equal_approx(a.libero(p+Vector3.UP*0.42,Vector2.RIGHT,3.2),1.0))
	b.scoppiato.emit(p)
	b.scoppiato.emit(p)
	assert(a.nubi.size()==1)
	assert(r.fuochi[0].mat.get_shader_parameter("urto")==Vector3.ZERO)
	b._muri.clear()
	b.scoppiato.emit(p)
	assert(r.fuochi[0].mat.get_shader_parameter("urto").x>0)
	for i in 12: b.scoppiato.emit(Vector3(i,0,8))
	assert(a.nubi.size()==4 and a.get_child_count()==4)
	a._process(14.1)
	assert(a.nubi.is_empty() and not a.is_processing())
	r._process(70.0)
	assert(r.fuochi[0].fx.multimesh.instance_count==23)
	r.fusto(p+Vector3.RIGHT*2)
	r._process(0.1)
	assert(r.fuochi[0].fx.multimesh.instance_count==44)
	b.scoppiato.emit(p)
	attivo=false
	a._process(0.1)
	assert(a.nubi.is_empty())
	b.intero.emit()
	assert(r.fuochi.is_empty())
	var d:=preload("res://effetti/distacco.gd").new()
	root.add_child(d)
	d.prepara(null,Vector2(24,18))
	for i in 35: d.fusto(p)
	assert(d.getti.size()==12 and d.get_child_count()==12)
	d._process(2.0)
	d._getto(p,Vector3.LEFT,0,0.4)
	assert(d.getti[0].material_override.get_shader_parameter("eta")==0.0)
	assert(d.getti[0].multimesh.instance_count==11)
	d.pulisci()
	assert(d.riserva.liberi.size()==12)
	print("BE022 + BE023 OK")
	quit()
