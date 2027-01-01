class_name ReteWar
extends Node
## Online Nicholas/Luca: ENet UDP, host autoritativo.
## Il client manda solo intenti. L'host valida giocatore/turno (callback della
## partita), numera l'azione, la registra e la conferma a entrambi: solo allora
## le due partite la applicano, con lo stesso seme RNG. Snapshot = config +
## registro azioni confermate, per riconnessione e controllo hash.
## Codice diretto: IP pubblico/LAN, porta e PIN; UPnP prova ad aprire la
## porta sul router dell'host, ma CGNAT/firewall possono bloccare.
## Relay (server in relay/): codice breve di 6 caratteri, entrambi in
## uscita via wss, niente port forwarding. Con RELAY_URL valorizzato
## l'host apre entrambe le strade; il codice copiato le contiene tutte e
## due e chi entra prova ENet diretto per 4 s, poi passa da solo al
## relay. Con RELAY_URL vuoto il relay e disattivato e resta il diretto.

signal stato(testo: String)
signal stanza_aggiornata
signal partita_da_avviare(config: Dictionary)
signal conferma(seq: int, giocatore: int, azione: Dictionary)
signal rifiuto(motivo: String)
signal connessione_cambiata(connesso: bool)
signal snapshot_ricevuto(snapshot: Dictionary)
signal desync(seq: int)

const PORTA := 27815
const PROTOCOLLO := 51   # 2: con le squadre viaggiano anche le armi (v0.72). 3: colpi veri e onda d'urto (v0.73). 4: crolli (v0.77). 5: fuoco, acqua e corrente (v0.78). 6: cane e lanciagranate (v0.79). 7: chi sparisce e chi da ordini (v0.80). 8: le armi nelle casse (v0.83). 9: primo turno corto e carte di chi comincia (v0.87). 10: punti strategici (v0.89). 11: vetri, ferri, torretta e adrenalina (v0.92). 12: tenuto per il mana di Morpheus. 13: tiro variabile (v0.98). 14: tenuto per il mana di Morpheus. 15: colpi contati (v0.103). 16: armi di serie per tutti e due nel DeathMatch e numeri di quattro armi. 17: in due in ogni modalita, due operatori a testa e il quinto al computer (v0.112). 18: la cassa dei rifornimenti zombie e per tutti, e in due si gioca un turno intero a testa (v0.117) 20: chi si muove sceglie dove guardare; il 19 non e mai uscito (v0.120). 22: girarsi da fermo; il 21 e tenuto per il Guastatore (v0.121). 23: la C4 del Guastatore e l'ascia sul legno (v0.125). 24: scorte per operatore (v0.129). 25: ferri di serie per operatore (v0.131). 26: tenuto per Morpheus. 27: i morti girano largo quando la strada e tappata (v0.133). 28: carte che potenziano e bottino a simboli (v0.135). 29: tenuto per Morpheus. 30: la stanza resta aperta dopo la partita e chi ospita cambia gioco (v0.136). 31: passi silenziosi per ruolo (v0.138). 32: il quinto operatore passa a chi perde un uomo (v0.139). 33: antidoto e febbre che resta (v0.140). 34: il campo del Presidio ha piu spazio (v0.142). 35: tenuto per PASSO-VERO. 36: la Soppressione si sblocca (v0.147). 37: passo vero, andatura e fiato (v0.150). 38: la presa dei morti, l'azione "wrest" (v0.151). 39: bottino del DeathMatch (v0.152). 40: il Medico tattico, azioni "inginocchia" e "rialza" (v0.153). 41: i mobili pieni del Presidio si aprono da accanto (v0.154). 42: il filo a strappo esplode (v0.156). 43: il Soccorritore (v0.158). 44: Estrazione in due (v0.163). 45: in due "passa" chiude tutto il turno di chi gioca (v0.168). 47: primo round corto in tutte le modalita 48: carte di mira e danno gratis, antidolorifici e casco a 1 azione (v0.183). 49: il Bottino, coi potenziamenti del mercato nero. 50: negli zombie la guardia spara anche a chi era gia a tiro e si avvicina (v0.188).. 51: stanze da tre e da quattro (v0.192)
const ALFABETO := "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ"
## Relay stanze attivo su Render (deploy Nicholas 25/12/2026, gratis):
## codice stanza 6 caratteri, niente port forwarding. Vuoto = disattivato.
const RELAY_URL := "wss://war-or-death.onrender.com"
const RELAY_FALLBACK_S := 4.0 ## ENet diretto prima, relay automatico dopo
const RELAY_PEZZO := 40000 ## buste relay max 64 KB: i messaggi lunghi si spezzano

var attivo := false
var host := false
var connesso := false
var avviata := false
var modo := "" ## "coop" oppure "deathmatch"
var giocatore := -1 ## 0 host, 1 client; in coop sono i due compagni, in DeathMatch le squadre
var nomi: Array[String] = ["", ""]
var config: Dictionary = {}
var codice_invito := "" ## da mostrare: 6 caratteri relay, o diretto se relay spento
var codice_diretto := "" ## XXXX-XXXX-XXXX (IP/porta/PIN), strada ENet
var codice_relay := "" ## 6 caratteri, strada relay
var codice_copia := "" ## da copiare: relay+diretto insieme, fallback automatico
var relay_url := RELAY_URL ## le prove lo puntano a un relay locale
var trasporto := "" ## client: strada in uso ("enet"/"relay"); host: entrambe aperte
var ultimo_seq := 0
var registro: Array = [] ## [{seq, giocatore, azione}]
var rifatte := 0 ## quante volte questo computer ha rigiocato tutto perche si era separato da chi ospita
var rifatta_fino := 0
var occupata: Callable ## partita: func() -> bool, solo host: sta ancora facendo vedere una mossa
var _in_attesa := {} ## giocatore -> la sua mossa, arrivata prima che qui finisse quella di prima
var quanti := 2 ## persone in questa stanza, chi ospita compreso: lo dice config.persone (Giocatori)
var valida: Callable ## partita: func(azione, giocatore) -> bool, solo host
var posto := "" ## chi sono per la stanza: lo stesso anche se riapro il gioco, cosi rientro in partita (lo mette online/amici.gd)
var chiusa := false ## chi ospitava ha chiuso mentre si giocava: in stanza non si torna
var lasciata := 0 ## seme della partita gia lasciata per tornare in stanza: rientrando non si rigioca
var ultimo_stato := "Radio spenta"
var ultimo_snapshot: Dictionary = {}
var usa_websocket_prova := false ## solo test locale dove UDP loopback e bloccato; in gioco ENet

var _peer: MultiplayerPeer
var _pin := 0
var _token := ""
var _ospiti := {} ## solo host: giocatore -> {token, da = "enet"/"relay", peer, ruolo, qui}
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
var _relay: RelayClient
var _nome_locale := ""
var _codice_relay_da_usare := "" ## client: codice 6 per fallback/rientro
var _timer_fallback: Timer
var _pezzi: Dictionary = {} ## id -> {totale, parti} messaggi relay spezzati
var _pezzo_seq := 0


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
	_timer_fallback = Timer.new()
	_timer_fallback.one_shot = true
	_timer_fallback.timeout.connect(_fallback_relay)
	add_child(_timer_fallback)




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


static func _persone(c: Dictionary) -> int: return clampi(int(c.get("persone", 2)), 2, Giocatori.MASSIMO)
## Chi ospita e sempre pronto, gli altri lo dicono.
func _pronti_da_capo() -> void: _pronti = range(quanti).map(func(i: int) -> bool: return i == 0)
func _presenti() -> Array: return range(quanti).map(func(k: int) -> bool: return k == 0 or _ospiti.has(k) and bool(_ospiti[k].qui))
func _tutti() -> bool: return false not in _presenti()
func posti_liberi() -> int: return _presenti().count(false)


func crea_stanza(nuovo_modo: String, nome: String, config_base: Dictionary = {}, porta := PORTA, ip_pubblico := "") -> Error:
	if ModoVideo.attivo(): _stato("In Modalità video si gioca solo in locale."); return ERR_UNAVAILABLE
	chiudi()
	modo = nuovo_modo
	host = true
	attivo = true
	avviata = false
	connesso = false
	giocatore = 0
	_nome_locale = nome.strip_edges() if nome.strip_edges() != "" else "Host"
	config = config_base.duplicate(true); quanti = _persone(config); _ospiti = {}
	nomi = [_nome_locale]; while nomi.size() < quanti: nomi.append("")
	registro.clear()
	ultimo_seq = 0
	_hash_host.clear(); _in_attesa = {}
	_pronti_da_capo()
	_pin = randi_range(0, 4095)
	_token = _nuovo_token()
	_porta = porta
	_ip = ip_pubblico if ip_pubblico != "" else _ip_locale()
	var err: Error
	if usa_websocket_prova:
		_peer = WebSocketMultiplayerPeer.new()
		err = (_peer as WebSocketMultiplayerPeer).create_server(porta)
	else:
		_peer = ENetMultiplayerPeer.new()
		err = (_peer as ENetMultiplayerPeer).create_server(porta, Giocatori.MASSIMO)
	if err != OK:
		_stato("Impossibile aprire la stanza (porta %d occupata?)" % porta)
		attivo = false
		return err
	multiplayer.multiplayer_peer = _peer
	codice_diretto = codifica_codice(_ip, _porta, _pin)
	codice_relay = ""
	codice_invito = codice_diretto
	codice_copia = codice_diretto
	trasporto = ""
	if relay_configurato():
		_stato("Stanza aperta. Chiamo il relay per il codice breve...")
		_relay_nuovo()
		_relay.crea_stanza(_nome_locale, modo)
	else:
		_stato("Stanza aperta. Manda il codice invito al compagno." if quanti < 3 else "Stanza aperta. Manda il codice invito agli altri.")
	if ip_pubblico == "" and porta == PORTA:
		_avvia_upnp()
	stanza_aggiornata.emit()
	return OK


func relay_configurato() -> bool:
	return relay_url.strip_edges() != ""


## Codice accettato: 6 caratteri (solo relay), XXXX-XXXX-XXXX (solo
## diretto) o relay+diretto insieme (copiato dalla stanza: prova ENet
## diretto per RELAY_FALLBACK_S, poi passa da solo al relay).
func unisci(codice: String, nome: String) -> Error:
	if ModoVideo.attivo(): _stato("In Modalità video si gioca solo in locale."); return ERR_UNAVAILABLE
	var pulito := codice.strip_edges().to_upper().replace("-", "").replace(" ", "")
	var solo_relay := ""
	var dati: Dictionary = {}
	if pulito.length() == 6:
		solo_relay = pulito
	elif pulito.length() == 12:
		dati = decodifica_codice(pulito)
	elif pulito.length() == 18:
		solo_relay = pulito.substr(0, 6)
		dati = decodifica_codice(pulito.substr(6, 12))
	if solo_relay == "" and dati.is_empty():
		_stato("Codice invito non valido.")
		return ERR_INVALID_DATA
	if solo_relay != "" and dati.is_empty() and not relay_configurato():
		_stato("Codice relay: il relay non e ancora attivo in questa build. Serve il codice diretto.")
		return ERR_UNAVAILABLE
	chiudi()
	host = false
	attivo = true
	avviata = false
	connesso = false
	giocatore = 1
	_nome_locale = nome.strip_edges() if nome.strip_edges() != "" else "Ospite"
	quanti = 2; nomi = ["", _nome_locale]; _pronti = [false, false]   # quanti si e, e che posto ho, lo dice chi ospita
	codice_relay = solo_relay
	_codice_relay_da_usare = solo_relay if relay_configurato() else ""
	codice_invito = codice.strip_edges().to_upper()
	codice_copia = codice_invito
	if posto != "": _token = posto
	elif _token == "": _token = _nuovo_token()
	lasciata = 0
	_riconnessioni = 0
	if not dati.is_empty():
		_ip = dati.ip
		_porta = dati.porta
		_pin = dati.pin
		codice_diretto = codifica_codice(_ip, _porta, _pin)
		trasporto = "enet"
		var err := _connetti_client()
		if err == OK and _codice_relay_da_usare != "":
			_timer_fallback.start(RELAY_FALLBACK_S)
			_stato("Chiamo la stanza diretta... se non risponde passo al relay (codice %s)." % _codice_relay_da_usare)
		return err
	trasporto = "relay"
	_relay_nuovo()
	_stato("Chiamo il relay, stanza %s..." % solo_relay)
	_relay.unisciti(solo_relay, _nome_locale)
	return OK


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
	_chiusura_voluta = true; chiusa = false; ultimo_snapshot = {}
	if _timer_riconnessione != null:
		_timer_riconnessione.stop()
	if _timer_fallback != null:
		_timer_fallback.stop()
	if _relay != null:
		_relay.chiudi()
		_relay.queue_free()
		_relay = null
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
	_ospiti = {}
	quanti = 2; _pronti = [false, false]
	_codice_relay_da_usare = ""
	trasporto = ""
	_pezzi.clear()
	_chiusura_voluta = false


func imposta_pronto(pronto: bool) -> void:
	if giocatore < 0 or giocatore >= _pronti.size():
		return
	_pronti[giocatore] = pronto
	if host:
		_invia_stanza()
	elif connesso:
		_manda_a_host("pronto", [pronto])
	stanza_aggiornata.emit()


func pronto_giocatore(i: int) -> bool:
	return _pronti[i] if i >= 0 and i < _pronti.size() else false


func puo_avviare() -> bool:
	return host and connesso and false not in _pronti and not avviata


## Finita la partita si torna nella stanza, tutti quanti, senza rifare l'invito. Ognuno ci torna quando vuole: l'altro lo aspetta li.
func torna_in_stanza() -> void:
	if not attivo: return
	lasciata = int(config.get("seme", 0)); avviata = false; valida = Callable(); occupata = Callable()
	registro.clear(); ultimo_seq = 0; _hash_host.clear(); _in_attesa = {}; ultimo_snapshot = {}
	if host: _pronti[0] = true; _invia_stanza()
	_stato("Di nuovo in stanza." if connesso else ultimo_stato)


## Chi ospita cambia gioco o mappa senza chiudere. L'altro lo vede subito, e deve dire di nuovo che e pronto.
func cambia_gioco(nuovo_modo: String, nuova: Dictionary) -> void:
	if not host or not attivo or avviata: return
	var dentro := range(1, quanti).filter(func(k: int) -> bool: return _ospiti.has(k) and bool(_ospiti[k].qui)); var n := _persone(nuova)
	if dentro.size() >= n: _stato("Siete già in %d: questo gioco è per meno persone." % (dentro.size() + 1)); return
	if n != quanti:   # si stringe o si allarga la stanza: chi c'e tiene il posto, in fila
		var tenuti := dentro.map(func(k: int) -> Array: return [_ospiti[k], nomi[k]]); _ospiti = {}; nomi = [_nome_locale]; quanti = n
		for x: Array in tenuti: _ospiti[nomi.size()] = x[0]; nomi.append(x[1])
		while nomi.size() < n: nomi.append("")
	modo = nuovo_modo; config = nuova.duplicate(true); _pronti_da_capo(); connesso = _tutti()
	_invia_stanza(); stanza_aggiornata.emit()


## Host: config completa e definitiva (mappa, seme, squadre, primo, nomi...).
func avvia_partita(config_definitiva: Dictionary) -> bool:
	if not puo_avviare():
		_stato("Per partire dovete essere tutti collegati e pronti.")
		return false
	config = config_definitiva.duplicate(true)
	config["modo"] = modo
	config["nomi"] = nomi.duplicate()
	avviata = true
	registro.clear()
	ultimo_seq = 0
	_hash_host.clear(); _in_attesa = {}
	_manda_a_tutti("avvia", [config]); _pronti_da_capo()   # per la prossima, quando si torna in stanza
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
	_manda_a_host("intento", [azione])
	return true


## Solo host, per la CPU della cooperativa: stessa strada degli umani.
func invia_intento_cpu(azione: Dictionary) -> bool:
	if not host or not avviata or not connesso:
		return false
	return _processa_intento(Giocatori.COMPUTER, azione)


## L'host ha finito la mossa che faceva vedere: adesso si guarda quella che aspettava.
func riprendi_attesa() -> void:
	if _in_attesa.is_empty(): return
	var ferme := _in_attesa; _in_attesa = {}
	if connesso: for chi: int in ferme: _processa_intento(chi, ferme[chi])


func registra_hash(seq: int, hash_stato: int) -> void:
	if host:
		_hash_host[seq] = hash_stato
	elif connesso:
		_manda_a_host("hash", [seq, hash_stato])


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
	if chi != Giocatori.COMPUTER and not connesso:
		return false
	if valida.is_valid() and not bool(valida.call(azione.duplicate(true), chi)):
		var ospite := chi > 0 and chi != Giocatori.COMPUTER
		if ospite and occupata.is_valid() and bool(occupata.call()):   # il suo computer e piu svelto: si riguarda quando qui ho finito
			_in_attesa[chi] = azione.duplicate(true)
			return false
		if ospite:
			_manda_a_client(chi, "rifiuto", ["Azione rifiutata dall'host: non e il tuo turno o non e valida."])
		elif chi == 0:
			rifiuto.emit("Azione non valida.")
		return false
	ultimo_seq += 1
	var voce := {"seq": ultimo_seq, "giocatore": chi, "azione": azione.duplicate(true)}
	registro.append(voce)
	_manda_a_tutti("conferma", [ultimo_seq, chi, azione])
	conferma.emit(ultimo_seq, chi, azione.duplicate(true))
	return true


# --- RPC: nomi e percorsi identici sulle due macchine (autoload ReteOnline) ---

@rpc("any_peer", "reliable")
func _rpc_hello(nome: String, token: String, pin: int, protocollo: int, da := "enet", ruolo := "") -> void:
	if not host:
		return
	var sender := multiplayer.get_remote_sender_id()
	if sender > 0: da = "enet"   # da dove viene lo dice la rete, non chi scrive
	# Sul relay il codice di 6 caratteri fa da PIN; sul diretto vale il PIN.
	if protocollo != PROTOCOLLO or (da == "enet" and pin != _pin):
		_rifiuta_hello(sender, da, ruolo, "Codice stanza o versione del gioco non compatibili.")
		return
	var k := _posto_per(token)
	if k < 0:
		_rifiuta_hello(sender, da, ruolo, "Questa stanza aspetta il giocatore disconnesso." if avviata and not connesso else {2: "Stanza piena: siete gia in due.", 3: "Stanza piena: siete già in tre."}.get(quanti, "Stanza piena: siete già in quattro."))
		return
	for j: int in _ospiti: if j != k and da == "relay" and _ospiti[j].ruolo == ruolo: _ospiti[j].qui = false   # il relay ha dato il suo posto a un altro
	_ospiti[k] = {token = token, da = da, peer = sender, ruolo = ruolo, qui = true}
	nomi[k] = nome.strip_edges() if nome.strip_edges() != "" else "Ospite"
	connesso = _tutti()
	_riconnessioni = 0
	_manda_a_client(k, "benvenuto", [{
		"modo": modo, "nomi": nomi.duplicate(), "config": config.duplicate(true), "giocatore": k, "qui": _presenti(),
		"avviata": avviata, "pronti": _pronti.duplicate(), "snapshot": snapshot(),
	}])
	_invia_stanza()   # gli altri vedono chi e arrivato
	_stato("%s e entrato nella stanza%s." % [nomi[k], " via relay" if da == "relay" else ""])
	connessione_cambiata.emit(connesso)
	stanza_aggiornata.emit()


## Il posto di chi bussa: il suo se c'era gia, se no uno vuoto. A partita iniziata entra solo chi c'era. -1: non c'e.
func _posto_per(token: String) -> int:
	for k: int in _ospiti: if token != "" and _ospiti[k].token == token: return k
	for k in range(1, quanti): if not _ospiti.has(k): return k
	if not avviata: for k in range(1, quanti): if not _ospiti[k].qui: return k
	return -1


## Chi ha mandato il messaggio. -1: nessuno che sia dentro.
func _chi_scrive(da: String, ruolo: String) -> int:
	var sender := multiplayer.get_remote_sender_id()
	if sender > 0: da = "enet"
	for k: int in _ospiti: if _ospiti[k].qui and _ospiti[k].da == da and (_ospiti[k].ruolo == ruolo if da == "relay" else _ospiti[k].peer == sender and sender > 0): return k
	return -1


## Un ospite non c'e piu: il posto resta suo, ma non si va avanti senza.
func _perso(k: int, detto := "") -> void:
	if not _ospiti.has(k) or not _ospiti[k].qui: return
	_ospiti[k].qui = false; _pronti[k] = false; _in_attesa.erase(k); connesso = false
	_stato(detto if detto != "" else "%s si e disconnesso. Partita in pausa: puo rientrare con lo stesso codice." % nomi[k])
	_invia_stanza(); connessione_cambiata.emit(false); stanza_aggiornata.emit()


func _rifiuta_hello(sender: int, da: String, ruolo: String, motivo: String) -> void:
	if da == "relay":
		_invia_relay("rifiuto", [motivo], ruolo)
	elif sender > 0:
		_rpc_rifiuto.rpc_id(sender, motivo)
		get_tree().create_timer(1.0).timeout.connect(func() -> void: if sender in multiplayer.get_peers(): multiplayer.disconnect_peer(sender))   # subito, il motivo non faceva in tempo ad arrivare


@rpc("authority", "reliable")
func _rpc_benvenuto(dati: Dictionary) -> void:
	modo = str(dati.get("modo", modo))
	_prendi_posti(dati)
	config = (dati.get("config", {}) as Dictionary).duplicate(true)
	avviata = bool(dati.get("avviata", false))
	if avviata and lasciata != 0 and int((config as Dictionary).get("seme", 0)) == lasciata: avviata = false   # l'altro sta ancora guardando il riepilogo
	connesso = not avviata or false not in (dati.get("qui", []) as Array)
	_riconnessioni = 0
	if _timer_fallback != null:
		_timer_fallback.stop()
	_stato("Dentro la stanza di %s." % nomi[0])
	connessione_cambiata.emit(connesso)
	stanza_aggiornata.emit()
	if avviata:
		_prendi_snapshot(dati.get("snapshot", {}))


## Nomi, pronti, e quale sono io: se la stanza si stringe o si allarga chi ospita puo spostarmi.
func _prendi_posti(dati: Dictionary) -> void:
	var nn: Array = dati.get("nomi", nomi); var pp: Array = dati.get("pronti", _pronti)
	if nn.size() in range(2, Giocatori.MASSIMO + 1): nomi.assign(nn.map(func(n: Variant) -> String: return str(n))); quanti = nn.size()
	if pp.size() == quanti: _pronti = pp.map(func(p: Variant) -> bool: return bool(p))
	while _pronti.size() < quanti: _pronti.append(false)
	giocatore = clampi(int(dati.get("giocatore", giocatore)), 1, quanti - 1)


@rpc("any_peer", "reliable")
func _rpc_pronto(pronto: bool, da := "enet", ruolo := "") -> void:
	var k := _chi_scrive(da, ruolo)
	if not host or k < 0:
		return
	_pronti[k] = pronto
	_invia_stanza()
	stanza_aggiornata.emit()


@rpc("authority", "reliable")
func _rpc_stanza(dati: Dictionary) -> void:
	_prendi_posti(dati)
	modo = str(dati.get("modo", modo))
	var ci_siamo := not avviata or false not in (dati.get("qui", []) as Array)
	if ci_siamo != connesso:   # si gioca solo con tutti: se ne cade uno aspettano anche gli altri
		connesso = ci_siamo; _stato("Di nuovo tutti collegati." if ci_siamo else "Manca qualcuno. Partita in pausa: può rientrare con lo stesso codice."); connessione_cambiata.emit(ci_siamo)
	if not avviata and dati.has("config"): config = (dati.config as Dictionary).duplicate(true)
	stanza_aggiornata.emit()


@rpc("authority", "reliable")
func _rpc_avvia(config_partita: Dictionary) -> void:
	config = config_partita.duplicate(true)
	modo = str(config.get("modo", modo))
	_prendi_posti({"nomi": config.get("nomi", nomi)})
	avviata = true; _pronti_da_capo(); lasciata = 0
	registro.clear()
	ultimo_seq = 0; rifatte = 0; rifatta_fino = 0
	_stato("Partita online in partenza.")
	partita_da_avviare.emit(config.duplicate(true))
	stanza_aggiornata.emit()


@rpc("any_peer", "reliable")
func _rpc_intento(azione: Dictionary, da := "enet", ruolo := "") -> void:
	var k := _chi_scrive(da, ruolo)
	if host and k > 0: _processa_intento(k, azione)


@rpc("authority", "reliable")
func _rpc_conferma(seq: int, chi: int, azione: Dictionary) -> void:
	if seq <= ultimo_seq:
		return
	if seq != ultimo_seq + 1:
		_manda_a_host("chiedi_snapshot", [])
		return
	ultimo_seq = seq
	registro.append({"seq": seq, "giocatore": chi, "azione": azione.duplicate(true)})
	conferma.emit(seq, chi, azione.duplicate(true))


@rpc("authority", "reliable")
func _rpc_rifiuto(motivo: String) -> void:
	if not host and not connesso and not avviata: chiudi()   # non mi ha fatto entrare: lascio il posto
	rifiuto.emit(motivo)
	_stato(motivo)


@rpc("any_peer", "reliable")
func _rpc_hash(seq: int, hash_stato: int, da := "enet", ruolo := "") -> void:
	var k := _chi_scrive(da, ruolo)
	if not host or k < 0:
		return
	if _hash_host.has(seq) and int(_hash_host[seq]) != hash_stato:
		desync.emit(seq)
		_manda_a_client(k, "snapshot", [snapshot().merged({"separati": seq})])


@rpc("any_peer", "reliable")
func _rpc_chiedi_snapshot(da := "enet", ruolo := "") -> void:
	var k := _chi_scrive(da, ruolo)
	if host and k > 0: _manda_a_client(k, "snapshot", [snapshot()])


@rpc("authority", "reliable")
func _rpc_snapshot(snap: Dictionary) -> void:
	_prendi_snapshot(snap)


## Chi si e unito riparte da quello che sa chi ospita: il registro e uno solo, senza buchi.
func _prendi_snapshot(snap: Dictionary) -> void:
	ultimo_snapshot = snap.duplicate(true)
	if int(snap.get("seq", 0)) > ultimo_seq:
		ultimo_seq = int(snap.seq); registro = (snap.get("registro", []) as Array).duplicate(true)
	snapshot_ricevuto.emit(snap.duplicate(true))


func _invia_stanza() -> void:
	if not host: return
	for k: int in _ospiti:
		var d := {"modo": modo, "nomi": nomi.duplicate(), "pronti": _pronti.duplicate(), "giocatore": k, "qui": _presenti()}
		if not avviata: d.config = config.duplicate(true)
		_manda_a_client(k, "stanza", [d])


# --- trasporto: stessi messaggi su ENet diretto e su relay ---

func _manda_a_host(nome: String, args: Array) -> void:
	if trasporto == "relay":
		_invia_relay(nome, args)
		return
	match nome:
		"hello": _rpc_hello.rpc_id(1, args[0], args[1], args[2], args[3])
		"pronto": _rpc_pronto.rpc_id(1, args[0])
		"intento": _rpc_intento.rpc_id(1, args[0])
		"hash": _rpc_hash.rpc_id(1, args[0], args[1])
		"chiedi_snapshot": _rpc_chiedi_snapshot.rpc_id(1)


func _manda_a_tutti(nome: String, args: Array) -> void: for k: int in _ospiti: _manda_a_client(k, nome, args)
func _manda_a_client(k: int, nome: String, args: Array) -> void:
	var o: Dictionary = _ospiti.get(k, {})
	if o.is_empty() or not o.qui: return
	if o.da == "relay":
		_invia_relay(nome, args, o.ruolo)
		return
	var _peer_remoto: int = o.peer
	if _peer_remoto <= 0:
		return
	match nome:
		"benvenuto": _rpc_benvenuto.rpc_id(_peer_remoto, args[0])
		"stanza": _rpc_stanza.rpc_id(_peer_remoto, args[0])
		"avvia": _rpc_avvia.rpc_id(_peer_remoto, args[0])
		"conferma": _rpc_conferma.rpc_id(_peer_remoto, args[0], args[1], args[2])
		"rifiuto": _rpc_rifiuto.rpc_id(_peer_remoto, args[0])
		"snapshot": _rpc_snapshot.rpc_id(_peer_remoto, args[0])


## ruolo: a quale ospite. Chi e ospite scrive sempre e solo a chi ospita.
func _invia_relay(nome: String, args: Array, ruolo := "") -> void:
	if _relay == null:
		return
	var testo := var_to_str({"rpc": nome, "args": args})
	if testo.length() <= RELAY_PEZZO:
		_relay.invia(testo, ruolo)
		return
	_pezzo_seq += 1
	var id := "%d-%d" % [giocatore, _pezzo_seq]
	var totale := int(ceil(float(testo.length()) / float(RELAY_PEZZO)))
	for i in totale:
		_relay.invia(var_to_str({"pezzo": id, "i": i, "n": totale,
			"dati": testo.substr(i * RELAY_PEZZO, RELAY_PEZZO)}), ruolo)


func _ricevi_relay(da_ruolo: String, dati: String) -> void:
	# Il relay marca il ruolo mittente: l'ospite parla solo all'host e viceversa.
	if host and not da_ruolo.begins_with("guest"):
		return
	if not host and da_ruolo != "host":
		return
	var v: Variant = str_to_var(dati)
	if typeof(v) != TYPE_DICTIONARY:
		return
	var m: Dictionary = v
	if m.has("pezzo"):
		var id := da_ruolo + str(m.pezzo)
		if not _pezzi.has(id):
			_pezzi[id] = {"n": int(m.n), "parti": {}}
		_pezzi[id].parti[int(m.i)] = str(m.dati)
		if _pezzi[id].parti.size() < int(_pezzi[id].n):
			return
		var intero := ""
		for i in int(_pezzi[id].n):
			intero += str(_pezzi[id].parti.get(i, ""))
		_pezzi.erase(id)
		_ricevi_relay(da_ruolo, intero)
		return
	var args: Array = m.get("args", [])
	match str(m.get("rpc", "")):
		"hello": _rpc_hello(args[0], args[1], args[2], args[3], "relay", da_ruolo)
		"pronto": _rpc_pronto(args[0], "relay", da_ruolo)
		"intento": _rpc_intento(args[0], "relay", da_ruolo)
		"hash": _rpc_hash(args[0], args[1], "relay", da_ruolo)
		"chiedi_snapshot": _rpc_chiedi_snapshot("relay", da_ruolo)
		"benvenuto": _rpc_benvenuto(args[0])
		"stanza": _rpc_stanza(args[0])
		"avvia": _rpc_avvia(args[0])
		"conferma": _rpc_conferma(args[0], args[1], args[2])
		"rifiuto": _rpc_rifiuto(args[0])
		"snapshot": _rpc_snapshot(args[0])


func _relay_nuovo() -> void:
	if _relay != null:
		_relay.chiudi()
		_relay.queue_free()
	_relay = RelayClient.new()
	_relay.url = relay_url
	_relay.stanza_creata.connect(_relay_stanza_creata)
	_relay.entrato.connect(_relay_entrato)
	_relay.rientrato.connect(_relay_rientrato)
	_relay.compagno.connect(_relay_compagno_evento)
	_relay.messaggio.connect(_ricevi_relay)
	_relay.errore.connect(_relay_errore)
	_relay.uscito.connect(_relay_uscito)
	_relay.chiusa_dall_host.connect(_stanza_chiusa)
	add_child(_relay)


func _aggiorna_codice_copia() -> void:
	if codice_relay != "" and codice_diretto != "":
		codice_copia = codice_relay + "-" + codice_diretto
	elif codice_relay != "":
		codice_copia = codice_relay
	else:
		codice_copia = codice_diretto


func _relay_stanza_creata(codice: String) -> void:
	if not attivo or not host:
		return
	codice_relay = codice
	codice_invito = codice
	_aggiorna_codice_copia()
	_stato("Stanza relay aperta: codice %s, niente port forwarding. COPIA include anche la strada diretta di riserva." % codice)
	stanza_aggiornata.emit()


func _relay_entrato(_codice: String, _nome_host: String, nuovo_modo: String) -> void:
	if not attivo or host:
		return
	modo = nuovo_modo
	trasporto = "relay"
	_stato("Relay raggiunto: entro nella stanza...")
	_manda_a_host("hello", [_nome_locale, _token, 0, PROTOCOLLO])


func _relay_rientrato(_ruolo: String, _compagno_connesso: bool, nuovo_modo: String) -> void:
	if not attivo:
		return
	if not host: modo = nuovo_modo   # chi ospita puo averlo cambiato: il relay sa solo quello con cui la stanza e nata
	if host:
		codice_relay = _relay.codice
		codice_invito = codice_relay
		_aggiorna_codice_copia()
		_stato("Relay ricollegato, stanza %s." % codice_relay)
		stanza_aggiornata.emit()
	else:
		trasporto = "relay"
		_manda_a_host("hello", [_nome_locale, _token, 0, PROTOCOLLO])


## Se n'e andato apposta prima di cominciare: il posto e di nuovo di tutti.
func _relay_uscito(ruolo: String) -> void:
	if not host or avviata: return
	for k: int in _ospiti.keys(): if _ospiti[k].da == "relay" and _ospiti[k].ruolo == ruolo: _perso(k); _ospiti.erase(k); nomi[k] = ""


func _relay_compagno_evento(ruolo: String, nome: String, connesso_evento: bool) -> void:
	if not attivo:
		return
	if host and ruolo.begins_with("guest"):
		if connesso_evento: _stato("Qualcuno sta entrando dal relay...")
		else: for k: int in _ospiti: if _ospiti[k].da == "relay" and _ospiti[k].ruolo == ruolo: _perso(k)
		stanza_aggiornata.emit()
	elif not host and ruolo == "host" and connesso_evento and trasporto == "relay" and not connesso:
		_manda_a_host("hello", [_nome_locale, _token, 0, PROTOCOLLO])   # chi ospita e tornato: mi ripresento
	elif not host and ruolo == "host" and not connesso_evento and trasporto == "relay" and connesso:
		connesso = false
		_stato("Host disconnesso dal relay. Partita in pausa, aspetto il rientro...")
		connessione_cambiata.emit(false)
		stanza_aggiornata.emit()


## Chi ospitava ha chiuso. In stanza si torna fuori; in partita ci si ferma e lo si dice, senza richiamare per niente.
func _stanza_chiusa() -> void:
	if not attivo or host: return
	var chi := nomi[0] if nomi[0] != "" else "Chi ospitava"; var in_partita := avviata
	if in_partita: connesso = false; _timer_riconnessione.stop(); _riconnessioni = 99; chiusa = true
	else: chiudi()
	_stato("%s ha chiuso la stanza." % chi); connessione_cambiata.emit(false)


func _relay_errore(codice_errore: String, testo: String) -> void:
	if not attivo or _chiusura_voluta:
		return
	if codice_errore == "caduta":
		if host:
			var suoi := _ospiti.keys().filter(func(k: int) -> bool: return _ospiti[k].da == "relay" and _ospiti[k].qui)
			for k: int in suoi: _perso(k, "Relay caduto: partita in pausa, riprovo a ricollegarmi...")
			if suoi.is_empty():
				_stato("Relay caduto: resta la strada diretta, riprovo a ricollegare il relay...")
			_timer_riconnessione.start(3.0)
		elif trasporto == "relay":
			connesso = false
			_stato("Relay caduto: riprovo a rientrare...")
			connessione_cambiata.emit(false)
			_programma_riconnessione()
		stanza_aggiornata.emit()
		return
	if host and codice_relay == "":
		_stato("Relay non raggiungibile (%s): resta il codice diretto %s." % [testo, codice_diretto])
	else:
		_stato(testo)
		if not host:
			connessione_cambiata.emit(false)
	stanza_aggiornata.emit()


func _fallback_relay() -> void:
	if host or not attivo or connesso or _codice_relay_da_usare == "" or not relay_configurato():
		return
	if multiplayer.multiplayer_peer != null:
		multiplayer.multiplayer_peer.close()
		multiplayer.multiplayer_peer = null
	_peer = null
	trasporto = "relay"
	_stato("Diretto senza risposta: passo al relay, stanza %s..." % _codice_relay_da_usare)
	if _relay != null and _relay.codice == _codice_relay_da_usare and _relay.ha_token():
		_relay.rientra() # stesso posto e token: niente stanza piena
		return
	_relay_nuovo()
	_relay.unisciti(_codice_relay_da_usare, _nome_locale)


# --- eventi ENet ---

func _peer_connesso(_id: int) -> void:
	if host:
		_stato("Qualcuno sta entrando nella stanza...")


func _peer_disconnesso(id: int) -> void:
	if host: for k: int in _ospiti: if _ospiti[k].da == "enet" and _ospiti[k].peer == id: _perso(k)


func _connesso_al_server() -> void:
	trasporto = "enet"
	_rpc_hello.rpc_id(1, _nome_locale, _token, _pin, PROTOCOLLO)


func _connessione_fallita() -> void:
	connesso = false
	if _codice_relay_da_usare != "" and relay_configurato() and trasporto == "enet":
		_stato("Diretto senza risposta: passo al relay...")
		connessione_cambiata.emit(false)
		_timer_fallback.stop()
		_fallback_relay()
		return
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
	if not attivo:
		return
	if host:
		# Solo per ricollegare il relay caduto: la stanza ENet resta aperta.
		if relay_configurato() and _relay != null:
			_relay.rientra()
		return
	if connesso:
		return
	# Alterna relay e diretto finche uno dei due rientra.
	if _codice_relay_da_usare != "" and relay_configurato() and (codice_diretto == "" or _riconnessioni % 2 == 1):
		_fallback_relay()
		return
	trasporto = "enet"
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
	if _thread_upnp != null: return   # stanza chiusa e riaperta di fretta: la ricerca gia partita vale anche per questa, la porta e la stessa
	_thread_upnp = Thread.new()
	_thread_upnp.start(_lavoro_upnp)


func _lavoro_upnp() -> void:
	var upnp := UPNP.new()
	var esito := upnp.discover(1000)   # cerca quattro volte: con 2500 chi chiudeva il gioco subito aspettava 9 secondi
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
		codice_diretto = codifica_codice(_ip, _porta, _pin)
		if codice_relay == "":
			codice_invito = codice_diretto
		_aggiorna_codice_copia()
	if codice_relay != "":
		_stato("Stanza relay aperta: codice %s, niente port forwarding.%s" % [codice_relay, " Diretto UPnP ok di riserva." if mappata else ""])
	elif mappata:
		_stato("Stanza aperta su internet (UPnP ok). Manda il codice invito.")
	else:
		_stato("Stanza aperta, UPnP non riuscito: se non entra nessuno, apri UDP %d sul router." % _porta)
	stanza_aggiornata.emit()


func _upnp_fallito() -> void:
	if _thread_upnp != null:
		_thread_upnp.wait_to_finish()
		_thread_upnp = null
	if attivo and host and codice_relay == "":
		_stato("Stanza aperta in rete locale. UPnP non trovato: da un'altra casa serve port-forward UDP %d o relay." % _porta)
