class_name StoriaPacchetto
extends Control
## LA STORIA di un pacchetto zombie (Luca, 28/12/2026): poche righe prima di entrare in ogni mappa, con la strada fatta e quella che manca. I testi stanno in Campagna.BLOCCHI.
## Un clic, Invio o Spazio e si gioca. Finche e aperta i tasti non arrivano alla partita sotto.

const T := preload("res://interfaccia/hud/tema_hud.gd")
const MISURA := Vector2(1600, 900)
const OSSO := Color("efe6d0"); const ROSSO := Color("e2452c"); const ORO := Color("f0c44c")
const PASSO := 0.018                # secondi a lettera

var viaggio := {}
var tema: Dictionary = T.TEMI.zombie
var testo := Label.new()
var via := Button.new()
var _foto: Array[Texture2D] = []


func apri(v: Dictionary) -> void:
	viaggio = v; var tappe: Array = Campagna.blocco(v.blocco).tappe; _foto.clear()
	for t: Dictionary in tappe: var f := "res://interfaccia/anteprime/notte_%s.jpg" % {"casa": "campagna"}.get(t.mappa, t.mappa); _foto.append(load(f) if ResourceLoader.exists(f) else null)
	if testo.get_parent() == null:
		add_child(testo); testo.add_theme_font_override("font", T.TESTO); testo.add_theme_font_size_override("font_size", 30); testo.add_theme_color_override("font_color", OSSO); testo.add_theme_constant_override("line_spacing", 8)
		testo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; testo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; testo.mouse_filter = Control.MOUSE_FILTER_IGNORE; testo.size = Vector2(1060, 230)
		for s in ["normal", "hover", "pressed", "disabled", "focus"]: via.add_theme_stylebox_override(s, StyleBoxEmpty.new())
		via.flat = true; via.size = Vector2(420, 74); via.pressed.connect(_chiudi); via.draw.connect(_disegna_via); via.mouse_entered.connect(via.queue_redraw); via.mouse_exited.connect(via.queue_redraw); add_child(via); resized.connect(_disponi)
	mouse_filter = Control.MOUSE_FILTER_STOP; texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS; set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	testo.text = Campagna.tappa(v).storia; visible = true; _disponi(); testo.visible_ratio = 0.0; create_tween().tween_property(testo, "visible_ratio", 1.0, testo.text.length() * PASSO)


func _origine() -> Vector2: return ((size - MISURA) / 2).max(Vector2.ZERO)
func _disponi() -> void: testo.position = _origine() + Vector2(270, 510); via.position = _origine() + Vector2(590, 772); queue_redraw()


func _chiudi() -> void:
	visible = false; var a := get_node_or_null("/root/AudioGioco"); if a != null: a.ui_click()


func _input(e: InputEvent) -> void:
	if not is_visible_in_tree() or not e is InputEventKey: return
	get_viewport().set_input_as_handled()
	if e.pressed and not e.echo and e.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_ESCAPE]: _chiudi()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.016, 0.019, 0.018, 0.97)); draw_set_transform(_origine())
	var b := Campagna.blocco(viaggio.blocco); var qui: int = viaggio.tappa; var n: int = b.tappe.size(); var largo := 420.0; var x0 := (MISURA.x - n * largo - (n - 1) * 40.0) / 2
	T.centro(self, tema.titoli, b.nome, Vector2(800, 92), 58, OSSO); T.centro(self, T.MANO, Lingua.t("mappa %d di %d") % [qui + 1, n], Vector2(800, 136), 32, ROSSO)
	for i in n:
		var r := Rect2(x0 + i * (largo + 40), 170, largo, 234); var adesso := i == qui
		if i > 0: draw_line(Vector2(r.position.x - 34, 287), Vector2(r.position.x - 6, 287), ORO if i <= qui else Color(OSSO, 0.25), 4.0)
		if _foto[i] != null: draw_texture_rect(_foto[i], r, false, Color.WHITE if adesso else (Color(0.42, 0.42, 0.42) if i < qui else Color(0.16, 0.16, 0.17)))
		draw_rect(r, ORO if adesso else Color(OSSO, 0.2), false, 4.0 if adesso else 2.0)
		var nome: String = b.tappe[i].nome if i <= qui else "???"; T.centro(self, tema.nomi, nome, Vector2(r.get_center().x, 442), T.adatta(tema.nomi, nome, 28, largo, 16), OSSO if adesso else Color(OSSO, 0.5))
		if i < qui: T.centro(self, T.MANO, "alle spalle", Vector2(r.get_center().x, 296), 34, ORO)


func _disegna_via() -> void:
	T.pezzo(via, "zombie_fine", Rect2(Vector2.ZERO, via.size), Color(1.15, 1.15, 1.15) if via.is_hovered() else Color.WHITE); T.centro(via, tema.titoli, "SI ENTRA", Vector2(210, 52), 38, OSSO, 4)
