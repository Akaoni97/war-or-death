class_name StanzaOnline
extends LastraHud
## Stanza online nel menu: crea o unisciti con un codice, i giocatori (due, tre o quattro), pronti, via. La rete e ReteOnline: qui si vede e si preme.
## Rifatta il 26/12/2026 nello stile di ogni modalita (Nicholas): lastra e pezzi di LastraHud.
## Due facce: fuori (CREA STANZA accanto a UNISCITI) e dentro (il codice grande, i due giocatori, PRONTO e AVVIA PARTITA).

signal chiusa
signal crea_richiesta(modo: String)
signal avvia_richiesta
signal amici_richiesti                     # dalla stanza si apre la lista, per chiamare qualcuno
signal lati_da_girare                      # DeathMatch a squadre: chi ospita cambia chi sta con chi
signal gioco_da_cambiare                   # chi ospita sceglie un altro gioco: la stanza resta aperta

const TITOLI := {"zombie": "SOPRAVVIVENZA ZOMBIE", "difendi": "DIFENDI O MUORI", "incursione": "INCURSIONE", "estrazione": "ESTRAZIONE", "bottino": "BOTTINO"}
const TEMI := {"zombie": "zombie", "difendi": "dif", "incursione": "inc"}
const PANNELLI := [Rect2(44, 272, 566, 396), Rect2(630, 272, 566, 396)]   # fuori: crea, unisciti
const CODICE := Rect2(44, 258, 1152, 118)
const POSTI := [Rect2(44, 396, 566, 214), Rect2(630, 396, 566, 214)]      # dentro: i due giocatori
const COMPAGNI := [Unit.Role.ASSAULT, Unit.Role.HEAVY, Unit.Role.MEDIC, Unit.Role.ENGINEER]
const PRONTO_SI := Color("3f8f3a")

var rete: Node ## ReteOnline (autoload o istanza di prova)
var modo := "coop"
var _config_base: Dictionary = {}
var _nome: LineEdit
var _codice: LineEdit
var _codice_mio: LineEdit
var _btn_crea: Button
var _btn_unisci: Button
var _btn_copia: Button
var _btn_pronto: Button
var _btn_avvia: Button
var _btn_chiudi: Button
var _btn_amici: Button
var _btn_gioco: Button
var _btn_lati: Button
var _stato := ""
var _copiato := 0.0
var _t := 0.0
var _battito := 0


func _ready() -> void:
	super()
	if rete == null: rete = get_node_or_null("/root/ReteOnline")
	_nome = campo(Rect2(884, 200, 312, 48), 27, "Come ti chiami?", 16); _nome.text = _nome_salvato()
	_btn_crea = tasto(Rect2(68, 566, 518, 80), {nome = "CREA STANZA"}, _crea, true)
	_codice = campo(Rect2(654, 424, 518, 100), 60, "CODICE"); _codice.text_submitted.connect(func(_s: String) -> void: if not _btn_unisci.disabled: _unisci())
	_codice.text_changed.connect(func(_s: String) -> void: _aggiorna())
	_btn_unisci = tasto(Rect2(654, 566, 518, 80), {nome = "UNISCITI"}, _unisci, true)
	_codice_mio = campo(Rect2(300, 274, 620, 90), 76, ""); _codice_mio.editable = false; _codice_mio.focus_mode = Control.FOCUS_CLICK
	_btn_copia = tasto(Rect2(952, 284, 216, 68), {nome = "COPIA"}, _copia); _btn_copia.set_meta("carta", true)
	_btn_chiudi = tasto(Rect2(44, 698, 200, 74), {nome = "CHIUDI"}, _chiudi)
	_btn_pronto = tasto(Rect2(264, 698, 400, 74), {nome = "PRONTO"}, _pronto)
	_btn_avvia = tasto(Rect2(684, 698, 512, 74), {nome = "AVVIA PARTITA"}, func() -> void: avvia_richiesta.emit(), true)
	_btn_amici = tasto(Rect2(730, 624, 228, 60), {nome = "CHIAMA UN AMICO"}, func() -> void: amici_richiesti.emit())
	_btn_gioco = tasto(Rect2(968, 624, 228, 60), {nome = "CAMBIA GIOCO"}, func() -> void: gioco_da_cambiare.emit())
	_btn_lati = tasto(Rect2(492, 624, 228, 60), {nome = "GIRA LE SQUADRE"}, func() -> void: lati_da_girare.emit())
	if rete != null:
		rete.stato.connect(func(_s: String) -> void: _aggiorna())
		rete.stanza_aggiornata.connect(_aggiorna)
		rete.connessione_cambiata.connect(func(_c: bool) -> void: _aggiorna())
	_cambia_tema(); _aggiorna()


func apri(nuovo_modo: String, crea: bool, config_base: Dictionary = {}) -> void:
	var gia: bool = crea and dentro() and rete.host
	if gia: rete.cambia_gioco(nuovo_modo, config_base)   # la stanza c'e gia: cambia solo il gioco. Prima di _aggiorna, che si riveste come la stanza: dopo, rimetteva il gioco vecchio
	modo = nuovo_modo; _config_base = config_base.duplicate(true); _stato = ""; _copiato = 0.0; _cambia_tema(); visible = true; _aggiorna()
	if gia: return
	if crea: _crea()
	else: _codice.grab_focus()


## Torno a vedere la stanza dove sono gia.
func mostra() -> void: _nome.text = _nome_salvato(); visible = true; _segui(); _aggiorna()


## Un amico ha la stanza aperta: si entra senza scrivere niente.
func entra_da(codice: String) -> void:
	if rete == null: return
	_nome.text = _nome_salvato(); _codice.text = codice; _config_base = {}; modo = "coop"; _cambia_tema(); visible = true; _unisci()


## Il gioco lo decide chi ospita: chi e entrato si veste come lui.
func _segui() -> void:
	if not dentro(): return
	var c: Dictionary = rete.config
	if rete.modo == modo and str(c.get("gioco", "")) == str(_config_base.get("gioco", "")) and c.get("campo") == _config_base.get("campo") and c.get("mappa") == _config_base.get("mappa") and c.get("storia", "") == _config_base.get("storia", "") and c.get("persone", 2) == _config_base.get("persone", 2) and c.get("lati", []) == _config_base.get("lati", []): return
	modo = rete.modo; _config_base = c.duplicate(true); _cambia_tema()


## Cosa si gioca, scritto accanto al titolo.
func _dove() -> String:
	if _gioco() == "zombie": return CampiZombie.nome(str(_config_base.get("campo", "")))
	if _gioco() in ["estrazione", "bottino"]: var s: String = Estrazione.storia(str(_config_base.get("storia", ""))).titolo; return Lingua.t(s).left(1) + Lingua.t(s).substr(1).to_lower()
	return _in_quanti() if _gioco() != "" or not _config_base.has("mappa") else str(_config_base.mappa).capitalize()


func _persone() -> int: return int(_config_base.get("persone", 2))
func _in_quanti() -> String: return {2: "in due, online", 3: "in tre, online", 4: "in quattro, online"}.get(_persone(), "in due, online")
## Giocatore -> squadra, nel DeathMatch fra tre o quattro. Vuoto altrove.
func _lati() -> Array: return _config_base.get("lati", []) if modo == "deathmatch" and _persone() > 2 else []
func _di_contro() -> String: return {2: "online, uno contro l'altro", 3: "online, uno contro due", 4: "online, due contro due"}.get(_persone(), "online")
## Chi e seduto dove: nel DeathMatch a squadre prima i blu e poi i rossi.
func _seduti() -> Array:
	var l := _lati(); return range(_persone()) if l.size() != _persone() else Giocatori.di_squadra(l, 0) + Giocatori.di_squadra(l, 1)
func _posti() -> Array:
	var n := _persone(); var largo := (1152.0 - 20 * (n - 1)) / n
	return POSTI if n < 3 else range(n).map(func(i: int) -> Rect2: return Rect2(44 + i * (largo + 20), 396, largo, 214))
func _gioco() -> String: return str(_config_base.get("gioco", "")) if modo == "coop" else ""
func _cambia_tema() -> void:
	veste(TEMI.get(_gioco(), "coop") if modo == "coop" else "dm")
	for e: LineEdit in [_nome, _codice, _codice_mio]: tingi(e)
	if tema == "zombie": for s in ["font_color", "font_uneditable_color"]: _codice_mio.add_theme_color_override(s, INCHIOSTRO)   # il codice e scritto sulla carta
	elif tema != "zombie": _codice_mio.add_theme_color_override("font_uneditable_color", t.accento)


func _crea() -> void:
	_salva_nome()
	if rete != null: rete.crea_stanza(modo, _nome.text, _config_base)
	_aggiorna()


func _unisci() -> void:
	_salva_nome()
	if rete != null: rete.unisci(_codice.text.strip_edges(), _nome.text)
	_aggiorna()


func _pronto() -> void:
	if rete == null or rete.giocatore < 0: return
	rete.imposta_pronto(not rete.pronto_giocatore(rete.giocatore)); _aggiorna()


func _copia() -> void:
	DisplayServer.clipboard_set(rete.codice_copia if rete != null and rete.codice_copia != "" else _codice_mio.text); _copiato = 2.5; _aggiorna()


func _chiudi() -> void:
	if rete != null and rete.attivo and not rete.avviata: rete.chiudi()
	visible = false; chiusa.emit()


## Dentro: la stanza e mia, o quella dell'altro mi ha fatto entrare.
func dentro() -> bool: return rete != null and rete.attivo and (rete.host or rete.connesso)
func nome_di(i: int) -> String: return rete.nomi[i] if rete != null and i < rete.nomi.size() else ""


func _aggiorna() -> void:
	if not is_inside_tree() or _btn_avvia == null: return
	_segui()
	var si := dentro(); var ospito: bool = si and rete.host; var chiamo: bool = rete != null and rete.attivo and not si
	for c: Control in [_nome, _btn_crea, _codice, _btn_unisci]: c.visible = not si
	for c: Control in [_codice_mio, _btn_copia]: c.visible = ospito
	_btn_pronto.visible = si; _btn_avvia.visible = ospito; _btn_gioco.visible = ospito; _btn_amici.visible = ospito and not rete.connesso; _btn_lati.visible = ospito and not _lati().is_empty(); _btn_pronto.size.x = 400 if ospito else 932; _btn_pronto.set_meta("grosso", si and not ospito and not rete.pronto_giocatore(rete.giocatore)); _btn_pronto.queue_redraw()
	_btn_crea.disabled = chiamo; _btn_unisci.disabled = chiamo or _codice.text.strip_edges() == ""; cambia(_btn_unisci, "CHIAMO..." if chiamo else "UNISCITI")
	_stato = _parole(rete.ultimo_stato) if rete != null else ""
	if ospito:
		_codice_mio.text = rete.codice_invito; _codice_mio.add_theme_font_override("font", _spaziato(10 if _codice_mio.text.length() < 9 else 2)); _codice_mio.add_theme_font_size_override("font_size", T.adatta(_codice_mio.get_theme_font("font"), _codice_mio.text, 76, 590, 24))
		cambia(_btn_copia, "COPIATO" if _copiato > 0.0 else "COPIA"); _btn_avvia.disabled = not rete.puo_avviare()
		cambia(_btn_avvia, "AVVIA PARTITA", "" if rete.puo_avviare() else (_manca() if not rete.connesso else "Aspetta che siate pronti tutti e due" if rete.quanti < 3 else "Aspetta che siate pronti tutti"))
	else: _codice_mio.text = ""
	if si:
		var io: bool = rete.giocatore >= 0 and rete.pronto_giocatore(rete.giocatore); _btn_pronto.disabled = not rete.connesso and not rete.host
		cambia(_btn_pronto, "NON SONO PRONTO" if io else "SONO PRONTO")
	foglio.queue_redraw()


func _manca() -> String:
	if rete.quanti < 3: return "Manca il compagno"
	return "Manca un giocatore" if rete.posti_liberi() == 1 else ("Missing %d players" if Lingua.inglese() else "Mancano %d giocatori") % rete.posti_liberi()


## Quello che dice la rete, per chi gioca.
func _parole(s: String) -> String:
	if s.begins_with("Stanza relay aperta") and not rete.connesso: return "Stanza aperta. Appena il compagno scrive il codice lo vedi qui." if rete.quanti < 3 else "Stanza aperta. Appena gli altri scrivono il codice li vedi qui."
	if Lingua.inglese(): return s
	return s.replace(" e entrato", " è entrato").replace(" si e ", " si è ").replace(" puo ", " può ").replace(" via relay", "")


static var _spazi := {}
static func _spaziato(px: int) -> Font:
	if not _spazi.has(px): var f := FontVariation.new(); f.base_font = T.FORTE; f.spacing_glyph = px; _spazi[px] = f
	return _spazi[px]


func _process(dt: float) -> void:
	super(dt)
	if not visible: return
	_t += dt
	if _copiato > 0.0: _copiato -= dt; if _copiato <= 0.0: _aggiorna()
	if int(_t / 0.5) != _battito: _battito = int(_t / 0.5); foglio.queue_redraw()   # i puntini di chi si aspetta


func _input(ev: InputEvent) -> void:
	if visible and ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode == KEY_ESCAPE: get_viewport().set_input_as_handled(); _chiudi()


# --- il disegno

func _scrivi() -> void:
	var si := dentro(); titolo(TITOLI.get(_gioco(), "COOPERATIVA") if modo == "coop" else "DEATHMATCH", (_dove() if si else _in_quanti()) if modo == "coop" else _di_contro(), 1150.0 if si else 800.0)
	if si: _dentro()
	else: _fuori()
	if _stato != "":
		var x := 44.0 if si else 270.0; var y := 654.0 if si else 735.0; T.icona(foglio, "guardia", Vector2(x + 18, y), 26, t.accento); T.scrivi(foglio, T.TESTO, _stato, Vector2(x + 42, y + 8), T.adatta(T.TESTO, _stato, 23, ((680.0 if _lati().is_empty() else 480.0) if si and rete.host else 1150.0) - x, 14), t.testo)


func _fuori() -> void:
	T.destra(foglio, T.FORTE, "IL TUO NOME", Vector2(1194, 190), 20, t.accento)
	for i in 2:
		var r: Rect2 = PANNELLI[i]; foglio.draw_rect(r, Color(0, 0, 0, 0.44)); foglio.draw_rect(Rect2(r.position, Vector2(r.size.x, 4)), t.accento); foglio.draw_rect(r, Color(1, 1, 1, 0.09), false, 1.0)
		T.icona(foglio, "porta" if i == 0 else "passa", r.position + Vector2(52, 48), 48, t.accento); T.scrivi(foglio, t.titoli, ["OSPITI TU", "HAI UN CODICE?"][i], r.position + Vector2(90, 65), 46, t.testo)
	paragrafo("Apri la stanza e il gioco ti dà un codice. Lo mandi al compagno, lui lo scrive ed è dentro. La partita la fai partire tu.", Rect2(70, 376, 514, 180), 28, Color(t.testo, 0.92)); T.scrivi(foglio, T.TESTO, "Scrivi qui quello che ti ha mandato il compagno.", Vector2(656, 400), 25, Color(t.testo, 0.85))


func _dentro() -> void:
	var p: String = "dm" if tema == "coop" else tema; var carta := tema == "zombie"; var c: Color = INCHIOSTRO if carta else t.testo; pezzo(foglio, p + "_codice", CODICE)
	if rete.host:
		T.scrivi(foglio, t.titoli, "IL CODICE", CODICE.position + Vector2(66, 56), 34, c); T.scrivi(foglio, T.FORTE, "mandalo al compagno" if rete.quanti < 3 else "mandalo agli altri", CODICE.position + Vector2(66, 86), 22, Color(c, 0.85))
	else:
		var s := ("%s'S ROOM" if Lingua.inglese() else "STANZA DI %s") % nome_di(0).to_upper(); T.centro(foglio, t.titoli, s, CODICE.position + Vector2(CODICE.size.x / 2, 60), T.adatta(t.titoli, s, 46, 1000), c)
		T.centro(foglio, T.FORTE, "La partita parte quando preme AVVIA PARTITA", CODICE.position + Vector2(CODICE.size.x / 2, 94), 23, Color(c, 0.85))
	if _persone() > 2:
		var fila := _seduti(); for k in fila.size(): _posto(fila[k], p, carta, _posti()[k])
		return
	for i in 2: _posto(i, p, carta, POSTI[i])
	var m := Vector2(620, 503); foglio.draw_circle(m, 33, Color(0, 0, 0, 0.9), true, -1, true); foglio.draw_circle(m, 33, t.accento, false, 3.0, true); 
	if modo == "coop": foglio.draw_rect(Rect2(m - Vector2(15, 3.5), Vector2(30, 7)), t.accento); foglio.draw_rect(Rect2(m - Vector2(3.5, 15), Vector2(7, 30)), t.accento)
	else: T.centro(foglio, t.titoli, "VS", m + Vector2(0, 11), 30, t.accento)


## Un giocatore: foto, nome, e se e pronto. Vuoto finche non entra nessuno.
func _posto(i: int, p: String, carta: bool, r: Rect2) -> void:
	if r.size.x < 500: _posto_stretto(i, p, carta, r); return
	var n := nome_di(i); var c: Color = INCHIOSTRO if carta else t.testo; var mio: Color = Giocatori.colore(i) if modo == "coop" else T.LATI[i]; var pronto: bool = n != "" and rete.pronto_giocatore(i); pezzo(foglio, p + "_posto", r, Color.WHITE if n != "" else Color(0.55, 0.55, 0.55))
	var q := Rect2(r.position + Vector2(18, 18), Vector2(178, 178)); var ruolo: int = [Unit.Role.ASSAULT, Unit.Role.HEAVY][i]; var lato := 0 if modo == "coop" else i
	T.foto(foglio, T.ritratto(ruolo, lato, n == ""), q, 6.0, Color.WHITE if n != "" else Color(0.55, 0.55, 0.55)); foglio.draw_rect(q, mio if n != "" else Color(c, 0.4), false, 4.0)
	foglio.draw_rect(Rect2(q.position, Vector2(48, 44)), mio if n != "" else Color(0.25, 0.25, 0.25)); T.centro(foglio, t.titoli, str(i + 1), q.position + Vector2(24, 35), 32, INCHIOSTRO if n != "" else Color(0.7, 0.7, 0.7))
	var x := q.end.x + 22; var largo := r.end.x - x - 40.0
	if n == "":
		T.scrivi(foglio, t.titoli, "IN ATTESA" + ".".repeat(_battito % 4), Vector2(x, r.position.y + 102), 42, t.testo if carta else Color(t.testo, 0.8)); T.scrivi(foglio, T.FORTE, "appena scrive il codice è qui", Vector2(x, r.position.y + 136), T.adatta(T.FORTE, "appena scrive il codice è qui", 23, largo), Color(t.testo, 0.85)); return
	T.scrivi(foglio, T.FORTE, "TU" if i == rete.giocatore else "IL COMPAGNO" if modo == "coop" else "L'AVVERSARIO", Vector2(x, r.position.y + 46), 22, Color(c, 0.75)); T.scrivi(foglio, t.titoli, n.to_upper(), Vector2(x, r.position.y + 96), T.adatta(t.titoli, n.to_upper(), 50, largo, 18), c)
	var b := Rect2(x, r.position.y + 122, largo, 66); var s := "PRONTO" if pronto else "NON ANCORA PRONTO"
	if pronto: foglio.draw_rect(b, PRONTO_SI); foglio.draw_polyline(PackedVector2Array([b.position + Vector2(22, 34), b.position + Vector2(33, 46), b.position + Vector2(54, 20)]), Color.WHITE, 7.0, true); T.scrivi(foglio, t.titoli, s, b.position + Vector2(72, 47), 36, Color.WHITE)
	else: foglio.draw_rect(b, Color(c, 0.10)); foglio.draw_rect(b, Color(c, 0.5), false, 2.0); T.centro(foglio, t.titoli, s, b.get_center() + Vector2(0, 11), T.adatta(t.titoli, s, 30, b.size.x - 24), Color(c, 0.8))


## In tre o in quattro si sta stretti: la foto piccola col nome accanto, sotto se e pronto. A squadre sopra c'e scritto con chi sta.
func _posto_stretto(i: int, p: String, carta: bool, r: Rect2) -> void:
	var n := nome_di(i); var c: Color = INCHIOSTRO if carta else t.testo; var mio := Giocatori.colore(i); var pronto: bool = n != "" and rete.pronto_giocatore(i); var l := _lati(); var lato: int = l[i] if i < l.size() else 0
	pezzo(foglio, p + "_posto", r, Color.WHITE if n != "" else Color(0.55, 0.55, 0.55))
	var q := Rect2(r.position + Vector2(18, 20), Vector2(92, 92)); T.foto(foglio, T.ritratto(COMPAGNI[i], lato, n == ""), q, 6.0, Color.WHITE if n != "" else Color(0.55, 0.55, 0.55)); foglio.draw_rect(q, mio if n != "" else Color(c, 0.4), false, 4.0)
	foglio.draw_rect(Rect2(q.position, Vector2(30, 28)), mio if n != "" else Color(0.25, 0.25, 0.25)); T.centro(foglio, t.titoli, str(i + 1), q.position + Vector2(15, 23), 22, INCHIOSTRO if n != "" else Color(0.7, 0.7, 0.7))
	var x := q.end.x + 14; var largo := r.end.x - x - 18.0; var b := Rect2(r.position.x + 18, r.position.y + 134, r.size.x - 36, 56)
	var chi: String = "TU" if i == rete.giocatore else "IL COMPAGNO"
	if not l.is_empty(): chi = ["SQUADRA BLU", "SQUADRA ROSSA"][lato]; foglio.draw_rect(Rect2(r.position + Vector2(18, 10), Vector2(r.size.x - 36, 5)), T.LATI[lato])
	T.scrivi(foglio, T.FORTE, chi, Vector2(x, r.position.y + 46), T.adatta(T.FORTE, Lingua.t(chi), 20, largo, 12), Color(c if n != "" else t.testo, 0.8))
	if n == "": var a := "IN ATTESA"; T.scrivi(foglio, t.titoli, Lingua.t(a) + ".".repeat(_battito % 4), Vector2(x, r.position.y + 90), T.adatta(t.titoli, Lingua.t(a) + "...", 34, largo, 16), Color(t.testo, 0.85)); return
	T.scrivi(foglio, t.titoli, n.to_upper(), Vector2(x, r.position.y + 90), T.adatta(t.titoli, n.to_upper(), 38, largo, 14), c)
	if pronto: foglio.draw_rect(b, PRONTO_SI); T.centro(foglio, t.titoli, "PRONTO", b.get_center() + Vector2(0, 12), 32, Color.WHITE)
	else: foglio.draw_rect(b, Color(c, 0.10)); foglio.draw_rect(b, Color(c, 0.5), false, 2.0); T.centro(foglio, t.titoli, "NON ANCORA PRONTO", b.get_center() + Vector2(0, 9), T.adatta(t.titoli, Lingua.t("NON ANCORA PRONTO"), 26, b.size.x - 20), Color(c, 0.8))


# --- il nome si ricorda

func _nome_salvato() -> String:
	var cfg := ConfigFile.new(); cfg.load("user://opzioni.cfg"); return str(cfg.get_value("online", "nome", "Nicholas"))


func _salva_nome() -> void:
	var cfg := ConfigFile.new(); cfg.load("user://opzioni.cfg"); cfg.set_value("online", "nome", _nome.text.strip_edges()); cfg.save("user://opzioni.cfg")
