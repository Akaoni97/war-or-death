extends "res://tests/coppia_gioca.gd"
## In tre contro i morti: Sopravvivenza, Pacchetti e Difendi o Muori con sei operatori. Senza schermo.
func _init() -> void: _run()
func _run() -> void:
	await in_tre("partita_zombie", 11, 35); await via()
	await in_tre("partita_campagna", 13, 25); await via()
	await in_tre("partita_difendi", 14, 15); await via()
	print("ERRORI %d" % bad); quit(bad)
