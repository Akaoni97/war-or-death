extends "res://tests/coppia_gioca.gd"
## In tre contro il computer: le regole di chi comanda chi, poi Cooperativa e Incursione. Senza schermo.
func _init() -> void: _run()
func _run() -> void:
	var C := Giocatori.COMPUTER
	ok("in tre sei operatori, due a testa", Giocatori.operatori(3) == 6 and Giocatori.operatori(2) == 5 and Giocatori.operatori(3, true) == 5 and Giocatori.solita(6, 3) == [0, 1, 2, 0, 1, 2] and Giocatori.valida([2, 2, 0, 0, 1, 1], 6, 3) and not Giocatori.valida([0, 0, 0, 1, 1, 2], 6, 3))
	ok("uno contro due: chi e solo li ha tutti, gli altri due a testa e il quinto al computer", Giocatori.divisi_di([0, 1, 1], 0) == [0, 0, 0, 0, 0] and Giocatori.divisi_di([0, 1, 1], 1) == [1, 2, 1, 2, C] and Giocatori.divisi_di([1, 0, 1], 1, [1, 0, C, 0, 1]) == [2, 0, C, 0, 2])
	ok("due contro due", Giocatori.divisi_di([0, 0, 1, 1], 0) == [0, 1, 0, 1, C] and Giocatori.divisi_di([0, 1, 0, 1], 1) == [1, 3, 1, 3, C])
	var l := Giocatori.lati_soliti(3); var visti := {}
	for i in 3: visti[str(l)] = 1; l = Giocatori.lati_dopo(l)
	ok("girando le squadre tutti stanno da soli una volta", visti.size() == 3 and l == Giocatori.lati_soliti(3) and not Giocatori.lati_validi([0, 0, 0], 3) and not Giocatori.lati_validi([0, 0, 0, 1], 4) and not Giocatori.lati_validi("x", 3))
	await in_tre("partita_coop", 11, 35); await via()
	await in_tre("partita_incursione", 12, 25); ok("Incursione: sei contro sei", g.battle.units.size() >= 12 and g.battle.units.filter(func(u: Unit) -> bool: return u.team == 1).size() == 6); await via()
	print("ERRORI %d" % bad); quit(bad)
