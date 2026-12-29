extends SceneTree
## Le schermate in rilievo delle modalita: ogni tasto di menu.gd ha il suo posto, si preme e fa la stessa cosa; le scritte ci stanno; niente esce dallo schermo;
## se i tasti non tornano si vede il pannello di prima. Uso: godot --headless --path . -s res://tests/prova_schermate.gd
const TEMI := ["gioca", "deathmatch", "zombie", "coop", "incursione", "estrazione", "bottino"]
const SCHERMI := [Vector2i(1600, 900), Vector2i(1280, 720), Vector2i(1920, 1200), Vector2i(2560, 1080), Vector2i(1366, 768)]
var bene := 0
var male := 0


func ok(t: String, si: bool) -> void:
	if si: bene += 1
	else: male += 1; push_error("NO: " + t)
	print("  ok  " if si else "  NO  ", t)


func _init() -> void: _run()


func _giri(n: int) -> void: for i in n: await process_frame


func _apri(menu: Node, t: String, extra := []) -> SchermataModalita:
	menu._chiudi_panel(); await _giri(2); menu.call("_show_" + t); for e: String in extra: menu._button(e, menu.panel_body, func() -> void: _premuto = e)
	await _giri(3); return menu.schermata


var _premuto := ""


func _run() -> void:
	await process_frame; var menu: Node = load("res://interfaccia/menu.tscn").instantiate(); root.add_child(menu); await _giri(3)
	ok("senza finestre aperte c'e solo la radio", menu.schermata == null and menu.radio.visible); var nitido := root.scaling_3d_scale
	for t: String in TEMI:
		var s := await _apri(menu, t); ok(t + ": schermata aperta", s != null); if s == null: continue
		var veri: Array = menu.panel_body.get_children().filter(func(b: Node) -> bool: return b is Button and not b.is_queued_for_deletion())
		ok(t + ": un tasto per ogni voce del menu, piu INDIETRO", s.bottoni.size() == veri.size() + 1 and range(veri.size()).all(func(i: int) -> bool: return s.bottoni[i].text == veri[i].text and s.bottoni[i].disabled == veri[i].disabled))
		ok(t + ": il pannello di prima non si vede", not menu.panel.get_child(0).visible and menu.panel.visible and menu.banda.tema == t); ok(t + ": la radio resta", menu.radio.visible)
		for i in veri.size(): var n := s.etichetta(i); ok("%s: %s ha un nome e una spiegazione" % [t, veri[i].text], n[0] != "" and n[1] != "" and SchermataModalita.NOMI.has(veri[i].text))
		for i in veri.size(): if not veri[i].disabled: var toccato := [false]; veri[i].pressed.connect(func() -> void: toccato[0] = true); var vero: Array = veri[i].pressed.get_connections(); veri[i].pressed.disconnect(vero[0].callable); s.bottoni[i].pressed.emit(); ok("%s: %s preme il tasto vero" % [t, veri[i].text], toccato[0])
		_scritte(t, s)
		for m: Vector2i in SCHERMI: await _misura(t, s, m)
		root.size = Vector2i(1600, 900); await _giri(2)
	await _percorsi(menu, nitido); await _ripiego(menu); await _manuale(menu); await _opzioni(menu); await _crediti(menu)
	ok("le orde sulla targa sono quelle delle regole", SchermataModalita.targhe("zombie")[0][0] == "%d ORDE" % Ondate.QUANTE)
	menu._chiudi_panel(); await _giri(2); ok("chiuso tutto: nitidezza e scena dietro come prima", menu.vivo.scene.visible and menu.schermata == null and is_equal_approx(root.scaling_3d_scale, nitido))
	print("PROVA SCHERMATE: %d ok, %d no" % [bene, male]); menu.queue_free(); await _giri(2); quit(1 if male > 0 else 0)


## Una scritta lunga si stringe, ma resta alta: i nomi almeno 17 pixel, le spiegazioni almeno 10 (su 1080).
func _scritte(t: String, s: SchermataModalita) -> void:
	var basse := ""
	for i in s.bottoni.size() - 1:
		var r: Rect2 = s._d.tasti[i][0]; var n := s.etichetta(i); var h := r.size.y; var largo := r.size.x - (118.0 if s.tema == "gioca" else h * 2.3)
		for k in 2:
			var alto: float = [27.0, 13.0][k] if s.tema == "gioca" else h * [0.27, 0.14][k]; var f := Stile.TITOLI if k == 0 else SchermataModalita.piano(); if k == 0 and s.tema == "gioca": largo = s.largo_nome(i)
			else: largo = r.size.x - (118.0 if s.tema == "gioca" else h * 2.3)
			var righe: PackedStringArray = s.righe_nome(i) if k == 0 and s.tema == "gioca" else PackedStringArray([n[k]]); if righe.size() > 1: alto = 23.0
			for riga in righe:
				var l := f.get_string_size(riga, HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(alto / (0.648 if k == 0 else 0.714))).x
				if alto * minf(1.0, largo / l) < [17.0, 10.0][k]: basse += "%s (%.1f) " % [riga, alto * minf(1.0, largo / l)]
	ok("%s: le scritte ci stanno %s" % [t, basse], basse == "")


func _misura(t: String, s: SchermataModalita, m: Vector2i) -> void:
	root.size = m; await _giri(2); s._entra = 0.0; await _giri(2); var vp := root.get_visible_rect(); var fuori := ""; var sopra := false
	for i in s.bottoni.size():
		var r := s.bottoni[i].get_global_rect(); if not vp.grow(2).encloses(r) or r.size.y < 20.0: fuori = s.bottoni[i].text
		for j in i: if s.bottoni[j].get_global_rect().grow(-6).intersects(r.grow(-6)): sopra = true
	ok("%s a %dx%d: tasti dentro lo schermo e staccati %s" % [t, m.x, m.y, fuori], fuori == "" and not sopra)


func _percorsi(menu: Node, nitido: float) -> void:
	var s := await _apri(menu, "gioca"); ok("con una schermata il 3D dietro si alleggerisce", root.scaling_3d_scale < nitido)
	ok("il primo tasto e gia scelto", s.bottoni[0].has_focus())
	s.bottoni[0].pressed.emit(); await _giri(3); ok("da GIOCA al DeathMatch", menu.schermata != null and menu.schermata.tema == "deathmatch")
	menu.schermata.bottoni.back().pressed.emit(); await _giri(3); ok("INDIETRO torna a GIOCA", menu.schermata != null and menu.schermata.tema == "gioca")
	var esc := InputEventAction.new(); esc.action = "ui_cancel"; esc.pressed = true; root.push_input(esc); await _giri(3); ok("Esc chiude", menu.schermata == null and not menu.panel.visible)
	menu._show_gioca(); menu._show_zombie(); await _giri(3); ok("due aperture nello stesso istante: vale l'ultima", menu.schermata != null and menu.schermata.tema == "zombie")

	s = await _apri(menu, "coop"); s.bottoni[0].pressed.emit(); await _giri(2); ok("Cooperativa Locale chiede i nomi", menu.nomi.visible); var fuoco := root.gui_get_focus_owner(); ok("la tastiera e della finestra sopra", fuoco == null or not s.is_ancestor_of(fuoco))
	menu.nomi.visible = false; await _giri(2); ok("chiusa quella, la tastiera torna alla schermata", s.bottoni[0].has_focus())


## Un riquadro per ogni modalita; con un tasto in piu che nessuno ha disegnato, il pannello di prima.
func _ripiego(menu: Node) -> void:
	menu._chiudi_panel(); await _giri(2); menu._show_gioca(); var n: int = menu.panel_body.get_children().filter(func(b: Node) -> bool: return b is Button and not b.is_queued_for_deletion()).size(); menu._chiudi_panel(); await _giri(2)
	var s := await _apri(menu, "gioca"); ok("GIOCA: ogni modalita ha il suo riquadro", s != null and s.nome == "gioca%d" % n and s.bottoni.size() == n + 1)
	if s: ok("ogni tasto la sua lampada", range(n + 1).all(func(i: int) -> bool: return s._canale.count(s._canale[i]) == 1)); s.bottoni[n - 1].pressed.emit(); await _giri(3); ok("l'ultimo apre il Bottino", menu.schermata != null and menu.schermata.nome == "bottino")
	var u := await _apri(menu, "coop", ["Tasto nuovo"]); ok("un tasto che non ha posto: pannello di prima, con tutti i tasti", u == null and menu.panel.visible and menu.panel.get_child(0).visible)
	menu._chiudi_panel(); await _giri(2); menu._open_panel("ESTRAZIONE", "estrazione", ""); menu._button("Prepara la spedizione", menu.panel_body, func() -> void: pass); await _giri(3); ok("la schermata dell'Estrazione e pronta", menu.schermata != null and menu.schermata.nome == "estrazione")
	if menu.schermata: _scritte("estrazione", menu.schermata)


func _extra(menu: Node, t: String) -> SchermataModalita: menu._chiudi_panel(); await _giri(2); menu.call("_show_" + t); await _giri(4); return menu.schermata


## Ogni paragrafo di menu.gd sta in un capitolo, uno solo, e nessun capitolo e vuoto.
func _manuale(menu: Node) -> void:
	var s := await _extra(menu, "help") as SchermataManuale; ok("Come si gioca: il manuale", s != null and s.nome == "aiuto"); if s == null: return
	var letti := ""; ok("tutti i paragrafi", s.testi.size() == menu.panel_body.get_children().filter(func(n: Node) -> bool: return n is Label).size() and s.testi.size() > 20)
	for i in 5: s.bottoni[i].pressed.emit(); await _giri(6); var t := s.testo.get_parsed_text(); ok("capitolo %s: %d lettere" % [SchermataManuale.CAPITOLI[i][0], t.length()], t.length() > 150 and s.capitolo == i); letti += t
	for t in s.testi: var p := SchermataManuale.dividi(t); ok("%s ha un titolo e si legge una volta" % p[0], p[0] != "" and letti.count(p[1] if p[0] != "CONTROLLI" else "Guardati attorno") == 1)
	for i in SchermataManuale.CAPITOLI.size(): for n: String in SchermataManuale.CAPITOLI[i][2]: ok("il titolo %s esiste davvero" % n, s.testi.any(func(t: String) -> bool: return SchermataManuale.dividi(t)[0] == n))
	s.sfoglia(0); await _giri(6); ok("le basi non ci stanno in una pagina: si scorre", s.fine() > 0.0); s.scorri(99999.0); await create_timer(1.5).timeout
	ok("fino in fondo e non oltre: %s di %s" % [s.testo.get_v_scroll_bar().value, s.fine()], is_equal_approx(s.testo.get_v_scroll_bar().value, s.fine())); for m: Vector2i in SCHERMI: await _misura("aiuto", s, m)
	root.size = Vector2i(1600, 900); await _giri(2); s.bottoni.back().pressed.emit(); await _giri(3); ok("INDIETRO chiude il manuale", menu.schermata == null and not menu.panel.visible)


func _opzioni(menu: Node) -> void:
	var s := await _extra(menu, "options") as SchermataOpzioni; ok("Opzioni: la console", s != null and s.nome == "opzioni"); if s == null: return
	var ag := root.get_node("AudioGioco"); var mu := root.get_node("Musica"); var prima := [mu.volume, ag.volume, mu.muto, ag.muto, ag.voci.lingua]
	s.cursori[0].value = 35; s.cursori[1].value = 60; ok("i cursori muovono i volumi", is_equal_approx(mu.volume, 0.35) and is_equal_approx(ag.volume, 0.60))
	s.levette[0].pressed.emit(); s.levette[1].pressed.emit(); ok("le levette spengono", mu.muto != prima[2] and ag.muto != prima[3]); s.levette[0].pressed.emit(); s.levette[1].pressed.emit(); ok("e riaccendono", mu.muto == prima[2] and ag.muto == prima[3])
	mu.set_volume(0.8); await _giri(2); ok("girata la manopola della radio, il cursore la segue", is_equal_approx(s.cursori[0].value, 80.0))
	var viste := {}; for i in 3: viste[ag.voci.lingua] = true; s.bottoni[2].pressed.emit()
	ok("le voci girano tutte e tornano alla prima", viste.size() == ag.voci.LINGUE.size() and ag.voci.lingua == prima[4])
	s.bottoni[0].pressed.emit(); await _giri(2); ok("FPS e grafica si apre sopra", menu.impostazioni.visible); menu.impostazioni.chiudi(); await _giri(4); s = menu.schermata as SchermataOpzioni; ok("chiusa quella si torna alla console", s != null)
	mu.set_volume(prima[0]); ag.set_volume(prima[1]); _scritte("opzioni", s)
	for m: Vector2i in SCHERMI: await _misura("opzioni", s, m)
	var fuori := (s.cursori + s.levette as Array).any(func(c: Control) -> bool: return not root.get_visible_rect().encloses(c.get_global_rect())); ok("cursori e levette dentro lo schermo", not fuori); root.size = Vector2i(1600, 900); await _giri(2)
	menu._chiudi_panel(); await _giri(2); menu._show_options(); var nuovo := HSlider.new(); menu.panel_body.add_child(nuovo); await _giri(3); ok("un comando in piu che la console non conosce: pannello di prima", menu.schermata == null and menu.panel.get_child(0).visible)


func _crediti(menu: Node) -> void:
	var s := await _extra(menu, "credits") as SchermataCrediti; ok("Crediti: i titoli di coda", s != null and s.nome == "crediti"); if s == null: return
	await _giri(3); var t := s.testo.get_parsed_text(); ok("ci sono tutti gli autori dei suoni", s.testi.size() >= 8 and CreditiAudio.testi().all(func(b: String) -> bool: return b.split("\n")[-1].right(40) in t))
	var y := s._su; await create_timer(0.4).timeout
	ok("i titoli salgono", s._su > y); for m: Vector2i in SCHERMI: await _misura("crediti", s, m)
	root.size = Vector2i(1600, 900); await _giri(2)
