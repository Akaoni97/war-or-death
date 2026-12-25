extends SceneTree
## Le immagini delle armi per la scelta prima della partita: stessi modelli e stesso materiale del gioco, senza guanti, su fondo trasparente.
## Scrive interfaccia/armi/*.webp. Serve uno schermo, anche finto: godot --path . -s strumenti/icone_armi.gd [-- nome,nome]
const MISURA := Vector2i(640, 224)
const DOPPIO := 3              # si disegna piu grande e poi si rimpicciolisce: bordi puliti


func _initialize() -> void:
	var a := OS.get_cmdline_user_args(); var scelte := a[0].split(",") if a.size() > 0 else PackedStringArray(Armeria.ARMI.keys()); DirAccess.make_dir_recursive_absolute("res://interfaccia/armi")
	var v := SubViewport.new(); v.size = MISURA * DOPPIO; v.transparent_bg = true; v.own_world_3d = true; v.msaa_3d = Viewport.MSAA_4X; v.render_target_update_mode = SubViewport.UPDATE_ALWAYS; root.add_child(v)
	var e := WorldEnvironment.new(); e.environment = Environment.new(); e.environment.background_mode = Environment.BG_COLOR; e.environment.background_color = Color(0, 0, 0, 0)
	e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.environment.ambient_light_color = Color(0.72, 0.80, 0.95); e.environment.ambient_light_energy = 0.75; e.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC; v.add_child(e)
	var cam := Camera3D.new(); cam.projection = Camera3D.PROJECTION_ORTHOGONAL; v.add_child(cam); cam.current = true; var da := Vector3(-1, 0.16, 0.10).normalized()
	# chiave dall'alto e da davanti, luce fredda da dietro: il ferro nero deve staccare dal fondo scuro
	for q: Array in [[Vector3(-0.9, 1.5, 0.7), Color(1.0, 0.95, 0.87), 2.3], [Vector3(0.5, 1.2, -0.7), Color(0.62, 0.80, 1.0), 2.6], [Vector3(-0.6, -0.8, -0.3), Color(0.70, 0.80, 1.0), 0.5]]:
		var l := DirectionalLight3D.new(); v.add_child(l); l.look_at_from_position(q[0], Vector3.ZERO); l.light_color = q[1]; l.light_energy = q[2]
	var m := Mappa.new(); var mat := m.make_material(Mappa.BLUE, 0.16); mat.set_shader_parameter("fog_on", 0.0); mat.set_shader_parameter("ossa", 1.0); m.free()
	var ossa := Skeleton3D.new(); v.add_child(ossa); var pelle := Skin.new()
	for i in 19: ossa.add_bone("o%d" % i); pelle.add_bind(i, Transform3D.IDENTITY)
	for i in [Scheletro.MANO_S, Scheletro.MANO_D]: ossa.set_bone_pose_scale(i, Vector3.ONE * 0.0001)   # via i guanti
	for n in scelte:
		var q := MeshInstance3D.new(); q.mesh = ArmaInMano.modello(n); q.material_override = mat; q.skin = pelle; ossa.add_child(q); q.skeleton = q.get_path_to(ossa); q.extra_cull_margin = 2.0
		var bb := _ingombro(q.mesh); var mezzo := bb.get_center(); var lunga := bb.size.z; var alta := bb.size.y
		# le corte si vedono piu corte, ma non minuscole
		var spazio := lerpf(0.52, 0.97, clampf(inverse_lerp(0.22, 1.10, lunga), 0.0, 1.0)); cam.size = maxf(lunga / spazio * MISURA.y / MISURA.x, alta / 0.92)
		cam.look_at_from_position(mezzo + da * 4.0, mezzo)
		for i in 4: await process_frame
		await RenderingServer.frame_post_draw
		var im := v.get_texture().get_image(); im.convert(Image.FORMAT_RGBA8); im.resize(MISURA.x, MISURA.y, Image.INTERPOLATE_LANCZOS); im.save_webp("res://interfaccia/armi/%s.webp" % n, true, 0.92); print("fatto ", n); q.free()
	quit()


## Quanto occupa senza i guanti: i vertici delle ossa delle mani non contano.
func _ingombro(mesh: Mesh) -> AABB:
	var out := AABB(); var primo := true
	for s in mesh.get_surface_count():
		var arr := mesh.surface_get_arrays(s); var pos: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]; var chi: PackedInt32Array = arr[Mesh.ARRAY_BONES]
		for i in pos.size():
			if chi[i * 4] in [Scheletro.MANO_S, Scheletro.MANO_D]: continue
			if primo: out = AABB(pos[i], Vector3.ZERO); primo = false
			else: out = out.expand(pos[i])
	return out
