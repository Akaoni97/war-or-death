class_name FinestraNomi
extends ColorRect
## Prima di giocare in piu persone sullo stesso computer: ognuno scrive il proprio nome. I nomi restano salvati per la volta dopo.

signal pronti(nomi: Array[String])
signal annullata
const LUNGO := 12
static var file := "user://opzioni.cfg"
var campi: Array[LineEdit] = []
var quanti := 2
var _righe: Array[Label] = []           # una per campo: chi e
var _titolo: Label
var _sotto: Label
var errore := Label.new()
var inizia := Button.new()
var indietro := Button.new()


func _init() -> void:
	visible = false; color = Color(0.01, 0.015, 0.02, 0.9); theme = Stile.tema(); z_index = 10


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var centro := CenterContainer.new(); centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); add_child(centro)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 12); centro.add_child(v)
	_titolo = _riga(v, "IN DUE, STESSO COMPUTER", 44, Stile.CHIARO, true)
	_sotto = _riga(v, "", 18, Stile.GRIGIO)
	for i in Giocatori.MASSIMO:
		_righe.append(_riga(v, "GIOCATORE %d" % (i + 1), 20, Giocatori.COLORI[i], true))
		var c := LineEdit.new(); c.max_length = LUNGO; c.placeholder_text = "Scrivi il nome"; c.alignment = HORIZONTAL_ALIGNMENT_CENTER; c.custom_minimum_size = Vector2(420, 54); c.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		c.add_theme_font_size_override("font_size", 24); c.add_theme_stylebox_override("focus", Stile.scatola(Color(0.12, 0.14, 0.17, 0.6), Giocatori.COLORI[i])); v.add_child(c); campi.append(c)
	for i in campi.size(): campi[i].text_submitted.connect(func(_t: String) -> void: if i + 1 < quanti: campi[i + 1].grab_focus() else: _via())
	errore.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; errore.custom_minimum_size.y = 26; errore.add_theme_color_override("font_color", Stile.POCA); errore.add_theme_font_size_override("font_size", 17); v.add_child(errore)
	for b in [[inizia, "INIZIA", _via], [indietro, "INDIETRO", _indietro]]:
		b[0].text = b[1]; b[0].custom_minimum_size = Vector2(420, 50); b[0].size_flags_horizontal = Control.SIZE_SHRINK_CENTER; b[0].add_theme_font_size_override("font_size", 20); b[0].pressed.connect(b[2]); v.add_child(b[0])


func _riga(v: Node, t: String, corpo: int, c: Color, titolo := false) -> Label:
	var l := Label.new(); l.text = t; l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.add_theme_font_size_override("font_size", corpo); l.add_theme_color_override("font_color", c)
	if titolo: l.add_theme_font_override("font", Stile.TITOLI)
	v.add_child(l); return l


## persone: due, tre o quattro. a_squadre: DeathMatch, accanto a ognuno c'e la sua squadra.
func apri(persone := 2, a_squadre := false) -> void:
	quanti = persone; _titolo.text = {2: "IN DUE, STESSO COMPUTER", 3: "IN TRE, STESSO COMPUTER", 4: "IN QUATTRO, STESSO COMPUTER"}[persone]
	_sotto.text = ("Uno contro due: il primo ha una squadra intera, gli altri si dividono l'altra.\nChi si divide ha due operatori a testa, il quinto è del computer." if persone == 3 else "Due contro due: due operatori a testa, il quinto di ogni squadra è del computer.\nFra una squadra e l'altra ci si passa il mouse.") if a_squadre else "Stessa squadra: due operatori a testa, un turno intero per uno.\nIl nemico gioca quando avete mosso tutti."
	var c := ConfigFile.new(); c.load(file); errore.text = ""; var lati := Giocatori.lati_soliti(persone)
	for i in campi.size():
		campi[i].visible = i < persone; _righe[i].visible = i < persone; campi[i].text = str(c.get_value("coop", "nome%d" % (i + 1), "")).left(LUNGO)
		_righe[i].text = Lingua.t("GIOCATORE %d") % (i + 1) + ("   ·   " + Lingua.t(["SQUADRA BLU", "SQUADRA ROSSA"][lati[i]]) if a_squadre and i < persone else "")
	visible = true; campi[0].grab_focus(); campi[0].select_all()


func _indietro() -> void: visible = false; annullata.emit()


func _via() -> void:
	var n: Array[String] = []
	for i in quanti: n.append(campi[i].text.strip_edges())
	for i in quanti: if n[i] == "": errore.text = "Manca il nome del giocatore %d" % (i + 1); campi[i].grab_focus(); return
	for i in quanti: if n.any(func(x: String) -> bool: return x != n[i] and x.to_upper() == n[i].to_upper()) or n.count(n[i]) > 1: errore.text = "Servono due nomi diversi" if quanti == 2 else "Servono nomi tutti diversi"; campi[maxi(1, n.rfind(n[i]))].grab_focus(); return
	var f := ConfigFile.new(); f.load(file); for i in quanti: f.set_value("coop", "nome%d" % (i + 1), n[i])
	f.save(file)   # carica-modifica-salva: il file e di tutti
	visible = false; pronti.emit(n)


func _input(ev: InputEvent) -> void:
	if visible and ev is InputEventKey and ev.pressed and ev.keycode == KEY_ESCAPE: _indietro(); get_viewport().set_input_as_handled()
