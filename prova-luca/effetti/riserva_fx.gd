extends RefCounted
## Nodi locali al proprietario. I materiali sono privati, i gruppi di particelle immutabili.
var liberi: Array[MultiMeshInstance3D]=[]
var modelli: Dictionary={}
var piano:=QuadMesh.new()

func prendi(padre: Node3D, shader: Shader, area: AABB) -> MultiMeshInstance3D:
	if not liberi.is_empty(): return liberi.pop_back()
	var n:=MultiMeshInstance3D.new()
	n.visible=false
	n.custom_aabb=area
	n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat:=ShaderMaterial.new()
	mat.shader=shader
	n.material_override=mat
	padre.add_child(n)
	return n

func lascia(n: MultiMeshInstance3D) -> void:
	n.visible=false
	liberi.append(n)

func modello(quanti:int, seme:int, primo:=0, fine:=-1) -> MultiMesh:
	var ultimo:=quanti if fine<0 else fine
	var chiave:=Vector4i(quanti,seme,primo,ultimo)
	if modelli.has(chiave): return modelli[chiave]
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_custom_data=true
	mm.mesh=piano
	mm.instance_count=ultimo-primo
	var rng:=RandomNumberGenerator.new()
	rng.seed=3419+seme*2131+quanti
	for i in ultimo:
		var col:=Color(rng.randf(),rng.randf(),rng.randf(),float(i)/quanti)
		if i<primo: continue
		mm.set_instance_transform(i-primo,Transform3D.IDENTITY)
		mm.set_instance_custom_data(i-primo,col)
	modelli[chiave]=mm
	return mm
