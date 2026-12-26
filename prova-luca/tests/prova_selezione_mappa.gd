extends SceneTree
## Selezione mappa da menu: una carta per mappa con anteprima, ultima scelta evidenziata
## e col fuoco, click parte subito, CASUALE ne sceglie una, indietro/Esc
## torna al menu. DeathMatch e Cooperativa Locale partono sulla mappa scelta.
## Uso: godot --headless --path . -s res://tests/prova_selezione_mappa.gd

var errori := 0


func ok(nome: String, cond: bool) -> void:
	if cond:
		print("OK   ", nome)
	else:
		errori += 1
		print("ERRORE ", nome)


func _init() -> void:
	await process_frame
	root.size = Vector2i(1600, 900)
	Mappa.file = "user://prova_selezione_mappa.cfg"
	Libreria.file = "user://prova_selezione_squadra.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Mappa.file))
	# anteprime vere per tutte
	for id in ["magazzino", "supermercato", "uffici", "favela", "trincee", "ospedale"]:
		var t := AnteprimeMappa.texture(id)
		ok("anteprima " + id, t != null and t.get_width() == 720 and t.get_height() == 402)
	# ultima scelta salvata: evidenziata e col fuoco all'apertura
	for via in ["citta", "tavola"]: Mappa.imposta_scelta(via); ok("tolta " + via + ": si riparte dal Magazzino", Mappa.scelta() == "magazzino")
	Mappa.imposta_scelta("uffici")
	var sel := SelezioneMappa.new()
	root.add_child(sel)
	await process_frame
	sel.apri("DEATHMATCH")
	await process_frame
	ok("sei carte e la casuale nello schermo", sel.carte.size() == 6 and sel.btn_casuale.get_global_rect().end.x <= 1600.0 and sel.carte[0].get_global_rect().position.x >= 0.0)
	ok("nomi carte", sel.carte[0].text == "MAGAZZINO" and sel.carte[1].text == "SUPERMERCATO" and sel.carte[2].text == "UFFICI" and sel.carte[3].text == "FAVELA" and sel.carte[4].text == "TRINCEE" and sel.carte[5].text == "OSPEDALE")
	ok("ultima scelta evidenziata", sel.distintivi[2].visible and [0, 1, 3, 4, 5].all(func(i: int) -> bool: return not sel.distintivi[i].visible))
	ok("fuoco sull'ultima scelta", sel.carte[2].has_focus())
	ok("frecce tra le carte", sel.carte[0].focus_neighbor_right == sel.carte[0].get_path_to(sel.carte[1]) and sel.carte[2].focus_neighbor_left == sel.carte[2].get_path_to(sel.carte[1]))
	ok("casuale evidente", sel.btn_casuale.visible and "CASUALE" in sel.btn_casuale.text)
	# la mappa vera in 3D, la pianta e i numeri letti da lei; il menu dietro non si disegna
	ok("il menu 3D dietro si spegne", root.disable_3d)
	for i in 6:
		sel.carte[i].grab_focus(); await create_timer(0.35).timeout
		var id: String = SelezioneMappa.MAPPE[i].id; var m: Mappa = sel._pronte[id].get_meta("mappa")
		ok("in 3D " + id, m.is_inside_tree() and m.get_child_count() > 20 and sel._vista.get_children().filter(func(n: Node) -> bool: return n.has_meta("mappa")).size() == 1 and sel._nome.text == SelezioneMappa.MAPPE[i].nome)
		ok("pianta e numeri " + id, sel.pianta._casse.size() >= 8 and sel.pianta._via[0].size() >= 5 and sel._numeri[0].text == "%d×%d" % [m.dimensione.x, m.dimensione.y] and int(sel._numeri[1].text) == sel.pianta._casse.size() and int(sel._numeri[2].text) > 20)
	# col mouse: il primo click mostra, il secondo sceglie
	var clic := func(c: Control) -> void:
		for giu in [true, false]:
			var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_LEFT; e.pressed = giu; e.position = c.get_global_rect().get_center(); e.global_position = e.position; Input.parse_input_event(e); Input.flush_buffered_events(); await process_frame
	var viste: Array[String] = []; var segna := func(id: String) -> void: viste.append(id)
	sel.scelta.connect(segna)
	await clic.call(sel.carte[1]); ok("primo click mostra soltanto", viste.is_empty() and sel.visible and sel.mostrata == 1)
	await clic.call(sel.carte[1]); ok("secondo click sceglie", viste == ["supermercato"] and not sel.visible)
	ok("chiusa: il menu 3D torna e le mappe si liberano", not root.disable_3d and sel._pronte.is_empty())
	sel.apri("DEATHMATCH"); await process_frame; sel.carte[2].grab_focus(); sel.btn_gioca.pressed.emit(); ok("GIOCA QUI sceglie quella mostrata", viste[-1] == "uffici" and not sel.visible)
	var giro: float = sel._giro; sel._tiene = true; var mosso := InputEventMouseMotion.new(); mosso.relative = Vector2(100, 0); sel._gira_mappa(mosso); sel._tiene = false; ok("trascinando la mappa gira", sel._giro < giro - 20.0)
	sel.scelta.disconnect(segna); sel.apri("DEATHMATCH"); await process_frame
	# click su una carta: sceglie, salva, chiude
	var scelte: Array[String] = []
	sel.scelta.connect(func(id: String) -> void: scelte.append(id))
	sel.carte[0].pressed.emit()
	ok("click carta sceglie e salva", scelte == ["magazzino"] and Mappa.scelta() == "magazzino" and not sel.visible)
	# casuale: una delle sei, salvata uguale a quella partita
	sel.apri("DEATHMATCH")
	await process_frame
	sel.btn_casuale.pressed.emit()
	ok("casuale sceglie una delle sei e la salva", scelte.size() == 2 and scelte[1] in ["magazzino", "supermercato", "uffici", "favela", "trincee", "ospedale"] and Mappa.scelta() == scelte[1] and not sel.visible)
	var uscite := {}
	for i in 120: sel._casuale(); uscite[scelte[-1]] = true
	ok("a caso escono tutte", uscite.size() == 6); scelte.resize(2); Mappa.imposta_scelta(scelte[1])
	# indietro ed Esc chiudono senza cambiare la scelta salvata
	var indietro := [0]
	sel.indietro.connect(func() -> void: indietro[0] += 1)
	sel.apri("DEATHMATCH")
	await process_frame
	sel.btn_indietro.pressed.emit()
	ok("indietro chiude", indietro[0] == 1 and not sel.visible and Mappa.scelta() == scelte[1])
	sel.apri("DEATHMATCH")
	await process_frame
	var esc := InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.pressed = true
	sel._input(esc)
	ok("Esc chiude", indietro[0] == 2 and not sel.visible)
	sel.queue_free()
	await process_frame
	# DeathMatch dal menu: GIOCA -> DeathMatch -> selezione -> carta -> partita su quella mappa
	var menu: Node = load("res://interfaccia/menu.tscn").instantiate()
	root.add_child(menu)
	await process_frame
	await process_frame
	menu.first_btn.pressed.emit()   # GIOCA, e li dentro DeathMatch
	await process_frame
	await process_frame
	for n in menu.find_children("*", "Button", true, false):
		if n.text == "DeathMatch" and not n.is_queued_for_deletion():
			n.pressed.emit()
			break
	await process_frame
	await process_frame
	var vs_cpu: Button
	for n in menu.find_children("*", "Button", true, false):
		if n.text == "DeathMatch vs CPU": vs_cpu = n
	ok("DeathMatch apre il pannello CPU/online", vs_cpu != null and not vs_cpu.disabled)
	vs_cpu.pressed.emit()
	await process_frame
	ok("DeathMatch vs CPU apre la selezione", menu.selezione.visible)
	menu.selezione.carte[1].pressed.emit()
	ok("poi l'avversario", menu.avversario.visible and not menu.squadra.visible)
	menu.avversario.schede[0].pressed.emit()
	ok("poi la squadra", menu.squadra.visible)
	menu.squadra.inizia.pressed.emit()
	for i in 6: await process_frame
	ok("DeathMatch parte sul Supermercato scelto", current_scene != null and current_scene.map is MappaSupermercato and current_scene.battle != null and Mappa.scelta() == "supermercato")
	Mappa.imposta_scelta("uffici"); ok("dagli Uffici si va alla Favela", current_scene._prossima_mappa() == ["favela", "Favela"]); Mappa.imposta_scelta("favela"); ok("dalla Favela si va alle Trincee", current_scene._prossima_mappa() == ["trincee", "Trincee"]); Mappa.imposta_scelta("trincee"); ok("dalle Trincee si va all'Ospedale", current_scene._prossima_mappa() == ["ospedale", "Ospedale"]); Mappa.imposta_scelta("ospedale"); ok("dall'Ospedale si torna al Magazzino", current_scene._prossima_mappa() == ["magazzino", "Magazzino"]); Mappa.imposta_scelta("supermercato")
	ok("pausa ESC coerente con la scelta", current_scene._prossima_mappa() == ["uffici", "Uffici"])
	# Cooperativa Locale: nomi -> selezione -> carta -> coop su quella mappa
	root.get_node("Musica").torna_menu()
	for i in 6: await process_frame
	menu = current_scene
	menu._show_coop()
	await process_frame
	await process_frame
	var locale: Button
	for n in menu.find_children("*", "Button", true, false):
		if n.text == "Cooperativa Locale": locale = n
	locale.pressed.emit()
	await process_frame
	ok("Cooperativa Locale chiede i nomi", menu.nomi.visible)
	menu.nomi.campi[0].text = "Nicholas"
	menu.nomi.campi[1].text = "Luca"
	menu.nomi.inizia.pressed.emit()
	await process_frame
	ok("dopo i nomi si sceglie la mappa", menu.selezione.visible and "COOPERATIVA" in menu.selezione._modo.text)
	menu.selezione.carte[2].pressed.emit()
	menu.avversario.schede[4].pressed.emit()
	ok("poi avversario e squadra", menu.squadra.visible)
	menu.squadra.inizia.pressed.emit()
	await process_frame
	ok("e alla fine chi comanda chi: due, due e il computer", menu.divisione.visible and menu.divisione.divisi.count(0) == 2 and menu.divisione.divisi.count(1) == 2 and menu.divisione.divisi.count(2) == 1)
	menu.divisione.inizia.pressed.emit()
	for i in 6: await process_frame
	ok("Cooperativa parte sugli Uffici scelti coi nomi", current_scene != null and current_scene.map is MappaUffici and current_scene.nomi == ["Nicholas", "Luca"] and Mappa.scelta() == "uffici")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Mappa.file))
	if errori > 0:
		print("SELEZIONE MAPPA: ", errori, " errori")
		quit(1)
		return
	print("VERIFICA SELEZIONE MAPPA OK")
	quit(0)
