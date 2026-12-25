class_name UnitaCane
extends UnitaCarte
## Il cane robot. Nasce spento: lo accende il Cinofilo. Non ha mai azioni sue, lo muove BattagliaOperatori a fine turno.

var stordito := false          # uno stordente, un fuoco di soppressione o la scossa: per questo turno non si muove


func _init(id_: int, squadra: int, dove: Vector2i) -> void:
	super(id_, squadra, Role.DOG, dove); hp = 0


func start_turn() -> void: stordito = soppresso; super(); ap = 0


func accendi(dove: Vector2i, guarda: Vector2i) -> void:
	hp = max_hp; cell = dove; verso = guarda; soppresso = false; stordito = false; ap = 0; a_terra = 0; giubbotto = 0; scudo = 0; tiri_da.clear()
