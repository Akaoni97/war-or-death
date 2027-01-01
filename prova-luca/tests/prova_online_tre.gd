extends "res://tests/online_tanti.gd"
## Online in tre contro il computer, per davvero: tre copie del gioco, sei operatori, due a testa.
func _init() -> void: tutte([["coop", "zombie", 3, []], ["coop", "coop", 3, []]])
