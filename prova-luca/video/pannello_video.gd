class_name PannelloVideo
extends ColorRect
## Impostazioni > Modalita video: formato, qualita e via. Il gioco si riapre pronto a registrare.

const ACCESO := Color(1.0, 0.77, 0.32)
const DICE := ["1080x1920, senza scritte.\nPer Instagram e TikTok.", "1920x1080, senza scritte.\nPer YouTube.", "Tutto quello che vedi, anche\nscritte e carte delle casse."]

var formati: Array[Button] = []
var qualita: Array[Button] = []
var via := Button.new()
var cartella := Button.new()
var fine := Button.new()
var avviso := Label.new()
var formato := 0
var alta := true
var torna := Callable()


func _ready() -> void:
	color = Color(0.03, 0.04, 0.055); set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); visible = false
	var centro := CenterContainer.new(); add_child(centro); centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var col := VBoxContainer.new(); col.custom_minimum_size.x = 1060; col.add_theme_constant_override("separation", 16); centro.add_child(col)
	_testo(col, "MODALITÀ VIDEO", 40); _testo(col, "Il gioco registra da solo a 60 fotogrammi al secondo, con il suono. Mentre registra può andare al rallentatore: nel video la velocità è giusta.", 18).modulate.a = 0.75
	var r := _riga(col); for i in 3: _tasto(r, formati, ModoVideo.NOMI[i], DICE[i], func() -> void: formato = i; mostra())
	r = _riga(col); _tasto(r, qualita, "Qualità massima", "Immagine più nitida.\nIl gioco rallenta di più.", func() -> void: alta = true; mostra()); _tasto(r, qualita, "Ripresa più veloce", "Un po' meno nitida.\nSi gioca più comodi.", func() -> void: alta = false; mostra())
	_testo(col, "F8  comincia e finisce una ripresa\nF6  muovi tu la camera     F7  la camera segue l'azione\nQuando chiudi il gioco i video vengono montati e li trovi in Video > WAR OR DEATH", 19)
	_testo(col, "Mentre registri non si sente niente: il suono c'è nel video. Solo partite in locale. Tieni liberi almeno 10 GB.", 16).modulate.a = 0.75
	avviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; avviso.add_theme_font_size_override("font_size", 17); avviso.add_theme_color_override("font_color", Color(1, 0.45, 0.35)); avviso.visible = false; col.add_child(avviso)
	r = _riga(col); via.text = "Riapri il gioco e registra"; via.pressed.connect(func() -> void: if not ModoVideo.comincia(formato, alta, get_tree()): avviso.text = "Non riesco a riaprire il gioco."; avviso.visible = true)
	cartella.text = "Apri la cartella dei video"; cartella.pressed.connect(func() -> void: DirAccess.make_dir_recursive_absolute(ModoVideo.uscita()); OS.shell_open(ModoVideo.uscita())); fine.text = "Indietro"; fine.pressed.connect(chiudi)
	for b: Button in [via, cartella, fine]: b.custom_minimum_size.y = 54; b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; b.add_theme_font_size_override("font_size", 19); r.add_child(b)
	via.add_theme_color_override("font_color", ACCESO)


func apri() -> void: visible = true; mostra(); via.disabled = ModoVideo.attivo(); (fine if via.disabled else via).grab_focus()
func chiudi() -> void: visible = false; if torna.is_valid(): torna.call()
func mostra() -> void:
	for i in 3: formati[i].set_pressed_no_signal(i == formato)
	for i in 2: qualita[i].set_pressed_no_signal((i == 0) == alta)


func _input(ev: InputEvent) -> void: if is_visible_in_tree() and ev is InputEventKey and ev.pressed and ev.keycode == KEY_ESCAPE: get_viewport().set_input_as_handled(); chiudi()
func _riga(col: Control) -> HBoxContainer: var r := HBoxContainer.new(); r.add_theme_constant_override("separation", 15); col.add_child(r); return r
func _testo(col: Control, t: String, corpo: int) -> Label: var l := Label.new(); l.text = t; l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.add_theme_font_size_override("font_size", corpo); col.add_child(l); return l


func _tasto(r: Control, lista: Array[Button], nome: String, dice: String, f: Callable) -> void:
	var b := Button.new(); b.toggle_mode = true; b.custom_minimum_size.y = 128; b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; b.pressed.connect(f); r.add_child(b); lista.append(b)
	for s in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
		var q := StyleBoxFlat.new(); q.bg_color = Color(1, 1, 1, 0.12 if s == "hover" else 0.06) if s != "focus" else Color.TRANSPARENT; q.set_corner_radius_all(4); q.set_border_width_all(3 if "pressed" in s else 1); q.border_color = ACCESO if "pressed" in s else Color(1, 1, 1, 0.5 if s == "focus" else 0.16); b.add_theme_stylebox_override(s, q)
	var c := VBoxContainer.new(); c.mouse_filter = Control.MOUSE_FILTER_IGNORE; c.alignment = BoxContainer.ALIGNMENT_CENTER; b.add_child(c); c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_testo(c, nome, 23); _testo(c, dice, 16).modulate.a = 0.75
	for l: Label in c.get_children(): l.mouse_filter = Control.MOUSE_FILTER_IGNORE
