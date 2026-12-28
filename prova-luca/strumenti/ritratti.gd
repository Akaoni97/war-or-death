extends SceneTree
## Ritratti degli operatori per i riquadri di partita: stessi modelli e stesso materiale del gioco, con luci da studio.
## Scrive operatori/ritratti/*.jpg. Serve uno schermo, anche finto: godot --path . -s strumenti/ritratti.gd [-- ruolo,ruolo]
const NOMI := ["assalto", "medico", "pesante", "cecchino", "genio", "esploratore", "cinofilo", "granatiere", "-", "ombra", "comandante", "guastatore", "medico_tattico", "soccorritore"]   # il cane robot non ha ritratto
const GIRO := [30.0, 24.0, 26.0, 32.0, 26.0, 28.0, 30.0, 26.0, 0.0, 30.0, 28.0, 28.0, 34.0, 26.0]
const FONDO := "shader_type spatial; render_mode unshaded, fog_disabled; uniform vec3 tinta : source_color; float luce(vec2 u, vec2 c, float r) { return smoothstep(r, r * 0.70, length((u - c) * vec2(0.697, 1.0))); }
void fragment() { vec3 c = mix(tinta * 0.045 + 0.006, tinta * 0.004 + 0.001, smoothstep(0.1, 0.75, length((UV - vec2(0.55, 0.35)) * vec2(0.9, 1.0)))); c += tinta * (0.12 * luce(UV, vec2(0.86, 0.27), 0.085) + 0.09 * luce(UV, vec2(0.14, 0.13), 0.07) + 0.05 * luce(UV, vec2(0.04, 0.52), 0.10) + 0.04 * luce(UV, vec2(0.72, 0.08), 0.05)); ALBEDO = c; }"
func _initialize() -> void:
	var a := OS.get_cmdline_user_args(); var scelti := a[0].split(",") if a.size() > 0 else PackedStringArray(NOMI)
	var v := SubViewport.new(); v.size = Vector2i(1216, 1744); v.msaa_3d = Viewport.MSAA_4X; v.render_target_update_mode = SubViewport.UPDATE_ALWAYS; v.own_world_3d = true; root.add_child(v)
	var e := WorldEnvironment.new(); e.environment = Environment.new(); e.environment.background_mode = Environment.BG_COLOR; e.environment.background_color = Color.BLACK
	e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.environment.ambient_light_color = Color(0.55, 0.62, 0.75); e.environment.ambient_light_energy = 0.55; e.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.environment.glow_enabled = true; e.environment.glow_intensity = 0.5; e.environment.glow_bloom = 0.03; v.add_child(e)
	var cam := Camera3D.new(); cam.fov = 17.0; v.add_child(cam); cam.position = Vector3(0.02, 1.02, 2.30); cam.look_at(Vector3(0.02, 0.905, 0)); cam.current = true
	var chiave := _luce(v, Vector3(-38, -42, 0), Color(1.0, 0.95, 0.88), 2.0); chiave.shadow_enabled = true; chiave.directional_shadow_max_distance = 8.0
	var dietro := [_luce(v, Vector3(-25, 150, 0), Color.WHITE, 3.0), _luce(v, Vector3(-15, 215, 0), Color.WHITE, 2.2)]; _luce(v, Vector3(-75, 20, 0), Color(0.8, 0.88, 1.0), 0.8)
	var q := MeshInstance3D.new(); var qm := QuadMesh.new(); qm.size = Vector2(0.88, 1.262) * 1.12; q.mesh = qm; var fm := ShaderMaterial.new(); fm.shader = Shader.new(); fm.shader.code = FONDO; q.material_override = fm; v.add_child(q); q.position = Vector3(0.02, 0.855, -1.0)
	var m := Mappa.new(); root.add_child(m); await process_frame; m.visible = false
	for sq in 2:
		var col: Color = [Mappa.BLUE, Mappa.RED][sq]; fm.set_shader_parameter("tinta", col); for l: DirectionalLight3D in dietro: l.light_color = col.lerp(Color.WHITE, 0.35)
		var mat := m.make_material(col, 0.10, sq == 1); mat.set_shader_parameter("fog_on", 0.0)
		for i in NOMI.size():
			if NOMI[i] == "-" or not NOMI[i] in scelti: continue
			var p := Pedina.new(); v.add_child(p); await process_frame
			p.setup(Unit.new(sq * 5, sq, i as Unit.Role, Vector2i.ZERO), mat, col); p.set_process(false); p._yaw = deg_to_rad(GIRO[i]); p._yaw_meta = p._yaw; p._corre = false; p._corsa = 0.0; p._passo(0.0); p._orienta()
			p.position = Vector3(0.0, 0.0 if i != 2 else -0.08, 0.0); p.show()
			for k in 4: await process_frame
			await RenderingServer.frame_post_draw
			var im := v.get_texture().get_image(); im.convert(Image.FORMAT_RGB8); im.resize(304, 436, Image.INTERPOLATE_LANCZOS); im.save_jpg("res://operatori/ritratti/%s_%s.jpg" % [NOMI[i], ["blu", "rosso"][sq]], 0.93)
			print("fatto ", NOMI[i], " ", sq); p.queue_free(); await process_frame
	quit()
func _luce(v: Node, giro: Vector3, col: Color, forza: float) -> DirectionalLight3D:
	var l := DirectionalLight3D.new(); l.rotation_degrees = giro; l.light_color = col; l.light_energy = forza; v.add_child(l); return l
