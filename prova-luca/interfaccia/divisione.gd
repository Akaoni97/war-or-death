class_name Divisione
extends ColorRect
## CHI COMANDA CHI (Nicholas e Luca, 26/12/2026): in due, due operatori a testa e il quinto al computer. In quattro (Incursione) due e due.
## Sotto ogni operatore i tasti di chi lo puo avere. Dandolo a uno, a chi lo aveva torna quello che l'altro teneva da piu tempo: i conti tornano sempre.
## Online la fa chi ospita.

signal pronta(divisi: Array)
signal indietro

const CARTA := Vector2(170, 240)
const Coppia := preload("res://partita/partita_coppia.gd")
var nomi: Array[String] = ["Giocatore 1", "Giocatore 2"]
var divisi: Array = []         # posto -> 0, 1 o 2 (computer)
var _squadra: Array = []
var _quando: Array = []        # quando ogni posto ha cambiato padrone
var _orologio := 0
var colonne: Array[VBoxContainer] = []
var carte: Array[Control] = []
var tasti: Array = []          # posto -> i suoi tasti
var inizia := Button.new()
var btn_indietro := Button.new()
var _sotto := Label.new()


func _ag() -> Node: return get_node_or_null("/root/AudioGioco")


func _init() -> void:
	visible = false; color = Color(0.012, 0.012, 0.01, 0.92); theme = Stile.tema(); z_index = 20


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var centro := CenterContainer.new(); centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); add_child(centro)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 16); centro.add_child(v)
	var t := Label.new(); t.text = "CHI COMANDA CHI"; t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; t.add_theme_font_override("font", Stile.TITOLI); t.add_theme_font_size_override("font_size", 38); t.add_theme_color_override("font_color", Stile.ORO); v.add_child(t)
	_sotto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; _sotto.add_theme_font_size_override("font_size", 18); _sotto.add_theme_color_override("font_color", Stile.GRIGIO); v.add_child(_sotto)
	var fila := HBoxContainer.new(); fila.alignment = BoxContainer.ALIGNMENT_CENTER; fila.add_theme_constant_override("separation", 22); v.add_child(fila)
	for i in Battle.IN_SQUADRA:
		var col := VBoxContainer.new(); col.add_theme_constant_override("separation", 8); fila.add_child(col); colonne.append(col); var suoi: Array[Button] = []
		var c := Control.new(); c.custom_minimum_size = CARTA + Vector2(0, 14); c.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS; c.draw.connect(_disegna.bind(i)); col.add_child(c); carte.append(c)
		for chi in 3:
			var b := Button.new(); b.custom_minimum_size = Vector2(CARTA.x, 44); b.clip_text = true; b.add_theme_font_override("font", Stile.TITOLI); b.add_theme_font_size_override("font_size", 17); b.pressed.connect(_dai.bind(i, chi)); col.add_child(b); suoi.append(b)
		tasti.append(suoi)
	var giu := HBoxContainer.new(); giu.alignment = BoxContainer.ALIGNMENT_CENTER; giu.add_theme_constant_override("separation", 16); v.add_child(giu)
	for x in [[btn_indietro, "INDIETRO", _via, 240], [inizia, "INIZIA", _pronta, 420]]:
		var b: Button = x[0]; b.text = x[1]; b.custom_minimum_size = Vector2(x[3], 54); b.add_theme_font_override("font", Stile.TITOLI); b.add_theme_font_size_override("font_size", 22); b.pressed.connect(x[2]); giu.add_child(b)
		b.add_theme_stylebox_override("focus", Stile.scatola(Color(0.12, 0.14, 0.17, 0.4), Stile.ORO))


## Quella di partenza: uno e uno, e l'ultimo dei cinque al computer.
static func solita(quanti: int) -> Array: return [0, 1, 0, 1] if quanti < 5 else [0, 1, 0, 1, 2]
static func valida(d: Array, quanti: int) -> bool: return d.size() == quanti and d.count(0) == 2 and d.count(1) == 2


func apri(squadra: Array, due: Array[String], di_prima: Array = [], tasto := "INIZIA") -> void:
	_squadra = squadra; nomi = due; divisi = di_prima.duplicate() if valida(di_prima, squadra.size()) else solita(squadra.size()); _quando.resize(squadra.size()); _quando.fill(0); _orologio = 0; inizia.text = tasto
	for i in colonne.size(): colonne[i].visible = i < squadra.size()
	_sotto.text = ("Two operators each%s Player 1 moves both, then player 2 moves both." if Lingua.inglese() else "Due operatori a testa%s Prima il giocatore 1 muove i suoi due, poi il giocatore 2.") % ((", the computer runs the fifth." if Lingua.inglese() else ", il quinto lo guida il computer.") if squadra.size() > 4 else ".")
	visible = true; _mostra(); inizia.grab_focus()


func _dai(i: int, chi: int) -> void:
	if _ag(): _ag().ui_click()
	if divisi[i] == chi: return
	var cambio := -1
	for k in divisi.size(): if divisi[k] == chi and (cambio < 0 or _quando[k] < _quando[cambio]): cambio = k
	if cambio < 0: return
	_orologio += 1; divisi[cambio] = divisi[i]; divisi[i] = chi; _quando[i] = _orologio; _quando[cambio] = _orologio; _mostra()


func _mostra() -> void:
	for i in _squadra.size():
		carte[i].queue_redraw()
		for chi in 3:
			var b: Button = tasti[i][chi]; var suo: bool = divisi[i] == chi; var c: Color = Coppia.COLORI[chi] if chi < 2 else Coppia.DEL_COMPUTER
			b.text = (nomi[chi] if chi < 2 else "Computer").to_upper(); b.visible = chi < 2 or _squadra.size() > 4
			for k in ["normal", "hover", "pressed", "focus"]: b.add_theme_stylebox_override(k, Stile.scatola(Color(c, 0.92) if suo else Color(c, 0.22 if k == "hover" else 0.05), Color(c, 1.0 if suo or k in ["hover", "focus"] else 0.4)))
			for k in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color"]: b.add_theme_color_override(k, Color(0.03, 0.04, 0.05) if suo else Color(c, 0.85))


func _disegna(i: int) -> void:
	if i >= _squadra.size(): return
	var r: int = _squadra[i]; var c := carte[i]; var chi: int = divisi[i]; var vita: int = UnitaCarte.VITA[r]; var scudo: int = UnitaCarte.SCUDO.get(r, 0)
	Stile.operatore(c, CARTA, _dati(r, i, vita, scudo))
	c.draw_rect(Rect2(0, CARTA.y + 5, CARTA.x, 6), Coppia.COLORI[chi] if chi < 2 else Coppia.DEL_COMPUTER)


func _dati(r: int, i: int, vita: int, scudo: int) -> Dictionary:
	return {ruolo = r, squadra = 0, numero = str(i + 1), nome = Libreria.NOMI[r], vita = vita, vita_max = vita, scudo = scudo, azioni = Unit.MAX_AP, scelto = false, sopra = false, nota = "", nota_colore = Stile.AZIONE, carte = [], carte_max = 0}


func _pronta() -> void:
	if _ag(): _ag().ui_click()
	visible = false; pronta.emit(divisi.duplicate())
func _via() -> void:
	if _ag(): _ag().ui_click()
	visible = false; indietro.emit()


func _input(ev: InputEvent) -> void:
	if visible and ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode == KEY_ESCAPE: _via(); get_viewport().set_input_as_handled()
