extends SceneTree
## godot --headless --path . -s res://tests/prova_medica.gd
## Il Medico cura a mano un compagno accanto, quante volte vuole: regole e schermo.
var bad := 0

func ok(n: String, v: bool) -> void:
	print("OK      " if v else "ERRORE  ", n)
	if not v: bad += 1

func _init() -> void:
	await process_frame; Impostazioni.percorso = "user://prova_impostazioni.cfg"
	var g: Node = load("res://partita/partita.tscn").instantiate(); root.add_child(g); await process_frame; g.start(true); Engine.time_scale = 8.0
	var b: BattagliaTattica = g.battle; var m: UnitaCarte = b.units.filter(func(u: Unit) -> bool: return u.team == 0 and u.role == Unit.Role.MEDIC)[0]; var x: UnitaCarte = b.units.filter(func(u: Unit) -> bool: return u.team == 0 and u != m)[0]; var lontano: UnitaCarte = b.units.filter(func(u: Unit) -> bool: return u.team == 0 and u != m and u != x)[0]
	ok("chi sta bene non si cura", b.medicabili(m).is_empty())
	metti(g, m, Vector2i(3, 6)); metti(g, x, Vector2i(4, 6)); metti(g, lontano, Vector2i(3, 9))
	for u in [x, lontano]: u.hp = 2; g.pieces[u.id].hp = 2
	x.sangue = 2; ok("solo chi e accanto", b.medicabili(m).size() == 1 and x in b.medicabili(m))
	ok("solo il Medico", b.medicabili(x).is_empty() and b.apply({type = "medica", unit = x.id, target = m.id}).is_empty())
	g._select(m.id); ok("click su chi e accanto: a mano", g._azione(x.cell).type == "medica"); ok("click su chi e lontano: dardo", g._azione(lontano.cell).get("type") == "dart")
	g.hover = x.cell; g._refresh(); ok("lo spiega: " + g.info.text, "MEDICA" in g.info.text and "sangue" in g.info.text)
	var dardi := m.dardi; await g._act(g._azione(x.cell)); ok("+1 vita, sangue fermo, 1 azione, nessun dardo", x.hp == 3 and x.sangue == 0 and m.ap == 1 and m.dardi == dardi)
	ok("lo schermo dice la stessa vita", g.pieces[x.id].hp == 3)
	await g._act(g._azione(x.cell)); ok("e di nuovo", x.hp == 4 and m.ap == 0); ok("senza azioni no", b.medicabili(m).is_empty())
	m.ap = 2; x.hp = x.max_hp; x.sangue = 1; var ev := b.apply({type = "medica", unit = m.id, target = x.id}); ok("vita piena che sanguina: ferma il sangue e non sfora", x.sangue == 0 and x.hp == x.max_hp and ev[0].amount == 0)
	x.hp = 0; ok("chi e a terra si rianima, non si medica", x not in b.medicabili(m))
	print("ERRORI ", bad); quit(bad)

func metti(g: Node, u: UnitaCarte, c: Vector2i) -> void: u.cell = c; g.pieces[u.id].cell = c; g.pieces[u.id].position = Mappa.at(c); g.battle._refresh_sight()
