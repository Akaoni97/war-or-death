class_name RadioSchermo
extends Control
## Quello che si legge sullo schermo della radio: voce scelta, frequenza, segnale, volume mentre si gira una manopola.

const MISURA := Vector2(520, 296)
const FOSFORO := Color(1.0, 0.66, 0.24)

var titolo := "WAR OR DEATH"
var riga := ""
var freq := 47.9
var canale := 0               # 0 = nessuno, solo fruscio
var segnale := 1.0
var barra := -1.0             # 0-1 mentre si gira un volume, sotto zero = niente
var disturbo := 0.0
var _t := 0.0


func _init() -> void: size = MISURA; mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(dt: float) -> void: _t += dt; queue_redraw()


func _draw() -> void:
	var c := FOSFORO; var spento := Color(c, 0.16); var f := Stile.TITOLI; var p := Stile.PIANO; var w := size.x
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.045, 0.026, 0.010))
	for x in range(0, int(w), 26): draw_line(Vector2(x, 0), Vector2(x, size.y), Color(c, 0.035))
	draw_string(f, Vector2(20, 42), "%04.1f" % freq, HORIZONTAL_ALIGNMENT_LEFT, -1, 34, c); draw_string(p, Vector2(112, 41), "MHz", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(c, 0.75))
	draw_string(f, Vector2(196, 41), Lingua.t("CANALE %d" % canale) if canale > 0 else Lingua.t("FRUSCIO"), HORIZONTAL_ALIGNMENT_LEFT, -1, 24, c if canale > 0 else Color(c, 0.5))
	for i in 6: var h := 8.0 + i * 5.0; draw_rect(Rect2(w - 98 + i * 14, 44 - h, 9, h), c if segnale * 6.0 > i + 0.4 else spento)
	draw_line(Vector2(16, 58), Vector2(w - 16, 58), Color(c, 0.5), 2.0)
	var k := 54; while Stile.largo(f, titolo, k) > w - 44: k -= 1
	draw_string(f, Vector2(22, 122), Lingua.t(titolo), HORIZONTAL_ALIGNMENT_LEFT, -1, k, Color(1.0, 0.80, 0.45))
	if barra >= 0.0:
		for i in 20: draw_rect(Rect2(22 + i * 24, 146, 17, 44), c if i < roundi(barra * 20.0) else spento)
	else: draw_multiline_string(p, Vector2(22, 160), Lingua.t(riga), HORIZONTAL_ALIGNMENT_LEFT, w - 40, 26, 2, Color(c, 0.95))
	# onda: pulita su un canale, sporca in mezzo
	var punti := PackedVector2Array(); var forza := 7.0 + 15.0 * (0.5 + 0.5 * sin(_t * 1.3)) * segnale
	for i in 90:
		var x := i / 89.0; var pulita := sin(x * 34.0 + _t * 5.0) * sin(x * 9.0 - _t * 2.1); var sporca := sin(x * 217.0 + _t * 37.0) * sin(x * 91.0 - _t * 23.0)
		punti.append(Vector2(20 + x * (w - 40), 246 + lerpf(sporca, pulita, segnale) * forza + sporca * disturbo * 14.0))
	draw_polyline(punti, Color(c, 0.25), 7.0, true); draw_polyline(punti, c, 2.5, true)
	for y in range(0, int(size.y), 4): draw_rect(Rect2(0, y, w, 1.4), Color(0, 0, 0, 0.30))
