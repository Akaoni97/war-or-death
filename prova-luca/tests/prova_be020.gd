extends SceneTree
# Usare una GPU per verificare anche la compilazione dello shader delle casse forate.
func _initialize(): call_deferred("prova")
func prova():
	var materiale:=ShaderMaterial.new()
	materiale.shader=Danni._legno_che_si_rompe(load("res://mappe/uber.gdshader"))
	materiale.set_shader_parameter("deposito",true)
	materiale.set_shader_parameter("grana",load("res://mappe/magazzino_grana.png"))
	materiale.set_shader_parameter("marcature",load("res://mappe/marcature.png"))
	var n:=MeshInstance3D.new()
	n.mesh=load("res://mappe/modelli/p_cassa_m.res")
	n.material_override=materiale
	root.add_child(n)
	n.set_instance_shader_parameter("officina",1.0)
	n.set_instance_shader_parameter("carbonizzato",Vector4(0.0,0.5,0.4,0.32))
	n.set_instance_shader_parameter("scavo0",Vector4(0.2,0.4,0.39,0.14))
	var cam:=Camera3D.new()
	root.add_child(cam)
	cam.position=Vector3(1,1.5,2)
	cam.look_at(Vector3(0,0.4,0))
	root.add_child(DirectionalLight3D.new())
	await create_timer(0.32).timeout
	assert(materiale.shader.code.contains("scavato"))
	assert(n.get_instance_shader_parameter("officina")==1.0)
	print("BE020 OK")
	quit()