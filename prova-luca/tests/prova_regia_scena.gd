extends SceneTree
## La regia (F6 a mano, F7 automatica) nelle partite vere, una modalita dopo l'altra: entra, esce, rimette tutto com'era e segue chi corre.
const SCENE := ["partita", "partita_coop", "partita_zombie", "partita_incursione", "partita_difendi", "partita_estrazione", "partita_banca"]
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
	Impostazioni.percorso = "user://prova_impostazioni.cfg"; Carriera.file = "user://prova_carriera_regia.cfg"; Armadio.cartella = "user://prova_regia/"; await process_frame; seed(4)
	for n: String in SCENE: await _una(n)
	for f in ["user://prova_impostazioni.cfg", "user://prova_carriera_regia.cfg"]: DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	print("Errori: %d" % bad); quit(1 if bad > 0 else 0)
func _una(n: String) -> void:
	root.get_node("Musica").pending = 1; var g: Node = load("res://partita/%s.tscn" % n).instantiate(); root.add_child(g); current_scene = g
	if not await aspetta(func() -> bool: return g.battle != null and not g.cover.visible and not g.busy): ok(n + ": la partita comincia", false); g.queue_free(); return
	for i in 10: await process_frame
	var r: CameraTavolo = g.rig; var prima := [r.goal, r.dist, r.yaw, r.pitch, g.ui.visible, g.select_ring.layers]
	tasto(KEY_F6); var dentro: bool = r._regia.attiva and not g.ui.visible
	r.look(Vector3(3, 0, 3)); tasto(KEY_P); for i in 12: await process_frame
	var gira: bool = r.yaw != prima[2]; tasto(KEY_ESCAPE); await process_frame
	ok(n + ": F6 entra, gira e rimette tutto", dentro and gira and not r._regia.attiva and g.ui.visible and [r.goal, r.dist, r.yaw, r.pitch, g.ui.visible, g.select_ring.layers] == prima and not g.cover.visible)
	if "apertura" in g: g.apertura.attiva = true; tasto(KEY_F6); var no: bool = not r._regia.attiva; g.apertura.attiva = false; ok(n + ": niente F6 mentre si apre una cassa", no)
	tasto(KEY_F7); ok(n + ": F7 si accende e lascia i comandi", r._auto_reel.attiva and g.ui.visible)
	var u: Unit = null; var dove := Vector2i(-1, -1)
	for x: Unit in g.battle.living(0):
		if x.ap < 1 or g.pieces[x.id]._corre: continue
		for c: Vector2i in g.battle.reachable(x):
			if (c - x.cell).length() >= 2.0: u = x; dove = c; break
		if u != null: break
	if u == null: print("        %s: nessuno puo correre subito" % n)
	else:
		var visto := [false, false]; g._select(u.id); g._act({type = "move", unit = u.id, to = dove})
		await aspetta(func() -> bool: visto[0] = visto[0] or r._auto_reel.scena == "run"; visto[1] = visto[1] or not g.ui.visible; return not g.busy)
		await aspetta(func() -> bool: return r._auto_reel._peso == 0.0, 600)
		ok(n + ": F7 segue chi corre, poi torna l'HUD %s" % str(visto), visto[0] and visto[1] and g.ui.visible and not r._auto_reel._applicata)
	tasto(KEY_F7); await process_frame; ok(n + ": F7 si spegne", not r._auto_reel.attiva and g.ui.visible and r.cam.current)
	g.queue_free(); await process_frame; await process_frame
