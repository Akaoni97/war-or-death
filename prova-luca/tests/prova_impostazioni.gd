extends SceneTree
## Impostazioni: click veri dal menu, limiti, salvataggio. Usa un file suo. Argomento facoltativo: cartella per le immagini.
const F := "user://prova_impostazioni.cfg"
var g: Node; var bad := 0
func ok(n: String, v: bool) -> void:
	print("OK      " if v else "ERRORE  ", n)
	if not v: bad += 1
func click(c: Control) -> void:
	var p := c.get_global_rect().get_center(); var m := InputEventMouseMotion.new(); m.position = p; m.global_position = p; root.push_input(m, true); await process_frame
	for d in [true, false]: var b := InputEventMouseButton.new(); b.button_index = MOUSE_BUTTON_LEFT; b.pressed = d; b.position = p; b.global_position = p; root.push_input(b, true); await process_frame
func bottone(t: String) -> Button: return g.cover_box.get_children().filter(func(c): return c is Button and not c.is_queued_for_deletion() and c.text == t)[0]
func ombre() -> int: return root.find_children("*", "Light3D", true, false).filter(func(l): return l.shadow_enabled).size()
## Lo stesso pannello dal menu principale e dalla partita normale, con le stesse scelte.
func _altrove() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(F)); var a := OS.get_cmdline_user_args()
	var m: Node = load("res://interfaccia/menu.tscn").instantiate(); root.add_child(m); for i in 3: await process_frame
	var trova := func(t: String) -> Button: return m.find_children("*", "Button", true, false).filter(func(b): return t.to_lower() in b.text.to_lower() and b.is_visible_in_tree() and not b.is_queued_for_deletion())[0] ## le placche radio si chiamano "Opzioni", non "OPZIONI": il caso non deve bloccare la build
	await click(trova.call("OPZIONI")); for i in 3: await process_frame
	var ind: Button = trova.call("INDIETRO"); ok("menu principale: opzioni dentro lo schermo", ind.get_global_rect().end.y <= root.get_visible_rect().size.y and m.panel.get_global_rect().position.y >= 0)
	if a.size() > 0: await create_timer(0.5).timeout; await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png(a[0] + "/opzioni.png")
	await click(trova.call("FPS E GRAFICA")); ok("menu principale: FPS si apre da OPZIONI", m.impostazioni.visible)
	await click(m.impostazioni._rapidi[1]); ok("menu principale: 60 FPS", Engine.max_fps == 60)
	if DisplayServer.get_name() != "headless":
		var mus := root.get_node("Musica"); var prima: bool = mus.schermo_intero(); m.impostazioni.cambia("schermo_intero", true); for i in 20: await process_frame
		ok("schermo intero acceso", mus.schermo_intero()); m.impostazioni.cambia("schermo_intero", false); for i in 20: await process_frame
		ok("schermo intero spento", not mus.schermo_intero()); mus.set_schermo_intero(prima)
	await click(m.impostazioni._voci.fine); await process_frame; ok("Indietro torna alle opzioni", not m.impostazioni.visible and m.panel.visible)
	m.free(); Engine.max_fps = 0
	g = load("res://partita/partita_base.tscn").instantiate(); root.add_child(g); for i in 3: await process_frame
	ok("partita normale: tiene i 60 scelti nel menu", Engine.max_fps == 60)
	await click(bottone("DeathMatch")); g._menu("PAUSA", "", true); await process_frame; await click(bottone("Impostazioni")); ok("partita normale: si apre dalla pausa", g.impostazioni.visible)
	await click(g.impostazioni._voci.fine); ok("partita normale: torna alla pausa", not g.impostazioni.visible and g.cover.visible); g.free()
func _init() -> void: _run()
func _run() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(F)); Impostazioni.percorso = F
	g = load("res://partita/partita.tscn").instantiate(); root.add_child(g); for i in 3: await process_frame
	var s: Impostazioni = g.impostazioni; var accese := ombre(); ok("senza file: 180 FPS e ombre alte", Engine.max_fps == 180 and accese > 0)
	await click(bottone("Impostazioni")); ok("si apre dal menu, a tutto schermo e al centro", s.visible and s.size == g.cover.size and absf(s.numero.get_parent().get_global_rect().get_center().x - s.size.x / 2) < 2)
	var a := OS.get_cmdline_user_args()
	if a.size() > 0: await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png(a[0] + "/impostazioni.png")
	await click(s._rapidi[1]); ok("pulsante 60", Engine.max_fps == 60 and s.numero.value == 60)
	if DisplayServer.get_name() != "headless":
		s.cambia("vsync", false); for v in [30, 60, 97]:
			s.cambia("fps", v); for i in 10: await process_frame
			var t := Time.get_ticks_usec(); for i in 60: await process_frame
			var reali := 60e6 / (Time.get_ticks_usec() - t); ok("limite %d, misurati %.1f" % [v, reali], absf(reali - v) < v * 0.06)
		s.cambia("vsync", true)
	s.numero.value = 97; ok("numero libero", Engine.max_fps == 97 and s.cursore.value == 97)
	s.numero.value = 500; ok("mai sopra 180", Engine.max_fps == 180); s.numero.value = 3; ok("mai sotto 30", Engine.max_fps == 30)
	s.cambia("ombre", 0); ok("ombre spente", ombre() == 0); s.cambia("ombre", 1); ok("ombre riaccese come prima", ombre() == accese)
	s.cambia("bordi", 2); s.cambia("risoluzione", 75); ok("bordi e risoluzione", root.msaa_3d == Viewport.MSAA_4X and is_equal_approx(root.scaling_3d_scale, 0.75))
	var e := InputEventKey.new(); e.keycode = KEY_ESCAPE; e.pressed = true; root.push_input(e, true); await process_frame; ok("Esc chiude solo le impostazioni", not s.visible and g.cover.visible)
	var mg: Mappa = MappaSupermercato.new(); mg.build_rules(); root.add_child(mg); mg.build_view(); var gr := func(di: Mappa) -> Array: return [di.floor_mat, di.wall_mat].map(func(x: ShaderMaterial) -> float: return x.get_shader_parameter("usura_minerale"))
	ok("grana accesa di base", gr.call(mg) == [1.0, 1.0]); s.cambia("grana", false); ok("grana spenta subito", gr.call(mg) == [0.0, 0.0]); mg.free()
	mg = MappaFavela.new(); mg.build_rules(); root.add_child(mg); mg.build_view(); ok("grana spenta anche nella mappa dopo", gr.call(mg) == [0.0, 0.0]); s.cambia("grana", true); ok("grana riaccesa", gr.call(mg) == [1.0, 1.0]); mg.free()
	var due := Impostazioni.new(); root.add_child(due); ok("scelte ricordate", due.valori == s.valori and due.valori.fps == 30 and due.valori.risoluzione == 75)
	var c := ConfigFile.new(); c.set_value("grafica", "fps", "boh"); c.set_value("grafica", "ombre", 99); c.save(F); due = Impostazioni.new(); root.add_child(due); ok("file rovinato: valori validi", due.valori.fps == 180 and due.valori.ombre == 2)
	await click(bottone("DeathMatch")); g._menu("PAUSA", "", true); await process_frame; await click(bottone("Impostazioni")); ok("si apre anche dalla pausa", s.visible); await click(s._voci.fine); ok("Indietro torna alla pausa", not s.visible and g.cover.visible)
	g.free(); await _altrove()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(F)); print("ERRORI ", bad); quit(bad)
