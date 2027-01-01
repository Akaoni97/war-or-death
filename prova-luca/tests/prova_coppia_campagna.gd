extends "res://tests/coppia_gioca.gd"
## Campagna zombie in due sullo stesso computer: due operatori a testa, il quinto al computer, i morti dopo tutti. Una partita intera. Senza schermo.
func _init() -> void: _run()
func _run() -> void:
	Campagna.FILE = "user://prova_viaggio_coppia.cfg"; Campagna.corrente = {}
	await prepara("res://partita/partita_campagna.tscn", [1, 0, 9, 0, 1], 11); root.add_child(g); await process_frame; g.start(true)
	await attesa(pronto); ok("parte in due, coi nomi, comincia il primo", g.in_due and g.nomi == ["Luca", "Nicholas"] and g.tocca == 0 and g.selected in [1, 3])
	ok("la divisione e quella scelta", g._di(0) == 1 and g._di(2) == 9); g._select(2); ok("il quinto non si comanda", g.selected != 2)
	var fine := Time.get_ticks_msec() + 75000; var giri := 0; var quinto: int = 0; var ultimo := -1; var round_ := 0
	while not g.battle.is_over and Time.get_ticks_msec() < fine:
		if not await attesa(pronto): storti.append("fermo al round %d, tocca %d" % [g.battle.round_number, g.tocca]); break
		if g.battle.is_over: break
		if g.battle.round_number != round_:
			round_ = g.battle.round_number; giri += 1
			if g.tocca != 0 and not g.liberi(0).is_empty(): storti.append("al round %d non comincia il primo" % round_)
		elif ultimo in [0, 1] and g.tocca != ultimo and not g.liberi(ultimo).is_empty(): storti.append("%d interrotto al round %d" % [ultimo, round_])
		ultimo = g.tocca; var u: Unit = g.battle.units[2]; var c := u.cell; await un_turno(); if u.cell != c or not u.is_alive(): quinto += 1
	print("round %d, turni %s, mosse %d, quinto %d, vince %d, storti %s" % [g.battle.round_number, turni, mosse, quinto, g.battle.winner, storti.slice(0, 5)])
	ok("ognuno finisce i suoi due prima dell'altro e nessuno tocca gli altri", storti.is_empty() and giri > 3 and turni[0] > 3 and turni[1] > 3); ok("il quinto fa la sua parte", quinto > 0)
	if g.battle.is_over: await attesa(func() -> bool: return g.cover.visible); ok("alla fine ci sono i due giocatori", g._sfidanti() == g.nomi)
	print("ERRORI %d" % bad); quit(bad)
