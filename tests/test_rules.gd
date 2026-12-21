extends SceneTree
## Test delle regole, senza finestra. Uso, dalla cartella del progetto:
##   godot --headless --path . --import
##   godot --headless --path . -s res://tests/test_rules.gd
## Esce con 0 se tutto passa, 1 altrimenti.

const L := Unit.Role.ASSAULT

var _failures := 0


func _initialize() -> void:
	# Un errore a runtime interrompe il test prima di "return true": vale come fallito.
	var tests: Array[Callable] = [_test_sight, _test_sight_corner, _test_cover, _test_movement,
		_test_shot_limits, _test_shot_result, _test_action_points, _test_turns, _test_elimination,
		_test_round_limit, _test_invalid_actions, _test_fog, _test_hidden_blocker,
		_test_start_is_safe, _test_same_seed, _test_random_games]
	for test in tests:
		var before := _failures
		var completed: Variant = test.call()
		if completed != true:
			_fail("interrotto da un errore")
		print("%s %s" % ["OK  " if _failures == before else "FAIL", test.get_method()])
	print("%d test, %d errori" % [tests.size(), _failures])
	quit(0 if _failures == 0 else 1)


func _fail(message: String) -> void:
	_failures += 1
	printerr("  errore: ", message)


func _check(condition: bool, message: String) -> void:
	if not condition:
		_fail(message)


## Partita su mappa vuota 14x10. Ogni voce: [squadra, ruolo, cella].
func _battle(specs: Array, board: Board = null, rng_seed := 1) -> Battle:
	var units: Array[Unit] = []
	for spec: Array in specs:
		units.append(Unit.new(units.size(), spec[0], spec[1], spec[2]))
	return Battle.new(board if board else Board.new(Vector2i(14, 10)), units, rng_seed)


func _types(events: Array[Dictionary]) -> Array:
	return events.map(func(event: Dictionary) -> String: return event.type)


func _test_sight() -> bool:
	var board := Board.first_slice()
	_check(not board.has_line_of_sight(Vector2i(5, 4), Vector2i(5, 5)), "il muro deve bloccare")
	_check(board.has_line_of_sight(Vector2i(3, 4), Vector2i(3, 5)), "di fianco al muro si vede")
	_check(board.has_line_of_sight(Vector2i(5, 1), Vector2i(8, 1)), "le casse non bloccano la vista")
	_check(not board.has_line_of_sight(Vector2i(0, 2), Vector2i(6, 2)), "muro verticale")
	var wrong := 0
	for a in 140:
		for b in 140:
			var from := Vector2i(a % 14, a / 14)
			var to := Vector2i(b % 14, b / 14)
			if board.has_line_of_sight(from, to) != board.has_line_of_sight(to, from):
				wrong += 1
	_check(wrong == 0, "%d coppie non simmetriche" % wrong)
	return true


func _test_sight_corner() -> bool:
	var board := Board.new(Vector2i(4, 4))
	board.add_wall(Vector2i(0, 0), Vector2i(1, 0))
	_check(board.has_line_of_sight(Vector2i(0, 0), Vector2i(1, 1)), "un lato libero basta")
	board.add_wall(Vector2i(0, 0), Vector2i(0, 1))
	_check(not board.has_line_of_sight(Vector2i(0, 0), Vector2i(1, 1)), "due lati chiusi bloccano")
	return true


func _test_cover() -> bool:
	var board := Board.new(Vector2i(14, 10))
	board.add_crate(Vector2i(6, 5))
	board.add_wall(Vector2i(5, 5), Vector2i(5, 4))
	var target := Vector2i(5, 5)
	_check(board.is_covered(target, Vector2i(8, 5)), "cassa di fronte")
	_check(board.is_covered(target, Vector2i(8, 7)), "cassa, tiro obliquo")
	_check(not board.is_covered(target, Vector2i(6, 8)), "aggirata dal basso")
	_check(not board.is_covered(target, Vector2i(2, 5)), "aggirata da dietro")
	_check(board.is_covered(target, Vector2i(3, 2)), "muro sopra")
	_check(board.is_covered(Vector2i(7, 5), Vector2i(4, 5)), "la cassa copre anche l'altro lato")
	_check(not board.is_covered(target, Vector2i(5, 6)), "adiacente")
	return true


func _test_movement() -> bool:
	var board := Board.new(Vector2i(14, 10))
	board.add_wall(Vector2i(5, 5), Vector2i(6, 5))
	board.add_crate(Vector2i(5, 4))
	var battle := _battle([[0, L, Vector2i(5, 5)], [0, L, Vector2i(5, 6)], [1, L, Vector2i(13, 9)]], board)
	var cells := battle.reachable(battle.units[0])
	_check(not cells.has(Vector2i(6, 5)), "il muro si aggira solo con piu di 3 passi")
	_check(not cells.has(Vector2i(5, 4)), "cassa")
	_check(not cells.has(Vector2i(5, 6)), "alleato")
	_check(cells.has(Vector2i(2, 5)), "3 passi liberi a sinistra")
	_check(not cells.has(Vector2i(1, 5)), "4 passi sono troppi per l'assalto")
	for role: Unit.Role in Unit.MOVE:
		var open := _battle([[0, role, Vector2i(0, 0)], [1, L, Vector2i(13, 9)]])
		var steps: int = {Unit.Role.MEDIC: 4, L: 3, Unit.Role.HEAVY: 2, Unit.Role.SNIPER: 3, Unit.Role.ENGINEER: 3}[role]
		var reach := open.reachable(open.units[0])
		_check(reach.has(Vector2i(steps, 0)) and not reach.has(Vector2i(steps + 1, 0)), "movimento ruolo %d" % role)
	return true


func _test_shot_limits() -> bool:
	for role: Unit.Role in Unit.REACH:
		var reach: int = {Unit.Role.MEDIC: 3, L: 3, Unit.Role.HEAVY: 4, Unit.Role.SNIPER: 5, Unit.Role.ENGINEER: 3}[role]
		for distance in [reach, reach + 1]:
			var battle := _battle([[0, role, Vector2i(0, 0)], [1, L, Vector2i(distance, 0)]])
			var possible := not battle.preview_shot(battle.units[0], battle.units[1]).is_empty()
			_check(possible == (distance == reach), "gittata ruolo %d a %d" % [role, distance])
	var walled := Board.new(Vector2i(14, 10))
	walled.add_wall(Vector2i(1, 0), Vector2i(2, 0))
	var hidden := _battle([[0, L, Vector2i(0, 0)], [1, L, Vector2i(3, 0)]], walled)
	_check(hidden.apply({type = "shoot", unit = 0, target = 1}).is_empty(), "attraverso il muro")
	# Un compagno vede il bersaglio, ma chi spara no.
	var shared := _battle([[0, L, Vector2i(0, 0)], [1, L, Vector2i(3, 0)], [0, L, Vector2i(5, 0)]], walled)
	_check(shared.visible_enemies(0).size() == 1, "il compagno vede")
	_check(shared.apply({type = "shoot", unit = 0, target = 1}).is_empty(), "serve la propria linea di vista")
	return true


func _test_shot_result() -> bool:
	var hits := 0
	for i in 2000:
		var battle := _battle([[0, L, Vector2i(0, 0)], [1, L, Vector2i(3, 0)]], null, i)
		var preview := battle.preview_shot(battle.units[0], battle.units[1])
		var shot := battle.apply({type = "shoot", unit = 0, target = 1})[0]
		var expected: int = 4 - (int(preview.damage) if shot.hit else 0)
		if preview != {chance = 75, damage = 2} or battle.units[1].hp != expected:
			_fail("anteprima diversa dal risultato, seme %d" % i)
			break
		hits += int(shot.hit)
	_check(absi(hits - 1500) < 80, "colpiti %d su 2000, attesi circa 1500" % hits)
	var board := Board.new(Vector2i(14, 10))
	board.add_crate(Vector2i(2, 0))
	var covered := _battle([[0, L, Vector2i(0, 0)], [1, L, Vector2i(3, 0)]], board)
	_check(covered.preview_shot(covered.units[0], covered.units[1]) == {chance = 75, damage = 1}, "in copertura")
	return true


func _test_action_points() -> bool:
	var battle := _battle([[0, L, Vector2i(0, 0)], [1, L, Vector2i(2, 0)]])
	_check(not battle.apply({type = "shoot", unit = 0, target = 1}).is_empty(), "primo tiro")
	_check(battle.apply({type = "shoot", unit = 0, target = 1}).is_empty(), "un solo tiro per round")
	_check(not battle.apply({type = "move", unit = 0, to = Vector2i(0, 1)}).is_empty(), "si puo muovere dopo il tiro")
	_check(battle.apply({type = "move", unit = 0, to = Vector2i(0, 2)}).is_empty(), "azioni finite")
	battle.apply({type = "end_turn"})
	battle.apply({type = "end_turn"})
	_check(battle.units[0].ap == 2 and not battle.units[0].has_shot, "azioni ricaricate")
	return true


func _test_turns() -> bool:
	var battle := _battle([[0, L, Vector2i(0, 0)], [1, L, Vector2i(9, 0)]])
	_check(battle.apply({type = "move", unit = 1, to = Vector2i(8, 0)}).is_empty(), "non e il suo turno")
	battle.apply({type = "end_turn"})
	_check(battle.current_team == 1 and battle.round_number == 1, "stesso round")
	battle.apply({type = "end_turn"})
	_check(battle.current_team == 0 and battle.round_number == 2, "nuovo round")
	return true


func _test_elimination() -> bool:
	var battle := _battle([[0, L, Vector2i(0, 0)], [1, L, Vector2i(2, 0)]])
	battle.units[1].hp = 1
	var events: Array[Dictionary] = []
	while not battle.is_over and battle.round_number < 15:
		events = battle.apply({type = "shoot", unit = 0, target = 1})
		if not battle.is_over:
			battle.apply({type = "end_turn"})
			battle.apply({type = "end_turn"})
	_check(battle.winner == 0 and battle.round_number < 15, "eliminazione prima del limite")
	var seen := _types(Battle.events_for(0, events))
	_check(seen == ["shot", "eliminated", "over"], "eventi %s" % [seen])
	_check(battle.apply({type = "end_turn"}).is_empty(), "a partita finita non si gioca")
	return true


func _test_round_limit() -> bool:
	for case: Array in [[4, 3, 0], [2, 3, 1], [3, 3, Battle.NONE]]:
		var battle := _battle([[0, L, Vector2i(0, 0)], [1, L, Vector2i(9, 0)]])
		battle.units[0].hp = case[0]
		battle.units[1].hp = case[1]
		for i in 29:
			battle.apply({type = "end_turn"})
		_check(not battle.is_over and battle.round_number == 15, "il round 15 si gioca tutto")
		battle.apply({type = "end_turn"})
		_check(battle.is_over and battle.winner == case[2], "vincitore a %d-%d" % [case[0], case[1]])
	return true


func _test_invalid_actions() -> bool:
	var battle := _battle([[0, L, Vector2i(0, 0)], [0, L, Vector2i(1, 0)], [1, L, Vector2i(2, 0)]])
	for action: Dictionary in [{}, {type = "boh"}, {type = "move"}, {type = "move", unit = 99, to = Vector2i(0, 1)},
			{type = "move", unit = -1, to = Vector2i(0, 1)}, {type = "move", unit = 0, to = Vector2i(0, 0)},
			{type = "move", unit = 0, to = Vector2i(-1, 0)}, {type = "move", unit = 0, to = "x"},
			{type = "shoot", unit = 0}, {type = "shoot", unit = 0, target = 1}, {type = "shoot", unit = 0, target = 0},
			{type = "shoot", unit = "x", target = 2}, {type = "shoot", unit = 0, target = 99}]:
		_check(battle.apply(action).is_empty(), "accettata: %s" % action)
	_check(battle.units[0].ap == 2 and battle.units[0].cell == Vector2i.ZERO, "stato cambiato")
	return true


func _test_fog() -> bool:
	var board := Board.new(Vector2i(14, 10))
	for x in 5:
		board.add_wall(Vector2i(x, 4), Vector2i(x, 5))
	var battle := _battle([[0, L, Vector2i(4, 4)], [1, L, Vector2i(4, 6)]], board)
	_check(battle.visible_enemies(0).is_empty() and battle.visible_enemies(1).is_empty(), "nascosti dal muro")
	var out := battle.apply({type = "move", unit = 0, to = Vector2i(6, 4)})
	_check(battle.visible_enemies(0).size() == 1 and battle.visible_enemies(1).size() == 1, "in vista")
	_check("spotted" in _types(Battle.events_for(1, out)), "il nemico lo avvista")
	var back := Battle.events_for(1, battle.apply({type = "move", unit = 0, to = Vector2i(3, 4)}))
	_check(_types(back).back() == "lost", "il nemico lo perde: %s" % [_types(back)])
	for event in back:
		_check(event.get("to") != Vector2i(3, 4), "la cella finale nascosta e trapelata")
	return true


func _test_hidden_blocker() -> bool:
	# Corridoio con un angolo: il nemico dietro l'angolo occupa la destinazione.
	var board := Board.new(Vector2i(3, 2))
	board.add_wall(Vector2i(0, 0), Vector2i(0, 1))
	board.add_wall(Vector2i(1, 0), Vector2i(1, 1))
	var battle := _battle([[0, L, Vector2i(1, 0)], [1, L, Vector2i(1, 1)]], board)
	_check(battle.visible_enemies(0).is_empty(), "nemico nascosto")
	_check(battle.reachable(battle.units[0]).has(Vector2i(1, 1)), "la cella non deve tradire il nemico")
	var events := battle.apply({type = "move", unit = 0, to = Vector2i(1, 1)})
	_check(battle.units[0].cell == Vector2i(2, 1), "si ferma prima: %s" % battle.units[0].cell)
	_check(battle.units[0].ap == 1 and "spotted" in _types(events), "azione spesa e nemico scoperto")
	return true


func _test_start_is_safe() -> bool:
	for first in 2:
		var battle := Battle.first_slice(1, first)
		_check(battle.living(0).size() == 5 and battle.living(1).size() == 5, "5 contro 5")
		for unit in battle.living(first):
			for cell in battle.reachable(unit):
				for enemy in battle.living(1 - first):
					var reach := Unit.REACH[unit.role]
					_check((enemy.cell - cell).length_squared() > reach * reach, "tiro possibile al primo turno")
	return true


func _test_same_seed() -> bool:
	_check(_play_random(5).log == _play_random(5).log, "stesso seme, partite diverse")
	_check(_play_random(5).log != _play_random(6).log, "semi diversi, stessa partita")
	return true


func _test_random_games() -> bool:
	var eliminations := 0
	for i in 60:
		var result := _play_random(i)
		if result.error != "":
			_fail("seme %d: %s" % [i, result.error])
			break
		eliminations += result.eliminations
	_check(eliminations > 0, "nessuna eliminazione in 60 partite: prova troppo debole")
	return true


## Gioca azioni casuali fino alla fine. Dopo ognuna controlla che ogni squadra possa
## ricostruire i nemici in vista dai soli eventi che riceve: ne uno in piu, ne uno in meno.
func _play_random(game_seed: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = game_seed
	var battle := Battle.first_slice(game_seed, game_seed % 2)
	var known: Array[Dictionary] = [{}, {}]
	for team in 2:
		for enemy in battle.visible_enemies(team):
			known[team][enemy.id] = enemy.cell
	var log := []
	var eliminations := 0
	for i in 2000:
		if battle.is_over:
			return {log = log, eliminations = eliminations, error = ""}
		var events := battle.apply(_random_action(battle, rng))
		if events.is_empty():
			return {log = log, eliminations = eliminations, error = "azione legale rifiutata"}
		log.append_array(events)
		eliminations += _types(events).count("eliminated")
		var cells := {}
		for unit in battle.living(0) + battle.living(1):
			if cells.has(unit.cell) or not battle.board.is_walkable(unit.cell):
				return {log = log, eliminations = eliminations, error = "cella non valida %s" % unit.cell}
			cells[unit.cell] = true
		for team in 2:
			for event in Battle.events_for(team, events):
				match event.type:
					"spotted": known[team][event.unit] = event.cell
					"lost", "eliminated": known[team].erase(event.unit)
					"step":
						if battle.units[event.unit].team != team:
							if known[team].get(event.unit) != event.from:
								return {log = log, eliminations = eliminations, error = "passo da cella ignota"}
							known[team][event.unit] = event.to
			var actual := {}
			for enemy in battle.visible_enemies(team):
				actual[enemy.id] = enemy.cell
			if actual != known[team]:
				return {log = log, eliminations = eliminations, error = "nebbia incoerente per la squadra %d" % team}
	return {log = log, eliminations = eliminations, error = "partita senza fine"}


func _random_action(battle: Battle, rng: RandomNumberGenerator) -> Dictionary:
	var shots: Array[Dictionary] = []
	var moves: Array[Dictionary] = []
	for unit in battle.living(battle.current_team):
		if unit.ap < 1:
			continue
		for enemy in battle.visible_enemies(unit.team):
			if not battle.preview_shot(unit, enemy).is_empty():
				shots.append({type = "shoot", unit = unit.id, target = enemy.id})
		for cell in battle.reachable(unit):
			if cell != unit.cell:
				moves.append({type = "move", unit = unit.id, to = cell})
	if not shots.is_empty():
		return shots[rng.randi() % shots.size()]
	if moves.is_empty() or rng.randf() < 0.05:
		return {type = "end_turn"}
	return moves[rng.randi() % moves.size()]
