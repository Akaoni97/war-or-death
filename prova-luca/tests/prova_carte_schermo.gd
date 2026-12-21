extends SceneTree
## BOZZA carte: click veri e una partita intera attraverso la scena. Argomento facoltativo: cartella per le immagini.
var g: Node; var out := ""; var bad := 0
func _init() -> void:
	var a := OS.get_cmdline_user_args(); out = a[0] if a.size() > 0 else ""; _run()
func snap(n: String) -> void:
	await process_frame
	if out != "": await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png("%s/%s.png" % [out, n])
func move(p: Vector2) -> void: var m := InputEventMouseMotion.new(); m.position = p; m.global_position = p; root.push_input(m, true); await process_frame
func click(p: Vector2) -> void:
	await move(p)
	for d in [true, false]: var b := InputEventMouseButton.new(); b.button_index = MOUSE_BUTTON_LEFT; b.pressed = d; b.position = p; b.global_position = p; root.push_input(b, true); await process_frame
func ctr(c: Control) -> Vector2: return c.get_global_rect().get_center()
func cell(c: Vector2i) -> Vector2: return g.rig.cam.unproject_position(Mappa.at(c))
func calm() -> void: while g.busy and not g.cover.visible: await process_frame
func ok(n: String, v: bool) -> void:
	print("OK      " if v else "ERRORE  ", n)
	if not v: bad += 1
func bottoni() -> Array: return g.cover_box.get_children().filter(func(c): return c is Button and not c.is_queued_for_deletion())
func uguali() -> bool: return g.pieces.all(func(p): var u: UnitaCarte = g.battle.units[p.unit_id]; return p.hp == u.hp and g.scudi[u.id] == u.scudo and (p.cell == u.cell or not u.is_alive()) and p.visible == (u.is_alive() and (u.team == g.viewer or g.battle.visible_enemies(g.viewer).has(u))))
func _run() -> void:
	Engine.time_scale = 6.0; g = load("res://bozza_carte.tscn").instantiate(); root.add_child(g); for i in 3: await process_frame
	await click(ctr(bottoni()[0])); ok("parte contro la CPU con 3 carte a schermo", g.battle is BattagliaCarte and g.mano.filter(func(b): return b.visible).size() == 3)
	for i in 30: await process_frame
	var b: BattagliaCarte = g.battle; b.units[1].cell = Vector2i(9, 8); b.units[6].cell = Vector2i(11, 7); b.units[7].cell = Vector2i(12, 6); b.units[3].cell = Vector2i(7, 7); b._refresh_sight(); b.mani[0] = [Carte.Id.MIRA, Carte.Id.GRANATA, Carte.Id.FUMOGENO, Carte.Id.GIUBBOTTO, Carte.Id.SCATTO]
	for p in g.pieces: p.cell = b.units[p.unit_id].cell; p.position = Mappa.at(p.cell); p.rest(g.map.board)
	g._show_side(true); g._select(1); g.rig.look(Vector3(10, 0, 8)); g.rig.dist = 20; for i in 60: await process_frame
	await click(ctr(g.mano[0])); await calm(); ok("mira giocata col click", b.units[1].mira and b.mani[0].size() == 4)
	await move(cell(b.units[6].cell)); ok("anteprima: " + g.info.text, "95%" in g.info.text); await snap("mira")
	g._select(3); await click(ctr(g.mano[0])); ok("granata aspetta il bersaglio", g.in_uso == 0); await move(cell(Vector2i(11, 7))); await snap("granata")
	await click(ctr(g.mano[0])); ok("secondo click annulla", g.in_uso < 0 and b.mani[0].size() == 4)
	await click(ctr(g.mano[0])); await click(cell(Vector2i(11, 7))); await calm(); ok("granata lanciata col click", b.mani[0].size() == 3 and b.units[6].hp == 4 and uguali())
	g._select(1); await click(ctr(g.mano[0])); await click(cell(Vector2i(10, 6))); await calm(); ok("fumogeno lanciato", (b.board as TavolaCarte).fumo.size() == 9 and uguali()); g.rig.look(Vector3(10, 0, 8)); for i in 60: await process_frame
	await snap("fumo")
	g.start(false); g.end_turn(); await snap("cambio"); ok("cambio giocatore: carte coperte", g.cover.visible and is_equal_approx(g.cover.color.a, 1.0) and g.cover.get_index() == g.ui.get_child_count() - 1)
	bottoni()[0].pressed.emit(); await process_frame; ok("tocca al rosso con la sua mano", g.viewer == 1 and g._my_turn())
	Engine.time_scale = 40.0
	for k in 2:
		g.start(k == 0); var bots := [g.crea_cpu(0), g.crea_cpu(1)]
		while not g.battle.is_over:
			if g.cover.visible: bottoni()[0].pressed.emit(); await process_frame; continue
			if not g._my_turn(): await process_frame; continue
			if not uguali(): ok("schermo uguale alle regole, round %d" % g.battle.round_number, false)
			var a: Dictionary = bots[g.viewer].choose(g.battle)
			if a.type == "end_turn": g.end_turn()
			else: g.selected = a.unit; await g._act(a)
			await process_frame
		while not g.cover.visible: await process_frame
		if k == 0: await snap("fine")
		ok("partita intera %s finita al round %d" % ["contro CPU" if k == 0 else "a due", g.battle.round_number], true)
	print("ERRORI ", bad); quit(bad)
