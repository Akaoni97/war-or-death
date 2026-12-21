extends SceneTree
## Test della vista del passo 2, senza finestra. Uso:
##   godot --headless --path . -s res://tests/test_view.gd
## Controlla: scena principale si costruisce, selezione/evidenziazioni,
## nebbia (nemici lontani nascosti), CPU che completa un turno intero
## usando solo Battle.apply(), partita CPU contro CPU che arriva in fondo.
## Confronto schermo/regole e picking a camera ruotata: pezzi raccolti da
## claude/vista (Claude), adattati da Kael 21/12/2026.

var _failures := 0


func _initialize() -> void:
	_run()


func _run() -> void:
	root.size = Vector2i(1280, 720)
	var scene: PackedScene = load("res://scenes/main.tscn")
	_check(scene != null, "scena principale caricata")
	var main: Node = scene.instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	_check(main.battle != null, "partita creata all'avvio")
	_check(main.battle.units.size() == 10, "10 operatori in campo")
	# Nebbia: a schermo ci sono SOLO i nemici che le regole dicono visibili.
	var visible_ids := {}
	for enemy in main.battle.visible_enemies(0):
		visible_ids[enemy.id] = true
	_check(visible_ids.size() < 5, "almeno un nemico nascosto dalla nebbia")
	for unit in main.battle.units:
		if unit.team == 1:
			_check(main._unit_views[unit.id].visible == visible_ids.has(unit.id),
				"visibilita coerente con la nebbia: id %d" % unit.id)
	_compare(main)
	await _test_picking(main)
	# Celle raggiungibili dell'operatore selezionato non vuote.
	var selected: Unit = main.battle.get_unit(main.selected_id)
	_check(selected != null and selected.team == 0, "operatore blu selezionato")
	_check(main.battle.reachable(selected).size() > 1,
		"celle di movimento disponibili")
	# Un movimento vero tramite la stessa porta dell'input.
	var target := Vector2i(-1, -1)
	for cell: Vector2i in main.battle.reachable(selected):
		if cell != selected.cell:
			target = cell
			break
	var events: Array = main.battle.apply({type = "move", unit = selected.id, to = target})
	_check(not events.is_empty(), "movimento applicato dalle regole")
	# CPU: un turno intero, solo azioni valide, poi torna all'umano o finisce.
	main.battle.apply({type = "end_turn"})
	var guard := 0
	while not main.battle.is_over and main.battle.current_team == 1 and guard < 40:
		guard += 1
		var action := CpuPlayer.choose_action(main.battle, 1)
		var result: Array = main.battle.apply(action)
		_check(not result.is_empty(),
			"azione CPU valida: %s" % str(action.get("type")))
		main._refresh()
		_compare(main)
		if result.is_empty():
			break
	_check(main.battle.is_over or main.battle.current_team == 0,
		"turno CPU completato")
	# Partita intera CPU contro CPU: deve finire senza blocchi.
	var battle := Battle.first_slice(12345)
	guard = 0
	while not battle.is_over and guard < 2000:
		guard += 1
		var action := CpuPlayer.choose_action(battle, battle.current_team)
		if battle.apply(action).is_empty():
			_check(false, "CPU bloccata su azione non valida")
			break
	_check(battle.is_over, "partita CPU contro CPU arrivata in fondo")
	print("test vista: %s (round finali %d, vincitore %d)" % [
		"OK" if _failures == 0 else "FAIL", battle.round_number, battle.winner])
	quit(0 if _failures == 0 else 1)


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures += 1
		printerr("  errore: ", message)


## Lo schermo mostra tutti e soli gli operatori che la squadra di vista puo
## conoscere (propri, nemici visibili, corpi), al posto giusto e con la
## vita giusta; il pavimento e illuminato solo dove c'e linea di vista.
func _compare(main: Node) -> void:
	var battle: Battle = main.battle
	var expected := {}
	for unit in battle.living(main.view_team) + battle.visible_enemies(main.view_team):
		expected[unit.id] = unit
	for unit in battle.units:
		if not unit.is_alive():
			expected[unit.id] = unit  # il corpo resta a schermo
	for unit in battle.units:
		var view: UnitView = main._unit_views[unit.id]
		_check(view.visible == expected.has(unit.id),
			"schermo/regole visibilita id %d" % unit.id)
		if view.visible:
			_check(view.position.is_equal_approx(
				main._board_view.cell_to_world(unit.cell)),
				"schermo/regole posizione id %d" % unit.id)
			_check(view.hp == unit.hp, "schermo/regole vita id %d" % unit.id)
	if not battle.is_over:
		for unit in battle.living(main.view_team):
			_check(main._board_view.is_lit(unit.cell),
				"pavimento illuminato sotto i propri: id %d" % unit.id)
		for unit in battle.living(1 - main.view_team):
			if not battle.visible_enemies(main.view_team).has(unit):
				_check(not main._board_view.is_lit(unit.cell),
					"pavimento in nebbia sul nemico nascosto: id %d" % unit.id)


## Ogni cella si deve poter cliccare, anche a camera ruotata (CameraRig).
func _test_picking(main: Node) -> void:
	for yaw: float in [0.0, 0.7, 2.5]:
		main._rig.rotation.y = yaw
		await process_frame
		await process_frame
		for x in main.battle.board.size.x:
			for y in main.battle.board.size.y:
				var cell := Vector2i(x, y)
				var at: Vector2 = main._camera.unproject_position(
					main._board_view.cell_to_world(cell))
				_check(main._cell_at_screen(at) == cell,
					"picking cella %s a yaw %.1f: letta %s" % [
						cell, yaw, main._cell_at_screen(at)])
	main._rig.rotation.y = 0.0
	await process_frame
