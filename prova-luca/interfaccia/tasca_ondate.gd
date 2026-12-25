class_name TascaOndate
extends Control
## Accanto allo zaino, nella SOPRAVVIVENZA A ORDE: il giubbotto con i punti che regge ancora, e i due gadget da premere (H e J).

const LATO := 62.0
const PASSO := 68.0
const TASTI := ["H", "J"]
signal premuto(posto: int)
signal guardato(posto: int)       # -1 il giubbotto
var posti: Array[Button] = []
var _b: BattagliaOndate
var _id := -1
var _acceso := -1                 # gadget che aspetta una casella


func _init() -> void:
	custom_minimum_size = Vector2(LATO, PASSO * 3); mouse_filter = Control.MOUSE_FILTER_IGNORE; texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS; visible = false
	for i in 3:
		var b := Button.new(); b.focus_mode = Control.FOCUS_NONE; b.position = Vector2(0, PASSO * i); b.size = Vector2(LATO, LATO)
		for k in ["normal", "hover", "pressed", "disabled", "focus"]: b.add_theme_stylebox_override(k, StyleBoxEmpty.new())
		b.draw.connect(_disegna.bind(i)); b.mouse_entered.connect(func() -> void: guardato.emit(i - 1))
		if i > 0: b.pressed.connect(func() -> void: premuto.emit(i - 1))
		add_child(b); posti.append(b)


func mostra(b: BattagliaOndate, id: int, acceso: int) -> void:
	_b = b; _id = id; _acceso = acceso; visible = b != null and b.gadget.has(id) and b.get_unit(id).is_alive()
	for p in posti: p.queue_redraw()


func _disegna(i: int) -> void:
	var su := posti[i]; var r := Rect2(Vector2.ZERO, su.size); su.draw_rect(r, Color(0.045, 0.05, 0.042, 0.94))
	if _b == null or not _b.gadget.has(_id): return
	if i == 0: _giubbotto(su, r); return
	var suoi: Array = _b.gadget[_id]; var pieno := i <= suoi.size(); var c: Color = IconeGadget.COLORI[suoi[i - 1]] if pieno else Color(Stile.KAKI, 0.4)
	if pieno:
		var pronto := not _b.usabili(_b.get_unit(_id) as UnitaCarte, suoi[i - 1]).is_empty(); var acceso: bool = _acceso == i - 1
		if acceso or su.is_hovered(): su.draw_rect(r, Color(c, 0.30 if acceso else 0.14))
		su.draw_texture_rect(IconeGadget.gadget(suoi[i - 1]), r.grow(-7), false, Color(1, 1, 1, 1.0 if pronto else 0.35))
		su.draw_rect(Rect2(0, LATO - 16, 17, 16), Color(0, 0, 0, 0.8)); Stile.centro(su, Stile.PIANO, TASTI[i - 1], Vector2(8.5, LATO - 3), 13, c, 2)
	else: Stile.centro(su, Stile.PIANO, "vuoto", Vector2(LATO / 2, LATO / 2 + 4), 12, Color(Stile.CHIARO, 0.30), 2)
	su.draw_rect(r, Color(c, 0.9 if pieno else 0.45), false, 1.0)


func _giubbotto(su: Control, r: Rect2) -> void:
	var q: int = _b.giubbotti.get(_id, 0); var ne_ha: int = (_b.get_unit(_id) as UnitaCarte).scudo
	if q < 1 or ne_ha < 1:
		Stile.centro(su, Stile.PIANO, "senza", Vector2(LATO / 2, LATO / 2 - 2), 12, Color(Stile.CHIARO, 0.30), 2); Stile.centro(su, Stile.PIANO, "giubbotto", Vector2(LATO / 2, LATO / 2 + 12), 12, Color(Stile.CHIARO, 0.30), 2); su.draw_rect(r, Color(Stile.KAKI, 0.30), false, 1.0); return
	var c := Color(0.55, 0.78, 1.0); var tanti: int = Ondate.GIUBBOTTI[q].punti; su.draw_texture_rect(IconeGadget.giubbotto(q), Rect2(9, 3, LATO - 18, LATO - 18), false); var l := (LATO - 8) / tanti
	for k in tanti: su.draw_rect(Rect2(4 + k * l, LATO - 11, l - 2, 7), c if k < ne_ha else Color(c, 0.16))
	su.draw_rect(r, Color(c, 0.75), false, 1.0)
