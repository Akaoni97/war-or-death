class_name SceltaGiocatori
extends ColorRect
## IN QUANTI SIETE? (Nicholas, 26/12/2026): ogni modalita contro il computer si gioca da soli, in due sullo stesso PC o in due online. In tre (Luca, 29/12/2026) uguale, con sei operatori; nel DeathMatch si e in tre o in quattro, a squadre.

signal scelta(come: String)    # "solo", "locale", "crea", "unisciti"
signal indietro

const VOCI := ["solo", "locale", "crea", "unisciti"]
var persone := 2               # quante, quando non si e da soli
var _scelte: Array = [2, 3]    # fra cui scegliere
var _a_squadre := false
var _teste: Array[Button] = [] # i tasti IN DUE, IN TRE, IN QUATTRO
var tasti := {}
var _titolo := Label.new()
var btn_indietro := Button.new()


func _ag() -> Node: return get_node_or_null("/root/AudioGioco")


func _init() -> void:
	visible = false; color = Color(0.012, 0.012, 0.01, 0.9); theme = Stile.tema(); z_index = 10


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var centro := CenterContainer.new(); centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); add_child(centro)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 14); centro.add_child(v)
	var t := Label.new(); t.text = "IN QUANTI SIETE?"; t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; t.add_theme_font_override("font", Stile.TITOLI); t.add_theme_font_size_override("font_size", 40); t.add_theme_color_override("font_color", Stile.ORO); v.add_child(t)
	_titolo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; _titolo.add_theme_font_size_override("font_size", 18); _titolo.add_theme_color_override("font_color", Stile.GRIGIO); v.add_child(_titolo)
	var fila := HBoxContainer.new(); fila.alignment = BoxContainer.ALIGNMENT_CENTER; fila.add_theme_constant_override("separation", 12); v.add_child(fila)
	for n in [2, 3, 4]:
		var b := Button.new(); b.text = {2: "IN DUE", 3: "IN TRE", 4: "IN QUATTRO"}[n]; b.custom_minimum_size = Vector2(245, 58); b.add_theme_font_override("font", Stile.TITOLI); b.add_theme_font_size_override("font_size", 24); b.pressed.connect(_siete.bind(n)); fila.add_child(b); _teste.append(b)
	for x: String in VOCI:
		var b := Button.new(); b.custom_minimum_size = Vector2(760, 92); b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		for k in ["normal", "hover", "pressed", "focus", "hover_pressed"]: b.add_theme_stylebox_override(k, StyleBoxEmpty.new())
		b.draw.connect(_disegna.bind(b, x)); b.pressed.connect(_prendi.bind(x)); for s: Signal in [b.mouse_entered, b.mouse_exited, b.focus_entered, b.focus_exited]: s.connect(b.queue_redraw)
		b.mouse_entered.connect(func() -> void: if _ag(): _ag().ui_hover())
		v.add_child(b); tasti[x] = b
	btn_indietro.text = "INDIETRO"; btn_indietro.custom_minimum_size = Vector2(260, 52); btn_indietro.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; btn_indietro.add_theme_font_override("font", Stile.TITOLI); btn_indietro.add_theme_font_size_override("font_size", 20); btn_indietro.pressed.connect(_via); v.add_child(btn_indietro)


## a_squadre: DeathMatch fra persone, in tre o in quattro e mai da soli.
func apri(titolo: String, quante := persone, a_squadre := false) -> void:
	_titolo.text = titolo; _a_squadre = a_squadre; _scelte = [3, 4] if a_squadre else [2, 3]; tasti.solo.visible = not a_squadre; visible = true
	_siete(quante if quante in _scelte else _scelte[0], false); (tasti.locale if a_squadre else tasti.solo).grab_focus()


func _siete(n: int, suona := true) -> void:
	persone = n
	if suona and _ag(): _ag().ui_click()
	for i in _teste.size():
		var b := _teste[i]; var suo := i + 2 == n; b.visible = i + 2 in _scelte
		for k in ["normal", "hover", "pressed", "focus"]: b.add_theme_stylebox_override(k, Stile.scatola(Color(Stile.ORO, 0.95) if suo else Color(0.075, 0.08, 0.075, 0.97), Stile.ORO if suo or k in ["hover", "focus"] else Color(0.42, 0.40, 0.33, 0.8)))
		for k in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color"]: b.add_theme_color_override(k, Color(0.08, 0.07, 0.03) if suo else Stile.CHIARO)
	for k: String in tasti: tasti[k].queue_redraw()


## [titolo, spiegazione] di una voce, per quanti si e.
func _voce(x: String) -> Array:
	var teste: String = {2: "IN DUE", 3: "IN TRE", 4: "IN QUATTRO"}[persone]
	match x:
		"solo": return [Lingua.t("DA SOLO"), "Tutta la squadra è tua"]
		"crea": return [Lingua.t(teste + " ONLINE  ·  CREA STANZA"), "Scegli tu la squadra e chi comanda chi, poi mandi il codice" if not _a_squadre else "Scegli la mappa e le squadre, poi mandi il codice"]
		"unisciti": return [Lingua.t("ONLINE  ·  UNISCITI"), "Hai già il codice di chi ospita"]
	var come := "Un mouse in due: due operatori a testa, il quinto al computer" if persone == 2 else "Un mouse in tre: sei operatori, due a testa, niente computer"
	if _a_squadre: come = "Uno con una squadra intera, contro due che si dividono l'altra" if persone == 3 else "Due contro due: due operatori a testa, il quinto al computer"
	return [Lingua.t(teste + ", STESSO COMPUTER"), come]


func _prendi(come: String) -> void:
	if _ag(): _ag().ui_click()
	visible = false; scelta.emit(come)
func _via() -> void:
	if _ag(): _ag().ui_click()
	visible = false; indietro.emit()


## Le figure a sinistra dicono quanti si e, senza leggere.
func _disegna(b: Button, x: String) -> void:
	var voce := _voce(x)
	var r := Rect2(Vector2.ZERO, b.size); var acceso := b.is_hovered() or b.has_focus()
	b.draw_rect(r, Color(0.17, 0.13, 0.07, 0.98) if acceso else Color(0.075, 0.08, 0.075, 0.97)); b.draw_rect(r, Stile.ORO if acceso else Color(0.42, 0.40, 0.33, 0.8), false, 2.0 if acceso else 1.0); b.draw_rect(Rect2(0, 0, 6, r.size.y), Stile.ORO)
	var colori: Array = [Stile.CHIARO] if x == "solo" else Giocatori.COLORI.slice(0, persone); var passo := 46.0 if colori.size() < 3 else 78.0 / (colori.size() - 1)
	for i in colori.size(): _figura(b, Vector2(66 + (i - (colori.size() - 1) * 0.5) * passo, 46), colori[i])
	if x in ["crea", "unisciti"]: for k in 3: b.draw_arc(Vector2(66, 22), 5.0 + k * 5, -PI * 0.8, -PI * 0.2, 12, Color(Stile.ORO, 0.9 - k * 0.22), 2.0, true)
	b.draw_string(Stile.TITOLI, Vector2(138, 42), voce[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 25, Stile.CHIARO); b.draw_string(Stile.PIANO, Vector2(138, 70), Lingua.t(voce[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Stile.GRIGIO)


static func _figura(b: CanvasItem, p: Vector2, c: Color) -> void:
	b.draw_circle(p + Vector2(0, -10), 9.0, c, true, -1, true); b.draw_rect(Rect2(p + Vector2(-11, -14), Vector2(22, 4)), c.darkened(0.25))   # elmetto con la falda
	b.draw_colored_polygon(PackedVector2Array([p + Vector2(-16, 26), p + Vector2(-14, 8), p + Vector2(-7, 2), p + Vector2(7, 2), p + Vector2(14, 8), p + Vector2(16, 26)]), c); b.draw_rect(Rect2(p + Vector2(-7, 9), Vector2(14, 10)), c.darkened(0.35))


func _input(ev: InputEvent) -> void:
	if visible and ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode == KEY_ESCAPE: _via(); get_viewport().set_input_as_handled()
