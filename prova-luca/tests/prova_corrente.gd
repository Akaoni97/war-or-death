extends SceneTree
## Corrente e cantiere di Difendi o Muori: chi e acceso, da dove passa il cavo, dove si puo costruire, e la mappa scoperta di giorno.
## Uso: godot --headless --path . -s res://tests/prova_corrente.gd

var errori := 0
func ok(nome: String, cond: bool) -> void:
	if not cond: errori += 1
	print("OK      " if cond else "ERRORE  ", nome)


func _init() -> void:
	await process_frame
	var g := Vector2i(17, 10); var p := ReteCorrente.PORTATA; var a := g - Vector2i(p, 0); var b := a - Vector2i(p, 0); var lontana := b - Vector2i(2, 2)
	ok("accanto al generatore c'e corrente senza ripetitori", ReteCorrente.rete(g, true, [], [g + Vector2i(2, 1)]) == {g + Vector2i(2, 1): g})
	ok("lontano e senza ripetitori no", ReteCorrente.rete(g, true, [], [lontana]).is_empty())
	var r := ReteCorrente.rete(g, true, [b, a], [lontana])
	ok("due ripetitori in fila la portano lontano, in qualunque ordine siano stati messi", r == {a: g, b: a, lontana: b})
	ok("cade il primo: si spegne tutta la fila", ReteCorrente.rete(g, true, [b], [lontana]).is_empty())
	var c := a + Vector2i(-1, 2)
	ok("con una seconda strada resta accesa", ReteCorrente.rete(g, true, [b, c, g + Vector2i(-4, 1)], [lontana]).has(lontana))
	ok("una difesa non passa corrente alle altre", not ReteCorrente.rete(g, true, [], [a, a - Vector2i(2, 0)]).has(a - Vector2i(2, 0)))
	ok("generatore giu, tutto spento", ReteCorrente.rete(g, false, [a, b], [lontana]).is_empty())
	var piano := Board.new(Vector2i(7, 5)); for y in 5: if y != 2: piano.add_wall(Vector2i(3, y), Vector2i(4, y))
	var s := Cantiere.strette(piano, Vector2i(6, 2), [Vector2i(0, 0)])
	ok("un varco solo: le sue due caselle restano libere, le altre no", s.has(Vector2i(3, 2)) and s.has(Vector2i(4, 2)) and not s.has(Vector2i(2, 2)) and not s.has(Vector2i(5, 1)))
	piano = Board.new(Vector2i(7, 5)); for y in [0, 1, 4]: piano.add_wall(Vector2i(3, y), Vector2i(4, y))
	ok("due varchi: se ne puo chiudere uno", not Cantiere.strette(piano, Vector2i(6, 2), [Vector2i(0, 0)]).has(Vector2i(3, 2)))
	_assedio(); _mappa(); print("ERRORI: ", errori); quit(1 if errori else 0)


func _assedio() -> void:
	var tz := TavolaZombie.nuova(Board.new(Vector2i(5, 3)), []); for y in 3: tz.add_crate(Vector2i(2, y))
	var muro := {Vector2i(2, 0): 6, Vector2i(2, 1): 2, Vector2i(2, 2): 6}; var mete: Array[Vector2i] = [Vector2i(4, 1)]; var strada := Assedio.strada(tz, mete, muro)
	ok("strada chiusa: i morti passano dalla difesa piu debole", Assedio.davanti(tz, Vector2i(1, 1), muro, strada) == Vector2i(2, 1) and Assedio.davanti(tz, Vector2i(1, 0), muro, strada) == Vector2i(1, 0))
	tz._crates.erase(Vector2i(2, 0)); muro.erase(Vector2i(2, 0)); muro[Vector2i(2, 1)] = 8; strada = Assedio.strada(tz, mete, muro)
	ok("col varco accanto girano intorno", Assedio.davanti(tz, Vector2i(1, 1), muro, strada) == Vector2i(1, 1))
	tz.add_wall(Vector2i(1, 2), Vector2i(2, 2)); ok("attraverso un muro non le toccano", Assedio.accanto(tz, Vector2i(1, 2), muro).is_empty() and Assedio.accanto(tz, Vector2i(1, 1), muro) == [Vector2i(2, 1)])


func _mappa() -> void:
	var m := MappaAvamposto.new(); root.add_child(m); m.build_rules(); m.build_view(); m.set_process(false)
	var dentro := MappaAvamposto.BRECCHE.map(func(x: Array) -> Vector2i: return x[1]); var t := m.tavola(m.board); var da := Time.get_ticks_usec()
	var s := Cantiere.strette(t, MappaAvamposto.GENERATORE, dentro); var ms := (Time.get_ticks_usec() - da) / 1000.0
	var libere := 0; var giuste := true
	for y in t.size.y: for x in t.size.x:
		var c := Vector2i(x, y); if not t.is_walkable(c) or c in dentro: continue
		if not s.has(c): libere += 1
		var senza: Dictionary[Vector2i, bool] = {c: true}; var giro := {}
		for d in Board.DIRS:
			var v := MappaAvamposto.GENERATORE + d
			if t.is_walkable(v) and v != c and not t.has_wall(MappaAvamposto.GENERATORE, v): giro.merge(t.reachable(v, 999, senza)); giro[v] = v
		if s.has(c) == dentro.all(func(i: Vector2i) -> bool: return giro.has(i)): giuste = false; print("  diversa: ", c)
	ok("all'Avamposto il conto veloce da lo stesso risultato di quello casella per casella", giuste)
	ok("si costruisce quasi ovunque: %d caselle, %d da lasciare libere (%.1f ms)" % [libere, s.size(), ms], libere > 250)
	var chi: Array[Vector2i] = [Vector2i(17, 12)]; m.set_seen(chi, true); var viste := m._fog_goal.count(1.0)
	m.scoperta = true; ok("di giorno si vede tutta la mappa", viste < m._fog_goal.size() and m._fog_goal.count(1.0) == m._fog_goal.size())
	m.set_seen(chi); ok("e resta scoperta anche se la squadra si muove", m._fog_goal.count(1.0) == m._fog_goal.size())
	m.scoperta = false; ok("di notte torna solo quello che vede la squadra", m._fog_goal.count(1.0) == viste)
	# di notte la vista si calcola un pezzetto per quadro: alla fine deve dare le stesse caselle del conto tutto intero
	var altri: Array[Vector2i] = [Vector2i(14, 10), Vector2i(24, 9), Vector2i(3, 2)]; m.set_seen(altri, true); var intera := m._fog_goal.duplicate(); m.set_seen(chi, true); m.set_seen(altri)
	var giri := 0
	while giri < 5000 and not (m._domanda.is_empty() and m._conto.is_empty()): m._guarda_un_po(50); giri += 1
	ok("la vista a pezzetti (%d) e uguale a quella intera" % giri, giri > 1 and m._fog_goal == intera)
	var v := CaviCorrente.new(); root.add_child(v); var g := MappaAvamposto.GENERATORE; var a := g - Vector2i(5, 0); var u := a - Vector2i(4, 0); var sola := Vector2i(2, 11)
	v.mostra(ReteCorrente.rete(g, true, [a], [u, sola]), g, [a], [u, sola]); v._process(0.1)
	ok("un cavo per chi e acceso, una spia per tutti, rossa per chi e al buio", v.cavi.size() == 2 and v.spie.size() == 3 and v.spie[sola].material_override == v._rosso and v.spie[u].material_override == v._verde)
	v.mostra(ReteCorrente.rete(g, true, [], [u, sola]), g, [], [u, sola]); ok("tolto il ripetitore spariscono i cavi", v.cavi.is_empty() and v.spie.size() == 2)
	v.free(); m.free()
