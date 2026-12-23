extends SceneTree
## godot --headless --path . -s res://tests/prova_coltello.gd
## Coltellata: quando si puo, quanto toglie, sparo piu coltello, schermo, computer.
var bad := 0

func ok(n: String, v: bool) -> void:
	print("OK      " if v else "ERRORE  ", n)
	if not v: bad += 1

func campo(verso: Vector2i, muro := false) -> BattagliaTattica:
	var t := TavolaCarte.new(Vector2i(14, 12)); var us: Array[Unit] = []
	for q in [[0, Unit.Role.ASSAULT, Vector2i(5, 5)], [0, Unit.Role.MEDIC, Vector2i(0, 0)], [1, Unit.Role.ASSAULT, Vector2i(6, 5)], [1, Unit.Role.HEAVY, Vector2i(13, 11)]]: us.append(UnitaCarte.new(us.size(), q[0], q[1], q[2]))
	if muro: t.add_wall(Vector2i(5, 5), Vector2i(6, 5))
	var b := BattagliaTattica.new(t, us, 3); for u: UnitaCarte in us: u.verso = Vector2i.ZERO
	us[2].verso = verso; b._refresh_sight(); return b

func _init() -> void: _regole(); await _schermo(); _computer(); print("ERRORI ", bad); quit(bad)

func _regole() -> void:
	var k := {type = "knife", unit = 0, target = 2}
	var b := campo(Vector2i(-1, 0)); var u := b.units[0] as UnitaCarte; var x := b.units[2] as UnitaCarte; var v := x.hp
	var ev := b.apply(k); ok("di fronte: 2 danni, 1 azione, lo sparo resta", v - x.hp == 2 and u.ap == 1 and not u.has_shot and ev[0].type == "knife" and not ev[0].spalle)
	ok("una sola per turno", b.apply(k).is_empty() and u.ap == 1); ok("e poi si puo sparare", not b.apply({type = "shoot", unit = 0, target = 2}).is_empty() and u.ap == 0)
	b = campo(Vector2i(-1, 0)); ok("prima lo sparo, poi il coltello", not b.apply({type = "shoot", unit = 0, target = 2}).is_empty() and b.apply(k)[0].damage == 2 and b.units[0].ap == 0); ok("finite le azioni basta", b.apply(k).is_empty())
	b = campo(Vector2i(1, 0)); x = b.units[2]; v = x.hp; ev = b.apply(k); ok("di sorpresa: 3 danni, e si volta", v - x.hp == 3 and ev[0].spalle and x.verso == Vector2i(-1, 0))
	b = campo(Vector2i(1, 0)); x = b.units[2]; v = x.hp; x.giubbotto = 2; b.apply(k); ok("il giubbotto lo tiene a 1", v - x.hp == 1)
	b = campo(Vector2i(1, 0)); x = b.units[2]; v = x.hp; x.scudo = 3; ev = b.apply(k); ok("lo scudo para", x.hp == v and x.scudo == 0 and ev[0].absorbed == 3)
	b = campo(Vector2i(-1, 0), true); ok("non attraverso un muro", b.apply(k).is_empty())
	b = campo(Vector2i(-1, 0)); b.units[2].cell = Vector2i(7, 5); b._refresh_sight(); ok("non da due caselle", b.apply(k).is_empty()); b.units[2].cell = Vector2i(6, 6); b._refresh_sight(); ok("in diagonale si", not b.apply(k).is_empty())
	b = campo(Vector2i(-1, 0)); b.units[1].cell = Vector2i(4, 5); ok("non ai compagni, non fuori turno", b.apply({type = "knife", unit = 0, target = 1}).is_empty() and b.apply({type = "knife", unit = 2, target = 0}).is_empty())
	b = campo(Vector2i(-1, 0)); x = b.units[2]; x.hp = 2; ev = b.apply(k); ok("puo mettere a terra", not x.is_alive() and ev.any(func(e: Dictionary) -> bool: return e.type == "eliminated"))
	b.apply({type = "end_turn"}); b.apply({type = "end_turn"}); ok("al turno dopo il coltello torna", not (b.units[0] as UnitaCarte).accoltellato)

func _schermo() -> void:
	Engine.time_scale = 6.0; await process_frame; Impostazioni.percorso = "user://prova_impostazioni.cfg"
	var g: Node = load("res://partita/partita.tscn").instantiate(); root.add_child(g); await process_frame; g.start(true); await create_timer(0.5).timeout
	ok("lontano il tasto non c'e", not g.taglio.visible); var u: UnitaCarte = g.battle.units.filter(func(q: Unit) -> bool: return q.team == 0)[0]; var x: UnitaCarte = g.battle.units.filter(func(q: Unit) -> bool: return q.team == 1)[0]
	for q in [[u, Vector2i(10, 7), Vector2i(1, 0)], [x, Vector2i(11, 7), Vector2i(-1, 0)]]: q[0].cell = q[1]; q[0].verso = q[2]; g.pieces[q[0].id].cell = q[1]; g.pieces[q[0].id].position = Mappa.at(q[1])
	x.scudo = 0; g.scudi[x.id] = 0; x.hp = 4; g.pieces[x.id].hp = 4; g.battle._refresh_sight(); g._show_side(true); g._select(u.id); ok("attaccato si", g.taglio.visible)
	ok("il primo click spara", g._azione(x.cell).is_empty()); u.has_shot = true; g._refresh(); ok("dopo lo sparo il click accoltella", g._azione(x.cell).get("type", "") == "knife")
	await g._click(x.cell); ok("vita giusta anche a schermo", x.hp == 2 and g.pieces[x.id].hp == 2 and not g.taglio.visible)
	u.accoltellato = false; u.ap = 2; g._select(u.id); await g._colpisci(x); await create_timer(0.5).timeout; ok("a terra anche a schermo", not x.is_alive() and g.pieces[x.id].posa == "morto" and g.cronaca.soldati[u.id].giu == 1); g.queue_free(); Engine.time_scale = 1.0

func _computer() -> void:
	var P: GDScript = load("res://partita/partita_carte.gd"); var m := Mappa.new(); m.build_rules(); var finite := 0; var usi := 0
	for k in 12:
		seed(k); var b: BattagliaTattica = P.crea(TavolaCarte.da(m.board), 900 + k); var ai := [P.crea_cpu(0), P.crea_cpu(1)]; var n := 0
		while not b.is_over and n < 4000: n += 1; for e in b.apply(ai[b.current_team].choose(b)): usi += int(e.type == "knife")
		finite += int(b.is_over)
	ok("12 partite del computer finite, coltellate %d" % usi, finite == 12 and usi > 0); m.free()
