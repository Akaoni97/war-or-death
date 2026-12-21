class_name CpuPlayer
extends RefCounted
## CPU minima del passo 2: sceglie UNA azione alla volta e la passa alla
## stessa porta dell'umano, Battle.apply(). Vede solo cio che la sua squadra
## vede (nebbia rispettata): niente stato completo, niente trucchi.
## Punteggio: danno atteso + bonus eliminazione - minaccia - distanza.

const KILL_BONUS := 3.0
const THREAT_WEIGHT := 0.55
const ADVANCE_WEIGHT := 0.18


## Restituisce un'azione valida per Battle.apply(), o end_turn se ha finito.
static func choose_action(battle: Battle, team: int) -> Dictionary:
	if battle.is_over or battle.current_team != team:
		return {type = "end_turn"}
	var visible := battle.visible_enemies(team)
	var best: Dictionary = {type = "end_turn"}
	var best_score := 0.05  # sotto questa soglia conviene chiudere il turno
	for unit in battle.living(team):
		if unit.ap < 1:
			continue
		# Tiro da dove si trova.
		if not unit.has_shot:
			for target in visible:
				var preview := battle.preview_shot(unit, target)
				if preview.is_empty():
					continue
				var score := _shot_score(preview, target)
				if score > best_score:
					best_score = score
					best = {type = "shoot", unit = unit.id, target = target.id}
		# Movimento: valuta ogni cella raggiungibile.
		var reach := Unit.REACH[unit.role]
		for cell: Vector2i in battle.reachable(unit):
			if cell == unit.cell:
				continue
			var score := -_threat(battle, team, cell) * THREAT_WEIGHT
			score -= _distance_to_objective(battle, team, cell, visible) * ADVANCE_WEIGHT
			# Tiro possibile dalla nuova cella (se non ha ancora sparato e
			# gli restera un'azione dopo il movimento).
			if not unit.has_shot and unit.ap >= 2:
				for target in visible:
					if (target.cell - cell).length_squared() > reach * reach:
						continue
					if not battle.board.has_line_of_sight(cell, target.cell):
						continue
					var covered := battle.board.is_covered(target.cell, cell)
					var preview := {chance = Battle.HIT_CHANCE,
						damage = Battle.DAMAGE_COVERED if covered else Battle.DAMAGE}
					score += _shot_score(preview, target) * 0.9
			# Piccolo premio per le coperture verso i nemici visibili.
			for target in visible:
				if battle.board.is_covered(cell, target.cell):
					score += 0.25
					break
			if score > best_score:
				best_score = score
				best = {type = "move", unit = unit.id, to = cell}
	return best


static func _shot_score(preview: Dictionary, target: Unit) -> float:
	var expected := float(preview.chance) / 100.0 * float(preview.damage)
	if int(preview.damage) >= target.hp:
		expected += KILL_BONUS * float(preview.chance) / 100.0
	# Preferisce finire chi e gia ferito.
	expected += (Unit.MAX_HP - target.hp) * 0.15
	return expected


## Danno atteso che i nemici VISIBILI possono fare su questa cella
## muovendosi e sparando nel loro turno.
static func _threat(battle: Battle, team: int, cell: Vector2i) -> float:
	var total := 0.0
	for enemy in battle.visible_enemies(team):
		var reach := Unit.REACH[enemy.role] + Unit.MOVE[enemy.role]
		if (cell - enemy.cell).length() <= reach:
			total += Battle.HIT_CHANCE / 100.0 * Battle.DAMAGE
	return total


static func _distance_to_objective(battle: Battle, team: int, cell: Vector2i,
		visible: Array[Unit]) -> float:
	if not visible.is_empty():
		var nearest := 999.0
		for target in visible:
			nearest = minf(nearest, Vector2(cell - target.cell).length())
		return nearest
	# Nessuno in vista: avanza verso la zona di partenza avversaria.
	var enemy_column := battle.board.size.x - 1 if team == 0 else 0
	return absf(float(cell.x - enemy_column))
