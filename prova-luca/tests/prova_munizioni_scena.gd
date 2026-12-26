extends SceneTree
## godot --headless --path . -s res://tests/prova_munizioni_scena.gd
## I colpi contati in partita: fucile in mano, pistola nella fondina, targa, N, a secco, casse. Regole: prova_munizioni.gd.
var bad := 0
var g: Node
func ok(n: String, v: bool) -> void: bad += int(not v); print("OK      " if v else "ERRORE  ", n)
func _init() -> void: _run()
func fermo() -> void: while g.busy: await process_frame
func fr(n: int) -> void: for i in n: await process_frame
func _sopra(chi: String) -> bool:
	var s: Script = load(chi)
	while s != null and not s.resource_path.ends_with("partita_munizioni.gd"): s = s.get_base_script()
	return s != null
func metti(u: UnitaCarte, v: Vector2i) -> void: u.cell = v; g.pieces[u.id].cell = v; g.pieces[u.id].position = Mappa.at(v)
func accanto(u: UnitaCarte, c: Vector2i) -> void:
	for d in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
		if g.battle.board.is_walkable(c + d) and g.battle._accanto(c + d, c) and not g.battle.units.any(func(o: Unit) -> bool: return o != u and o.is_alive() and o.cell == c + d): metti(u, c + d); return
func turno(id: int) -> void: g.battle.units[id].ap = 2; g.battle.units[id].has_shot = false; g.battle._refresh_sight(); g._show_side(true); g._select(id)
func _run() -> void:
	Impostazioni.percorso = "user://prova_mun_imp.cfg"; Mappa.file = "user://prova_mun_mappa.cfg"; Libreria.file = "user://prova_mun_lib.cfg"; Engine.time_scale = 3.0; await process_frame
	for f in ["vetri", "coop", "incursione"]: ok("colpi contati anche in: " + f, _sopra("res://partita/partita_%s.gd" % f))
	g = load("res://partita/partita.tscn").instantiate(); g.map = MappaUffici.new(); root.add_child(g); await process_frame; seed(3); var pist: String = Armeria.di(Battle.SQUAD[1]).filter(func(n: String) -> bool: return not Munizioni.lunga(n))[0]; Libreria.armi = {Battle.SQUAD[1]: pist}; g.start(false); await fermo()
	var b: BattagliaMunizioni = g.battle; var u := b.units[0] as UnitaCarte; var p: Pedina = g.pieces[0]; turno(0)
	ok("fucile in mano, pistola nella fondina", Munizioni.lunga(p.arma.nome) and p.addosso != null and p.addosso.nome == Munizioni.PISTOLA)
	var due := b.units[1] as UnitaCarte; ok("chi ha scelto una pistola la trova nella fondina", due.pistola == pist and g.pieces[1].addosso.nome == pist and Munizioni.lunga(g.pieces[1].arma.nome))
	ok("la targa c'e sempre, con due armi", g.cambio.visible and not g.cambio.disabled and g._sue(u).size() == 2)
	var fucile := u.arma_nome(); await g._cambia_arma(); await fermo(); await fr(20)
	ok("N: pistola in mano, fucile sulla schiena, azioni intatte", u.in_pugno and p.arma.nome == Munizioni.PISTOLA and p.addosso.nome == fucile and u.ap == 2 and g.selected == 0)
	await g._cambia_arma("fucile"); await fermo(); await fr(20); ok("e ritorno", p.arma.nome == fucile and p.addosso.nome == Munizioni.PISTOLA)
	# a secco
	var f := b.units[5] as UnitaCarte; f.hp = 40; f.max_hp = 40; var posto := Vector2i(-1, -1)
	for c: Vector2i in b.reachable(u):
		if posto.x < 0 and (c - u.cell).length_squared() >= 4 and b.board.has_line_of_sight(u.cell, c) and b.board.is_walkable(c) and not b.units.any(func(o: Unit) -> bool: return o.is_alive() and o.cell == c): posto = c
	metti(f, posto); u.verso = (posto - u.cell).sign(); u.attorno = true; u.caricatore = 1; turno(0); g.hover = posto; g._refresh(); ok("si avvisa dell'ultimo colpo: " + g.info.text, "ULTIMO COLPO" in g.info.text)
	await g._click(posto); await fermo(); await fr(20); ok("ultimo colpo: tira fuori la pistola, anche il modello", u.caricatore == 0 and u.in_pugno and p.arma.nome == Munizioni.PISTOLA and p.addosso.nome == fucile)
	ok("il fucile vuoto non si riprende", b.prendibili(u).is_empty() and g.cambio.visible and g.cambio.disabled); f.hp = 0; f.cell = Vector2i(-9, -9)
	# la cassa a mano piena
	var cassa := Vector2i(-1, -1); for c: Vector2i in b.casse: if (b as BattagliaPunti).genere(c) == "": cassa = c; break
	if cassa.x < 0: for c: Vector2i in b.casse: if (b as BattagliaPunti).genere(c) == Punti.INFERMERIA: cassa = c
	accanto(u, cassa); u.mano.assign([0, 0, 0]); turno(0); g.hover = cassa; g._refresh(); ok("a mano piena si legge che da i colpi: " + g.info.text, "solo i colpi" in g.info.text and g._azione(cassa).get("type") == "search")
	await g._click(cassa); await fermo(); await fr(20); ok("si apre, i colpi entrano e il fucile torna in mano", u.caricatore == Munizioni.CASSA and not u.in_pugno and p.arma.nome == fucile and u.mano.size() == 3 and not g.apertura.attiva)
	# online: i due computer devono accorgersi se i colpi non tornano
	var h: int = g._online_hash(); u.caricatore -= 1; ok("il controllo online guarda i colpi", g._online_hash() != h); u.caricatore += 1; u.in_pugno = true; ok("e cosa ha in mano", g._online_hash() != h)
	g.queue_free(); await process_frame; print("PROVA MUNIZIONI SCENA: ", "OK" if bad == 0 else "ERRORI %d" % bad); quit(bad)
