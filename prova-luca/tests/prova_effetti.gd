extends SceneTree
## Effetti in partita: compaiono quando devono, si puliscono da soli, non svelano chi e nascosto. Senza schermo.
var g: Node; var bad := 0
func ok(n: String, v: bool) -> void:
	print("OK      " if v else "ERRORE  ", n)
	if not v: bad += 1
func aspetta(s: float) -> void: await create_timer(s).timeout
func _init() -> void: _run()
func _run() -> void:
	Impostazioni.percorso = "user://prova_impostazioni.cfg"; Engine.time_scale = 4.0
	g = load("res://partita/partita.tscn").instantiate(); root.add_child(g); await process_frame
	g.start(true); var b: BattagliaCarte = g.battle; var e: Effetti = g.effetti; var tav := g.map.board as TavolaCarte
	b.units[1].cell = Vector2i(9, 8); b.units[2].cell = Vector2i(9, 6); b.units[6].cell = Vector2i(11, 7); b._refresh_sight()
	for p in g.pieces: p.cell = b.units[p.unit_id].cell; p.position = Mappa.at(p.cell)
	g._show_side(true)
	for n: String in Armeria.ARMI: var r: Array = Armeria.ARMI[n].raffica; ok("raffica %s: da 1 a 8 colpi, meno di un secondo" % n, r[0] in range(1, 9) and r[0] * r[1] < 1.0)
	for caso in [[true, 0], [true, 1], [false, 0]]:
		var hp: int = g.pieces[6].hp; await g._shot({type = "shot", unit = 1, target = 6, hit = caso[0], damage = 1 if caso[0] else 0, absorbed = caso[1], seen_by = [0, 1]})
		ok("sparo, colpito %s, scudo %d" % caso, g.pieces[6].hp == hp - (1 if caso[0] else 0))
	ok("lo sparo scuote la vista e poi si ferma", g.rig._scossa < 0.3); await aspetta(3.0); ok("vista ferma", g.rig._scossa == 0.0); ok("niente resta in scena dopo gli spari", e.get_child_count() == 0)
	# granata
	var picco := [0.0]; var guarda := func() -> void: picco[0] = maxf(picco[0], g.rig._scossa)   # il picco: a computer carico, alla fine la scossa e gia passata
	process_frame.connect(guarda); var zona := Vector2i(11, 7); await g._effetto_carta({id = Carte.Id.GRANATA, to = zona, unit = 1}, g.pieces[1], Mappa.at(zona)); await process_frame; process_frame.disconnect(guarda); ok("granata: bruciatura a terra e scossa forte", e._segni.size() == 1 and picco[0] > 0.3)
	# lancio di chi non si vede: parte dall'alto, sopra il bersaglio
	var chi: Pedina = g.pieces[7]; chi.visible = false; var giro := chi._yaw_meta; g._effetto_carta({id = Carte.Id.GRANATA, to = zona, unit = 7}, chi, Mappa.at(zona)); var volo := e.get_child(-1) as Node3D; var c := Mappa.at(zona)
	ok("lanciatore nascosto non svelato", Vector2(volo.position.x - c.x, volo.position.z - c.z).length() < 0.01 and chi._yaw_meta == giro and not chi.visible); await aspetta(4.0)
	for i in Effetti.SEGNI_MASSIMI + 5: e._segno(c)
	ok("bruciature limitate", e._segni.size() == Effetti.SEGNI_MASSIMI)
	# fumo
	for q in Carte.area(zona, 1, tav): tav.fumo[q] = 2
	await g._effetto_carta({id = Carte.Id.FUMOGENO, to = zona, unit = 1}, g.pieces[1], Mappa.at(zona)); ok("fumo sulle caselle giuste", e.fumo.size() == 9 and e.fumo.keys().all(func(q): return tav.fumo.has(q)))
	tav.fumo.clear(); await g._play([{type = "turn", team = 1, round = 1, seen_by = [0, 1]}] as Array[Dictionary]); ok("fumo finito: si dirada", e.fumo.is_empty())
	# drone
	await g._effetto_carta({id = Carte.Id.DRONE, to = zona, unit = 1}, g.pieces[1], Mappa.at(zona)); ok("drone sopra l'area", e.droni.size() == 1 and e.droni[0].position.distance_to(c) < 3.0)
	await g._play([{type = "turn", team = 1, round = 1, seen_by = [0, 1]}] as Array[Dictionary]); ok("drone via a fine turno", e.droni.is_empty())
	e.drone(c, 5); tav.fumo[zona] = 4; g._show_side(true); ok("cambio giocatore: drone via subito, fumo gia al suo posto", e.droni.is_empty() and e.fumo.size() == 1)
	for id in [Carte.Id.PIASTRA, Carte.Id.GIUBBOTTO, Carte.Id.MIRA, Carte.Id.PERFORANTE, Carte.Id.SCATTO]: await g._effetto_carta({id = id, to = b.units[1].cell, unit = 1}, g.pieces[1], g.pieces[1].position)
	e.cassa(c); g._tonfo([zona, Vector2i(3, 3)]); await aspetta(3.0)
	ok("restano solo fumo e bruciature", e.get_child_count() == 1 + Effetti.SEGNI_MASSIMI)
	g.start(true); await process_frame; await process_frame; ok("nuova partita: scena pulita", e.get_child_count() == 0 and e.fumo.is_empty() and e._segni.is_empty())
	print("ERRORI %d" % bad); quit(bad)
