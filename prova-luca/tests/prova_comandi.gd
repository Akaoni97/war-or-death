extends SceneTree
## Gioca con click veri sullo schermo. Argomento: cartella per le immagini.
var g: Node; var out := ""
func _init() -> void:
	out = OS.get_cmdline_user_args()[0]; g = load("res://partita/partita_base.tscn").instantiate(); root.add_child(g); create_timer(85).timeout.connect(quit.bind(1)); _run()
func snap(n: String) -> void:
	await process_frame; await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png("%s/%s.png" % [out, n])
func click(p: Vector2) -> void:
	var m := InputEventMouseMotion.new(); m.position = p; m.global_position = p; root.push_input(m, true); await process_frame
	for d in [true, false]:
		var b := InputEventMouseButton.new(); b.button_index = MOUSE_BUTTON_LEFT; b.pressed = d; b.position = p; b.global_position = p; root.push_input(b, true); await process_frame
func ctr(c: Control) -> Vector2: return c.get_global_rect().get_center()
func cell(c: Vector2i) -> Vector2: return g.rig.cam.unproject_position(Mappa.at(c))
func calm() -> void:
	var t := 0
	while g.busy and not g.cover.visible and t < 4000: t += 1; await process_frame
func ok(n: String, v: bool) -> void: print("OK   " if v else "ERRORE ", n)
func _run() -> void:
	for i in 3: await process_frame
	await snap("menu"); var bt: Array = g.cover_box.get_children().filter(func(c): return c is Button)
	await click(ctr(bt[0])); ok("menu avvia partita contro CPU", g.battle != null and g.cpu != null)
	for i in 40: await process_frame
	var hidden: int = g.pieces.filter(func(p): return not p.visible).size(); ok("nemici nascosti alla partenza: %d" % hidden, hidden == Battle.IN_SQUADRA)
	await click(ctr(g.cards[1])); ok("scheda sceglie operatore", g.selected == 1)
	for i in 30: await process_frame
	var u: Unit = g.battle.get_unit(1); var goal: Vector2i = g.reach.keys().filter(func(c): return c.x > u.cell.x + 1)[-1]
	await click(cell(goal)); await calm(); ok("click muove %s" % goal, u.cell == goal and u.ap == 1)
	await snap("mossa"); await click(ctr(g.end_btn)); ok("fine turno passa alla CPU", g.battle.current_team == 1); await calm(); ok("la CPU ha giocato e ridato il turno", g.battle.current_team == 0 and g.battle.round_number == 2)
	# scontro preparato: assalto e nemico in copertura a gittata
	g.battle.units[1].cell = Vector2i(9, 8); g.battle.units[6].cell = Vector2i(11, 7); g.battle.units[3].cell = Vector2i(7, 7); g.battle.units[0].cell = Vector2i(6, 9); g.battle.units[2].cell = Vector2i(8, 9); g.battle._refresh_sight()
	for p in g.pieces: p.cell = g.battle.units[p.unit_id].cell; p.position = Mappa.at(p.cell); p.rest(g.map.board)
	g._show_side(true); g._select(1); g.rig.look(Vector3(10, 0, 8)); g.rig.dist = 20
	for i in 40: await process_frame
	var e: Unit = g.battle.units[6]; var m := InputEventMouseMotion.new(); m.position = cell(e.cell); m.global_position = m.position; root.push_input(m, true); await process_frame
	var quanto := "%d%%" % Tiro.percento(g.battle.board, Vector2i(9, 8), e.cell, g.battle.units[1].imbracciata(), 6); ok("anteprima tiro (%s): %s" % [quanto, g.info.text], quanto in g.info.text); await snap("scontro")
	await click(cell(e.cell)); await calm(); ok("click spara", g.battle.units[1].has_shot); await snap("dopo")
	print("schermo e regole uguali: ", g.pieces.all(func(p): return p.cell == g.battle.units[p.unit_id].cell and p.hp == g.battle.units[p.unit_id].hp))
	g.start(false); g.end_turn(); await process_frame; ok("due giocatori: schermo coperto al cambio", g.cover.visible and is_equal_approx(g.cover.color.a, 1.0))
	bt = g.cover_box.get_children().filter(func(c): return c is Button and not c.is_queued_for_deletion()); bt[0].pressed.emit(); await process_frame; ok("tocca al rosso, blu nascosti", g.viewer == 1 and g._my_turn() and g.pieces.slice(0, 5).all(func(p): return not p.visible))
	print("FINITO"); quit()
