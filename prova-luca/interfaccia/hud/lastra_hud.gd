class_name LastraHud
extends Control
## Una finestra importante (Nicholas, 26/12/2026: "bella, d'impatto, leggibile"): la lastra della modalita con la gente che spunta da dietro, il buio attorno, i caratteri e i tasti dell'HUD.
## La usano la stanza online (online/stanza.gd) e il foglio delle regole (foglio_regole.gd). Le immagini, senza scritte, sono in lastre/.
## Temi: quelli di TemaHud, piu "coop" (la sala operativa coi colori dei due giocatori).

const T := preload("res://interfaccia/hud/tema_hud.gd")
const MISURA := Vector2(1240, 810)     # con la gente sopra
const TESTA := 150.0                   # da qui in giu e lastra
const SPORGE := 60.0
const INCHIOSTRO := Color("1d1812")
var tema := "zombie"
var t: Dictionary = T.TEMI.zombie
var foglio := Control.new()            # tutto quello che sta sulla lastra, in misure fisse
var _entra := 0.0


func _ag() -> Node: return get_node_or_null("/root/AudioGioco")


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP; visible = false; texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	foglio.size = MISURA; foglio.pivot_offset = MISURA * 0.5; foglio.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(foglio); foglio.draw.connect(_disegna)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); resized.connect(_centra); visibility_changed.connect(_arriva); _centra()


func veste(quale: String) -> void:
	tema = quale; t = T.TEMI["dm" if quale == "coop" else quale]; foglio.queue_redraw()
	for b in foglio.get_children(): b.queue_redraw()


## Mai piu grande dello schermo.
func _centra() -> void: foglio.position = (size - MISURA) * 0.5; _ferma()
func _giusta() -> float: return minf(1.0, minf(size.x / (MISURA.x + 24.0), size.y / (MISURA.y + 24.0))) if size.x > 0 else 1.0
func _ferma() -> void: foglio.scale = Vector2.ONE * _giusta() * (1.0 - 0.07 * _entra); foglio.modulate.a = 1.0 - _entra * 0.9
func _arriva() -> void: if visible: _entra = 1.0; _ferma()


func _process(dt: float) -> void:
	if not visible or _entra <= 0.0: return
	_entra = move_toward(_entra, 0.0, minf(dt, 0.05) / 0.22); var e := _entra; _entra = e * e; _ferma(); _entra = e


func _draw() -> void: draw_rect(Rect2(Vector2.ZERO, size), Color(0.006, 0.007, 0.006, 0.80))


func pezzo(su: CanvasItem, nome: String, r: Rect2, tinta := Color.WHITE) -> void:
	su.draw_texture_rect(T.immagine("lastre/%s.webp" % nome), r.grow(20.0), false, tinta)


## Un pezzo dell'HUD allargato: anche il margine dell'ombra si allarga, se no il pezzo resta piu piccolo del tasto.
static func _stendi(su: CanvasItem, nome: String, r: Rect2, tinta: Color) -> void:
	var i := T.immagine("pezzi/%s.png" % nome); var m: float = T.SPORGE.get(nome, 12); var k := r.size / (i.get_size() / 2 - Vector2(m, m) * 2) * m; su.draw_texture_rect(i, r.grow_individual(k.x, k.y, k.x, k.y), false, tinta)


## Chi estende scrive qui, dopo la lastra. Le misure partono dall'angolo in alto a sinistra della finestra.
func _disegna() -> void:
	foglio.draw_texture_rect(T.immagine("lastre/lastra_%s.webp" % tema), Rect2(Vector2.ZERO, MISURA).grow(SPORGE), false); _scrivi()
func _scrivi() -> void: pass


## Il titolo grande, a sinistra; accanto, a mano o piano, una riga sola.
func titolo(testo: String, sotto: String, spazio := 1150.0) -> void:
	var corpo := T.adatta(t.titoli, testo, 72 if tema != "dif" else 58, spazio); T.scrivi(foglio, t.titoli, testo, Vector2(46, TESTA + 88), corpo, t.testo, 6)
	var x := 46 + T.largo(t.titoli, testo, corpo) + 20; nota(sotto, Vector2(x, TESTA + 84), 30, t.accento, spazio + 46 - x)


## Una riga breve: a pennarello dove si scrive a mano, se no col carattere del testo.
func nota(s: String, p: Vector2, corpo: int, c: Color, spazio := 600.0) -> void:
	var f: Font = T.MANO if tema == "zombie" else T.TESTO; T.scrivi(foglio, f, s, p, T.adatta(f, s, corpo, spazio, 14), c, 4)


## Testo su piu righe dentro r. Torna quanto e alto.
func paragrafo(s: String, r: Rect2, corpo: int, c: Color, f: Font = T.TESTO, dove := HORIZONTAL_ALIGNMENT_LEFT) -> float:
	s = Lingua.t(s); foglio.draw_multiline_string(f, r.position + Vector2(0, f.get_ascent(corpo)), s, dove, r.size.x, corpo, -1, c); return f.get_multiline_string_size(s, dove, r.size.x, corpo).y


## Un tasto. grosso: quello che fa andare avanti, col pezzo rosso, giallo o verde della modalita. d: {nome, sotto, icona}, si puo cambiare mentre va (tasto.queue_redraw()).
func tasto(r: Rect2, d: Dictionary, f: Callable, grosso := false) -> Button:
	var b := Button.new(); b.position = r.position; b.size = r.size; b.text = d.nome; b.clip_text = true; b.set_meta("d", d); b.set_meta("grosso", grosso); b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND; b.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for s in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color", "font_disabled_color"]: b.add_theme_color_override(s, Color(0, 0, 0, 0))
	for s in ["normal", "hover", "focus", "pressed", "disabled"]: b.add_theme_stylebox_override(s, StyleBoxEmpty.new())
	b.draw.connect(_disegna_tasto.bind(b)); b.mouse_entered.connect(func() -> void: if not b.disabled and _ag(): _ag().ui_hover())
	b.pressed.connect(func() -> void:
		if _ag(): _ag().ui_click()
		f.call())
	foglio.add_child(b); return b


func _disegna_tasto(b: Button) -> void:
	var r := Rect2(Vector2.ZERO, b.size); var d: Dictionary = b.get_meta("d"); var su := (b.is_hovered() or b.has_focus()) and not b.disabled; var giu := b.button_pressed; var c: Color = t.testo; var fondo: Color = t.accento
	if giu: r = r.grow(-2)
	var giu_di := 6.0 if tema == "inc" and b.get_meta("grosso") else 0.0   # sotto la striscia di pericolo
	if b.get_meta("grosso"):
		var n: String = {"coop": "dm_fine", "dif": "dif_fine_g"}.get(tema, tema + "_fine"); _stendi(b, n, r, Color(0.30, 0.31, 0.31, 0.75) if b.disabled else (Color(1.18, 1.18, 1.18) if su else Color.WHITE))
		c = Color(0.62, 0.61, 0.58) if b.disabled else (Color("fff2dc") if tema == "zombie" else INCHIOSTRO)
	else:
		b.draw_rect(r, Color(fondo, 0.94) if su else Color(0, 0, 0, 0.84 if b.has_meta("carta") else 0.46)); b.draw_rect(r.grow(-1), Color(fondo, 0.25 if b.disabled else 0.75), false, 2.0); c = INCHIOSTRO if su else (Color(t.testo, 0.38) if b.disabled else t.testo)
	if b.has_focus() and b.get_meta("grosso") and not b.disabled: b.draw_rect(r.grow(5), Color(t.testo, 0.85), false, 2.0)
	var due: bool = d.get("sotto", "") != ""; var corpo := T.adatta(t.titoli, d.nome, int(minf(b.size.y * (0.46 if due else 0.52), 46)), b.size.x - (88 if d.has("icona") else 28)); var largo := T.largo(t.titoli, d.nome, corpo); var m := r.get_center(); var y := m.y + corpo * 0.36 - (b.size.y * 0.13 if due else 0.0) + giu_di
	if d.has("icona"): T.icona(b, d.icona, Vector2(m.x - largo / 2 - 8, m.y - (b.size.y * 0.13 if due else 0.0)), corpo * 0.95, c); m.x += corpo * 0.55
	T.centro(b, t.titoli, d.nome, Vector2(m.x, y), corpo, c)
	if due: var cs := T.adatta(T.FORTE, d.sotto, 19, b.size.x - 24); T.centro(b, T.FORTE, d.sotto, Vector2(r.get_center().x, r.end.y - b.size.y * 0.15 + giu_di * 0.3), cs, Color(c, 0.9))


func cambia(b: Button, nome: String, sotto := "", icona := "") -> void:
	var d := {nome = nome, sotto = sotto}; if icona != "": d.icona = icona
	if b.get_meta("d") != d: b.set_meta("d", d); b.text = nome; b.queue_redraw()


## Un campo dove si scrive, grande.
func campo(r: Rect2, corpo: int, segnaposto: String, quanti := 0) -> LineEdit:
	var e := LineEdit.new(); e.position = r.position; e.size = r.size; e.placeholder_text = segnaposto; e.max_length = quanti; e.alignment = HORIZONTAL_ALIGNMENT_CENTER; e.add_theme_font_override("font", T.FORTE); e.add_theme_font_size_override("font_size", corpo); e.add_theme_constant_override("caret_width", 3); foglio.add_child(e); return e
func tingi(e: LineEdit) -> void:
	for s in ["font_color", "font_uneditable_color", "caret_color"]: e.add_theme_color_override(s, t.testo)
	e.add_theme_color_override("font_placeholder_color", Color(t.testo, 0.34))
	for s in [["normal", 0.45, 2], ["focus", 1.0, 3], ["read_only", 0.0, 0]]:
		var q := StyleBoxFlat.new(); q.bg_color = Color(0, 0, 0, 0.55 if s[2] > 0 else 0.0); q.border_color = Color(t.accento, s[1]); q.set_border_width_all(s[2]); q.content_margin_left = 12; q.content_margin_right = 12; e.add_theme_stylebox_override(s[0], q)
