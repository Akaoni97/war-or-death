extends SceneTree
## La stanza da tre e da quattro, senza partita: chi entra e dove si siede, piena, chi esce, chi cade e rientra, chi ospita che allarga e stringe. Uno entra diretto, gli altri dal relay vero (relay/server.mjs, in locale).
var bad := 0; var h: ReteWar; var o: Array[ReteWar] = []
func ok(n: String, v: bool) -> void:
	print("OK      " if v else "ERRORE  ", n)
	if not v: bad += 1
func aspetta(c: Callable, s := 10.0) -> bool:
	var fine := Time.get_ticks_msec() + int(s * 1000)
	while Time.get_ticks_msec() < fine:
		if c.call(): return true
		await create_timer(0.04).timeout
	return false
func nuova(nome: String) -> ReteWar:
	var n := Node.new(); n.name = nome; root.add_child(n); var r := ReteWar.new(); r.name = "ReteOnline"; n.add_child(r); r.relay_url = "ws://127.0.0.1:18791"; r.usa_websocket_prova = true; return r
func uguali() -> bool: return o.filter(func(r: ReteWar) -> bool: return r.connesso).all(func(r: ReteWar) -> bool: return r.nomi == h.nomi and r._pronti == h._pronti and r.nomi[r.giocatore] == r._nome_locale)


func _init() -> void:
	await process_frame; OS.set_environment("PORT", "18791"); var pid := OS.create_process("node", [ProjectSettings.globalize_path("res://../relay/server.mjs")], false); await create_timer(0.7).timeout
	h = nuova("Ospita"); for i in 4: o.append(nuova("Entra%d" % i))
	await process_frame; var c4 := {"persone": 4, "lati": [0, 0, 1, 1], "mappa": "magazzino"}
	h.crea_stanza("deathmatch", "Anna", c4, 27897, "127.0.0.1"); ok("il codice del relay arriva", await aspetta(func() -> bool: return h.codice_relay.length() == 6))
	ok("stanza da quattro: manca gente, non si parte", h.quanti == 4 and h.posti_liberi() == 3 and not h.connesso and not h.puo_avviare())
	o[0].unisci(h.codice_diretto, "Bruno"); ok("il primo entra diretto", await aspetta(func() -> bool: return o[0].connesso and o[0].giocatore == 1 and o[0].quanti == 4))
	ok("e non basta", not h.connesso and h.posti_liberi() == 2)
	o[1].unisci(h.codice_relay, "Carla"); await aspetta(func() -> bool: return o[1].connesso); o[2].unisci(h.codice_relay, "Dario"); ok("gli altri due dal relay, ognuno al suo posto", await aspetta(func() -> bool: return h.connesso and o[2].connesso and o[1].giocatore == 2 and o[2].giocatore == 3 and uguali()))
	o[3].unisci(h.codice_diretto, "Elena"); ok("il quinto trova pieno, e sa perche", await aspetta(func() -> bool: return "quattro" in o[3].ultimo_stato) and not o[3].connesso and h.nomi.count("Elena") == 0); o[3].chiudi()
	for i in 2: o[i].imposta_pronto(true)
	await aspetta(func() -> bool: return h._pronti == [true, true, true, false]); ok("manca un pronto: non si parte", not h.puo_avviare()); o[2].imposta_pronto(true); ok("tutti pronti si", await aspetta(func() -> bool: return h.puo_avviare()) and await aspetta(uguali))
	h.cambia_gioco("deathmatch", c4.merged({lati = [0, 1, 0, 1]}, true)); ok("girate le squadre lo sanno tutti, e si torna a dire pronto", await aspetta(func() -> bool: return o.slice(0, 3).all(func(r: ReteWar) -> bool: return r.config.get("lati") == [0, 1, 0, 1] and r._pronti == [true, false, false, false])))
	h.cambia_gioco("coop", {"persone": 3, "gioco": "zombie"}); ok("in quattro non si passa a un gioco da tre: " + h.ultimo_stato, h.quanti == 4 and h.modo == "deathmatch")
	o[0].chiudi(); ok("chi chiude lascia il posto", await aspetta(func() -> bool: return h.posti_liberi() == 1 and not h.connesso))
	h.cambia_gioco("coop", {"persone": 3, "gioco": "zombie"}); ok("in tre invece si: la stanza si stringe e ognuno sa dove sta", h.quanti == 3 and h.connesso and await aspetta(func() -> bool: return o[1].giocatore == 1 and o[2].giocatore == 2 and o[1].quanti == 3 and uguali()) and h.nomi == ["Anna", "Carla", "Dario"])
	o[2].chiudi(); ok("anche dal relay chi esce lascia il posto", await aspetta(func() -> bool: return not h.connesso and h.nomi[2] == "")); o[0].unisci(h.codice_diretto, "Bruno"); ok("e ci si siede un altro", await aspetta(func() -> bool: return h.connesso and o[0].giocatore == 2 and uguali()))
	# in partita
	for i in 2: o[i].imposta_pronto(true)
	await aspetta(h.puo_avviare); var fatte := [[], [], []]; for i in 2: o[i].conferma.connect(func(s: int, chi: int, _a: Dictionary) -> void: fatte[i].append([s, chi]))
	h.valida = func(a: Dictionary, chi: int) -> bool: return a.get("unit") == chi
	ok("parte per tutti", h.avvia_partita({"seme": 7, "persone": 3, "gioco": "zombie"}) and await aspetta(func() -> bool: return o[0].avviata and o[1].avviata))
	o[0].invia_intento({"type": "passa", "unit": 2}); await aspetta(func() -> bool: return h.ultimo_seq == 1); o[1].invia_intento({"type": "passa", "unit": 1}); await aspetta(func() -> bool: return h.ultimo_seq == 2); h.invia_intento({"type": "passa", "unit": 0}); h.invia_intento_cpu({"type": "x", "unit": Giocatori.COMPUTER})
	ok("le mosse hanno il nome di chi le fa, e le ricevono tutti %s" % str(fatte[0]), await aspetta(func() -> bool: return fatte[0].size() == 4 and fatte[1].size() == 4) and fatte[0] == [[1, 2], [2, 1], [3, 0], [4, 9]] and fatte[1] == fatte[0])
	var detto := []; o[1].rifiuto.connect(func(m: String) -> void: detto.append(m)); o[1].invia_intento({"type": "passa", "unit": 2}); ok("la mossa fatta al posto di un altro no", await aspetta(func() -> bool: return detto.size() == 1) and h.ultimo_seq == 4)
	# cade uno: aspettano tutti. Un estraneo non prende il suo posto
	var foto := []; o[1].snapshot_ricevuto.connect(func(s: Dictionary) -> void: foto.append(s)); o[1]._relay._ws.close(); ok("cade uno: si ferma anche l'altro", await aspetta(func() -> bool: return not h.connesso and not o[0].connesso)); ok("e non si gioca", not h.invia_intento({"type": "passa", "unit": 0}))
	o[3].unisci(h.codice_diretto, "Elena"); ok("a partita iniziata un estraneo resta fuori", await aspetta(func() -> bool: return "aspetta il giocatore" in o[3].ultimo_stato)); o[3].chiudi()
	ok("rientra da solo e si riparte tutti", await aspetta(func() -> bool: return h.connesso and o[0].connesso and o[1].connesso and not foto.is_empty(), 15.0) and foto[-1].registro.size() == 4 and uguali())
	for r in o + [h]: r.chiudi()
	OS.kill(pid); await process_frame; print("ERRORI %d" % bad); quit(bad)
