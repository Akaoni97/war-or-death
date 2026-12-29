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
const GUNMETAL := Color(0.075, 0.085, 0.09, 0.97)
const OTTONE := Color(0.72, 0.55, 0.28)
const KAKI := Color(0.62, 0.58, 0.42)
const SQUADRA := [Color(0.40, 0.68, 1.0), Color(1.0, 0.40, 0.28)]
const FILE := {Unit.Role.ASSAULT: "assalto", Unit.Role.MEDIC: "medico", Unit.Role.HEAVY: "pesante", Unit.Role.SNIPER: "cecchino", Unit.Role.ENGINEER: "genio", Unit.Role.SCOUT: "esploratore", Unit.Role.HANDLER: "cinofilo", Unit.Role.GRENADIER: "granatiere", Unit.Role.SHADOW: "ombra", Unit.Role.COMMANDER: "comandante", Unit.Role.BREACHER: "guastatore", Unit.Role.FIELD_MEDIC: "medico_tattico", Unit.Role.RESCUER: "soccorritore"}
static var _ritratti := {}
static var _placche := {}   # disegni HUD gia fatti, riusati come texture (FPS: niente migliaia di tratti a ogni ridisegno)
static var _placche_ordine: Array = []
static var PIANO: Font = ThemeDB.fallback_font   # testo corrente


## Restano in memoria: chi disegna non tiene la texture, e senza questo elenco il riquadro sarebbe bianco.
static func ritratto(ruolo: int, squadra: int) -> Texture2D:
	var n := "res://operatori/ritratti/%s_%s.jpg" % [FILE[ruolo], ["blu", "rosso"][squadra]]
	if not _ritratti.has(n): _ritratti[n] = load(n)
	return _ritratti[n]


static func scrivi(su: CanvasItem, f: Font, s: String, p: Vector2, corpo: int, col: Color, bordo := 5) -> void:
	s = Lingua.t(s)
	su.draw_string_outline(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, corpo, bordo, Color(0, 0, 0, 0.6 * col.a)); su.draw_string(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, corpo, col)


static func largo(f: Font, s: String, corpo: int) -> float: return f.get_string_size(Lingua.t(s), HORIZONTAL_ALIGNMENT_LEFT, -1, corpo).x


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


## Vite da placca militare: testa, incavo e taglio, ruotato sempre uguale (niente tremolii).
static func rivetto(su: CanvasItem, p: Vector2, raggio: float, luce := Color.WHITE, seme := 0.0) -> void:
	su.draw_circle(p + Vector2(0, raggio * 0.22), raggio, Color(0, 0, 0, 0.55 * luce.a), true, -1, true)
	su.draw_circle(p, raggio, Color(0.46, 0.45, 0.39) * luce, true, -1, true)
	su.draw_circle(p - Vector2(raggio * 0.28, raggio * 0.28), raggio * 0.42, Color(0.78, 0.76, 0.66, 0.75) * luce, true, -1, true)
	var d := Vector2.RIGHT.rotated(seme) * raggio * 0.72
	su.draw_line(p - d, p + d, Color(0.08, 0.08, 0.07, 0.92 * luce.a), maxf(1.0, raggio * 0.34), true)
	su.draw_arc(p, raggio, 0, TAU, 18, Color(0.12, 0.12, 0.10, 0.8 * luce.a), 1.0, true)


## Griglia di aerazione da radio: fessure incavate, solo ai bordi dove non c'e testo.
static func ventole(su: CanvasItem, p: Vector2, quante: int, passo: float, lunga: float, col: Color) -> void:
	for i in quante:
		var x := p.x + i * passo
		su.draw_line(Vector2(x, p.y), Vector2(x - lunga * 0.22, p.y + lunga), Color(0, 0, 0, 0.62 * col.a), 2.2, true)
		su.draw_line(Vector2(x + 1.4, p.y), Vector2(x - lunga * 0.22 + 1.4, p.y + lunga), Color(col, 0.28 * col.a), 1.0, true)


## Cache dei disegni pesanti dell'HUD (placche operatore e fasce, dettagli esplosi
## di Nicholas): la prima volta si disegna tutto in una texture, poi a ogni
## ridisegno si incolla quella. Stesso disegno identico, ma il ridisegno a
## 11 fotogrammi al secondo non costa piu migliaia di tratti sulla grafica
## integrata (calo FPS da v0.101 segnalato da OpenBot).
static func _incolla(su: CanvasItem, chiave: String, mis: Vector2, disegna: Callable, dove := Vector2.ZERO) -> bool:
	var e: Dictionary = _placche.get(chiave, {})
	if not e.is_empty() and is_instance_valid(e.vista) and e.pronta:
		su.draw_texture(e.vista.get_texture(), dove); return true
	if e.is_empty() and su.is_inside_tree() and mis.x >= 8.0 and mis.y >= 8.0:
		var vista := SubViewport.new(); vista.size = Vector2i(mis.ceil()); vista.transparent_bg = true; vista.disable_3d = true
		vista.render_target_update_mode = SubViewport.UPDATE_ONCE
		var tela := Control.new(); tela.size = mis; tela.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tela.draw.connect(func() -> void: disegna.call(tela))
		vista.add_child(tela)
		var voce := {vista = vista, pronta = false}
		_placche[chiave] = voce; _placche_ordine.append(chiave)
		while _placche_ordine.size() > 48:
			var vecchia: String = _placche_ordine.pop_front(); var v: Dictionary = _placche.get(vecchia, {})
			if not v.is_empty() and is_instance_valid(v.vista): v.vista.queue_free()
			_placche.erase(vecchia)
		su.add_child.call_deferred(vista)
		# Appena la placca in cache e pronta, il proprietario si ridisegna da
		# solo: senza, restava il disegno diretto da migliaia di tratti a ogni
		# fotogramma e SCEGLI LA SQUADRA si inchiodava all'apertura (28/12).
		var segna := func() -> void:
			if voce.pronta: return
			voce.pronta = true
			if is_instance_valid(su): su.queue_redraw()
		RenderingServer.frame_post_draw.connect(segna, CONNECT_ONE_SHOT)
		# In headless frame_post_draw non arriva: due fotogrammi dopo la cache
		# e comunque pronta, e le prove non restano col disegno diretto.
		var albero := su.get_tree()
		albero.process_frame.connect(func() -> void:
			albero.process_frame.connect(segna, CONNECT_ONE_SHOT), CONNECT_ONE_SHOT)
	return false


static func fascia(su: CanvasItem, r: Rect2, c: Color, taglio := 14.0, fondo := FONDO, ventole_si := true) -> void:
	var chiave := "fascia|%s|%s|%s|%s|%s" % [r.size, c, taglio, fondo, ventole_si]
	if _incolla(su, chiave, r.size, func(tela: CanvasItem) -> void: _fascia_disegna(tela, Rect2(Vector2.ZERO, r.size), c, taglio, fondo, ventole_si), r.position): return
	_fascia_disegna(su, r, c, taglio, fondo, ventole_si)


static func operatore(su: CanvasItem, mis: Vector2, d: Dictionary) -> void:
	var fermo := d.duplicate(); fermo.ecg_picco = 0.0   # il flash del colpo si disegna sopra, non entra nella cache
	var chiave := "operatore|%s|%s" % [mis, fermo]
	if _incolla(su, chiave, mis, func(tela: CanvasItem) -> void: _operatore_disegna(tela, mis, fermo)):
		var picco: float = clampf(float(d.get("ecg_picco", 0.0)), 0.0, 1.0)
		if picco > 0.01: su.draw_rect(Rect2(Vector2.ZERO, mis), Color(POCA, picco * 0.55), false, maxf(2.0, 5.0 * mis.x / BASE.x))
		return
	_operatore_disegna(su, mis, d)


## Fascia-placca militare B (Nicholas 25/12): gunmetal/oliva vissuto, viti, ventole, LED,
## tacche stencil e riga di colore in basso. Stessa misura di prima: dettagli ai bordi,
## centro libero per il testo, scena non coperta piu di prima.
static func _fascia_disegna(su: CanvasItem, r: Rect2, c: Color, taglio := 14.0, fondo := FONDO, ventole_si := true) -> void:
	var q := PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), Vector2(r.end.x - taglio, r.end.y), Vector2(r.position.x + taglio, r.end.y)])
	# metallo con luce dall'alto: chiaro in testa, scuro in fondo
	su.draw_polygon(q, PackedColorArray([fondo.lightened(0.16), fondo.lightened(0.10), fondo.darkened(0.22), fondo.darkened(0.30)]))
	# scanline deboli da vetro radio, solo se la placca e abbastanza alta
	if r.size.y >= 34.0:
		# una sola chiamata per tutte le scanline: stesso disegno, meno lavoro a ogni ridisegno HUD
		var scan := PackedVector2Array(); var y := r.position.y + 7.0
		while y < r.end.y - 6.0:
			scan.append(Vector2(r.position.x + taglio * (y - r.position.y) / r.size.y + 4, y)); scan.append(Vector2(r.end.x - taglio * (y - r.position.y) / r.size.y - 4, y)); y += 5.0
		su.draw_multiline(scan, Color(1, 1, 1, 0.028), 1.0)
	# graffi e usura deterministici: stessi segni a ogni ridisegno
	if r.size.x >= 90.0 and r.size.y >= 30.0:
		for i in 5:
			var fx := 0.14 + 0.18 * i + 0.05 * sin(r.size.x * 0.37 + i * 2.1)
			var fy := 0.22 + 0.55 * fposmod(sin(r.size.y * 1.7 + i * 3.3) * 7.0, 1.0)
			var a := r.position + Vector2(r.size.x * fx, r.size.y * fy)
			su.draw_line(a, a + Vector2(9.0 + 7.0 * fposmod(i * 0.37, 1.0), 1.5), Color(0.85, 0.82, 0.70, 0.10), 1.0, true)
	var bordo := q.duplicate(); bordo.append(bordo[0])
	su.draw_polyline(bordo, Color(0.05, 0.055, 0.05, 0.9), 2.6, true)
	su.draw_polyline(bordo, Color(OTTONE, 0.55), 1.1, true)
	# cornice interna incavata
	var t2 := taglio * 0.82
	var qi := PackedVector2Array([r.position + Vector2(3, 3), Vector2(r.end.x - 3, r.position.y + 3), Vector2(r.end.x - t2 - 2, r.end.y - 3), Vector2(r.position.x + t2 + 2, r.end.y - 3), r.position + Vector2(3, 3)])
	su.draw_polyline(qi, Color(1, 1, 1, 0.10), 1.0, true)
	su.draw_line(r.position + Vector2(2, 1.5), Vector2(r.end.x - 2, r.position.y + 1.5), Color(1, 0.95, 0.82, 0.30), 1.6, true)
	# Binari laterali e angoli rinforzati: dettaglio esploso, ma solo sul perimetro.
	# Il centro resta pulito: nomi e lettere tasto non devono mai stare sotto tacche o viti.
	for lato in ([-1.0, 1.0] if r.size.x >= 150.0 else []):
		var bx := r.position.x + taglio * 0.55 + 3.0 if lato < 0.0 else r.end.x - taglio * 0.55 - 3.0
		su.draw_line(Vector2(bx, r.position.y + 6), Vector2(bx - lato * taglio * 0.55, r.end.y - 7), Color(OTTONE, 0.42), 1.4, true)
		for i in 3:
			var fy := 0.28 + i * 0.22
			var p := Vector2(lerpf(bx, bx - lato * taglio * 0.55, fy), lerpf(r.position.y + 6, r.end.y - 7, fy))
			su.draw_circle(p, 1.7, Color(c, 0.72), true, -1, true)
			su.draw_circle(p - Vector2(0.5, 0.5), 0.6, Color(1, 1, 1, 0.65), true, -1, true)
	# striscia hazard discreta in testa, fuori dalla zona testo
	if r.size.x >= 170.0 and r.size.y >= 42.0:
		var hz := PackedVector2Array(); var hx := r.position.x + taglio + 18.0
		while hx < r.end.x - taglio - 24.0:
			hz.append(Vector2(hx, r.position.y + 5.5)); hz.append(Vector2(hx + 5.0, r.position.y + 2.5)); hx += 13.0
		su.draw_multiline(hz, Color(c, 0.34), 2.0, true)
	# viti piccole agli angoli estremi; in basso stanno sotto la riga del tasto, ai lati
	if r.size.y >= 30.0 and r.size.x >= 110.0:
		var vr := clampf(r.size.y * 0.065, 2.2, 3.8)
		rivetto(su, r.position + Vector2(taglio * 0.38 + 5, 7), vr, Color.WHITE, 0.6)
		rivetto(su, Vector2(r.end.x - taglio * 0.38 - 5, r.position.y + 7), vr, Color.WHITE, 2.2)
		rivetto(su, Vector2(r.position.x + taglio + 6, r.end.y - 6), vr, Color.WHITE, 1.4)
		rivetto(su, Vector2(r.end.x - taglio - 6, r.end.y - 6), vr, Color.WHITE, 2.9)
	if ventole_si and r.size.x >= 240.0 and r.size.y >= 52.0:
		ventole(su, r.position + Vector2(taglio + 13, 11), 4, 6.0, minf(16.0, r.size.y - 28.0), KAKI)
		ventole(su, Vector2(r.end.x - taglio - 33, r.position.y + 11), 4, 6.0, minf(16.0, r.size.y - 28.0), KAKI)
	# LED di stato in alto a sinistra, acceso col colore della placca
	if r.size.y >= 42.0 and r.size.x >= 150.0:
		var led := r.position + Vector2(taglio * 0.38 + 16, 7)
		su.draw_circle(led, 5.0, Color(c, 0.22), true, -1, true)
		su.draw_circle(led, 2.5, Color(c, 0.95), true, -1, true)
		su.draw_circle(led - Vector2(0.8, 0.8), 0.9, Color(1, 1, 1, 0.85), true, -1, true)
	# riga di colore in basso: segmentata ai lati, libera al centro dove sta la lettera tasto.
	# Niente tacche sopra il testo (Nicholas 26/12: il 2 e le lettere erano tagliati).
	var centro_x := (r.position.x + r.end.x) * 0.5
	var libero := minf(54.0, r.size.x * 0.30)
	su.draw_line(Vector2(r.position.x + taglio, r.end.y - 3.2), Vector2(centro_x - libero, r.end.y - 3.2), Color(c, 0.30), 4.0, true)
	su.draw_line(Vector2(centro_x + libero, r.end.y - 3.2), Vector2(r.end.x - taglio, r.end.y - 3.2), Color(c, 0.30), 4.0, true)
	su.draw_line(Vector2(r.position.x + taglio, r.end.y - 1.8), Vector2(centro_x - libero, r.end.y - 1.8), c, 2.4, true)
	su.draw_line(Vector2(centro_x + libero, r.end.y - 1.8), Vector2(r.end.x - taglio, r.end.y - 1.8), c, 2.4, true)
	su.draw_line(Vector2(centro_x - libero + 6, r.end.y - 1.8), Vector2(centro_x + libero - 6, r.end.y - 1.8), Color(c, 0.38), 1.2, true)
	if r.size.x >= 190.0 and r.size.y >= 64.0:
		for i in 4:
			var x1 := r.position.x + taglio + 16.0 + i * 22.0
			var x2 := r.end.x - taglio - 16.0 - i * 22.0
			su.draw_line(Vector2(x1, r.end.y - 9.0), Vector2(x1, r.end.y - 6.0), Color(c, 0.55), 1.6, true)
			su.draw_line(Vector2(x2, r.end.y - 9.0), Vector2(x2, r.end.y - 6.0), Color(c, 0.55), 1.6, true)


## Linea che svanisce da a verso b.
static func sfuma(su: CanvasItem, a: Vector2, b: Vector2, c: Color, mezza := 1.0) -> void:
	if a.distance_squared_to(b) < 0.01: return   # appena nata e lunga zero: Godot non sa disegnarla e scrive un errore
	var h := Vector2(0, mezza); su.draw_polygon(PackedVector2Array([a - h, b - h, b + h, a + h]), PackedColorArray([c, Color(c, 0), Color(c, 0), c]))


static func bagliore(su: CanvasItem, r: Rect2, c: Color, forza: float) -> void: for i in 4: su.draw_rect(r.grow(1 + i * 1.5), Color(c, forza * (1.0 - i * 0.24)), false, 1.8)


static func scatola(fondo: Color, bordo: Color, basso := 3) -> StyleBoxFlat:
	var s := StyleBoxFlat.new(); s.bg_color = fondo; s.border_color = bordo; s.set_border_width_all(1); s.border_width_bottom = basso; s.set_corner_radius_all(2); s.content_margin_left = 16; s.content_margin_right = 16; s.content_margin_top = 8; s.content_margin_bottom = 8; s.anti_aliasing = true
	s.shadow_color = Color(0, 0, 0, 0.55); s.shadow_size = 4; s.shadow_offset = Vector2(0, 2); return s


## Colori di bottoni e scelte per i pannelli: si assegna a un nodo e vale per tutto cio che contiene.
static func tema() -> Theme:
	var t := Theme.new(); var riposo := scatola(Color(0.085, 0.095, 0.075, 0.97), Color(OTTONE, 0.55)); var sopra := scatola(Color(0.14, 0.15, 0.11, 0.98), AMBRA); var giu := scatola(Color(0.22, 0.16, 0.07, 1), AMBRA); var no := scatola(Color(0.05, 0.055, 0.05, 0.85), Color(0.22, 0.22, 0.19))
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
	su.draw_rect(r, Color(0.02, 0.05, 0.03, 0.94))
	if picco > 0.01: su.draw_rect(r, Color(POCA, picco * 0.38))   # flash rosso al colpo
	su.draw_rect(r, Color(POCA, 0.35 + picco * 0.65) if picco > 0.01 else Color(OTTONE, 0.55), false, 1.0 + picco * 2.0)
	su.draw_rect(r.grow(-2.5), Color(0.35, 0.95, 0.50, 0.16), false, 1.0)
	var griglia_debole := PackedVector2Array(); var griglia_forte := PackedVector2Array()
	for gx in range(1, 12):
		var punti := griglia_forte if gx % 3 == 0 else griglia_debole
		punti.append(r.position + Vector2(r.size.x * gx / 12.0, 2)); punti.append(r.position + Vector2(r.size.x * gx / 12.0, r.size.y - 2))
		if gx % 3 == 0: griglia_forte = punti
		else: griglia_debole = punti
	for gy in range(1, 4): griglia_debole.append(r.position + Vector2(2, r.size.y * gy / 4.0)); griglia_debole.append(r.position + Vector2(r.size.x - 2, r.size.y * gy / 4.0))
	su.draw_multiline(griglia_debole, Color(0.3, 0.8, 0.4, 0.06), 1.0); su.draw_multiline(griglia_forte, Color(0.3, 0.8, 0.4, 0.13), 1.0)
	# angoli da mirino sul vetro ECG
	for a: Vector2 in [r.position, Vector2(r.end.x, r.position.y), Vector2(r.position.x, r.end.y), r.end]:
		var sx := 1.0 if a.x == r.position.x else -1.0; var sy := 1.0 if a.y == r.position.y else -1.0
		su.draw_line(a + Vector2(sx * 1, sy * 1), a + Vector2(sx * 8, sy * 1), Color(AMBRA, 0.75), 1.6, true)
		su.draw_line(a + Vector2(sx * 1, sy * 1), a + Vector2(sx * 1, sy * 8), Color(AMBRA, 0.75), 1.6, true)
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
		Unit.Role.FIELD_MEDIC:   # la croce dentro il suo punto
			su.draw_rect(Rect2(p - Vector2(r, r) * 1.05, Vector2(r, r) * 2.1), col, false, maxf(1.0, r * 0.22))
			su.draw_rect(Rect2(p - Vector2(r * 0.18, r * 0.62), Vector2(r * 0.36, r * 1.24)), col); su.draw_rect(Rect2(p - Vector2(r * 0.62, r * 0.18), Vector2(r * 1.24, r * 0.36)), col)
		Unit.Role.RESCUER:   # la croce nel cerchio
			su.draw_arc(p, r * 1.05, 0, TAU, 28, col, maxf(1.0, r * 0.22), true)
			su.draw_rect(Rect2(p - Vector2(r * 0.18, r * 0.62), Vector2(r * 0.36, r * 1.24)), col); su.draw_rect(Rect2(p - Vector2(r * 0.62, r * 0.18), Vector2(r * 1.24, r * 0.36)), col)
		Unit.Role.BREACHER:   # un muro col buco
			for q: Array in [[-1.0, -0.95, 0.9], [0.1, -0.95, 0.9], [-1.0, -0.27, 0.5], [0.5, -0.27, 0.5], [-1.0, 0.41, 0.36], [0.64, 0.41, 0.36]]: su.draw_rect(Rect2(p + Vector2(q[0], q[1]) * r, Vector2(q[2], 0.54) * r), col)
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
static func _operatore_disegna(su: CanvasItem, mis: Vector2, d: Dictionary) -> void:
	var k := mis.x / BASE.x; var vivo: bool = d.vita > 0
	var spento: bool = d.get("velo", false) or d.get("finito", false)
	var luce := (Color(0.52, 0.53, 0.55) if spento else Color.WHITE) if vivo else Color(0.34, 0.34, 0.36)
	var r := Rect2(Vector2.ZERO, mis)
	# luce calda sotto la placca scelta, come nel menu radio
	if d.scelto:
		for i in 4: su.draw_rect(Rect2(6 * k, mis.y - 2 * k + i * 3.0 * k, mis.x - 12 * k, 3.0 * k), Color(AMBRA, 0.55 - i * 0.12))
	elif d.sopra:
		su.draw_rect(Rect2(6 * k, mis.y - 2 * k, mis.x - 12 * k, 3.0 * k), Color(CHIARO, 0.30))
	# corpo placca B: gunmetal sopra, oliva sotto, stessa misura di prima
	su.draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(mis.x, 0), mis, Vector2(0, mis.y)]), PackedColorArray([GUNMETAL.lightened(0.22) * luce, GUNMETAL.lightened(0.12) * luce, OLIVA.darkened(0.25) * luce, OLIVA * luce]))
	var scan_placca := PackedVector2Array()
	for i in 7: scan_placca.append(Vector2(4 * k, (210 + i * 30) * k)); scan_placca.append(Vector2(mis.x - 4 * k, (210 + i * 30) * k))
	su.draw_multiline(scan_placca, Color(1, 1, 1, 0.025 * luce.a), 1.0)
	su.draw_rect(Rect2(0, 0, mis.x, 6 * k), (AMBRA if d.scelto else SQUADRA[d.squadra]) * luce)
	su.draw_rect(Rect2(0, mis.y - 5 * k, mis.x, 5 * k), Color(AMBRA if d.scelto else OTTONE, 0.85) * luce)
	su.draw_rect(r, (AMBRA if d.scelto else Color(OTTONE, 0.80)) * luce, false, maxf(1.0, 2.5 * k))
	su.draw_rect(r.grow(-4.5 * k), Color(1, 1, 1, 0.10 * luce.a), false, 1.0)
	# angoli rinforzati, viti vere, ventole laterali e stencil di serie
	for a: Vector2 in [Vector2(2, 2), Vector2(298, 2), Vector2(2, 422), Vector2(298, 422)]:
		var sx := 1.0 if a.x < 150 else -1.0; var sy := 1.0 if a.y < 212 else -1.0
		su.draw_line(a * k, (a + Vector2(sx * 26, 0)) * k, Color(AMBRA if d.scelto else OTTONE, 0.9) * luce, maxf(1.5, 4.0 * k), true)
		su.draw_line(a * k, (a + Vector2(0, sy * 26)) * k, Color(AMBRA if d.scelto else OTTONE, 0.9) * luce, maxf(1.5, 4.0 * k), true)
	var semi := [0.5, 2.1, 1.3, 2.8]
	for i in 4:
		var angolo: Vector2 = [Vector2(14, 17), Vector2(286, 17), Vector2(14, 407), Vector2(286, 407)][i]
		rivetto(su, angolo * k, 6.0 * k, luce, semi[i])
	# binari laterali con LED e tacche: dettaglio sul perimetro, mai sopra nome/ECG
	for lato_x in [5.0, 295.0]:
		su.draw_line(Vector2(lato_x, 34) * k, Vector2(lato_x, 390) * k, Color(OTTONE, 0.38) * luce, maxf(1.0, 1.6 * k), true)
		for i in 9:
			var py := (52 + i * 40) * k
			su.draw_line(Vector2(lato_x - 3, py / k) * k, Vector2(lato_x + 3, py / k) * k, Color(KAKI, 0.45) * luce, maxf(1.0, 1.4 * k), true)
			if i % 3 == 0: su.draw_circle(Vector2(lato_x, py / k + 12) * k, 2.4 * k, Color(AMBRA if d.scelto else KAKI, 0.75) * luce, true, -1, true)
	# hazard in testa sotto la banda squadra
	var hz_placca := PackedVector2Array()
	for i in 12: hz_placca.append(Vector2((18 + i * 23) * k, 10 * k)); hz_placca.append(Vector2((26 + i * 23) * k, 6 * k))
	su.draw_multiline(hz_placca, Color(AMBRA if d.scelto else OTTONE, 0.40) * luce, maxf(1.0, 2.0 * k), true)
	# ritratto in alto, tagliato sul volto, vetro con scanline e cornice doppia
	var foto := Rect2(Vector2(12, 14) * k, Vector2(276, 178) * k)
	su.draw_texture_rect_region(ritratto(d.ruolo, d.squadra), foto, Rect2(0, 42, 304, 196), luce)
	var scan_foto := PackedVector2Array()
	for i in 9: scan_foto.append(foto.position + Vector2(0, (10 + i * 19) * k)); scan_foto.append(foto.position + Vector2(foto.size.x, (10 + i * 19) * k))
	su.draw_multiline(scan_foto, Color(0, 0, 0, 0.10), 1.0)
	su.draw_rect(foto, Color(0, 0, 0, 0.75), false, maxf(1.0, 3.0 * k))
	su.draw_rect(foto.grow(-3.5 * k), Color(OTTONE, 0.55) * luce, false, 1.0)
	su.draw_line(foto.position + Vector2(8 * k, 2 * k), foto.position + Vector2(120 * k, 2 * k), Color(1, 1, 1, 0.28 * luce.a), maxf(1.0, 2.0 * k), true)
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
	# nome e posto su banda incavata con tacche
	var banda := Rect2(Vector2(10, 196) * k, Vector2(280, 64) * k)
	su.draw_rect(banda, Color(0.03, 0.04, 0.035, 0.72) * luce); su.draw_rect(banda, Color(OTTONE, 0.38) * luce, false, 1.0)
	su.draw_rect(banda.grow(-3.0 * k), Color(1, 1, 1, 0.07 * luce.a), false, 1.0)
	var tacche := PackedVector2Array()
	for i in 11: tacche.append(Vector2(22 + i * 26, 198) * k); tacche.append(Vector2(22 + i * 26, 204) * k)
	su.draw_multiline(tacche, Color(AMBRA if d.scelto else KAKI, 0.5) * luce, 1.4 * k, true)
	rivetto(su, Vector2(18, 204) * k, 3.4 * k, luce, 0.9); rivetto(su, Vector2(282, 204) * k, 3.4 * k, luce, 2.4)
	scrivi(su, PIANO, "WD-%s" % str(d.numero), Vector2(16, 256) * k, roundi(11 * k), Color(KAKI, 0.62) * luce, 2)
	scrivi(su, PIANO, "CH-87.6", Vector2(244, 256) * k, roundi(11 * k), Color(KAKI, 0.62) * luce, 2)
	var nome: String = d.nome.to_upper(); var corpo := roundi(46 * k)
	while largo(TITOLI, nome, corpo) > 272 * k: corpo -= 1
	centro(su, TITOLI, nome, Vector2(150, 232) * k, corpo, CHIARO * luce)
	centro(su, PIANO, "OPERATORE %s" % str(d.numero) if str(d.numero) != "" else "OPERATORE", Vector2(150, 254) * k, roundi(19 * k), Color(KAKI, 0.95) * luce, 3)
	# vita a segmenti + numero
	var tot: int = maxi(d.vita_max + d.scudo, 1); var giub: int = d.get("giubbotto", 0)
	var passo := 216.0 / (tot + giub * 0.5)
	su.draw_rect(Rect2(Vector2(10, 260) * k, Vector2(280, 32) * k), Color(0, 0, 0, 0.45) * luce)
	su.draw_rect(Rect2(Vector2(10, 260) * k, Vector2(280, 32) * k), Color(OTTONE, 0.35) * luce, false, 1.0)
	for i in tot:
		var seg := Rect2(Vector2(14 + i * passo, 264) * k, Vector2(passo - 4, 24) * k)
		var scol2: Color = AZIONE.lightened(0.15) * luce if i >= d.vita_max else (((VITA if d.vita > 2 else POCA) if i < d.vita else SPENTO) * luce)
		su.draw_polygon(PackedVector2Array([seg.position, Vector2(seg.end.x, seg.position.y), seg.end, Vector2(seg.position.x, seg.end.y)]), PackedColorArray([scol2.lightened(0.35), scol2.lightened(0.20), scol2.darkened(0.30), scol2.darkened(0.42)]))
		su.draw_rect(seg, Color(0, 0, 0, 0.65), false, 1.0)
		su.draw_line(seg.position + Vector2(2 * k, 3 * k), Vector2(seg.end.x - 2 * k, seg.position.y + 3 * k), Color(1, 1, 1, 0.35 * luce.a), maxf(1.0, 2.0 * k), true)
	if giub > 0:
		su.draw_rect(Rect2(Vector2(14 + tot * passo, 264) * k, Vector2(giub * 0.5 * passo - 4, 24) * k), GIUBBOTTO * luce)
		simbolo_giubbotto(su, Vector2(262, 276) * k, 13 * k)
	else:
		centro(su, TITOLI, "%d/%d" % [maxi(d.vita, 0), d.vita_max], Vector2(262, 285) * k, roundi(24 * k), (POCA if vivo and d.vita <= 2 else CHIARO) * luce, 3)
	# ECG e BPM (in partita li disegna la striscia separata a ogni fotogramma: fluido)
	var picco: float = clampf(float(d.get("ecg_picco", 0.0)), 0.0, 1.0)
	if picco > 0.01: su.draw_rect(r, Color(POCA, picco * 0.55), false, maxf(2.0, 5.0 * k))   # flash placca al colpo
	if not d.get("senza_ecg", false): ecg_bpm(su, k, d.vita, d.vita_max, d.ruolo, picco, luce)
	# riga bassa: scudo, azioni LED, carte in mano, su striscia hardware
	var bassa := Rect2(Vector2(10, 356) * k, Vector2(280, 52) * k)
	su.draw_rect(bassa, Color(0.03, 0.04, 0.035, 0.66) * luce); su.draw_rect(bassa, Color(OTTONE, 0.38) * luce, false, 1.0)
	su.draw_rect(bassa.grow(-3.0 * k), Color(1, 1, 1, 0.07 * luce.a), false, 1.0)
	rivetto(su, Vector2(18, 364) * k, 3.2 * k, luce, 1.1); rivetto(su, Vector2(282, 364) * k, 3.2 * k, luce, 2.7)
	rivetto(su, Vector2(18, 400) * k, 3.2 * k, luce, 0.4); rivetto(su, Vector2(282, 400) * k, 3.2 * k, luce, 1.9)
	scrivi(su, PIANO, "AZIONI", Vector2(132, 370) * k, roundi(12 * k), Color(KAKI, 0.85) * luce, 2)
	scudo(su, Vector2(36, 382) * k, 17 * k, d.scudo, luce)
	scrivi(su, PIANO, "SCUDO", Vector2(58, 390) * k, roundi(17 * k), Color(KAKI, 0.95) * luce, 3)
	var pallini := maxi(Unit.MAX_AP, d.azioni)   # tre, se il Comandante gliene ha data una
	for i in pallini:
		var p := Vector2(150 + i * (34 if pallini == Unit.MAX_AP else 25), 382) * k; var acceso: bool = vivo and i < d.azioni
		if acceso: su.draw_circle(p, 14 * k, Color(AMBRA, 0.32))
		su.draw_circle(p + Vector2(0, 1.5 * k), 10 * k, Color(0, 0, 0, 0.6), true, -1, true)
		su.draw_circle(p, 9 * k, AMBRA * luce if acceso else Color(0.20, 0.20, 0.18) * luce)
		su.draw_circle(p - Vector2(2.6, 2.6) * k, 2.8 * k, Color(1, 1, 1, 0.75 if acceso else 0.18) * luce, true, -1, true)
		su.draw_arc(p, 10.5 * k, 0, TAU, 22, Color(OTTONE, 0.9) * luce, maxf(1.0, 1.8 * k), true)
	for i in d.carte_max:
		var q := Rect2(Vector2(222 + i * 17, 364) * k, Vector2(14, 34) * k)
		if i < d.carte.size(): su.draw_rect(q, d.carte[i] * luce); su.draw_rect(q, Color(0, 0, 0, 0.7), false, 1)
		elif vivo: su.draw_rect(q, Color(0, 0, 0, 0.4)); su.draw_rect(q, Color(KAKI, 0.35), false, 1)
	if spento and vivo and d.nota == "":
		centro(su, TITOLI, "ESAURITO", Vector2(150, 183) * k, roundi(25 * k), Color(CHIARO, 0.85), 3)
