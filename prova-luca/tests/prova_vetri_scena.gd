extends SceneTree
## godot --headless --path . -s res://tests/prova_vetri_scena.gd
## Le cose di prova_vetri.gd in partita: comandi, scritte, modelli e vite al passo con le regole.
var bad := 0
var g: Node
func ok(n: String, v: bool) -> void: bad += int(not v); print("OK      " if v else "ERRORE  ", n)
func fermo() -> void: while g.busy: await process_frame
func un(i: int) -> UnitaCarte: return g.battle.units[i] as UnitaCarte
func metti(i: int, c: Vector2i) -> void: un(i).cell = c; g.pieces[i].cell = c; g.pieces[i].position = Mappa.at(c)
func turno() -> void: g.battle._refresh_sight(); g._show_side(true); g._select(0); g._refresh()
func tasto(k: Key) -> void: var e := InputEventKey.new(); e.keycode = k; e.pressed = true; g._unhandled_input(e); await process_frame; await fermo()
func pari() -> bool: return g.battle.units.all(func(u: UnitaCarte) -> bool: return not u.is_alive() or (g.pieces[u.id].hp == u.hp and g.scudi[u.id] == u.scudo and g.pieces[u.id].cell == u.cell))
func _init() -> void: _run()


func _run() -> void:
	Impostazioni.percorso = "user://prova_vetri_imp.cfg"; Mappa.file = "user://prova_vetri_mappa.cfg"; Engine.time_scale = 3.0; await process_frame
	g = load("res://partita/partita.tscn").instantiate(); g.map = MappaSupermercato.new(); root.add_child(g); await process_frame; seed(5); g.start(false); await fermo()
	var b: BattagliaVetri = g.battle; var u := un(0); var v: FinestreVista = g._vetrate(); const QUA := Vector2i(3, 5); const LA := Vector2i(4, 5)
	for i in range(1, 10): metti(i, Vector2i(0 if i < 5 else 23, 1 + i))
	ok("la partita e la cooperativa giocano con queste regole", b is BattagliaVetri and load("res://partita/partita_coop.gd").get_base_script().resource_path.ends_with("partita_vetri.gd") and g.pieces[0] is PedinaSuperstite)
	ok("14 finestre disegnate, e i muri li non ci sono piu", v._di.size() == 14 and g.map.walls.all(func(w: Array) -> bool: return not b.board.finestre.has(b.board._edge(w[0], w[1]))))
	metti(0, QUA); u.ap = 2; turno(); g.hover = LA; g._refresh()
	ok("accanto al vetro: tasto e scritta: " + g.info.text, g.vetro_btn.visible and not g.scavalca_btn.visible and "ROMPI" in g.info.text and g._azione(LA).get("type") == "smash")
	await tasto(KEY_X); ok("X lo rompe", v.stato(QUA, LA) == Finestre.Stato.SCHEGGE and u.ap == 1); g._refresh(); ok("adesso si puo scavalcare, e avvisa: " + g._dice_vetro("climb", LA), g.scavalca_btn.visible and "SCHEGGE" in g._dice_vetro("climb", LA))
	await tasto(KEY_X); ok("X di nuovo toglie le schegge", v.stato(QUA, LA) == Finestre.Stato.PULITA and u.ap == 0)
	u.ap = 2; g._select(0); await tasto(KEY_Z); ok("Z scavalca, e il soldato e di la", u.cell == LA and g.pieces[0].cell == LA and g.pieces[0].position.distance_to(Mappa.at(LA)) < 0.3 and pari())
	# un tiro attraverso
	metti(0, Vector2i(3, 11)); metti(5, Vector2i(6, 11)); u.ap = 2; u.has_shot = false; turno()
	if b.preview_shot(u, un(5)).is_empty(): ok("si tira attraverso il vetro", false)
	else: await g._act({type = "shoot", unit = 0, target = 5}); await fermo(); ok("il tiro rompe il vetro anche alla vista", v.stato(Vector2i(3, 11), Vector2i(4, 11)) == Finestre.Stato.SCHEGGE and pari())
	# il ferro
	metti(5, Vector2i(2, 11)); un(5).hp = 5; un(5).scudo = 0; g.pieces[5].hp = 5; g.scudi[5] = 0; b.lame[0] = {quale = Arsenale.Arma.MAZZA, dura = 1}; u.ap = 2; u.accoltellato = false; turno(); g.hover = un(5).cell; g._refresh()
	ok("con la mazza in mano si legge MAZZA: " + g.info.text, "MAZZA (K)" in g.info.text or "MAZZA" in g.info.text); ok("e quanto regge: " + g._effetti(u), "MAZZA x1" in g._effetti(u))
	await tasto(KEY_K); ok("K colpisce con quella, e all'ultimo colpo si rompe", un(5).soppresso and b.ferro(u) < 0 and pari())
	# le carte
	u.mano.assign([Carte.Id.ADRENALINA, Carte.Id.TORRETTA]); un(5).hp = 5; g.pieces[5].hp = 5; metti(5, Vector2i(1, 8)); u.ap = 1; turno(); await g._scegli_carta(0); await fermo(); ok("adrenalina: un clic", u.ap == 2 and u.mano.size() == 1)
	await g._scegli_carta(0); var dove: Array = g._bersagli(); ok("la torretta chiede dove", g.in_uso == 0 and not dove.is_empty() and not g._zona_carta(Carte.Id.TORRETTA, dove[0]).is_empty())
	await g._click(dove[0]); await fermo(); ok("e si monta li", b.torrette.has(dove[0]) and g.gadget._torrette.has(dove[0])); g.hover = dove[0]; g._refresh(); ok("si legge: " + g.info.text, "tua torretta" in g.info.text)
	var ev: Array[Dictionary] = g._applica({type = "end_turn"}); await g._play(ev); ok("a fine turno spara, le vite tornano", ev.any(func(e: Dictionary) -> bool: return e.type == "turret") and pari())
	g.viewer = 1; g._show_side(true); g._select(5); un(5).ap = 2; g.gadget.pulisci(); g._pari(); g.hover = dove[0]; g._refresh(); ok("per l'altro e nemica: " + g.info.text, "TORRETTA" in g.info.text.to_upper() and "tua" not in g.info.text)
	var h: int = g._online_hash(); b.board.finestre[b.board.finestre.keys()[3]] = Finestre.Stato.PULITA; ok("lo stato online conta anche i vetri", g._online_hash() != h)
	# trovare un ferro
	g.start(false); await fermo(); b = g.battle; u = un(0); var c := Vector2i(-1, -1)
	for x in b.casse: if b.genere(x) == "" and c.x < 0: c = x
	for x in range(-1, 2): for y in range(-1, 2): var q := c + Vector2i(x, y); if q != c and b.board.is_walkable(q) and b._accanto(q, c) and not b._is_occupied(q): metti(0, q)
	for k in 500: b._dado_v.seed = k; if b._dado_v.randi_range(1, 100) <= Carte.FERRO_PERCENTO: b._dado_v.seed = k; break
	u.ap = 2; turno(); await g._act({type = "search", unit = 0, to = c}); await fermo(); ok("dalla cassa esce un ferro: " + g._avviso.text, b.ferro(u) >= 0 and not g.apertura.attiva and Arsenale.voce(b.ferro(u)).nome in g._avviso.text)
	g.start(false); await fermo(); ok("partita nuova: vetri interi, niente torrette", g._vetrate()._di.values().all(func(f: FinestreVista.Finestra) -> bool: return f.stato == Finestre.Stato.INTERA) and g.gadget._torrette.is_empty())
	g.queue_free(); await process_frame; print("PROVA VETRI SCENA: ", "OK" if bad == 0 else "ERRORI %d" % bad); quit(bad)
