class_name SceltaGiocatori
extends ColorRect
## IN QUANTI SIETE? (Nicholas, 26/12/2026): ogni modalita contro il computer si gioca da soli, in due sullo stesso PC o in due online.

signal scelta(come: String)    # "solo", "locale", "crea", "unisciti"
signal indietro

const VOCI := [["solo", "DA SOLO", "Tutta la squadra è tua"], ["locale", "IN DUE, STESSO COMPUTER", "Un mouse in due: due operatori a testa, il quinto al computer"],
	["crea", "IN DUE ONLINE  ·  CREA STANZA", "Scegli tu la squadra e chi comanda chi, poi mandi il codice"], ["unisciti", "IN DUE ONLINE  ·  UNISCITI", "Hai già il codice del compagno"]]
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
	for x in VOCI:
		var b := Button.new(); b.custom_minimum_size = Vector2(760, 92); b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		for k in ["normal", "hover", "pressed", "focus", "hover_pressed"]: b.add_theme_stylebox_override(k, StyleBoxEmpty.new())
		b.draw.connect(_disegna.bind(b, x)); b.pressed.connect(_prendi.bind(x[0])); for s: Signal in [b.mouse_entered, b.mouse_exited, b.focus_entered, b.focus_exited]: s.connect(b.queue_redraw)
		b.mouse_entered.connect(func() -> void: if _ag(): _ag().ui_hover())
		v.add_child(b); tasti[x[0]] = b
	btn_indietro.text = "INDIETRO"; btn_indietro.custom_minimum_size = Vector2(260, 52); btn_indietro.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; btn_indietro.add_theme_font_override("font", Stile.TITOLI); btn_indietro.add_theme_font_size_override("font_size", 20); btn_indietro.pressed.connect(_via); v.add_child(btn_indietro)


func apri(titolo: String) -> void: _titolo.text = titolo; visible = true; tasti.solo.grab_focus()


func _prendi(come: String) -> void:
	if _ag(): _ag().ui_click()
	visible = false; scelta.emit(come)
func _via() -> void:
	if _ag(): _ag().ui_click()
	visible = false; indietro.emit()


## Le figure a sinistra dicono quanti si e, senza leggere.
func _disegna(b: Button, x: Array) -> void:
	var r := Rect2(Vector2.ZERO, b.size); var acceso := b.is_hovered() or b.has_focus()
	b.draw_rect(r, Color(0.17, 0.13, 0.07, 0.98) if acceso else Color(0.075, 0.08, 0.075, 0.97)); b.draw_rect(r, Stile.ORO if acceso else Color(0.42, 0.40, 0.33, 0.8), false, 2.0 if acceso else 1.0); b.draw_rect(Rect2(0, 0, 6, r.size.y), Stile.ORO)
	var colori: Array = [Stile.CHIARO] if x[0] == "solo" else preload("res://partita/partita_coppia.gd").COLORI
	for i in colori.size(): _figura(b, Vector2(66 + (i - (colori.size() - 1) * 0.5) * 46, 46), colori[i])
	if x[0] in ["crea", "unisciti"]: for k in 3: b.draw_arc(Vector2(66, 22), 5.0 + k * 5, -PI * 0.8, -PI * 0.2, 12, Color(Stile.ORO, 0.9 - k * 0.22), 2.0, true)
	b.draw_string(Stile.TITOLI, Vector2(138, 42), Lingua.t(x[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 25, Stile.CHIARO); b.draw_string(Stile.PIANO, Vector2(138, 70), Lingua.t(x[2]), HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Stile.GRIGIO)


static func _figura(b: CanvasItem, p: Vector2, c: Color) -> void:
	b.draw_circle(p + Vector2(0, -10), 9.0, c, true, -1, true); b.draw_rect(Rect2(p + Vector2(-11, -14), Vector2(22, 4)), c.darkened(0.25))   # elmetto con la falda
	b.draw_colored_polygon(PackedVector2Array([p + Vector2(-16, 26), p + Vector2(-14, 8), p + Vector2(-7, 2), p + Vector2(7, 2), p + Vector2(14, 8), p + Vector2(16, 26)]), c); b.draw_rect(Rect2(p + Vector2(-7, 9), Vector2(14, 10)), c.darkened(0.35))


func _input(ev: InputEvent) -> void:
	if visible and ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode == KEY_ESCAPE: _via(); get_viewport().set_input_as_handled()
