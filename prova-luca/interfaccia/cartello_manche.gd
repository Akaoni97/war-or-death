class_name CartelloManche
extends ColorRect
## Tra una manche e l'altra dell'Incursione: chi l'ha presa, come sta la partita, cosa cambia. Si va avanti col pulsante, Invio o Spazio.

signal avanti

var tasto := Button.new()
var titolo := ""
var perche := ""
var dopo := ""
var vinte: Array = [0, 0]
var tinta := Color.WHITE


func _init() -> void: visible = false; color = Color(0.01, 0.012, 0.016, 0.78); theme = Stile.tema()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); draw.connect(_disegna); resized.connect(queue_redraw)
	tasto.text = "PROSSIMA MANCHE"; tasto.add_theme_font_override("font", Stile.TITOLI); tasto.add_theme_font_size_override("font_size", 22); add_child(tasto)
	tasto.anchor_left = 0.5; tasto.anchor_right = 0.5; tasto.anchor_top = 0.5; tasto.anchor_bottom = 0.5; tasto.offset_left = -170; tasto.offset_right = 170; tasto.offset_top = 128; tasto.offset_bottom = 184
	tasto.pressed.connect(func() -> void: visible = false; avanti.emit())


func mostra(t: String, p: String, d: String, v: Array, c: Color) -> void:
	titolo = t; perche = p; dopo = d; vinte = v; tinta = c; visible = true; queue_redraw(); tasto.grab_focus()
	modulate.a = 0.0; create_tween().tween_property(self, "modulate:a", 1.0, 0.25)


func _disegna() -> void:
	var m := size / 2
	Stile.fascia(self, Rect2(m.x - 430, m.y - 190, 860, 400), tinta, 26.0, Color(0.045, 0.05, 0.055, 0.97))
	Stile.centro(self, Stile.TITOLI, titolo, m + Vector2(0, -122), 46, tinta); Stile.centro(self, Stile.PIANO, perche, m + Vector2(0, -90), 18, Stile.GRIGIO)
	for t in 2:
		var k: float = [-1.0, 1.0][t]
		Stile.centro(self, Stile.TITOLI, ["BLU", "ROSSO"][t], m + Vector2(k * 250, 24), 26, Stile.SQUADRA[t])
		Stile.centro(self, Stile.TITOLI, str(vinte[t]), m + Vector2(k * 80, 40), 84, Stile.SQUADRA[t])
		tacche(self, m + Vector2(k * 250, 50), vinte[t], Stile.SQUADRA[t], 9.0)
	Stile.centro(self, Stile.TITOLI, "-", m + Vector2(0, 30), 60, Stile.GRIGIO); Stile.centro(self, Stile.PIANO, dopo, m + Vector2(0, 100), 18, Stile.CHIARO)


## Le manche vinte: un pallino pieno per ognuna, vuoto per quelle che mancano.
static func tacche(su: CanvasItem, centro: Vector2, quante: int, c: Color, raggio: float) -> void:
	for i in Incursione.VITTORIE:
		var p := centro + Vector2((i - (Incursione.VITTORIE - 1) / 2.0) * raggio * 3.0, 0)
		if i < quante: su.draw_circle(p, raggio, c, true, -1, true)
		su.draw_arc(p, raggio, 0, TAU, 28, c if i < quante else Color(c, 0.45), 1.6, true)
