class_name SchermataCrediti
extends SchermataModalita
## Crediti: la squadra in posa (e qualcuno dietro) e i titoli di coda che salgono. I testi li scrive menu.gd (_show_credits). Rotella o trascinamento per andare avanti e indietro.

const PASSO := 24.0                      # pixel al secondo, su 1080
const COLONNA := Rect2(540, 0, 506, 500)
var testi: Array[String] = []
var testo := RichTextLabel.new()
var _velo := Control.new()
var _taglia := Control.new()
var _presa := Control.new()
var _su := -90.0
var _fermo := 0.0
var _kf := 0.0


func _finestra(mappa: Mappa) -> void:
	viva.prepara("crediti", mappa, _d.vano.size.x / _d.vano.size.y); _taglia.clip_contents = true; _velo.draw.connect(_sfuma); testo.fit_content = true; testo.scroll_active = false; testo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	viva.foglio(_velo, false); viva.foglio(_taglia, false); _taglia.add_child(testo); _presa.gui_input.connect(_rotella); add_child(_presa)


## Buio dietro le parole, che sfuma verso i soldati.
func _sfuma() -> void:
	var k := _kf; var s := Vector2(viva.size); var x := 440.0 * k; var x2 := 600.0 * k; var n := Color(0.01, 0.012, 0.02, 0.0); var p := Color(n, 0.80)
	_velo.draw_polygon(PackedVector2Array([Vector2(x, 0), Vector2(x2, 0), Vector2(x2, s.y), Vector2(x, s.y)]), PackedColorArray([n, p, p, n])); _velo.draw_rect(Rect2(x2, 0, s.x - x2, s.y), p)


func _componi() -> void:
	var k := _kf; testo.clear(); testo.add_theme_font_override("normal_font", SchermataModalita.piano()); testo.add_theme_font_size_override("normal_font_size", roundi(17 * k)); testo.add_theme_color_override("default_color", CREMA); testo.add_theme_constant_override("line_separation", roundi(4 * k))
	for t in testi:
		for riga in t.split("\n"):
			var p := riga.split(": ", true, 1); var titolo := p[0] if p.size() == 2 and p[0].length() < 30 else ""
			if titolo != "" and titolo == titolo.to_upper(): _riga(titolo, Stile.TITOLI, 24, ARANCIO); _riga(p[1], null, 17, CREMA)
			elif titolo != "": _riga(titolo, null, 14, GRIGIA.darkened(0.15)); _riga(p[1], null, 19, CREMA)
			elif riga == riga.to_upper(): _riga(riga, Stile.TITOLI, 34, CREMA)
			else: _riga(riga, null, 17, CREMA)
		testo.push_font_size(roundi(26 * k)); testo.newline(); testo.pop()


func _riga(t: String, f: Font, corpo: float, c: Color) -> void:
	testo.push_font(f if f else SchermataModalita.piano(), roundi(corpo * _kf)); testo.push_color(c); testo.add_text(t.left(1).to_upper() + t.substr(1)); testo.pop(); testo.pop(); testo.newline()


func _rotella(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.pressed and ev.button_index in [MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_UP]: _su += 80.0 if ev.button_index == MOUSE_BUTTON_WHEEL_DOWN else -80.0; _fermo = 2.0; _presa.accept_event()
	elif ev is InputEventMouseMotion and ev.button_mask & MOUSE_BUTTON_MASK_LEFT: _su -= ev.relative.y / _k; _fermo = 1.0; _presa.accept_event()


func _scena(_dt: float, luci: PackedFloat32Array) -> void: luci[4] = 1.0 + 0.12 * sin(_t * 1.3); luci[5] = 0.9


func _process(dt: float) -> void:
	super(dt); if _d.is_empty(): return
	var k: float = viva.size.x / _d.vano.size.x
	if not is_equal_approx(k, _kf): _kf = k; _taglia.position = COLONNA.position * k; _taglia.size = COLONNA.size * k; testo.size = Vector2(_taglia.size.x, 10); _velo.queue_redraw(); _componi()
	_fermo -= dt; if _fermo <= 0.0: _su += PASSO * dt
	var alto := testo.get_content_height() / k; if _su > alto: _su = -COLONNA.size.y
	elif _su < -COLONNA.size.y: _su = alto
	testo.position.y = -_su * k; var v: Rect2 = _d.vano; var a := punto(v.position); _presa.position = a; _presa.size = punto(v.end) - a
