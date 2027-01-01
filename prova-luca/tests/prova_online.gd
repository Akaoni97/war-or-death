extends SceneTree
## Online locale: due istanze ENet su 127.0.0.1, stanza/codice, pronti,
## intenti validati dall'host, CPU coop, hash/snapshot, disconnessione/rientro.
## Internet vero resta MANUAL TEST REQUIRED Nicholas/Luca da case diverse.

var errori := 0


func _check(condizione: bool, testo: String) -> void:
	if not condizione:
		errori += 1
		print("ERRORE online: ", testo)


func _aspetta(condizione: Callable, secondi := 5.0) -> bool:
	var fine := Time.get_ticks_msec() + int(secondi * 1000.0)
	while Time.get_ticks_msec() < fine:
		if bool(condizione.call()):
			return true
		await create_timer(0.05).timeout
	return bool(condizione.call())


func _init() -> void:
	await process_frame
	# Codice invito: IP/porta/PIN andata e ritorno, rifiuti puliti.
	var codice := ReteWar.codifica_codice("203.0.113.7", 27815, 1234)
	var dati := ReteWar.decodifica_codice(codice)
	_check(dati.get("ip") == "203.0.113.7" and dati.get("porta") == 27815 and dati.get("pin") == 1234, "codice invito non torna")
	_check(ReteWar.decodifica_codice("sbagliato").is_empty(), "codice sbagliato accettato")

	var radice_host := Node.new(); radice_host.name = "HostProva"; root.add_child(radice_host)
	var radice_client := Node.new(); radice_client.name = "ClientProva"; root.add_child(radice_client)
	var host := ReteWar.new()
	host.name = "ReteOnline"
	radice_host.add_child(host)
	var client := ReteWar.new()
	client.name = "ReteOnline"
	radice_client.add_child(client)
	await process_frame
	host.usa_websocket_prova = true
	client.usa_websocket_prova = true
	# Qui solo la strada diretta: il relay vero risponde quando vuole e cambia il codice a meta prova. Il relay lo guarda prova_relay.gd.
	host.relay_url = ""
	client.relay_url = ""

	var conferme_host: Array = []
	var conferme_client: Array = []
	var rifiuti_client: Array = []
	var snapshot_client: Array = []
	host.conferma.connect(func(seq: int, chi: int, azione: Dictionary) -> void: conferme_host.append([seq, chi, azione]))
	client.conferma.connect(func(seq: int, chi: int, azione: Dictionary) -> void: conferme_client.append([seq, chi, azione]))
	client.rifiuto.connect(func(motivo: String) -> void: rifiuti_client.append(motivo))
	client.snapshot_ricevuto.connect(func(snap: Dictionary) -> void: snapshot_client.append(snap))

	# Validatore finto ma con la stessa forma della partita: turno alternato.
	var turno := [0]
	host.valida = func(azione: Dictionary, chi: int) -> bool:
		if chi == Giocatori.COMPUTER:
			return str(azione.get("type", "")) == "end_turn"
		return chi == turno[0] and str(azione.get("type", "")) in ["move", "passa"]

	_check(host.crea_stanza("coop", "Nicholas", {"mappa": "magazzino"}, 27899, "127.0.0.1") == OK, "host non apre stanza")
	_check(host.codice_invito.length() == 14, "codice stanza assente")
	_check(client.unisci(host.codice_invito, "Luca") == OK, "client non parte")
	_check(await _aspetta(func() -> bool: return host.connesso and client.connesso), "due istanze non connesse")
	_check(host.nomi == ["Nicholas", "Luca"] and client.nomi == ["Nicholas", "Luca"], "nomi stanza diversi")
	_check(not host.puo_avviare(), "host parte senza pronti")
	client.imposta_pronto(true)
	_check(await _aspetta(func() -> bool: return host.puo_avviare()), "pronto client non arriva")
	var config := {"modo": "coop", "mappa": "magazzino", "seme": 4242, "primo": 0, "squadre": [Battle.SQUAD, Battle.SQUAD], "avversario": "swat", "sbloccate": []}
	_check(host.avvia_partita(config), "host non avvia")
	_check(await _aspetta(func() -> bool: return client.avviata and int(client.config.get("seme", 0)) == 4242), "config/seme non arrivano al client")

	# Fuori turno: host rifiuta, nessuna conferma, registro fermo.
	client.invia_intento({"type": "move", "unit": 0, "to": Vector2i(2, 9)})
	_check(await _aspetta(func() -> bool: return not rifiuti_client.is_empty()), "intento fuori turno non rifiutato")
	_check(host.ultimo_seq == 0 and conferme_client.is_empty(), "intento rifiutato confermato lo stesso")

	# Turno host, poi client, poi CPU coop: seq 1,2,3 identiche ovunque.
	_check(host.invia_intento({"type": "move", "unit": 0, "to": Vector2i(2, 9)}), "intento host rifiutato")
	turno[0] = 1
	_check(await _aspetta(func() -> bool: return conferme_client.size() == 1), "conferma host non arriva al client")
	client.invia_intento({"type": "passa"})
	_check(await _aspetta(func() -> bool: return conferme_host.size() == 2 and conferme_client.size() == 2), "conferma client non torna")
	_check(host.invia_intento_cpu({"type": "end_turn"}), "intento CPU rifiutato")
	_check(await _aspetta(func() -> bool: return conferme_client.size() == 3), "conferma CPU non arriva")
	_check(host.registro.size() == 3 and client.registro.size() == 3, "registri diversi")
	_check(str(host.registro) == str(client.registro), "registro azioni non identico")

	# Hash diverso: host rimanda snapshot completo.
	host.registra_hash(3, 111)
	client.registra_hash(3, 222)
	_check(await _aspetta(func() -> bool: return not snapshot_client.is_empty()), "snapshot dopo hash diverso assente")
	_check(not snapshot_client.is_empty() and int(snapshot_client[-1].get("seq", 0)) == 3, "snapshot seq sbagliata")

	# Disconnessione e rientro con stesso codice/token: snapshot per replay.
	var codice_stanza := host.codice_invito
	client.chiudi()
	_check(await _aspetta(func() -> bool: return not host.connesso), "host non vede disconnessione")
	snapshot_client.clear()
	_check(client.unisci(codice_stanza, "Luca") == OK, "rientro non parte")
	_check(await _aspetta(func() -> bool: return host.connesso and client.connesso and client.avviata), "rientro non riuscito")
	_check(await _aspetta(func() -> bool: return not snapshot_client.is_empty() and int(snapshot_client[-1].get("seq", 0)) == 3), "snapshot rientro assente")

	# Stanza UI si costruisce e mostra codice/giocatori.
	var stanza := StanzaOnline.new()
	stanza.rete = host
	root.add_child(stanza)
	await process_frame
	stanza.apri("coop", false, {})
	await process_frame
	_check(stanza.visible and stanza._codice_mio.text == codice_stanza, "stanza UI senza codice")
	_check(stanza.dentro() and "Nicholas" in stanza.nome_di(0) and "Luca" in stanza.nome_di(1), "stanza UI senza giocatori")

	client.chiudi()
	host.chiudi()

	# Aggancio partita vera: config online, viewer e validazione turno/unita.
	var rete: Node = root.get_node_or_null("ReteOnline")
	_check(rete != null, "autoload ReteOnline assente")
	if rete != null:
		rete.attivo = true; rete.avviata = true; rete.host = true; rete.connesso = true
		rete.modo = "coop"; rete.giocatore = 0; rete.nomi.assign(["Nicholas", "Luca"])
		rete.config = {"modo": "coop", "mappa": "magazzino", "seme": 777, "primo": 0, "squadre": [Battle.SQUAD, Battle.SQUAD], "avversario": "swat", "sbloccate": []}
		rete.ultimo_snapshot = {}
		Mappa.imposta_scelta("magazzino")
		var musica: Node = root.get_node_or_null("Musica")
		if musica != null: musica.pending = 1
		var coop: Node = load("res://partita/partita_coop.tscn").instantiate()
		root.add_child(coop)
		await create_timer(0.5).timeout
		_check(coop.battle != null and coop.viewer == 0, "coop online viewer/config")
		_check(coop._online_valida({"type": "move", "unit": 0, "to": Vector2i(2, 9)}, 0), "coop host primo rifiutato")
		_check(not coop._online_valida({"type": "move", "unit": 0, "to": Vector2i(2, 9)}, 1), "coop client fuori turno accettato")
		_check(not coop._online_valida({"type": "move", "unit": 5, "to": Vector2i(2, 9)}, 0), "coop unita CPU accettata come umana")
		_check(not coop._online_valida({"type": "end_turn"}, Giocatori.COMPUTER), "CPU accettata nel turno umano")
		coop.queue_free()
		await process_frame
		rete.modo = "deathmatch"; rete.host = false; rete.giocatore = 1
		rete.config = {"modo": "deathmatch", "mappa": "magazzino", "seme": 888, "primo": 0, "squadre": [Battle.SQUAD, Battle.SQUAD], "avversario": "swat", "sbloccate": []}
		if musica != null: musica.pending = 0
		var dm: Node = load("res://partita/partita.tscn").instantiate()
		root.add_child(dm)
		await create_timer(0.5).timeout
		_check(dm.battle != null and dm.viewer == 1, "deathmatch client viewer rosso")
		_check(dm._online_valida({"type": "move", "unit": 0, "to": Vector2i(2, 9)}, 0), "deathmatch host primo rifiutato")
		_check(not dm._online_valida({"type": "move", "unit": 5, "to": Vector2i(2, 9)}, 1), "deathmatch client fuori turno accettato")
		dm.queue_free()
		rete.chiudi()
	if errori == 0:
		print("VERIFICA ONLINE OK: due istanze, intenti, CPU, hash, snapshot, rientro")
	quit(1 if errori > 0 else 0)
