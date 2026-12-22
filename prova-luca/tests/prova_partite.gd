extends SceneTree
## Partite intere attraverso la scena, a velocita accelerata: controlla che schermo e regole restino uguali.
func _init() -> void:
	Engine.time_scale = 12.0; _run()
func _run() -> void:
	var g: Node = load("res://partita/partita_base.tscn").instantiate(); root.add_child(g); Engine.max_fps = 0; create_timer(70 * 12.0).timeout.connect(quit.bind(1)); await process_frame; var bad := 0
	for k in 3:
		g.start(k < 2); var bots := [g.make_cpu(0), g.make_cpu(1)]; var dead := 0
		while not g.battle.is_over:
			if g.cover.visible: g.cover_box.get_children().filter(func(c): return c is Button and not c.is_queued_for_deletion())[0].pressed.emit(); await process_frame; continue
			if not g._my_turn(): await process_frame; continue
			for p in g.pieces:
				var u: Unit = g.battle.get_unit(p.unit_id); var vis: bool = u.is_alive() and (u.team == g.viewer or g.battle.visible_enemies(g.viewer).has(u))
				if p.hp != u.hp or (u.is_alive() and p.cell != u.cell) or p.visible != vis: bad += 1; print("ERRORE pedina ", p.unit_id, " hp ", p.hp, "/", u.hp, " cella ", p.cell, u.cell, " visibile ", p.visible, vis)
			var a: Dictionary = bots[g.viewer].choose(g.battle)
			if a.type == "end_turn": g.end_turn()
			else: g.selected = a.unit; await g._act(a)
			await process_frame
		while not g.cover.visible: await process_frame
		for u in g.battle.units: if not u.is_alive(): dead += 1
		print("partita ", k + 1, " (", "CPU" if k < 2 else "due giocatori", "): ", g.cover_box.get_children().filter(func(c): return c is Label and not c.is_queued_for_deletion())[0].text, ", round ", g.battle.round_number, ", caduti ", dead)
	print("ERRORI ", bad); quit(bad)
