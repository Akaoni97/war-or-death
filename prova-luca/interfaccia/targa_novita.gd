class_name TargaNovita
extends Button
## In alto nel menu, prima del livello: la versione che si sta giocando e se ci sono novita da leggere. Un clic apre NOVITA (novita.gd).

const T := preload("res://interfaccia/hud/tema_hud.gd")
const MISURA := Vector2(222, 40)
var _nuove := false


func _init() -> void:
	size = MISURA; mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND; tooltip_text = "Tutti gli aggiornamenti del gioco"
	for s in ["normal", "hover", "focus", "pressed", "disabled"]: add_theme_stylebox_override(s, StyleBoxEmpty.new())
	for s: Signal in [mouse_entered, mouse_exited, focus_entered, focus_exited]: s.connect(queue_redraw)
	draw.connect(_disegna)


func _ready() -> void: aggiorna(); get_viewport().size_changed.connect(_posto); _posto()
func aggiorna() -> void: _nuove = not Novita.nuove().is_empty(); queue_redraw()


## Accanto al livello; sugli schermi stretti, dove c'e la radio, sotto.
func _posto() -> void:
	var v := get_viewport().get_visible_rect().size; var x := v.x - TargaLivello.DESTRA - TargaLivello.MISURA.x - MISURA.x - 10
	position = Vector2(x, 6) if x > v.y * RadioMenu.LARGA - 20 else Vector2(x + MISURA.x + 10, 50)


func _disegna() -> void:
	var t: Dictionary = T.TEMI.dm; var r := Rect2(Vector2.ZERO, size); var su := is_hovered() or has_focus()
	draw_rect(r, Color(0.03, 0.035, 0.04, 0.92)); draw_rect(r, Color(t.accento, 1.0 if su or _nuove else 0.55), false, 2.0)
	T.scrivi(self, t.titoli, "NOVITÀ", Vector2(14, 30), T.adatta(t.titoli, "NOVITÀ", 30, size.x - 78 - 14 - 8, 18), t.accento if su else t.testo)
	if _nuove: var q := Rect2(size.x - 78, 9, 66, 22); draw_rect(q, t.vita); T.centro(self, T.FORTE, "NUOVO", q.get_center() + Vector2(0, 7), 18, LastraHud.INCHIOSTRO)
	else: T.destra(self, T.FORTE, Carte.VERSIONE, Vector2(size.x - 12, 28), 20, Color(t.testo, 0.85))
