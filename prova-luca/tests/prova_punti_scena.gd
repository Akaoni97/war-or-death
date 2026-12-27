extends SceneTree
## godot --headless --path . -s res://tests/prova_punti_scena.gd
## I punti strategici in partita: si vedono, si leggono, si aprono. Regole: prova_punti.gd.
var bad := 0
var g: Node
func ok(n: String, v: bool) -> void: bad += int(not v); print("OK      " if v else "ERRORE  ", n)
func _init() -> void: _run()
func fermo() -> void: while g.busy: await process_frame
func vicino(u: UnitaCarte, c: Vector2i) -> void:
	var b: BattagliaPunti = g.battle
	for x in range(-1, 2): for y in range(-1, 2):
		var v := c + Vector2i(x, y)
		if v != c and b.board.is_walkable(v) and b._accanto(v, c) and not b.units.any(func(o: Unit) -> bool: return o != u and o.is_alive() and o.cell == v): u.cell = v; g.pieces[u.id].cell = v; g.pieces[u.id].position = Mappa.at(v); return
func _sopra(chi: String, base: String) -> bool:
	var s: Script = load(chi)
	while s != null and not s.resource_path.ends_with(base): s = s.get_base_script()
	return s != null
func solo(genere: String) -> Vector2i:
	for c in g.battle.casse.keys() + g.battle.sparsi.keys(): if g.battle.genere(c) == genere: return c
	return Vector2i(-1, -1)
func _run() -> void:
	Impostazioni.percorso = "user://prova_punti_imp.cfg"; Mappa.file = "user://prova_punti_mappa.cfg"; Engine.time_scale = 3.0; await process_frame
	g = load("res://partita/partita.tscn").instantiate(); Punti.DOVE = load("res://tests/punti_finti.gd").UFFICI; g.map = load("res://tests/punti_finti.gd").Pieni.new(); root.add_child(g); await process_frame; seed(3); g.start(false); await fermo()
	var b: BattagliaPunti = g.battle; var u := b.units[0] as UnitaCarte; var bende := solo(Punti.BENDE); var oro := solo(Punti.NASCOSTO); var arm := solo(Punti.ARMERIA); var inf := solo(Punti.INFERMERIA)
	ok("la partita gioca coi punti strategici", b is BattagliaPunti and g.punti_vista.cose.size() == b.sparsi.size())
	ok("anche in cooperativa", load("res://partita/partita_coop.tscn").instantiate() is Node and _sopra("res://partita/partita_coop.gd", "partita_punti.gd"))
	ok("le cassette si vedono, il nascondiglio no", g.punti_vista.cose[bende].visible and not g.punti_vista.cose[oro].visible)
	var cassetta: Node3D = g.punti_vista.cose[bende].get_node("cassetta"); ok("la cassetta sta sopra il divano, non dentro e non per aria", cassetta.position.y > 0.2 and cassetta.position.y < 0.7)
	ok("ogni genere ha il suo colore a terra e sul coperchio, le miste restano ambra", g.segni[inf].material_override == PuntiVista.anello(Punti.INFERMERIA) and g.segni[arm].material_override == PuntiVista.anello(Punti.ARMERIA) and g.apertura.armi[arm]._anello.material_override == PuntiVista.anello(Punti.ARMERIA) and g.segni[Vector2i(7, 3)].material_override == g._oro)
	g._select(0); g.hover = inf; g._refresh(); ok("si legge cosa c'e: " + g.info.text, "INFERMERIA" in g.info.text and "Kit medico" in g.info.text and "vai accanto" in g.info.text)
	g.hover = bende; g._refresh(); ok("e a chi non serve: " + g.info.text, "PRONTO SOCCORSO" in g.info.text and "non serve" in g.info.text)
	g.hover = oro; g._refresh(); ok("del nascondiglio non si dice niente", "QUALCOSA" not in g.info.text)
	# le bende
	vicino(u, bende); u.hp -= 2; u.sangue = 2; g.pieces[0].hp = u.hp; u.ap = 2; b._refresh_sight(); g._show_side(true); g._select(0); g.hover = bende; g._refresh(); ok("accanto: " + g.info.text, "1 azione" in g.info.text and g._azione(bende).get("type") == "search")
	await g._click(bende); await fermo(); ok("bende: la vita torna, la cassetta sparisce", u.hp == u.max_hp - 1 and g.pieces[0].hp == u.hp and u.sangue == 0 and not g.punti_vista.cose[bende].visible and not g.apertura.attiva)
	# il nascondiglio
	vicino(u, oro); u.ap = 2; b._refresh_sight(); g._show_side(true); g._select(0); g.hover = oro; g._refresh(); ok("chi ci passa accanto lo vede", g.punti_vista.cose[oro].visible and "QUI C'È QUALCOSA" in g.info.text)
	await g._click(oro); await fermo(); for i in 20: await process_frame
	ok("la pistola d'oro: nella fondina, anche il modello", u.pistola == Punti.ORO and g.pieces[0].addosso.nome == Punti.ORO and g.pieces[0].arma.nome == u.arma_nome() and not g.punti_vista.cose[oro].visible)
	# l'armeria a mano piena, poi l'infermeria
	u = b.units[1]; vicino(u, arm); u.mano.assign([0, 0, 0]); b.trovabili.assign(["istrice"]); u.ap = 2; b._refresh_sight(); g._show_side(true); g._select(1); g.hover = arm; g._refresh(); ok("armeria a mano piena si apre", g._azione(arm).get("type") == "search")
	await g._click(arm); await fermo(); ok("e da un'arma lunga", u.arma_nome() == "istrice" and g.pieces[1].arma.nome == "istrice")
	u = b.units[2]; vicino(u, inf); u.mano.clear(); u.ap = 2; b._refresh_sight(); g._show_side(true); g._select(2); await g._click(inf); await fermo(); ok("infermeria: un Kit", u.mano == ([Carte.Id.KIT] as Array[int]))
	# il mobile crolla: la cassetta cade
	g.start(false); await fermo(); var c2 := solo(Punti.BENDE); var q: Node3D = g.punti_vista.cose[c2].get_node("cassetta"); g.map.board.remove_crate(c2) if g.map.board.has_method("remove_crate") else g.map.board._crates.erase(c2); g.punti_vista.cade(Mappa.at(c2)); for i in 90: await process_frame
	ok("se il mobile crolla la cassetta finisce a terra", absf(q.position.y) < 0.02 and q.is_visible_in_tree())
	var p := PiantaMappa.new(); p.leggi(g.map); ok("sulla pianta ci sono i simboli, il nascondiglio no", p._punti.casse.size() == 6 and p._punti.bende.size() == 2); p.free()
	g.queue_free(); await process_frame; print("PROVA PUNTI SCENA: ", "OK" if bad == 0 else "ERRORI %d" % bad); quit(bad)
