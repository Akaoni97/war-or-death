class_name TargaLivello
extends Button
## In alto nel menu, accanto agli amici: livello, barra degli XP e cosa si apre dopo. Un clic apre PROGRESSI.

const T := preload("res://interfaccia/hud/tema_hud.gd")
const MISURA := Vector2(470, 40)
const DESTRA := 290.0        # lo spazio degli amici, che stanno a destra
var _b := {}
var _poi := {}


func _init() -> void:
	size = MISURA; mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND; tooltip_text = "Livello, partite e uccisioni"
	for s in ["normal", "hover", "focus", "pressed", "disabled"]: add_theme_stylebox_override(s, StyleBoxEmpty.new())
	for s: Signal in [mouse_entered, mouse_exited, focus_entered, focus_exited]: s.connect(queue_redraw)
	draw.connect(_disegna)


func _ready() -> void: aggiorna(); get_viewport().size_changed.connect(_posto); _posto()
func _posto() -> void: position = Vector2(get_viewport().get_visible_rect().size.x - DESTRA - MISURA.x, 6)
func aggiorna() -> void: _b = Carriera.barra(Carriera.xp()); _poi = Carriera.prossima(); queue_redraw()


func _disegna() -> void:
	var t: Dictionary = T.TEMI.dm; var r := Rect2(Vector2.ZERO, size); var su := is_hovered() or has_focus()
	draw_rect(r, Color(0.03, 0.035, 0.04, 0.92)); draw_rect(r, Color(t.accento, 1.0 if su else 0.55), false, 2.0)
	var l := "LIVELLO %d" % _b.livello; T.scrivi(self, t.titoli, l, Vector2(14, 30), 30, t.accento if su else t.testo); var x := T.largo(t.titoli, l, 30) + 28
	BarraXp.disegna(self, Rect2(x, 7, size.x - x - 12, 12), _b, t.accento)
	T.scrivi(self, T.FORTE, "%d / %d XP" % [_b.fatti, _b.servono], Vector2(x, 34), 16, Color(t.testo, 0.85))
	var p := "poi %s" % Carriera.cosa(_poi.nome) if not _poi.is_empty() else ""; T.destra(self, T.FORTE, p, Vector2(size.x - 12, 34), T.adatta(T.FORTE, p, 16, size.x - x - 110), Color(t.testo, 0.7))
