extends SceneTree
## Test della vista del passo 2, senza finestra. Uso:
##   godot --headless --path . -s res://tests/test_view.gd
## Controlla: scena principale si costruisce, selezione/evidenziazioni,
## nebbia (nemici lontani nascosti), CPU che completa un turno intero
## usando solo Battle.apply(), partita CPU contro CPU che arriva in fondo.

var _failures := 0


func _initialize() -> void:
	_run()


func _run() -> void:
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
