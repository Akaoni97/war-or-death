extends SceneTree
# difese_foto.gd -- cartella : le foto delle 21 difese su fondo trasparente per l'albero e per il pannello del giorno (interfaccia/difese/NOME.webp).
# Serve uno schermo, anche finto (xvfb-run). I nomi e i perni sono quelli di DIFESE.md.
const PERNI := {"faro": 1.40, "lanciafiamme": 0.60, "torretta": 0.60}
func _init() -> void: _run()
func _luce(v: Node, giro: Vector3, col: Color, f: float, ombra := false) -> void: var l := DirectionalLight3D.new(); l.rotation_degrees = giro; l.light_color = col; l.light_energy = f; l.shadow_enabled = ombra; l.directional_shadow_max_distance = 14.0; v.add_child(l)
func _run() -> void:
	await process_frame; var m := Mappa.new(); root.add_child(m); var mt := m.make_material(Mappa.BLUE, 0.10); mt.set_shader_parameter("fog_on", 0.0)
	var v := SubViewport.new(); v.size = Vector2i(1200, 1000); v.msaa_3d = Viewport.MSAA_8X; v.transparent_bg = true; v.own_world_3d = true; v.render_target_update_mode = SubViewport.UPDATE_ALWAYS; root.add_child(v)
	var e := WorldEnvironment.new(); e.environment = Environment.new(); e.environment.background_mode = Environment.BG_COLOR; e.environment.background_color = Color.BLACK; e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.environment.ambient_light_color = Color(0.55, 0.60, 0.70); e.environment.ambient_light_energy = 0.55; e.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC; v.add_child(e)
	_luce(v, Vector3(-42, -34, 0), Color(1.0, 0.92, 0.80), 2.1, true); _luce(v, Vector3(-16, 152, 0), Color(1.0, 0.62, 0.30), 3.2); _luce(v, Vector3(-12, 218, 0), Color(0.45, 0.65, 1.0), 2.4)
	var cam := Camera3D.new(); v.add_child(cam); cam.current = true; cam.projection = Camera3D.PROJECTION_PERSPECTIVE; cam.fov = 20
	for f: String in FotoDifesa.FILE.values():
		var n := Node3D.new(); v.add_child(n); var parti: Array = [["d_%s_base_m" % f, 0.0], ["d_%s_testa_m" % f, PERNI[f]]] if PERNI.has(f) else [["d_%s_m" % f, 0.0]]; var tutto := AABB()
		for p: Array in parti:
			var x := MeshInstance3D.new(); x.mesh = load("res://mappe/modelli/%s.res" % p[0]); x.material_override = mt; x.position.y = p[1]; n.add_child(x); var a := x.get_aabb(); a.position.y += p[1]; tutto = a if tutto.size == Vector3.ZERO else tutto.merge(a)
		var basso := tutto.size.y < 0.45; var giu := deg_to_rad(38.0 if basso else 17.0); var lato := deg_to_rad(28.0); var mira := tutto.get_center(); var d := tutto.size.length() * 3.6
		cam.look_at_from_position(mira + Vector3(sin(lato) * cos(giu), sin(giu), cos(lato) * cos(giu)) * d, mira)
		for k in 4: await process_frame
		await RenderingServer.frame_post_draw; var im := v.get_texture().get_image(); im = im.get_region(im.get_used_rect().grow(6)); var k := minf(640.0 / im.get_width(), 520.0 / im.get_height()); im.resize(int(im.get_width() * k), int(im.get_height() * k), Image.INTERPOLATE_LANCZOS); im.save_png("%s/%s.png" % [OS.get_cmdline_user_args()[0], f]); print(f, " ", im.get_size()); n.queue_free(); await process_frame
	quit()
