class_name RelayClient
extends Node
## Client del relay stanze (server in relay/ alla radice del repo).
## Entrambi i PC si collegano in uscita via wss: niente port forwarding.
## L'host resta autoritativo: ospite = intenti, host = esiti/eventi.
## Lo usa ReteWar; se l'URL e vuoto il relay e disattivato.

signal stanza_creata(codice: String)
signal entrato(codice: String, nome_host: String, modo: String)
signal rientrato(ruolo: String, compagno_connesso: bool, modo: String)
signal compagno(ruolo: String, nome: String, connesso: bool)
signal messaggio(da_ruolo: String, dati: String)
signal chiusa_dall_host                                  ## chi ospita ha chiuso la stanza per tutti
signal uscito(ruolo: String)                                            ## l'ospite e andato via apposta: il posto e libero
signal errore(codice: String, testo: String)

var url := "" ## wss://... del relay; vuoto = disattivato
var codice := ""
var ruolo := ""
var nome := ""
var modo := ""

var _ws := WebSocketPeer.new()
var _attivo := false
var _chiusura_voluta := false
var _token := "" ## solo in memoria, mai mostrato: serve al rientro
var _primo: Dictionary = {}
var _ping_accum := 0.0


func configurato() -> bool:
	return url.strip_edges() != ""


func crea_stanza(nuovo_nome: String, nuovo_modo: String) -> void:
	nome = nuovo_nome
	modo = nuovo_modo
	codice = ""
	ruolo = ""
	_token = ""
	_collega({"t": "create", "name": nome, "mode": modo, "posti": Giocatori.MASSIMO})


func unisciti(codice_stanza: String, nuovo_nome: String) -> void:
	nome = nuovo_nome
	codice = codice_stanza.strip_edges().to_upper()
	ruolo = ""
	_token = ""
	_collega({"t": "join", "code": codice, "name": nome})


## Dopo una caduta: stesso codice+token, stesso ruolo. Senza token
## (mai entrato davvero) riprova a unirsi col codice.
func rientra() -> void:
	if codice != "" and _token != "":
		_collega({"t": "rejoin", "code": codice, "token": _token, "name": nome})
	elif codice != "":
		_collega({"t": "join", "code": codice, "name": nome})
	elif ruolo == "host" or modo != "":
		crea_stanza(nome, modo)


func ha_token() -> bool:
	return _token != ""


## a: il ruolo di uno solo ("guest2"). Vuoto: chi ospita, o tutti gli ospiti.
func invia(dati: String, a := "") -> bool:
	if _attivo and _ws.get_ready_state() == WebSocketPeer.STATE_OPEN:
		var m := {"t": "msg", "data": dati}
		if a != "": m.to = a
		return _ws.send_text(JSON.stringify(m)) == OK
	return false


func chiudi() -> void:
	if _attivo and _primo.is_empty() and _ws.get_ready_state() == WebSocketPeer.STATE_OPEN: _ws.send_text(JSON.stringify({"t": "leave"}))   # esco apposta: il posto si libera subito
	_chiusura_voluta = true
	_attivo = false
	_primo = {}
	if _ws.get_ready_state() != WebSocketPeer.STATE_CLOSED:
		_ws.close()


func _collega(primo: Dictionary) -> void:
	if not configurato():
		errore.emit("non_configurato", "Relay non ancora attivo: usa il codice diretto")
		return
	_chiusura_voluta = false
	_primo = primo
	_ws = WebSocketPeer.new()
	if _ws.connect_to_url(url.strip_edges()) != OK:
		_primo = {}
		errore.emit("connessione", "Relay non raggiungibile")
		return
	_attivo = true
	_ping_accum = 0.0


func _process(delta: float) -> void:
	if not _attivo:
		return
	_ws.poll()
	var stato := _ws.get_ready_state()
	if stato == WebSocketPeer.STATE_OPEN:
		if not _primo.is_empty():
			_ws.send_text(JSON.stringify(_primo))
			_primo = {}
		_ping_accum += delta
		if _ping_accum >= 20.0:
			_ping_accum = 0.0
			_ws.send_text(JSON.stringify({"t": "ping"}))
	while _ws.get_available_packet_count() > 0:
		var m: Variant = JSON.parse_string(_ws.get_packet().get_string_from_utf8())
		if typeof(m) != TYPE_DICTIONARY:
			continue
		match String(m.get("t", "")):
			"created":
				codice = String(m.get("code", ""))
				ruolo = "host"
				_token = String(m.get("token", ""))
				modo = String(m.get("mode", modo))
				stanza_creata.emit(codice)
			"joined":
				codice = String(m.get("code", codice))
				ruolo = String(m.get("role", "guest"))
				_token = String(m.get("token", ""))
				modo = String(m.get("mode", modo))
				entrato.emit(codice, String(m.get("peer_name", "")), modo)
			"rejoined":
				codice = String(m.get("code", codice))
				ruolo = String(m.get("role", ruolo))
				modo = String(m.get("mode", modo))
				rientrato.emit(ruolo, bool(m.get("peer_connected", false)), modo)
			"closed": chiusa_dall_host.emit()
			"peer":
				if bool(m.get("left", false)): uscito.emit(String(m.get("role", "")))
				compagno.emit(String(m.get("role", "")), String(m.get("name", "")), bool(m.get("connected", false)))
			"msg":
				messaggio.emit(String(m.get("from", "")), String(m.get("data", "")))
			"peer_offline":
				compagno.emit(String(m.get("role", "")), "", false)
			"error":
				errore.emit(String(m.get("code", "errore")), String(m.get("message", "Errore relay")))
	if stato == WebSocketPeer.STATE_CLOSED and _attivo:
		_attivo = false
		if not _chiusura_voluta:
			errore.emit("caduta", "Connessione relay caduta")
