class_name SelezioneMappa
extends ColorRect
## Selezione mappa prima della partita (Nicholas, 23/12/2026): DeathMatch e
## Cooperativa Locale aprono questa schermata sul tavolo di guerra, una carta
## grande per mappa con anteprima vera, nome, grandezza e descrizione tattica.
## Click (o frecce + Invio) su una carta la sceglie, poi viene la squadra (selezione_squadra.gd);
## CASUALE ne sceglie una. L'ultima scelta resta salvata
## (Mappa.imposta_scelta, lo stesso posto del cambio mappa in pausa ESC)
## e alla riapertura e evidenziata col fuoco gia sopra.

signal scelta(id: String)
signal indietro

const AMBRA := Color(1.0, 0.62, 0.25)
const KHAKI := Color(0.87, 0.80, 0.62)
const CHIARO := Color(0.93, 0.91, 0.84)
const ACCIAIO := Color(0.075, 0.08, 0.085, 0.98)
const MAPPE := [
	{"id": "magazzino", "nome": "MAGAZZINO", "misura": "24 x 18 caselle  ·  la prima mappa",
		"desc": "Deposito e uffici: corridoi stretti, scaffali e coperture ovunque. Il contatto arriva subito.",
		"tattica": "RITMO ALTO  ·  ANGOLI CIECHI  ·  CASSE VICINE"},
	{"id": "supermercato", "nome": "SUPERMERCATO", "misura": "24 x 18 caselle  ·  grande come il Magazzino",
		"desc": "Corsie al posto dei muri: tolgono la vista e non si sfondano. Si entra dai due lati, ci si trova al centro.",
		"tattica": "RITMO ALTO  ·  CORSIE  ·  SCONTRO AL CENTRO"},
	{"id": "uffici", "nome": "UFFICI", "misura": "24 x 16 caselle  ·  pianta in prova",
		"desc": "Stanze e corridoi attorno ad atrio e open space. Per ora solo muri e ripari: la grafica arriva dopo.",
		"tattica": "IN PROVA  ·  STANZE PICCOLE  ·  TRE STRADE", "prova": true},
	{"id": "citta", "nome": "CITTA DISTRUTTA", "misura": "48 x 36 caselle  ·  un quartiere intero",
		"desc": "Palazzine, parco centrale e strade diagonali. Avanzare allo scoperto, qui, costa caro.",
		"tattica": "LINEE LUNGHE  ·  FIANCHI APERTI  ·  PARTENZE LONTANE"},
	{"id": "tavola", "nome": "CITTADINA", "misura": "60 x 60 caselle  ·  150 x 150 m, tavola tecnica",
		"desc": "Viale, piazza con la chiesa in rovina, botteghe e case esplorabili. La battaglia piu grande.",
		"tattica": "CHECKPOINT  ·  12 CASSE  ·  CASE DA SGOMBERARE"},
]

var carte: Array[Button] = []
var distintivi: Array[Label] = []
var btn_casuale := Button.new()
var btn_indietro := Button.new()
var _modo := Label.new()
var _ultima := "magazzino"


func _ag() -> Node: return get_node_or_null("/root/AudioGioco")


func _init() -> void:
	visible = false
	color = Color(0.012, 0.012, 0.01, 0.82) ## il Magazzino 3D vivo resta visibile dietro
	z_index = 20


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var margine := MarginContainer.new()
	margine.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for lato in ["left", "right"]: margine.add_theme_constant_override("margin_" + lato, 44)
	for lato in ["top", "bottom"]: margine.add_theme_constant_override("margin_" + lato, 26)
	add_child(margine)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	margine.add_child(v)
	var titolo := _testo(v, "SCEGLI LA MAPPA", 46, AMBRA, true)
	titolo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_modo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_modo.add_theme_font_override("font", Stile.TITOLI)
	_modo.add_theme_font_size_override("font_size", 20)
	_modo.add_theme_color_override("font_color", KHAKI)
	v.add_child(_modo)
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 20)
	fila.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(fila)
	for i in MAPPE.size():
		fila.add_child(_carta(i))
	var piede := HBoxContainer.new()
	piede.add_theme_constant_override("separation", 20)
	piede.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(piede)
	_bottone(btn_casuale, "CASUALE  ·  una mappa a sorpresa", piede, _casuale, true)
	btn_casuale.custom_minimum_size = Vector2(560, 62)
	_bottone(btn_indietro, "INDIETRO", piede, _indietro, false)
	btn_indietro.custom_minimum_size = Vector2(240, 62)
	var aiuto := _testo(v, "Click su una carta, poi avversario e squadra  ·  Frecce + Invio da tastiera  ·  Esc indietro", 15, Color(KHAKI, 0.8))
	aiuto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for i in carte.size():
		carte[i].focus_neighbor_left = carte[i].get_path_to(carte[maxi(i - 1, 0)])
		carte[i].focus_neighbor_right = carte[i].get_path_to(carte[mini(i + 1, carte.size() - 1)])
		carte[i].focus_neighbor_bottom = carte[i].get_path_to(btn_casuale)
		carte[i].focus_neighbor_top = carte[i].get_path_to(carte[i])
	btn_casuale.focus_neighbor_top = btn_casuale.get_path_to(carte[1])
	btn_indietro.focus_neighbor_top = btn_indietro.get_path_to(carte[-1])
	btn_casuale.focus_neighbor_right = btn_casuale.get_path_to(btn_indietro)
	btn_indietro.focus_neighbor_left = btn_indietro.get_path_to(btn_casuale)


func _stile(bg: Color, bordo: Color, spessore: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = bordo
	s.set_border_width_all(spessore)
	s.set_corner_radius_all(5)
	s.set_content_margin_all(0)
	s.shadow_color = Color(0, 0, 0, 0.55)
	s.shadow_size = 6
	s.shadow_offset = Vector2(0, 3)
	return s


func _testo(parent: Node, t: String, corpo: int, col: Color, titolo := false) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", corpo)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("shadow_offset_x", 2)
	l.add_theme_constant_override("shadow_offset_y", 2)
	if titolo: l.add_theme_font_override("font", Stile.TITOLI)
	parent.add_child(l)
	return l


func _bottone(b: Button, t: String, parent: Node, f: Callable, forte: bool) -> void:
	b.text = t
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_override("font", Stile.TITOLI)
	b.add_theme_font_size_override("font_size", 24 if forte else 20)
	b.add_theme_color_override("font_color", Color(0.10, 0.06, 0.02) if forte else KHAKI)
	b.add_theme_color_override("font_hover_color", Color(0.10, 0.06, 0.02) if forte else Color(1, 0.86, 0.5))
	b.add_theme_color_override("font_focus_color", Color(0.10, 0.06, 0.02) if forte else Color(1, 0.86, 0.5))
	var riposo := _stile(AMBRA if forte else ACCIAIO, Color(1.0, 0.80, 0.45) if forte else Color(0.45, 0.40, 0.30), 2)
	riposo.set_content_margin_all(12)
	var sopra := _stile(Color(1.0, 0.72, 0.34) if forte else Color(0.16, 0.10, 0.04, 0.98), AMBRA, 3)
	sopra.set_content_margin_all(12)
	b.add_theme_stylebox_override("normal", riposo)
	b.add_theme_stylebox_override("hover", sopra)
	b.add_theme_stylebox_override("focus", sopra)
	b.add_theme_stylebox_override("pressed", sopra)
	b.mouse_entered.connect(func() -> void: if _ag(): _ag().ui_hover(); b.grab_focus())
	b.pressed.connect(func() -> void: if _ag(): _ag().ui_click(); f.call())
	parent.add_child(b)


func _carta(i: int) -> Button:
	var d: Dictionary = MAPPE[i]
	var b := Button.new()
	b.text = d.nome
	b.tooltip_text = d.nome + " — " + d.misura
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.custom_minimum_size = Vector2(270, 420)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.size_flags_vertical = Control.SIZE_EXPAND_FILL
	b.clip_contents = true
	for c in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color"]:
		b.add_theme_color_override(c, Color(0, 0, 0, 0))
	b.add_theme_stylebox_override("hover", _stile(Color(0.13, 0.10, 0.055, 0.99), AMBRA, 3))
	b.add_theme_stylebox_override("focus", _stile(Color(0.13, 0.10, 0.055, 0.99), AMBRA, 3))
	b.add_theme_stylebox_override("pressed", _stile(Color(0.20, 0.13, 0.05, 0.99), AMBRA, 3))
	var dentro := MarginContainer.new()
	dentro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for lato in ["left", "right", "top", "bottom"]:
		dentro.add_theme_constant_override("margin_" + lato, 14)
	b.add_child(dentro)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	dentro.add_child(v)
	var foto := TextureRect.new()
	foto.texture = AnteprimeMappa.texture(d.id)
	foto.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	foto.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	foto.custom_minimum_size = Vector2(0, 210)
	foto.size_flags_vertical = Control.SIZE_EXPAND_FILL
	foto.clip_contents = true
	v.add_child(foto)
	var nome := _testo(v, d.nome, 25, CHIARO, true)   # 25: con cinque carte CITTA DISTRUTTA ci sta intero
	nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var misura := _testo(v, d.misura, 16, AMBRA)
	misura.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	misura.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	misura.custom_minimum_size.y = 48
	var desc := _testo(v, d.desc, 16, CHIARO)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.custom_minimum_size.y = 116
	var tattica := _testo(v, d.tattica, 14, KHAKI)
	tattica.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tattica.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tattica.custom_minimum_size.y = 42
	var badge := _testo(v, "ULTIMA SCELTA", 17, Color(0.10, 0.06, 0.02), true)
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	badge.custom_minimum_size.y = 36
	badge.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	var pillola := _stile(AMBRA, Color(1.0, 0.80, 0.45), 1)
	pillola.set_content_margin_all(4)
	badge.add_theme_stylebox_override("normal", pillola)
	badge.visible = false
	distintivi.append(badge)
	_senza_mouse(dentro)
	b.mouse_entered.connect(func() -> void: if _ag(): _ag().ui_hover(); b.grab_focus())
	b.focus_entered.connect(func() -> void:
		if _ag(): _ag().ui_hover()
		b.pivot_offset = b.size / 2.0
		create_tween().tween_property(b, "scale", Vector2(1.03, 1.03), 0.18))
	b.focus_exited.connect(func() -> void:
		create_tween().tween_property(b, "scale", Vector2.ONE, 0.18))
	b.pressed.connect(func() -> void: _scegli(d.id))
	carte.append(b)
	return b


func _senza_mouse(n: Node) -> void:
	if n is Control: (n as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	for c in n.get_children(): _senza_mouse(c)


## Apre la selezione per la modalita scelta; l'ultima mappa giocata e
## evidenziata e ha gia il fuoco, cosi Invio riparte da li.
func apri(modo: String) -> void:
	_modo.text = modo
	_ultima = Mappa.scelta()
	var indice := 0
	for i in MAPPE.size():
		var ultima: bool = MAPPE[i].id == _ultima
		if ultima: indice = i
		distintivi[i].visible = ultima
		carte[i].add_theme_stylebox_override("normal",
			_stile(Color(0.11, 0.09, 0.05, 0.99), KHAKI, 3) if ultima else _stile(ACCIAIO, Color(0.42, 0.38, 0.29), 2))
	visible = true
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.22)
	carte[indice].grab_focus()


func _scegli(id: String) -> void:
	if _ag(): _ag().ui_click()
	Mappa.imposta_scelta(id)
	visible = false
	scelta.emit(id)


func _casuale() -> void:
	_scegli(MAPPE.filter(func(m: Dictionary) -> bool: return not m.has("prova")).pick_random().id)   # le piante in prova si scelgono apposta


func _indietro() -> void:
	visible = false
	indietro.emit()


func _input(ev: InputEvent) -> void:
	if visible and ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode == KEY_ESCAPE:
		_indietro()
		get_viewport().set_input_as_handled()
