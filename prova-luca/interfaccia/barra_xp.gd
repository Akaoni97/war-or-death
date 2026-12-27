class_name BarraXp
extends Control
## Gli XP di una partita appena finita, sotto il riepilogo: da dove vengono, e la barra che sale. Se si passa di livello la barra si svuota e riparte.
## La barra e la stessa ovunque: BarraXp.disegna(). Numeri: Carriera.

const MISURA := Vector2(1100, 74)
const PARTE := 1.1        # secondi prima che la barra si muova
const DURA := 1.5

var _d := {}
var _t := 0.0
var _livello := 0
var _lampo := 0.0


## d: quello che torna Carriera.registra().
func prepara(d: Dictionary) -> void:
	_d = d; _livello = Carriera.livello_con(d.prima); custom_minimum_size = MISURA; mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(dt: float) -> void:
	if _d.is_empty() or not is_visible_in_tree() or _t > PARTE + DURA + 1.0: return
	var sfondo := get_parent_control().get_parent_control() if get_parent_control() != null else null
	if sfondo != null and sfondo.modulate.a < 0.5: return   # prima la squadra esulta
	_t += dt; _lampo = maxf(0.0, _lampo - dt * 1.6); var l := Carriera.livello_con(_ora())
	if l > _livello:
		_livello = l; _lampo = 1.0; var a := get_node_or_null("/root/AudioGioco"); if a != null: a.suona("ui_radio_conferma")
	queue_redraw()


func finito() -> bool: return _t >= PARTE + DURA + 0.5


## Gli XP mostrati in questo momento.
func _ora() -> int: return roundi(lerpf(_d.prima, _d.dopo, smoothstep(0.0, 1.0, clampf((_t - PARTE) / DURA, 0.0, 1.0))))


func _draw() -> void:
	if _d.is_empty(): return
	draw_set_transform(Vector2((size.x - MISURA.x) / 2, 0)); var b := Carriera.barra(_ora()); var w := MISURA.x
	var l := "LIVELLO %d" % b.livello; Stile.scrivi(self, Stile.TITOLI, l, Vector2(0, 22), 24, Stile.ORO.lerp(Color.WHITE, _lampo)); var x := Stile.largo(Stile.TITOLI, l, 24) + 22
	var piu := "+%d XP" % _d.xp; Stile.scrivi(self, Stile.TITOLI, piu, Vector2(w - Stile.largo(Stile.TITOLI, piu, 24), 22), 24, Stile.CHIARO)
	for i in _d.voci.size():
		var v: Array = _d.voci[i]; var su := smoothstep(0.0, 1.0, clampf((_t - 0.25 - i * 0.14) / 0.25, 0.0, 1.0))
		Stile.scrivi(self, Stile.PIANO, v[0], Vector2(x, 20), 15, Color(Stile.GRIGIO, su), 3); x += Stile.largo(Stile.PIANO, v[0], 15) + 6
		var q := "+%d" % v[1]; Stile.scrivi(self, Stile.PIANO, q, Vector2(x, 20), 15, Color(Stile.ORO, su), 3); x += Stile.largo(Stile.PIANO, q, 15) + 18
	disegna(self, Rect2(0, 34, w, 16), b, Stile.ORO, _lampo, clampf(float(_d.prima - Carriera.soglia(b.livello)) / b.servono, 0.0, 1.0))
	Stile.scrivi(self, Stile.PIANO, "%d / %d XP" % [b.fatti, b.servono], Vector2(0, 68), 14, Stile.GRIGIO, 3)
	var p := "Al livello %d: %s" % [b.livello + 1, Carriera.cosa(Carriera.SCALA[b.livello - 1])] if b.livello <= Carriera.SCALA.size() else "Hai già aperto tutto"
	Stile.scrivi(self, Stile.PIANO, p, Vector2(w - Stile.largo(Stile.PIANO, p, 14), 68), 14, Stile.GRIGIO, 3)


## b: Carriera.barra(). da: fin dove era piena prima, da 0 a 1; il pezzo guadagnato e piu chiaro.
static func disegna(su: CanvasItem, r: Rect2, b: Dictionary, c: Color, lampo := 0.0, da := 1.0) -> void:
	su.draw_rect(r, Color(0, 0, 0, 0.62)); var q := r.grow(-3); var k := clampf(float(b.fatti) / b.servono, 0.0, 1.0)
	if k > 0.0:
		var pieno := Rect2(q.position, Vector2(q.size.x * k, q.size.y)); su.draw_rect(pieno, c.lerp(Color.WHITE, lampo * 0.7))
		if da < k: su.draw_rect(Rect2(q.position.x + q.size.x * da, q.position.y, q.size.x * (k - da), q.size.y), c.lerp(Color.WHITE, 0.45))
		su.draw_rect(Rect2(q.position, Vector2(pieno.size.x, q.size.y * 0.4)), Color(1, 1, 1, 0.16))
	for i in range(1, 10): var x := q.position.x + q.size.x * i / 10.0; su.draw_line(Vector2(x, q.position.y), Vector2(x, q.end.y), Color(0, 0, 0, 0.45), 1.0)
	su.draw_rect(r, Color(c, 0.75 + 0.25 * lampo), false, 1.0)
