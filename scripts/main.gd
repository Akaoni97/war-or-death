extends Node3D
## WAR OR DEATH - prima fetta: due giocatori sullo stesso PC.
## Collega regole, vista e comandi. Le regole stanno in Battle: qui si inviano azioni
## e si mostrano gli eventi che la squadra al PC puo vedere.

const CONTROLS := "Clic su un tuo operatore: scegli      Clic su una cella verde: muovi
Clic su un nemico: spara (passaci sopra per vedere probabilità e danno)

Q / E o tasto destro: ruota      Rotella: zoom      WASD: sposta
1-5 o Tab: cambia operatore      Invio: fine turno      F3: FPS"

@onready var rig: CameraRig = $CameraRig
@onready var hud: Hud = $Hud

var battle: Battle
var board_view: BoardView
var views: Array[UnitView] = []
## Squadra che sta guardando lo schermo.
var viewer := 0
var selected: Unit
## Vero mentre scorrono le animazioni: i comandi sono fermi.
var busy := false
## Senza attese, per i test.
var instant := false

var _first_team := 0
## Per squadra: cosa vedeva alla fine del suo turno, e gli eventi visti da allora.
var _memory: Array[Dictionary] = [{}, {}]
var _pending: Array[Array] = [[], []]
var _hover_cell := Vector2i(-1, -1)
var _hover_view: UnitView
var _tracer: MeshInstance3D


func _ready() -> void:
	hud.end_turn_pressed.connect(end_turn)
	hud.continue_pressed.connect(_on_continue)
	hud.card_pressed.connect(func(id: int) -> void: select(battle.get_unit(id)))
	_tracer = _make_tracer()
	new_game()
	print("WAR OR DEATH: partita pronta, griglia %dx%d, operatori 5v5" % [battle.board.size.x, battle.board.size.y])


func new_game() -> void:
	battle = Battle.first_slice(randi(), _first_team)
	if board_view:
		board_view.queue_free()
	for view in views:
		view.queue_free()
	views = []
	board_view = BoardView.new()
	add_child(board_view)
	board_view.setup(battle.board)
	for unit in battle.units:
		var view := UnitView.new()
		add_child(view)
		view.setup(unit)
		view.visible = false
		views.append(view)
	hud.overlay.camera = rig.camera
	hud.overlay.views = views
	hud.overlay.clear()
	rig.reset()
	for team in 2:
		_memory[team] = _snapshot(team)
		_pending[team] = []
	viewer = battle.current_team
	selected = null
	hud.show_screen("WAR OR DEATH", "Comincia la squadra %s.\nElimina i 5 avversari, o abbi più vita dopo %d round.\n\n%s" % [
		UnitView.TEAM_NAMES[viewer].to_upper(), Battle.MAX_ROUNDS, CONTROLS],
		"Gioca", UnitView.TEAM_COLORS[viewer], true)


## Porta un'azione alle regole e mostra il risultato. Restituisce falso se non era valida.
func act(action: Dictionary) -> bool:
	if busy or battle.is_over or hud.is_screen_open():
		return false
	var events := battle.apply(action)
	if events.is_empty():
		return false
	_pending[1 - viewer].append_array(Battle.events_for(1 - viewer, events))
	await _play(Battle.events_for(viewer, events))
	if battle.is_over:
		_show_result()
	elif battle.current_team != viewer:
		_hand_over()
	else:
		if selected and not selected.is_alive():
			selected = null
		_refresh()
	return true


func end_turn() -> void:
	act({type = "end_turn"})


func select(unit: Unit) -> void:
	if busy or hud.is_screen_open():
		return
	if unit and (unit.team != viewer or not unit.is_alive()):
		return
	selected = unit
	_refresh()


## Il PC passa di mano: il tavolo sparisce prima che l'altro si sieda.
func _hand_over() -> void:
	_memory[viewer] = _snapshot(viewer)
	viewer = battle.current_team
	selected = null
	for view in views:
		view.visible = false
	hud.overlay.clear()
	hud.clear_log()
	hud.set_info("")
	hud.show_screen("PASSA IL PC", "Tocca alla squadra %s.\nL'altro giocatore non guardi lo schermo." % [
		UnitView.TEAM_NAMES[viewer].to_upper()], "Sono pronto", UnitView.TEAM_COLORS[viewer], true)


func _on_continue() -> void:
	if busy:
		return
	if battle.is_over:
		_first_team = 1 - _first_team
		new_game()
		return
	hud.hide_screen()
	_show_memory(_memory[viewer])
	var seen: Array[Dictionary] = []
	seen.assign(_pending[viewer])
	_pending[viewer] = []
	hud.clear_log()
	if battle.round_number > 1 or viewer != _first_team:
		hud.add_line("Turno nemico:" if _has_news(seen) else "Turno nemico: visto nulla")
	await _play(seen)
	hud.add_line("Tocca a te.")
	_refresh()


func _has_news(events: Array[Dictionary]) -> bool:
	return events.any(func(event: Dictionary) -> bool: return event.type != "turn")


func _show_result() -> void:
	_show_memory(_snapshot(-1))
	selected = null
	_refresh()
	var title := "PAREGGIO"
	var color := Color(0.8, 0.8, 0.8)
	if battle.winner != Battle.NONE:
		title = "VINCE LA SQUADRA %s" % UnitView.TEAM_NAMES[battle.winner].to_upper()
		color = UnitView.TEAM_COLORS[battle.winner]
	hud.show_screen(title, "Vita rimasta: Blu %d, Rosso %d.   Round %d." % [
		battle.total_hp(0), battle.total_hp(1), battle.round_number], "Rigioca", color, false)


## Cosa vede una squadra adesso: id -> [cella, vita]. Con -1 tutti i vivi.
func _snapshot(team: int) -> Dictionary:
	var known: Array[Unit] = []
	if team < 0:
		known = battle.living(0) + battle.living(1)
	else:
		known = battle.living(team) + battle.visible_enemies(team)
	var result := {}
	for unit in known:
		result[unit.id] = [unit.cell, unit.hp]
	return result


func _show_memory(memory: Dictionary) -> void:
	for view in views:
		view.visible = false
		view.hp = 0
		if memory.has(view.id):
			var cell: Vector2i = memory[view.id][0]
			view.place(board_view.to_world(cell), cell, memory[view.id][1])


# --- Eventi ---------------------------------------------------------------

func _play(events: Array[Dictionary]) -> void:
	busy = true
	rig.enabled = true
	hud.overlay.aim = []
	hud.set_info("")
	_refresh()
	for event in events:
		match event.type:
			"step": await _play_step(event)
			"spotted": await _play_spotted(event)
			"lost":
				hud.add_line("Perso di vista %s" % views[event.unit].log_name())
				views[event.unit].visible = false
			"shot": await _play_shot(event)
			"eliminated": await _play_eliminated(event)
		_refresh()
	busy = false


func _play_step(event: Dictionary) -> void:
	var view := views[event.unit]
	var to := board_view.to_world(event.to)
	view.face(to - view.position)
	view.cell = event.to
	if not instant:
		await create_tween().tween_property(view, "position", to, 0.14).finished
	view.position = to


func _play_spotted(event: Dictionary) -> void:
	var view := views[event.unit]
	view.place(board_view.to_world(event.cell), event.cell, battle.get_unit(event.unit).hp)
	hud.add_line("Avvistato %s" % view.log_name())
	if not instant:
		hud.overlay.float_text(view.position + Vector3(0, UnitView.HEIGHT, 0), "!", Color(1.0, 0.86, 0.30))
		await _wait(0.25)


func _play_shot(event: Dictionary) -> void:
	var shooter := views[event.unit]
	var target := views[event.target]
	shooter.face(target.position - shooter.position)
	hud.add_line("%s > %s  %s" % [shooter.log_name(), target.log_name(),
		"-%d" % event.damage if event.hit else "mancato"])
	if not instant:
		await _wait(0.2)
		var from := shooter.position + Vector3(0, 0.76, 0)
		var to := target.position + Vector3(0, 0.8, 0)
		if not event.hit:
			to += (to - from).normalized() * 1.2 + (to - from).cross(Vector3.UP).normalized() * 0.45
		_tracer.look_at_from_position((from + to) / 2, to)
		_tracer.scale.z = from.distance_to(to)
		_tracer.visible = true
		hud.overlay.float_text(target.position + Vector3(0, UnitView.HEIGHT, 0),
			"-%d" % event.damage if event.hit else "MANCATO",
			Color(1.0, 0.45, 0.35) if event.hit else Color(0.9, 0.9, 0.9))
		await _wait(0.12)
		_tracer.visible = false
	target.hp = maxi(0, target.hp - event.damage)
	if not instant:
		await _wait(0.45)


func _play_eliminated(event: Dictionary) -> void:
	var view := views[event.unit]
	hud.add_line("Eliminato %s" % view.log_name())
	if not instant:
		await view.fall().finished
	view.visible = false


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _make_tracer() -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.05, 0.05, 1)
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color(1.0, 0.92, 0.55)
	mesh.material = glow
	var tracer := MeshInstance3D.new()
	tracer.mesh = mesh
	tracer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tracer.visible = false
	add_child(tracer)
	return tracer


# --- Comandi --------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and not hud.is_screen_open():
		_hover(event.position)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		click(event.position)
	elif event is InputEventKey and event.pressed and not event.echo:
		_key(event.physical_keycode)


func _key(key: Key) -> void:
	match key:
		KEY_F3:
			hud.toggle_perf()
		KEY_ENTER, KEY_KP_ENTER:
			if hud.is_screen_open():
				_on_continue()
			else:
				end_turn()
		KEY_ESCAPE:
			select(null)
		KEY_TAB:
			_select_next()
		KEY_1, KEY_2, KEY_3, KEY_4, KEY_5:
			select(_squad()[key - KEY_1])


func click(at: Vector2) -> void:
	if busy or hud.is_screen_open():
		return
	_hover(at)
	if _hover_view and _hover_view.team == viewer:
		select(battle.get_unit(_hover_view.id))
	elif selected and _hover_view:
		if not battle.preview_shot(selected, battle.get_unit(_hover_view.id)).is_empty():
			act({type = "shoot", unit = selected.id, target = _hover_view.id})
	elif selected and _hover_cell != selected.cell and _can_reach(_hover_cell):
		act({type = "move", unit = selected.id, to = _hover_cell})


func _select_next() -> void:
	var squad := _squad()
	var start := squad.find(selected)
	for i in range(1, squad.size() + 1):
		var unit := squad[(start + i) % squad.size()]
		if unit.is_alive() and unit.ap > 0:
			select(unit)
			return


func _squad() -> Array[Unit]:
	return battle.units.filter(func(unit: Unit) -> bool: return unit.team == viewer)


func _can_reach(cell: Vector2i) -> bool:
	return selected.ap > 0 and battle.reachable(selected).has(cell)


func _hover(at: Vector2) -> void:
	var view := pick_view(at)
	var cell := view.cell if view else pick_cell(at)
	if view == _hover_view and cell == _hover_cell:
		return
	_hover_view = view
	_hover_cell = cell
	if not busy:
		_refresh()


## Cella del pavimento sotto il mouse, (-1, -1) se fuori dal tavolo.
func pick_cell(at: Vector2) -> Vector2i:
	var hit: Variant = Plane.PLANE_XZ.intersects_ray(rig.camera.project_ray_origin(at), rig.camera.project_ray_normal(at))
	if hit == null:
		return Vector2i(-1, -1)
	var cell := board_view.to_cell(hit)
	return cell if battle.board.in_bounds(cell) else Vector2i(-1, -1)


## Operatore visibile sotto il mouse: conta la figura intera, non solo la sua cella.
func pick_view(at: Vector2) -> UnitView:
	var origin := rig.camera.project_ray_origin(at)
	var end := origin + rig.camera.project_ray_normal(at) * 100.0
	var best: UnitView
	var best_distance := INF
	for view in views:
		if not view.visible:
			continue
		var near := Geometry3D.get_closest_points_between_segments(origin, end,
			view.position + Vector3(0, 0.1, 0), view.position + Vector3(0, UnitView.HEIGHT - 0.2, 0))
		var distance := origin.distance_to(near[0])
		if near[0].distance_to(near[1]) < 0.3 and distance < best_distance:
			best = view
			best_distance = distance
	return best


# --- Aggiornamento schermo ------------------------------------------------

func _refresh() -> void:
	var playing := not busy and not battle.is_over
	hud.set_turn(viewer, battle.round_number)
	var shown_hp := {}
	for view in views:
		shown_hp[view.id] = view.hp
	hud.set_squad(_squad(), shown_hp, selected, playing)
	for view in views:
		view.set_selected(selected != null and view.id == selected.id)
	_paint()
	_update_info()


func _paint() -> void:
	var lit := {}
	for view in views:
		if view.visible and view.hp > 0 and (view.team == viewer or battle.is_over):
			for y in battle.board.size.y:
				for x in battle.board.size.x:
					var cell := Vector2i(x, y)
					if not lit.has(cell) and battle.board.has_line_of_sight(view.cell, cell):
						lit[cell] = true
	var marks := {}
	if selected and not busy:
		if selected.ap > 0:
			var reachable := battle.reachable(selected)
			for cell in reachable:
				marks[cell] = BoardView.REACH
			if _hover_view == null:
				for cell in Board.path_to(_hover_cell, reachable):
					marks[cell] = BoardView.PATH
		for enemy in battle.visible_enemies(viewer):
			if not battle.preview_shot(selected, enemy).is_empty():
				marks[enemy.cell] = BoardView.TARGET
		marks[selected.cell] = BoardView.SELECTED
	board_view.paint(lit, marks)


func _update_info() -> void:
	hud.overlay.aim = []
	if busy or battle.is_over:
		hud.set_info("")
		return
	if _hover_view and _hover_view.team != viewer:
		var target := battle.get_unit(_hover_view.id)
		if selected == null:
			hud.set_info("%s   Vita %d" % [_hover_view.title(), target.hp])
			return
		var preview := battle.preview_shot(selected, target)
		if preview.is_empty():
			hud.set_info("%s: %s" % [_hover_view.title(), _why_no_shot(target)])
			return
		hud.set_info("Spara a %s:  %d%%  danno %d%s" % [_hover_view.title(), preview.chance, preview.damage,
			"  (in copertura)" if preview.damage < Battle.DAMAGE else ""])
		hud.overlay.aim = [views[selected.id].position + Vector3(0, 0.76, 0),
			_hover_view.position + Vector3(0, 0.8, 0), Color(1.0, 0.35, 0.25)]
		return
	if selected == null:
		hud.set_info("Scegli un operatore")
	elif selected.ap == 0:
		hud.set_info("%s ha finito le azioni" % UnitView.ROLE_NAMES[selected.role])
	else:
		hud.set_info("%s   movimento %d   gittata %d" % [UnitView.ROLE_NAMES[selected.role],
			Unit.MOVE[selected.role], Unit.REACH[selected.role]])


## Solo testo: se il tiro sia possibile lo decide Battle.preview_shot().
func _why_no_shot(target: Unit) -> String:
	if selected.ap == 0:
		return "azioni finite"
	if selected.has_shot:
		return "hai già sparato in questo round"
	if not battle.board.has_line_of_sight(selected.cell, target.cell):
		return "un muro blocca il tiro"
	return "fuori gittata"
