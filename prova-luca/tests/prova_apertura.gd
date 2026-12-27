extends SceneTree
## Aprire una cassa armi: dove stanno, la carta che si scopre e quella delle regole, in mano arriva alla fine, un clic salta, il nemico non svela niente, tutto torna com'era.
var g: Node; var bad := 0
func ok(n: String, v: bool) -> void:
	print("OK      " if v else "ERRORE  ", n)
	if not v: bad += 1
func _init() -> void: _run()
func in_mano() -> int: return g.mano.filter(func(c: CartaVista) -> bool: return c.visible).size()
func vicino(b: BattagliaCarte, u: UnitaCarte, c: Vector2i) -> void:
	for d in Board.DIRS: if b.board.is_walkable(c + d) and b._accanto(c + d, c): u.cell = c + d; break
	u.ap = 2; g.pieces[u.id].cell = u.cell; g.pieces[u.id].position = Mappa.at(u.cell)
## Rifa la partita con l'operatore 1 accanto alla cassa.
func pronti(c: Vector2i) -> BattagliaCarte:   # casse miste: i punti strategici li prova prova_punti_scena.gd
	g.start(false); g.rig.dist = 20.0; var b: BattagliaDeathmatch = g.battle; (b as BattagliaPunti).punti = {}; (b as BattagliaVetri).ferri = 0; b.trovabili.clear(); b._dentro_c = Carte.Id.PIASTRA; var u: UnitaCarte = b.units[1]; u.mano = [Carte.Id.MIRA] as Array[int]; vicino(b, u, c); b._refresh_sight(); g._show_side(true); g._select(1); return b
func _run() -> void:
	Impostazioni.percorso = "user://prova_impostazioni.cfg"; Engine.time_scale = 3.0
	for f in ["mappa", "mappa_supermercato", "mappa_uffici", "mappa_favela", "mappa_trincee", "mappa_ospedale"]:
		var q: Mappa = load("res://mappe/%s.gd" % f).new(); q.build_rules(); var posti: Array = q.casse_carte if not q.casse_carte.is_empty() else Carte.CASSE; var cose := q.board.cose.values()
		ok(f + ": si aprono solo le casse armi, e tutte", posti.all(func(x: Vector2i) -> bool: return q.board.cose[x] == CassaArmi.NOME) and cose.count(CassaArmi.NOME) == posti.size()); ok("   non si rompono; %d casse di legno fanno da riparo" % cose.count("p_cassa_m"), not Ripari.PEZZO.has(CassaArmi.NOME) and cose.has("p_cassa_m")); q.free()
	g = load("res://partita/partita.tscn").instantiate(); g.map = Mappa.new(); root.add_child(g); await process_frame
	var a: AperturaCassa = g.apertura; var c := Vector2i(12, 9); var b := pronti(c); var u: UnitaCarte = b.units[1]; var cassa: MeshInstance3D = g._modello(c); var intera := cassa.mesh
	ok("la cassa della mappa si trova", cassa != null and intera == CassaArmi.CHIUSA and a.armi.size() == 2); var ca: CassaArmi = a.armi[c]; ok("piena: chiusa, con la luce accesa", not ca.vuota and ca._anello.visible)
	var prima_suona := a.suona; var sentiti: Array[String] = []; a.suona = func(n: String, d: Vector3, db: float) -> void: sentiti.append(n); prima_suona.call(n, d, db)
	var ferro := false; var spiata := false; var girate := {}; g._act({type = "search", unit = 1, to = c})
	while g.busy:
		if u.mano.size() == 2 and in_mano() != 1 and a.attiva: spiata = true
		if is_instance_valid(a._ferri) and is_instance_valid(a._ferri._asta) and a._ferri._asta.is_visible_in_tree(): ferro = true
		g._refresh()   # il mouse che si muove non deve svelarla
		for x in a._carte: if a.attiva and x.visible: girate[x.id] = true
		await process_frame
	ok("la carta non compare in mano prima del tempo", not spiata); ok("ne girano tante e diverse", a.passate == AperturaCassa.GIRI[false] and girate.size() > 6)
	ok("la carta scoperta e quella delle regole", a._carte[AperturaCassa.GIRI[false] % AperturaCassa.CARTE].id == u.mano[1]); ok("alla fine e in mano", in_mano() == 2)
	ok("la serratura si forza col piede di porco", ferro and sentiti.slice(0, 4) == (["mat_cassa_ferro", "mat_cassa_leva_1", "mat_cassa_leva_2", "mat_cassa_schianto"] as Array[String]))
	ok("resta aperta e spenta, in un modello solo", ca.vuota and not ca.in_moto and cassa.mesh == ca._fusa() and not ca._anello.visible and ca._petali.is_empty()); ok("contro il muro il petalo resta in piedi", ca.gradi == ([112.0, 84.0, 84.0, 112.0] as Array[float]))
	await create_timer(1.5).timeout; ok("la vista torna dov'era", absf(g.rig.dist - 20.0) < 0.01 and not a.visible and not a.is_processing_input())
	ok("chi ha aperto torna al suo posto, senza ferri e senza luce", g.pieces[1].position.is_equal_approx(Mappa.at(u.cell)) and g.pieces[1].posa != "gesto" and not is_instance_valid(a._ferri) and not is_instance_valid(a._fascio))
	# aperta dal nemico senza che lo si veda: resta chiusa finche non lo si scopre
	var altra := Vector2i(12, 12); b.casse[altra] = false; g._refresh(); ok("svuotata di nascosto: sembra ancora piena", not a.armi[altra].vuota); b.vuote_note[0][altra] = true; g._refresh(); ok("quando la si vede, e aperta", a.armi[altra].vuota)
	# partita nuova: tutto chiuso, anche a meta scena
	b = pronti(c); g._act({type = "search", unit = 1, to = c}); await create_timer(1.2).timeout; ok("a meta scena i petali si muovono", a.attiva and (ca.in_moto or ca.vuota))
	b = pronti(c); await process_frame; ok("ricominciando tornano tutte chiuse", not a.attiva and a.armi.values().all(func(x: CassaArmi) -> bool: return not x.vuota and not x.in_moto and x.cassa.mesh == intera and x._anello.visible) and in_mano() == 1 and not g.busy)
	# un clic salta
	var t0 := Time.get_ticks_msec(); g._act({type = "search", unit = 1, to = c}); var clic := InputEventMouseButton.new(); clic.button_index = MOUSE_BUTTON_LEFT; clic.pressed = true
	await create_timer(0.3).timeout; root.push_input(clic, true)
	while g.busy: await process_frame
	ok("con un clic finisce prima (%.1f s)" % ((Time.get_ticks_msec() - t0) * 0.003), (Time.get_ticks_msec() - t0) * 0.003 < 2.6 and in_mano() == 2)
	# rifornimento: girano solo le carte che puo contenere
	var libera := Vector2i(11, 9); b = pronti(c); b.board.add_crate(libera); b.casse[libera] = true; b.rifornimenti[libera] = Carte.Id.GIUBBOTTO; g._arrivi(); vicino(b, b.units[1], libera); b._refresh_sight(); girate.clear(); sentiti.clear(); g._act({type = "search", unit = 1, to = libera})
	while g.busy:
		for x in a._carte: if a.attiva and x.visible: girate[x.id] = true
		await process_frame
	ok("rifornimento: solo equipaggiamento forte", girate.keys().all(func(i: int) -> bool: return i < 0 or i in Carte.RIFORNIMENTO_CARTE) and b.units[1].mano[-1] == Carte.Id.GIUBBOTTO and a.coperchi.size() == 1)
	var gg: Array = a.coperchi.values()[0].ganci; ok("la cassa di plastica: due ganci sganciati, suoni suoi", gg.size() == 2 and gg.all(func(n: Node3D) -> bool: return n.get_child(0).rotation_degrees.x > 120) and sentiti.slice(0, 3) == (["mat_cassa_gancio_1", "mat_cassa_gancio_2", "mat_cassa_plastica"] as Array[String]))
	# apre il nemico, e lo vediamo: solo il retro
	b = pronti(c); var r: UnitaCarte = b.units[6]; vicino(b, r, c); b.units[1].cell = r.cell + (r.cell - c); b.current_team = 1; b._refresh_sight(); g._show_side(true); g.pieces[6].visible = true
	var ev: Array[Dictionary] = g._applica({type = "search", unit = 6, to = c}); for e in ev: if e.type == "search": e.seen_by = [0, 1]
	var scoperta := false; var retro := false; var finito := [false]; (func() -> void: await g._play(ev); finito[0] = true).call()
	while not finito[0]:
		for x in a._carte: if a.attiva and x.visible: retro = true; scoperta = scoperta or x.id >= 0
		await process_frame
	ok("il nemico apre: si vede una carta coperta, mai quale", retro and not scoperta and not a.attiva and ca.vuota)
	print("ERRORI %d" % bad); quit(bad)
