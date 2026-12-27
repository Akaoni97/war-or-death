extends SceneTree
## Le armi nelle casse, in partita: l'arma esce dalla cassa e arriva in mano, l'altra addosso, N le scambia; del nemico si sa solo quello che si vede; cooperativa e fine azioni.
var g: Node; var bad := 0
func ok(n: String, v: bool) -> void:
	print("OK      " if v else "ERRORE  ", n)
	if not v: bad += 1
func _init() -> void: _run()
func fermi() -> void: while g.busy: await process_frame
func tasto(k: int) -> void: var e := InputEventKey.new(); e.keycode = k; e.pressed = true; root.push_input(e, true); await process_frame; await fermi()
func vicino(b: BattagliaCarte, u: UnitaCarte, c: Vector2i) -> void:
	for d in Board.DIRS: if b.board.is_walkable(c + d) and b._accanto(c + d, c) and not b._is_occupied(c + d): u.cell = c + d; break
	u.ap = 2; g.pieces[u.id].cell = u.cell; g.pieces[u.id].position = Mappa.at(u.cell)
## I dadi delle armi girati finche la prossima cassa ne da una (o no).
func dadi(b: BattagliaArmi, esce: bool) -> void:
	for s in 999: b._dado.seed = s; var v := b._dado.randi_range(1, 100) <= BattagliaArmi.TROVA; b._dado.seed = s; if v == esce: return
func pronti(c: Vector2i, i: int, quali: Array, esce := true) -> BattagliaArmi:
	g.start(false); g.rig.dist = 20.0; var b: BattagliaArmi = g.battle; var u: UnitaCarte = b.units[i]; (b as BattagliaPunti).punti = {}; (b as BattagliaVetri).ferri = 0; b.trovabili.assign(quali); dadi(b, esce); u.mano = [Carte.Id.MIRA] as Array[int]; vicino(b, u, c); b._refresh_sight(); g._show_side(true); g._select(i); return b
func addosso(i: int) -> String: return g.pieces[i].addosso.nome if g.pieces[i].addosso != null else ""
func _run() -> void:
	Impostazioni.percorso = "user://prova_impostazioni.cfg"; Engine.time_scale = 3.0; await process_frame
	g = load("res://partita/partita.tscn").instantiate(); g.map = Mappa.new(); root.add_child(g); await process_frame; g.start(false)
	ok("la partita gioca con le armi nelle casse", g.battle is BattagliaArmi); ok("nelle prove si trovano tutte quelle da sbloccare, nessuna di serie", g.battle.trovabili.size() == Armeria.ARMI.keys().filter(func(n: String) -> bool: return n not in Armeria.DI_SERIE.values() and not Armeria.nascosta(n)).size() and g.battle.trovabili.all(func(n: String) -> bool: return n not in Armeria.DI_SERIE.values()))
	Carriera.attiva = true; Carriera.file = "user://prova_carriera_casse.cfg"; DirAccess.remove_absolute(ProjectSettings.globalize_path(Carriera.file)); g.start(false); ok("al livello 1 le casse danno solo carte", g.battle.trovabili.is_empty())
	Carriera.metti_xp(Carriera.soglia(Carriera.quando("gheppio")))
	g.start(false); ok("saliti di livello: solo le quattro aperte", g.battle.trovabili == (["grillo", "calabrone", "istrice", "gheppio"] as Array[String])); Carriera.attiva = false; DirAccess.remove_absolute(ProjectSettings.globalize_path(Carriera.file))
	# la trova l'Assalto
	var a: AperturaCassa = g.apertura; var c := Vector2i(12, 9); var b := pronti(c, 1, ["istrice"]); var u: UnitaCarte = b.units[1]; var p: Pedina = g.pieces[1]; var sua := u.arma_nome()
	ok("la targa c'e sempre: il suo fucile e la pistola nella fondina", g.cambio.visible and addosso(1) == Munizioni.PISTOLA); g.hover = c; g._refresh(); ok("lo dice prima di aprire", g.info.text == "CERCA NELLA CASSA: 1 azione, una carta e 2 colpi, a volte un'arma")
	var svelata := false; var girate := {}; var in_mostra := false; var numeri := false; g._act({type = "search", unit = 1, to = c})
	while g.busy:
		if a.attiva and (p.arma.nome != sua or addosso(1) != Munizioni.PISTOLA or g._vedi(u).sue.size() != 2 or g._vedi(u).colpi != Munizioni.FUCILE): svelata = true
		for x in a._carte: if a.attiva and x.visible: girate[x.id] = true
		if is_instance_valid(a._vetrina) and a._vetrina.visible and a._vetrina.modulate.a > 0.9 and a._vetrina.nome == "istrice": in_mostra = true
		if not a._arma.is_empty() and a._mostrata > 1.0 and a._arma.contro == sua: numeri = true
		g._refresh(); g._fog(); await process_frame
	ok("finche la cassa non si apre non si vede niente", not svelata); ok("passano carte e armi, e l'ultima e lei", girate.size() > 5 and girate.has(CartaVista.di_arma("istrice"))); ok("l'arma si mostra in 3D, coi numeri contro la sua", in_mostra and numeri)
	ok("in mano la nuova, addosso la vecchia: regole e scena", u.arma_nome() == "istrice" and u.altra == sua and p.arma.nome == "istrice" and addosso(1) == sua); ok("nessuna carta in piu, 1 azione", u.mano.size() == 1 and u.ap == 1); ok("la vista si richiude e la vetrina non resta", not a.attiva and not is_instance_valid(a._vetrina))
	ok("la targa compare e si puo premere", g.cambio.visible and not g.cambio.disabled); await process_frame; ok("la sagoma addosso sta sulla schiena", p.addosso.bone_idx == Scheletro.CHS and p.addosso.get_parent() == p.ossa)
	g._dice_arma(1); ok("spiega l'altra arma", g.info.text.begins_with("PRENDI ") and "gratis" in g.info.text and Armeria.ARMI[sua].nome in g.info.text)
	# N, una volta a turno
	var portata := u.gittata(); await tasto(KEY_N); ok("N cambia, gratis", u.arma_nome() == sua and p.arma.nome == sua and addosso(1) == "istrice" and u.ap == 1 and u.gittata() != portata and g.selected == 1); ok("da un fucile all'altro una volta a turno", b.prendibili(u) == (["fondina"] as Array[String])); await g._cambia_arma("altra"); ok("e la seconda non fa niente", u.arma_nome() == sua)
	g._dice_arma(1); ok("e lo dice", "già cambiato" in g.info.text); u.scambiato = false; u.ap = 0; g._refresh(); await tasto(KEY_N); ok("anche a zero azioni, e resta scelto", u.arma_nome() == "istrice" and g.selected == 1)
	u.scambiato = false; u.arma = 2; g._refresh(); ok("con l'ARMA SPECIALE in mano no", g.cambio.disabled); u.arma = 0
	# seconda cassa: chi ne ha due trova carte, e non passano armi
	var c2 := Vector2i(16, 8); u.scambiato = false; dadi(b, true); vicino(b, u, c2); b._refresh_sight(); g._show_side(true); g._select(1); girate.clear(); g._act({type = "search", unit = 1, to = c2})
	while g.busy:
		for x in a._carte: if a.attiva and x.visible: girate[x.id] = true
		await process_frame
	ok("con due armi le casse danno carte", u.mano.size() == 2 and u.altra == sua); ok("e di armi non ne passano", girate.keys().all(func(i: int) -> bool: return i < CartaVista.ARMA))
	# la pistola sta nella fondina
	b = pronti(c, 0, ["grillo"]); g._act({type = "search", unit = 0, to = c}); await create_timer(0.2).timeout; var clic := InputEventMouseButton.new(); clic.button_index = MOUSE_BUTTON_LEFT; clic.pressed = true; var t0 := Time.get_ticks_msec()
	while g.busy: root.push_input(clic, true); await process_frame
	ok("a forza di clic si fa presto (%.1f s)" % ((Time.get_ticks_msec() - t0) * 0.003), (Time.get_ticks_msec() - t0) * 0.003 < 4.0 and b.units[0].pistola == "grillo"); ok("le corte stanno nella fondina", g.pieces[0].addosso.bone_idx == Scheletro.TR and addosso(0) == "grillo")
	# una carta, con le armi in giro
	var solo_carta := true; var passa := false   # quelle che girano sono a caso: una cassa su 300 non mostra armi, tre di fila mai
	for volta in 3:
		b = pronti(c, 1, ["istrice", "grillo", "muflone"], false); girate.clear(); g._act({type = "search", unit = 1, to = c})
		while g.busy:
			for x in a._carte: if a.attiva and x.visible: girate[x.id] = true
			await process_frame
		solo_carta = solo_carta and b.units[1].mano.size() == 2 and b.units[1].altra == ""; passa = girate.keys().any(func(i: int) -> bool: return i >= CartaVista.ARMA)
		if passa: break
	ok("esce una carta, ma le armi sono passate", solo_carta and passa)
	# partita nuova a meta: tutto torna come prima
	b = pronti(c, 1, ["istrice"]); g._act({type = "search", unit = 1, to = c}); await create_timer(3.4).timeout; ok("a meta scena l'arma si sta mostrando", a.attiva); g.start(false); await create_timer(0.5).timeout; ok("ricominciando nessuno ha due armi", g.battle.units.all(func(x: UnitaCarte) -> bool: return x.altra == "") and range(10).all(func(i: int) -> bool: return addosso(i) == Munizioni.PISTOLA) and not a.attiva and not g.busy)
	# il nemico, davanti a noi
	b = pronti(c, 1, ["istrice"]); var r: UnitaCarte = b.units[6]; var era := r.arma_nome(); r.role = Unit.Role.ASSAULT; r.armamento = "mastino"; r.mano = [] as Array[int]; vicino(b, r, c); b.units[1].cell = r.cell + (r.cell - c); g.pieces[1].cell = b.units[1].cell; b.current_team = 1; b._refresh_sight(); g._show_side(true); g.pieces[6].visible = true; ok("prima ha la sua", g.pieces[6].arma.nome == "mastino" and era != "")
	var ev: Array[Dictionary] = g._applica({type = "search", unit = 6, to = c}); for e in ev: e.seen_by = [0, 1]
	var scoperta := false; var fin := [false]; (func() -> void: await g._play(ev); fin[0] = true).call()
	while not fin[0]:
		for x in a._carte: if a.attiva and x.visible: scoperta = scoperta or x.id >= 0
		if a.attiva and g.pieces[6].arma.nome != "mastino": scoperta = true
		await process_frame
	ok("il nemico trova un'arma: carta coperta, poi gliela si vede in mano", not scoperta and g.pieces[6].arma.nome == "istrice" and addosso(6) == "mastino" and "ISTRICE" in g._avviso.text)
	b.current_team = 0; g.busy = false; b._refresh_sight(); g.pieces[6].visible = true; g._select(1); g.hover = r.cell; g._refresh(); ok("col mouse sopra dice anche quella addosso", not b.visible_enemies(0).has(r) or g.info.text.ends_with("addosso MASTINO"))
	# senza vederlo
	b = pronti(c, 1, ["istrice"]); r = b.units[6]; r.role = Unit.Role.ASSAULT; r.armamento = "mastino"; r.mano = [] as Array[int]; vicino(b, r, c); b.units[1].cell = Vector2i(1, 1); b.current_team = 1; b._refresh_sight(); g._show_side(true); g._avviso.text = ""; ev = g._applica({type = "search", unit = 6, to = c}); await g._play(ev); ok("se nessuno lo vede non si sa niente", r.altra != "" and not a.attiva and g._avviso.text == "" and not g.pieces[6].visible)
	g.queue_free(); await process_frame
	# cooperativa: cambiare arma non comincia e non finisce il turno del soldato
	g = load("res://partita/partita_coop.tscn").instantiate(); g.map = Mappa.new(); root.add_child(g); await process_frame; g.start(true); await create_timer(0.5).timeout; await fermi(); b = g.battle; u = b.units[0]; u.altra = "istrice"; g._select(0); g._refresh(); ok("in cooperativa la targa c'e", g.cambio.visible and not g.cambio.disabled)
	var tocca: int = g.tocca; await tasto(KEY_N); ok("cambiare non lo impegna", u.arma_nome() == "istrice" and g.in_campo < 0 and g.tocca == tocca and g.fatti.is_empty())
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://prova_impostazioni.cfg")); print("ERRORI %d" % bad); quit(bad)
