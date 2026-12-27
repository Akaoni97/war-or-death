extends Node3D
## BE-017. Solo effetti visivi. Nessun nuovo evento di danno.
const SH := preload("res://effetti/distacco.gdshader")
const FUMO := preload("res://effetti/texture/fumo.png")
const MAX_GETTI := 12
var getti: Array[MultiMeshInstance3D] = []
var rng := RandomNumberGenerator.new()
var nebbia: Texture2D
var dimensione: Vector2
var quad := QuadMesh.new()

func prepara(fog: Texture2D, size: Vector2) -> void:
	nebbia = fog
	dimensione = size
	rng.randomize()
	set_process(false)

func pulisci() -> void:
	for n in getti:
		n.visible = false
		n.queue_free()
	getti.clear()
	set_process(false)

func _process(dt: float) -> void:
	for i in range(getti.size()-1,-1,-1):
		var n := getti[i]
		var t := float(n.get_meta("eta"))+dt
		if t >= 1.65:
			n.queue_free()
			getti.remove_at(i)
		else:
			n.set_meta("eta",t)
			n.material_override.set_shader_parameter("eta",t)
	if getti.is_empty(): set_process(false)

func fusto(pos: Vector3) -> void:
	_getto(pos+Vector3.UP*0.49,Vector3.UP,3,1.0)

func frantuma(fronti: Array, rottami: Node3D) -> void:
	fronti.sort_custom(func(a,b): return a.peso>b.peso)
	var conta := 0
	for voce in fronti:
		if conta >= 5 or getti.size() >= MAX_GETTI: break
		var r: Dictionary = voce.urto
		if voce.peso < 0.13 or r.get("nome","")=="p_barile_m": continue
		var tipo := 0
		match r.cosa:
			"legno": tipo = 1
			"metallo": tipo = 2
			"muro": tipo = 0
			_: continue
		conta += 1
		var peso := clampf(voce.peso,0.0,1.0)
		var dir: Vector3 = r.normale
		var punto: Vector3 = r.pos+dir*0.085
		_getto(punto,dir,tipo,peso)
		if peso < 0.35: continue
		var forma := ["sasso","scheggia","lamiera"][tipo] as String
		var colore: Color = [Color("988472"),Color("aa7241"),Color("534c43")][tipo]
		for i in (3 if tipo==0 else 2):
			var s := rng.randf_range(0.06,0.14)*(0.55+peso)
			var g := Vector3(s,s*0.68,s*0.86)
			if tipo==1: g = Vector3(s*0.42,s*0.24,s*2.35)
			if tipo==2: g = Vector3(s,s*0.17,s*1.35)
			var v := dir*rng.randf_range(0.9,2.1)+Vector3.UP*rng.randf_range(1.7,3.8)
			v += dir.cross(Vector3.UP)*rng.randf_range(-1.6,1.6)
			var p := punto+dir*s+Vector3.UP*(i-1)*0.092
			rottami.lancia(forma,g,colore.darkened(rng.randf()*0.32),Transform3D(Basis.IDENTITY,p),v*(0.6+peso*0.5),Vector3(rng.randf_range(-11,11),5,rng.randf_range(-13,13)))

func _getto(pos: Vector3, dir: Vector3, tipo: int, peso: float) -> void:
	if getti.size() >= MAX_GETTI:
		if tipo!=3: return
		var vecchio: MultiMeshInstance3D = getti.pop_front()
		vecchio.visible = false
		vecchio.queue_free()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = quad
	mm.instance_count = 64 if tipo==3 else (24 if tipo==2 else 11)
	for i in mm.instance_count:
		mm.set_instance_transform(i,Transform3D.IDENTITY)
		mm.set_instance_custom_data(i,Color(rng.randf(),rng.randf(),rng.randf(),float(i)/mm.instance_count))
	var mat := ShaderMaterial.new()
	mat.shader = SH
	var parametri := {"fog_map":nebbia,"map_size":dimensione,"fumo":FUMO,"norma":dir,"tipo":tipo,"peso":peso}
	for nome in parametri: mat.set_shader_parameter(nome,parametri[nome])
	var n := MultiMeshInstance3D.new()
	n.position = pos
	n.multimesh = mm
	n.custom_aabb = AABB(Vector3(-5,-2,-5),Vector3(10,9,10))
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.material_override = mat
	n.set_meta("eta",0.0)
	add_child(n)
	getti.append(n)
	set_process(true)
