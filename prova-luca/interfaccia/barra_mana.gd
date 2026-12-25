class_name BarraMana
extends Control
## Il mana di squadra: una colonna di celle, una per punto. Quelle che il potere scelto consumerebbe lampeggiano. Regole: Mana.

const MISURA := Vector2(36, 214)
const LUCE := Color(0.22, 0.86, 1.0)
const CIMA := 34.0
signal guardata
var ora := 0                      # quello vero
var _vista := 0.0                 # quello disegnato: sale una cella alla volta
var costo := 0                    # 0 = nessun potere sotto gli occhi
var scelto := false               # il potere aspetta una casella: le celle lampeggiano
var _t := 0.0
var _lampo := 0.0


func _init() -> void:
	custom_minimum_size = MISURA; mouse_filter = Control.MOUSE_FILTER_STOP; mouse_entered.connect(func() -> void: guardata.emit())


func mostra(quanto: int, prezzo: int, acceso: bool, subito := false) -> void:
	if quanto > ora: _lampo = 1.0
	ora = quanto; costo = prezzo; scelto = acceso
	if subito: _vista = quanto; _lampo = 0.0
	queue_redraw()


func _process(dt: float) -> void:
	if not is_visible_in_tree(): return
	var fermo := is_equal_approx(_vista, ora) and _lampo <= 0.0 and not scelto
	if fermo: return
	_t += dt; _vista = move_toward(_vista, ora, dt * 9.0); _lampo = maxf(0.0, _lampo - dt * 1.4); queue_redraw()


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size); draw_rect(r, Color(0.03, 0.045, 0.055, 0.94))
	var n := Mana.MASSIMO; var alto := (size.y - CIMA - 5.0) / n; var basta := costo > 0 and ora >= costo
	for k in n:
		var q := Rect2(5, size.y - 5 - (k + 1) * alto, size.x - 10, alto - 2.0); var pieno := k < floori(_vista + 0.001)
		var c := LUCE.lerp(Color(0.62, 0.55, 1.0), float(k) / n)
		if not pieno:
			draw_rect(q, Color(c, 0.10))
			if costo > ora and k < costo: draw_rect(q.grow(-0.5), Color(Stile.POCA, 0.75), false, 1.0)   # quello che manca
			continue
		var via := basta and k >= ora - costo
		draw_rect(q, Color(c, 0.92)); draw_rect(Rect2(q.position, Vector2(q.size.x, 2)), Color(1, 1, 1, 0.45))
		if via: draw_rect(q, Color(1, 1, 1, (0.45 + 0.35 * sin(_t * 9.0)) if scelto else 0.30))
	if _lampo > 0: draw_rect(Rect2(3, CIMA, size.x - 6, size.y - CIMA - 3), Color(1, 1, 1, 0.35 * _lampo)); Stile.bagliore(self, r, LUCE, 0.35 * _lampo)
	Stile.centro(self, Stile.TITOLI, str(ora), Vector2(size.x / 2, 20), 21, Stile.CHIARO if ora > 0 else Color(Stile.CHIARO, 0.55), 3); Stile.centro(self, Stile.PIANO, "MANA", Vector2(size.x / 2, 31), 10, LUCE, 2)
	draw_rect(r, Color(LUCE, 0.55), false, 1.0)
