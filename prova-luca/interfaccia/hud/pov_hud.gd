class_name PovHud
extends Control
## Quello che resta sullo schermo nella vista POV (partita/vista_pov.gd): chi e, vita, arma, i tasti, un puntino al centro. E il pulsante per entrarci.

const T := preload("res://interfaccia/hud/tema_hud.gd")
const TASTI := [["MOUSE", "guarda"], ["DESTRO", "mira"], ["TAB", "un altro"], ["F5", "torna al tavolo"]]
var vista: VistaPov
var _firma := []


func _ready() -> void: mouse_filter = Control.MOUSE_FILTER_IGNORE; texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func _process(_dt: float) -> void:
	if not vista.attiva: return
	var u: Unit = vista._p.battle.get_unit(vista.chi); var f := [vista.chi, u.hp, vista.mano.arma.nome, size, snappedf(vista._mira, 0.1), vista.in_lente(), Lingua.codice]
	if f != _firma: _firma = f; queue_redraw()


func _draw() -> void:
	if vista == null or not vista.attiva or vista.mano == null: return
	var u: Unit = vista._p.battle.get_unit(vista.chi); var v: VestitoHud = vista._p.vestito; var a := v.accento(); var chiaro: Color = v.t.testo
	# i bordi scuriscono appena: lo sguardo va al centro
	var buio := Color(0, 0, 0, 0.42); var via := Color(0, 0, 0, 0)
	draw_polygon([Vector2.ZERO, Vector2(size.x, 0), Vector2(size.x, 110), Vector2(0, 110)], [buio, buio, via, via]); draw_polygon([Vector2(0, size.y - 190), Vector2(size.x, size.y - 190), size, Vector2(0, size.y)], [via, via, Color(0, 0, 0, 0.62), Color(0, 0, 0, 0.62)])
	var m := size / 2.0; draw_circle(m, 3.4, Color(0, 0, 0, 0.5 * (1.0 - vista._mira)), true, -1, true); draw_circle(m, 2.0, Color(1, 1, 1, 0.9 * (1.0 - vista._mira)), true, -1, true)
	if vista.in_lente(): _lente(m)
	var x := 34.0; var y := size.y - 40.0; draw_rect(Rect2(x - 12, y - 66, 4, 74), a)
	T.scrivi(self, v.t.nomi, Libreria.NOMI[u.role].to_upper(), Vector2(x, y - 34), 34, chiaro); T.tacche(self, Rect2(x, y - 22, 190, 9), u.hp, maxi(u.hp, Unit.MAX_HP), v.t.vita, Color(1, 1, 1, 0.22)); T.scrivi(self, T.FORTE, vista.mano.arma.nome.to_upper(), Vector2(x, y + 8), 20, a)
	var l := 0.0
	for q in TASTI: l += T.largo(T.FORTE, q[0], 18) + T.largo(T.TESTO, q[1], 20) + 52
	x = size.x - 34 - l + 22
	for q in TASTI:
		var k := T.largo(T.FORTE, q[0], 18) + 16; draw_rect(Rect2(x, y - 14, k, 26), Color(0, 0, 0, 0.55)); draw_rect(Rect2(x, y - 14, k, 26), Color(a, 0.8), false, 1.0)
		T.scrivi(self, T.FORTE, q[0], Vector2(x + 8, y + 6), 18, chiaro); T.scrivi(self, T.TESTO, q[1], Vector2(x + k + 8, y + 6), 20, Color(chiaro, 0.85)); x += k + 36 + T.largo(T.TESTO, q[1], 20)


## Il cannocchiale: tutto nero fuori dal cerchio, croce sottile e tacche.
func _lente(m: Vector2) -> void:
	var r := size.y * 0.44; var fuori := size.length(); draw_arc(m, r + fuori / 2.0, 0, TAU, 96, Color(0.004, 0.005, 0.007), fuori); draw_arc(m, r - 5, 0, TAU, 96, Color(0, 0, 0, 0.55), 12, true)
	var c := Color(0, 0, 0, 0.85)
	for d: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.DOWN, Vector2.UP]:
		draw_line(m + d * 8, m + d * r, c, 1.5, true); draw_line(m + d * r * 0.5, m + d * r, c, 5.0)
		for i in range(1, 5): var q := m + d * r * 0.1 * i; var n := d.orthogonal() * (7.0 if i % 2 == 0 else 4.0); draw_line(q - n, q + n, c, 1.5, true)
	draw_circle(m, 2.5, Color(0.95, 0.16, 0.10), true, -1, true)


static func bottone(v: VestitoHud) -> Button:
	var b := Button.new(); b.name = "Pov"; b.focus_mode = Control.FOCUS_NONE; b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND; b.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	b.tooltip_text = Lingua.t("VISTA POV: guarda dagli occhi dell'operatore, con l'arma in mano. Non costa niente."); v._ridisegna(b, _disegna.bind(b, v)); return b


static func _disegna(b: Button, v: VestitoHud) -> void:
	var r := Rect2(Vector2.ZERO, b.size); var su := b.is_hovered(); var a := v.accento(); var c: Color = Color(0.06, 0.06, 0.05) if su else v.t.testo
	b.draw_rect(r, a if su else Color(v.t.fondo, 0.94)); b.draw_rect(r.grow(-0.5), Color(a, 0.75), false, 1.0)
	# un occhio
	var m := Vector2(r.size.x / 2, 23); var giro := PackedVector2Array()
	for i in 25: var t := i / 24.0; giro.append(m + Vector2(lerpf(-17, 17, t), -sin(t * PI) * 10))
	for i in range(23, 0, -1): var t := i / 24.0; giro.append(m + Vector2(lerpf(-17, 17, t), sin(t * PI) * 10))
	giro.append(giro[0]); b.draw_polyline(giro, c, 2.2, true); b.draw_circle(m, 5.5, c, true, -1, true)
	T.centro(b, v.t.nomi, "POV", Vector2(r.size.x / 2, r.size.y - 9), 20 if v.tema != "zombie" else 15, c); T.destra(b, T.FORTE, "F5", Vector2(r.size.x - 5, 15), 14, c if su else a)
