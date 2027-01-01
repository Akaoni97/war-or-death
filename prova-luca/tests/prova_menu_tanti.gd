extends SceneTree
## I giri del menu in tre e in quattro, fino alla partita: quanti siete, nomi, mappa, squadre, chi comanda chi. E tornando a uno o a due non resta niente in giro.
var bad := 0; var m: Node
func ok(n: String, v: bool) -> void:
	print("OK      " if v else "ERRORE  ", n)
	if not v: bad += 1
func fr(n := 3) -> void:
	for i in n: await process_frame
func apri() -> void:
	if current_scene != null: unload_current_scene()
	await fr(); m = load("res://interfaccia/menu.tscn").instantiate(); root.add_child(m); current_scene = m; await fr(5)
func siete(modo: String, n: int, nomi: Array) -> void:
	if modo in ["deathmatch", "coop"]:   # le teste stanno sulla schermata, i tasti restano tre
		m._show_gioca(); await fr(); m.schermata.bottoni[0 if modo == "deathmatch" else 3].pressed.emit(); await fr()
		for k in range(3, n + 1): m.schermata.teste.get_child(k - 2).pressed.emit(); await fr()
		ok("%s in %d: la schermata resta quella, coi suoi tre tasti" % [modo, n], m.schermata != null and m.schermata.bottoni.size() == 4 and m.schermata.teste.quante == n and m._persone == n); m.schermata.bottoni[0].pressed.emit(); await fr()
		m.nomi.indietro.pressed.emit(); await fr(); ok("INDIETRO dai nomi torna li", m.schermata != null and m.schermata.visible and not m.giocatori.visible); m.schermata.bottoni[0].pressed.emit(); await fr()
	else: m._chiedi_quanti(modo, m._titolo_modo(modo)); m.giocatori._siete(n, false); m.giocatori.tasti.locale.pressed.emit(); await fr()
	for i in nomi.size(): m.nomi.campi[i].text = nomi[i]
	m.nomi.inizia.pressed.emit(); await fr()
func partita(nome: String) -> bool:
	var fine := Time.get_ticks_msec() + 20000
	while Time.get_ticks_msec() < fine and not (current_scene != null and current_scene != m and current_scene.is_node_ready() and current_scene.scene_file_path.ends_with(nome + ".tscn")): await process_frame
	await fr(5); return current_scene != null and current_scene.scene_file_path.ends_with(nome + ".tscn")


func _init() -> void:
	await process_frame; Impostazioni.percorso = "user://prova_impostazioni.cfg"; FinestraNomi.file = "user://prova_menu_tanti.cfg"; Carriera.file = "user://prova_carriera_tanti.cfg"; Sorteggio.attivo = false; Presa.spenta = true
	for f in [FinestraNomi.file]: if FileAccess.file_exists(f): DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	var mu := root.get_node("Musica"); await apri()
	# DeathMatch in quattro
	await siete("deathmatch", 4, ["Luca", "luca", "Anna", "Bruno"]); ok("due nomi uguali non vanno", m.nomi.visible)
	for i in 4: m.nomi.campi[i].text = ["Luca", "Nicholas", "Anna", "Bruno"][i]
	m.nomi.inizia.pressed.emit(); await fr(); ok("si sceglie la mappa", m.selezione.visible and not m.nomi.visible); m.selezione._scegli("magazzino"); m.selezione.visible = false; await fr()
	ok("prima la squadra blu: " + m.squadra._titolo.text if "_titolo" in m.squadra else "prima la squadra blu", m.squadra.visible); var blu := Libreria.blu.duplicate(); m.squadra.inizia.pressed.emit(); await fr(); ok("poi la rossa", m.squadra.visible and not m.divisione.visible)
	m.squadra.inizia.pressed.emit(); await fr(); ok("chi comanda chi nei blu", m.divisione.visible and m.divisione.nomi == ["Luca", "Nicholas"] and m.divisione.di_chi == "SQUADRA BLU" and Libreria.blu == blu)
	m.divisione._dai(4, 0); m.divisione.inizia.pressed.emit(); await fr(); ok("e nei rossi", m.divisione.visible and m.divisione.nomi == ["Anna", "Bruno"] and m.divisione.di_chi == "SQUADRA ROSSA"); m.divisione.inizia.pressed.emit()
	ok("parte il DeathMatch a squadre", await partita("partita_coop") and mu.a_squadre and mu.nomi == ["Luca", "Nicholas", "Anna", "Bruno"]); var g := current_scene
	ok("cinque e cinque, divisi come detto: %s %s" % [g.divisi, g.divisi_rossi], g.battle.units.size() == 10 and g.a_squadre and g.divisi[4] == 0 and g.divisi.count(0) == 2 and g.divisi.count(1) == 2 and g.divisi.count(9) == 1 and g.divisi_rossi.count(2) == 2 and g.divisi_rossi.count(3) == 2 and g.cpu == null)
	# in tre: la squadra intera non si divide
	await apri(); await siete("deathmatch", 3, ["Luca", "Nicholas", "Anna"]); m.selezione._scegli("magazzino"); m.selezione.visible = false; await fr(); m.squadra.inizia.pressed.emit(); await fr(); m.squadra.inizia.pressed.emit(); await fr()
	ok("in tre si divide solo la rossa", m.divisione.visible and m.divisione.nomi == ["Nicholas", "Anna"]); m.divisione.inizia.pressed.emit()
	ok("parte uno contro due", await partita("partita_coop") and current_scene.divisi == [0, 0, 0, 0, 0] and current_scene.divisi_rossi.count(1) == 2 and current_scene.divisi_rossi.count(2) == 2)
	# cooperativa in tre, e le stanze online
	await apri(); await siete("coop", 3, ["Luca", "Nicholas", "Anna"]); ok("la Cooperativa va in sei", m.selezione.visible and Battle.IN_SQUADRA == 6 and "in tre" in m.selezione._modo.text); m.selezione._scegli("magazzino"); m.avversario.schede[0].pressed.emit(); await fr(); m.squadra.inizia.pressed.emit(); await fr(); m.divisione.inizia.pressed.emit()
	ok("e parte sei contro sei", await partita("partita_coop") and current_scene.battle.living(0).size() == 6 and current_scene.battle.living(1).size() == 6)
	for x: Array in [["deathmatch", 4], ["coop", 3]]:
		await apri(); m.call("_show_" + x[0], x[1]); await fr(); m.schermata.bottoni[1].pressed.emit(); await fr(); var base: Dictionary = m._config_online_base(x[0]); ok("CREA STANZA %s in %d" % x, m.selezione.visible and m._online_crea and base.persone == x[1] and Battle.IN_SQUADRA == (5 if x[0] == "deathmatch" else 6))
	m._show_deathmatch(); await fr(); ok("riaprendo la voce si e di nuovo in due", m._persone == 2 and m.schermata.bottoni[0].text == "DeathMatch vs CPU")
	# sopravvivenza in tre
	await apri(); await siete("zombie", 3, ["Luca", "Nicholas", "Anna"]); ok("in tre si sceglie la notte", m.notte.visible); m.notte._scegli("via_di_casa"); m.notte.visible = false; await fr(); ok("sei posti nella squadra", m.squadra.visible and Battle.IN_SQUADRA == 6 and m.squadra.posti.filter(func(p: Control) -> bool: return p.visible).size() == 6)
	m.squadra.inizia.pressed.emit(); await fr(); ok("due a testa, niente computer", m.divisione.visible and m.divisione.divisi.size() == 6 and not 9 in m.divisione.divisi and m.divisione.colonne[5].visible); m.divisione.inizia.pressed.emit()
	ok("parte coi sei", await partita("partita_zombie") or current_scene != m); ok("due a testa in campo: %s" % str(current_scene.divisi), current_scene.battle.living(0).size() == 6 and range(3).all(func(k: int) -> bool: return current_scene.divisi.count(k) == 2))
	# da soli dopo essere stati in tre
	await apri(); mu.in_due = false; m._open_panel("DEATHMATCH", "deathmatch", ""); ok("tornando al menu si e di nuovo in cinque", Battle.IN_SQUADRA == 5)
	unload_current_scene(); await fr(); Giocatori.imposta(); for f in [FinestraNomi.file, Carriera.file]: if FileAccess.file_exists(f): DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	print("ERRORI %d" % bad); quit(bad)
