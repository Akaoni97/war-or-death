class_name FinestraNomi
extends ColorRect
## Prima della cooperativa: ognuno scrive il proprio nome. I nomi restano salvati per la volta dopo.

signal pronti(nomi: Array[String])
signal annullata
const LUNGO := 12
static var file := "user://opzioni.cfg"
var campi: Array[LineEdit] = []
var errore := Label.new()
var inizia := Button.new()
var indietro := Button.new()


func _init() -> void:
	visible = false; color = Color(0.01, 0.015, 0.02, 0.9); theme = Stile.tema(); z_index = 10


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var centro := CenterContainer.new(); centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); add_child(centro)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 12); centro.add_child(v)
	_riga(v, "IN DUE, STESSO COMPUTER", 44, Stile.CHIARO, true)
	_riga(v, "Same squad: two operators each, one full turn each.\nThe enemy plays once everyone has moved." if Lingua.inglese() else "Stessa squadra: due operatori a testa, un turno intero per uno.\nIl nemico gioca quando avete mosso tutti.", 18, Stile.GRIGIO)
	for i in 2:
		_riga(v, "GIOCATORE %d" % (i + 1), 20, preload("res://partita/partita_coop.gd").COLORI[i], true)
		var c := LineEdit.new(); c.max_length = LUNGO; c.placeholder_text = "Scrivi il nome"; c.alignment = HORIZONTAL_ALIGNMENT_CENTER; c.custom_minimum_size = Vector2(420, 54); c.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		c.add_theme_font_size_override("font_size", 24); c.add_theme_stylebox_override("focus", Stile.scatola(Color(0.12, 0.14, 0.17, 0.6), preload("res://partita/partita_coop.gd").COLORI[i])); v.add_child(c); campi.append(c)
	campi[0].text_submitted.connect(func(_t: String) -> void: campi[1].grab_focus()); campi[1].text_submitted.connect(func(_t: String) -> void: _via())
	errore.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; errore.custom_minimum_size.y = 26; errore.add_theme_color_override("font_color", Stile.POCA); errore.add_theme_font_size_override("font_size", 17); v.add_child(errore)
	for b in [[inizia, "INIZIA", _via], [indietro, "INDIETRO", _indietro]]:
		b[0].text = b[1]; b[0].custom_minimum_size = Vector2(420, 50); b[0].size_flags_horizontal = Control.SIZE_SHRINK_CENTER; b[0].add_theme_font_size_override("font_size", 20); b[0].pressed.connect(b[2]); v.add_child(b[0])


func _riga(v: Node, t: String, corpo: int, c: Color, titolo := false) -> void:
	var l := Label.new(); l.text = t; l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.add_theme_font_size_override("font_size", corpo); l.add_theme_color_override("font_color", c)
	if titolo: l.add_theme_font_override("font", Stile.TITOLI)
	v.add_child(l)


func apri() -> void:
	var c := ConfigFile.new(); c.load(file); errore.text = ""
	for i in 2: campi[i].text = str(c.get_value("coop", "nome%d" % (i + 1), "")).left(LUNGO)
	visible = true; campi[0].grab_focus(); campi[0].select_all()


func _indietro() -> void: visible = false; annullata.emit()


func _via() -> void:
	var n: Array[String] = []
	for c in campi: n.append(c.text.strip_edges())
	for i in 2: if n[i] == "": errore.text = "Manca il nome del giocatore %d" % (i + 1); campi[i].grab_focus(); return
	if n[0].to_upper() == n[1].to_upper(): errore.text = "Servono due nomi diversi"; campi[1].grab_focus(); return
	var f := ConfigFile.new(); f.load(file); f.set_value("coop", "nome1", n[0]); f.set_value("coop", "nome2", n[1]); f.save(file)   # carica-modifica-salva: il file e di tutti
	visible = false; pronti.emit(n)


func _input(ev: InputEvent) -> void:
	if visible and ev is InputEventKey and ev.pressed and ev.keycode == KEY_ESCAPE: _indietro(); get_viewport().set_input_as_handled()
