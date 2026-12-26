class_name TastoPotere
extends Button
## SUPER MOSSA: il potere di chi e scelto, fra BENDA e FINE TURNO (richiesta di Luca). Si riempie col mana di squadra: piena e accesa vuol dire che si puo usare.
## Chi la preme e cosa fa: partita/partita_mana.gd. Numeri: Mana.

const MISURA := Vector2(150, 70)
const TAGLIO := 14.0
var vesti := Callable()          # chi lo disegna al posto suo (interfaccia/hud/vestito_hud.gd)
var quale := -1                    # -1 = nessuno scelto
var mana := 0
var cariche := 0
var pronta := false                # si puo usare adesso
var mira := false                  # aspetta una casella
var _t := 0.0
var _pieno := 0.0                  # quanto e salito il colore, 0..1
var _lampo := 0.0                  # appena diventata pronta


func mostra(q: int, m: int, n: int, si: bool, acceso: bool) -> void:
	if si and not pronta and q == quale: _lampo = 1.0
	if q != quale: _pieno = _meta(q, m); _lampo = 0.0
	quale = q; mana = m; cariche = n; pronta = si; mira = acceso; queue_redraw()


static func _meta(q: int, m: int) -> float: return clampf(float(m) / Mana.ELENCO[q].mana, 0.0, 1.0) if q >= 0 else 0.0


func _process(dt: float) -> void:
	if not is_visible_in_tree(): return
	_t += dt; _pieno = move_toward(_pieno, _meta(quale, mana), dt * 1.6); _lampo = maxf(0.0, _lampo - dt * 1.3); queue_redraw()


func _forma(x0: float, x1: float, y0: float, y1: float) -> PackedVector2Array:   # la fascia di sempre, larga in alto; y0 e y1 la tagliano
	var a := TAGLIO * y0 / size.y; var b := TAGLIO * y1 / size.y
	return PackedVector2Array([Vector2(x0 + a, y0), Vector2(x1 - a, y0), Vector2(x1 - b, y1), Vector2(x0 + b, y1)])


func _draw() -> void:
	if vesti.is_valid(): vesti.call(self); return
	var w := size.x; var h := size.y; var tutta := _forma(0, w, 0, h); var bordo := tutta.duplicate(); bordo.append(bordo[0])
	if quale < 0:
		draw_colored_polygon(tutta, Stile.FONDO); draw_polyline(bordo, Color(0.42, 0.45, 0.48, 0.55), 1.0, true); BarraMana.gemma(self, Vector2(w / 2, 26), 13, BarraMana.LUCE, 0.35); Stile.centro(self, Stile.PIANO, "SUPER MOSSA", Vector2(w / 2, 56), 12, Color(0.55, 0.57, 0.60), 3); return
	var v: Dictionary = Mana.ELENCO[quale]; var c: Color = IconePoteri.COLORI[quale]; var batte := 0.5 + 0.5 * sin(_t * (9.0 if mira else 3.2)); var su := is_hovered(); var vuota := cariche <= 0
	draw_colored_polygon(tutta, Stile.FONDO.lerp(Color(c, 1), 0.10 if su else 0.04))
	if not vuota and _pieno > 0.02:
		var y := h * (1.0 - _pieno); var alto := Color(c, 0.50 if pronta else 0.26); var basso := Color(c.darkened(0.55), 0.85 if pronta else 0.55); draw_polygon(_forma(0, w, y, h), PackedColorArray([alto, alto, basso, basso]))
		if _pieno < 1.0: var o := _forma(0, w, y, h); draw_line(o[0], o[1], Color(c, 0.55), 1.0)
	if pronta:
		for i in 3: draw_polyline(bordo, Color(c, (0.10 + 0.14 * batte + 0.3 * _lampo + (0.12 if su else 0.0))), 4.0 + i * 4.0, true)
		var x := fmod(_t * 130.0, w * 3.2)   # un riflesso che passa ogni tanto
		if x < w - TAGLIO * 2 - 22: draw_colored_polygon(PackedVector2Array([Vector2(x + TAGLIO + 14, 1), Vector2(x + TAGLIO + 24, 1), Vector2(x + TAGLIO + 10, h - 3), Vector2(x + TAGLIO, h - 3)]), Color(1, 1, 1, 0.16))
	if mira: draw_colored_polygon(tutta, Color(1, 1, 1, 0.06 + 0.14 * batte))
	draw_polyline(bordo, Color(c.lightened(0.25), 1.0) if pronta else Color(0.42, 0.45, 0.48, 0.7), 2.0 if pronta else 1.0, true); draw_line(tutta[3] + Vector2(1, -1.5), tutta[2] + Vector2(-1, -1.5), c if not vuota else Color(0.3, 0.32, 0.35), 3.0)
	if _lampo > 0: draw_colored_polygon(tutta, Color(1, 1, 1, 0.55 * _lampo))
	# stemma, nome, prezzo, cariche
	var spento := 1.0 if pronta else 0.62; var m := Vector2(32, 33); draw_circle(m, 22, Color(0.02, 0.03, 0.04, 0.80), true, -1, true); draw_circle(m, 22, Color(c, 0.95 * spento), false, 1.6, true); draw_texture_rect(IconePoteri.di(quale), Rect2(m - Vector2(18, 18), Vector2(36, 36)), false, Color(1, 1, 1, spento))
	var xc := 97.0; var tinta := Color.WHITE if pronta else Color(0.72, 0.74, 0.77); var corpo := 19
	while corpo > 11 and Stile.largo(Stile.TITOLI, v.corto, corpo) > 84: corpo -= 1
	Stile.centro(self, Stile.PIANO, "SCEGLI DOVE" if mira else "SUPER MOSSA", Vector2(xc, 16), 10, Color(c.lightened(0.35 + 0.5 * float(mira) * batte), 1.0 if pronta else 0.75), 2); Stile.centro(self, Stile.TITOLI, v.corto, Vector2(xc, 36), corpo, tinta, 4)
	var r := Rect2(62, 43, 16, 16); draw_rect(r, Color(0.02, 0.03, 0.04, 0.85)); draw_rect(r, Color(c, 0.9 * spento), false, 1.0); Stile.centro(self, Stile.PIANO, "T", Vector2(70, 56), 12, tinta, 2)
	if vuota: Stile.scrivi(self, Stile.PIANO, "FINITA", Vector2(84, 56), 12, Stile.POCA, 3)
	else:
		BarraMana.gemma(self, Vector2(88, 51), 8, BarraMana.LUCE if mana >= v.mana else Stile.POCA); Stile.scrivi(self, Stile.TITOLI, str(v.mana), Vector2(97, 57), 15, BarraMana.LUCE if mana >= v.mana else Stile.POCA, 3)
		Stile.scrivi(self, Stile.TITOLI, "×%d" % cariche, Vector2(114, 57), 14, Stile.ORO, 3)
