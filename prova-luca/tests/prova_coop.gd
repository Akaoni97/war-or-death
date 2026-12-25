extends SceneTree
## Cooperativa Locale: finestra dei nomi, un soldato a testa a ruota, computer solo dopo tutti. Poi partite intere. Senza schermo.
var bad := 0; var g: Node
func ok(n: String, v: bool) -> void:
	print("OK      " if v else "ERRORE  ", n)
	if not v: bad += 1
func _init() -> void: _run()
func calmo() -> void:
	var t := 0
	while g.busy and not g.battle.is_over and t < 20000: t += 1; await process_frame
func _run() -> void:
	Impostazioni.percorso = "user://prova_impostazioni.cfg"; FinestraNomi.file = "user://prova_nomi.cfg"; DirAccess.remove_absolute(ProjectSettings.globalize_path(FinestraNomi.file)); await process_frame; seed(5)
	var f := FinestraNomi.new(); root.add_child(f); var usciti := []; f.pronti.connect(func(n: Array[String]) -> void: usciti.append(n)); f.apri()
	f.inizia.pressed.emit(); ok("senza nomi non parte", f.visible and usciti.is_empty() and f.errore.text != "")
	f.campi[0].text = " Luca "; f.campi[1].text = "luca"; f.inizia.pressed.emit(); ok("nomi uguali non parte", f.visible and usciti.is_empty())
	f.campi[1].text = "Nicholas"; f.campi[1].text_submitted.emit(""); ok("con due nomi parte", not f.visible and usciti == [["Luca", "Nicholas"]])
	f.apri(); ok("nomi ricordati", f.campi[0].text == "Luca" and f.campi[1].text == "Nicholas"); f.free(); DirAccess.remove_absolute(ProjectSettings.globalize_path(FinestraNomi.file))
	var m := root.get_node("Musica"); m.nomi = usciti[0]; m.pending = 1; Engine.time_scale = 30.0
	g = load("res://partita/partita_coop.tscn").instantiate(); root.add_child(g); await process_frame
	ok("parte coi nomi e contro il computer", g.nomi == usciti[0] and g.cpu != null and g.tocca == 0 and "LUCA" in g._testo_turno()[0] and g._annuncio.text == "TOCCA A LUCA")
	g._select(1); g._select(4); ok("prima di agire si cambia soldato", g.selected == 4); g._select(1)
	await g._click(g.reach.keys()[0]); ok("dopo un'azione il soldato e suo", g.in_campo == 1 and g.tocca == 0); g._select(3); ok("e non si cambia piu", g.selected == 1)
	g.end_turn(); ok("PASSA: tocca all'altro", g.tocca == 1 and g.fatti == {1: 0} and g.in_campo == -1 and g.selected != 1); g._select(1); ok("chi ha agito non si riusa", g.selected != 1)
	ok("il riquadro dice chi l'ha usato", g._scheda(g.battle.units[1]).nota == "Luca" and g._scheda(g.battle.units[1]).azioni == 0)
	g._select(0); await g._click(g.reach.keys()[0]); await g._click(g.reach.keys()[0]); ok("finite le 2 azioni si passa da soli", g.tocca == 0 and g.fatti == {1: 0, 0: 1})
	g._select(2); g.end_turn(); g._select(3); g.end_turn(); ok("quinto soldato al primo giocatore, il computer aspetta", g.tocca == 0 and g.battle.current_team == 0 and g.liberi().size() == 1)
	g.end_turn(); ok("dopo il quinto tocca al computer", g.battle.current_team == 1 and g.busy); await calmo()
	ok("round 2: comincia l'altro, tutti liberi", g.battle.round_number == 2 and g.tocca == 1 and g.fatti.is_empty() and g.liberi().size() == g.battle.living(0).size())
	# l'ordine del Comandante rimette in gioco chi aveva gia agito
	var solita := Libreria.blu.duplicate(); Libreria.blu = [Unit.Role.COMMANDER, Unit.Role.MEDIC, Unit.Role.HEAVY, Unit.Role.SNIPER, Unit.Role.SCOUT]; g.start(true); while g.busy: await process_frame
	if g.battle.current_team == 0:
		g._select(1); g.end_turn(); while g.busy: await process_frame
		g.battle.units[1].cell = g.battle.units[0].cell + Vector2i(0, 1); g.battle.units[1].ap = 0; var usato: bool = g.fatti.has(1); g._select(0); await g._act({type = "ordine", unit = 0, target = 1})
		ok("chi ha agito e riceve l'ordine torna nel giro", usato and not g.fatti.has(1) and g.battle.units[1].ap == 1 and g.liberi().any(func(u: Unit) -> bool: return u.id == 1))
	Libreria.blu = solita
	g._menu("PAUSA", "", true); var testi: Array = g.cover_box.get_children().filter(func(c: Node) -> bool: return c is Button and not c.is_queued_for_deletion()).map(func(c: Button) -> String: return c.text); ok("pausa: ricomincia la cooperativa", "Ricomincia Cooperativa" in testi); g.cover.visible = false
	# partite intere con mosse a caso: i turni devono sempre alternarsi
	for k in 2:
		g.start(true); var ultimo := -1; var giro := 0; var storti := 0; var mosse := 0
		while not g.battle.is_over and mosse < 1500:
			await calmo(); if g.battle.is_over: break
			mosse += 1
			if g.battle.round_number != giro: giro = g.battle.round_number; if g.tocca != (giro - 1) % 2: storti += 1
			elif g.in_campo < 0 and g.fatti.size() > 0 and g.tocca == g.fatti.values()[-1]: storti += 1
			if g.battle.current_team != 0 or g.selected < 0 or g.fatti.has(g.selected): storti += 1; g._select_next()
			var u: Unit = g.battle.get_unit(g.selected); var bersagli: Array = g.battle.visible_enemies(0).filter(func(n: Unit) -> bool: return not g.battle.preview_shot(u, n).is_empty())
			if not u.mano.is_empty() and randf() < 0.4:
				await g._scegli_carta(randi() % u.mano.size())
				if g.in_uso >= 0:
					var b: Array = g._bersagli()
					if b.is_empty(): g.in_uso = -1; g.end_turn()
					else: await g._click(b.pick_random())
			elif not bersagli.is_empty(): await g._click(bersagli[0].cell)
			elif not g.reach.is_empty() and randf() < 0.85: var c: Array = g.reach.keys(); c.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.x > b.x); await g._click(c[randi() % mini(4, c.size())])
			else: g.end_turn()
		ok("partita %d finita al round %d, %d mosse, turni storti %d" % [k + 1, g.battle.round_number, mosse, storti], g.battle.is_over and storti == 0)
		var attesa := 0   # la partita e decisa prima che finiscano le animazioni: il menu arriva dopo
		while not g.cover.visible and attesa < 20000: attesa += 1; await process_frame
		var capo: String = g.cover_box.get_children().filter(func(c: Node) -> bool: return c is Label and not c.is_queued_for_deletion())[0].text; ok("titolo di fine: " + capo, capo in ["VITTORIA", "SCONFITTA", "PAREGGIO"])
	print("ERRORI %d" % bad); quit(bad)
