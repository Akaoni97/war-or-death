class_name UnitaZombie
extends UnitaCarte
## Uno zombie. Il ruolo non conta: conta il tipo (Zombie.TIPI).

var tipo: Zombie.Tipo
var era := -1                  # se era un soldato della squadra, il suo ruolo
var meta := Vector2i(-1, -1)   # dove sta andando: l'ultimo rumore, o l'ultimo che ha visto
var fermo := false             # per questo turno ha finito
var pausa := 0                 # turni prima di rifare la sua mossa speciale (Bestiario)
var tasche := {}               # cosa gli si trova addosso di sicuro: {colpi, benda, disinfettante, stecca} del soldato che era
var persona := 0               # chi era da vivo: faccia e vestiti (PedinaMorto.FILE). Non cambia se si spezza o si rialza


func _init(unit_id: int, quale: Zombie.Tipo, dove: Vector2i) -> void:
	super(unit_id, 1, Unit.Role.ASSAULT, dove); tipo = quale; max_hp = Zombie.TIPI[tipo].vita; hp = max_hp; scudo = 0; dardi = 0; persona = unit_id


func start_turn() -> void: super(); fermo = false; pausa = maxi(0, pausa - 1)


func nome() -> String: return "Infetto" if era >= 0 else Zombie.TIPI[tipo].nome
func boss() -> bool: return era < 0 and Zombie.TIPI[tipo].get("boss", false)
func dice() -> String: return Zombie.TIPI[tipo].dice if era < 0 else "era dei vostri"
