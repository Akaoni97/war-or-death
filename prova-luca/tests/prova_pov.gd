extends SceneTree
## La vista POV nelle partite vere: si entra e si esce, tutto torna com'era, nessun ordine parte, i nemici nascosti restano nascosti. Argomenti: le scene da provare.
const SCENE := ["partita", "partita_coop", "partita_zombie", "partita_incursione", "partita_difendi", "partita_estrazione", "partita_banca", "partita_campagna"]
var bad := 0
func ok(n: String, v: bool) -> void:
	print("OK      " if v else "ERRORE  ", n)
	if not v: bad += 1
func _init() -> void: _tutte.call_deferred()
func tasto(k: Key) -> void: var e := InputEventKey.new(); e.keycode = k; e.pressed = true; root.push_input(e, true)
func aspetta(quando: Callable, giri := 3000) -> bool:
	var t := 0
	while not quando.call() and t < giri: t += 1; await process_frame
	return t < giri
func _tutte() -> void:
	Impostazioni.percorso = "user://prova_pov.cfg"; Carriera.file = "user://prova_pov_carriera.cfg"; Armadio.cartella = "user://prova_pov/"; await process_frame; seed(4)
	var quali := OS.get_cmdline_user_args()
	for n: String in (quali if not quali.is_empty() else PackedStringArray(SCENE)): await _una(n)
	for f in ["user://prova_pov.cfg", "user://prova_pov_carriera.cfg"]: DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	print("Errori: %d" % bad); quit(1 if bad > 0 else 0)
func _strati(g: Node) -> Array: return g.find_children("*", "GeometryInstance3D", true, false).map(func(x: GeometryInstance3D) -> Array: return [x.layers, x.cast_shadow])
func _una(n: String) -> void:
	root.get_node("Musica").pending = 1; var g: Node = load("res://partita/%s.tscn" % n).instantiate(); root.add_child(g); current_scene = g
	if not await aspetta(func() -> bool: return g.battle != null and not g.cover.visible and not g.busy): ok(n + ": la partita comincia", false); g.queue_free(); return
	for i in 10: await process_frame
	if "storia" in g and g.storia.is_visible_in_tree():
		g._select(g.battle.living(g.viewer)[0].id); ok(n + ": sotto alla storia la POV non parte", not g.rig.pov.entra()); tasto(KEY_SPACE); for i in 3: await process_frame
	var r: CameraTavolo = g.rig; var v := r.pov; g._select(g.battle.living(g.viewer)[0].id); await process_frame
	var prima := [r.goal, r.dist, r.yaw, r.pitch, r.cam.fov, r.cam.near, g.ui.visible, g.select_ring.layers, Input.mouse_mode]; var strati := []; for p in g.pieces: strati.append(_strati(p))
	var stato: Array = g.battle.units.map(func(u: Unit) -> Array: return [u.cell, u.hp, u.ap]); var nascosti: Array = g.pieces.map(func(p: Node3D) -> bool: return p.visible); var versi: Array = g.pieces.map(func(p: Node3D) -> Variant: return p.verso)
	tasto(KEY_F5); await process_frame; var q: Pedina = g.pieces[g.selected]
	ok(n + ": F5 entra negli occhi di chi e scelto", v.attiva and not g.ui.visible and v.chi == g.selected and r.cam.global_position.distance_to(q.global_position + Vector3(0, 1.1, 0)) < 0.4)
	if not v.attiva: g.queue_free(); await process_frame; return
	ok(n + ": in mano la sua arma", v.mano.arma.nome == q.arma.nome and v.mano.is_visible_in_tree())
	var y := v._yaw; var mm := InputEventMouseMotion.new(); mm.relative = Vector2(120, 30); v._input(mm); for i in 5: await process_frame
	ok(n + ": il mouse gira la testa e non il soldato", v._yaw != y and g.pieces.map(func(p: Node3D) -> Variant: return p.verso) == versi)
	for k in [KEY_SPACE, KEY_1, KEY_G, KEY_R, KEY_X, KEY_W]: tasto(k)
	var clic := InputEventMouseButton.new(); clic.button_index = MOUSE_BUTTON_LEFT; clic.pressed = true; clic.position = Vector2(500, 400); root.push_input(clic, true); for i in 5: await process_frame
	ok(n + ": da li non parte nessun ordine", v.attiva and not g.busy and g.battle.units.map(func(u: Unit) -> Array: return [u.cell, u.hp, u.ap]) == stato)
	ok(n + ": chi era nascosto resta nascosto", g.pieces.map(func(p: Node3D) -> bool: return p.visible) == nascosti)
	var chi := v.chi; tasto(KEY_TAB); await process_frame; ok(n + ": TAB passa a un altro", v.attiva and (v.chi != chi or g.battle.living(g.viewer).size() < 2) and (g.selected == v.chi or n == "partita_coop"))   # in cooperativa a ruota si guarda ma non si sceglie
	tasto(KEY_ESCAPE); await process_frame; await process_frame
	var dopo := []; for p in g.pieces: dopo.append(_strati(p))
	ok(n + ": ESC torna al tavolo com'era", not v.attiva and [r.goal, r.dist, r.yaw, r.pitch, r.cam.fov, r.cam.near, g.ui.visible, g.select_ring.layers, Input.mouse_mode] == prima and dopo == strati and not g.map.senza_segni and not g.cover.visible)
	v.entra(); g.cover.visible = true; await process_frame; await process_frame; ok(n + ": se si apre un menu si torna fuori", not v.attiva and g.ui.visible); g.cover.visible = false
	v.entra(); var id := v.chi; g.pieces[id].die(); await process_frame; await process_frame; ok(n + ": se cade si torna fuori", not v.attiva)
	g.queue_free(); await process_frame; await process_frame
