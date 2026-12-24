class_name Unit
extends RefCounted
## Dati di un operatore. Le regole stanno in Battle.

enum Role { ASSAULT, MEDIC, HEAVY, SNIPER, ENGINEER, SCOUT }

const MAX_HP := 4
const MAX_AP := 2
## Celle per azione di movimento e gittata, per ruolo.
## Gittata allungata nella v0.65 (Luca, 24/12/2026): fucili 6, mitragliatrice 7, cecchino 10. Dall'alto una in piu (mappe/quota.gd).
const MOVE: Dictionary[Role, int] = {
	Role.ASSAULT: 3, Role.MEDIC: 4, Role.HEAVY: 2, Role.SNIPER: 3, Role.ENGINEER: 3, Role.SCOUT: 4}
const REACH: Dictionary[Role, int] = {
	Role.ASSAULT: 6, Role.MEDIC: 6, Role.HEAVY: 7, Role.SNIPER: 10, Role.ENGINEER: 6, Role.SCOUT: 6}

var id: int
var team: int
var role: Role
var cell: Vector2i
var hp := MAX_HP
var ap := 0
var has_shot := false


func _init(unit_id: int, unit_team: int, unit_role: Role, start: Vector2i) -> void:
	id = unit_id
	team = unit_team
	role = unit_role
	cell = start


func is_alive() -> bool:
	return hp > 0


func start_turn() -> void:
	ap = MAX_AP
	has_shot = false
