extends SceneTree
## Verifica menu+musica: scena menu si costruisce, autoload Musica suona in loop,
## partita parte da pending. Uso: godot --headless --path . -s res://tests/prova_menu.gd
func _init() -> void:
	await process_frame
	var musica: Node = root.get_node_or_null("Musica")
	assert(musica != null, "autoload Musica assente")
	assert(musica.player.stream == null or musica.player.playing, "musica non in riproduzione")
	assert(musica.player.stream == null or musica.player.stream.loop, "loop musica spento")
	assert(AudioServer.get_bus_index("Musica") >= 0, "bus Musica assente")
	var menu: Node = load("res://interfaccia/menu.tscn").instantiate()
	root.add_child(menu)
	await process_frame
	await process_frame
	var buttons := 0
	for n in menu.find_children("*", "Button", true, false):
		buttons += 1
	assert(buttons >= 7, "voci menu mancanti: %d" % buttons)
	var bozza := false
	for n in menu.find_children("*", "Button", true, false):
		if "BOZZA" in n.text: bozza = true
	assert(not bozza, "il gioco e uno solo: niente voce BOZZA nel menu")
	var voci := {}
	for n in menu.find_children("*", "Button", true, false): voci[n.text.trim_prefix("▸  ")] = n
	for via in voci: assert(not "GIOCA  " in via and not "2 GIOCATORI" in via, "voce tolta ancora nel menu: " + via)
	assert(voci.has("DeathMatch") and not voci["DeathMatch"].disabled and menu.first_btn == voci["DeathMatch"], "DeathMatch deve essere la prima voce")
	assert(voci.has("Cooperativa") and not voci["Cooperativa"].disabled, "placca Cooperativa deve aprire il pannello")
	assert(menu.vivo != null and menu.vivo.operatori.size() == 5, "menu 3D vivo: 5 operatori in pattuglia")
	assert(menu.vivo.cam != null and menu.titolo.text == "WAR OR DEATH", "menu 3D vivo: camera e titolo")
	assert(menu.radio != null and menu.radio_img.texture != null, "menu radio: radio intera caricata")
	assert(menu.placche.size() == 6 and menu.luci.size() == 6, "menu radio: sei placche con luce")
	for i in 6:
		assert(menu.placche[i].position == MenuRadio.PLACCHE[i].position and menu.placche[i].size == MenuRadio.PLACCHE[i].size, "menu radio: zona esatta placca %d" % i)
	menu.placche[2].grab_focus()
	await create_timer(0.3).timeout
	assert(menu.luci[2].attiva > 0.8, "menu radio: luce ambra al fuoco")
	for luce in menu.luci:
		assert(luce.stile == "sotto_placca", "menu radio: luce sotto placca, niente contorno storto")
	assert(menu.animazione_radio != null, "menu radio: LED/indicatore/ago animati")
	assert(menu._prossimo_gracchio > 0.0, "menu radio: gracchio raro programmato")
	assert(musica.CANZONE_MENU == musica.TRACK and musica.CANZONE_MENU != "", "canzone menu: punto di sostituzione dichiarato")
	menu.first_btn.grab_focus()
	await process_frame
	menu._show_coop()
	await process_frame
	await process_frame
	var coop := {}
	for n in menu.find_children("*", "Button", true, false): coop[n.text] = n
	assert(coop.has("Cooperativa Locale") and not coop["Cooperativa Locale"].disabled, "Cooperativa Locale deve partire dal pannello")
	var online := false
	for t in coop: if t.begins_with("Cooperativa Online") and coop[t].disabled: online = true
	assert(online, "Cooperativa Online deve vedersi IN ARRIVO ma non partire")
	coop["Cooperativa Locale"].pressed.emit(); assert(menu.nomi.visible, "Cooperativa Locale deve chiedere i nomi"); menu.nomi.hide()
	menu.panel.visible = false
	for misura in [Vector2i(1600, 900), Vector2i(1280, 720), Vector2i(1920, 1200), Vector2i(2560, 1080)]:
		root.size = misura
		await process_frame
		await process_frame
		var esci: Button
		var piede: Label
		for n in menu.find_children("*", "Button", true, false):
			if "Esci" in n.text: esci = n
		for n in menu.find_children("*", "Label", true, false):
			if n.text.begins_with("Un gioco di"): piede = n
		if esci.get_global_rect().end.y > piede.get_global_rect().position.y or esci.get_global_rect().position.y < 0.0 or esci.get_global_rect().end.x > root.size.x:
			print("ERRORE voci del menu fuori posto a ", misura, " esci=", esci.get_global_rect(), " piede=", piede.get_global_rect(), " radio=", menu.radio.get_global_rect(), " scala=", menu.radio.scale)
			quit(1)
			return
	menu.queue_free()
	musica.pending = 1
	var partita: Node = load("res://partita/partita.tscn").instantiate()
	root.add_child(partita)
	await process_frame
	await process_frame
	assert(partita.battle != null, "partita non partita da pending")
	assert(musica.pending == -1, "pending non consumato")
	assert(partita.battle is BattagliaCarte and not partita.cover.visible, "DeathMatch deve aprire subito la partita con le carte")
	print("VERIFICA MENU OK: voci=", buttons, " volume=", musica.volume)
	quit(0)
