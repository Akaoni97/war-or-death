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
const SQUADRA := [Color(0.40, 0.68, 1.0), Color(1.0, 0.40, 0.28)]
const FILE := {Unit.Role.ASSAULT: "assalto", Unit.Role.MEDIC: "medico", Unit.Role.HEAVY: "pesante", Unit.Role.SNIPER: "cecchino", Unit.Role.ENGINEER: "genio", Unit.Role.SCOUT: "esploratore"}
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


## Fascia scura con gli angoli tagliati e una riga di colore in basso. taglio: quanto sono inclinati i lati.
static func fascia(su: CanvasItem, r: Rect2, c: Color, taglio := 14.0, fondo := FONDO) -> void:
	var q := PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), Vector2(r.end.x - taglio, r.end.y), Vector2(r.position.x + taglio, r.end.y)])
	su.draw_colored_polygon(q, fondo); q.append(q[0]); su.draw_polyline(q, Color(0.42, 0.45, 0.48, 0.55), 1.0, true)
	su.draw_line(Vector2(r.position.x + taglio, r.end.y - 1.5), Vector2(r.end.x - taglio, r.end.y - 1.5), c, 3.0)


## Linea che svanisce da a verso b.
static func sfuma(su: CanvasItem, a: Vector2, b: Vector2, c: Color, mezza := 1.0) -> void:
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


## Il riquadro di un operatore: ritratto, nome, vita, azioni. Dati gia pronti, cosi vale per la partita base e per quella con le carte.
## d: ruolo, squadra, numero, nome, vita, vita_max, scudo, azioni, scelto, sopra, nota, nota_colore, carte (colori), carte_max, velo (facoltativo: ha gia agito), giubbotto (facoltativo: round rimasti)
static func operatore(su: CanvasItem, mis: Vector2, d: Dictionary) -> void:
	var k := mis.x / BASE.x; var vivo: bool = d.vita > 0; var luce := (Color(0.45, 0.46, 0.5) if d.get("velo", false) else Color.WHITE) if vivo else Color(0.32, 0.33, 0.36); var c: Color = SQUADRA[d.squadra] * luce; var r := Rect2(Vector2.ZERO, mis)
	if d.scelto: bagliore(su, r, SQUADRA[d.squadra], 0.8)
	elif d.sopra: bagliore(su, r, CHIARO, 0.35)
	su.draw_texture_rect(ritratto(d.ruolo, d.squadra), Rect2(Vector2(7, 7) * k, Vector2(286, 410) * k), false, luce); su.draw_texture_rect(CORNICE, r, false, luce)
	su.draw_rect(Rect2(8 * k, mis.y - 12 * k, 284 * k, 6 * k), c)
	# tasto da premere, azioni rimaste
	if str(d.numero) != "": su.draw_rect(Rect2(8 * k, 8 * k, 50 * k, 50 * k), Color(0, 0, 0, 0.62)); centro(su, TITOLI, str(d.numero), Vector2(33, 47) * k, roundi(38 * k), CHIARO if d.scelto else GRIGIO, 3)
	if vivo: for i in Unit.MAX_AP: tacca(su, Rect2(Vector2(252 - i * 46, 18) * k, Vector2(40, 22) * k), AZIONE if i < d.azioni else Color(0, 0, 0, 0.62))
	# carte in mano: una linguetta per carta, col colore del tipo
	for i in d.carte_max:
		var q := Rect2(Vector2(262, 56 + i * 38) * k, Vector2(24, 32) * k)
		if i < d.carte.size(): su.draw_rect(q, d.carte[i] * luce); su.draw_rect(q, Color(0, 0, 0, 0.7), false, 1)
		elif vivo: su.draw_rect(q, Color(0, 0, 0, 0.4)); su.draw_rect(q, Color(0.6, 0.65, 0.7, 0.35), false, 1)
	var nome: String = d.nome.to_upper(); var corpo := roundi(50 * k)
	while largo(TITOLI, nome, corpo) > 268 * k: corpo -= 1
	centro(su, TITOLI, nome, Vector2(150, 306) * k, corpo, CHIARO * luce)
	if d.nota != "" : centro(su, PIANO, d.nota, Vector2(150, 392) * k, roundi(32 * k), d.nota_colore, 4)
	if not vivo: return
	var tot: int = maxi(d.vita_max + d.scudo, 1); var giub: int = d.get("giubbotto", 0); var passo := 268.0 / (tot + giub * 0.5); var su_y := 326 if d.nota != "" else 338
	for i in tot: su.draw_rect(Rect2(Vector2(16 + i * passo, su_y) * k, Vector2(passo - 5, 28) * k), AZIONE.lightened(0.15) if i >= d.vita_max else ((VITA if d.vita > 2 else POCA) if i < d.vita else SPENTO))
	# giubbotto: una barra blu in coda alla vita, lunga mezza tacca per round rimasto
	if giub > 0: su.draw_rect(Rect2(Vector2(16 + tot * passo, su_y) * k, Vector2(giub * 0.5 * passo - 5, 28) * k), GIUBBOTTO); simbolo_giubbotto(su, Vector2(38, 94) * k, 27 * k)
