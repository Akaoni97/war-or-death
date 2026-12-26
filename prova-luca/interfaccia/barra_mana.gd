class_name BarraMana
extends Control
## Il mana di squadra: a sinistra la gemma col numero, poi una cella per punto. Sta stesa sopra SUPER MOSSA e FINE TURNO (richiesta di Luca). Regole: Mana.
## Le celle che la super mossa consumerebbe hanno la graffa sotto; quelle che mancano hanno il bordo rosso; quelle in arrivo col prossimo round pulsano piano.

const MISURA := Vector2(394, 40)
const LUCE := Color(0.22, 0.86, 1.0)
const VIOLA := Color(0.66, 0.50, 1.0)
const TESTA := 110.0               # gemma e numero
const PENDE := 7.0                 # quanto sono inclinate le celle
signal guardata
var vesti := Callable()          # chi lo disegna al posto suo (interfaccia/hud/vestito_hud.gd)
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
	_t += dt; _vista = move_toward(_vista, ora, dt * 9.0); _lampo = maxf(0.0, _lampo - dt * 1.4); queue_redraw()


static func colore(k: int) -> Color: return LUCE.lerp(VIOLA, float(k) / (Mana.MASSIMO - 1))


## La gemma: accesa quanto e piena la barra. Anche sul tasto della super mossa.
static func gemma(su: CanvasItem, p: Vector2, r: float, c: Color, forza := 1.0) -> void:
	var a := p + Vector2(0, -r); var b := p + Vector2(r * 0.72, -r * 0.22); var d := p + Vector2(0, r); var e := p + Vector2(-r * 0.72, -r * 0.22); var m := p + Vector2(0, -r * 0.02)
	su.draw_colored_polygon(PackedVector2Array([a, b, m]), Color(c.lightened(0.45), forza)); su.draw_colored_polygon(PackedVector2Array([a, m, e]), Color(c.lightened(0.15), forza))
	su.draw_colored_polygon(PackedVector2Array([m, b, d]), Color(c.darkened(0.15), forza)); su.draw_colored_polygon(PackedVector2Array([e, m, d]), Color(c.darkened(0.42), forza))
	su.draw_polyline(PackedVector2Array([a, b, d, e, a]), Color(c.lightened(0.6), 0.9 * forza), 1.2, true)


func _cella(k: int, su := 0.0) -> PackedVector2Array:
	var passo := (size.x - TESTA - PENDE - 9.0) / Mana.MASSIMO; var x := TESTA + k * passo; var y0 := 8.0 - su; var y1 := size.y - 11.0 + su; var w := passo - 3.0
	return PackedVector2Array([Vector2(x + PENDE - su, y0), Vector2(x + PENDE + w + su, y0), Vector2(x + w + su, y1), Vector2(x - su, y1)])


func _draw() -> void:
	if vesti.is_valid(): vesti.call(self); return
	var n := Mana.MASSIMO; var piena := ora >= n; var basta := costo > 0 and ora >= costo; var batte := 0.5 + 0.5 * sin(_t * 3.2)
	var fondo := PackedVector2Array([Vector2(12, 0), Vector2(size.x, 0), Vector2(size.x - 8, size.y), Vector2(0, size.y), Vector2(0, 12)])
	draw_colored_polygon(fondo, Color(0.025, 0.045, 0.065, 0.95)); fondo.append(fondo[0])
	if _lampo > 0 or piena: draw_polyline(fondo, Color(LUCE, 0.30 * maxf(_lampo, batte * 0.7 if piena else 0.0)), 7.0, true)
	draw_polyline(fondo, Color(LUCE, 0.75), 1.4, true)
	# la gemma e il numero
	var g := Vector2(21, size.y / 2); var c := colore(maxi(ora - 1, 0)); var forza := 0.35 + 0.65 * minf(1.0, _vista / 4.0)
	for i in 4: draw_circle(g, 11.0 + i * 3.5, Color(c, (0.10 + 0.16 * _lampo) * forza), true, -1, true)
	gemma(self, g, 14.0 + 2.0 * _lampo, c, forza)
	var t := str(roundi(_vista)); var largo := Stile.largo(Stile.TITOLI, t, 28); Stile.scrivi(self, Stile.TITOLI, t, Vector2(40, 31), 28, Stile.CHIARO.lerp(Color.WHITE, _lampo) if ora > 0 else Stile.KAKI, 3 if ora == 0 else 5)
	Stile.scrivi(self, Stile.PIANO, "MANA", Vector2(43 + largo, 19), 10, LUCE, 2); Stile.scrivi(self, Stile.PIANO, "/%d" % n, Vector2(43 + largo, 31), 12, Color(Stile.CHIARO, 0.6), 2)
	# le celle
	for k in n:
		var q := _cella(k); var e := colore(k)
		if k >= floori(_vista + 0.001):
			var arriva := k < ora + Mana.A_ROUND
			draw_colored_polygon(q, Color(e, 0.09 + (0.10 * batte if arriva else 0.0))); q.append(q[0]); var manca := costo > ora and k < costo
			draw_polyline(q, Color(Stile.POCA, 0.95) if manca else Color(e, 0.32), 1.6 if manca else 1.0, true); continue
		var via := basta and k >= ora - costo; draw_colored_polygon(_cella(k, 2.0), Color(e, 0.20 + 0.25 * _lampo)); draw_polygon(q, PackedColorArray([e.lightened(0.22), e.lightened(0.22), e.darkened(0.38), e.darkened(0.38)]))
		var onda := maxf(0.0, 1.0 - absf(fmod(_t * 5.0, n + 14.0) - k)); var bianco := 0.45 * onda + 0.5 * _lampo
		if via and scelto: bianco = 0.45 + 0.35 * sin(_t * 9.0)
		if bianco > 0.01: draw_colored_polygon(q, Color(1, 1, 1, minf(bianco, 0.85)))
	# la graffa: quanto se ne va
	if basta:
		var da := _cella(ora - costo); var a := _cella(ora - 1); var y := size.y - 5.0; var o := Color(Stile.ORO, 1.0 if scelto else 0.85)
		draw_line(Vector2(da[3].x, y), Vector2(a[2].x, y), o, 2.5); draw_line(Vector2(da[3].x, y + 1), Vector2(da[3].x, y - 4), o, 1.5); draw_line(Vector2(a[2].x, y + 1), Vector2(a[2].x, y - 4), o, 1.5)
