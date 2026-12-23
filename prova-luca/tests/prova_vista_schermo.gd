extends "res://tests/prova_tattica_schermo.gd"
## La vista in avanti attraverso la scena, col tasto e coi click. Argomento facoltativo: cartella per le immagini.
func nebbia(c: Vector2i) -> bool: return g.map._fog_goal[c.y * g.map.dimensione.x + c.x] > 0.5
func giusta() -> bool:
	for y in g.map.dimensione.y: for x in g.map.dimensione.x: if nebbia(Vector2i(x, y)) != g.battle._vede(0, Vector2i(x, y)): return false
	return true
func chiare() -> int: return Array(g.map._fog_goal).count(1.0)
func _run() -> void:
	Impostazioni.percorso = "user://prova_impostazioni.cfg"; g = load("res://partita/partita.tscn").instantiate(); Engine.time_scale = 6.0; root.add_child(g); if out != "": root.scaling_3d_scale = 0.6; RenderingServer.render_loop_enabled = false
	Engine.max_fps = 0; for i in 3: await process_frame
	var b := await scena({1: Vector2i(9, 8), 6: Vector2i(13, 8), 7: Vector2i(9, 13)}); var a := b.units[1] as UnitaCarte; await snap("0_prima_tutto_intorno")
	for u: UnitaCarte in b.units: u.verso = Vector2i.RIGHT if u.team == 0 else Vector2i.LEFT
	b._refresh_sight(); g._show_side(true); g._select(1); g.rig.look(Vector3(10, 0, 8)); await process_frame
	var prima := chiare(); ok("nebbia uguale a quello che dicono le regole (%d caselle)" % prima, giusta() and nebbia(Vector2i(12, 8)))
	ok("pezzo girato come nelle regole", g.pieces[1].verso == a.verso); ok("pulsante acceso", not g.tasti[3].disabled); await snap("1_cono")
	await move(ctr(g.tasti[3])); ok("spiegazione: " + g.info.text, "GUARDATI" in g.info.text); await tasto(KEY_V); await calm()
	ok("V: 1 azione, vista tutto intorno", a.attorno and a.ap == 1 and giusta() and chiare() > prima and g.tasti[3].disabled and uguali()); await snap("2_attorno")
	var dove := Vector2i(9, 7); await click(cell(dove)); await calm(); ok("dopo il passo guarda avanti", a.cell == dove and a.verso == Vector2i.UP and g.pieces[1].verso == Vector2i.UP and giusta()); await snap("3_dopo_il_passo")
	for p in g.pieces: if p.visible != (b.units[p.unit_id].is_alive() and (Battle.lato(p.unit_id) == 0 or b.visible_enemies(0).has(b.units[p.unit_id]))): ok("pezzo %d visibile come nelle regole" % p.unit_id, false)
	# partita vera: dalla partenza
	g.start(true); for i in 5: await process_frame
	ok("inizio partita: nessuno in vista, tutti girati", g.battle.visible_enemies(0).is_empty() and g.pieces.all(func(p: Pedina) -> bool: return p.verso == g.battle.units[p.unit_id].verso)); await snap("4_partenza")
	print("ERRORI ", bad); quit(bad)
