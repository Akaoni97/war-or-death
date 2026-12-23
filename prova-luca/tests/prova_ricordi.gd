extends SceneTree
## godot --headless --path . -s res://tests/prova_ricordi.gd   (dopo -- una cartella: salva le immagini)
## Dove si e visto un nemico: sagoma finche non ha avuto un turno, poi punto di domanda, via quando si torna a guardare.
var bad := 0
const DX := Vector2i(1, 0)
const SX := Vector2i(-1, 0)

func ok(n: String, v: bool) -> void:
	print("OK      " if v else "ERRORE  ", n)
	if not v: bad += 1

func campo(dove := Vector2i(9, 5)) -> BattagliaTattica:
	var us: Array[Unit] = []
	for q in [[0, Unit.Role.ASSAULT, Vector2i(5, 5), DX], [0, Unit.Role.MEDIC, Vector2i(0, 0), SX], [1, Unit.Role.ASSAULT, dove, DX], [1, Unit.Role.HEAVY, Vector2i(5, 10), DX]]:
		us.append(UnitaCarte.new(us.size(), q[0], q[1], q[2]))
	var b := BattagliaTattica.new(TavolaCarte.new(Vector2i(20, 12)), us, 3)
	for i in 4: (us[i] as UnitaCarte).verso = [DX, SX, DX, DX][i]
	(us[3] as UnitaCarte).cell = Vector2i(5, 10); b.ricordi = [{}, {}]; b.scoperti = [{}, {}]; b._refresh_sight(); return b

func r(b: BattagliaTattica) -> Dictionary: return b.ricordi[0].get(2, {})
## Il soldato 0 si gira dall'altra parte e perde di vista tutti.
func girato(b: BattagliaTattica) -> void: (b.units[0] as UnitaCarte).verso = SX; b.scoperti = [{}, {}]; b._refresh_sight()

func _init() -> void: _regole(); await _schermo(); print("ERRORI ", bad); quit(bad)

func _regole() -> void:
	var b := campo(); ok("visto", b._visible[0].has(2) and r(b).cella == Vector2i(9, 5)); girato(b)
	ok("mi giro: non lo vedo, ma so che e li", not b._visible[0].has(2) and r(b) == {cella = Vector2i(9, 5), certo = true})
	b.apply({type = "end_turn"}); ok("comincia il suo turno: non si sa piu", r(b) == {cella = Vector2i(9, 5), certo = false})
	var fermo := campo(); girato(fermo); fermo.apply({type = "end_turn"}); fermo.apply({type = "end_turn"})
	b.apply({type = "move", unit = 2, to = Vector2i(11, 5)}); b.apply({type = "end_turn"}); ok("mosso o fermo, il segno e identico: non fa la spia", r(b) == r(fermo) and b.units[2].cell != fermo.units[2].cell)
	(b.units[0] as UnitaCarte).verso = DX; b.units[2].cell = Vector2i(5, 11); b._refresh_sight(); ok("torno a guardare e non c'e: il segno sparisce", r(b).is_empty())
	(fermo.units[0] as UnitaCarte).verso = DX; fermo._refresh_sight(); ok("torno a guardare e c'e ancora: di nuovo certo", r(fermo).certo and fermo._visible[0].has(2))
	b = campo(); b.apply({type = "end_turn"}); (b.units[0] as UnitaCarte).verso = DX; b.scoperti = [{}, {}]; (b.units[2] as UnitaCarte).cell = Vector2i(6, 6); b._refresh_sight(); (b.units[2] as UnitaCarte).cell = Vector2i(3, 9); b._refresh_sight()
	ok("esce di vista nel suo turno: subito il dubbio, dove l'ho visto l'ultima volta", r(b) == {cella = Vector2i(6, 6), certo = false, uscito = true})
	b.apply({type = "end_turn"}); ok("il segno c'e per tutto il mio turno", not r(b).is_empty()); b.apply({type = "end_turn"}); ok("poi via: li si vede che non c'e nessuno", r(b).is_empty())
	b = campo(); girato(b); b.units[2].hp = 0; b._refresh_sight(); ok("a terra: nessun segno", r(b).is_empty()); ok("mai visto: nessun segno", not b.ricordi[0].has(3))

func _schermo() -> void:
	var a := OS.get_cmdline_user_args(); await process_frame; Impostazioni.percorso = "user://prova_impostazioni.cfg"
	var g: Node = load("res://partita/partita.tscn").instantiate(); root.add_child(g); await process_frame; g.start(true); await create_timer(0.4).timeout
	var us: Array = g.battle.units; var via := [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0)]
	for i in range(1, 5): us[i].cell = via[i - 1]; us[i].verso = Vector2i(0, -1)
	for i in range(7, 10): us[i].cell = Vector2i(23, i)
	for q in [[us[0], Vector2i(9, 8), DX], [us[5], Vector2i(12, 7), DX], [us[6], Vector2i(13, 9), DX]]: q[0].cell = q[1]; q[0].verso = q[2]
	for p in g.pieces: p.cell = us[p.unit_id].cell; p.position = Mappa.at(p.cell)
	for q in g.battle.ricordi + g.battle.scoperti: q.clear()
	g.battle._refresh_sight(); g._show_side(true); g._select(0); ok("chi si vede non ha segno", g.segnati().is_empty() and g.pieces[5].visible)
	us[0].verso = SX
	for q in g.battle.scoperti: q.clear()
	g.battle._refresh_sight(); g.battle.ricordi[0][6].certo = false; g._show_side(true); g._select(0); g.rig.goal = Vector3(11, 0, 8)
	ok("chi non si vede piu ce l'ha", g.segnati().size() == 2 and not g.pieces[5].visible); g.hover = us[5].cell; g._refresh(); ok("e lo spiega: " + g.info.text, "MEDICO" in g.info.text and "non si è ancora mosso" in g.info.text)
	if not a.is_empty():
		us[1].cell = Vector2i(8, 10); us[2].cell = Vector2i(7, 6); us[1].ap = 1; us[2].ap = 0
		for i in [1, 2]: g.pieces[i].cell = us[i].cell; g.pieces[i].position = Mappa.at(us[i].cell)
		for i in 25: await process_frame
		g.hover = us[5].cell; g._refresh(); await process_frame; root.get_texture().get_image().save_png(a[0] + "/ricordi.png")
	g.start(true); ok("partita nuova: memoria vuota", g.segnati().is_empty()); g.queue_free()
