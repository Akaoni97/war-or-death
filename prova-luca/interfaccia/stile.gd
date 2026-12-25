class_name Stile
extends RefCounted
## Lo stile delle carte per tutta la partita: caratteri, colori, cornici e bottoni. Solo disegno, nessuna regola.

const TITOLI: Font = preload("res://interfaccia/font/BlackOpsOne-Regular.ttf")
const CORNICE: Texture2D = preload("res://carte/immagini/cornice.png")
const BASE := Vector2(300, 424)            # misure di disegno di carte e riquadri
const CHIARO := Color(0.93, 0.91, 0.84)
const GRIGIO := Color(0.66, 0.70, 0.76)
const FONDO := Color(0.035, 0.042, 0.052, 0.94)
const AZIONE := Color(0.36, 0.74, 1.0)
const VITA := Color(0.35, 0.90, 0.50)
const GIUBBOTTO := Color(0.22, 0.46, 1.0)   # blu piu pieno dello scudo: protegge a tempo, non assorbe
const POCA := Color(1.0, 0.36, 0.22)
const ORO := Color(1.0, 0.76, 0.28)
const SPENTO := Color(0.16, 0.18, 0.21)
const AMBRA := Color(1.0, 0.62, 0.16)
const OLIVA := Color(0.13, 0.15, 0.10, 0.96)
const KAKI := Color(0.62, 0.58, 0.42)
const SQUADRA := [Color(0.40, 0.68, 1.0), Color(1.0, 0.40, 0.28)]
const FILE := {Unit.Role.ASSAULT: "assalto", Unit.Role.MEDIC: "medico", Unit.Role.HEAVY: "pesante", Unit.Role.SNIPER: "cecchino", Unit.Role.ENGINEER: "genio", Unit.Role.SCOUT: "esploratore", Unit.Role.HANDLER: "cinofilo", Unit.Role.GRENADIER: "granatiere", Unit.Role.SHADOW: "ombra", Unit.Role.COMMANDER: "comandante"}
static var _ritratti := {}
static var PIANO: Font = ThemeDB.fallback_font   # testo corrente


## Restano in memoria: chi disegna non tiene la texture, e senza questo elenco il riquadro sarebbe bianco.
static func ritratto(ruolo: int, squadra: int) -> Texture2D:
	var n := "res://operatori/ritratti/%s_%s.jpg" % [FILE[ruolo], ["blu", "rosso"][squadra]]
	if not _ritratti.has(n): _ritratti[n] = load(n)
	return _ritratti[n]


static func scrivi(su: CanvasItem, f: Font, s: String, p: Vector2, corpo: int, col: Color, bordo := 5) -> void:
	su.draw_string_outline(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, corpo, bordo, Color(0, 0, 0, 0.6 * col.a)); su.draw_string(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, corpo, col)


static func largo(f: Font, s: String, corpo: int) -> float: return f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, corpo).x


static func centro(su: CanvasItem, f: Font, s: String, p: Vector2, corpo: int, col: Color, bordo := 5) -> void: scrivi(su, f, s, p - Vector2(largo(f, s, corpo) / 2, 0), corpo, col, bordo)


## Tacca inclinata: un'azione. La stessa del costo sulle carte.
static func tacca(su: CanvasItem, r: Rect2, c: Color) -> void:
	var i := r.size.y * 0.33; su.draw_colored_polygon(PackedVector2Array([r.position + Vector2(i, 0), Vector2(r.end.x, r.position.y), r.end - Vector2(i, 0), Vector2(r.position.x, r.end.y)]), c)


## Lucchetto: cio che si apre vincendo. p = al centro del corpo, k = 1 e largo dieci pixel.
static func lucchetto(su: CanvasItem, p: Vector2, k := 1.0, c := ORO, aperto := false) -> void:
	var g := p - Vector2(0, 4) * k; if aperto: g += Vector2(0, -2.4) * k
	su.draw_arc(g, 3.6 * k, PI, TAU, 16, c, 1.8 * k, true); su.draw_line(g + Vector2(-3.6, 0) * k, p + Vector2(-3.6, -3) * k, c, 1.8 * k, true)
	if not aperto: su.draw_line(g + Vector2(3.6, 0) * k, p + Vector2(3.6, -3) * k, c, 1.8 * k, true)
	su.draw_rect(Rect2(p - Vector2(5, 4) * k, Vector2(10, 8) * k), c); su.draw_circle(p - Vector2(0, 0.6) * k, 1.15 * k, Color(0, 0, 0, 0.75 * c.a), true, -1, true); su.draw_line(p, p + Vector2(0, 2.0) * k, Color(0, 0, 0, 0.75 * c.a), 1.1 * k)


## Fascia scura con gli angoli tagliati e una riga di colore in basso. taglio: quanto sono inclinati i lati.
static func fascia(su: CanvasItem, r: Rect2, c: Color, taglio := 14.0, fondo := FONDO) -> void:
	var q := PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), Vector2(r.end.x - taglio, r.end.y), Vector2(r.position.x + taglio, r.end.y)])
	su.draw_colored_polygon(q, fondo); q.append(q[0]); su.draw_polyline(q, Color(0.42, 0.45, 0.48, 0.55), 1.0, true)
	su.draw_line(Vector2(r.position.x + taglio, r.end.y - 1.5), Vector2(r.end.x - taglio, r.end.y - 1.5), c, 3.0)


## Linea che svanisce da a verso b.
static func sfuma(su: CanvasItem, a: Vector2, b: Vector2, c: Color, mezza := 1.0) -> void:
	if a.distance_squared_to(b) < 0.01: return   # appena nata e lunga zero: Godot non sa disegnarla e scrive un errore
	var h := Vector2(0, mezza); su.draw_polygon(PackedVector2Array([a - h, b - h, b + h, a + h]), PackedColorArray([c, Color(c, 0), Color(c, 0), c]))


static func bagliore(su: CanvasItem, r: Rect2, c: Color, forza: float) -> void: for i in 4: su.draw_rect(r.grow(1 + i * 1.5), Color(c, forza * (1.0 - i * 0.24)), false, 1.8)


static func scatola(fondo: Color, bordo: Color, basso := 3) -> StyleBoxFlat:
	var s := StyleBoxFlat.new(); s.bg_color = fondo; s.border_color = bordo; s.set_border_width_all(1); s.border_width_bottom = basso; s.set_corner_radius_all(2); s.content_margin_left = 16; s.content_margin_right = 16; s.content_margin_top = 8; s.content_margin_bottom = 8; s.anti_aliasing = true; return s


## Colori di bottoni e scelte per i pannelli: si assegna a un nodo e vale per tutto cio che contiene.
static func tema() -> Theme:
	var t := Theme.new(); var riposo := scatola(Color(0.07, 0.082, 0.10, 0.96), Color(0.34, 0.37, 0.41)); var sopra := scatola(Color(0.12, 0.14, 0.17, 0.98), ORO); var giu := scatola(Color(0.20, 0.16, 0.08, 1), ORO); var no := scatola(Color(0.05, 0.055, 0.065, 0.8), Color(0.18, 0.19, 0.21))
	for k in ["Button", "OptionButton"]:
		for c in [["normal", riposo], ["hover", sopra], ["pressed", giu], ["hover_pressed", giu], ["disabled", no], ["focus", StyleBoxEmpty.new()]]: t.set_stylebox(c[0], k, c[1])
		t.set_color("font_color", k, CHIARO); t.set_color("font_hover_color", k, Color(1, 0.86, 0.5)); t.set_color("font_pressed_color", k, Color(1, 0.86, 0.5))
	t.set_stylebox("normal", "LineEdit", riposo); t.set_color("font_color", "Label", CHIARO); t.set_color("font_color", "CheckButton", CHIARO); t.set_color("font_hover_color", "CheckButton", Color(1, 0.86, 0.5))
	return t


## Simbolo del giubbotto: bollo blu con la sagoma bianca. r = raggio.
static func simbolo_giubbotto(su: CanvasItem, p: Vector2, r: float) -> void:
	su.draw_circle(p, r * 1.18, Color(0, 0, 0, 0.8), true, -1, true); su.draw_circle(p, r, GIUBBOTTO, true, -1, true)
	var g := PackedVector2Array()
	for v: Vector2 in [Vector2(-0.66, -0.95), Vector2(-0.26, -0.95), Vector2(-0.20, -0.72), Vector2(0, -0.62), Vector2(0.20, -0.72), Vector2(0.26, -0.95), Vector2(0.66, -0.95), Vector2(0.52, -0.55), Vector2(0.54, -0.25), Vector2(0.78, 0), Vector2(0.72, 0.95), Vector2(-0.72, 0.95), Vector2(-0.78, 0), Vector2(-0.54, -0.25), Vector2(-0.52, -0.55)]: g.append(p + v * r * 0.74)
	su.draw_colored_polygon(g, Color.WHITE)


## Battito mostrato sulla placca: stabile da sano, veloce e rosso da ferito, zero da morto.
static func bpm(vita: int, vita_max: int, picco := 0.0) -> int:
	if vita <= 0: return 0
	var f := clampf(float(vita) / maxf(1.0, float(vita_max)), 0.0, 1.0)
	# picco 1 appena colpito: il cuore schizza e poi rientra (lo fa calare la partita)
	return mini(185, roundi(lerpf(138.0, 68.0, f) + clampf(picco, 0.0, 1.0) * 55.0))


## Altezza del tracciato ECG a una fase del battito (0..1): piatto, gobba, picco, piatto.
static func ecg_y(fase: float) -> float:
	var x := fposmod(fase, 1.0)
	if x < 0.18: return 0.0
	if x < 0.26: return -0.18 * sin((x - 0.18) / 0.08 * PI)
	if x < 0.32: return lerpf(0.0, 0.35, (x - 0.26) / 0.06)
	if x < 0.38: return lerpf(0.35, -1.0, (x - 0.32) / 0.06)
	if x < 0.44: return lerpf(-1.0, 0.22, (x - 0.38) / 0.06)
	if x < 0.50: return lerpf(0.22, 0.0, (x - 0.44) / 0.06)
	if x < 0.68: return -0.28 * sin((x - 0.50) / 0.18 * PI)
	return 0.0


## Tracciato ECG animato dentro r: scorre col tempo, morto = linea piatta.
static func ecg(su: CanvasItem, r: Rect2, vita: int, vita_max: int, seme: float, picco := 0.0) -> void:
	picco = clampf(picco, 0.0, 1.0)
	su.draw_rect(r, Color(0.02, 0.05, 0.03, 0.92))
	if picco > 0.01: su.draw_rect(r, Color(POCA, picco * 0.38))   # flash rosso al colpo
	su.draw_rect(r, Color(POCA, 0.35 + picco * 0.65) if picco > 0.01 else Color(KAKI, 0.35), false, 1.0 + picco * 2.0)
	for gx in range(1, 6): su.draw_line(r.position + Vector2(r.size.x * gx / 6.0, 2), r.position + Vector2(r.size.x * gx / 6.0, r.size.y - 2), Color(0.3, 0.8, 0.4, 0.10), 1.0)
	var b := bpm(vita, vita_max, picco); var col := POCA if vita > 0 and vita <= 2 else (Color(1.0, 0.55, 0.25) if b >= 105 else VITA)
	if vita <= 0: col = Color(0.55, 0.30, 0.28)
	var punti := PackedVector2Array(); var passi := 72; var t := Time.get_ticks_msec() / 1000.0
	for i in passi + 1:
		var fx := float(i) / passi
		var y := 0.0 if vita <= 0 else ecg_y(fx * 2.2 - t * b / 60.0 + seme)
		punti.append(r.position + Vector2(fx * r.size.x, r.size.y * (0.58 + y * (0.40 + picco * 0.10))))
	su.draw_polyline(punti, Color(col, 0.35), 4.0, true); su.draw_polyline(punti, col, 2.0, true)


## Simbolo del ruolo, disegnato: fucile, croce, scudo, mirino, chiave, occhio.
static func simbolo_ruolo(su: CanvasItem, ruolo: int, p: Vector2, r: float, col: Color) -> void:
	match ruolo:
		Unit.Role.MEDIC:
			su.draw_rect(Rect2(p - Vector2(r * 0.32, r), Vector2(r * 0.64, r * 2)), col); su.draw_rect(Rect2(p - Vector2(r, r * 0.32), Vector2(r * 2, r * 0.64)), col)
		Unit.Role.HEAVY:
			su.draw_colored_polygon(PackedVector2Array([p + Vector2(-r, -r), p + Vector2(r, -r), p + Vector2(r, r * 0.2), p + Vector2(0, r * 1.15), p + Vector2(-r, r * 0.2)]), col)
		Unit.Role.SNIPER:
			su.draw_arc(p, r * 0.78, 0, TAU, 24, col, r * 0.22, true)
			for d: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]: su.draw_line(p + d * r * 0.55, p + d * r * 1.2, col, r * 0.22, true)
			su.draw_circle(p, r * 0.18, col)
		Unit.Role.ENGINEER:
			su.draw_arc(p + Vector2(-r * 0.45, -r * 0.45), r * 0.55, PI * 0.7, PI * 2.1, 16, col, r * 0.34, true)
			su.draw_line(p + Vector2(-r * 0.2, -r * 0.2), p + Vector2(r, r), col, r * 0.42, true)
		Unit.Role.SCOUT:
			su.draw_arc(p, r, PI * 0.12, PI * 0.88, 20, col, r * 0.2, true); su.draw_arc(p, r, PI * 1.12, PI * 1.88, 20, col, r * 0.2, true)
			su.draw_circle(p, r * 0.34, col)
		Unit.Role.HANDLER, Unit.Role.DOG:   # un'impronta
			su.draw_circle(p + Vector2(0, r * 0.45), r * 0.52, col)
			for d: Vector2 in [Vector2(-0.88, -0.10), Vector2(-0.36, -0.62), Vector2(0.36, -0.62), Vector2(0.88, -0.10)]: su.draw_circle(p + d * r, r * 0.27, col)
		Unit.Role.GRENADIER:   # un colpo da quaranta
			su.draw_colored_polygon(PackedVector2Array([p + Vector2(-r * 0.52, r), p + Vector2(-r * 0.52, r * 0.28), p + Vector2(r * 0.52, r * 0.28), p + Vector2(r * 0.52, r)]), col)
			su.draw_colored_polygon(PackedVector2Array([p + Vector2(-r * 0.52, r * 0.06), p + Vector2(-r * 0.46, -r * 0.45), p + Vector2(-r * 0.2, -r * 0.92), p + Vector2(r * 0.2, -r * 0.92), p + Vector2(r * 0.46, -r * 0.45), p + Vector2(r * 0.52, r * 0.06)]), col)
		Unit.Role.SHADOW:   # due lame in croce
			for s: float in [-1.0, 1.0]:
				su.draw_line(p + Vector2(-s * r * 0.52, r * 0.52), p + Vector2(s * r * 0.95, -r * 0.95), col, r * 0.26, true)
				su.draw_line(p + Vector2(-s * r * 0.86, r * 0.26), p + Vector2(-s * r * 0.26, r * 0.86), col, r * 0.22, true); su.draw_line(p + Vector2(-s * r * 0.6, r * 0.6), p + Vector2(-s * r, r), col, r * 0.36, true)
		Unit.Role.COMMANDER:   # la stella
			var punte := PackedVector2Array(); for i in 10: punte.append(p + Vector2.UP.rotated(i * PI / 5) * r * (1.15 if i % 2 == 0 else 0.48))
			su.draw_colored_polygon(punte, col)
		_:
			su.draw_line(p + Vector2(-r * 1.25, r * 0.55), p + Vector2(r * 1.25, -r * 0.55), col, r * 0.34, true)
			su.draw_line(p + Vector2(-r * 0.1, r * 0.1), p + Vector2(r * 0.25, r * 0.95), col, r * 0.3, true)
			su.draw_line(p + Vector2(r * 0.65, -r * 0.28), p + Vector2(r * 0.9, -r * 0.85), col, r * 0.24, true)


## Placchetta scudo col numero, per la riga bassa della placca operatore.
static func scudo(su: CanvasItem, p: Vector2, r: float, valore: int, luce: Color) -> void:
	var col := AZIONE.lightened(0.2) * luce if valore > 0 else Color(0.30, 0.34, 0.40) * luce
	simbolo_ruolo(su, Unit.Role.HEAVY, p, r, col)
	centro(su, TITOLI, str(valore), p + Vector2(0, r * 0.42), roundi(r * 1.05), Color(0.02, 0.05, 0.10) if valore > 0 else CHIARO * luce, 2)


## Tracciato, battiti e stato, alle coordinate della placca (BASE 300x424, scala k).
static func ecg_bpm(su: CanvasItem, k: float, vita: int, vita_max: int, ruolo: int, picco := 0.0, luce := Color.WHITE) -> void:
	ecg(su, Rect2(Vector2(14, 298) * k, Vector2(196, 52) * k), vita, vita_max, float(ruolo) * 0.37, picco)
	var b := bpm(vita, vita_max, picco); var vivo := vita > 0
	var stato := "A TERRA" if not vivo else ("COLPITO" if picco > 0.35 else ("FERITO" if b >= 105 else "STABILE"))
	var scol := POCA if not vivo or b >= 105 else VITA
	centro(su, TITOLI, str(b) if vivo else "0", Vector2(248, 326) * k, roundi(30 * k), scol * luce, 3)
	# solo lo stato: con "BPM" davanti finiva sul tracciato e fuori dal bordo
	var corpo := roundi(17 * k)
	while largo(PIANO, stato, corpo) > 74 * k and corpo > 6: corpo -= 1
	centro(su, PIANO, stato, Vector2(249, 346) * k, corpo, scol * luce, 3)


## Il riquadro di un operatore, placca radio con ECG (concept C di Nicholas, 24/12): ritratto, numero,
## nome, vita a segmenti, tracciato e BPM, scudo, azioni LED, carte. Dati gia pronti, vale ovunque.
## d: ruolo, squadra, numero, nome, vita, vita_max, scudo, azioni, scelto, sopra, nota, nota_colore,
## carte (colori), carte_max, velo (ha gia agito), finito (azioni finite), giubbotto (round rimasti)
static func operatore(su: CanvasItem, mis: Vector2, d: Dictionary) -> void:
	var k := mis.x / BASE.x; var vivo: bool = d.vita > 0
	var spento: bool = d.get("velo", false) or d.get("finito", false)
	var luce := (Color(0.52, 0.53, 0.55) if spento else Color.WHITE) if vivo else Color(0.34, 0.34, 0.36)
	var r := Rect2(Vector2.ZERO, mis)
	# luce calda sotto la placca scelta, come nel menu radio
	if d.scelto:
		for i in 4: su.draw_rect(Rect2(6 * k, mis.y - 2 * k + i * 3.0 * k, mis.x - 12 * k, 3.0 * k), Color(AMBRA, 0.55 - i * 0.12))
	elif d.sopra:
		su.draw_rect(Rect2(6 * k, mis.y - 2 * k, mis.x - 12 * k, 3.0 * k), Color(CHIARO, 0.30))
	su.draw_rect(r, OLIVA * Color(luce, 1)); su.draw_rect(Rect2(0, 0, mis.x, 5 * k), (AMBRA if d.scelto else SQUADRA[d.squadra]) * luce)
	su.draw_rect(r, (AMBRA if d.scelto else Color(KAKI, 0.75)) * luce, false, maxf(1.0, 2.5 * k))
	for angolo: Vector2 in [Vector2(13, 16), Vector2(287, 16), Vector2(13, 408), Vector2(287, 408)]:
		su.draw_circle(angolo * k, 5.5 * k, Color(0.45, 0.44, 0.38) * luce); su.draw_line(angolo * k - Vector2(4, 0) * k, angolo * k + Vector2(4, 0) * k, Color(0.10, 0.10, 0.09), maxf(1.0, 2.0 * k))
	# ritratto in alto, tagliato sul volto
	var foto := Rect2(Vector2(12, 14) * k, Vector2(276, 178) * k)
	su.draw_texture_rect_region(ritratto(d.ruolo, d.squadra), foto, Rect2(0, 42, 304, 196), luce)
	su.draw_rect(foto, Color(0, 0, 0, 0.65), false, maxf(1.0, 2.0 * k))
	if str(d.numero) != "":
		su.draw_rect(Rect2(Vector2(12, 14) * k, Vector2(46, 46) * k), Color(0, 0, 0, 0.72))
		su.draw_rect(Rect2(Vector2(12, 14) * k, Vector2(46, 46) * k), AMBRA if d.scelto else Color(KAKI, 0.8), false, maxf(1.0, 2.0 * k))
		centro(su, TITOLI, str(d.numero), Vector2(35, 49) * k, roundi(34 * k), AMBRA if d.scelto else CHIARO * luce, 3)
	simbolo_ruolo(su, d.ruolo, Vector2(262, 38) * k, 15 * k, (AMBRA if d.scelto else CHIARO) * luce)
	if d.nota != "":
		var nb := Rect2(Vector2(12, 158) * k, Vector2(276, 34) * k); su.draw_rect(nb, Color(0, 0, 0, 0.68))
		centro(su, TITOLI, d.nota, Vector2(150, 183) * k, roundi(25 * k), d.nota_colore, 3)
	if not vivo:
		su.draw_line(Vector2(14, 16) * k, Vector2(286, 190) * k, Color(POCA, 0.85), maxf(2.0, 7.0 * k), true)
		su.draw_line(Vector2(286, 16) * k, Vector2(14, 190) * k, Color(POCA, 0.85), maxf(2.0, 7.0 * k), true)
	# nome e posto
	var nome: String = d.nome.to_upper(); var corpo := roundi(46 * k)
	while largo(TITOLI, nome, corpo) > 272 * k: corpo -= 1
	centro(su, TITOLI, nome, Vector2(150, 232) * k, corpo, CHIARO * luce)
	centro(su, PIANO, "OPERATORE %s" % str(d.numero) if str(d.numero) != "" else "OPERATORE", Vector2(150, 254) * k, roundi(19 * k), Color(KAKI, 0.95) * luce, 3)
	# vita a segmenti + numero
	var tot: int = maxi(d.vita_max + d.scudo, 1); var giub: int = d.get("giubbotto", 0)
	var passo := 216.0 / (tot + giub * 0.5)
	for i in tot:
		var seg := Rect2(Vector2(14 + i * passo, 264) * k, Vector2(passo - 4, 24) * k)
		su.draw_rect(seg, AZIONE.lightened(0.15) * luce if i >= d.vita_max else (((VITA if d.vita > 2 else POCA) if i < d.vita else SPENTO) * luce))
	if giub > 0:
		su.draw_rect(Rect2(Vector2(14 + tot * passo, 264) * k, Vector2(giub * 0.5 * passo - 4, 24) * k), GIUBBOTTO * luce)
		simbolo_giubbotto(su, Vector2(262, 276) * k, 13 * k)
	else:
		centro(su, TITOLI, "%d/%d" % [maxi(d.vita, 0), d.vita_max], Vector2(262, 285) * k, roundi(24 * k), (POCA if vivo and d.vita <= 2 else CHIARO) * luce, 3)
	# ECG e BPM (in partita li disegna la striscia separata a ogni fotogramma: fluido)
	var picco: float = clampf(float(d.get("ecg_picco", 0.0)), 0.0, 1.0)
	if picco > 0.01: su.draw_rect(r, Color(POCA, picco * 0.55), false, maxf(2.0, 5.0 * k))   # flash placca al colpo
	if not d.get("senza_ecg", false): ecg_bpm(su, k, d.vita, d.vita_max, d.ruolo, picco, luce)
	# riga bassa: scudo, azioni LED, carte in mano
	scudo(su, Vector2(36, 382) * k, 17 * k, d.scudo, luce)
	scrivi(su, PIANO, "SCUDO", Vector2(58, 390) * k, roundi(17 * k), Color(KAKI, 0.95) * luce, 3)
	var pallini := maxi(Unit.MAX_AP, d.azioni)   # tre, se il Comandante gliene ha data una
	for i in pallini:
		var p := Vector2(150 + i * (34 if pallini == Unit.MAX_AP else 25), 382) * k; var acceso: bool = vivo and i < d.azioni
		if acceso: su.draw_circle(p, 13 * k, Color(AMBRA, 0.30))
		su.draw_circle(p, 9 * k, AMBRA * luce if acceso else Color(0.20, 0.20, 0.18) * luce)
		su.draw_arc(p, 9 * k, 0, TAU, 20, Color(KAKI, 0.8) * luce, maxf(1.0, 1.6 * k), true)
	for i in d.carte_max:
		var q := Rect2(Vector2(222 + i * 17, 364) * k, Vector2(14, 34) * k)
		if i < d.carte.size(): su.draw_rect(q, d.carte[i] * luce); su.draw_rect(q, Color(0, 0, 0, 0.7), false, 1)
		elif vivo: su.draw_rect(q, Color(0, 0, 0, 0.4)); su.draw_rect(q, Color(KAKI, 0.35), false, 1)
	if spento and vivo and d.nota == "":
		centro(su, TITOLI, "ESAURITO", Vector2(150, 183) * k, roundi(25 * k), Color(CHIARO, 0.85), 3)
