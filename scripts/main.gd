extends Node3D
## WAR OR DEATH - passo 2: vista, input mouse, HUD e CPU minima.
## Camera rig, overlay targhette e nebbia sul pavimento raccolti da
## claude/vista (Claude) e integrati da Kael 21/12/2026.
## Collega i pezzi e basta: ogni regola vive in scripts/rules/ (Battle.apply),
## umano e CPU passano dalla stessa porta. La vista mostra solo cio che la
## squadra di vista puo conoscere (nebbia di guerra rispettata).

const HUMAN_TEAM := 0
const CPU_TEAM := 1

var battle: Battle
var vs_cpu := true
var view_team := HUMAN_TEAM
var selected_id := -1

var _board_view: BoardView
var _hud: GameHud
var _rig: CameraRig
var _camera: Camera3D
var _overlay: Overlay
var _unit_views: Dictionary[int, UnitView] = {}
var _units_root: Node3D
var _busy := false
var _banner_action := ""
var _hover_cell := Vector2i(-99, -99)
var _dragging := false
var _drag_moved := false


func _ready() -> void:
	_build_environment()
	_rig = CameraRig.new()
	add_child(_rig)
	_camera = _rig.camera
	_rig.enabled = true
	_board_view = BoardView.new()
	add_child(_board_view)
	_units_root = Node3D.new()
	add_child(_units_root)
	# Overlay sotto l'HUD: il banner passa-il-PC deve coprire le targhette.
	var overlay_layer := CanvasLayer.new()
	overlay_layer.layer = -1
	add_child(overlay_layer)
	_overlay = Overlay.new()
	overlay_layer.add_child(_overlay)
	_overlay.camera = _camera
	_hud = GameHud.new()
	add_child(_hud)
	_hud.end_turn_pressed.connect(_on_end_turn)
	_hud.restart_pressed.connect(func() -> void: start_game(vs_cpu))
	_hud.mode_selected.connect(func(cpu: bool) -> void: start_game(cpu))
	_hud.unit_card_pressed.connect(_on_card_pressed)
	_hud.banner_confirmed.connect(_on_banner_confirmed)
	start_game(true)
	_handle_screenshot_arg()
	print("WAR OR DEATH passo 2: vista/HUD pronti, partita vs CPU")


func start_game(cpu_mode: bool) -> void:
	vs_cpu = cpu_mode
	view_team = HUMAN_TEAM
	_busy = false
	_banner_action = ""
	battle = Battle.first_slice(randi())
	# Ricostruisce tavolo e operatori da zero a ogni partita.
	for child in _board_view.get_children():
		child.queue_free()
	_board_view.build(battle.board)
	for child in _units_root.get_children():
		child.queue_free()
	_unit_views.clear()
	for unit in battle.units:
		var view := UnitView.new()
		_units_root.add_child(view)
		view.build(unit)
		view.position = _board_view.cell_to_world(unit.cell)
		_unit_views[unit.id] = view
	_overlay.views.clear()
	for view in _unit_views.values():
		_overlay.views.append(view)
	_overlay.clear()
	_hud.hide_banner()
	_hud.set_log("Partita iniziata. %s Camera: WASD sposta, Q/E o destro ruota, rotella zoom." % (
		"Tu sei i BLU contro la CPU." if vs_cpu else "Due giocatori, stesso PC."))
	_select_first_ready()
	_refresh()


# --- Input -----------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	# Zoom, spostamento e rotazione camera: li gestisce CameraRig.
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_RIGHT:
			_dragging = mb.pressed
			_drag_moved = false
			if not mb.pressed and not _drag_moved:
				_select(-1)  # clic destro secco: deseleziona (trascinato ruota)
		elif mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			_on_click(mb.position)
	elif event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if _dragging:
			if mm.relative.length() > 2.0:
				_drag_moved = true
		else:
			_update_hover(mm.position)
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			_select(-1)
		elif event.keycode == KEY_SPACE or event.keycode == KEY_ENTER:
			_on_end_turn()


func _cell_at_screen(screen_pos: Vector2) -> Vector2i:
	var origin := _camera.project_ray_origin(screen_pos)
	var direction := _camera.project_ray_normal(screen_pos)
	if absf(direction.y) < 0.0001:
		return Vector2i(-99, -99)
	var t := -origin.y / direction.y
	if t < 0.0:
		return Vector2i(-99, -99)
	return _board_view.world_to_cell(origin + direction * t)


func _update_hover(screen_pos: Vector2) -> void:
	if _busy or _hud.banner_visible():
		return
	_hover_cell = _cell_at_screen(screen_pos)
	_board_view.set_hover(_hover_cell if _board_view.in_bounds(_hover_cell) else null)
	_update_preview()


func _on_click(screen_pos: Vector2) -> void:
	if _busy or _hud.banner_visible() or battle.is_over or not _is_human_turn():
		return
	var cell := _cell_at_screen(screen_pos)
	if not _board_view.in_bounds(cell):
		return
	# Proprio operatore: seleziona.
	for unit in battle.living(view_team):
		if unit.cell == cell:
			_select(unit.id)
			return
	var selected := battle.get_unit(selected_id)
	if selected == null or selected.ap < 1:
		return
	# Nemico visibile e sparabile: spara.
	for enemy in battle.visible_enemies(view_team):
		if enemy.cell == cell and not battle.preview_shot(selected, enemy).is_empty():
			_do_action({type = "shoot", unit = selected.id, target = enemy.id})
			return
	# Cella raggiungibile: muovi.
	if battle.reachable(selected).has(cell) and cell != selected.cell:
		_do_action({type = "move", unit = selected.id, to = cell})


func _on_card_pressed(index: int) -> void:
	if _busy or _hud.banner_visible() or not _is_human_turn():
		return
	_select(_hud.card_unit_id(index))


func _is_human_turn() -> bool:
	return not vs_cpu or battle.current_team == HUMAN_TEAM


# --- Azioni e animazioni ---------------------------------------------------

func _do_action(action: Dictionary) -> void:
	if _busy:
		return
	_busy = true
	var events := battle.apply(action)
	await _animate_events(events)
	_busy = false
	_after_action()


func _on_end_turn() -> void:
	if _busy or _hud.banner_visible() or battle.is_over or not _is_human_turn():
		return
	_busy = true
	var events := battle.apply({type = "end_turn"})
	await _animate_events(events)
	_busy = false
	_after_turn_change()


func _after_action() -> void:
	if battle.is_over:
		_show_game_over()
		_refresh()
		return
	var selected := battle.get_unit(selected_id)
	if selected == null or not selected.is_alive() or selected.ap < 1 \
			or selected.team != battle.current_team:
		_select_first_ready()
	_refresh()


func _after_turn_change() -> void:
	if battle.is_over:
		_show_game_over()
		_refresh()
		return
	if vs_cpu:
		view_team = HUMAN_TEAM
		if battle.current_team == CPU_TEAM:
			_refresh()
			_run_cpu_turn()
			return
	else:
		# Schermata passa-il-PC: copre tutto, la nebbia resta segreta.
		_banner_action = "pass"
		_board_view.clear_moves()
		_board_view.clear_targets()
		_board_view.set_selected(null)
		_hud.show_banner("PASSA IL PC",
			"Tocca ai %s.\nChi ha appena giocato, non guardare!" % GameHud.TEAM_NAME[battle.current_team],
			"SONO I %s, GIOCO IO" % GameHud.TEAM_NAME[battle.current_team])
	_refresh()


func _run_cpu_turn() -> void:
	_busy = true
	_hud.set_hint("La CPU sta pensando…")
	_hud.set_preview("")
	await get_tree().create_timer(0.55).timeout
	var guard := 0
	while not battle.is_over and battle.current_team == CPU_TEAM and guard < 40:
		guard += 1
		var action := CpuPlayer.choose_action(battle, CPU_TEAM)
		var events := battle.apply(action)
		if events.is_empty():
			events = battle.apply({type = "end_turn"})
		await _animate_events(events)
		await get_tree().create_timer(0.30).timeout
	_busy = false
	if battle.is_over:
		_show_game_over()
	else:
		_hud.set_log("Turno CPU finito. Tocca a te, fratello.")
		_select_first_ready()
	_refresh()


func _animate_events(events: Array[Dictionary]) -> void:
	for event in events:
		match event.type:
			"step":
				var view := _unit_views[int(event.unit)]
				var target := _board_view.cell_to_world(event.to)
				if view.visible:
					view.face_towards(target)
					var tween := create_tween()
					tween.tween_property(view, "position", target, 0.16)
					await tween.finished
				else:
					view.position = target
				_sync_visibility()
			"spotted":
				if view_team in event.seen_by:
					var spotted := battle.get_unit(int(event.unit))
					_hud.set_log("Nemico avvistato: %s!" % UnitView.ROLE_NAME[spotted.role])
				_sync_visibility()
			"lost":
				_sync_visibility()
			"shot":
				await _animate_shot(event)
			"eliminated":
				var view := _unit_views[int(event.unit)]
				view.visible = true
				view.die()
				var dead := battle.get_unit(int(event.unit))
				_hud.set_log("%s %s eliminato!" % [
					GameHud.TEAM_NAME[dead.team], UnitView.ROLE_NAME[dead.role]])
				await get_tree().create_timer(0.45).timeout
			"turn":
				_hud.set_log("Round %d, turno %s." % [int(event.round),
					GameHud.TEAM_NAME[int(event.team)]])
			"over":
				pass
		_sync_unit_views()


func _animate_shot(event: Dictionary) -> void:
	var shooter := battle.get_unit(int(event.unit))
	var target := battle.get_unit(int(event.target))
	var from_view := _unit_views[shooter.id]
	var to_view := _unit_views[target.id]
	from_view.visible = true
	to_view.visible = true
	from_view.face_towards(to_view.global_position)
	var from := from_view.global_position + Vector3(0, 0.9, 0)
	var to := to_view.global_position + Vector3(0, 0.85, 0)
	if not bool(event.hit):
		to += Vector3(randf_range(-0.45, 0.45), randf_range(0.1, 0.5),
			randf_range(-0.45, 0.45))
	# Tracciante: linea spessa e luminosa per un istante.
	var tracer := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.035, 0.035, from.distance_to(to))
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.85, 0.35)
	mesh.material = mat
	tracer.mesh = mesh
	add_child(tracer)
	tracer.global_position = (from + to) / 2.0
	tracer.look_at(to, Vector3.UP)
	_floating_text(to + Vector3(0, 0.55, 0),
		"-%d" % int(event.damage) if bool(event.hit) else "MANCATO",
		Color(1.0, 0.45, 0.35) if bool(event.hit) else Color(0.85, 0.88, 0.95))
	if bool(event.hit):
		to_view.flash_hit()
	_hud.set_log("%s spara a %s: %s" % [UnitView.ROLE_NAME[shooter.role],
		UnitView.ROLE_NAME[target.role],
		"colpito, -%d vita" % int(event.damage) if bool(event.hit) else "mancato"])
	await get_tree().create_timer(0.38).timeout
	tracer.queue_free()


func _floating_text(pos: Vector3, text: String, color: Color) -> void:
	_overlay.float_text(pos, text, color)


# --- Selezione, nebbia, refresh ---------------------------------------------

func _select(unit_id: int) -> void:
	selected_id = unit_id
	_refresh()


func _select_first_ready() -> void:
	selected_id = -1
	for unit in battle.living(battle.current_team):
		if unit.ap > 0:
			selected_id = unit.id
			break


func _sync_visibility() -> void:
	var visible_ids := {}
	for enemy in battle.visible_enemies(view_team):
		visible_ids[enemy.id] = true
	for unit in battle.units:
		var view := _unit_views[unit.id]
		if not unit.is_alive():
			view.visible = true  # il corpo resta, non e un segreto
		elif unit.team == view_team or battle.is_over:
			view.visible = true
		else:
			view.visible = visible_ids.has(unit.id)
	_paint_fog()


## Celle illuminate = in linea di vista da un operatore vivo della squadra
## di vista (stessa regola con cui Battle decide i nemici visibili).
func _paint_fog() -> void:
	var lit := {}
	if battle.is_over:
		for y in battle.board.size.y:
			for x in battle.board.size.x:
				lit[Vector2i(x, y)] = true
	else:
		for unit in battle.living(view_team):
			for y in battle.board.size.y:
				for x in battle.board.size.x:
					var cell := Vector2i(x, y)
					if not lit.has(cell) and battle.board.has_line_of_sight(unit.cell, cell):
						lit[cell] = true
	_board_view.paint_fog(lit)


func _sync_unit_views() -> void:
	for unit in battle.units:
		var view := _unit_views[unit.id]
		if not _busy:
			view.position = _board_view.cell_to_world(unit.cell)
		view.set_hp(unit.hp)
		view.set_exhausted(unit.is_alive() and unit.team == battle.current_team
			and unit.ap < 1)
	_sync_visibility()


func _refresh() -> void:
	_rig.enabled = not _hud.banner_visible()
	_sync_unit_views()
	_hud.refresh(battle, view_team, selected_id, vs_cpu,
		_is_human_turn() and not _busy)
	var selected := battle.get_unit(selected_id)
	var can_act := selected != null and selected.is_alive() and selected.ap > 0 \
		and selected.team == battle.current_team and _is_human_turn() \
		and not battle.is_over and not _hud.banner_visible()
	if can_act:
		var cells: Array = []
		for cell: Vector2i in battle.reachable(selected):
			if cell != selected.cell:
				cells.append(cell)
		_board_view.show_moves(cells)
		var targets: Array = []
		for enemy in battle.visible_enemies(view_team):
			var preview := battle.preview_shot(selected, enemy)
			if not preview.is_empty():
				targets.append({cell = enemy.cell, chance = preview.chance})
		_board_view.show_targets(targets)
		_board_view.set_selected(selected.cell)
		_hud.set_hint("%s selezionato — azioni: %d. Verde = muovi, rosso = spara." % [
			UnitView.ROLE_NAME[selected.role], selected.ap])
	else:
		_board_view.clear_moves()
		_board_view.clear_targets()
		_board_view.set_selected(null)
		if battle.is_over:
			_hud.set_hint("Partita finita.")
		elif not _is_human_turn():
			_hud.set_hint("Turno della CPU…")
		else:
			_hud.set_hint("Seleziona un operatore (clic o scheda a sinistra).")
	_update_preview()


func _update_preview() -> void:
	_overlay.aim = []
	var selected := battle.get_unit(selected_id)
	if selected == null or not _is_human_turn():
		_hud.set_preview("")
		return
	for enemy in battle.visible_enemies(view_team):
		if enemy.cell == _hover_cell:
			var preview := battle.preview_shot(selected, enemy)
			if preview.is_empty():
				_hud.set_preview("%s nemico: fuori gittata o gia sparato." %
					UnitView.ROLE_NAME[enemy.role])
			else:
				_overlay.aim = [
					_unit_views[selected.id].global_position + Vector3(0, 0.9, 0),
					_unit_views[enemy.id].global_position + Vector3(0, 0.85, 0),
					Color(1.0, 0.30, 0.22)]
				_hud.set_preview("Tiro su %s: %d%% di colpire, danno %d%s" % [
					UnitView.ROLE_NAME[enemy.role], int(preview.chance),
					int(preview.damage),
					" (in copertura)" if int(preview.damage) == Battle.DAMAGE_COVERED else ""])
			return
	_hud.set_preview("")


func _show_game_over() -> void:
	_banner_action = "restart"
	var title := "PAREGGIO"
	var body := "15 round, stessa vita totale. Nessuno vince, nessuno muore."
	if battle.winner != Battle.NONE:
		title = "VITTORIA %s!" % GameHud.TEAM_NAME[battle.winner]
		body = ("Hai vinto tu, fratello." if vs_cpu and battle.winner == HUMAN_TEAM
			else "La CPU vince questa volta. Riprova e aggirala." if vs_cpu
			else "Squadra %s vince la partita." % GameHud.TEAM_NAME[battle.winner])
	_hud.show_banner(title, body, "RIGIOCA")


func _on_banner_confirmed() -> void:
	_hud.hide_banner()
	if _banner_action == "pass":
		view_team = battle.current_team
		_select_first_ready()
		_refresh()
	elif _banner_action == "restart":
		start_game(vs_cpu)
	_banner_action = ""


# --- Scena ------------------------------------------------------------------

func _build_environment() -> void:
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.05, 0.06, 0.09)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.75, 0.80, 0.90)
	env.ambient_light_energy = 0.85
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	world.environment = env
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, -32, 0)
	sun.light_energy = 1.15
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 40.0
	add_child(sun)


## Solo per verifica: --screenshot=/path.png [--demo] salva un frame e chiude.
func _handle_screenshot_arg() -> void:
	var path := ""
	var demo := false
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--screenshot="):
			path = arg.trim_prefix("--screenshot=")
		elif arg == "--demo":
			demo = true
	if path.is_empty():
		return
	if demo:
		# Stato di meta partita deterministico: squadre a contatto, bersagli veri.
		for child in _units_root.get_children():
			child.queue_free()
		_unit_views.clear()
		var spots := {0: Vector2i(5, 4), 1: Vector2i(6, 6), 2: Vector2i(4, 8),
			3: Vector2i(4, 6), 4: Vector2i(3, 2), 5: Vector2i(8, 5),
			6: Vector2i(8, 3), 7: Vector2i(9, 6), 8: Vector2i(10, 4), 9: Vector2i(11, 7)}
		var demo_units: Array[Unit] = []
		for i in Battle.SQUAD.size():
			demo_units.append(Unit.new(i, 0, Battle.SQUAD[i], spots[i]))
		for i in Battle.SQUAD.size():
			demo_units.append(Unit.new(5 + i, 1, Battle.SQUAD[i], spots[5 + i]))
		battle = Battle.new(Board.first_slice(), demo_units, 7)
		for unit in battle.units:
			var view := UnitView.new()
			_units_root.add_child(view)
			view.build(unit)
			view.position = _board_view.cell_to_world(unit.cell)
			_unit_views[unit.id] = view
		_overlay.views.clear()
		for view in _unit_views.values():
			_overlay.views.append(view)
		battle.get_unit(7).hp = 2
		selected_id = 1
		_hover_cell = battle.get_unit(7).cell
		_refresh()
	_save_screenshot(path)


func _save_screenshot(path: String) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	image.save_png(path)
	print("Screenshot salvato: ", path)
	get_tree().quit()
