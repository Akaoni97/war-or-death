extends "res://tests/online_tanti.gd"
## DeathMatch online a squadre, per davvero: in tre (chi ospita sta coi rossi, in due) e in quattro.
func _init() -> void: tutte([["deathmatch", "deathmatch", 3, [1, 0, 1]], ["deathmatch", "deathmatch", 4, [0, 1, 1, 0]]])
