extends SceneTree
## Cooperativa Locale: finestra dei nomi, ognuno muove i suoi due di fila, il quinto al computer, il nemico solo dopo tutti. Poi partite intere. Senza schermo.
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
	ok("due operatori a testa e uno al computer", g.divisi == [0, 1, 0, 1, 2])
	g._select(1); ok("quelli dell'altro non si toccano", g.selected != 1 and "NICHOLAS" in g._annuncio.text.to_upper()); g._select(4); ok("e nemmeno quello del computer", g.selected != 4 and "computer" in g._annuncio.text)
	g._select(2); ok("fra i suoi due si cambia, prima di agire", g.selected == 2); g._select(0)
	await g._click(g.reach.keys()[0]); ok("dopo un'azione il soldato e in campo", g.in_campo == 0 and g.tocca == 0); g._select(2); ok("e si puo ancora passare all'altro suo", g.selected == 2); g._select(0); ok("e tornare", g.selected == 0); g._select(1); ok("a quelli dell'altro no", g.selected == 0)
	var barra := InputEventKey.new(); barra.keycode = KEY_SPACE; barra.pressed = true
	g._tregua = 0; g._unhandled_input(barra); ok("SPAZIO: finito col primo, va al suo secondo e il turno resta suo", g.tocca == 0 and g.fatti.is_empty() and g.selected == 2 and g._posato(0) and not g._finito())
	ok("il primo si spegne ma le sue azioni si leggono", g._scheda(g.battle.units[0]).azioni == 1 and g._scheda(g.battle.units[0]).velo); ok("il pulsante dice a chi si passa: " + g._testo_fine()[0], g._testo_fine()[0] == "PASSA A NICHOLAS")
	g._tregua = 0; g._unhandled_input(barra); ok("SPAZIO col secondo: ha finito, ma il turno non se ne va da solo", g._finito() and g.tocca == 0 and g.selected == -1 and g._mosse_rimaste() == 3)
	g._select(0); ok("e si torna al primo, che ha ancora un'azione", g.selected == 0 and not g._finito() and not g._posato(0)); await g._click(g.reach.keys()[0]); ok("usata quella si aspetta ancora lui", g.tocca == 0 and g._finito() and g._mosse_rimaste() == 2)
	g._select(2); g._tregua = 0; await g._click(g.reach.keys()[0]); await g._click(g.reach.keys()[0]); ok("finite tutte le azioni il turno resta suo finche non preme", g.tocca == 0 and g._finito() and g._mosse_rimaste() == 0 and g.fatti.is_empty())
	g._unhandled_input(barra); ok("SPAZIO premuto per abitudine subito dopo l'ultima azione non chiude", g.tocca == 0)
	g._tregua = 0; g._unhandled_input(barra); ok("e poi si: tocca all'altro", g.tocca == 1 and g.fatti == {0: 0, 2: 0} and g.selected == 1 and g._annuncio.text == "TOCCA A NICHOLAS")
	g._unhandled_input(barra); g.end_btn.pressed.emit(); ok("SPAZIO premuto per abitudine non brucia il soldato dell'altro", g.fatti == {0: 0, 2: 0} and g.tocca == 1 and g.selected == 1)
	g._select(3); ok("anche lui sceglie fra i suoi", g.selected == 3); g._select(1)
	var tutti := InputEventKey.new(); tutti.keycode = KEY_SPACE; tutti.pressed = true; tutti.shift_pressed = true; g._unhandled_input(tutti); ok("MAIUSC e SPAZIO: finito con tutti e due, ma lo si conferma", g._finito() and g.tocca == 1 and g._mosse_rimaste() == 4)
	var prima: Vector2i = g.battle.units[4].cell; g._tregua = 0; g._unhandled_input(barra)
	ok("poi il quinto: lo muove il computer, noi si aspetta", g.tocca == 2 and g.battle.current_team == 0 and not g._my_turn() and "COMPUTER" in g._testo_turno()[0])
	var t := 0; while g.battle.current_team == 0 and t < 20000: t += 1; await process_frame
	ok("il quinto ha fatto la sua parte e tocca al nemico", g.battle.current_team == 1 and (g.battle.units[4].cell != prima or g.battle.units[4].ap < Unit.MAX_AP)); await calmo()
	ok("round 2: ricomincia il primo, tutti liberi", g.battle.round_number == 2 and g.tocca == 0 and g.fatti.is_empty() and g.liberi().size() == g.battle.living(0).size())
	# l'ordine del Comandante rimette in gioco chi aveva gia agito
	var solita := Libreria.blu.duplicate(); Libreria.blu = [Unit.Role.COMMANDER, Unit.Role.MEDIC, Unit.Role.HEAVY, Unit.Role.SNIPER, Unit.Role.SCOUT]; g.start(true); while g.busy: await process_frame
	if g.battle.current_team == 0:
		g._select(0); while g.busy: await process_frame
		g.battle.units[2].cell = g.battle.units[0].cell + Vector2i(1, 0); g.battle.units[2].ap = 0; g._posa(2); var usato: bool = g._posato(2); await g._act({type = "ordine", unit = 0, target = 2})
		ok("chi ha agito e riceve l'ordine torna nel giro", usato and not g._posato(2) and g.battle.units[2].ap == 1 and g.liberi().any(func(u: Unit) -> bool: return u.id == 2))
	Libreria.blu = solita
	g._menu("PAUSA", "", true); var testi: Array = g.cover_box.get_children().filter(func(c: Node) -> bool: return c is Button and not c.is_queued_for_deletion()).map(func(c: Button) -> String: return c.text); ok("pausa: ricomincia la cooperativa", "Ricomincia Cooperativa" in testi); g.cover.visible = false
	# partite intere con mosse a caso: ognuno deve finire i suoi prima che tocchi all'altro
	for k in 2:
		g.start(true); var ultimo := -1; var giro := 0; var storti := 0; var mosse := 0; var suoi := 0; var dove: Vector2i = g.battle.units[4].cell
		while not g.battle.is_over and mosse < 1500:
			await calmo(); if g.battle.is_over: break
			if g.battle.units[4].cell != dove or not g.battle.units[4].is_alive(): dove = g.battle.units[4].cell; suoi += 1   # il quinto si muove, o e gia caduto
			if g.tocca == 2:   # il quinto si muove da solo: qui si aspetta e basta
				var r: int = g.battle.round_number; var att := 0
				while not g.battle.is_over and g.battle.round_number == r and g.battle.current_team == 0 and g.tocca == 2 and att < 20000: att += 1; await process_frame
				if att >= 20000: storti += 1; break
				giro = -1; continue
			mosse += 1
			if g.battle.round_number != giro: giro = g.battle.round_number
			elif g.in_campo < 0 and g.fatti.size() > 0 and g.fatti.values()[-1] < 2 and g.tocca != g.fatti.values()[-1] and not g.liberi(g.fatti.values()[-1]).is_empty(): storti += 1
			if g.selected >= 0 and g.divisi[g.selected] != g.tocca: storti += 1
			if g._finito(): await g.end_turn(); continue
			if g.battle.current_team != 0 or g.selected < 0 or g.fatti.has(g.selected): storti += 1; g._select_next()
			var u: Unit = g.battle.get_unit(g.selected); var bersagli: Array = g.battle.visible_enemies(0).filter(func(n: Unit) -> bool: return not g.battle.preview_shot(u, n).is_empty())
			if not u.mano.is_empty() and randf() < 0.4:
				await g._scegli_carta(randi() % u.mano.size())
				if g.in_uso >= 0:
					var b: Array = g._bersagli()
					if b.is_empty(): g._posa(g.selected); g._select_next()
					else: await g._click(b.pick_random())
			elif not bersagli.is_empty(): await g._click(bersagli[0].cell)
			elif not g.reach.is_empty() and randf() < 0.85: var c: Array = g.reach.keys(); c.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.x > b.x); await g._click(c[randi() % mini(4, c.size())])
			else: g._posa(g.selected); g._select_next()
		ok("partita %d finita al round %d, %d mosse, turni storti %d, turni del quinto %d" % [k + 1, g.battle.round_number, mosse, storti, suoi], g.battle.is_over and storti == 0 and suoi > 0)
		var attesa := 0   # la partita e decisa prima che finiscano le animazioni: il menu arriva dopo
		while not g.cover.visible and attesa < 20000: attesa += 1; await process_frame
		var capo: String = g.cover_box.get_children().filter(func(c: Node) -> bool: return c is Label and not c.is_queued_for_deletion())[0].text; ok("titolo di fine: " + capo, capo in ["VITTORIA", "SCONFITTA", "PAREGGIO"])
	print("ERRORI %d" % bad); quit(bad)
