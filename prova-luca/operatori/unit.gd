class_name Unit
extends RefCounted
## Dati di un operatore. Le regole stanno in Battle.

enum Role { ASSAULT, MEDIC, HEAVY, SNIPER, ENGINEER, SCOUT, HANDLER, GRENADIER, DOG, SHADOW, COMMANDER, BREACHER, FIELD_MEDIC, RESCUER }   # DOG: il cane robot del Cinofilo, non si sceglie (operatori/unita_cane.gd)

const MAX_HP := 4
const MAX_AP := 2
## Celle per azione di movimento e gittata, per ruolo, con l'arma di serie: le altre li cambiano (carte/armeria.gd).
## Gittata allungata nella v0.65 (Luca, 24/12/2026): fucili 6, mitragliatrice 7, cecchino 10. Dall'alto una in piu (mappe/quota.gd).
const MOVE: Dictionary[Role, int] = {
	Role.ASSAULT: 3, Role.MEDIC: 4, Role.HEAVY: 2, Role.SNIPER: 3, Role.ENGINEER: 3, Role.SCOUT: 4,
	Role.HANDLER: 3, Role.GRENADIER: 3, Role.DOG: 5, Role.SHADOW: 4, Role.COMMANDER: 3, Role.BREACHER: 3, Role.FIELD_MEDIC: 3, Role.RESCUER: 3}
const REACH: Dictionary[Role, int] = {
	Role.ASSAULT: 6, Role.MEDIC: 6, Role.HEAVY: 7, Role.SNIPER: 10, Role.ENGINEER: 6, Role.SCOUT: 6,
	Role.HANDLER: 6, Role.GRENADIER: 6, Role.DOG: 1, Role.SHADOW: 6, Role.COMMANDER: 6, Role.BREACHER: 6, Role.FIELD_MEDIC: 6, Role.RESCUER: 6}

var id: int
var team: int
var role: Role
var cell: Vector2i
var hp := MAX_HP
var ap := 0
var has_shot := false
var armamento := "":      # l'arma scelta prima della partita (carte/armeria.gd); vuoto = quella di serie
	set(v): armamento = v if Armeria.ARMI.has(v) else ""; _arma = Armeria.arma(v, role)
var _arma: Dictionary


func _init(unit_id: int, unit_team: int, unit_role: Role, start: Vector2i) -> void:
	id = unit_id
	team = unit_team
	role = unit_role
	cell = start
	armamento = ""


## L'arma che ha in mano, con i suoi numeri.
func imbracciata() -> Dictionary: return _arma

func arma_nome() -> String: return armamento if armamento != "" else Armeria.DI_SERIE[role]

## Caselle per movimento (quelle del ruolo, piu o meno il peso dell'arma) e gittata.
func passo() -> int: return maxi(1, MOVE[role] + _arma.passo)

func gittata() -> int: return imbracciata().gittata

## Quanto prende bene quest'arma rispetto a quella di serie: si somma dove la percentuale e un'altra (guardia, reazione).
func mano_ferma(percento: int) -> int: return clampi(percento + imbracciata().mira - Battle.HIT_CHANCE, 5, 95)


func is_alive() -> bool:
	return hp > 0


func start_turn() -> void:
	ap = MAX_AP
	has_shot = false
