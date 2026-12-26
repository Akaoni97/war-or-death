class_name SchermataAlbero
extends Control
## L'ALBERO DELLE DIFESE, da vedere (Nicholas, 26/12/2026): un pannello di metallo con i cavi del generatore. La corrente arriva fino alle difese aperte;
## aprirne una la manda avanti lungo il cavo, e il lucchetto salta. Dati e regole: AlberoDifese e BattagliaFortezza. Il pannello lo fa strumenti/schermate_menu.py (albero).
## Misure in pixel di 1920x1080, le stesse dello script: _k le porta allo schermo vero.

signal sblocca(quale: int)
signal chiusa

const CARTA := Vector2(172, 96)
const FOTO := Rect2(1460, 172, 380, 284)
const SCHEDA := Rect2(1460, 470, 380, 334)
const TASTO := Rect2(1454, 838, 392, 92)
const INDIETRO := Rect2(1454, 948, 392, 58)
const CONTO := Rect2(1454, 66, 392, 66)
const GENERATORE := Vector2(62, 206)
const CREMA := Color(0.97, 0.91, 0.78)
const GRIGIA := Color(0.80, 0.78, 0.70)
const VERDE := Color(0.60, 1.0, 0.42)
const CORRE := 0.55              # secondi che ci mette la corrente ad arrivare
const DURA := 1.5
## I cavi: da -> a. Quelli senza `dopo` sono fra difese gia aperte.
const EXTRA := [[Difendi.Difesa.FILO, Difendi.Difesa.CHIODI], [Difendi.Difesa.RIPETITORE, Difendi.Difesa.FARO], [Difendi.Difesa.RECINZIONE, Difendi.Difesa.TORRETTA]]

var aperte: Dictionary = {}
var progetti := 0
var giorno := 1
var di_giorno := true
var scelto := Difendi.Difesa.BARRICATA
var nuove := {}                  # difesa -> secondi da quando si e aperta
var bottoni := {}
var _sopra := -1
var _base := TextureRect.new()
var _carte := Control.new()
var _vivo := Control.new()
var _tasto: Button
var _indietro: Button
var _k := 1.0
var _o := Vector2.ZERO
var _t := 0.0


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); mouse_filter = Control.MOUSE_FILTER_STOP; visible = false
	var buio := ColorRect.new(); buio.color = Color(0.004, 0.006, 0.010, 0.86); buio.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); buio.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(buio)
	_base.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	for x: Control in [_base, _carte, _vivo]: x.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(x)
	_carte.draw.connect(_disegna_carte); _vivo.draw.connect(_disegna_vivo)
	for q: int in AlberoDifese.NODI: bottoni[q] = _bottone(Difendi.voce(q).nome, _premi.bind(q), q)
	_tasto = _bottone("Sblocca", func() -> void: _chiedi(), -2); _indietro = _bottone("Torna al campo", func() -> void: chiudi(), -3)
	resized.connect(_disponi)


func _bottone(testo: String, fai: Callable, chi: int) -> Button:
	var b := Button.new(); b.text = testo; b.clip_text = true; b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for s in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color", "font_disabled_color"]: b.add_theme_color_override(s, Color(0, 0, 0, 0))
	for s in ["normal", "hover", "focus", "pressed", "disabled"]: b.add_theme_stylebox_override(s, StyleBoxEmpty.new())
	b.pressed.connect(fai); b.mouse_entered.connect(_passa.bind(chi)); b.mouse_exited.connect(func() -> void: if _sopra == chi: _sopra = -1; _carte.queue_redraw())
	b.focus_entered.connect(func() -> void: _sopra = chi; _carte.queue_redraw())
	add_child(b); return b


func _ag() -> Node: return get_node_or_null("/root/AudioGioco") if is_inside_tree() else null
func _suona(n: String, db := 0.0) -> void: if _ag(): _ag().suona(n, Vector3.INF, Vector3.INF, db)
func _passa(chi: int) -> void:
	if _sopra != chi and _ag(): _ag().ui_hover()
	_sopra = chi; _carte.queue_redraw()


# --- fuori

func aggiorna(b: BattagliaFortezza) -> void:
	aperte = b.aperte; progetti = b.progetti; giorno = b.giorno(); di_giorno = b.preparazione(); _tasto.disabled = manca(scelto) != ""; _carte.queue_redraw()


func apri(b: BattagliaFortezza) -> void:
	if _base.texture == null: _base.texture = load("res://interfaccia/schermate/immagini/albero_base.webp")
	aggiorna(b); var si := AlberoDifese.apribili(aperte, giorno, progetti)
	if not si.is_empty() and manca(scelto) != "": scelto = si[0]
	visible = true; _disponi(); aggiorna(b); modulate.a = 0.0; create_tween().tween_property(self, "modulate:a", 1.0, 0.16); _suona("mat_cassa_ferro", -9.0); (bottoni[scelto] as Button).grab_focus()


func chiudi() -> void:
	if not visible: return
	visible = false; nuove.clear(); _suona("ui_click", -2.0); chiusa.emit()


func manca(q: int) -> String: return AlberoDifese.manca(q, aperte, giorno, progetti) if di_giorno or aperte.has(q) else "si aprono di giorno"


## La difesa si e aperta davvero: parte la corrente.
func festeggia(q: int) -> void:
	nuove[q] = 0.0; scelto = q; _suona("difese_sblocco"); _carte.queue_redraw()


func _premi(q: int) -> void:
	if scelto == q: _chiedi(); return
	scelto = q; _tasto.disabled = manca(q) != ""; _suona("mat_colpo_metallo_1", -16.0); _carte.queue_redraw()


func _chiedi() -> void: if manca(scelto) == "": sblocca.emit(scelto)


func _input(ev: InputEvent) -> void:
	if not is_visible_in_tree() or not ev is InputEventKey: return
	if ev.pressed and not ev.echo and ev.keycode in [KEY_ESCAPE, KEY_U]: chiudi()
	if ev.keycode not in [KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_TAB] or ev.keycode == KEY_ESCAPE: get_viewport().set_input_as_handled()   # i tasti del campo qui non valgono


# --- misure

func _disponi() -> void:
	_k = minf(size.x / 1920.0, size.y / 1080.0); _o = (size - Vector2(1920, 1080) * _k) / 2.0
	var r := _r(Rect2(0, 0, 1920, 1080)); for x: Control in [_base, _carte, _vivo]: x.position = r.position if x == _base else Vector2.ZERO; x.size = r.size if x == _base else size
	for q: int in bottoni: _metti(bottoni[q], carta(q))
	_metti(_tasto, TASTO); _metti(_indietro, INDIETRO); _carte.queue_redraw()


func _metti(b: Button, r: Rect2) -> void: var s := _r(r); b.position = s.position; b.size = s.size
func _r(r: Rect2) -> Rect2: return Rect2(_o + r.position * _k, r.size * _k)
func _p(p: Vector2) -> Vector2: return _o + p * _k
static func carta(q: int) -> Rect2: var p: Vector2i = AlberoDifese.NODI[q].posto; return Rect2(Vector2(236 + 198 * p.x, 206 + 116 * p.y), CARTA)


## come: -1 a sinistra, 0 al centro, 1 a destra. Se non ci sta, si stringe.
func _scrivi(su: Control, f: Font, s: String, x: float, y: float, corpo: float, col: Color, come := -1, largo := 9999.0) -> void:
	var c := maxi(int(corpo * _k), 8); while c > 8 and Stile.largo(f, s, c) > largo * _k: c -= 1
	var p := _p(Vector2(x, y)); var l := Stile.largo(f, s, c); p.x -= l * (come + 1) / 2.0; Stile.scrivi(su, f, s, p, c, col, 4)


func _a_capo(su: Control, s: String, r: Rect2, corpo: float, col: Color) -> void:
	var c := maxi(int(corpo * _k), 9); var riga := ""; var y := r.position.y
	for w in s.split(" "):
		if Stile.largo(Stile.PIANO, riga + w, c) > r.size.x * _k: Stile.scrivi(su, Stile.PIANO, riga, _p(Vector2(r.position.x, y)), c, col, 3); y += corpo * 1.32; riga = ""
		riga += w + " "
	Stile.scrivi(su, Stile.PIANO, riga, _p(Vector2(r.position.x, y)), c, col, 3)


static func colore(q: int) -> Color: return AlberoDifese.RAMI[AlberoDifese.NODI[q].ramo].colore


# --- disegno

func _process(dt: float) -> void:
	if not is_visible_in_tree(): return
	_t += dt
	for q: int in nuove.keys():
		nuove[q] += dt; _carte.queue_redraw(); if nuove[q] > DURA: nuove.erase(q)
	_vivo.queue_redraw()


## Da 0 (chiusa) a 1 (accesa): mentre arriva la corrente sta ancora chiusa.
func _accesa(q: int) -> float: return clampf((nuove[q] - CORRE) / 0.35, 0.0, 1.0) if nuove.has(q) else float(aperte.has(q))


func _disegna_carte() -> void:
	var su := _carte
	for i in AlberoDifese.RAMI.size():
		var y0: float = [206, 438, 670, 902][i]; var h := 96.0 if i == 3 else 212.0; var ramo: Dictionary = AlberoDifese.RAMI[i]
		_scrivi(su, Stile.TITOLI, ramo.nome, 145, y0 + h / 2.0 + (-18 if h > 100 else -6), 19, ramo.colore, 0, 96)
		var y := y0 + h / 2.0 + (8 if h > 100 else 14); for r in _righe(ramo.dice, 15, 98): _scrivi(su, Stile.PIANO, r, 145, y, 15, CREMA, 0, 100); y += 18
	for q: int in AlberoDifese.NODI: _disegna_carta(su, q)
	# progetti
	_scrivi(su, Stile.TITOLI, "PROGETTI", 1476, 100, 22, CREMA); _scrivi(su, Stile.PIANO, "uno per ogni orda respinta", 1476, 121, 14, GRIGIA)
	_scrivi(su, Stile.TITOLI, str(progetti), 1822, 117, 44, VERDE if progetti > 0 else GRIGIA, 1)
	_disegna_scheda(su)


func _righe(s: String, corpo: float, largo: float) -> Array:
	var out := []; var riga := ""
	for w in s.split(" "):
		if riga != "" and Stile.largo(Stile.PIANO, riga + " " + w, int(corpo * 2)) / 2.0 > largo: out.append(riga); riga = w
		else: riga = w if riga == "" else riga + " " + w
	out.append(riga); return out


func _disegna_carta(su: Control, q: int) -> void:
	var r := carta(q); var a := _accesa(q); var c := colore(q); var m := manca(q); var puo := m == "" and not aperte.has(q); var s := _r(r)
	su.draw_rect(s, Color(c, 1.0).darkened(0.80) if a > 0 else Color(0.030, 0.032, 0.034))
	for i in 6: su.draw_rect(Rect2(s.position + Vector2(0, s.size.y * i / 6.0), Vector2(s.size.x, s.size.y / 6.0 + 1)), Color(c, (0.02 + 0.03 * i) * a))
	var buia := Color(0.34, 0.36, 0.38) if not puo else Color(0.62, 0.62, 0.60)
	FotoDifesa.disegna(su, q, _r(Rect2(r.position + Vector2(10, 5), Vector2(152, 66))), buia.lerp(Color(1.12, 1.10, 1.06), a))
	var fascia := _r(Rect2(r.position + Vector2(0, 72), Vector2(CARTA.x, 24))); su.draw_rect(fascia, Color(0.010, 0.011, 0.012, 0.90)); su.draw_rect(Rect2(fascia.position, Vector2(fascia.size.x, maxf(2.0 * _k, 1.0))), Color(c, 0.35 + 0.65 * a))
	_scrivi(su, Stile.PIANO, String(Difendi.voce(q).nome).to_upper(), r.position.x + 86, r.position.y + 90, 16, CREMA.lerp(GRIGIA, 0.0 if a > 0 or puo else 0.8), 0, 164)
	if a < 1.0 and (not aperte.has(q) or nuove.has(q)):
		var n: Dictionary = AlberoDifese.NODI[q]; var trema := Vector2(sin(_t * 90.0) * 2.0, 0) if nuove.has(q) and nuove[q] > CORRE * 0.6 else Vector2.ZERO; var via := clampf((float(nuove.get(q, 0.0)) - CORRE) / 0.35, 0.0, 1.0)
		var testo: String = "%d PROGETT%s" % [n.costo, "O" if n.costo == 1 else "I"] if puo else ("GIORNO %d" % n.giorno if giorno < n.giorno else ("%d PROGETT%s" % [n.costo, "O" if n.costo == 1 else "I"] if aperte.has(n.dopo) else "CHIUSA"))
		var cl := Color(VERDE if puo else (Color(1.0, 0.72, 0.30) if aperte.has(n.dopo) else GRIGIA), 1.0 - via)
		Stile.lucchetto(su, _p(r.position + Vector2(22, 26) + trema + Vector2(0, 30 * via)), 1.7 * _k, cl, via > 0)
		if via <= 0:
			var l := Stile.largo(Stile.TITOLI, testo, maxi(int(14 * _k), 8)) / _k + 12; su.draw_rect(_r(Rect2(r.end.x - l - 2, r.position.y + 5, l, 21)), Color(0.012, 0.014, 0.014, 0.88))
			_scrivi(su, Stile.TITOLI, testo, r.end.x - 8, r.position.y + 20, 14, cl, 1, 124)
	var bordo := Color(1, 1, 1, 0.95) if q == scelto else (Color(c, 0.75) if q == _sopra else Color.TRANSPARENT)
	if bordo.a > 0: su.draw_rect(s.grow(1.0), bordo, false, maxf(3.0 * _k, 2.0))


func _disegna_scheda(su: Control) -> void:
	var q := scelto; var d := Difendi.voce(q); var n: Dictionary = AlberoDifese.NODI[q]; var c := colore(q); var f := _r(FOTO); var a := _accesa(q); var m := manca(q)
	su.draw_rect(f, c.darkened(0.86)); for i in 9: su.draw_circle(_p(FOTO.get_center() + Vector2(0, 30)), (150 - i * 14) * _k, Color(c, 0.022 + 0.012 * a), true, -1, true)
	FotoDifesa.disegna(su, q, _r(Rect2(1484, 190, 332, 236)), Color(0.62, 0.63, 0.64).lerp(Color(1.12, 1.10, 1.06), a))
	_scrivi(su, Stile.TITOLI, AlberoDifese.RAMI[n.ramo].nome, 1474, 196, 16, c); _scrivi(su, Stile.TITOLI, "GIORNO %d" % n.giorno, 1828, 196, 16, CREMA, 1)
	_scrivi(su, Stile.TITOLI, String(d.nome).to_upper(), 1650, 508, 28, CREMA, 0, 356)
	var voci := [["ROTTAMI", str(d.rottami)]]
	if d.energia > 0: voci.append(["ENERGIA", str(d.energia)])
	if d.vita > 0: voci.append(["PASSAGGI" if q in Difendi.TERRA else "VITA", str(d.vita)])
	if d.has("massimo"): voci.append(["AL MASSIMO", str(d.massimo)])
	var l := 356.0 / voci.size()
	for i in voci.size():
		var x := 1472 + l * i; su.draw_rect(_r(Rect2(x + 3, 524, l - 6, 62)), Color(c, 0.13)); _scrivi(su, Stile.TITOLI, voci[i][1], x + l / 2, 556, 28, c.lightened(0.25), 0); _scrivi(su, Stile.PIANO, voci[i][0], x + l / 2, 577, 14, CREMA, 0, l - 10)
	_a_capo(su, String(d.dice).left(1).to_upper() + String(d.dice).substr(1) + ".", Rect2(1476, 616, 348, 150), 19, CREMA)
	if q in Difendi.ELETTRICHE: _scrivi(su, Stile.PIANO, "Vuole la corrente", 1476, 792, 16, Color(0.50, 0.82, 1.0))
	elif q in Difendi.COMANDI: _scrivi(su, Stile.PIANO, "La usa un soldato, 1 azione", 1476, 792, 16, VERDE)
	# i tasti
	var puo := m == ""; var acceso := puo and _sopra == -2
	if puo: for i in 5: su.draw_rect(_r(TASTO.grow(-3.0 - i * 5)), Color(1.0, 0.50, 0.06, 0.10 if not acceso else 0.17))
	_scrivi(su, Stile.TITOLI, "SBLOCCA" if puo else ("GIÀ APERTA" if aperte.has(q) else "CHIUSA"), 1650, 882, 34, Color(1.0, 0.86, 0.52) if puo else (VERDE.darkened(0.15) if aperte.has(q) else GRIGIA), 0)
	_scrivi(su, Stile.PIANO, "%d progett%s" % [n.costo, "o" if n.costo == 1 else "i"] if puo else ("si costruisce dal pannello del giorno" if aperte.has(q) else m), 1650, 911, 17, CREMA, 0, 356)
	_scrivi(su, Stile.TITOLI, "TORNA AL CAMPO", 1650, 985, 22, Color(1.0, 0.80, 0.42) if _sopra == -3 else CREMA, 0)


# --- la corrente

func _disegna_vivo() -> void:
	var su := _vivo; var blu := Color(0.45, 0.80, 1.0); var y := [312.0, 544.0, 776.0, 950.0]
	for i in 6: su.draw_circle(_p(GENERATORE), (14 + i * 5) * _k, Color(blu, 0.10 + 0.03 * sin(_t * 3.0)), true, -1, true)
	_cavo(su, Vector2(62, 236), Vector2(62, 958), blu, 1.0, 0.0)
	for i in 4:
		_cavo(su, Vector2(62, y[i]), Vector2(90, y[i]), blu, 1.0, 0.3); var c: Color = AlberoDifese.RAMI[i].colore
		for r in (1 if i == 3 else 2): _cavo(su, Vector2(205, 254 + 116 * (i * 2 + r)), Vector2(230, 254 + 116 * (i * 2 + r)), c, 1.0, 0.5)
	for x: Array in EXTRA: _fra(su, x[0], x[1], 1.0)
	for q: int in AlberoDifese.NODI:
		var n: Dictionary = AlberoDifese.NODI[q]
		if n.dopo < 0: continue
		if nuove.has(q): _fra(su, n.dopo, q, clampf(nuove[q] / CORRE, 0.0, 1.0), true)
		elif aperte.has(q): _fra(su, n.dopo, q, 1.0)
		elif manca(q) == "": _fra(su, n.dopo, q, 0.0, false, 0.22 + 0.16 * sin(_t * 4.0))
	for q: int in AlberoDifese.NODI:
		if manca(q) == "" and not nuove.has(q): su.draw_rect(_r(carta(q).grow(3)), Color(VERDE, 0.45 + 0.35 * sin(_t * 4.0)), false, maxf(3.0 * _k, 2.0))
		if nuove.has(q) and nuove[q] > CORRE: _lampo(su, q, (nuove[q] - CORRE) / (DURA - CORRE))


func _fra(su: Control, a: int, b: int, quanto: float, testa := false, attesa := 0.0) -> void:
	var p := Vector2(carta(a).end.x, carta(a).position.y + 48); var f := Vector2(carta(b).position.x - 1, p.y)
	if attesa > 0: su.draw_line(_p(p), _p(f), Color(colore(b), attesa), 5.0 * _k, true)
	if quanto > 0: _cavo(su, p, p.lerp(f, quanto), colore(b), 1.0, 0.0)
	if testa and quanto < 1.0: for i in 5: su.draw_circle(_p(p.lerp(f, quanto)), (4 + i * 4) * _k, Color(colore(b).lightened(0.5), 0.30), true, -1, true)


## Il cavo acceso: un filo di luce, il suo alone e le scariche che ci corrono dentro.
func _cavo(su: Control, a: Vector2, b: Vector2, c: Color, forza: float, scarto: float) -> void:
	var p := _p(a); var f := _p(b); if p.distance_to(f) < 2.0: return
	su.draw_line(p, f, Color(c, 0.10 * forza), 20.0 * _k); su.draw_line(p, f, Color(c, 0.22 * forza), 11.0 * _k); su.draw_line(p, f, Color(c.darkened(0.15), 0.85 * forza), 4.5 * _k, true)
	var l := a.distance_to(b); var x := fmod(_t * 150.0 + scarto * 80.0, 90.0)
	while x < l: su.draw_line(_p(a.move_toward(b, maxf(x - 26.0, 0.0))), _p(a.move_toward(b, x)), Color(c.lightened(0.65), 0.95 * forza), 4.0 * _k, true); x += 90.0


func _lampo(su: Control, q: int, t: float) -> void:
	var r := carta(q); var c := colore(q); var v := 1.0 - t
	su.draw_rect(_r(r), Color(c.lightened(0.7), 0.75 * maxf(0.0, 1.0 - t * 4.0)))
	for i in 3: su.draw_rect(_r(r.grow(4 + t * (26 + i * 16))), Color(c, 0.55 * v * v), false, 3.0 * _k)
	var caso := RandomNumberGenerator.new(); caso.seed = q + 7
	for i in 26:
		var d := Vector2.RIGHT.rotated(caso.randf() * TAU) * caso.randf_range(50, 170); var p := r.position + Vector2(0, 48) + Vector2(caso.randf() * 40.0, 0) + d * t + Vector2(0, 150 * t * t)
		su.draw_line(_p(p), _p(p - (d + Vector2(0, 300 * t)) * 0.05), Color(1.0, 0.86, 0.55, v), 2.4 * _k, true)
