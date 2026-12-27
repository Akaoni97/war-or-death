extends SceneTree
## godot --headless --path . -s res://tests/prova_comando.gd
## Il Comando, la base dell'Estrazione: stanze, armi al muro, scaffali, brande, missione. Vestirsi e partire: prova_estrazione_scena.gd.
var bad := 0
func ok(n: String, v: bool) -> void: bad += int(not v); print("OK      " if v else "ERRORE  ", n)
func _init() -> void: _run()
func aspetta(p: PreparazioneEstrazione) -> void:
	for i in 400: if p.scena.ferma(): break
	else: await process_frame
	await process_frame

func _run() -> void:
	Armadio.cartella = "user://prova_comando/"; DirAccess.make_dir_recursive_absolute(Armadio.cartella); await process_frame
	for f in DirAccess.get_files_at(Armadio.cartella): DirAccess.remove_absolute(Armadio.cartella + f)
	# spartire i posti al muro
	ok("prima una di tutte, poi le altre", ComandoScena.spartisci([5, 1, 2], 6) == [3, 1, 2]); ok("mai piu di quelle che ci sono", ComandoScena.spartisci([1, 0, 1], 9) == [1, 0, 1]); ok("se i posti finiscono ci si ferma", ComandoScena.spartisci([1, 1, 1, 1], 2) == [1, 1, 0, 0])
	# casa vuota
	var p := PreparazioneEstrazione.new(); root.add_child(p); await process_frame; p.apri(Armadio.apri()); await process_frame
	var s := p.scena; ok("vuota: niente al muro, niente sugli scaffali, nessuna branda disfatta", s.armi.is_empty() and s.roba.is_empty() and p.cose.is_empty() and range(5).all(func(i: int) -> bool: return s._letti[i * 2].visible and not s._letti[i * 2 + 1].visible))
	ok("si parte da fuori, con le cinque stanze da cliccare", s.vista == "base" and p.stanze.size() == 5 and p.stanze.values().all(func(b: Button) -> bool: return b.visible and b.size.x > 40 and b.size.y > 40) and not p._squadra.visible)
	ok("i cinque hanno la pistola di servizio", s.pedine.size() == 5 and s.pedine.all(func(x: Pedina) -> bool: return x.arma.nome == Estrazione.SERVIZIO))
	ok("la scena dietro non si disegna", root.disable_3d); var pezzi := s.muri.get_child_count(); ok("la casa e in pochi pezzi (%d)" % pezzi, pezzi < 45)
	# le stanze
	p.stanze.armeria.pressed.emit(); ok("mentre ci si sposta non si clicca", s.vista == "armeria" and not s.ferma()); await aspetta(p); ok("in armeria c'e la squadra e il muro spiega che e vuoto", p._sopra.visible and p._squadra.visible and "vuoto" in p._nota)
	var a := p.armadio; a.armi = {"mulo": 12, "volpe": 1, "tasso": 2}; a.roba = {Carte.Id.KIT: 6, Carte.Id.GRANATA: 1, Carte.Id.FUMOGENO: 1}; p._aggiorna(); await process_frame
	var nomi := s.armi.map(func(x: Dictionary) -> String: return x.nome); ok("ogni arma ha il suo posto, e la piu rara si vede", s.armi.size() == 11 and nomi.count("mulo") == 8 and nomi.count("volpe") == 1 and nomi.count("tasso") == 2)
	ok("un ripiano per ogni cosa, anche senza modello suo", s.roba.size() == 3 and p.cose.size() == 14 and p.cose.filter(func(b: Button) -> bool: return b.visible).size() == 11)
	var sopra := true
	for i in s.armi.size(): for j in i: if s.armi[i].scatola.grow(-0.01).intersects(s.armi[j].scatola): sopra = false
	ok("nessuna arma sopra un'altra", sopra)
	# click su un'arma al muro
	p._scegli(3); for b in p.cose: if b.get_meta("cosa") is String and b.get_meta("cosa") == "volpe": b.pressed.emit(); break
	await process_frame; ok("click sul muro: l'arma passa a lui, anche in 3D", a.posti[3].arma == "volpe" and s.pedine[3].arma.nome == "volpe" and not s.armi.any(func(x: Dictionary) -> bool: return x.nome == "volpe")); ok("ed e lui che sta li davanti", s.pedine[3].position.is_equal_approx(ComandoScena.DAVANTI.armeria[0]))
	p._prendi_arma("tasso"); ok("la seconda la porta addosso", s.pedine[3].addosso != null and s.pedine[3].addosso.nome == "tasso"); p._scegli(1); ok("si cambia operatore e cambia chi sta davanti", s.pedine[1].position.is_equal_approx(ComandoScena.DAVANTI.armeria[0]) and not s.pedine[3].position.is_equal_approx(ComandoScena.DAVANTI.armeria[0]))
	p.riponi.pressed.emit(); ok("riponi tutto: tornano al muro", a.posti.all(func(x: Dictionary) -> bool: return x == Armadio.VUOTO) and a.armi.volpe == 1 and a.armi.tasso == 2 and s.pedine[3].addosso == null)
	p.schede.magazzino.pressed.emit(); await aspetta(p); for i in Estrazione.TASCHE + 1: p._prendi_roba(Carte.Id.KIT)
	ok("tasche piene: lo si dice", a.posti[1].roba.size() == Estrazione.TASCHE and "tasche piene" in p._nota); p._consiglio(); ok("e la scritta resta il tempo di leggerla", "tasche piene" in p._nota)
	# la missione
	p.schede.ufficio.pressed.emit(); await aspetta(p); ok("in ufficio ci sono le tre missioni", p.fogli.all(func(b: Button) -> bool: return b.visible and b.size.x > 30) and not p._squadra.visible)
	for i in 3: p.fogli[i].pressed.emit(); ok("si sceglie: " + p.storia.titolo, p.storia == Estrazione.STORIE[i] and s._segni[i].scale.x > 1.2 and s._segni[(i + 1) % 3].scale.x < 1.2)
	# trascinare non e cliccare
	p._mosso = 40.0; p.fogli[0].pressed.emit(); ok("chi trascina non clicca", p.storia == Estrazione.STORIE[2]); p._mosso = 0.0
	p.btn_indietro.pressed.emit(); await aspetta(p); ok("INDIETRO da una stanza torna fuori", s.vista == "base" and p.visible)
	# chi non torna
	a.parte(); a.rientra(range(5).map(func(i: int) -> Dictionary: return {vivo = i != 2, arma = "", altra = "", roba = []})); a = Armadio.apri(); ok("chi manca resta scritto", str(a.ultimi) == str([true, true, false, true, true])); p.apri(a); await process_frame
	ok("la sua branda e vuota, le altre no", s._letti[5].visible and not s._letti[4].visible and s._letti[0].visible and not s._letti[1].visible)
	# si esce
	var via := [false]; p.indietro.connect(func() -> void: via[0] = true); p.btn_indietro.pressed.emit(); ok("INDIETRO da fuori chiude, e il gioco torna a disegnarsi", via[0] and not p.visible and not root.disable_3d and s.render_target_update_mode == SubViewport.UPDATE_DISABLED)
	p.queue_free(); await process_frame; await process_frame; ok("chiusa la finestra non resta niente", not root.disable_3d); print("ERRORI: ", bad); quit(bad)
