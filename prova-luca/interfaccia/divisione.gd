class_name Divisione
extends LastraHud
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
var inizia: Button
var btn_indietro: Button
var _sotto := ""
var spedizione := false        # Estrazione: cinque operatori uguali, coi loro nomi


func _init() -> void: super(); z_index = 20


func _ready() -> void:
	super()
	for i in Battle.IN_SQUADRA:
		var col := VBoxContainer.new(); col.add_theme_constant_override("separation", 3); col.position.y = 286; foglio.add_child(col); colonne.append(col); var suoi: Array[Button] = []
		var c := Control.new(); c.custom_minimum_size = CARTA + Vector2(0, 14); c.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS; c.draw.connect(_carta.bind(i)); col.add_child(c); carte.append(c)
		for chi in 3:
			var b := Button.new(); b.custom_minimum_size = Vector2(CARTA.x, 42); b.clip_text = true; b.add_theme_font_size_override("font_size", 21); b.pressed.connect(_dai.bind(i, chi)); col.add_child(b); suoi.append(b)
		tasti.append(suoi)
	btn_indietro = tasto(Rect2(44, 702, 260, 72), {nome = "INDIETRO"}, _via); inizia = tasto(Rect2(684, 702, 512, 72), {nome = "INIZIA"}, _pronta, true)


## Il vestito e quello della modalita che si sta per giocare.
func _tema_di(squadra: Array) -> String:
	if squadra.size() < 5: return "inc"
	var m: Variant = get_tree().current_scene.get("_modo_partenza") if get_tree().current_scene else null
	return {"zombie": "zombie", "difendi": "dif", "incursione": "inc"}.get(str(m), "coop")


func _scrivi() -> void:
	titolo("CHI COMANDA CHI", "due a testa"); T.scrivi(foglio, T.TESTO, _sotto, Vector2(48, 271), T.adatta(T.TESTO, _sotto, 23, 1144), Color(t.testo, 0.92))


## Quella di partenza: uno e uno, e l'ultimo dei cinque al computer.
static func solita(quanti: int) -> Array: return [0, 1, 0, 1] if quanti < 5 else [0, 1, 0, 1, 2]
static func valida(d: Array, quanti: int) -> bool: return d.size() == quanti and d.count(0) == 2 and d.count(1) == 2


func apri(squadra: Array, due: Array[String], di_prima: Array = [], scritta := "INIZIA") -> void:
	_squadra = squadra; nomi = due; divisi = di_prima.duplicate() if valida(di_prima, squadra.size()) else solita(squadra.size()); _quando.resize(squadra.size()); _quando.fill(0); _orologio = 0; cambia(inizia, scritta); veste(_tema_di(squadra)); var largo := squadra.size() * (CARTA.x + 28) - 28
	for i in colonne.size(): colonne[i].visible = i < squadra.size(); colonne[i].position.x = (MISURA.x - largo) / 2 + i * (CARTA.x + 28)
	_sotto = ("Two operators each%s Player 1 moves both, then player 2 moves both." if Lingua.inglese() else "Due operatori a testa%s Prima il giocatore 1 muove i suoi due, poi il giocatore 2.") % ((", the computer runs the fifth." if Lingua.inglese() else ", il quinto lo guida il computer.") if squadra.size() > 4 else ".")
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
			b.text = (nomi[chi] if chi < 2 else "Computer").to_upper(); b.visible = chi < 2 or _squadra.size() > 4; b.add_theme_font_override("font", T.FORTE)
			for k in ["normal", "hover", "pressed", "focus"]: b.add_theme_stylebox_override(k, Stile.scatola(Color(c, 0.92) if suo else Color(c, 0.22 if k == "hover" else 0.05), Color(c, 1.0 if suo or k in ["hover", "focus"] else 0.4)))
			for k in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color"]: b.add_theme_color_override(k, Color(0.03, 0.04, 0.05) if suo else Color(c, 0.85))


func _carta(i: int) -> void:
	if i >= _squadra.size(): return
	var r: int = _squadra[i]; var c := carte[i]; var chi: int = divisi[i]; var vita: int = UnitaCarte.VITA[r]; var scudo: int = UnitaCarte.SCUDO.get(r, 0)
	Stile.operatore(c, CARTA, _dati(r, i, vita, scudo))
	c.draw_rect(Rect2(0, CARTA.y + 5, CARTA.x, 6), Coppia.COLORI[chi] if chi < 2 else Coppia.DEL_COMPUTER)


func _dati(r: int, i: int, vita: int, scudo: int) -> Dictionary:
	if spedizione: vita = Estrazione.VITA; scudo = 0
	return {ruolo = r, squadra = 0, numero = str(i + 1), nome = Estrazione.NOMI[r] if spedizione else Libreria.NOMI[r], vita = vita, vita_max = vita, scudo = scudo, azioni = Unit.MAX_AP, scelto = false, sopra = false, nota = "", nota_colore = Stile.AZIONE, carte = [], carte_max = 0}


func _pronta() -> void:
	visible = false; pronta.emit(divisi.duplicate())
func _via() -> void:
	visible = false; indietro.emit()


func _input(ev: InputEvent) -> void:
	if visible and ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode == KEY_ESCAPE: _via(); get_viewport().set_input_as_handled()
