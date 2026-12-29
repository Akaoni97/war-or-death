extends SceneTree
## Amici e lobby: server vero in locale (relay/server.mjs) e due giochi. Codice, richiesta, chi e in linea, ENTRA, chiamata,
## la stanza che resta dopo la partita, il cambio di gioco, il rientro di chi riapre il gioco. Fra due case: da provare a mano.

var errori := 0
func _check(c: bool, t: String) -> void: if not c: errori += 1; print("ERRORE amici: ", t)
func _aspetta(c: Callable, secondi := 8.0) -> bool:
	var fine := Time.get_ticks_msec() + int(secondi * 1000.0)
	while Time.get_ticks_msec() < fine:
		if bool(c.call()): return true
		await create_timer(0.03).timeout
	return bool(c.call())


func _gioco(nome: String) -> Array:
	var su := Node.new(); su.name = "Gioco" + nome; root.add_child(su); var r := ReteWar.new(); r.name = "ReteOnline"; r.relay_url = "ws://127.0.0.1:18792"; r.usa_websocket_prova = true; su.add_child(r)
	var a := Amici.new(); a.name = "Amici"; a.rete = r; a.file = "user://prova_amici_%s.cfg" % nome; r.add_child(a); return [r, a]


func _init() -> void:
	await process_frame
	for n in ["n", "l", "t"]: DirAccess.remove_absolute(ProjectSettings.globalize_path("user://prova_amici_%s.cfg" % n))
	OS.set_environment("PORT", "18792"); var pid := OS.create_process("node", [ProjectSettings.globalize_path("res://../relay/server.mjs")], false)
	_check(pid > 0, "server locale non partito"); await create_timer(0.6).timeout
	var x := _gioco("n"); var y := _gioco("l"); var host: ReteWar = x[0]; var a: Amici = x[1]; var ospite: ReteWar = y[0]; var b: Amici = y[1]
	_check(host.posto != "" and host.posto != ospite.posto, "due giochi con lo stesso posto")
	a.accendi(); b.accendi()
	_check(await _aspetta(func() -> bool: return a.codice.length() == 8 and b.codice.length() == 8), "codici amico assenti")
	_check(a.aggiungi("ABC") != "" and a.aggiungi(a.codice) != "", "codice sbagliato o mio accettato")
	_check(a.aggiungi(Amici.bello(b.codice).to_lower()) == "", "aggiungi non va")
	_check(await _aspetta(func() -> bool: return b.richieste.has(a.codice)), "la richiesta non arriva"); _check(b.righe()[0].tipo == "chiede" and a.righe()[0].tipo == "attesa", "righe prima di accettare")
	b.accetta(a.codice); _check(await _aspetta(func() -> bool: return a.quanti_in_linea() == 1 and b.quanti_in_linea() == 1), "accettato ma non si vedono")
	_check(a.righe()[0].tipo == "menu", "in linea ma la riga dice altro")

	# La stanza si vede e si entra senza codice.
	host.crea_stanza("coop", "Nicholas", {"gioco": "zombie", "campo": "presidio", "mappa": "magazzino"}, 27896, "127.0.0.1")
	_check(await _aspetta(func() -> bool: return b.righe()[0].tipo == "stanza"), "l'amico non vede la stanza"); _check(b.righe()[0].game == "zombie", "non dice a cosa si gioca")
	var chiamate := []; b.chiamata.connect(func(d: Dictionary) -> void: chiamate.append(d)); a.chiama(b.codice)
	_check(await _aspetta(func() -> bool: return chiamate.size() == 1), "la chiamata non arriva"); if not chiamate.is_empty(): _check(chiamate[0].room == host.codice_relay, "chiamata senza stanza")
	ospite.unisci(b.righe()[0].room, "Luca"); _check(await _aspetta(func() -> bool: return host.connesso and ospite.connesso), "ENTRA non entra")
	_check(await _aspetta(func() -> bool: return b.righe()[0].tipo == "stanza_piena" or b.righe()[0].tipo == "stanza"), "stato stanza piena")
	_check(ospite.config.get("campo", "") == "presidio", "chi entra non sa la mappa")

	# Partita, ritorno in stanza di uno e poi dell'altro, cambio di gioco, seconda partita. Mai un codice.
	ospite.imposta_pronto(true); _check(await _aspetta(func() -> bool: return host.puo_avviare()), "pronto non arriva")
	host.avvia_partita({"modo": "coop", "gioco": "zombie", "campo": "presidio", "seme": 77}); _check(await _aspetta(func() -> bool: return ospite.avviata), "partita non parte")
	host.invia_intento({"type": "passa"}); _check(await _aspetta(func() -> bool: return ospite.ultimo_seq == 1), "mossa persa")
	ospite.torna_in_stanza(); _check(not ospite.avviata and ospite.connesso and host.connesso, "chi torna prima cade")
	var rigioca := [0]; ospite.partita_da_avviare.connect(func(_c: Dictionary) -> void: rigioca[0] += 1)
	ospite._relay._ws.close(); _check(await _aspetta(func() -> bool: return not host.connesso) and await _aspetta(func() -> bool: return host.connesso and ospite.connesso, 12.0), "caduto in stanza, non rientra")
	_check(not ospite.avviata, "rientrato nella partita gia finita")
	host.torna_in_stanza(); _check(not host.puo_avviare(), "si parte senza che l'altro sia pronto")
	host.cambia_gioco("deathmatch", {"mappa": "favela"}); _check(await _aspetta(func() -> bool: return ospite.modo == "deathmatch" and ospite.config.get("mappa", "") == "favela"), "il cambio di gioco non arriva")
	ospite.imposta_pronto(true); _check(await _aspetta(func() -> bool: return host.puo_avviare()), "pronto alla seconda"); host.avvia_partita({"modo": "deathmatch", "seme": 78})
	_check(await _aspetta(func() -> bool: return ospite.avviata and rigioca[0] == 1 and ospite.ultimo_seq == 0), "la seconda partita non parte")
	host.invia_intento({"type": "passa"}); _check(await _aspetta(func() -> bool: return ospite.ultimo_seq == 1), "mossa persa alla seconda")

	# Chi ospita torna in stanza e cambia gioco mentre l'altro guarda ancora il riepilogo: quando rientra (Musica.torna_stanza) vede quello nuovo.
	host.torna_in_stanza(); host.cambia_gioco("coop", {"gioco": "bottino", "storia": "negozietto"}); await _aspetta(func() -> bool: return false, 0.6)
	ospite.torna_in_stanza(); ospite.imposta_pronto(false); _check(await _aspetta(func() -> bool: return ospite.modo == "coop" and ospite.config.get("gioco", "") == "bottino"), "chi rientra dopo vede il gioco vecchio")
	ospite.imposta_pronto(true); _check(await _aspetta(func() -> bool: return host.puo_avviare()), "pronto alla terza"); host.avvia_partita({"modo": "coop", "gioco": "bottino", "storia": "negozietto", "seme": 79})
	_check(await _aspetta(func() -> bool: return ospite.avviata and ospite.ultimo_seq == 0), "la terza partita non parte")
	host.invia_intento({"type": "passa"}); _check(await _aspetta(func() -> bool: return ospite.ultimo_seq == 1), "mossa persa alla terza")

	# Chi chiude il gioco a meta partita e lo riapre rientra; un estraneo no.
	var stanza := host.codice_relay; ospite._relay._ws.close(); ospite._relay._attivo = false; ospite.attivo = false; y[1].spegni(); ospite.get_parent().free()
	_check(await _aspetta(func() -> bool: return not host.connesso), "non vede chi ha chiuso il gioco")
	var z := _gioco("t"); var estraneo: ReteWar = z[0]; estraneo.unisci(stanza, "Estraneo"); await _aspetta(func() -> bool: return not estraneo.attivo, 4.0)
	_check(not host.connesso and not estraneo.attivo, "un estraneo entra a partita iniziata")
	y = _gioco("l"); ospite = y[0]; b = y[1]; b.accendi(); _check(await _aspetta(func() -> bool: return b.quanti_in_linea() == 1), "riaperto il gioco, lista persa")
	_check(await _aspetta(func() -> bool: return b.righe()[0].tipo == "rientra"), "non propone RIENTRA")
	if b.righe()[0].has("room"): ospite.unisci(b.righe()[0].room, "Luca")
	_check(await _aspetta(func() -> bool: return ospite.connesso and ospite.avviata and ospite.ultimo_seq == 1), "non rientra in partita")

	# Chi ospita chiude: l'altro lo sa subito e non resta appeso.
	host.torna_in_stanza(); host.chiudi(); _check(await _aspetta(func() -> bool: return ospite.chiusa), "stanza chiusa in partita non segnalata")
	host.crea_stanza("coop", "Nicholas", {}, 27896, "127.0.0.1"); await _aspetta(func() -> bool: return host.codice_relay != ""); ospite.unisci(host.codice_relay, "Luca")
	_check(await _aspetta(func() -> bool: return host.connesso and ospite.connesso), "terza stanza"); ospite.chiudi(); _check(await _aspetta(func() -> bool: return not host.connesso), "uscita non vista")
	estraneo.unisci(host.codice_relay, "Altro"); _check(await _aspetta(func() -> bool: return host.connesso and estraneo.connesso), "il posto non si libera"); host.chiudi()
	_check(await _aspetta(func() -> bool: return not estraneo.attivo), "stanza chiusa, l'altro ci resta dentro")
	b.togli(a.codice); _check(await _aspetta(func() -> bool: return a.quanti_in_linea() == 0), "tolto ma lo vedo ancora"); _check(b.richieste.is_empty(), "chi ho tolto mi richiede")
	OS.kill(pid); for n in ["n", "l", "t"]: DirAccess.remove_absolute(ProjectSettings.globalize_path("user://prova_amici_%s.cfg" % n))
	for g in [x, y, z]: g[1].spegni(); g[0].chiudi()
	await process_frame
	if errori == 0: print("VERIFICA AMICI OK: codice, richiesta, in linea, ENTRA, chiamata, stanza dopo la partita, cambio gioco, rientro, chiusura")
	quit(1 if errori > 0 else 0)
