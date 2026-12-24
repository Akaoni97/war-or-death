extends SceneTree
## Carta Scatto, primo passo: l'Assalto in corsa con il materiale del gioco, su fondo trasparente. Poi strumenti/carta_scatto.py.
## Serve uno schermo, anche finto: godot --path . -s strumenti/carta_scatto.gd -- uscita.png
func _initialize() -> void:
	var v := SubViewport.new(); v.size = Vector2i(1920, 1920); v.msaa_3d = Viewport.MSAA_4X; v.transparent_bg = true; v.render_target_update_mode = SubViewport.UPDATE_ALWAYS; v.own_world_3d = true; root.add_child(v)
	var e := WorldEnvironment.new(); e.environment = Environment.new(); e.environment.background_mode = Environment.BG_COLOR; e.environment.background_color = Color.BLACK
	e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.environment.ambient_light_color = Color(0.60, 0.62, 0.70); e.environment.ambient_light_energy = 0.42; e.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC; v.add_child(e)
	var cam := Camera3D.new(); cam.fov = 21.0; v.add_child(cam); cam.position = Vector3(0.12, 0.80, 4.3); cam.look_at(Vector3(0.12, 0.55, 0)); cam.current = true
	# sole caldo da davanti, controluce ambra da dietro (la scia) e freddo dall'alto
	for l in [[Vector3(-32, 38, 0), Color(1.0, 0.90, 0.76), 1.9, true], [Vector3(-12, 245, 0), Color(1.0, 0.58, 0.18), 3.4, false], [Vector3(-40, 150, 0), Color(0.55, 0.72, 1.0), 2.2, false]]:
		var d := DirectionalLight3D.new(); d.rotation_degrees = l[0]; d.light_color = l[1]; d.light_energy = l[2]; d.shadow_enabled = l[3]; d.directional_shadow_max_distance = 9.0; v.add_child(d)
	var m := Mappa.new(); root.add_child(m); await process_frame; m.visible = false
	var mat := m.make_material(Mappa.BLUE, 0.10); mat.set_shader_parameter("fog_on", 0.0)
	var perno := Node3D.new(); v.add_child(perno); var p := Pedina.new(); perno.add_child(p); await process_frame
	p.setup(Unit.new(0, 0, Unit.Role.ASSAULT, Vector2i.ZERO), mat, Mappa.BLUE); p.set_process(false)
	p._yaw = deg_to_rad(56.0); p._yaw_meta = p._yaw; p._corre = true; p._corsa = 1.0; p._fase = 0.12; p._passo(0.0); p._orienta(); p.position = Vector3.ZERO; p.show(); perno.rotation_degrees.z = -7.0
	for n: MeshInstance3D in p.find_children("*", "MeshInstance3D", true, false): n.visible = n.material_override == mat or n.get_active_material(0) == mat   # via base e anello
	for k in 5: await process_frame
	await RenderingServer.frame_post_draw
	var im := v.get_texture().get_image(); print("riquadro ", im.get_used_rect()); im.save_png(OS.get_cmdline_user_args()[0]); quit()
