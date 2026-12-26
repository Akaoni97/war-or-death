class_name Amici
extends Node
## Gli amici (Nicholas, 26/12/2026: "senò ogni volta bisogna invitare"): il mio codice, la lista, chi e in linea e dove sta.
## La lista sta su questo PC (user://amici.cfg). Il server (relay/amici.mjs) sa solo chi e collegato adesso, e mostra uno all'altro solo due che si hanno in lista a vicenda.
## Vive sotto ReteOnline, cosi resta collegato anche in partita. Si collega solo se serve: chi non apre mai AMICI non chiama nessuno.

signal cambiato
signal chiamata(da: Dictionary)          ## {code, name, room, game}: un amico mi vuole nella sua stanza
signal entrato_in_linea(nome: String)

const FILE := "user://amici.cfg"
const ATTESE := [2.0, 5.0, 10.0, 20.0, 30.0]
const MASSIMO := 100

var rete: Node                           ## ReteOnline
var file := FILE                         ## le prove ne usano uno loro
var codice := ""                         ## 8 caratteri, da dare agli altri
var lista := {}                          ## codice -> nome: quelli che ho aggiunto o accettato
var richieste := {}                      ## codice -> nome: mi hanno aggiunto, tocca a me
var ignorati: Array = []
var vivi := {}                           ## codice -> {name, state, game, room}: in linea adesso
var ultima_stanza := ""
var in_linea := false
var stato := ""                          ## una riga per chi guarda
var gioca_solo := false                  ## in partita ma non online

var _segreto := ""
var _ws: WebSocketPeer
var _presentato := false
var _acceso := false
var _riprova := 0.0
var _volte := 0
var _colpo := 0.0
var _detto := {}
var _novita := false                     ## i primi che arrivano erano gia in linea: non si annuncia nessuno


static func di(una_rete: Node) -> Amici:
	if una_rete == null: return null
	var a: Amici = una_rete.get_node_or_null("Amici")
	if a == null: a = Amici.new(); a.name = "Amici"; a.rete = una_rete; una_rete.add_child(a)
	return a


func _ready() -> void:
	_carica()
	if rete != null:
		rete.posto = ("posto:" + _segreto).sha256_text(); rete.stanza_aggiornata.connect(_dico_dove_sono); rete.connessione_cambiata.connect(func(_c: bool) -> void: _dico_dove_sono())
	if not lista.is_empty() and DisplayServer.get_name() != "headless": accendi()   # le prove non chiamano il server vero


func _carica() -> void:
	var c := ConfigFile.new(); c.load(file); _segreto = str(c.get_value("io", "segreto", "")); codice = str(c.get_value("io", "codice", "")); ultima_stanza = str(c.get_value("io", "stanza", ""))
	lista = (c.get_value("amici", "lista", {}) as Dictionary).duplicate(); richieste = (c.get_value("amici", "richieste", {}) as Dictionary).duplicate(); ignorati = (c.get_value("amici", "ignorati", []) as Array).duplicate()
	if _segreto.length() < 32: _segreto = Crypto.new().generate_random_bytes(24).hex_encode(); codice = ""; _salva()
func _salva() -> void:
	var c := ConfigFile.new(); c.set_value("io", "segreto", _segreto); c.set_value("io", "codice", codice); c.set_value("io", "stanza", ultima_stanza)
	c.set_value("amici", "lista", lista); c.set_value("amici", "richieste", richieste); c.set_value("amici", "ignorati", ignorati); c.save(file)


func mio_nome() -> String:
	var c := ConfigFile.new(); c.load("user://opzioni.cfg"); return str(c.get_value("online", "nome", ""))   # vuoto finche uno non lo scrive: la finestra glielo chiede


# --- la lista

static func pulito(s: String) -> String: return s.to_upper().replace("-", "").replace(" ", "").strip_edges()
static func bello(c: String) -> String: return c.substr(0, 4) + "-" + c.substr(4) if c.length() == 8 else c


## Torna "" se va bene, se no perche no.
func aggiungi(quale: String) -> String:
	var c := pulito(quale)
	if c.length() != 8: return "Il codice amico è di 8 caratteri."
	if c == codice: return "Questo è il tuo codice: dallo al tuo amico."
	if richieste.has(c): accetta(c); return ""
	if lista.has(c): return "È già nella tua lista."
	if lista.size() >= MASSIMO: return "La lista è piena."
	ignorati.erase(c); lista[c] = ""; _salva(); _mando_lista(); cambiato.emit(); return ""
func accetta(c: String) -> void: lista[c] = str(richieste.get(c, "")); richieste.erase(c); ignorati.erase(c); _salva(); _mando_lista(); cambiato.emit()
func rifiuta(c: String) -> void:
	richieste.erase(c)
	if c not in ignorati: ignorati.append(c)
	_salva(); cambiato.emit()
func togli(c: String) -> void:
	lista.erase(c); vivi.erase(c)
	if c not in ignorati: ignorati.append(c)
	_salva(); _mando_lista(); cambiato.emit()


## Come si mostrano: prima chi mi ha chiesto, poi chi posso raggiungere, poi chi e in linea, poi gli altri.
func righe() -> Array:
	var r := []
	for c: String in richieste: r.append({code = c, name = richieste[c], tipo = "chiede", peso = 0})
	for c: String in lista:
		var v: Dictionary = vivi.get(c, {}); var d := {code = c, name = str(v.get("name", lista[c])), tipo = "spento" if lista[c] != "" else "attesa", peso = 4 if lista[c] != "" else 5, game = str(v.get("game", ""))}
		if not v.is_empty():
			d.tipo = "menu"; d.peso = 2
			if v.state == "stanza": d.tipo = "stanza_piena"
			elif v.state == "partita": d.tipo = "partita"; d.peso = 3
			if v.room != "" and (v.state == "stanza" or v.room == ultima_stanza): d.tipo = "stanza" if v.state == "stanza" else "rientra"; d.room = v.room; d.peso = 1
		r.append(d)
	r.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.name.naturalnocasecmp_to(b.name) < 0 if a.peso == b.peso else a.peso < b.peso)
	return r
func quanti_in_linea() -> int: return vivi.size()


## Chiama un amico nella stanza che ho aperto.
func chiama(c: String) -> void: _manda({"t": "invite", "to": c})


# --- il filo col server

func accendi() -> void:
	if _acceso or rete == null or rete.relay_url == "": return
	_acceso = true; _volte = 0; _collega()
func spegni() -> void:
	_acceso = false; _cade()
	if _ws != null: _ws.close(); _ws = null


func _collega() -> void:
	_ws = WebSocketPeer.new(); _presentato = false; _riprova = 0.0; stato = "Mi collego. La prima volta della giornata può volerci un minuto."; _ws.inbound_buffer_size = 262144
	if _ws.connect_to_url(rete.relay_url) != OK: _ws = null; _dopo()
	cambiato.emit()
func _dopo() -> void: _riprova = ATTESE[mini(_volte, ATTESE.size() - 1)]; _volte += 1
func _cade() -> void: in_linea = false; _presentato = false; _novita = false; _detto = {}; vivi.clear(); cambiato.emit()


func _process(dt: float) -> void:
	if not _acceso: return
	if _ws == null:
		_riprova -= dt
		if _riprova <= 0.0: _collega()
		return
	_ws.poll(); var s := _ws.get_ready_state()
	if s == WebSocketPeer.STATE_OPEN:
		if not _presentato: _presentato = true; _manda({"t": "friends_on", "secret": _segreto, "name": mio_nome(), "list": lista.keys()})
		_colpo += dt
		if _colpo >= 20.0: _colpo = 0.0; _manda({"t": "ping"})
	while _ws != null and _ws.get_available_packet_count() > 0:
		var m: Variant = JSON.parse_string(_ws.get_packet().get_string_from_utf8())
		if m is Dictionary: _arriva(m)
	if s == WebSocketPeer.STATE_CLOSED and _ws != null: _ws = null; stato = "Server degli amici non raggiungibile: riprovo da solo."; _dopo(); _cade()


func _manda(d: Dictionary) -> void: if _ws != null and _ws.get_ready_state() == WebSocketPeer.STATE_OPEN: _ws.send_text(JSON.stringify(d))
func _mando_lista() -> void: if in_linea: _manda({"t": "friends", "list": lista.keys()})


func _arriva(m: Dictionary) -> void:
	var c := pulito(str(m.get("code", ""))); var nome := str(m.get("name", "")).left(24)
	match str(m.get("t", "")):
		"friends_on":
			in_linea = true; _volte = 0; stato = ""; if codice != c: codice = c; _salva()
			_detto = {}; _dico_dove_sono(); get_tree().create_timer(2.0).timeout.connect(func() -> void: _novita = in_linea)
		"friend":
			if not lista.has(c): return
			if bool(m.get("online", false)):
				var nuovo := not vivi.has(c); vivi[c] = {name = nome, state = str(m.get("state", "menu")), game = str(m.get("game", "")), room = str(m.get("room", ""))}
				if lista[c] != nome: lista[c] = nome; _salva()
				if nuovo and _novita: entrato_in_linea.emit(nome)
			else: vivi.erase(c)
		"friend_ask": if c.length() == 8 and c not in ignorati and not lista.has(c) and (richieste.size() < MASSIMO or richieste.has(c)): richieste[c] = nome; _salva()
		"invite":
			var da := pulito(str(m.get("from", "")))
			if lista.has(da): chiamata.emit({code = da, name = nome, room = str(m.get("room", "")), game = str(m.get("game", ""))})
		"error":
			match str(m.get("code", "")):
				"elsewhere": _acceso = false; stato = "Il gioco è aperto anche da un'altra parte."
				"unknown": if not in_linea: spegni(); stato = "Il server degli amici non è ancora aggiornato. Per ora si gioca col codice."
				_: stato = str(m.get("message", ""))
		_: return
	cambiato.emit()


## Dove sono lo dico solo quando cambia.
func _dico_dove_sono() -> void:
	if rete == null: return
	if rete.attivo and rete.codice_relay != "" and rete.codice_relay != ultima_stanza and (rete.host or rete.connesso): ultima_stanza = rete.codice_relay; _salva()
	if not in_linea: return
	var g: String = "dm" if rete.modo == "deathmatch" else str(rete.config.get("gioco", "")); if g == "": g = "coop"
	var qui: bool = rete.attivo and (rete.host or rete.connesso)
	var d := {"t": "status", "name": mio_nome(), "state": "menu", "room": "", "open": false, "game": ""}
	if qui: d.state = "partita" if rete.avviata else "stanza"; d.room = rete.codice_relay; d.open = rete.host and not rete.connesso and rete.codice_relay != ""; d.game = g
	elif gioca_solo: d.state = "partita"
	if d != _detto: _detto = d; _manda(d)
