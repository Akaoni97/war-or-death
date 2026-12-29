extends SceneTree
# schermate_menu_gente.gd -- cartella [nomi] : soldati e morti veri su fondo trasparente, per i riquadri di GIOCA (interfaccia/schermate/immagini/gente_*.webp, alti 760). Serve uno schermo, anche finto (xvfb-run).
const T := Zombie.Tipo
const R := Unit.Role
var g: Node; var v: SubViewport; var cam: Camera3D; var luci: Array = []
func _init() -> void: _run()
func _luce(giro: Vector3, col: Color, f: float, ombra := false) -> void:
	var l := DirectionalLight3D.new(); l.rotation_degrees = giro; l.light_color = col; l.light_energy = f; l.shadow_enabled = ombra; l.directional_shadow_max_distance = 14.0; v.add_child(l); luci.append(l)
func _run() -> void:
	var a := OS.get_cmdline_user_args(); var solo := a[1].split(",") if a.size() > 1 else PackedStringArray(); Impostazioni.percorso = "user://prova_gr.cfg"; Mappa.file = "user://prova_grm.cfg"; await process_frame
	g = load("res://partita/partita_zombie.tscn").instantiate(); g.file = "user://prova_grs.cfg"; root.add_child(g); await process_frame
	seed(4); g.start(true); for i in 3: await process_frame
	g.set_process(false); g.map.set_process(false); g.visible = false; for c in g.ui.get_children(): if c is CanvasItem: c.visible = false
	var b = g.battle; var luce := Image.create(b.board.size.x, b.board.size.y, false, Image.FORMAT_R8); luce.fill(Color.WHITE); g.map.fog_tex.update(luce)
	v = SubViewport.new(); v.size = Vector2i(2400, 1400); v.msaa_3d = Viewport.MSAA_4X; v.transparent_bg = true; v.own_world_3d = true; v.render_target_update_mode = SubViewport.UPDATE_ALWAYS; root.add_child(v)
	var e := WorldEnvironment.new(); e.environment = Environment.new(); e.environment.background_mode = Environment.BG_COLOR; e.environment.background_color = Color.BLACK; e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC; v.add_child(e)
	cam = Camera3D.new(); v.add_child(cam); cam.current = true
	var blu: Material = g.map.make_material(Mappa.BLUE, 0.12); var rosso: Material = g.map.make_material(Mappa.RED, 0.14, true); for m in [blu, rosso]: m.set_shader_parameter("fog_on", 0.0)
	var libere: Array = Cpu.distances(b.board, [Vector2i(8, 6)] as Array[Vector2i]).keys()
	# voce: chi, x, z, giro
	var gruppi := {
		"blu": [Color(0.35, 0.58, 1.0), [[R.HEAVY, -1.12, -0.75, 24], [R.SNIPER, 0.98, -0.80, 8], [R.MEDIC, -0.62, -0.18, 26], [R.ENGINEER, 0.50, -0.22, 14], [R.ASSAULT, 0.0, 0.42, 22]]],
		"rosso": [Color(1.0, 0.22, 0.12), [[R.HEAVY, 1.12, -0.75, -20], [R.SNIPER, -0.98, -0.80, -40], [R.MEDIC, 0.62, -0.18, -16], [R.ENGINEER, -0.50, -0.22, -34], [R.ASSAULT, 0.0, 0.42, -26]]],
		"coppia": [Color(0.45, 0.85, 1.0), [[R.ASSAULT, -0.30, 0.0, -48], [R.HEAVY, 0.34, -0.06, 62]]],
		"difesa": [Color(1.0, 0.78, 0.25), [[R.HEAVY, 0.02, -0.50, 18], [R.ENGINEER, -0.60, -0.35, 26]], [["sacchi", -0.62, 0.22, 7, 0], ["sacchi", 0.32, 0.26, -4, 0], ["torretta_base", 0.72, -0.30, 0, 0], ["torretta_testa", 0.72, -0.30, 14, 0.60]]],
		"sacchi": [Color(0.72, 0.42, 1.0), [[R.HEAVY, 0.36, 0.0, 66], [R.SCOUT, -0.36, -0.14, 70]]],
		"fila": [Color(1.0, 0.55, 0.15), [[R.HEAVY, 1.05, 0.0, 78], [R.ASSAULT, 0.38, 0.12, 72], [R.ENGINEER, -0.30, -0.04, 74], [R.MEDIC, -0.98, 0.10, 66]]],
		"orda": [Color(0.55, 1.0, 0.35), [["z", T.MACELLAIO, 0, 0.62, -2.6, -4], ["z", T.VAGANTE, 4, -2.05, -1.1, 18], ["z", T.URLATORE, 0, 1.75, -1.35, -14], ["z", T.VAGANTE, 2, -1.10, -1.1, 8], ["z", T.VAGANTE, 5, 0.95, -0.95, -10], ["z", T.CIECO, 0, -1.55, -0.15, 24], ["z", T.SPOROSO, 0, 1.55, -0.25, -22], ["z", T.VAGANTE, 1, 0.80, 0.05, -10], ["z", T.CORRIDORE, 1, -0.85, 0.10, 16], ["a", T.OSPITE, 0, -0.10, 0.10, 6]]],
		"teste": [Color(0.55, 1.0, 0.35), [["z", T.VAGANTE, 3, -2.62, 0.0, 16], ["z", T.CIECO, 0, -1.95, 0.05, 10], ["z", T.VAGANTE, 0, -1.30, 0.0, 14], ["z", T.VEDOVA, 0, -0.68, 0.05, 4], ["z", T.MACELLAIO, 0, 0.10, -0.55, 0], ["z", T.CORRIDORE, 1, 0.78, 0.05, -6], ["z", T.VAGANTE, 4, 1.38, 0.0, -12], ["z", T.SPOROSO, 0, 2.02, 0.05, -10], ["z", T.URLATORE, 0, 2.62, 0.0, -18],
			["z", T.VAGANTE, 1, -2.25, -1.2, 12], ["z", T.CORAZZATO, 0, -1.62, -1.2, 8], ["z", T.VAGANTE, 5, -0.95, -1.2, 6], ["z", T.VAGANTE, 2, 1.12, -1.2, -8], ["z", T.CARRELLISTA, 0, 1.72, -1.2, -10], ["z", T.VAGANTE, 0, 2.35, -1.2, -14]]]}   # in riga, dal petto in su: dietro le finestre importanti
	for nome in gruppi:
		if solo.size() > 0 and not nome in solo: continue
		var col: Color = gruppi[nome][0]; for l in luci: l.free()
		luci.clear(); var zo: bool = nome in ["orda", "teste"]; var due: bool = nome == "coppia"
		e.environment.ambient_light_color = col.lerp(Color(0.5, 0.55, 0.65), 0.45); e.environment.ambient_light_energy = 0.34
		if zo: e.environment.ambient_light_energy = 0.22
		_luce(Vector3(-34, -28 if nome != "rosso" else 28, 0), Color(1.0, 0.93, 0.84), 0.75 if zo else 1.25, true); _luce(Vector3(-18, 150, 0), col, 4.2); _luce(Vector3(-14, 214, 0), col.lerp(Color.WHITE, 0.25) if not due else Color(1.0, 0.55, 0.15), 3.6); _luce(Vector3(-80, 0, 0), col, 0.8)
		var pp := []; var cose := []
		for x: Array in (gruppi[nome][2] if gruppi[nome].size() > 2 else []):   # le difese attorno: modello, x, z, giro, alto
			var c := MeshInstance3D.new(); c.mesh = load("res://mappe/modelli/d_%s_m.res" % x[0]); c.material_override = blu; c.position = Vector3(x[1], x[4], x[2]); c.rotation_degrees.y = x[3]; v.add_child(c); cose.append(c)
		for x in gruppi[nome][1]:
			var p
			if x[0] is String:
				var z = b._nuovo(x[1], libere[20 + pp.size()]); z.persona = x[2]; if x[0] == "a": z.aperto = true
				g._nuovi(); p = g.pieces[z.id]; p.reparent(v, false)
			else:
				p = Pedina.new(); v.add_child(p); await process_frame; p.setup(Unit.new(5 if nome == "rosso" else 0, 1 if nome == "rosso" else 0, x[0], Vector2i.ZERO), rosso if nome == "rosso" else blu, Mappa.RED if nome == "rosso" else Mappa.BLUE)
			var n: int = x.size(); p.visible = true; p.position = Vector3(x[n - 3], 0, x[n - 2]); p._yaw = deg_to_rad(x[n - 1]); p._yaw_meta = p._yaw; p._orienta(); if p.get("ring") != null: p.ring.visible = false
			if nome == "sacchi": SaccoAddosso.metti(p, true)
			pp.append(p)
		cam.fov = 20.0; cam.position = Vector3(0, 0.62, 7.2) if not zo else Vector3(0, 1.05, 9.8); cam.look_at(Vector3(0, 0.62 if not zo else 0.78, 0))
		if due: cam.position = Vector3(0, 0.75, 5.4); cam.look_at(Vector3(0, 0.62, 0))
		for k in 70:
			for p in pp: if zo or k < 1: p._passo(0.033)
			if k % 10 == 0: await process_frame
		for p in pp:
			p.set_process(false)
			for n: Node in p.find_children("*", "", true, false):
				if n is Label3D or n is Sprite3D: n.visible = false
				if not zo and n is MeshInstance3D and n.mesh is CylinderMesh: n.visible = false
				if n is MeshInstance3D and n.get_aabb().size.y < 0.09 and n.get_aabb().size.x > 0.5: n.visible = false
			var dove = pp.find(p); var x: Array = gruppi[nome][1][dove]; p.position = Vector3(x[x.size() - 3], 0, x[x.size() - 2]); p._yaw = deg_to_rad(x[x.size() - 1]); p._orienta(); if p.get("ring") != null: p.ring.visible = false
		for k in 4: await process_frame
		await RenderingServer.frame_post_draw; var im := v.get_texture().get_image(); print(nome, " ", im.get_used_rect()); im.save_png("%s/g_%s.png" % [a[0], nome])
		for p in pp + cose: p.visible = false
	quit()
