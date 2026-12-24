class_name Sblocco
extends ColorRect
## La finestra al centro: una mossa nuova, il soldato e come si usa. Si apre a fine partita, dopo una vittoria.

signal chiuso
const VIOLA := Color(1, 0.78, 0.30)
var _coda: Array[Dictionary] = []
var _box := PanelContainer.new()


func _init() -> void:
	color = Color(0, 0, 0, 0.72); visible = false; z_index = 20; theme = Stile.tema(); mouse_filter = Control.MOUSE_FILTER_STOP


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var c := CenterContainer.new(); c.set_anchors_preset(Control.PRESET_FULL_RECT); add_child(c)
	var s := Stile.scatola(Color(0.035, 0.042, 0.052, 0.99), Stile.ORO); s.set_content_margin_all(26); _box.add_theme_stylebox_override("panel", s); c.add_child(_box)


func mostra(mosse: Array[Dictionary]) -> void:
	_coda = mosse.duplicate(); visibility_layer = 1   # a fine partita la scena nasconde il resto dell'interfaccia
	if not _coda.is_empty(): _apri(_coda.pop_front())


func _apri(m: Dictionary) -> void:
	for c in _box.get_children(): _box.remove_child(c); c.queue_free()
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 28); _box.add_child(h)
	var foto := Control.new(); foto.custom_minimum_size = Stile.BASE * 0.92; h.add_child(foto)
	foto.draw.connect(func() -> void:
		var r := Rect2(Vector2.ZERO, foto.size); var k := foto.size.x / Stile.BASE.x; Stile.bagliore(foto, r, Stile.ORO, 0.5)
		foto.draw_texture_rect(Stile.ritratto(m.ruolo, 0), Rect2(Vector2(7, 7) * k, Vector2(286, 410) * k), false); foto.draw_texture_rect(Stile.CORNICE, r, false))
	foto.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 12); v.custom_minimum_size.x = 470; v.alignment = BoxContainer.ALIGNMENT_CENTER; h.add_child(v)
	_riga(v, "HAI SBLOCCATO UNA NUOVA MOSSA", 17, Stile.ORO, true); _riga(v, m.nome, 50, Stile.CHIARO, true); _riga(v, m.frase, 18, Stile.GRIGIO)
	for t in m.come: _riga(v, t, 18, Stile.CHIARO)
	_riga(v, "In partita: tasto %s, oppure il pulsante in basso a destra." % m.tasto, 16, Stile.ORO)
	var b := Button.new(); b.text = "RICEVUTO"; b.custom_minimum_size = Vector2(220, 48); b.add_theme_font_size_override("font_size", 20); b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN; b.focus_mode = Control.FOCUS_NONE; b.pressed.connect(_avanti); v.add_child(b)
	visible = true; modulate.a = 0.0; create_tween().tween_property(self, "modulate:a", 1.0, 0.25)


func _riga(v: Control, t: String, corpo: int, c: Color, titolo := false) -> void:
	var l := Label.new(); l.text = t; l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.add_theme_font_size_override("font_size", corpo); l.add_theme_color_override("font_color", c); v.add_child(l)
	if titolo: l.add_theme_font_override("font", Stile.TITOLI)


func _avanti() -> void:
	if not _coda.is_empty(): _apri(_coda.pop_front()); return
	visible = false; chiuso.emit()


func _input(ev: InputEvent) -> void:
	if not visible or not ev is InputEventKey: return
	get_viewport().set_input_as_handled()
	if ev.pressed and not ev.echo and ev.keycode in [KEY_ESCAPE, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]: _avanti()
