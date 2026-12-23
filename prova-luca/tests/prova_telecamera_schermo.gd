extends "res://tests/prova_vista_schermo.gd"
## La telecamera attraverso la scena, col tasto e coi click. Argomento facoltativo: cartella per le immagini.
const T := 4
func _run() -> void:
	Impostazioni.percorso = "user://prova_impostazioni.cfg"; g = load("res://partita/partita.tscn").instantiate(); Engine.time_scale = 6.0; root.add_child(g); if out != "": root.scaling_3d_scale = 0.6; RenderingServer.render_loop_enabled = false
	Engine.max_fps = 0; for i in 3: await process_frame
	g.start(true); ok("senza Esploratore niente tasto", not g.tasti[T].visible); Libreria.blu = [Unit.Role.MEDIC, Unit.Role.ASSAULT, Unit.Role.ENGINEER, Unit.Role.HEAVY, Unit.Role.SCOUT]; g.start(true); for i in 5: await process_frame
	ok("con lui si", g.tasti[T].visible)
	g.hover = BattagliaTattica.NESSUNA; g._refresh(); ok("nessuna telecamera inventata col mouse fuori mappa", not "elecamera" in g.info.text); ok("cinque schede e dieci pezzi", g.cards.size() == 5 and g.pieces.size() == 10); await snap("0_partenza")
	var b := await scena({4: Vector2i(9, 8), 1: Vector2i(7, 8), 6: Vector2i(13, 8)}, 4) as BattagliaTelecamera; var u := b.units[4] as UnitaCarte
	for x: UnitaCarte in b.units: x.verso = Vector2i.LEFT if x.team == 0 else Vector2i.RIGHT
	b.scoperti = [{}, {}]; b._refresh_sight(); g._show_side(true); g._select(4); await process_frame
	ok("tasto acceso solo per l'Esploratore", not g.tasti[T].disabled); g._select(1); ok("spento per gli altri", g.tasti[T].disabled); await tasto(KEY_5); ok("5 sceglie l'Esploratore", g.selected == 4)
	ok("scheda: ce l'ha", g._scheda(u).nota == "TELECAMERA"); await move(ctr(g.tasti[T])); ok("spiegazione: " + g.info.text, "TELECAMERA" in g.info.text); await snap("1_tasto")
	await click(ctr(g.tasti[T])); ok("scegli la casella", g.fase == g.Fase.DOVE); await move(cell(Vector2i(9, 7))); await snap("2_dove"); await tasto(KEY_ESCAPE); ok("Esc annulla", g.fase == g.Fase.NIENTE and not g.cover.visible)
	await tasto(KEY_T); await click(cell(Vector2i(9, 7))); ok("poi il verso", g.fase == g.Fase.VERSO); await move(cell(Vector2i(12, 7))); await snap("3_verso")
	var prima := chiare(); ok("nemico non ancora in vista", not g.pieces[6].visible); await click(cell(Vector2i(12, 7))); await calm()
	ok("piazzata: 1 azione, un modello a terra", u.ap == 1 and b.camere[0] == {cella = Vector2i(9, 7), verso = Vector2i.RIGHT} and cose("camera") == 1 and uguali())
	ok("la nebbia si apre dove guarda (%d -> %d) e dice quello che dicono le regole" % [prima, chiare()], chiare() > prima and giusta()); ok("il nemico davanti a lei si vede", g.pieces[6].visible and b.visible_enemies(0).has(b.units[6])); ok("scheda: piazzata", g._scheda(u).nota == "PIAZZATA"); await snap("4_piazzata")
	await move(cell(Vector2i(9, 7))); ok("mouse sopra: " + g.info.text, "RIPRENDI" in g.info.text); await click(cell(Vector2i(9, 7))); await calm(); ok("ripresa col click", u.ap == 0 and b.camere[0].is_empty() and cose("camera") == 0 and giusta())
	# una nemica
	b = await scena({1: Vector2i(9, 8), 9: Vector2i(20, 3)}, 1) as BattagliaTelecamera; b.camere[1] = {cella = Vector2i(11, 8), verso = Vector2i.LEFT}; b._refresh_sight(); g._terreno(); g._select(1); await process_frame
	ok("quella nemica in vista ha il suo modello", cose("camera") == 1); await move(cell(Vector2i(11, 8))); ok("mouse sopra: " + g.info.text, "SPARA ALLA TELECAMERA" in g.info.text); await snap("5_nemica")
	for k in 40: if b.perse[1]: break
	else: (b.units[1] as UnitaCarte).ap = 2; b.units[1].has_shot = false; g._select(1); await click(cell(Vector2i(11, 8))); await calm()
	ok("distrutta coi click", b.perse[1] and b.camere[1].is_empty() and cose("camera") == 0); await snap("6_distrutta")
	var buia := Vector2i(20, 12)
	for y in g.map.dimensione.y: for x in g.map.dimensione.x: if b.board.is_walkable(Vector2i(x, y)) and not b._vede(0, Vector2i(x, y)): buia = Vector2i(x, y)
	b.camere[1] = {cella = buia, verso = Vector2i.LEFT}; b._refresh_sight(); g._terreno(); ok("quella che non si vede non si disegna", cose("camera") == 0)
	print("ERRORI ", bad); quit(bad)
