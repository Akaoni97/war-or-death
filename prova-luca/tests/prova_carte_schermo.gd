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
func uguali() -> bool: return g.pieces.all(func(p): var u: UnitaCarte = g.battle.units[p.unit_id]; return p.hp == u.hp and g.scudi[u.id] == u.scudo and (p.cell == u.cell or not u.is_alive()) and p.visible == (u in g.battle.a_terra(u.team) if not u.is_alive() else (u.team == g.viewer or g.battle.visible_enemies(g.viewer).has(u))))
func _run() -> void:
	Impostazioni.percorso = "user://prova_impostazioni.cfg"; Engine.time_scale = 6.0; g = load("res://partita/partita.tscn").instantiate(); root.add_child(g); Engine.max_fps = 0; for i in 3: await process_frame
	await click(ctr(bottoni()[0])); ok("parte contro la CPU con la carta dell'operatore a schermo", g.battle is BattagliaCarte and g.mano.filter(func(b): return b.visible).size() == 1)
	for i in 30: await process_frame
	var b: BattagliaCarte = g.battle; b.units[1].cell = Vector2i(9, 8); b.units[6].cell = Vector2i(11, 7); b.units[7].cell = Vector2i(12, 6); b.units[3].cell = Vector2i(7, 7); b._refresh_sight(); b.units[1].mano = [Carte.Id.MIRA, Carte.Id.FUMOGENO, Carte.Id.SCATTO] as Array[int]; b.units[3].mano = [Carte.Id.GRANATA, Carte.Id.GIUBBOTTO] as Array[int]
	for p in g.pieces: p.cell = b.units[p.unit_id].cell; p.position = Mappa.at(p.cell); p.rest(g.map.board)
	g._show_side(true); g._select(1); g.rig.look(Vector3(10, 0, 8)); g.rig.dist = 20; for i in 60: await process_frame
	await click(ctr(g.mano[0])); await calm(); ok("mira giocata col click", b.units[1].mira and b.units[1].mano.size() == 2)
	await move(cell(b.units[6].cell)); ok("anteprima: " + g.info.text, "85%" in g.info.text); await snap("mira")
	g._select(3); await click(ctr(g.mano[0])); ok("granata aspetta il bersaglio", g.in_uso == 0); await move(cell(Vector2i(11, 7))); await snap("granata")
	await click(ctr(g.mano[0])); ok("secondo click annulla", g.in_uso < 0 and b.units[3].mano.size() == 2)
	await click(ctr(g.mano[0])); await click(cell(Vector2i(11, 7))); await calm(); ok("granata lanciata col click", b.units[3].mano.size() == 1 and b.units[6].hp == 4 and uguali())
	g._select(1); await click(ctr(g.mano[0])); await click(cell(Vector2i(10, 6))); await calm(); ok("fumogeno lanciato", (b.board as TavolaCarte).fumo.size() == 9 and uguali()); g.rig.look(Vector3(10, 0, 8)); for i in 60: await process_frame
	await snap("fumo")
	# casse e medico: cassa, dardo, rianimazione
	g.start(true); b = g.battle; b.trovabili.clear(); b.units[0].cell = Vector2i(9, 9); b.units[1].cell = Vector2i(11, 9); b.units[2].cell = Vector2i(9, 6); b.units[2].hp = 2; b.units[3].cell = Vector2i(10, 9); b.units[3].hp = 0; b.units[3].scudo = 0; b.units[3].a_terra = 2; b._refresh_sight()
	for p in g.pieces: p.cell = b.units[p.unit_id].cell; p.position = Mappa.at(p.cell); p.hp = b.units[p.unit_id].hp; p.rest(g.map.board)
	g.scudi[3] = 0; g._show_side(true); g._select(0); g.rig.look(Vector3(10.5, 0, 8)); g.rig.dist = 20; for i in 60: await process_frame
	ok("il corpo resta a terra", g.pieces[3].visible and uguali()); await move(cell(b.units[2].cell)); ok("anteprima: " + g.info.text, "DARDO" in g.info.text); await snap("medico")
	# Con due clic la camera centra il ferito, senza usare il dardo.
	var ferito := cell(b.units[2].cell)
	var prima: int = b.units[0].dardi
	await click(ferito); await click(ferito)
	await create_timer(0.35).timeout
	ok("doppio clic centra senza curare", g.rig.goal.is_equal_approx(g.pieces[2].position + Vector3.UP * 0.45) and b.units[2].hp == 2 and b.units[0].dardi == prima)
	g.rig.look(Vector3(10.5, 0, 8))
	for i in 60: await process_frame
	await click(cell(b.units[2].cell)); await create_timer(0.35).timeout; await calm(); ok("dardo sul compagno col click", b.units[2].hp == 4 and b.units[0].dardi == 2 and uguali())
	await click(cell(b.units[3].cell)); await calm(); ok("rianimato col click", b.units[3].hp == 3 and g.pieces[3].visible and g.pieces[3].ring.visible and uguali())
	g._select(1); await move(cell(Vector2i(12, 9))); ok("anteprima: " + g.info.text, "CERCA" in g.info.text); await click(cell(Vector2i(12, 9))); await calm(); ok("cassa aperta col click", b.units[1].mano.size() == 2 and not b.casse[Vector2i(12, 9)] and uguali())
	for i in 40: await process_frame
	await snap("cassa")
	# rifornimenti: nel DeathMatch non arrivano piu a tempo, ma la regola di base resta. Al round 6 passando i turni in due
	g.start(false)
	for i in 10: g.end_turn(); await process_frame; bottoni()[0].pressed.emit(); await process_frame
	b = g.battle; ok("nel DeathMatch non arrivano", b.round_number == 6 and g.rifornite.is_empty()); 
	for x in [Vector2i(11, 9), Vector2i(13, 10)]: b.board.add_crate(x); b.casse[x] = true; b.rifornimenti[x] = Carte.Id.GIUBBOTTO   # come fa BattagliaCarte._rifornisci
	g._arrivi()
	ok("rifornimenti sulla mappa al round 6", b.round_number == 6 and g.rifornite.size() == 2 and g.rifornite.keys() == b.rifornimenti.keys()); g.rig.look(Mappa.at(b.rifornimenti.keys()[0])); g.rig.dist = 16; for i in 60: await process_frame
	await snap("rifornimenti"); g.start(false); ok("nuova partita: mappa pulita", g.rifornite.is_empty() and g.segni.size() == Carte.CASSE.size() and not g.map.board.is_crate(b.rifornimenti.keys()[0]))
	g.end_turn(); await snap("cambio"); ok("cambio giocatore: carte coperte", g.cover.visible and is_equal_approx(g.cover.color.a, 1.0) and g.mano.all(func(b): return b.get_index() < g.cover.get_index()))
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
