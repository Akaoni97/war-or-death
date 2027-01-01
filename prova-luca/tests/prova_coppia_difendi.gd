extends "res://tests/coppia_gioca.gd"
## Difendi o Muori in due sullo stesso computer: di giorno si costruisce insieme, di notte due operatori a testa e il quinto al computer. Senza schermo.
func _init() -> void: _run()
func _run() -> void:
	await prepara("res://partita/partita_difendi.tscn", [0, 1, 0, 1, 9], 12); g.file = "user://prova_coppia_difendi.cfg"; root.add_child(g); await process_frame; g.start(true); g._letto(); await process_frame
	var b: BattagliaFortezza = g.battle; ok("di giorno niente giro", b.preparazione() and not g._a_ruota() and g._my_turn()); g._select(3); ok("e si muove chiunque", g.selected == 3)
	var dove: Array = b.dove_difesa(Difendi.Difesa.SACCHI); await g._act({type = "difesa", unit = 3, quale = Difendi.Difesa.SACCHI, to = dove[0]}); ok("si costruisce insieme", b.difese.size() == 1)
	var fine := Time.get_ticks_msec() + 75000; var notti := 0; var quinto := 0; var ultimo := -1; var giro := -1; var alba := false
	while not b.is_over and Time.get_ticks_msec() < fine:
		if not await attesa(pronto): storti.append("fermo al round %d, tocca %d, giorno %s" % [b.round_number, g.tocca, b.preparazione()]); break
		if b.is_over: break
		if alba and albe.is_empty(): await process_frame; continue
		if not g._a_ruota():
			if notti == 0: ok("di giorno il segno di chi tocca non c'e", g._testo_turno()[0] != "LUCA")
			await g._pronti(); notti += 1; ultimo = -1; if not b.is_over and not b.notte(): storti.append("PRONTI non fa notte")
			continue
		if b.round_number != giro: giro = b.round_number
		elif ultimo in [0, 1] and g.tocca != ultimo and not g.liberi(ultimo).is_empty(): storti.append("%d interrotto al round %d" % [ultimo, giro])
		if not alba and b.units[4].is_alive() and g.liberi(0).size() + g.liberi(1).size() == 1: alba = true; _fa_giorno(b)
		ultimo = g.tocca; var u: Unit = b.units[4]; var c := u.cell; await un_turno(); if u.cell != c or not u.is_alive(): quinto += 1
	print("round %d, notti %d, turni %s, mosse %d, quinto %d, generatore %d, storti %s" % [b.round_number, notti, turni, mosse, quinto, b.generatore_vita, storti.slice(0, 5)])
	ok("ognuno finisce i suoi due prima dell'altro e nessuno tocca gli altri", storti.is_empty() and notti > 0 and turni[0] > 2 and turni[1] > 2); ok("il quinto fa la sua parte", quinto > 0)
	ok("se il quinto abbatte l'ultimo morto si fa giorno, e non chiude lui il giorno %s" % str(albe), albe == [true, true]); print("ERRORI %d" % bad); quit(bad)


## Come se il quinto avesse abbattuto l'ultimo morto: mentre agisce si fa giorno. Il giorno deve restare aperto, e tocca di nuovo a chi gioca.
var albe := []
func _fa_giorno(b: BattagliaFortezza) -> void:
	while g.tocca != 9: await process_frame
	var r := b.round_number; b.fase = b.Fase.PAUSA; b.riposo = 99
	await attesa(func() -> bool: return pronto() and g.selected >= 0 or b.is_over or b.round_number != r); albe = [b.preparazione() and b.round_number == r, g.selected >= 0]
