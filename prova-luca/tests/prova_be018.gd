extends SceneTree
var acceso := true

func _initialize(): call_deferred("verifica")

func verifica():
	var d := preload("res://effetti/residui.gd").new()
	root.add_child(d)
	d.prepara(null,Vector2(24,18),func():return acceso)
	var n := MeshInstance3D.new()
	n.mesh = BoxMesh.new()
	root.add_child(n)
	var r := {nodo=n,nome="p_cassa_m",pos=Vector3.UP,normale=Vector3.LEFT,cosa="legno"}
	d.inizia()
	d.investi(r,0.12)
	d.accendi()
	assert(d.fuochi.is_empty())
	d.inizia()
	for i in 26: d.investi(r,0.65)
	d.accendi()
	assert(d.fuochi.size()==1)
	d._process(15.0)
	n.position.x += 1.0
	d._process(0.1)
	assert(d.fuochi[0].fx.global_position.x>0.95)
	var prima: float = d.fuochi[0].raggio
	d.investi(r,0.6)
	d.accendi()
	d._process(0.1)
	assert(d.fuochi[0].raggio>=prima)
	n.hide()
	d._process(0.1)
	assert(d.fuochi.is_empty())
	for i in 32: d.fusto(Vector3.RIGHT*i)
	assert(d.fuochi.size()==8)
	d._process(91.0)
	assert(d.fuochi.is_empty())
	d.fusto(Vector3.ZERO)
	acceso=false
	d._process(0.1)
	assert(d.fuochi.is_empty() and d.tracce.is_empty())
	d.fusto(Vector3.ZERO)
	assert(d.fuochi.is_empty())
	acceso=true
	d.fusto(Vector3.ONE)
	d.pulisci()
	assert(not d.is_processing() and d.fuochi.is_empty())
	print("BE018 OK")
	quit()