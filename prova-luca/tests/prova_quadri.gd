extends SceneTree
## godot --headless --path . -s res://tests/prova_quadri.gd
## Quadri elettrici: chi li tocca, cosa si vede al buio, luci sulla mappa, schermo, computer.
var bad := 0

func ok(n: String, v: bool) -> void:
	print("OK      " if v else "ERRORE  ", n)
	if not v: bad += 1

func metti(b: BattagliaTattica, i: int, c: Vector2i, verso := Vector2i.ZERO) -> UnitaCarte: var u := b.units[i] as UnitaCarte; u.cell = c; u.verso = verso; return u
func vede(b: BattagliaTattica, t: int, i: int) -> bool: b._refresh_sight(); return b._visible[t].has(i)

func _init() -> void: _regole(); await _schermo(); _computer(); print("ERRORI ", bad); quit(bad)

func _regole() -> void:
	var P: GDScript = load("res://partita/partita_carte.gd"); var m := Mappa.new(); m.build_rules()
	ok("3 quadri nel Magazzino", m.board.quadri.size() == 3)
	for q: Dictionary in m.board.quadri:
		var vicini := 0; for x in range(-1, 2): for y in range(-1, 2): var c: Vector2i = q.cella + Vector2i(x, y); vicini += int(m.board.is_walkable(c) and m.board.has_line_of_sight(c, q.cella))
		ok("%s: ci si arriva, e se e a muro il muro c'e" % q.nome, vicini > 0 and (q.su == Vector2i.ZERO or m.board.has_wall(q.cella, q.cella + q.su)))
	var b: BattagliaTattica = P.crea(TavolaCarte.da(m.board), 5); var tav := b.board as TavolaCarte
	for i in b.units.size(): metti(b, i, Vector2i(i, 0) if i < 5 else Vector2i(24 - i + 4, 17))
	var a := metti(b, 0, Vector2i(12, 7)); var n := metti(b, 5, Vector2i(8, 7)); a.scudo = 0; ok("a luci accese si vedono", vede(b, 0, 5) and vede(b, 1, 0))
	ok("da lontano non si tocca", b.quadri_vicini(n).is_empty() and b.apply({type = "quadro", unit = 1, to = Vector2i(13, 8)}).is_empty())
	var ev := b.apply({type = "quadro", unit = 0, to = Vector2i(13, 8)}); ok("1 azione, lo sanno tutti", a.ap == 1 and ev[0].type == "quadro" and not ev[0].acceso and ev[0].seen_by == [0, 1])
	ok("al buio, a 4 caselle, piu nessuno", not vede(b, 0, 5) and not vede(b, 1, 0)); n.cell = Vector2i(10, 6); ok("a 2 caselle si", vede(b, 0, 5))
	n.cell = Vector2i(5, 8); metti(b, 1, Vector2i(3, 8)); ok("fuori dal capannone la luce c'e ancora", vede(b, 0, 5))
	metti(b, 1, Vector2i(0, 0)); metti(b, 2, Vector2i(5, 7)); n.cell = Vector2i(12, 7); a.cell = Vector2i(2, 0); ok("chi sta nel buio vede chi sta alla luce, e non il contrario", vede(b, 1, 2) and not vede(b, 0, 5))
	ok("e chi spara dal buio lo prende alle spalle", Passante.alle_spalle(b, n, b.units[2]) > 0)
	tav.fuoco[Vector2i(12, 6)] = 2; ok("una molotov fa luce", vede(b, 0, 5)); tav.fuoco.clear()
	a.cell = Vector2i(14, 8); a.ap = 1; b.apply({type = "quadro", unit = 0, to = Vector2i(13, 8)}); ok("si riaccende", tav.spenti.is_empty() and vede(b, 0, 5) and a.ap == 0)
	ok("la mappa pulita resta accesa", TavolaCarte.da(tav).spenti.is_empty()); m.free()

func _schermo() -> void:
	Engine.time_scale = 6.0; await process_frame; Impostazioni.percorso = "user://prova_impostazioni.cfg"
	var g: Node = load("res://partita/partita.tscn").instantiate(); g.map = Mappa.new(); root.add_child(g); await process_frame; g.start(true); await create_timer(0.5).timeout
	var v: QuadriVista = g.map.find_children("*", "QuadriVista", true, false)[0]; ok("ogni quadro ha le sue lampade: %s" % [v._luci.map(func(l: Array) -> int: return l.size())], range(3).all(func(i: int) -> bool: return v._luci[i].size() == g.map.board.quadri[i].lampade.size()))
	ok("lontano il tasto non c'e", not g.luci.visible); var u: Unit = g.battle.units[0]
	u.cell = Vector2i(1, 11); g.pieces[0].cell = u.cell; g.pieces[0].position = Mappa.at(u.cell); g.battle._refresh_sight(); g._select(0); ok("accanto si", g.luci.visible)
	await g._usa_quadro(); await create_timer(0.3).timeout; ok("piazzale spento, il resto no", v._luci[2].all(func(l: Light3D) -> bool: return l.light_cull_mask == 0) and v._luci[0][0].light_cull_mask != 0 and v._spie[2].albedo_color == QuadriVista.ROSSO)
	await g._usa_quadro(); await create_timer(0.3).timeout; ok("e riacceso", v._luci[2].all(func(l: Light3D) -> bool: return l.light_cull_mask != 0))
	(g.map.board as TavolaCarte).gira_quadro(0); await create_timer(0.3).timeout; g.start(true); await create_timer(0.3).timeout; ok("partita nuova: tutto acceso", v._luci[0][0].light_cull_mask != 0); g.queue_free(); Engine.time_scale = 1.0

func _computer() -> void:
	var P: GDScript = load("res://partita/partita_carte.gd"); var m := Mappa.new(); m.build_rules(); var finite := 0; var usi := 0
	for k in 12:
		seed(k); var b: BattagliaTattica = P.crea(TavolaCarte.da(m.board), 700 + k); var ai := [P.crea_cpu(0), P.crea_cpu(1)]; var n := 0
		if k % 2 == 1: (b.board as TavolaCarte).gira_quadro(0)
		while not b.is_over and n < 4000: n += 1; for e in b.apply(ai[b.current_team].choose(b)): usi += int(e.type == "quadro")
		finite += int(b.is_over)
	ok("12 partite del computer finite, meta cominciate al buio (quadri usati %d volte)" % usi, finite == 12); m.free()
