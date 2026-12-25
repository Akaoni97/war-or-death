extends SceneTree
## Relay locale: server Node vero (relay/server.mjs) + due istanze del
## gioco. Codice 6 caratteri, fallback ENet diretto -> relay, intenti
## confermati dall'host, snapshot lungo spezzato in buste, rientro token.
## Relay pubblico e due case vere: MANUAL TEST REQUIRED Nicholas/Luca.

var errori := 0


func _check(condizione: bool, testo: String) -> void:
	if not condizione:
		errori += 1
		print("ERRORE relay: ", testo)


func _aspetta(condizione: Callable, secondi := 8.0) -> bool:
	var fine := Time.get_ticks_msec() + int(secondi * 1000.0)
	while Time.get_ticks_msec() < fine:
		if bool(condizione.call()):
			return true
		await create_timer(0.05).timeout
	return bool(condizione.call())


func _init() -> void:
	await process_frame
	_check(ReteWar.RELAY_URL == "wss://war-or-death.onrender.com", "RELAY_URL deve puntare al relay Render di Nicholas")
	_check(ReteWar.new().relay_configurato(), "relay Render non risulta configurato")

	var server_path := ProjectSettings.globalize_path("res://../relay/server.mjs")
	OS.set_environment("PORT", "18788")
	var pid := OS.create_process("node", [server_path], false)
	_check(pid > 0, "server relay locale non partito (node assente?)")
	if pid <= 0:
		quit(1)
		return
	await create_timer(0.6).timeout

	var radice_host := Node.new(); radice_host.name = "HostRelay"; root.add_child(radice_host)
	var radice_client := Node.new(); radice_client.name = "ClientRelay"; root.add_child(radice_client)
	var host := ReteWar.new(); host.name = "ReteOnline"; radice_host.add_child(host)
	var client := ReteWar.new(); client.name = "ReteOnline"; radice_client.add_child(client)
	await process_frame
	for r in [host, client]:
		r.relay_url = "ws://127.0.0.1:18788"
		r.usa_websocket_prova = true # diretto di prova: sandbox senza UDP loopback
	var conferme_client: Array = []
	var snapshot_client: Array = []
	client.conferma.connect(func(seq: int, chi: int, azione: Dictionary) -> void: conferme_client.append([seq, chi, azione]))
	client.snapshot_ricevuto.connect(func(snap: Dictionary) -> void: snapshot_client.append(snap))
	var turno := [0]
	host.valida = func(azione: Dictionary, chi: int) -> bool:
		return chi == turno[0] and str(azione.get("type", "")) in ["move", "passa"]

	_check(host.crea_stanza("coop", "Nicholas", {"mappa": "magazzino"}, 27898, "127.0.0.1") == OK, "host non apre stanza")
	_check(await _aspetta(func() -> bool: return host.codice_relay.length() == 6), "codice relay 6 caratteri assente")
	_check(host.codice_invito == host.codice_relay, "codice mostrato non e quello relay")
	_check(host.codice_copia.begins_with(host.codice_relay + "-"), "codice copia senza relay+diretto")

	# Fallback vero: codice combinato con diretto morto -> dopo 4 s relay.
	var combinato_morto := host.codice_relay + "-" + ReteWar.codifica_codice("127.0.0.1", 27999, 7)
	_check(client.unisci(combinato_morto, "Luca") == OK, "client non parte col codice combinato")
	_check(await _aspetta(func() -> bool: return host.connesso and client.connesso, 10.0), "fallback relay non connette")
	_check(client.trasporto == "relay" and host._trasporto_remoto == "relay", "trasporto non e relay dopo fallback")
	_check(host.nomi == ["Nicholas", "Luca"] and client.nomi == ["Nicholas", "Luca"], "nomi via relay diversi")

	client.imposta_pronto(true)
	_check(await _aspetta(func() -> bool: return host.puo_avviare()), "pronto via relay non arriva")
	var config := {"modo": "coop", "mappa": "magazzino", "seme": 31337, "primo": 0, "squadre": [Battle.SQUAD, Battle.SQUAD], "avversario": "swat", "sbloccate": []}
	_check(host.avvia_partita(config), "host non avvia via relay")
	_check(await _aspetta(func() -> bool: return client.avviata and int(client.config.get("seme", 0)) == 31337), "config via relay non arriva")
	_check(host.invia_intento({"type": "move", "unit": 0, "to": Vector2i(2, 9)}), "intento host via relay rifiutato")
	turno[0] = 1
	_check(await _aspetta(func() -> bool: return conferme_client.size() == 1), "conferma via relay non arriva")
	client.invia_intento({"type": "passa"})
	_check(await _aspetta(func() -> bool: return host.ultimo_seq == 2 and conferme_client.size() == 2), "intento client via relay non confermato")

	# Snapshot oltre 64 KB: deve arrivare spezzato e ricomposto intero.
	host.registro.append({"seq": 99, "giocatore": 0, "azione": {"type": "nota", "testo": "x".repeat(90000)}})
	host.registra_hash(2, 111)
	client.registra_hash(2, 222)
	_check(await _aspetta(func() -> bool: return not snapshot_client.is_empty()), "snapshot lungo via relay assente")
	if not snapshot_client.is_empty():
		var reg: Array = snapshot_client[-1].get("registro", [])
		_check(reg.size() == 3 and str(reg[-1].azione.testo).length() == 90000, "snapshot spezzato ricomposto male")
	host.registro.pop_back()

	# Caduta relay client + rientro automatico con token, snapshot replay.
	snapshot_client.clear()
	client._relay._ws.close()
	_check(await _aspetta(func() -> bool: return not host.connesso), "host non vede caduta relay")
	_check(await _aspetta(func() -> bool: return host.connesso and client.connesso and client.avviata, 12.0), "rientro relay non riuscito")
	_check(await _aspetta(func() -> bool: return not snapshot_client.is_empty()), "snapshot rientro relay assente")
	client.chiudi()
	host.chiudi()
	await process_frame

	# Solo codice di 6 caratteri, stanza nuova.
	_check(host.crea_stanza("deathmatch", "Nicholas", {}, 27898, "127.0.0.1") == OK, "seconda stanza non apre")
	_check(await _aspetta(func() -> bool: return host.codice_relay.length() == 6), "secondo codice relay assente")
	_check(client.unisci(host.codice_relay, "Luca") == OK, "client non parte col solo codice 6")
	_check(await _aspetta(func() -> bool: return host.connesso and client.connesso and client.modo == "deathmatch"), "solo codice 6 non connette")
	client.chiudi()
	host.chiudi()
	OS.kill(pid)
	if errori == 0:
		print("VERIFICA RELAY OK: codice 6, fallback ENet->relay, intenti, snapshot spezzato, rientro")
	quit(1 if errori > 0 else 0)
