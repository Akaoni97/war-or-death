extends "res://tests/prova_tattica_schermo.gd"
## Scegliere dove guardare quando ci si muove: regola, computer, e il gesto col mouse vero nelle modalita. Argomento facoltativo: cartella per le immagini.
const DX := Vector2i(1, 0)
const SU := Vector2i(0, -1)
const GIU := Vector2i(0, 1)
const SX := Vector2i(-1, 0)
const Q := Vector2i(10, 9)


func un(b: BattagliaTattica, i: int) -> UnitaCarte: return b.units[i]
func di(ev: Array[Dictionary], t: String) -> Array: return ev.filter(func(e: Dictionary) -> bool: return e.type == t)
func campo() -> BattagliaTattica:
	var t := TavolaCarte.new(Vector2i(24, 18)); var us: Array[Unit] = []
	for id in 10: us.append(UnitaCarte.new(id, id / 5, Unit.Role.ASSAULT, Vector2i(0, id * 2 if id < 5 else 7 + id)))
	var b := BattagliaTelecamera.new(t, us, 3, 0, []); un(b, 0).cell = Q
	for u: UnitaCarte in b.units: u.verso = DX if u.id == 0 else (SX if u.team == 0 else DX); u.mano.clear()   # gli altri guardano fuori: vede solo lui
	b._refresh_sight(); b.scoperti = [{}, {}]; b.ricordi = [{}, {}]; b._refresh_sight(); return b


func _regole() -> void:
	var b := campo(); var ev := b.apply({type = "move", unit = 0, to = Q + DX, verso = SU})
	ok("arriva e guarda dove gli si dice, gratis", un(b, 0).cell == Q + DX and un(b, 0).verso == SU and un(b, 0).ap == 1 and di(ev, "volta").size() == 1)
	b = campo(); ev = b.apply({type = "move", unit = 0, to = Q + DX}); ok("senza verso: come sempre", un(b, 0).verso == DX and di(ev, "volta").is_empty())
	b = campo(); ev = b.apply({type = "move", unit = 0, to = Q + DX, verso = DX}); ok("stesso verso della strada: niente da girare", un(b, 0).verso == DX and di(ev, "volta").is_empty())
	var bene := true
	for v: Variant in [Vector2i(1, 1), Vector2i(5, 0), Vector2i.ZERO, "su", null]: b = campo(); bene = bene and b.apply({type = "move", unit = 0, to = Q + DX, verso = v}).is_empty() and un(b, 0).cell == Q and un(b, 0).ap == 2
	ok("solo i quattro lati: il resto e rifiutato e non costa", bene)
	# scopre chi sta dalla parte scelta, e solo dopo essersi girato
	b = campo(); un(b, 5).cell = Vector2i(11, 3); un(b, 5).verso = SU; b._refresh_sight(); ev = b.apply({type = "move", unit = 0, to = Q + DX, verso = SU}); var tipi := ev.map(func(e: Dictionary) -> String: return e.type)
	ok("girandosi scopre chi e li", un(b, 5) in b.visible_enemies(0) and tipi.find("spotted") > tipi.find("volta") and tipi.find("volta") > tipi.find("step"))
	b = campo(); un(b, 5).cell = Vector2i(11, 3); un(b, 5).verso = SU; b._refresh_sight(); b.apply({type = "move", unit = 0, to = Q + DX}); ok("senza girarsi non lo vede", not un(b, 5) in b.visible_enemies(0))
	# fermato per strada: resta girato verso la strada
	b = campo(); b.trappole[Q + DX] = {team = 1, tipo = Carte.Id.CLAYMORE, celle = [Q + DX] as Array[Vector2i]}; un(b, 0).hp = 9; ev = b.apply({type = "move", unit = 0, to = Q + DX * 3, verso = SX})
	ok("fermato da una trappola: niente giro", un(b, 0).cell == Q + DX and un(b, 0).verso == DX and di(ev, "volta").is_empty())
	# guardia dalla parte scelta
	b = campo(); b.apply({type = "move", unit = 0, to = Q + DX, verso = GIU}); b.apply({type = "guard", unit = 0}); ok("poi la guardia tiene quel lato", un(b, 0).guardia and b._sorveglia(un(b, 0), Q + DX + GIU * 4) and not b._sorveglia(un(b, 0), Q + DX * 5))
	# da fermo
	b = campo(); ev = b.apply({type = "gira", unit = 0, verso = SU}); ok("da fermo: si gira, 1 azione, il tiro resta", un(b, 0).cell == Q and un(b, 0).verso == SU and un(b, 0).ap == 1 and not un(b, 0).has_shot and di(ev, "volta").size() == 1)
	b = campo(); ok("guarda gia di la: rifiutato e non costa", b.apply({type = "gira", unit = 0, verso = DX}).is_empty() and un(b, 0).ap == 2)
	bene = true
	for v: Variant in [Vector2i(1, 1), Vector2i.ZERO, "su", null]: bene = bene and b.apply({type = "gira", unit = 0, verso = v}).is_empty() and un(b, 0).ap == 2
	un(b, 0).ap = 0; ok("lati inventati, senza azioni o del nemico: rifiutati", bene and b.apply({type = "gira", unit = 0, verso = SU}).is_empty() and b.apply({type = "gira", unit = 5, verso = SU}).is_empty())
	b = campo(); un(b, 5).cell = Vector2i(10, 3); un(b, 5).verso = SU; b._refresh_sight(); ev = b.apply({type = "gira", unit = 0, verso = SU}); ok("girandosi da fermo scopre chi e li", un(b, 5) in b.visible_enemies(0) and not di(ev, "spotted").is_empty())
	# computer
	b = campo(); un(b, 5).cell = Vector2i(11, 3); un(b, 5).verso = GIU; un(b, 1).cell = Vector2i(11, 5); un(b, 1).verso = SU; b._refresh_sight()
	ok("il computer si gira verso chi vede la squadra", CpuVerso.scegli(b, {type = "move", unit = 0, to = Q + DX}).get("verso") == SU)
	b = campo(); ok("il computer non inventa: se non sa di nessuno, come sempre", not CpuVerso.scegli(b, {type = "move", unit = 0, to = Q + DX}).has("verso"))
	ok("e tocca solo i movimenti", CpuVerso.scegli(b, {type = "end_turn"}) == {type = "end_turn"})


## Preme sulla casella, porta il mouse di la, e se serve lascia.
func premi(p: Vector2, giu: bool, tasto_ := MOUSE_BUTTON_LEFT) -> void:
	var e := InputEventMouseButton.new(); e.button_index = tasto_; e.pressed = giu; e.position = p; e.global_position = p; root.push_input(e, true); await process_frame
func porta(p: Vector2) -> void:
	var m := InputEventMouseMotion.new(); m.position = p; m.global_position = p; m.button_mask = MOUSE_BUTTON_MASK_LEFT; root.push_input(m, true); await process_frame
func verso(c: Vector2i, d: Vector2i, quanto := 2.0) -> Vector2: return g.rig.cam.unproject_position(Mappa.at(c) + Vector3(d.x, 0, d.y) * quanto)
func apre(c: Vector2i) -> void: await move(cell(c)); await premi(cell(c), true)
func aspetta(s: float) -> void: var t: float = g._ora; while g._ora - t < s: await process_frame


func _scena() -> void:
	Impostazioni.percorso = "user://prova_impostazioni.cfg"; g = load("res://partita/partita.tscn").instantiate(); Engine.time_scale = 6.0; root.add_child(g); if out != "": root.scaling_3d_scale = 1.0; RenderingServer.render_loop_enabled = false
	Engine.max_fps = 0; for i in 3: await process_frame
	var b := await prepara(); var a := un(b, 1); var c := Vector2i(9, 9)
	ok("suggerimento sulla casella", g.reach.has(c)); await move(cell(c)); ok("  " + g.info.text, "TIENI PREMUTO" in g.info.text)
	var vista: Vector3 = g.rig.goal
	for d: Vector2i in Board.DIRS:
		b = await prepara(); a = un(b, 1); await apre(c); await porta(verso(c, d, 1.0)); await porta(verso(c, d)); await aspetta(0.6)
		var visto: bool = g.ventaglio.aperto and g.ventaglio.verso == d and g.ventaglio.sagoma.verso == d and a.cell != c; await snap("lato_%d_%d" % [d.x, d.y])
		vista = g.rig.goal; await premi(verso(c, d), false); await calm()
		ok("trascino verso %s: ventaglio, arriva, guarda di la" % d, visto and a.cell == c and a.verso == d and g.pieces[1].verso == d and a.ap == 1 and not g.ventaglio.aperto and uguali())
	# da fermo, partendo dall'operatore scelto
	b = await prepara(); a = un(b, 1); var qui := a.cell; await move(cell(qui)); ok("  " + g.info.text, "da fermo" in g.info.text); await premi(cell(qui), true); await porta(verso(qui, SU, 1.0)); await porta(verso(qui, SU)); await aspetta(0.6)
	var gira_: bool = g.ventaglio.aperto and g.ventaglio.sagoma == null and g.pieces[1].verso == SU and a.verso == DX; ok("  " + g.info.text, "1 azione" in g.info.text); await snap("fermo"); await premi(verso(qui, SU), false); await calm()
	ok("da fermo col mouse: si gira e spende 1 azione", gira_ and a.cell == qui and a.verso == SU and a.ap == 1 and g.pieces[1].verso == SU and uguali())
	b = await prepara(); a = un(b, 1); await premi(cell(qui), true); await porta(verso(qui, SU)); await tasto(KEY_ESCAPE); await premi(verso(qui, SU), false); await calm(); ok("Esc: torna com'era", a.verso == DX and a.ap == 2 and g.pieces[1].verso == DX and not g.cover.visible)
	await premi(cell(qui), true); await porta(verso(qui, DX)); await premi(verso(qui, DX), false); await calm(); ok("verso dove guarda gia: non spende", a.ap == 2 and a.verso == DX and not g.ventaglio.aperto)
	await click(cell(qui)); await aspetta(2.5); ok("clic su di lui: niente di nuovo", a.ap == 2 and g.selected == 1)
	# clic semplice, tieni e lascia, ripensarci
	b = await prepara(); a = un(b, 1); await click(cell(c)); await calm(); ok("clic e basta: come sempre", a.cell == c and a.verso in Board.DIRS and not g.ventaglio.aperto)
	b = await prepara(); a = un(b, 1); await apre(c); await aspetta(0.3); var aperto: bool = g.ventaglio.aperto; await snap("tieni"); await premi(cell(c), false); await calm(); ok("tengo fermo: si apre, e se lascio e un clic", aperto and a.cell == c)
	b = await prepara(); a = un(b, 1); var da := a.cell; await apre(c); await porta(verso(c, SU)); await premi(verso(c, SU), true, MOUSE_BUTTON_RIGHT); await premi(verso(c, SU), false); await calm(); ok("clic destro annulla", a.cell == da and a.ap == 2 and not g.ventaglio.aperto)
	await apre(c); await porta(verso(c, SU)); await tasto(KEY_ESCAPE); await premi(verso(c, SU), false); await calm(); ok("Esc annulla e non apre la pausa", a.cell == da and a.ap == 2 and not g.cover.visible)
	# dove non si puo andare si sposta la vista, come prima
	var lontano := Vector2i(-1, -1)
	for y in g.map.dimensione.y: for x in g.map.dimensione.x: if not g.reach.has(Vector2i(x, y)) and g._mine(Vector2i(x, y)) < 0 and Rect2(300, 150, 500, 350).has_point(cell(Vector2i(x, y))): lontano = Vector2i(x, y)
	vista = g.rig.goal; await apre(lontano); await porta(cell(lontano) + Vector2(60, 0)); await porta(cell(lontano) + Vector2(120, 0)); await premi(cell(lontano) + Vector2(120, 0), false)
	ok("fuori dalle caselle azzurre il trascinamento sposta la vista", g.rig.goal != vista and a.cell == da and not g.ventaglio.aperto)
	# puntando altro il gesto non parte
	b = await prepara(); g.sopprime = true; ok("mentre si punta altro, niente ventaglio", not g._si_mira(c)); g.sopprime = false; ok("poi si", g._si_mira(c))
	ok("lato: al centro niente, sulla diagonale non balla", g.lato(Vector2(0.2, 0.1)) == Vector2i.ZERO and g.lato(Vector2(1.0, 1.1), DX) == DX and g.lato(Vector2(1.0, 1.4), DX) == GIU)
	g.queue_free(); await process_frame
	# le altre modalita: stesso gesto, stessa scena
	for nome in ["partita_zombie", "partita_difendi", "partita_incursione", "partita_coop"]:
		g = load("res://partita/%s.tscn" % nome).instantiate(); root.add_child(g); for i in 5: await process_frame
		if g.battle == null or g.cover.visible: g.start(true)
		for i in 5: await process_frame
		if "regole" in g: g.regole.visible = false   # il foglio della prima volta sta in mezzo: chi gioca lo chiude
		var fatto := false; var t0 := Time.get_ticks_msec()
		while not g._my_turn() and Time.get_ticks_msec() - t0 < 9000: await process_frame
		for id: int in Battle.IN_SQUADRA:
			if fatto or not g._my_turn(): break
			if g.battle.units[id].ap < 1 or not g.battle.units[id].is_alive(): continue
			g._select(id); g.rig.look(Mappa.at(g.battle.units[id].cell)); g.rig.dist = 18; await aspetta(1.0)
			for q: Vector2i in g.reach:
				if not g._si_mira(q) or (q - g.battle.units[id].cell).length() > 1.5 or g._pick(cell(q)) != q: continue
				var d := Vector2i.ZERO
				for x: Vector2i in Board.DIRS: if x != q - g.battle.units[id].cell: d = x
				await apre(q); await porta(verso(q, d, 1.0)); await porta(verso(q, d)); await premi(verso(q, d), false); await calm()
				fatto = g.battle.units[id].cell == q and g.battle.units[id].verso == d; break
		ok("%s: trascino e guarda di la" % nome, fatto)
		var girato := false
		for id: int in Battle.IN_SQUADRA:
			var x := g.battle.units[id] as UnitaCarte
			if girato or not g._my_turn() or x.ap < 1 or not x.is_alive(): continue
			g._select(id); g.rig.look(Mappa.at(x.cell)); await aspetta(1.0)
			if g.selected != id or not g._si_volta(x.cell) or g._pick(cell(x.cell)) != x.cell: continue
			var d := Vector2i.ZERO; var prima := x.ap
			for y: Vector2i in Board.DIRS: if not BattagliaTattica.gia_girato(x, y): d = y
			await premi(cell(x.cell), true); await porta(verso(x.cell, d, 1.0)); await porta(verso(x.cell, d)); await premi(verso(x.cell, d), false); await calm()
			girato = x.verso == d and x.ap == prima - 1
		ok("%s: si gira da fermo" % nome, girato)
		g.queue_free(); for i in 3: await process_frame


func prepara() -> BattagliaTattica:
	var b := await scena({1: Vector2i(8, 8), 2: Vector2i(5, 9), 6: Vector2i(20, 2)}); un(b, 1).ap = 2
	for u: UnitaCarte in b.units: u.verso = DX if u.team == 0 else SX
	b._refresh_sight(); g._show_side(true); g._select(1); g._refresh(); await aspetta(1.2); return b   # la camera deve essersi fermata


func _run() -> void:
	_regole(); await _scena(); print("ERRORI ", bad); quit(bad)
