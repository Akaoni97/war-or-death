class_name SchermataManuale
extends SchermataModalita
## Come si gioca: manuale da campo. A sinistra cinque capitoli, a destra il foglio sotto la pinza. I paragrafi li scrive menu.gd (_show_help):
## qui si leggono, il titolo e quello in maiuscolo prima dei due punti. Uno nuovo va da solo nel primo capitolo, se CAPITOLI non dice altro.

## nome, sottotitolo, titoli dei paragrafi che contiene
const CAPITOLI := [
	["LE BASI", "Turni, vista e ripari", []],
	["SOLDATI", "Cosa sa fare ognuno", ["TELECAMERA", "CINOFILO", "GRANATIERE", "OMBRA", "COMANDANTE", "MEDICO"]],
	["ARMI E CASSE", "Trovarle e sbloccarle", ["ARMI", "DA SBLOCCARE", "ARMI NELLE CASSE", "COLPI CONTATI", "PUNTI STRATEGICI", "CASSA SPECIALE", "ARMA SPECIALE"]],
	["CARTE", "Trappole, guardia, fuoco", ["CARTE", "COSTO DELLE CARTE", "TRAPPOLE", "AL POSTO DEL TIRO", "BARILI", "FERITE"]],
	["COMANDI", "Mouse e tastiera", ["CONTROLLI"]]]
## I paragrafi che menu.gd scrive senza titolo: come cominciano, e il titolo sul foglio.
const SENZA_TITOLO := {"Comandi la tua": "LA TUA SQUADRA", "Le coperture": "RIPARI E NEBBIA", "Vince chi": "CHI VINCE"}
const RITRATTI := {"TELECAMERA": "esploratore"}
const INCHIOSTRO := Color(0.085, 0.075, 0.05)
const TIMBRO := Color(0.42, 0.075, 0.03)
const FOGLIO := Vector2(688, 620)

var testi: Array[String] = []
var capitolo := 0
var testo := RichTextLabel.new()
var _carta := ColorRect.new()
var _testata := Control.new()
var _presa := Control.new()             # sopra il foglio: rotella e trascinamento
var _meta := 0.0
var _ora := 0.0
var _giri := 0
var _kf := 0.0


## Gli accenti che in menu.gd mancano.
const ACCENTI := {" piu ": " più ", "finche ": "finché ", " cio ": " ciò ", " puo ": " può ", " giu": " giù", " li accanto": " lì accanto", "resta li.": "resta lì.", "resto e nebbia": "resto è nebbia", "gli e addosso": "gli è addosso", "distrugge e persa": "distrugge è persa", "chi e a terra": "chi è a terra"}


static func _bello(t: String) -> String:
	for k: String in ACCENTI: t = t.replace(k, ACCENTI[k])
	return t.left(1).to_upper() + t.substr(1)


## [titolo, resto] di un paragrafo. "TELECAMERA (T, 1 azione): si mette..." diventa titolo, poi "T, 1 azione. Si mette...".
static func dividi(t: String) -> Array:
	var m := RegEx.create_from_string("^([A-ZÀ-Ú][A-ZÀ-Ú' ]+?)(?: \\(([^)]*)\\))?[:\\n]\\s*").search(t)
	if m: var nota := m.get_string(2); return [m.get_string(1), (nota + ". " if nota != "" else "") + _bello(t.substr(m.get_end()))]
	for k: String in SENZA_TITOLO: if t.begins_with(k): return [SENZA_TITOLO[k], _bello(t)]
	return ["", _bello(t)]


static func dove(titolo: String) -> int:
	for i in CAPITOLI.size(): if titolo in CAPITOLI[i][2]: return i
	return 0


func etichetta(i: int) -> Array: return [CAPITOLI[i][0], CAPITOLI[i][1]]
func _quanto(i: int) -> float: return 1.0 if i == capitolo else (0.5 if i == acceso and i < 5 else super(i))


func _finestra(_mappa: Mappa) -> void:
	for i in _voci.size(): _voci[i][1] = sfoglia.bind(i)
	var m := ShaderMaterial.new(); m.shader = preload("res://interfaccia/schermate/carta.gdshader"); _carta.material = m; viva.foglio(_carta, true)
	_testata.draw.connect(_disegna_testata); _carta.add_child(testo); _carta.add_child(_testata); testo.bbcode_enabled = false; testo.scroll_active = true; testo.mouse_filter = Control.MOUSE_FILTER_IGNORE; testo.get_v_scroll_bar().modulate.a = 0.0; testo.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	_presa.mouse_default_cursor_shape = Control.CURSOR_DRAG; _presa.gui_input.connect(_rotella); add_child(_presa)


func apri(da_zero: bool, tastiera := true) -> void: super(da_zero, tastiera); move_child(_presa, -1)


func sfoglia(i: int) -> void:
	capitolo = i; _meta = 0.0; _ora = 0.0; _componi(); testo.get_v_scroll_bar().value = 0.0
	if _ag(): _suona("equipaggiamento", -16.0)


func _componi() -> void:
	var k := _kf; if k <= 0.0: return
	var corpo := roundi(17.5 * k); testo.clear(); testo.add_theme_font_override("normal_font", SchermataModalita.piano()); testo.add_theme_font_size_override("normal_font_size", corpo); testo.add_theme_color_override("default_color", INCHIOSTRO); testo.add_theme_constant_override("line_separation", roundi(3 * k))
	for t in testi:
		var p := dividi(t); if dove(p[0]) != capitolo: continue
		if p[0] == "CONTROLLI": _comandi(p[1]); continue
		var ritratto := _ritratto(p[0])
		if ritratto: testo.push_table(2); testo.set_table_column_expand(1, true); testo.push_cell(); testo.set_cell_padding(Rect2(0, 2 * k, 14 * k, 8 * k)); testo.add_image(ritratto, roundi(96 * k)); testo.pop(); testo.push_cell()
		if p[0] != "": testo.push_font(Stile.TITOLI, roundi(22 * k)); testo.push_color(TIMBRO); testo.add_text(p[0]); testo.pop(); testo.pop(); testo.newline()
		testo.add_text(p[1]); if ritratto: testo.pop(); testo.pop()
		testo.newline(); testo.push_font_size(roundi(9 * k)); testo.newline(); testo.pop()
	_giri = 4


func _ritratto(titolo: String) -> Texture2D:
	var f: String = RITRATTI.get(titolo, titolo.to_lower()); var r = Stile.FILE.find_key(f); return Stile.ritratto(r, 0) if r != null else null


## Ogni comando col suo tasto disegnato: "V: guardati attorno  •  G: guardia".
func _comandi(t: String) -> void:
	var k := _kf; testo.push_table(2); testo.set_table_column_expand(1, true)
	for riga in t.split("\n"):
		for pezzo in riga.split("•"):
			var p := pezzo.strip_edges().split(": ", true, 1); if p.size() < 2: continue
			testo.push_cell(); testo.set_cell_padding(Rect2(12 * k, 3.5 * k, 12 * k, 3.5 * k)); testo.set_cell_row_background_color(Color(0.16, 0.16, 0.12), Color(0.16, 0.16, 0.12)); testo.set_cell_border_color(Color(0.80, 0.74, 0.58)); testo.push_font(Stile.TITOLI, roundi(17 * k)); testo.push_color(CREMA); testo.add_text(p[0]); testo.pop(); testo.pop(); testo.pop()
			testo.push_cell(); testo.set_cell_padding(Rect2(16 * k, 3.5 * k, 4 * k, 3.5 * k)); testo.add_text(p[1].left(1).to_upper() + p[1].substr(1)); testo.pop()
	testo.pop()


func _disegna_testata() -> void:
	var k := _kf; var c := _testata; Stile.scrivi(c, Stile.TITOLI, CAPITOLI[capitolo][0], Vector2(46, 74) * k, roundi(38 * k), INCHIOSTRO, 0); var n := "%d / %d" % [capitolo + 1, CAPITOLI.size()]
	Stile.scrivi(c, Stile.TITOLI, n, Vector2(642 * k - Stile.largo(Stile.TITOLI, n, roundi(20 * k)), 72 * k), roundi(20 * k), TIMBRO, 0); c.draw_rect(Rect2(46 * k, 86 * k, 596 * k, 3 * k), INCHIOSTRO); c.draw_rect(Rect2(46 * k, 91 * k, 596 * k, 1 * k), INCHIOSTRO)
	var b := testo.get_v_scroll_bar(); if b.max_value <= b.page + 1.0: return
	var sfuma := func(y0: float, y1: float) -> void: var p := Color(0.80, 0.74, 0.58); c.draw_polygon(PackedVector2Array([Vector2(44, y0) * k, Vector2(650, y0) * k, Vector2(650, y1) * k, Vector2(44, y1) * k]), PackedColorArray([Color(p, 0), Color(p, 0), p, p]))
	if b.value < fine() - 1.0: sfuma.call(552.0, 587.0)
	if b.value > 1.0: sfuma.call(124.0, 104.0)
	var alto := 480.0 * k; c.draw_rect(Rect2(660 * k, 106 * k, 6 * k, alto), Color(INCHIOSTRO, 0.18)); c.draw_rect(Rect2(660 * k, 106 * k + alto * b.value / b.max_value, 6 * k, alto * b.page / b.max_value), TIMBRO)


func fine() -> float: var b := testo.get_v_scroll_bar(); return maxf(0.0, b.max_value - b.page)


func _rotella(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.pressed and ev.button_index in [MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_UP]: scorri(90.0 if ev.button_index == MOUSE_BUTTON_WHEEL_DOWN else -90.0); _presa.accept_event()
	elif ev is InputEventMouseMotion and ev.button_mask & MOUSE_BUTTON_MASK_LEFT: scorri(-ev.relative.y / _k); _presa.accept_event()


func scorri(di: float) -> void: _meta = clampf(_meta + di * _kf, 0.0, fine())


func _unhandled_input(ev: InputEvent) -> void:
	if ev.is_action_pressed("ui_page_down", true): scorri(380.0)
	elif ev.is_action_pressed("ui_page_up", true): scorri(-380.0)


func _process(dt: float) -> void:
	super(dt); var k := viva.size.x / FOGLIO.x
	if not is_equal_approx(k, _kf): _kf = k; _carta.size = viva.size; _testata.size = viva.size; testo.position = Vector2(46, 106) * k; testo.size = Vector2(602, 480) * k; _componi()
	var v: Rect2 = _d.vano; var a := punto(v.position); _presa.position = a; _presa.size = punto(v.end) - a
	_meta = minf(_meta, fine()); var y := lerpf(_ora, _meta, 1.0 - exp(-dt * 14.0)); if absf(y - _meta) < 0.5: y = _meta
	if y != _ora: _ora = y; testo.get_v_scroll_bar().step = 0.0; testo.get_v_scroll_bar().value = y; _giri = maxi(_giri, 2)
	if _giri > 0: _giri -= 1; _testata.queue_redraw(); viva.rifai()
