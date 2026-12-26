class_name StanzaOnline
extends Control
## Stanza online nel menu: crea/unisci con codice, nomi, pronti, avvia host.
## Stile radio militare come il resto del menu; la rete e ReteOnline.

signal chiusa
signal crea_richiesta(modo: String)
signal avvia_richiesta

const AMBRA := Color(1.0, 0.62, 0.25)
const KHAKI := Color(0.87, 0.80, 0.62)
const CHIARO := Color(0.93, 0.91, 0.84)

var rete: Node ## ReteOnline (autoload o istanza di prova)
var modo := "coop"
var _titolo: Label
var _stato: Label
var _giocatori: Label
var _nome: LineEdit
var _codice: LineEdit
var _codice_mio: LineEdit
var _btn_crea: Button
var _btn_unisci: Button
var _btn_pronto: Button
var _btn_avvia: Button
var _config_base: Dictionary = {}
var _etichetta_mio: Label
var _etichetta_ricevuto: Label
var _btn_copia: Button


func _ag() -> Node:
	return get_node_or_null("/root/AudioGioco")


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	if rete == null:
		rete = get_node_or_null("/root/ReteOnline")
	var velo := ColorRect.new()
	velo.color = Color(0.01, 0.01, 0.008, 0.72)
	velo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(velo)
	var panel := PanelContainer.new()
	panel.anchor_left = 0.5; panel.anchor_right = 0.5; panel.anchor_top = 0.5; panel.anchor_bottom = 0.5
	panel.offset_left = -340; panel.offset_right = 340; panel.offset_top = -365; panel.offset_bottom = 365
	panel.add_theme_stylebox_override("panel", _stile(Color(0.075, 0.075, 0.045, 0.98), Color(0.72, 0.55, 0.28), 3))
	add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 11)
	panel.add_child(v)
	_titolo = _label("STANZA ONLINE", 34, AMBRA, v, true)
	_label("Radio di squadra · codice invito · host autoritativo", 15, KHAKI, v)
	_label("IL TUO NOME", 14, KHAKI, v)
	_nome = _campo(v, "Nicholas")
	_nome.text = _nome_salvato()
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 10)
	v.add_child(fila)
	_btn_crea = _bottone("CREA STANZA", fila, _crea)
	_btn_unisci = _bottone("UNISCITI", fila, _unisci)
	_etichetta_mio = _label("CODICE DA MANDARE AL COMPAGNO", 14, KHAKI, v)
	var fila_codice := HBoxContainer.new()
	fila_codice.add_theme_constant_override("separation", 10)
	v.add_child(fila_codice)
	_codice_mio = _campo(fila_codice, "— crea la stanza —")
	_codice_mio.editable = false
	_codice_mio.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_copia = _bottone("COPIA", fila_codice, func() -> void:
		var da_copiare: String = rete.codice_copia if rete != null and rete.codice_copia != "" else _codice_mio.text
		DisplayServer.clipboard_set(da_copiare)
		_stato.text = "Codice copiato: mandalo al compagno. Il gioco prova diretto, poi relay da solo." if rete != null and rete.codice_relay != "" else "Codice copiato: mandalo al compagno.")
	_btn_copia.custom_minimum_size.x = 120
	_btn_copia.size_flags_horizontal = Control.SIZE_SHRINK_END
	_etichetta_ricevuto = _label("CODICE RICEVUTO", 14, KHAKI, v)
	_codice = _campo(v, "XXXXXX (relay) o codice copiato")
	_giocatori = _label("In attesa...", 19, CHIARO, v)
	_stato = _label("", 16, KHAKI, v)
	_stato.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_stato.custom_minimum_size.y = 46
	var fila2 := HBoxContainer.new()
	fila2.add_theme_constant_override("separation", 10)
	v.add_child(fila2)
	_btn_pronto = _bottone("PRONTO", fila2, _pronto)
	_btn_avvia = _bottone("AVVIA PARTITA ▸", fila2, func() -> void: avvia_richiesta.emit())
	_bottone("← CHIUDI", v, _chiudi)
	var nota := "Relay attivo: codice di 6 caratteri, niente port forwarding. COPIA include anche la strada diretta: il gioco la prova 4 secondi, poi passa al relay da solo." if ReteWar.RELAY_URL != "" else "Relay pronto ma non ancora attivo (manca l'hosting): per ora codice diretto con UPnP, o port-forward UDP %d se il router/CGNAT blocca." % ReteWar.PORTA
	_label(nota, 13, Color(KHAKI, 0.75), v).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if rete != null:
		rete.stato.connect(func(_t: String) -> void: _aggiorna())
		rete.stanza_aggiornata.connect(_aggiorna)
		rete.connessione_cambiata.connect(func(_c: bool) -> void: _aggiorna())
	_aggiorna()


func apri(nuovo_modo: String, crea: bool, config_base: Dictionary = {}) -> void:
	modo = nuovo_modo
	_config_base = config_base.duplicate(true)
	visible = true
	_titolo.text = {"zombie": "ZOMBIE IN DUE", "difendi": "DIFENDI O MUORI IN DUE", "incursione": "INCURSIONE IN DUE"}.get(str(config_base.get("gioco", "")), "COOPERATIVA ONLINE") if modo == "coop" else "DEATHMATCH ONLINE"
	_aggiorna()
	if crea:
		_crea()
	else:
		_codice.grab_focus()


func _crea() -> void:
	_salva_nome()
	if rete != null:
		rete.crea_stanza(modo, _nome.text, _config_base)
	_aggiorna()


func _unisci() -> void:
	_salva_nome()
	if rete != null:
		rete.unisci(_codice.text, _nome.text)
	_aggiorna()


func _pronto() -> void:
	if rete == null or rete.giocatore < 0:
		return
	rete.imposta_pronto(not rete.pronto_giocatore(rete.giocatore))
	_aggiorna()


func _chiudi() -> void:
	if rete != null and rete.attivo and not rete.avviata:
		rete.chiudi()
	visible = false
	chiusa.emit()


func _aggiorna() -> void:
	if not is_inside_tree() or _stato == null:
		return
	var sono_host: bool = rete != null and rete.attivo and rete.host
	_etichetta_mio.visible = sono_host
	_codice_mio.visible = sono_host
	_btn_copia.visible = sono_host
	_etichetta_ricevuto.visible = not sono_host
	_codice.visible = not sono_host
	if rete == null or not rete.attivo:
		_giocatori.text = "Crea una stanza o unisciti con un codice."
		_stato.text = "In due: insieme contro il computer, nella modalità scelta da chi crea la stanza. DeathMatch: uno contro l'altro."
		_codice_mio.text = ""
		_btn_pronto.disabled = true
		_btn_avvia.disabled = true
		return
	_codice_mio.text = rete.codice_invito
	_etichetta_mio.text = "CODICE RELAY DA MANDARE (6 CARATTERI)" if rete.codice_relay != "" else "CODICE DA MANDARE AL COMPAGNO"
	var a: String = rete.nomi[0] if rete.nomi[0] != "" else "in attesa"
	var b: String = rete.nomi[1] if rete.nomi[1] != "" else "in attesa"
	_giocatori.text = "1  %s  %s\n2  %s  %s" % [a, "● PRONTO" if rete.pronto_giocatore(0) else "○", b, "● PRONTO" if rete.pronto_giocatore(1) else "○"]
	_stato.text = rete.ultimo_stato
	_btn_pronto.disabled = not rete.connesso and not rete.host
	_btn_pronto.text = "NON PRONTO" if rete.giocatore >= 0 and rete.pronto_giocatore(rete.giocatore) else "PRONTO"
	_btn_avvia.disabled = not rete.puo_avviare()
	_btn_crea.disabled = rete.attivo and rete.host
	_btn_unisci.disabled = rete.attivo and (rete.host or rete.connesso)


func _nome_salvato() -> String:
	var cfg := ConfigFile.new()
	cfg.load("user://opzioni.cfg")
	return str(cfg.get_value("online", "nome", "Nicholas"))


func _salva_nome() -> void:
	var cfg := ConfigFile.new()
	cfg.load("user://opzioni.cfg")
	cfg.set_value("online", "nome", _nome.text.strip_edges())
	cfg.save("user://opzioni.cfg")


func _stile(bg: Color, bordo: Color, spessore: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = bordo
	s.set_border_width_all(spessore)
	s.set_corner_radius_all(4)
	s.set_content_margin_all(18)
	return s


func _label(t: String, corpo: int, col: Color, parent: Node, titolo := false) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", corpo)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("shadow_offset_x", 2)
	l.add_theme_constant_override("shadow_offset_y", 2)
	if titolo:
		l.add_theme_font_override("font", Stile.TITOLI)
	parent.add_child(l)
	return l


func _campo(parent: Node, segnaposto: String) -> LineEdit:
	var e := LineEdit.new()
	e.placeholder_text = segnaposto
	e.custom_minimum_size.y = 44
	e.add_theme_font_size_override("font_size", 20)
	e.add_theme_color_override("font_color", CHIARO)
	e.add_theme_stylebox_override("normal", _stile(Color(0.04, 0.04, 0.03, 0.97), Color(0.45, 0.40, 0.30), 1))
	e.add_theme_stylebox_override("focus", _stile(Color(0.10, 0.07, 0.03, 0.98), AMBRA, 2))
	parent.add_child(e)
	return e


func _bottone(t: String, parent: Node, f: Callable) -> Button:
	var b := Button.new()
	b.text = t
	b.custom_minimum_size = Vector2(180, 48)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_font_override("font", Stile.TITOLI)
	b.add_theme_font_size_override("font_size", 19)
	b.add_theme_color_override("font_color", KHAKI)
	b.add_theme_color_override("font_hover_color", Color(1, 0.86, 0.5))
	b.add_theme_color_override("font_disabled_color", Color(0.45, 0.43, 0.38))
	b.add_theme_stylebox_override("normal", _stile(Color(0.07, 0.065, 0.05, 0.97), Color(0.45, 0.40, 0.30), 1))
	b.add_theme_stylebox_override("hover", _stile(Color(0.16, 0.10, 0.04, 0.98), AMBRA, 2))
	b.add_theme_stylebox_override("focus", _stile(Color(0.16, 0.10, 0.04, 0.98), AMBRA, 2))
	b.add_theme_stylebox_override("disabled", _stile(Color(0.05, 0.05, 0.045, 0.85), Color(0.28, 0.26, 0.22), 1))
	b.mouse_entered.connect(func() -> void: if _ag(): _ag().ui_hover())
	b.pressed.connect(func() -> void:
		if _ag(): _ag().ui_click()
		f.call())
	parent.add_child(b)
	return b
