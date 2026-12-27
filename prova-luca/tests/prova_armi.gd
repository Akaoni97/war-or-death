extends SceneTree
## Ogni arma del roster ha i suoi suoni e il suo cambio di caricatore (audio/armi.gd, operatori/ricarica.gd). Le regole delle armi: prova_armeria.gd.
## Uso: godot --headless --path . -s tests/prova_armi.gd
var bad := 0


func ok(nome: String, cond: bool) -> void: bad += int(not cond); print("OK " if cond else "ERRORE ", nome)


## Il gesto va avanti di dt senza aspettare i fotogrammi.
func _avanti(p: Pedina, dt: float) -> void:
	if p._gesto != null: p._gesto.custom_step(dt)
	p._passo(dt)


func _init() -> void:
	await process_frame
	var ag: Node = root.get_node("AudioGioco"); var armi: SuoniArmi = ag.armi; var qui := Vector3(8, 0, 8); var la := Vector3(10, 0, 8); var nomi: Array = Armeria.ARMI.values().map(func(a: Dictionary) -> String: return a.suono) + [SuoniArmi.SPECIALE]
	# tutti i campioni che il gioco puo chiedere
	var voluti: Array[String] = ["dardo_1"]; var mancano: Array[String] = []
	for v in ["passaggio", "rimbalzo", "imbraccia", "granata", "coltello"]: for k in SuoniArmi.VARIANTI.get(v, 2): voluti.append("%s_%d" % [v, k + 1])
	for a: String in nomi:
		for l in ["capannone", "uffici", "sala", "strada", "monte"]: voluti.append("coda_%s_%s" % [a, l])
		for k in SuoniArmi.VARIANTI.get("sparo_" + a, 2): voluti.append("sparo_%s_%d" % [a, k + 1])
		voluti.append_array(["sparo_%s_lontano" % a, "ricarica_" + a, "bossoli_%s_1" % a, "bossoli_%s_2" % a])
	for n: String in Armeria.ARMI: if Armeria.ARMI[n].raffica[0] > 1: for k in ["1", "2", "3", "lontano"]: voluti.append("raffica_%s_%s" % [Armeria.ARMI[n].suono, k])
	for n in voluti: if armi._campione(n) == null: mancano.append(n)
	ok("campioni delle armi: %d, mancano %s" % [voluti.size(), mancano], mancano.is_empty())
	ok("ogni arma ha la sua voce, nessuna in comune", nomi.size() == Armeria.ARMI.size() + 1 and range(nomi.size()).all(func(i: int) -> bool: return nomi.find(nomi[i]) == i))
	ok("chi non sceglie sente quella di sempre", SuoniArmi.NOMI.keys().all(func(r: int) -> bool: return r > Unit.Role.SCOUT or Armeria.ARMI[Armeria.DI_SERIE[r]].suono == SuoniArmi.NOMI[r]))
	# la raffica dura quanto i colpi che si vedono
	for n: String in Armeria.ARMI:
		var q: Array = Armeria.ARMI[n].raffica; if q[0] < 2: continue
		var s := armi._campione("raffica_%s_1" % Armeria.ARMI[n].suono).get_length(); var ultimo: float = (q[0] - 1) * q[1]; var coda := 0.95 if Armeria.ARMI[n].grosso > 1.25 else 0.6   # i calibri grossi hanno piu coda
		ok("raffica %s: %.2f s, ultimo colpo a %.2f" % [n, s, ultimo], s > ultimo + 0.18 and s < ultimo + coda)
	# chi spara: un suono per attacco, l'eco del posto, e chi non si vede si sente solo da lontano
	for caso in [["Magazzino", "capannone"], ["Uffici", "uffici"], ["Supermercato", "sala"], ["Favela", "strada"], ["Trincee", "monte"], ["Ospedale", "uffici"]]:
		ag.imposta_mappa(caso[0]); armi.suonati.clear(); ag.sparo(Unit.Role.SNIPER, Vector3(12, 0, 8) if caso[0] == "Magazzino" else Vector3(0.5, 0, 0.5), la)   # nel Magazzino l'eco cambia per zona (acustica_be.gd): l'angolo e in strada, il capannone sta al centro
		ok("eco in %s" % caso[0], armi.suonati[0].begins_with("sparo_cecchino_") and armi.suonati[1] == "coda_cecchino_" + caso[1])
	ag.imposta_mappa("Ospedale"); armi.suonati.clear(); ag.sparo(Unit.Role.SNIPER, Vector3(11.5, 0, 5.5), la); ok("nel cortile dell'ospedale l'eco e aperta", armi.suonati[1] == "coda_cecchino_strada")
	ag.imposta_mappa("Magazzino"); armi.suonati.clear(); ag.sparo(Unit.Role.HEAVY, qui, la, true, 6, 0.08); ok("la raffica e un suono solo", armi.suonati.size() == 1 and armi.suonati[0].begins_with("raffica_pesante_")); await create_timer(0.55).timeout; ok("poi l'eco", "coda_pesante_capannone" in armi.suonati)
	armi.suonati.clear(); ag.sparo(Unit.Role.HEAVY, qui, la, false, 6, 0.08); ok("chi non si vede: colpo sordo, senza direzione", armi.suonati == (["raffica_pesante_lontano"] as Array[String]) and armi._lettori.filter(func(p: AudioStreamPlayer) -> bool: return p.playing and p.stream == armi._campione("raffica_pesante_lontano")).all(func(p: AudioStreamPlayer) -> bool: return p.bus == &"Effetti"))
	armi.suonati.clear(); ag.sparo(Unit.Role.MEDIC, qui, la, true, 1, 0.1, true); ok("arma speciale: la sua voce", armi.suonati[0].begins_with("sparo_speciale_"))
	var visti := {}; var prima := ""; var doppi := 0
	for i in 40: var n := armi._una("raffica_genio"); doppi += int(n == prima); prima = n; visti[n] = true
	ok("varianti: tutte, mai due volte di fila la stessa", visti.size() == 3 and doppi == 0)
	ok("canali di lato e tetto al volume", AudioServer.get_bus_send(AudioServer.get_bus_index("Lato -2")) == &"Effetti" and AudioServer.get_bus_effect(AudioServer.get_bus_index("Effetti"), 0) is AudioEffectHardLimiter)
	# la ricarica: il gesto finisce insieme al suono, e un comando lo interrompe
	var mondo := Node3D.new(); root.add_child(mondo)
	for n: String in Armeria.ARMI:
		var v: Dictionary = Armeria.ARMI[n]; var r: int = v.chi[0]; var u := Unit.new(0, 0, r, Vector2i(r, 3)); u.armamento = n
		var p := Pedina.new(); mondo.add_child(p); p.setup(u, StandardMaterial3D.new(), Color.WHITE)
		var fine := Ricarica.durata(v.gesto, p.arma.punti) * float(v.get("lento", 1.0)); var suono := armi._campione("ricarica_" + v.suono).get_length()
		ok("ricarica %s: gesto %.2f s, suono %.2f" % [n, fine + 0.22, suono], fine + 0.22 > suono - 0.6 and fine + 0.22 < suono + 0.35)
		var usciti: Array[int] = [0]; p.espelle.connect(func(q: int) -> void: usciti[0] += q)
		p.ricarica(); var parte := p.posa == "gesto" and p._ric >= 0.0; for k in 60: _avanti(p, fine / 50.0)
		ok("%s: ricarica fino in fondo e torna a posto, bossoli %d" % [n, usciti[0]], parte and p._ric < 0.0 and p.posa != "gesto" and p.ossa.caricatore == Scheletro.AL_POSTO and (usciti[0] > 0) == (not p.da_sola() and v.gesto not in ["pompa"]))
		p.ricarica(); for k in 12: _avanti(p, fine / 40.0)
		p.pose("aim"); await process_frame; ok("%s: un comando la interrompe" % n, p.posa == "aim" and p._gesto == null and p._ric < 0.0 and not is_instance_valid(p._tiene))
		p.impugna(true); ok("arma speciale: un colpo solo", p.raffica[0] == 1 and p.grosso > 2.0 and p.suono() == SuoniArmi.SPECIALE); p.impugna(false); ok("poi torna la sua", p.raffica == v.raffica and p.suono() == v.suono)
	mondo.free()
	# in partita: chi ha l'arma speciale la usa finche ha colpi, poi torna la sua
	seed(5); Sorteggio.attivo = false; Libreria.blu = [0, 1, 4, 5, 2]
	var g: Node = load("res://partita/partita.tscn").instantiate(); g.map = Mappa.new(); root.add_child(g); await process_frame; g.start(false); var b: BattagliaTattica = g.battle; var u: UnitaCarte = b.units[0]; var t: UnitaCarte = b.units[5]
	for q in b.units: q.cell = Vector2i(1 + q.id, 14 if q.id < 5 else 1); g.pieces[q.id].cell = q.cell; g.pieces[q.id].position = Mappa.at(q.cell)
	for q: Array in [[0, Vector2i(9, 8)], [5, Vector2i(12, 8)]]: b.units[q[0]].cell = q[1]; g.pieces[q[0]].cell = q[1]; g.pieces[q[0]].position = Mappa.at(q[1])
	u.arma = 1; g.viewer = 0
	for giro in 2:
		u.ap = 2; u.has_shot = false; u.mira = 100; t.hp = 9; g.pieces[5].hp = 9; b._visible[0][5] = true; armi.suonati.clear()
		await g._act({type = "shoot", unit = 0, target = 5}); await create_timer(0.3).timeout; var sparo := armi.suonati.filter(func(n: String) -> bool: return n.begins_with("sparo_") or n.begins_with("raffica_"))
		ok("in partita, colpo %d: %s, arma rimasta %d" % [giro + 1, sparo, u.arma], sparo.size() == 1 and sparo[0].begins_with("sparo_speciale_" if giro == 0 else "raffica_assalto_") and u.arma == 0)
	g.queue_free(); await process_frame
	print("PROVA ARMI: ", "OK" if bad == 0 else "ERRORI %d" % bad); quit(bad)
