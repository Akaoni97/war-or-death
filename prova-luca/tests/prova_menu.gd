extends SceneTree
## Verifica menu+musica: scena menu si costruisce, autoload Musica suona in loop,
## partita parte da pending. Uso: godot --headless --path . -s res://tests/prova_menu.gd
func _init() -> void:
	await process_frame
	Mappa.file = "user://prova_menu_mappa.cfg"   # le scelte fatte qui non toccano le altre prove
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
	for via in voci: assert(not "2 GIOCATORI" in via, "voce tolta ancora nel menu: " + via)
	assert(voci.has("GIOCA") and not voci["GIOCA"].disabled and menu.first_btn == voci["GIOCA"], "GIOCA deve essere la prima voce (Luca 25/12)")
	assert(not voci.has("DeathMatch") and not voci.has("Cooperativa"), "le modalita stanno dentro GIOCA, non sulle placche")
	assert(menu.vivo != null and menu.vivo.scene.blu.size() == 3 and menu.vivo.scene.rossi.size() == 3, "menu 3D vivo: tre operatori e tre nemici")
	assert(menu.vivo.cam != null, "menu 3D vivo: camera")
	assert(menu.radio is RadioMenu and menu.placche.size() == 6, "menu radio: sei tasti (il resto in prova_radio.gd)")
	assert(musica.CANZONE_MENU == "res://audio/Before_the_Iron_Gates.mp3" and musica.TRACK == musica.CANZONE_MENU, "canzone menu Before the Iron Gates")
	assert(musica.player.stream != null and musica.player.stream.loop, "canzone menu in loop")
	musica.in_partita()
	await create_timer(1.7).timeout
	assert(musica.player.stream_paused and musica._gain <= -39.0, "canzone menu sfumata e ferma in partita")
	musica.in_menu(0.2)
	await create_timer(0.3).timeout
	assert(musica.player.playing and not musica.player.stream_paused and musica._gain > -10.0, "canzone menu ripresa al ritorno")
	menu.first_btn.grab_focus()
	await process_frame
	menu._show_coop()
	await process_frame
	await process_frame
	var coop := {}
	for n in menu.find_children("*", "Button", true, false): coop[n.text] = n
	assert(coop.has("Cooperativa Locale") and not coop["Cooperativa Locale"].disabled, "Cooperativa Locale deve partire dal pannello")
	var online := false
	for t in coop: if t.begins_with("Cooperativa Online") and not coop[t].disabled: online = true
	assert(online, "Cooperativa Online deve partire dal pannello")
	coop["Cooperativa Locale"].pressed.emit(); assert(menu.nomi.visible, "Cooperativa Locale deve chiedere i nomi"); menu.nomi.hide()
	menu._show_deathmatch()
	await process_frame
	await process_frame
	var dm := {}
	for n in menu.find_children("*", "Button", true, false): dm[n.text] = n
	assert(dm.has("DeathMatch vs CPU") and not dm["DeathMatch vs CPU"].disabled, "DeathMatch vs CPU deve partire")
	assert(dm.has("DeathMatch Online · CREA STANZA") and not dm["DeathMatch Online · CREA STANZA"].disabled, "DeathMatch Online crea deve partire")
	assert(dm.has("DeathMatch Online · UNISCITI") and not dm["DeathMatch Online · UNISCITI"].disabled, "DeathMatch Online unisciti deve partire")
	assert(menu.placche.map(func(b: Button) -> String: return b.text) == ["GIOCA", "Come si gioca", "Opzioni", "Crediti", "Sviluppatori", "Esci"], "sei placche, GIOCA prima")
	menu._show_gioca()
	await process_frame
	await process_frame
	var gioca := {}
	for n in menu.find_children("*", "Button", true, false): if not n.is_queued_for_deletion(): gioca[n.text] = n
	for modalita in ["DeathMatch", "Sopravvivenza zombie", "Cooperativa", "Incursione", "Estrazione"]:
		assert(gioca.has(modalita) and not gioca[modalita].disabled, "dentro GIOCA manca " + modalita)
	gioca["Incursione"].pressed.emit()
	await process_frame
	assert(menu.panel.visible and menu.banda.tema == "incursione", "Incursione apre il suo pannello")
	menu.close_btn.pressed.emit()
	await process_frame
	assert(menu.panel.visible and menu.banda.tema == "gioca", "INDIETRO da Incursione torna a GIOCA")
	# Incursione: spiegazione, avversario, quattro operatori. Niente mappa: il campo e uno
	menu._show_incursione(); await process_frame
	for n in menu.find_children("*", "Button", true, false): if n.text == "Scegli la squadra" and not n.is_queued_for_deletion(): n.pressed.emit()
	assert(menu.giocatori.visible and not menu.radio.visible and menu._modo_partenza == "incursione", "Incursione chiede in quanti siete")
	menu.giocatori.tasti.solo.pressed.emit()
	assert(menu.avversario.visible and not menu.selezione.visible and menu._in_coppia() == "", "Incursione passa dritta all'avversario")
	menu.avversario.visible = false; menu.avversario.scelta.emit("swat"); await process_frame
	assert(menu.squadra.visible and menu.squadra.quanti == 4 and menu.squadra.squadra.size() == 4 and menu.squadra.piena(), "nell'Incursione si scelgono in quattro")
	assert(menu.squadra.posti.filter(func(b: Control) -> bool: return b.is_visible_in_tree()).size() == 4, "si vedono quattro posti")
	menu.squadra.visible = false; menu.squadra.indietro.emit(); await process_frame
	assert(menu.avversario.visible, "dalla squadra si torna all'avversario")
	menu.avversario.visible = false; menu.avversario.indietro.emit(); await process_frame
	assert(menu.giocatori.visible, "e dall'avversario a quanti siete"); menu.giocatori.btn_indietro.pressed.emit(); await process_frame
	assert(menu.panel.visible and menu.radio.visible and menu.banda.tema == "incursione", "e da li alla spiegazione")
	Armadio.cartella = "user://prova_menu_armadio/"; DirAccess.make_dir_recursive_absolute(Armadio.cartella)
	menu._show_estrazione()
	await process_frame
	for n in menu.find_children("*", "Button", true, false): if n.text == "Prepara la spedizione" and not n.is_queued_for_deletion(): n.pressed.emit()
	assert(menu.giocatori.visible and not menu.spedizione.visible, "Estrazione: prima in quanti si e")
	menu.giocatori._prendi("solo")
	assert(menu.spedizione.visible and menu.spedizione.armadio.posti.size() == 6 and menu.spedizione.due.is_empty(), "Estrazione da soli passa dall'armadio")
	menu.spedizione._indietro()
	assert(menu.panel.visible, "indietro dal Comando")
	menu._chiedi_quanti("estrazione", "ESTRAZIONE"); menu.giocatori.visible = false; menu._quanti("locale"); menu.nomi.visible = false; menu.nomi.pronti.emit(["Anna", "Bruno"] as Array[String])
	assert(menu.divisione.visible and menu.divisione.spedizione, "in due sullo stesso PC: chi comanda chi")
	menu.divisione._pronta(); assert(menu.spedizione.visible and menu.spedizione._di_chi(0)[0] in ["ANNA", "BRUNO"], "poi il Comando, coi nomi")
	menu.spedizione._indietro(); assert(menu.giocatori.visible, "e indietro si torna a in quanti si e")
	menu.giocatori.visible = false; menu._quanti("crea"); assert(menu.spedizione.visible and menu.spedizione._solo_missione, "online chi ospita sceglie prima la missione")
	menu.spedizione._storia(2); menu.spedizione.inizia.pressed.emit(); assert(menu.divisione.visible and menu._config_online_base("coop").storia == Estrazione.STORIE[2].id and menu._config_online_base("coop").gioco == "estrazione", "poi chi comanda chi, e la stanza sa la missione")
	menu.divisione._via(); assert(menu.giocatori.visible, "indietro"); menu.giocatori._via()
	assert(menu.panel.visible and menu.radio.visible and menu.banda.tema == "estrazione", "indietro dall'armadio torna alla spiegazione")
	menu._show_bottino(); await process_frame; menu._chiedi_quanti("bottino", "BOTTINO"); menu.giocatori.visible = false; menu._quanti("solo")
	assert(menu.covo.visible and not menu.spedizione.visible and menu.covo.storia.id == "negozietto", "da soli si entra nel covo, col primo colpo")
	menu.covo._indietro(); assert(menu.panel.visible and menu.banda.tema == "bottino", "indietro dal covo torna alla spiegazione")
	menu.giocatori.visible = false; menu._modo_partenza = "bottino"; menu._quanti("crea"); assert(menu.covo.visible and menu.covo._solo_missione, "online il colpo lo sceglie chi ospita")
	menu.covo.inizia.pressed.emit(); assert(menu.divisione.visible and menu.divisione.spedizione and menu._config_online_base("coop").storia == "negozietto" and menu._config_online_base("coop").gioco == "bottino", "e la stanza lo sa")
	menu.divisione._via(); menu.giocatori._via(); assert(menu.panel.visible and menu.banda.tema == "bottino", "indietro fino alla spiegazione")
	menu._show_zombie()
	await process_frame
	for n in menu.find_children("*", "Button", true, false): if n.text == "Scegli la squadra" and not n.is_queued_for_deletion(): n.pressed.emit()
	menu.giocatori.tasti.solo.pressed.emit()
	assert(menu.notte.visible and menu._modo_partenza == "zombie", "gli zombie chiedono il pacchetto"); menu.notte._scegli("via_di_casa"); assert(menu.squadra.visible and "Via Di Casa" in menu.squadra._modo.text and not menu.notte.visible, "poi la squadra")
	menu.squadra.visible = false; menu.squadra.indietro.emit(); assert(menu.notte.visible, "dalla squadra si torna alla mappa"); menu.notte._indietro(); assert(menu.giocatori.visible, "e dalla mappa a quanti siete")
	# in due sullo stesso computer: nomi, squadra, chi comanda chi
	menu.giocatori.tasti.locale.pressed.emit(); assert(menu.nomi.visible, "in due si chiedono i nomi")
	menu.nomi.annullata.emit(); menu.nomi.visible = false; assert(menu.giocatori.visible, "indietro dai nomi torna a quanti siete"); menu.giocatori.tasti.locale.pressed.emit(); menu.nomi.visible = false
	menu.nomi.pronti.emit(["Luca", "Nicholas"] as Array[String]); assert(menu.notte.visible, "dai nomi al pacchetto"); menu.notte._scegli("via_di_casa"); assert(menu.squadra.visible and menu._in_coppia() == "locale", "e alla squadra")
	menu.squadra.visible = false; menu._parti(); var d: Divisione = menu.divisione; await process_frame
	assert(d.visible and d.divisi == [0, 1, 0, 1, 9] and d.tasti[0][1].text == "NICHOLAS", "poi chi comanda chi: due, due e il computer")
	d.tasti[4][0].pressed.emit(); assert(d.divisi[4] == 0 and d.divisi.count(0) == 2 and d.divisi.count(1) == 2 and d.divisi.count(9) == 1, "dando il quinto a uno i conti tornano")
	d.tasti[2][1].pressed.emit(); d.tasti[1][3].pressed.emit(); assert(Giocatori.valida(d.divisi, 5) and d.divisi[1] == 9, "e tornano sempre")
	d.btn_indietro.pressed.emit(); assert(menu.squadra.visible, "indietro torna alla squadra"); menu.squadra.visible = false
	d.apri([0, 1, 2, 3], ["Luca", "Nicholas"] as Array[String], [0, 1, 0, 1, 9]); assert(d.divisi == [0, 1, 0, 1] and not d.tasti[0][3].visible, "nell'Incursione due e due, senza computer"); d.hide()
	menu.giocatori.apri(""); menu.giocatori.tasti.unisciti.pressed.emit(); assert(menu.stanza.visible, "in due online: la stanza"); menu.stanza._chiudi()
	menu.giocatori.apri(""); menu.giocatori.tasti.crea.pressed.emit(); menu.notte._scegli("presidio"); assert(menu._config_online_base("coop").campo == "presidio" and menu.squadra.visible and menu._in_coppia() == "online" and menu._config_online_base("coop").gioco == "zombie", "chi crea sceglie la squadra"); menu.squadra.visible = false
	# fino in fondo, come chi gioca: INIZIA, chi comanda chi, la stanza (v0.119 si fermava qui e restava solo lo sfondo)
	for come in ["zombie", "difendi", "incursione", "coop_online"]:
		menu._modo_partenza = come; menu._coppia = "" if come == "coop_online" else "online"; menu.radio.visible = false; menu.squadra.pronta.emit(); await process_frame
		if not d.visible: push_error("creare online non apre chi comanda chi: " + come); quit(1); return
		assert(d.visible and d.tasti[0][0].text == "TU" and d.tasti[1][1].text == "COMPAGNO" and d.inizia.text == "APRI LA STANZA", "creare online, chi comanda chi: " + come)
		var rete_url: String = menu.stanza.rete.relay_url; menu.stanza.rete.relay_url = ""; d.inizia.pressed.emit(); await process_frame
		assert(menu.stanza.visible and menu.stanza.rete.host, "poi si apre la stanza: " + come); menu.stanza._chiudi(); menu.stanza.rete.relay_url = rete_url
		assert(menu.radio.visible and not menu.stanza.rete.attivo, "chiusa la stanza si torna alla radio: " + come)
	menu._modo_partenza = "zombie"; menu._coppia = ""
	menu.giocatori.apri(""); menu.giocatori.btn_indietro.pressed.emit()
	assert(menu.panel.visible and menu.radio.visible, "indietro torna alla spiegazione degli zombie")
	# finestre destre tematiche (Nicholas 25/12): ogni voce il suo tema, radio intoccabile
	for voce in [["gioca", menu._show_gioca], ["incursione", menu._show_incursione], ["estrazione", menu._show_estrazione], ["deathmatch", menu._show_deathmatch], ["zombie", menu._show_zombie], ["coop", menu._show_coop], ["aiuto", menu._show_help], ["opzioni", menu._show_options], ["crediti", menu._show_credits]]:
		voce[1].call()
		await process_frame
		assert(menu.panel.visible and menu.banda.tema == voce[0], "finestra tematica mancante: " + voce[0])
		assert(menu.radio.visible and menu.placche.size() == 6, "radio toccata dalla finestra " + voce[0])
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
