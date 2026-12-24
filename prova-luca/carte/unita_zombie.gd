class_name UnitaZombie
extends UnitaCarte
## Uno zombie. Il ruolo non conta: conta il tipo (Zombie.TIPI).

var tipo: Zombie.Tipo
var era := -1                  # se era un soldato della squadra, il suo ruolo
var meta := Vector2i(-1, -1)   # dove sta andando: l'ultimo rumore, o l'ultimo che ha visto
var fermo := false             # per questo turno ha finito
var tasche := {}               # cosa gli si trova addosso di sicuro: {colpi, benda, disinfettante, stecca} del soldato che era


func _init(unit_id: int, quale: Zombie.Tipo, dove: Vector2i) -> void:
	super(unit_id, 1, Unit.Role.ASSAULT, dove); tipo = quale; max_hp = Zombie.TIPI[tipo].vita; hp = max_hp; scudo = 0; dardi = 0


func start_turn() -> void: super(); fermo = false


func nome() -> String: return "Infetto" if era >= 0 else Zombie.TIPI[tipo].nome
