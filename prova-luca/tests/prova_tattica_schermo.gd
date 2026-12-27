extends SceneTree
## Le meccaniche di battaglia_tattica.gd attraverso la scena, coi click veri. Argomento facoltativo: cartella per le immagini.
var g: Node; var out := ""; var bad := 0
const I := Carte.Id
func _init() -> void:
	var a := OS.get_cmdline_user_args(); out = a[0] if a.size() > 0 else ""; _run()
func snap(n: String) -> void:
	if out == "": return
	for i in 60: await process_frame
	RenderingServer.render_loop_enabled = true; for i in 3: await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [out, n]); RenderingServer.render_loop_enabled = false
func move(p: Vector2) -> void: var m := InputEventMouseMotion.new(); m.position = p; m.global_position = p; root.push_input(m, true); await process_frame
func click(p: Vector2) -> void:
	await move(p)
	for d in [true, false]: var b := InputEventMouseButton.new(); b.button_index = MOUSE_BUTTON_LEFT; b.pressed = d; b.position = p; b.global_position = p; root.push_input(b, true); await process_frame
func tasto(k: Key) -> void: var e := InputEventKey.new(); e.keycode = k; e.pressed = true; root.push_input(e, true); await process_frame
func ctr(c: Control) -> Vector2: return c.get_global_rect().get_center()
func cell(c: Vector2i) -> Vector2: return g.rig.cam.unproject_position(Mappa.at(c))
func calm() -> void: while g.busy and not g.cover.visible: await process_frame
func ok(n: String, v: bool) -> void:
	print("OK      " if v else "ERRORE  ", n)
	if not v: bad += 1
func uguali() -> bool: return g.pieces.all(func(p: Pedina) -> bool: var u: UnitaCarte = g.battle.units[p.unit_id]; return p.hp == u.hp and g.scudi[u.id] == u.scudo and (p.cell == u.cell or not u.is_alive()))
func cose(tipo: String) -> int: return g.terreno.cose.keys().filter(func(k: Array) -> bool: return k[0] == tipo).size()
func scena(posti: Dictionary, chi := 1, centro := Vector3(10, 0, 8)) -> BattagliaTattica:
	g.start(true); var b: BattagliaTattica = g.battle
	for i in posti: b.units[i].cell = posti[i]
	for u: UnitaCarte in b.units: u.verso = Vector2i.ZERO   # qui si provano le altre regole: vista tutto intorno
	for u: UnitaCarte in b.units: u.mano.clear()
	b._refresh_sight()
	for p in g.pieces: p.cell = b.units[p.unit_id].cell; p.position = Mappa.at(p.cell); p.rest(g.map.board)
	g._show_side(true); g._select(chi); g.rig.look(centro); g.rig.dist = 18
	for i in 60: await process_frame
	return b
func _run() -> void:
	Impostazioni.percorso = "user://prova_impostazioni.cfg"; g = load("res://partita/partita.tscn").instantiate(); g.get_script().file = "user://prova_ferita.cfg"; DirAccess.remove_absolute(ProjectSettings.globalize_path("user://prova_ferita.cfg"))
	Engine.time_scale = 6.0; root.add_child(g); if out != "": root.scaling_3d_scale = 0.6; RenderingServer.render_loop_enabled = false   # si disegna solo per le foto
	Engine.max_fps = 0; for i in 3: await process_frame
	var b := await scena({1: Vector2i(9, 8), 2: Vector2i(9, 6), 3: Vector2i(8, 8), 6: Vector2i(11, 7), 7: Vector2i(12, 6)}); var a := b.units[1] as UnitaCarte
	ok("nessuna arma inventata col mouse fuori mappa", not "ARMA" in g.info.text)
	ok("pulsanti: guardia e sopprimi si, benda no", not g.tasti[0].disabled and not g.tasti[1].disabled and g.tasti[2].disabled); await snap("1_pulsanti")
	await tasto(KEY_R); ok("R: scegli chi sopprimere", g.sopprime); await move(cell(b.units[6].cell)); ok("anteprima: " + g.info.text, "SOPPRIMI" in g.info.text); await click(cell(b.units[6].cell)); await calm(); ok("soppresso col click", (b.units[6] as UnitaCarte).soppresso and a.has_shot and uguali())
	g._select(2); await click(ctr(g.tasti[0])); await calm(); ok("guardia col pulsante", (b.units[2] as UnitaCarte).guardia); await snap("2_soppresso_e_guardia")
	# carte a terra
	b = await scena({1: Vector2i(9, 8), 2: Vector2i(9, 10), 3: Vector2i(6, 8)}, 1); a = b.units[1]; a.mano = [I.CLAYMORE, I.FILO, I.MOLOTOV] as Array[int]; a.ap = 9; g._refresh()
	await click(ctr(g.mano[0])); await click(cell(Vector2i(10, 9))); await calm(); ok("claymore piazzata", cose("claymore") == 1 and b.trappole.has(Vector2i(10, 9)))
	await click(ctr(g.mano[0])); await move(cell(Vector2i(8, 8))); await snap("3_filo_anteprima"); await click(cell(Vector2i(8, 8))); await calm(); ok("filo teso", cose("filo") == 1)
	b.trappole[Vector2i(9, 7)] = {team = 1, tipo = I.CLAYMORE, celle = [Vector2i(9, 7)] as Array[Vector2i]}; b.trappole_note[0][Vector2i(9, 7)] = true; b.zaini[Vector2i(10, 8)] = [I.KIT, I.MIRA]; b.zaini_noti[0][Vector2i(10, 8)] = true; b.arma_cella = Vector2i(11, 9); b.arma_colpi = 3; b.rumori[0][Vector2i(12, 7)] = 7; g._terreno(); g._refresh()
	await click(ctr(g.mano[0])); await move(cell(Vector2i(13, 8))); await click(cell(Vector2i(13, 8))); await calm(); ok("molotov: fuoco sulla mappa", cose("fuoco") == (b.board as TavolaCarte).fuoco.size() and cose("fuoco") >= 6)
	await move(cell(Vector2i(10, 8))); ok("anteprima: " + g.info.text, "ZAINO" in g.info.text); await snap("4_terreno")
	await click(cell(Vector2i(10, 8))); await calm(); ok("carta presa dallo zaino col click", a.mano == [I.MIRA]); await click(cell(Vector2i(9, 7))); await calm(); ok("trappola nemica disinnescata col click", not b.trappole.has(Vector2i(9, 7)) and cose("claymore") == 1)
	# trappola che scatta, ferita, spiegazione
	b.trappole[Vector2i(9, 9)] = {team = 1, tipo = I.CLAYMORE, celle = [Vector2i(9, 9)] as Array[Vector2i]}; g._select(1); var vita := a.hp; await g._act({type = "move", unit = 1, to = Vector2i(9, 9)}); ok("claymore nemica: vita sullo schermo giusta", a.hp == vita - Carte.CLAYMORE_DANNO and uguali())
	# il filo esplode: chi e nella zona perde vita e vola via, anche sullo schermo
	b.units[1].cell = Vector2i(11, 10); g.pieces[1].cell = Vector2i(11, 10); g.pieces[1].position = Mappa.at(Vector2i(11, 10)); a.hp = a.max_hp; a.scudo = 0; g.pieces[1].hp = a.hp; g.scudi[1] = 0; a.ap = 2; b._refresh_sight()
	var filo: Array[Vector2i] = [Vector2i(11, 9), Vector2i(12, 9), Vector2i(10, 9)]; for c in filo: b.trappole[c] = {team = 1, tipo = I.FILO, celle = filo}
	g._select(1); await g._act({type = "move", unit = 1, to = Vector2i(11, 9)}); ok("filo nemico: scoppia, vita e posto giusti sullo schermo", a.hp <= a.max_hp - 2 and not filo.any(func(c: Vector2i) -> bool: return b.trappole.has(c)) and uguali()); a.sangue = 0
	a.sangue = 3; await g._play([{type = "bleed", unit = 1, seen_by = [0, 1]}] as Array[Dictionary]); g._refresh(); for i in 4: await process_frame
	ok("prima ferita: c'e la spiegazione", g.spiega.visible); await snap("5_ferita")
	ok("la benda si accende", not g.tasti[2].disabled); await click(ctr(g.spiega.get_child(0).get_child(-1))); ok("HO CAPITO la chiude", not g.spiega.visible); await g._play([{type = "bleed", unit = 1, seen_by = [0, 1]}] as Array[Dictionary]); ok("e non torna piu", not g.spiega.visible)
	await tasto(KEY_B); await calm(); ok("B: ferita chiusa", a.sangue == 0)
	# barile e barricata
	b = await scena({1: Vector2i(7, 7), 2: Vector2i(9, 6), 6: Vector2i(8, 6), 3: Vector2i(5, 7)}, 2, Vector3(7, 0, 6)); a = b.units[2]; var barile := Vector2i(7, 5); ok("barile vicino", b.board.barili.has(barile)); await move(cell(barile)); ok("anteprima: " + g.info.text, "BARILE" in g.info.text); await snap("6_barile")
	for k in 12: if b.board.barili.has(barile): a.ap = 2; a.has_shot = false; g._select(2); await click(cell(barile)); await click(g.scelte[0].get_global_rect().get_center() if g._aperta() else cell(barile)); await calm()   # si sceglie FAI SALTARE
	ok("barile esploso, modello via", not b.board.barili.has(barile) and not g.map.barili_vista[barile].visible and uguali()); await snap("7_dopo_il_barile"); g.start(true); ok("nuova partita: barile al suo posto, terreno pulito", g.map.barili_vista[barile].visible and g.terreno.cose.is_empty())
	var da := Vector2i(-1, -1); var a2 := da; var tav := g.map.board as TavolaCarte
	for y in 18: for x in 24: for d in Board.DIRS: if da.x < 0 and absi(x - 9) < 5 and not tav.varco(Vector2i(x, y), Vector2i(x, y) + d, 2).is_empty() and tav.varco(Vector2i(x, y), Vector2i(x, y) + d, 2).size() == 2: da = Vector2i(x, y); a2 = da + d
	b = await scena({1: da}, 1, Mappa.at(da)); a = b.units[1]; a.mano = [I.BARRICATA] as Array[int]; g._refresh(); await click(ctr(g.mano[0])); await move(cell(a2)); await click(cell(a2)); await calm(); ok("barricata in %s verso %s" % [da, a2], cose("barricata") == 1 and g.map.board.has_wall(da, a2)); await snap("8_barricata")
	a.ap = 2; g._select(1); if not g.reach.has(a2): await click(cell(a2)); await calm(); ok("sfondata col click", cose("barricata") == 0 and a.ap == 0)
	# in due al computer: cio che succede passando il turno arriva a schermo
	g.start(false); b = g.battle; b.units[6].sangue = 2; var hp: int = b.units[6].hp; g.end_turn(); await process_frame; g.cover_box.get_children().filter(func(c: Node) -> bool: return c is Button and not c.is_queued_for_deletion())[0].pressed.emit(); await process_frame; ok("a due: il sangue perso si vede", b.units[6].hp == hp - 1 and uguali())
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://prova_ferita.cfg")); print("ERRORI ", bad); quit(bad)
