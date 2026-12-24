class_name ReteWar
extends Node
## Online Nicholas/Luca: ENet UDP, host autoritativo.
## Il client manda solo intenti. L'host valida giocatore/turno (callback della
## partita), numera l'azione, la registra e la conferma a entrambi: solo allora
## le due partite la applicano, con lo stesso seme RNG. Snapshot = config +
## registro azioni confermate, per riconnessione e controllo hash.
## Senza relay: il codice invito contiene IP pubblico/LAN, porta e PIN stanza.
## UPnP prova ad aprire la porta sul router dell'host; CGNAT/firewall possono
## ancora bloccare: in quel caso serve port-forward UDP o un relay futuro.

signal stato(testo: String)
signal stanza_aggiornata
signal partita_da_avviare(config: Dictionary)
signal conferma(seq: int, giocatore: int, azione: Dictionary)
signal rifiuto(motivo: String)
signal connessione_cambiata(connesso: bool)
signal snapshot_ricevuto(snapshot: Dictionary)
signal desync(seq: int)

const PORTA := 27815
const PROTOCOLLO := 1
const ALFABETO := "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ"

var attivo := false
var host := false
var connesso := false
var avviata := false
var modo := "" ## "coop" oppure "deathmatch"
var giocatore := -1 ## 0 host, 1 client; in coop sono i due compagni, in DeathMatch le squadre
var nomi: Array[String] = ["", ""]
var config: Dictionary = {}
var codice_invito := ""
var ultimo_seq := 0
var registro: Array = [] ## [{seq, giocatore, azione}]
var valida: Callable ## partita: func(azione, giocatore) -> bool, solo host
var ultimo_stato := "Radio spenta"
var ultimo_snapshot: Dictionary = {}
var usa_websocket_prova := false ## solo test locale dove UDP loopback e bloccato; in gioco ENet

var _peer: MultiplayerPeer
var _pin := 0
var _token := ""
var _token_client := ""
var _peer_remoto := 0
var _pronti := [false, false]
var _ip := ""
var _porta := PORTA
var _upnp: UPNP
var _upnp_attivo := false
var _riconnessioni := 0
var _timer_riconnessione: Timer
var _hash_host := {}
var _chiusura_voluta := false
var _thread_upnp: Thread


func _ready() -> void:
	# API dedicata: autoload nel gioco, due istanze nelle prove locali.
	get_tree().set_multiplayer(MultiplayerAPI.create_default_interface(), get_path())
	multiplayer.peer_connected.connect(_peer_connesso)
	multiplayer.peer_disconnected.connect(_peer_disconnesso)
	multiplayer.connected_to_server.connect(_connesso_al_server)
	multiplayer.connection_failed.connect(_connessione_fallita)
	multiplayer.server_disconnected.connect(_server_disconnesso)
	_timer_riconnessione = Timer.new()
	_timer_riconnessione.one_shot = true
	_timer_riconnessione.timeout.connect(_riprova_connessione)
	add_child(_timer_riconnessione)




func _exit_tree() -> void:
	if _thread_upnp != null:
		_thread_upnp.wait_to_finish()
		_thread_upnp = null


func _process(_delta: float) -> void:
	if attivo:
		multiplayer.poll()


func _stato(t: String) -> void:
	ultimo_stato = t
	stato.emit(t)
	stanza_aggiornata.emit()


func crea_stanza(nuovo_modo: String, nome: String, config_base: Dictionary = {}, porta := PORTA, ip_pubblico := "") -> Error:
	chiudi()
	modo = nuovo_modo
	host = true
	attivo = true
	avviata = false
	connesso = false
	giocatore = 0
	nomi = [nome.strip_edges() if nome.strip_edges() != "" else "Host", ""]
	config = config_base.duplicate(true)
	registro.clear()
	ultimo_seq = 0
	_hash_host.clear()
	_pronti = [true, false]
	_pin = randi_range(0, 4095)
	_token = _nuovo_token()
	_token_client = ""
	_porta = porta
	_ip = ip_pubblico if ip_pubblico != "" else _ip_locale()
	var err: Error
	if usa_websocket_prova:
		_peer = WebSocketMultiplayerPeer.new()
		err = (_peer as WebSocketMultiplayerPeer).create_server(porta)
	else:
		_peer = ENetMultiplayerPeer.new()
		err = (_peer as ENetMultiplayerPeer).create_server(porta, 1)
	if err != OK:
		_stato("Impossibile aprire la stanza (porta %d occupata?)" % porta)
		attivo = false
		return err
	multiplayer.multiplayer_peer = _peer
	codice_invito = codifica_codice(_ip, _porta, _pin)
	_stato("Stanza aperta. Manda il codice invito al compagno.")
	if ip_pubblico == "" and porta == PORTA:
		_avvia_upnp()
	stanza_aggiornata.emit()
	return OK


func unisci(codice: String, nome: String) -> Error:
	var dati := decodifica_codice(codice)
	if dati.is_empty():
		_stato("Codice invito non valido.")
		return ERR_INVALID_DATA
	chiudi()
	host = false
	attivo = true
	avviata = false
	connesso = false
	giocatore = 1
	nomi = ["", nome.strip_edges() if nome.strip_edges() != "" else "Ospite"]
	_ip = dati.ip
	_porta = dati.porta
	_pin = dati.pin
	codice_invito = codice.strip_edges().to_upper()
	if _token == "":
		_token = _nuovo_token()
	_riconnessioni = 0
	return _connetti_client()


func _connetti_client() -> Error:
	var err: Error
	if usa_websocket_prova:
		_peer = WebSocketMultiplayerPeer.new()
		err = (_peer as WebSocketMultiplayerPeer).create_client("ws://%s:%d" % [_ip, _porta])
	else:
		_peer = ENetMultiplayerPeer.new()
		err = (_peer as ENetMultiplayerPeer).create_client(_ip, _porta)
	if err != OK:
		_stato("Connessione non partita verso %s:%d" % [_ip, _porta])
		return err
	multiplayer.multiplayer_peer = _peer
	_stato("Chiamo la stanza %s:%d..." % [_ip, _porta])
	return OK


func chiudi() -> void:
	_chiusura_voluta = true
	if _timer_riconnessione != null:
		_timer_riconnessione.stop()
	if _upnp_attivo and _upnp != null:
		_upnp.delete_port_mapping(_porta, "UDP")
		_upnp_attivo = false
	if multiplayer != null and multiplayer.multiplayer_peer != null:
		multiplayer.multiplayer_peer.close()
		multiplayer.multiplayer_peer = null
	_peer = null
	attivo = false
	host = false
	connesso = false
	avviata = false
	_peer_remoto = 0
	_pronti = [false, false]
	_chiusura_voluta = false


func imposta_pronto(pronto: bool) -> void:
	if giocatore < 0:
		return
	_pronti[giocatore] = pronto
	if host:
		_invia_stanza()
	elif connesso:
		_rpc_pronto.rpc_id(1, pronto)
	stanza_aggiornata.emit()


func pronto_giocatore(i: int) -> bool:
	return _pronti[i] if i >= 0 and i < 2 else false


func puo_avviare() -> bool:
	return host and connesso and _pronti[0] and _pronti[1] and not avviata


## Host: config completa e definitiva (mappa, seme, squadre, primo, nomi...).
func avvia_partita(config_definitiva: Dictionary) -> bool:
	if not puo_avviare():
		_stato("Per partire servono due giocatori connessi e pronti.")
		return false
	config = config_definitiva.duplicate(true)
	config["modo"] = modo
	config["nomi"] = nomi.duplicate()
	avviata = true
	registro.clear()
	ultimo_seq = 0
	_hash_host.clear()
	_rpc_avvia.rpc(config)
	_stato("Partita online in partenza.")
	partita_da_avviare.emit(config.duplicate(true))
	stanza_aggiornata.emit()
	return true


## Intento locale. Ritorna false se la radio non puo nemmeno trasmettere.
func invia_intento(azione: Dictionary) -> bool:
	if not attivo or not avviata:
		return false
	if host:
		return _processa_intento(0, azione)
	if not connesso:
		rifiuto.emit("Non connesso: azione non trasmessa.")
		return false
	_rpc_intento.rpc_id(1, azione)
	return true


## Solo host, per la CPU della cooperativa: stessa strada degli umani.
func invia_intento_cpu(azione: Dictionary) -> bool:
	if not host or not avviata or not connesso:
		return false
	return _processa_intento(2, azione)


func registra_hash(seq: int, hash_stato: int) -> void:
	if host:
		_hash_host[seq] = hash_stato
	elif connesso:
		_rpc_hash.rpc_id(1, seq, hash_stato)


func snapshot() -> Dictionary:
	return {
		"config": config.duplicate(true),
		"registro": registro.duplicate(true),
		"seq": ultimo_seq,
		"modo": modo,
		"nomi": nomi.duplicate(),
	}


func _processa_intento(chi: int, azione: Dictionary) -> bool:
	if not host or not avviata:
		return false
	if chi != 2 and not connesso:
		return false
	if valida.is_valid() and not bool(valida.call(azione.duplicate(true), chi)):
		if chi == 1 and _peer_remoto > 0:
			_rpc_rifiuto.rpc_id(_peer_remoto, "Azione rifiutata dall'host: non e il tuo turno o non e valida.")
		elif chi == 0:
			rifiuto.emit("Azione non valida.")
		return false
	ultimo_seq += 1
	var voce := {"seq": ultimo_seq, "giocatore": chi, "azione": azione.duplicate(true)}
	registro.append(voce)
	if _peer_remoto > 0:
		_rpc_conferma.rpc_id(_peer_remoto, ultimo_seq, chi, azione)
	conferma.emit(ultimo_seq, chi, azione.duplicate(true))
	return true


# --- RPC: nomi e percorsi identici sulle due macchine (autoload ReteOnline) ---

@rpc("any_peer", "reliable")
func _rpc_hello(nome: String, token: String, pin: int, protocollo: int) -> void:
	if not host:
		return
	var sender := multiplayer.get_remote_sender_id()
	if protocollo != PROTOCOLLO or pin != _pin:
		_rpc_rifiuto.rpc_id(sender, "Codice stanza o versione del gioco non compatibili.")
		multiplayer.disconnect_peer(sender)
		return
	if _peer_remoto > 0 and _peer_remoto != sender and token != _token_client:
		_rpc_rifiuto.rpc_id(sender, "Stanza piena: siete gia in due.")
		multiplayer.disconnect_peer(sender)
		return
	if _token_client != "" and token != _token_client:
		_rpc_rifiuto.rpc_id(sender, "Questa stanza aspetta il giocatore disconnesso.")
		multiplayer.disconnect_peer(sender)
		return
	_peer_remoto = sender
	_token_client = token
	nomi[1] = nome.strip_edges() if nome.strip_edges() != "" else "Ospite"
	connesso = true
	_riconnessioni = 0
	_rpc_benvenuto.rpc_id(sender, {
		"modo": modo, "nomi": nomi.duplicate(), "config": config.duplicate(true),
		"avviata": avviata, "pronti": _pronti.duplicate(), "snapshot": snapshot(),
	})
	_stato("%s e entrato nella stanza." % nomi[1])
	connessione_cambiata.emit(true)
	stanza_aggiornata.emit()


@rpc("authority", "reliable")
func _rpc_benvenuto(dati: Dictionary) -> void:
	modo = str(dati.get("modo", modo))
	var nn: Array = dati.get("nomi", nomi)
	if nn.size() == 2:
		nomi = [str(nn[0]), str(nn[1])]
	config = (dati.get("config", {}) as Dictionary).duplicate(true)
	avviata = bool(dati.get("avviata", false))
	var pp: Array = dati.get("pronti", [false, false])
	if pp.size() == 2:
		_pronti = [bool(pp[0]), bool(pp[1])]
	connesso = true
	_riconnessioni = 0
	_stato("Dentro la stanza di %s." % nomi[0])
	connessione_cambiata.emit(true)
	stanza_aggiornata.emit()
	if avviata:
		ultimo_snapshot = (dati.get("snapshot", {}) as Dictionary).duplicate(true)
		snapshot_ricevuto.emit(ultimo_snapshot.duplicate(true))


@rpc("any_peer", "reliable")
func _rpc_pronto(pronto: bool) -> void:
	if not host or multiplayer.get_remote_sender_id() != _peer_remoto:
		return
	_pronti[1] = pronto
	_invia_stanza()
	stanza_aggiornata.emit()


@rpc("authority", "reliable")
func _rpc_stanza(dati: Dictionary) -> void:
	var nn: Array = dati.get("nomi", nomi)
	if nn.size() == 2:
		nomi = [str(nn[0]), str(nn[1])]
	var pp: Array = dati.get("pronti", _pronti)
	if pp.size() == 2:
		_pronti = [bool(pp[0]), bool(pp[1])]
	modo = str(dati.get("modo", modo))
	stanza_aggiornata.emit()


@rpc("authority", "reliable")
func _rpc_avvia(config_partita: Dictionary) -> void:
	config = config_partita.duplicate(true)
	modo = str(config.get("modo", modo))
	var nn: Array = config.get("nomi", nomi)
	if nn.size() == 2:
		nomi = [str(nn[0]), str(nn[1])]
	avviata = true
	registro.clear()
	ultimo_seq = 0
	_stato("Partita online in partenza.")
	partita_da_avviare.emit(config.duplicate(true))
	stanza_aggiornata.emit()


@rpc("any_peer", "reliable")
func _rpc_intento(azione: Dictionary) -> void:
	if not host or multiplayer.get_remote_sender_id() != _peer_remoto:
		return
	_processa_intento(1, azione)


@rpc("authority", "reliable")
func _rpc_conferma(seq: int, chi: int, azione: Dictionary) -> void:
	if seq <= ultimo_seq:
		return
	if seq != ultimo_seq + 1:
		_rpc_chiedi_snapshot.rpc_id(1)
		return
	ultimo_seq = seq
	registro.append({"seq": seq, "giocatore": chi, "azione": azione.duplicate(true)})
	conferma.emit(seq, chi, azione.duplicate(true))


@rpc("authority", "reliable")
func _rpc_rifiuto(motivo: String) -> void:
	rifiuto.emit(motivo)
	_stato(motivo)


@rpc("any_peer", "reliable")
func _rpc_hash(seq: int, hash_stato: int) -> void:
	if not host or multiplayer.get_remote_sender_id() != _peer_remoto:
		return
	if _hash_host.has(seq) and int(_hash_host[seq]) != hash_stato:
		desync.emit(seq)
		_rpc_snapshot.rpc_id(_peer_remoto, snapshot())


@rpc("any_peer", "reliable")
func _rpc_chiedi_snapshot() -> void:
	if host and multiplayer.get_remote_sender_id() == _peer_remoto:
		_rpc_snapshot.rpc_id(_peer_remoto, snapshot())


@rpc("authority", "reliable")
func _rpc_snapshot(snap: Dictionary) -> void:
	ultimo_snapshot = snap.duplicate(true)
	snapshot_ricevuto.emit(snap.duplicate(true))


func _invia_stanza() -> void:
	if host and _peer_remoto > 0:
		_rpc_stanza.rpc_id(_peer_remoto, {"modo": modo, "nomi": nomi.duplicate(), "pronti": _pronti.duplicate()})


# --- eventi ENet ---

func _peer_connesso(_id: int) -> void:
	if host:
		_stato("Qualcuno sta entrando nella stanza...")


func _peer_disconnesso(id: int) -> void:
	if host and id == _peer_remoto:
		_peer_remoto = 0
		connesso = false
		_pronti[1] = false
		_stato("%s si e disconnesso. Partita in pausa: puo rientrare con lo stesso codice." % nomi[1])
		connessione_cambiata.emit(false)
		stanza_aggiornata.emit()


func _connesso_al_server() -> void:
	_rpc_hello.rpc_id(1, nomi[1], _token, _pin, PROTOCOLLO)


func _connessione_fallita() -> void:
	connesso = false
	_stato("Nessuna risposta dall'host. Controlla codice, firewall e porta UDP %d." % _porta)
	connessione_cambiata.emit(false)
	_programma_riconnessione()


func _server_disconnesso() -> void:
	if _chiusura_voluta:
		return
	connesso = false
	_stato("Connessione persa. Riprovo a rientrare con lo stesso codice...")
	connessione_cambiata.emit(false)
	_programma_riconnessione()


func _programma_riconnessione() -> void:
	if host or not attivo or _riconnessioni >= 20:
		if not host and attivo:
			_stato("Riconnessione fallita. Rientra dal menu con lo stesso codice invito.")
		return
	_riconnessioni += 1
	_timer_riconnessione.start(3.0)


func _riprova_connessione() -> void:
	if host or not attivo or connesso:
		return
	if multiplayer.multiplayer_peer != null:
		multiplayer.multiplayer_peer.close()
	_connetti_client()


# --- codice invito: IP + porta + PIN in base36, gruppi da 4 ---

static func codifica_codice(ip: String, porta: int, pin: int) -> String:
	var parti := ip.split(".")
	if parti.size() != 4:
		return ""
	var n := 0
	for p in parti:
		n = n * 256 + clampi(int(p), 0, 255)
	n = n * 65536 + clampi(porta, 0, 65535)
	n = n * 4096 + clampi(pin, 0, 4095)
	var s := ""
	for i in 12:
		s = ALFABETO[n % 36] + s
		n /= 36
	return "%s-%s-%s" % [s.substr(0, 4), s.substr(4, 4), s.substr(8, 4)]


static func decodifica_codice(codice: String) -> Dictionary:
	var s := codice.strip_edges().to_upper().replace("-", "").replace(" ", "")
	if s.length() != 12:
		return {}
	var n := 0
	for ch in s:
		var v := ALFABETO.find(ch)
		if v < 0:
			return {}
		n = n * 36 + v
	var pin := n % 4096
	n /= 4096
	var porta := n % 65536
	n /= 65536
	if porta < 1 or n > 4294967295:
		return {}
	var ottetti: Array[int] = []
	for i in 4:
		ottetti.push_front(n % 256)
		n /= 256
	return {"ip": "%d.%d.%d.%d" % ottetti, "porta": porta, "pin": pin}


func _ip_locale() -> String:
	var migliore := "127.0.0.1"
	for a in IP.get_local_addresses():
		if a.count(".") != 3 or a.begins_with("127."):
			continue
		if a.begins_with("192.168.") or a.begins_with("10.") or a.begins_with("172."):
			return a
		migliore = a
	return migliore


func _nuovo_token() -> String:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	return "%08x%08x" % [rng.randi(), rng.randi()]


# --- UPnP: prova ad aprire la porta UDP sul router dell'host ---

func _avvia_upnp() -> void:
	_thread_upnp = Thread.new()
	_thread_upnp.start(_lavoro_upnp)


func _lavoro_upnp() -> void:
	var upnp := UPNP.new()
	var esito := upnp.discover(2500)
	if esito != UPNP.UPNP_RESULT_SUCCESS or upnp.get_gateway() == null or not upnp.get_gateway().is_valid_gateway():
		call_deferred("_upnp_fallito")
		return
	var esterno := upnp.query_external_address()
	var mappa := upnp.add_port_mapping(_porta, _porta, "WAR OR DEATH", "UDP")
	call_deferred("_upnp_fatto", upnp, esterno, mappa == UPNP.UPNP_RESULT_SUCCESS)


func _upnp_fatto(upnp: UPNP, esterno: String, mappata: bool) -> void:
	if _thread_upnp != null:
		_thread_upnp.wait_to_finish()
		_thread_upnp = null
	if not attivo or not host:
		if mappata:
			upnp.delete_port_mapping(_porta, "UDP")
		return
	_upnp = upnp
	_upnp_attivo = mappata
	if esterno != "" and esterno.count(".") == 3:
		_ip = esterno
		codice_invito = codifica_codice(_ip, _porta, _pin)
	if mappata:
		_stato("Stanza aperta su internet (UPnP ok). Manda il codice invito.")
	else:
		_stato("Stanza aperta, UPnP non riuscito: se il compagno non entra, apri UDP %d sul router." % _porta)
	stanza_aggiornata.emit()


func _upnp_fallito() -> void:
	if _thread_upnp != null:
		_thread_upnp.wait_to_finish()
		_thread_upnp = null
	if attivo and host:
		_stato("Stanza aperta in rete locale. UPnP non trovato: da un'altra casa serve port-forward UDP %d o relay." % _porta)
