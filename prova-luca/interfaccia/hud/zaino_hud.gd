class_name ZainoHud
extends Control
## Le quattro caselle dello zaino del soldato scelto, a destra della valigetta. Chi non ce l'ha non le vede. Un clic usa quella cosa, come una carta in mano.
## Non decide niente: passa la casella a partita_carte.gd (_scegli_carta). La crea partita_zaino.gd.

const T := preload("res://interfaccia/hud/tema_hud.gd")
const LATO := 52.0
const PASSO := 57.0
const TITOLO := 19.0
var g: Node3D
var caselle: Array[Button] = []
var _roba: Array[Array] = []


func vesti(gioco: Node3D) -> void:
	g = gioco; name = "ZainoHud"; mouse_filter = Control.MOUSE_FILTER_IGNORE; texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS; g.ui.add_child(self); g.ui.move_child(self, g.vestito.valigia.get_index() + 1)
	size = Vector2(PASSO * Zaino.POSTI - PASSO + LATO + 12, TITOLO + LATO + 8)
	for i in Zaino.POSTI:
		var b := Button.new(); b.focus_mode = Control.FOCUS_NONE; b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND; b.position = Vector2(6 + i * PASSO, TITOLO + 2); b.size = Vector2(LATO, LATO); add_child(b); caselle.append(b)
		for s in ["normal", "hover", "pressed", "disabled", "focus"]: b.add_theme_stylebox_override(s, StyleBoxEmpty.new())
		b.draw.connect(_casella.bind(i)); b.pressed.connect(func() -> void: if i < _roba.size(): g._scegli_carta(Zaino.DA + i))
		b.mouse_entered.connect(func() -> void: b.queue_redraw(); _spiega(i)); b.mouse_exited.connect(func() -> void: b.queue_redraw(); g._refresh())


func _u() -> UnitaCarte: return g._scelto()


func aggiorna() -> void:
	var u := _u(); visible = u != null and u.team == g.viewer and u.is_alive() and u.ha_zaino and not g.vestito._di_giorno() and not g.cover.visible
	if not visible: return
	_roba = Zaino.caselle(u.zaino); segui(); queue_redraw()
	for i in caselle.size(): caselle[i].disabled = i >= _roba.size() or not g._my_turn() or g.battle.bersagli(u, _roba[i][0]).is_empty(); caselle[i].queue_redraw()


## Sta attaccata alla valigetta, chiusa o aperta: da aperta un po' piu su, perche li sotto si legge la scritta di cosa si sta guardando.
func segui() -> void:
	var r: Rect2 = g.vestito.valigia.occupa(); position = Vector2(r.end.x + 10, r.end.y - size.y - (62.0 if g.vestito.valigia.aperta else 0.0)) if r.size.x > 0.0 else Vector2(g.vestito.LATO, g.vestito.valigia._giu() - size.y)
func _process(_dt: float) -> void: if visible: segui()


func _draw() -> void:
	if g == null: return
	var t: Dictionary = g.vestito.t; draw_rect(Rect2(Vector2.ZERO, size), Color(t.fondo, 0.92)); draw_rect(Rect2(0, 0, size.x, 2), g.vestito.accento())
	T.scrivi(self, T.FORTE, "ZAINO", Vector2(7, 16), 15, g.vestito.accento()); T.destra(self, T.FORTE, "%d/%d" % [_roba.size(), Zaino.POSTI], Vector2(size.x - 7, 16), 15, t.testo)


func _casella(i: int) -> void:
	var b := caselle[i]; var r := Rect2(Vector2.ZERO, b.size); b.draw_rect(r, Color(0, 0, 0, 0.55))
	if i >= _roba.size(): b.draw_rect(r.grow(-1), Color(1, 1, 1, 0.16), false, 1.0); return
	var id: int = _roba[i][0]; var a := 0.5 if b.disabled else 1.0; var img: Texture2D = load("res://carte/immagini/%s.jpg" % CartaVista.ASPETTO[id][0]); var m := Vector2(img.get_size()); var l := minf(m.x, m.y)
	b.draw_texture_rect_region(img, r.grow(-2), Rect2((m - Vector2(l, l)) / 2, Vector2(l, l)), Color(a, a, a)); var c := CartaVista.colore(id); var su: bool = g.in_uso == Zaino.DA + i or (b.is_hovered() and not b.disabled)
	b.draw_rect(r.grow(-1), Color.WHITE if su else Color(c, a), false, 3.0 if su else 2.0)
	if _roba[i][1] > 1: b.draw_rect(Rect2(r.end - Vector2(23, 19), Vector2(21, 17)), Color(0, 0, 0, 0.8)); T.destra(b, T.FORTE, "x%d" % _roba[i][1], r.end - Vector2(4, 5), 15, Color.WHITE)


func _spiega(i: int) -> void:
	if i >= _roba.size(): g.info.visible = true; g.info.text = "Casella libera: ci vanno cibo e cure"; return
	var v: Dictionary = Carte.ELENCO[_roba[i][0]]; g._ag().ui_hover(); g.info.visible = true; g.info.text = "%s: %s" % [Lingua.t(v.nome), Lingua.t(v.testo)]
