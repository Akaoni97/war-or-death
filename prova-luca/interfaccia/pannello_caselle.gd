class_name PannelloCaselle
extends ColorRect
## Come si vedono le caselle di movimento: sei stili con l'anteprima, sei colori, tre forze. Si apre da Impostazioni, che tiene e salva le scelte.

const ACCESO := Color(1.0, 0.77, 0.32)
const SPENTO := Color(1, 1, 1, 0.16)

var imp: Impostazioni
var stili: Array[Button] = []
var colori: Array[Button] = []
var forze: Array[Button] = []
var fine := Button.new()
var base := Button.new()
var _mat: Array[ShaderMaterial] = []


func _init(impostazioni: Impostazioni) -> void: imp = impostazioni


func _ready() -> void:
	color = Color(0.03, 0.04, 0.055); set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); visible = false; _costruisci()


func apri() -> void: visible = true; mostra(); stili[imp.valori.caselle].grab_focus()
func chiudi() -> void: visible = false; imp._voci.caselle.grab_focus()


func _input(ev: InputEvent) -> void:
	if is_visible_in_tree() and ev is InputEventKey and ev.pressed and ev.keycode == KEY_ESCAPE: get_viewport().set_input_as_handled(); chiudi()


func mostra() -> void:
	for i in stili.size(): stili[i].set_pressed_no_signal(i == imp.valori.caselle); Caselle.dipingi(_mat[i], i, imp.valori.caselle_colore, imp.valori.caselle_forza); stili[i].queue_redraw()
	for i in colori.size(): colori[i].set_pressed_no_signal(i == imp.valori.caselle_colore); colori[i].queue_redraw()
	for i in forze.size(): forze[i].set_pressed_no_signal(i == imp.valori.caselle_forza)
	base.disabled = imp.valori.caselle == 0 and imp.valori.caselle_colore == 0 and imp.valori.caselle_forza == 1


func _costruisci() -> void:
	var centro := CenterContainer.new(); add_child(centro); centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var col := VBoxContainer.new(); col.custom_minimum_size.x = 1020; col.add_theme_constant_override("separation", 14); centro.add_child(col)
	_testo(col, "CASELLE DI MOVIMENTO", 38); _testo(col, "Dove può andare il soldato scelto. Vale solo su questo computer.", 17).modulate.a = 0.7
	var griglia := GridContainer.new(); griglia.columns = 3; griglia.add_theme_constant_override("h_separation", 15); griglia.add_theme_constant_override("v_separation", 12); col.add_child(griglia)
	var celle := _celle()
	for i in Caselle.STILI.size():
		var b := _tasto(griglia, stili, "", func() -> void: imp.cambia("caselle", i)); b.custom_minimum_size = Vector2(330, 206); b.tooltip_text = ""
		var m := ShaderMaterial.new(); m.shader = load("res://interfaccia/anteprima_caselle.gdshader"); m.set_shader_parameter("cells", celle); m.set_shader_parameter("casella_qui", Vector2(3, 2)); _mat.append(m)
		var q := ColorRect.new(); q.material = m; q.position = Vector2(5, 5); q.size = Vector2(320, 160); q.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.add_child(q)
		var l := Label.new(); l.text = Caselle.STILI[i]; l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; l.position = Vector2(0, 166); l.size = Vector2(330, 38); l.add_theme_font_size_override("font_size", 20); b.add_child(l)
		_cornice(b)
	var r := _riga(col, "Colore")
	for i in Caselle.COLORI.size():
		var b := _tasto(r, colori, Caselle.COLORI[i][0], func() -> void: imp.cambia("caselle_colore", i)); b.custom_minimum_size.y = 58; b.alignment = HORIZONTAL_ALIGNMENT_CENTER
		var t: Color = Caselle.COLORI[i][1]; b.draw.connect(func() -> void: b.draw_rect(Rect2(8, 7, b.size.x - 16, 12), t.linear_to_srgb()))
		for s in ["normal", "hover", "pressed", "hover_pressed"]:
			var f := StyleBoxFlat.new(); f.bg_color = Color(1, 1, 1, 0.12 if s == "hover" else 0.06); f.set_corner_radius_all(4); f.content_margin_top = 22; b.add_theme_stylebox_override(s, f)
		_cornice(b)
	r = _riga(col, "Forza")
	for i in Caselle.FORZE.size(): _tasto(r, forze, Caselle.FORZE[i][0], func() -> void: imp.cambia("caselle_forza", i)).custom_minimum_size.y = 40; _cornice(forze[i])
	var sotto := HBoxContainer.new(); sotto.add_theme_constant_override("separation", 15); col.add_child(sotto)
	base.text = "Rimetti la Base"; base.pressed.connect(func() -> void: imp.valori.caselle = 0; imp.valori.caselle_colore = 0; imp.cambia("caselle_forza", 1))
	fine.text = "Indietro"; fine.pressed.connect(chiudi)
	for b: Button in [base, fine]: b.custom_minimum_size.y = 50; b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; b.add_theme_font_size_override("font_size", 18); sotto.add_child(b)


## Un pezzo di mappa finto: la zona attorno al soldato, con un muro che la taglia.
func _celle() -> ImageTexture:
	var img := Image.create(8, 6, false, Image.FORMAT_RGBA8); img.fill(Color8(0, 0, 0, 255))
	for c: Vector2i in [Vector2i(2, 1), Vector2i(3, 1), Vector2i(4, 1), Vector2i(1, 2), Vector2i(2, 2), Vector2i(4, 2), Vector2i(5, 2), Vector2i(2, 3), Vector2i(3, 3), Vector2i(4, 3), Vector2i(5, 3), Vector2i(3, 4), Vector2i(4, 4)]: img.set_pixel(c.x, c.y, Color8(0, 1, 0, 255))
	return ImageTexture.create_from_image(img)


func _testo(col: Control, t: String, corpo: int) -> Label: var l := Label.new(); l.text = t; l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.add_theme_font_size_override("font_size", corpo); col.add_child(l); return l


func _riga(col: Control, t: String) -> HBoxContainer:
	var r := HBoxContainer.new(); r.add_theme_constant_override("separation", 10); col.add_child(r)
	var l := Label.new(); l.text = t; l.custom_minimum_size.x = 90; l.add_theme_font_size_override("font_size", 18); r.add_child(l); return r


func _tasto(su: Control, lista: Array[Button], t: String, fai: Callable) -> Button:
	var b := Button.new(); b.text = t; b.toggle_mode = true; b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; b.add_theme_font_size_override("font_size", 17); b.pressed.connect(fai); su.add_child(b); lista.append(b); return b


## Quello scelto ha il bordo d'ottone: si capisce anche da chi non distingue i colori.
func _cornice(b: Button) -> void:
	b.draw.connect(func() -> void: b.draw_rect(Rect2(Vector2.ONE, b.size - Vector2(2, 2)), ACCESO if b.button_pressed or b.has_focus() and not b.button_pressed and b.is_hovered() else SPENTO, false, 3.0 if b.button_pressed else 1.0))
