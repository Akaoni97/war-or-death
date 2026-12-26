extends "res://tests/coppia_gioca.gd"
## Incursione in due sullo stesso computer: siete in quattro, due e due, senza quinto. Tutte le manche. Senza schermo.
func _init() -> void: _run()
func _run() -> void:
	await prepara("res://partita/partita_incursione.tscn", [0, 0, 1, 1], 13); root.add_child(g); await process_frame; Sorteggio.attivo = false; g.start(true)
	var fine := Time.get_ticks_msec() + 80000; var ultimo := -1; var giro := -1; var manche := 1; var visti := {}
	while Time.get_ticks_msec() < fine:
		if not await attesa(func() -> bool: return pronto() or g.cartello.visible): storti.append("fermo: manche %d round %d tocca %d" % [manche, g.battle.round_number, g.tocca]); break
		if g.battle.is_over:
			if not await attesa(func() -> bool: return g.cartello.visible or g.cover.visible): storti.append("la manche finisce e non succede niente"); break
			if g.cover.visible: break
			manche += 1; giro = -1; g.cartello.visible = false; g.cartello.avanti.emit(); await process_frame; continue
		visti[g.battle.living(0).size()] = true
		if g.battle.round_number != giro: giro = g.battle.round_number
		elif ultimo in [0, 1] and g.tocca != ultimo and not g.liberi(ultimo).is_empty(): storti.append("%d interrotto al round %d" % [ultimo, giro])
		ultimo = g.tocca; if ultimo == 2: storti.append("in quattro il computer non comanda nessuno")
		await un_turno()
	print("manche %d, vinte %s, nulle %d, turni %s, mosse %d, storti %s" % [manche, g.vinte, g.nulle, turni, mosse, storti.slice(0, 5)])
	ok("ognuno finisce i suoi due prima dell'altro", storti.is_empty() and turni[0] > 3 and turni[1] > 3); ok("si arriva in fondo al meglio di tre", g.vinte.max() == Incursione.VITTORIE and g.cover.visible)
	print("ERRORI %d" % bad); quit(bad)
