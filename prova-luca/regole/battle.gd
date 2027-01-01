class_name Battle
extends RefCounted
## Stato e regole della partita. Unica porta: apply(azione) -> eventi.
## Nessun nodo e nessuna grafica: umano, CPU e test usano le stesse azioni.
##
## Azioni:
##   {type = "move", unit = id, to = Vector2i}
##   {type = "shoot", unit = id, target = id}
##   {type = "end_turn"}
## Un'azione non valida restituisce una lista vuota e non cambia nulla.
##
## Eventi (seen_by = squadre che possono vederli, vedi events_for):
##   step        {unit, from, to}
##   spotted     {unit, cell}       un nemico entra in vista
##   lost        {unit}             un nemico esce di vista
##   shot        {unit, target, hit, damage}
##   eliminated  {unit}
##   turn        {team, round}
##   over        {winner}           winner = NONE in caso di pareggio

const NONE := -1
## Quello che vale con un'arma di serie. La mira e il punto di partenza: quanto prende davvero lo dice Tiro (carte/tiro.gd). Ogni arma ha i suoi (carte/armeria.gd).
const HIT_CHANCE := 75
const DAMAGE := 2
const DAMAGE_COVERED := 1
const MAX_ROUNDS := 15
## La squadra di serie. Quella scelta sta in operatori/libreria.gd.
const SQUAD: Array[Unit.Role] = [Unit.Role.MEDIC, Unit.Role.ASSAULT, Unit.Role.ENGINEER,
	Unit.Role.HEAVY, Unit.Role.SNIPER]
## Chi si aggiunge quando la squadra e da sei.
const SESTO := Unit.Role.SCOUT
## Soldati per squadra: cinque, o sei quando si gioca in tre (partita/giocatori.gd). Non cambia mai a partita iniziata.
static var IN_SQUADRA := 5
static func schiera(quanti := IN_SQUADRA) -> Array: return (SQUAD + [SESTO]).slice(0, quanti)

var board: Board
var units: Array[Unit] = []
var current_team: int
var round_number := 1
var is_over := false
var winner := NONE

var _first_team: int
var _rng := RandomNumberGenerator.new()
## Per ogni squadra, i nemici in vista adesso.
var _visible: Array[Dictionary] = [{}, {}]


func _init(battle_board: Board, battle_units: Array[Unit], rng_seed: int, first_team := 0) -> void:
	board = battle_board
	units = battle_units
	_rng.seed = rng_seed
	_first_team = first_team
	current_team = first_team
	_start_team_turn()
	_refresh_sight()


## Partita standard 5 contro 5 sulla mappa di prova.
static func first_slice(rng_seed: int, first_team := 0) -> Battle:
	var squad_units: Array[Unit] = []
	for i in 5:
		squad_units.append(Unit.new(i, 0, SQUAD[i], Vector2i(0, i * 2)))
	for i in 5:
		squad_units.append(Unit.new(5 + i, 1, SQUAD[i], Vector2i(13, 9 - i * 2)))
	return Battle.new(Board.first_slice(), squad_units, rng_seed, first_team)


## I numeri dei soldati: 0-4 blu, 5-9 rossi. Con sei per squadra 0-5 blu, 6-11 rossi.
## Dopo le due squadre sono tutti rossi: gli zombie che arrivano a partita iniziata (BattagliaZombie).
## Con il Cinofilo in campo il primo dopo le squadre e il cane blu, il secondo quello rosso (BattagliaOperatori).
static var cani := false
static func lato(id: int) -> int: return id / IN_SQUADRA if id < IN_SQUADRA * 2 else (id % 2 if cani else 1)
static func posto(id: int) -> int: return id % IN_SQUADRA if id < IN_SQUADRA * 2 else id / 2
static func numero(team: int, quale: int) -> int: return team * IN_SQUADRA + quale if quale < IN_SQUADRA else quale * 2 + team


## Il posto da cui si comincia a cercare il prossimo soldato, k passi dopo quello scelto.
static func dopo(team: int, scelto: int, k: int) -> int:
	return numero(team, ((posto(scelto) if scelto >= 0 else -1) + k) % IN_SQUADRA)


func apply(action: Dictionary) -> Array[Dictionary]:
	if is_over:
		return []
	match action.get("type"):
		"move":
			return _move(_ready_unit(action.get("unit")), action.get("to"))
		"shoot":
			return _shoot(_ready_unit(action.get("unit")), action.get("target"))
		"end_turn":
			return _end_turn()
	return []


## Solo gli eventi che `team` puo conoscere.
static func events_for(team: int, events: Array[Dictionary]) -> Array[Dictionary]:
	return events.filter(func(event: Dictionary) -> bool: return team in event.seen_by)


func get_unit(id: int) -> Unit:
	return units[id] if id >= 0 and id < units.size() else null


func living(team: int) -> Array[Unit]:
	return units.filter(func(unit: Unit) -> bool: return unit.team == team and unit.is_alive())


## Quell'operatore vede quella casella? Qui basta la linea libera; chi aggiunge regole la restringe (carte/vista.gd).
func vede(unit: Unit, cell: Vector2i) -> bool:
	return board.has_line_of_sight(unit.cell, cell)


func visible_enemies(team: int) -> Array[Unit]:
	return units.filter(func(unit: Unit) -> bool: return _visible[team].has(unit.id))


## Celle raggiungibili con una azione, secondo cio che la squadra sa:
## un nemico nascosto non toglie celle, altrimenti si tradirebbe.
func reachable(unit: Unit) -> Dictionary[Vector2i, Vector2i]:
	var blocked: Dictionary[Vector2i, bool] = {}
	for other in living(unit.team) + visible_enemies(unit.team):
		if other != unit:
			blocked[other.cell] = true
	return board.reachable(unit.cell, unit.passo(), blocked)


## Per chi ha armi che non stanno in Unit (BattagliaZombie).
func gittata(u: Unit) -> int: return u.gittata()
## Con cosa spara adesso: serve la voce di Armeria, per mira e classe. Nella modalita zombie puo essere un'arma trovata.
func arma_in_mano(u: Unit) -> Dictionary: return u.imbracciata()


## Anteprima esatta del tiro: {chance, damage}, vuota se il tiro non e possibile.
func preview_shot(unit: Unit, target: Unit) -> Dictionary:
	if unit == null or target == null or unit.ap < 1 or unit.has_shot:
		return {}
	if not _visible[unit.team].has(target.id):
		return {}
	if not board.a_gittata(unit.cell, target.cell, unit.gittata()):
		return {}
	if not board.has_line_of_sight(unit.cell, target.cell):
		return {}
	var arma := unit.imbracciata()
	return {chance = Tiro.percento(board, unit.cell, target.cell, arma_in_mano(unit), gittata(unit)), damage = arma.coperto if board.is_covered(target.cell, unit.cell) else arma.danno}


## Perche il tiro ha quella percentuale: [testo, quanto], per chi lo scrive sullo schermo (interfaccia/percento_tiro.gd).
func motivi_tiro(u: Unit, t: Unit) -> Array: return Tiro.motivi(board, u.cell, t.cell, arma_in_mano(u), gittata(u))


## Quanto lo prenderebbe se sparasse da un'altra casella.
func percento_da(u: Unit, da: Vector2i, t: Unit) -> int: return Tiro.percento(board, da, t.cell, arma_in_mano(u), gittata(u))


func total_hp(team: int) -> int:
	var total := 0
	for unit in living(team):
		total += unit.hp
	return total


## L'operatore indicato, se esiste, e vivo, e di turno e ha azioni. Altrimenti null.
func _ready_unit(id: Variant) -> Unit:
	if not id is int:
		return null
	var unit := get_unit(id)
	if unit == null or unit.team != current_team or not unit.is_alive() or unit.ap < 1:
		return null
	return unit


func _move(unit: Unit, to: Variant) -> Array[Dictionary]:
	if unit == null or not to is Vector2i:
		return []
	var path := Board.path_to(to, reachable(unit))
	if path.is_empty():
		return []
	unit.ap -= 1
	var events: Array[Dictionary] = []
	for cell in path:
		# Un nemico scoperto strada facendo puo occupare il percorso: ci si ferma prima.
		if _is_occupied(cell):
			break
		var from := unit.cell
		var enemy := 1 - unit.team
		var was_seen := _visible[enemy].has(unit.id)
		unit.cell = cell
		var sight_events := _refresh_sight()
		var step := {type = "step", unit = unit.id, from = from, to = cell, seen_by = [unit.team]}
		if was_seen and _visible[enemy].has(unit.id):
			step.seen_by.append(enemy)
		events.append(step)
		events.append_array(sight_events)
	return events


func _shoot(unit: Unit, target_id: Variant) -> Array[Dictionary]:
	if unit == null or not target_id is int:
		return []
	var target := get_unit(target_id)
	var preview := preview_shot(unit, target)
	if preview.is_empty():
		return []
	unit.ap -= 1
	unit.has_shot = true
	var hit := _rng.randi_range(1, 100) <= int(preview.chance)
	var damage: int = preview.damage if hit else 0
	target.hp = maxi(0, target.hp - damage)
	var events: Array[Dictionary] = [{type = "shot", unit = unit.id, target = target.id,
		hit = hit, damage = damage, seen_by = [0, 1]}]
	if not target.is_alive():
		events.append({type = "eliminated", unit = target.id, seen_by = [0, 1]})
		events.append_array(_refresh_sight())
		if living(target.team).is_empty():
			events.append(_finish(unit.team))
	return events


func _end_turn() -> Array[Dictionary]:
	if current_team != _first_team:
		if round_number == MAX_ROUNDS:
			var balance := total_hp(0) - total_hp(1)
			return [_finish(NONE if balance == 0 else (0 if balance > 0 else 1))]
		round_number += 1
	current_team = 1 - current_team
	_start_team_turn()
	return [{type = "turn", team = current_team, round = round_number, seen_by = [0, 1]}]


func _start_team_turn() -> void:
	for unit in living(current_team):
		unit.start_turn()


func _finish(winning_team: int) -> Dictionary:
	is_over = true
	winner = winning_team
	return {type = "over", winner = winner, seen_by = [0, 1]}


func _is_occupied(cell: Vector2i) -> bool:
	return units.any(func(unit: Unit) -> bool: return unit.is_alive() and unit.cell == cell)


## Ricalcola chi vede chi e restituisce i cambiamenti.
## Per un eliminato non c'e "lost": lo dice gia "eliminated".
func _refresh_sight() -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	for team in 2:
		var now := {}
		for enemy in living(1 - team):
			for unit in living(team):
				if vede(unit, enemy.cell):
					now[enemy.id] = true
					break
		for id: int in now:
			if not _visible[team].has(id):
				events.append({type = "spotted", unit = id, cell = units[id].cell, seen_by = [team]})
		for id: int in _visible[team]:
			if not now.has(id) and units[id].is_alive():
				events.append({type = "lost", unit = id, seen_by = [team]})
		_visible[team] = now
	return events
