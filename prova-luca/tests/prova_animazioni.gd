extends SceneTree
## Soldati vivi: respiro, lancio, casse, rianimazione, esultanza. Ogni gesto deve finire a riposo e non cambiare le regole. Senza schermo.
var bad := 0
func ok(n: String, v: bool) -> void:
	print("OK      " if v else "ERRORE  ", n)
	if not v: bad += 1
func testa(p: Pedina) -> Transform3D: return p.ossa.get_bone_global_pose(Scheletro.HEAD)
func _init() -> void: _run()
func _run() -> void:
	await process_frame; var board := Board.new(Vector2i(8, 8)); var ps: Array[Pedina] = []
	for i in 5: var p := Pedina.new(); root.add_child(p); p.setup(Unit.new(i, 0, Battle.SQUAD[i], Vector2i(i, 0)), StandardMaterial3D.new(), Color.WHITE); p.rest(board); ps.append(p)
	await create_timer(0.5).timeout; ok("ferme non lavorano da sole", ps.all(func(p: Pedina) -> bool: return not p.is_processing()))
	for p in ps:
		var gira := 0.0; var salto := 0.0; var prima := testa(p)
		for k in 480: p.respira(1.0 / 24.0); var ora := testa(p); salto = maxf(salto, ora.origin.distance_to(prima.origin)); gira = maxf(gira, rad_to_deg(ora.basis.get_rotation_quaternion().angle_to(Quaternion.IDENTITY))); prima = ora
		ok("%s respira: guarda fino a %.0f gradi, scatto massimo %.3f m" % [Pedina.FILES[Battle.SQUAD[p.unit_id]], gira, salto], gira > 15 and gira < 75 and salto > 0.0005 and salto < 0.03)
	for n in ["lancia", "fruga", "soccorre", "esulta"]:
		for p in ps: p.call(n)
		await create_timer(0.2).timeout; ok(n + ": in corso", ps.all(func(p: Pedina) -> bool: return p.posa == "gesto" and p.is_processing())); await create_timer(1.9).timeout
		ok(n + ": torna a riposo", ps.all(func(p: Pedina) -> bool: return p.posa == "ready" and p._ora.libera < 0.001 and not p.is_processing()))
	var p := ps[1]; p.lancia(); await create_timer(0.1).timeout; await p.step(Vector2i(1, 1), true); p.rest(board); await create_timer(0.8).timeout; ok("camminare interrompe il gesto", p.posa == "ready" and p._gesto == null)
	p.lancia(); p.hp = 0; await p.die(); ok("chi cade non finisce il gesto", p.posa == "morto" and not p.visible)
	p.visible = true; p.position = Mappa.at(p.cell); p.steso([] as Array[AABB]); p.hp = 2; p.face(Vector2i(0, 1)); p.rest(board); await create_timer(0.15).timeout; ok("rianimato: si sta rialzando", p._alza and testa(p).origin.y < 1.3); await create_timer(0.8).timeout; ok("rianimato: in piedi", not p._alza and testa(p).origin.y > 1.4 and p.posa == "ready")
	p.visible = false; p.lancia(); ok("chi non si vede non fa gesti", p.posa == "ready")
	for x in ps: x.free()
	# in partita: il lancio aspetta il braccio, la fine aspetta l'esultanza
	Impostazioni.percorso = "user://prova_impostazioni.cfg"; Engine.time_scale = 4.0
	var g: Node = load("res://partita/partita.tscn").instantiate(); root.add_child(g); g.start(true); await create_timer(1.0).timeout
	ok("in partita respirano", g.pieces.filter(func(q: Pedina) -> bool: return q.visible and q._vita > 0.5).size() == Battle.IN_SQUADRA)
	var u: Unit = g.battle.units[1]; u.mano = [Carte.Id.GRANATA] as Array[int]; var dove: Array = g.battle.bersagli(u, Carte.Id.GRANATA); var ap := u.ap; var visto := [false]; var pz: Pedina = g.pieces[1]
	var spia := func() -> void: if pz.posa == "gesto": visto[0] = true
	process_frame.connect(spia); await g._act({type = "card", unit = 1, card = 0, to = dove[-1]}); process_frame.disconnect(spia); ok("la granata muove il braccio e costa come prima", visto[0] and u.ap == ap - 1)
	g.battle.is_over = true; g.battle.winner = 0; g._finish(); ok("fine: esultano, il menu arriva dopo", g.cover.visible and g.cover.modulate.a < 0.01 and g.pieces[0].posa == "gesto"); await create_timer(2.4).timeout; ok("poi il menu si vede", g.cover.modulate.a > 0.99)
	g._finish(); g._menu("PAUSA", "", true); ok("un menu nuovo si vede subito", g.cover.modulate.a == 1.0)
	for q in 5: g.pieces[q].rest(g.map.board)
	await create_timer(1.2).timeout; g.set_process(false); ok("pronti per la misura", g.pieces[0].posa in ["ready", "kneel"] and not g.pieces[0].is_processing())
	var t := Time.get_ticks_usec(); for k in 1000: g.pieces[k % 5].respira(0.01)
	print("costo del respiro: %.0f microsecondi a soldato" % ((Time.get_ticks_usec() - t) / 1000.0)); print("ERRORI %d" % bad); quit(bad)
