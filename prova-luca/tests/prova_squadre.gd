extends "res://tests/coppia_gioca.gd"
## DeathMatch fra persone sullo stesso computer: uno contro due, due contro due. Ognuno muove i suoi, il quinto di chi si divide e del computer, fra una squadra e l'altra ci si passa il mouse. Senza schermo.
func _init() -> void: _run()
func _run() -> void:
	await una(["Luca", "Nicholas", "Anna"]); await una(["Luca", "Nicholas", "Anna", "Bruno"])
	print("ERRORI %d" % bad); quit(bad)


func una(chi: Array) -> void:
	storti.clear(); turni = {}; mosse = 0; var n := chi.size(); print("--- in ", n)
	await prepara("res://partita/partita_coop.tscn", [], 21)
	var m := root.get_node("Musica"); m.nomi.assign(chi); m.a_squadre = true; m.lati = Giocatori.lati_soliti(n); m.divisi = [0, 1, 0, 1, 9]; m.divisi_rossi = [1, 0, 9, 0, 1]; m.pending = 0; Giocatori.imposta(n, true)
	m.rossi = [Unit.Role.MEDIC, Unit.Role.SNIPER, Unit.Role.HEAVY, Unit.Role.ASSAULT, Unit.Role.ENGINEER]
	root.add_child(g); await process_frame; if g.battle == null: g.start(false)
	ok("cinque contro cinque, nessun avversario al computer", g.cpu == null and g.battle.units.size() == 10 and g.a_squadre)
	ok("chi comanda chi, blu e rossi", g.divisi == ([0, 0, 0, 0, 0] if n == 3 else [0, 1, 0, 1, 9]) and g.divisi_rossi == ([2, 1, 9, 1, 2] if n == 3 else [3, 2, 9, 2, 3]))
	ok("i rossi hanno la squadra scelta da loro, tutti con le armi di serie", g.battle.units.slice(5).map(func(u: Unit) -> int: return u.role) == m.rossi and g.battle.units.all(func(u: Unit) -> bool: return u.armamento == ""))
	var fine := Time.get_ticks_msec() + 45000; var ultimo := [-1, -1, -1]; var cambi := 0; var quinti := {}; var dove := {}
	while not g.battle.is_over and Time.get_ticks_msec() < fine:
		if g.cover.visible and not g.battle.is_over:   # SONO PRONTO
			var b: Array = g.cover_box.get_children().filter(func(c: Node) -> bool: return c is Button and not c.is_queued_for_deletion() and "PRONTO" in c.text.to_upper())
			if b.is_empty(): storti.append("coperto senza SONO PRONTO"); break
			cambi += 1; b[0].pressed.emit(); await process_frame; continue
		if not await attesa(func() -> bool: return pronto() or g.cover.visible): storti.append("fermo al round %d, tocca %d, squadra %d" % [g.battle.round_number, g.tocca, g.battle.current_team]); break
		if g.battle.is_over or g.cover.visible: continue
		var t: int = g.battle.current_team; var adesso := [g.battle.round_number, t, g.tocca]
		if g.viewer != t: storti.append("gioca %d ma si vede da %d" % [t, g.viewer])
		if g.tocca == 9 or g.lati[g.tocca] != t: storti.append("tocca a %d nel turno di %d" % [g.tocca, t])
		if adesso.slice(0, 2) == ultimo.slice(0, 2) and adesso[2] != ultimo[2] and not g.liberi(ultimo[2]).is_empty(): storti.append("%d interrotto" % ultimo[2])
		for x in g.battle.units: if g._di(x.id) == 9: if dove.get(x.id, x.cell) != x.cell: quinti[x.id] = 1
		for x in g.battle.units: dove[x.id] = x.cell
		ultimo = adesso; turni[g.tocca] = turni.get(g.tocca, 0); await un_turno()
	print("round %d, turni %s, mosse %d, cambi %d, quinti %s, vince %d, storti %s" % [g.battle.round_number, turni, mosse, cambi, quinti.keys(), g.battle.winner, storti.slice(0, 5)])
	ok("ognuno gioca solo i suoi, nel turno della sua squadra", storti.is_empty() and turni.size() == n and turni.values().min() > 1); ok("ci si passa il posto", cambi > 2); ok("i quinti li muove il computer", quinti.size() == n - 2)
	g.queue_free(); await process_frame; await process_frame; m.a_squadre = false; Giocatori.imposta()
