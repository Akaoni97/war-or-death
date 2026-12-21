extends SceneTree
## Test della vista, senza finestra: partite intere giocate con clic simulati.
##   godot --headless --path . -s res://tests/test_view.gd
## Esce con 0 se tutto passa, 1 altrimenti (anche se si blocca).

const MAX_FRAMES := 3000
const GAMES := 6

var _failures := 0
var _frames := 0
var _main: Node3D


func _initialize() -> void:
	root.size = Vector2i(1280, 720)
	_main = load("res://scenes/main.tscn").instantiate()
	_main.instant = true
	root.add_child(_main)
	_run()


func _process(_delta: float) -> bool:
	_frames += 1
	if _frames > MAX_FRAMES:
		printerr("  errore: test bloccato o interrotto")
		quit(1)
	return false


func _check(condition: bool, message: String) -> void:
	if not condition:
		_failures += 1
		printerr("  errore: ", message)


func _run() -> void:
	await process_frame
	seed(3)
	_check(_main.hud.is_table_hidden(), "all'inizio il tavolo deve essere coperto")
	_main._on_continue()
	await process_frame
	_test_picking()
	var hand_overs := 0
	var clicks := 0
	for game in GAMES:
		for i in 1500:
			if _main.battle.is_over:
				break
			if _main.hud.is_screen_open():
				hand_overs += 1
				_check(_main.hud.is_table_hidden(), "passaggio di mano: tavolo visibile")
				_check(_main.views.all(func(v: UnitView) -> bool: return not v.visible), "passaggio di mano: operatori visibili")
				_main._on_continue()
			elif not _random_click():
				_main.end_turn()
			else:
				clicks += 1
			_compare()
		_check(_main.battle.is_over, "partita %d non finita" % game)
		_check(_main.hud.is_screen_open() and not _main.hud.is_table_hidden(), "manca il risultato")
		_main._on_continue()
		_main._on_continue()
		_check(not _main.battle.is_over and _main.viewer == (game + 1) % 2, "la rivincita la comincia l'altro")
	_check(hand_overs > 20 and clicks > 200, "prova troppo debole: %d passaggi, %d clic" % [hand_overs, clicks])
	print("%d partite, %d passaggi di mano, %d clic, %d errori" % [GAMES, hand_overs, clicks, _failures])
	quit(0 if _failures == 0 else 1)


## Ogni cella inquadrata si deve poter cliccare, anche a camera ruotata.
func _test_picking() -> void:
	for turn: float in [0.0, 0.7, 2.5]:
		_main.rig.rotation.y = turn
		for x in 14:
			for y in 10:
				var cell := Vector2i(x, y)
				var at: Vector2 = _main.rig.camera.unproject_position(_main.board_view.to_world(cell))
				_check(_main.pick_cell(at) == cell, "cella %s, camera a %.1f: letta %s" % [cell, turn, _main.pick_cell(at)])
	_main.rig.rotation.y = 0.0


## Lo schermo mostra tutti e soli gli operatori che la squadra puo vedere, al posto giusto.
func _compare() -> void:
	if _main.hud.is_screen_open():
		return
	var battle: Battle = _main.battle
	var expected := {}
	for unit in battle.living(_main.viewer) + battle.visible_enemies(_main.viewer):
		expected[unit.id] = [unit.cell, unit.hp]
	var shown := {}
	for view: UnitView in _main.views:
		if view.visible:
			shown[view.id] = [view.cell, view.hp]
			_check(view.position.is_equal_approx(_main.board_view.to_world(view.cell)), "%s fuori cella" % view.title())
	_check(shown == expected, "schermo diverso dalle regole: %s invece di %s" % [shown, expected])


## Sceglie un operatore e clicca un bersaglio o una cella a caso. Falso se nessuno ha azioni.
func _random_click() -> bool:
	var battle: Battle = _main.battle
	var ready := battle.living(_main.viewer).filter(func(u: Unit) -> bool: return u.ap > 0)
	if ready.is_empty():
		return false
	var unit: Unit = ready[randi() % ready.size()]
	_main.select(unit)
	_check(_main.selected == unit, "selezione fallita")
	var before := unit.ap
	for enemy in battle.visible_enemies(_main.viewer):
		if not battle.preview_shot(unit, enemy).is_empty():
			_main.click(_screen(enemy.cell, 0.7))
			_check(unit.ap == before - 1, "clic sul nemico senza effetto")
			return true
	var cells := battle.reachable(unit).keys().filter(func(c: Vector2i) -> bool: return c != unit.cell)
	cells.shuffle()
	for cell: Vector2i in cells:
		var at := _screen(cell, 0.0)
		if _main.pick_view(at) == null:
			_main.click(at)
			_check(unit.ap == before - 1, "clic sulla cella %s senza effetto" % cell)
			return true
	return false


func _screen(cell: Vector2i, height: float) -> Vector2:
	return _main.rig.camera.unproject_position(_main.board_view.to_world(cell) + Vector3(0, height, 0))
