class_name SelezioneAvversario
extends ColorRect
## Contro chi si gioca: una scheda per squadra, dalla piu facile alla piu dura (Luca, 24/12/2026).
## Nomi, testi e carattere stanno in carte/avversari.gd; lo schema animato in interfaccia/schema_tattico.gd.
## Gli stemmi sono disegnati qui e inventati: non sono quelli dei reparti veri.

signal scelta(id: String)
signal indietro

const SCHEDA := Vector2(286, 640)
const SCHEMA := Rect2(14, 236, 258, 138)

var schede: Array[Button] = []
var btn_indietro := Button.new()
var _modo := Label.new()
var _ultima := ""


func _ag() -> Node: return get_node_or_null("/root/AudioGioco")


func _init() -> void:
	visible = false; color = Color(0.012, 0.012, 0.01, 0.9); theme = Stile.tema(); z_index = 20


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var centro := CenterContainer.new(); centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); add_child(centro)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 10); centro.add_child(v)
	_riga(v, Label.new(), "SCEGLI L'AVVERSARIO", 38, Stile.ORO, true); _riga(v, _modo, "", 17, Stile.GRIGIO)
	var fila := HBoxContainer.new(); fila.alignment = BoxContainer.ALIGNMENT_CENTER; fila.add_theme_constant_override("separation", 18); v.add_child(fila)
	for i in Avversari.ELENCO.size(): fila.add_child(_scheda(i))
	var aria := Control.new(); aria.custom_minimum_size.y = 6; v.add_child(aria)   # posto per ULTIMA SCELTA
	btn_indietro.text = "INDIETRO"; btn_indietro.custom_minimum_size = Vector2(240, 50); btn_indietro.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; btn_indietro.add_theme_font_override("font", Stile.TITOLI); btn_indietro.add_theme_font_size_override("font_size", 20)
	btn_indietro.add_theme_stylebox_override("focus", Stile.scatola(Color(0.12, 0.14, 0.17, 0.4), Stile.ORO)); btn_indietro.pressed.connect(_indietro); v.add_child(btn_indietro)
	_riga(v, Label.new(), "Stessa vita, stessa mira e stessa nebbia per tutti: cambia come combattono  ·  Click o Invio per scegliere  ·  Esc indietro", 15, Stile.GRIGIO)
	for i in schede.size():
		schede[i].focus_neighbor_left = schede[i].get_path_to(schede[maxi(i - 1, 0)]); schede[i].focus_neighbor_right = schede[i].get_path_to(schede[mini(i + 1, schede.size() - 1)]); schede[i].focus_neighbor_bottom = schede[i].get_path_to(btn_indietro)


func _riga(v: Node, l: Label, t: String, corpo: int, c: Color, titolo := false) -> void:
	l.text = t; l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.add_theme_font_size_override("font_size", corpo); l.add_theme_color_override("font_color", c)
	if titolo: l.add_theme_font_override("font", Stile.TITOLI)
	v.add_child(l)


func _scheda(i: int) -> Button:
	var b := Button.new(); b.custom_minimum_size = SCHEDA; b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for k in ["normal", "hover", "pressed", "focus", "hover_pressed"]: b.add_theme_stylebox_override(k, StyleBoxEmpty.new())
	b.draw.connect(_disegna.bind(i)); b.pressed.connect(_scegli.bind(Avversari.ELENCO[i].id))
	b.mouse_entered.connect(func() -> void: b.grab_focus())
	b.focus_entered.connect(func() -> void:
		if _ag(): _ag().ui_hover())
	var s := SchemaTattico.new(); s.squadra = Avversari.ELENCO[i].id; s.colore = Avversari.ELENCO[i].colore; s.position = SCHEMA.position; s.size = SCHEMA.size; b.add_child(s)
	schede.append(b); return b


# --- scelta

func apri(modo: String) -> void:
	_modo.text = modo; _ultima = Avversari.scelto(); visible = true
	for b in schede: b.queue_redraw()
	schede[Avversari.livello(_ultima) - 1].grab_focus()


func _scegli(id: String) -> void:
	if _ag(): _ag().ui_click()
	Avversari.scegli(id); visible = false; scelta.emit(id)


func _indietro() -> void:
	if _ag(): _ag().ui_click()
	visible = false; indietro.emit()


func _input(ev: InputEvent) -> void:
	if visible and ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode == KEY_ESCAPE: _indietro(); get_viewport().set_input_as_handled()


# --- disegno

func _disegna(i: int) -> void:
	var b := schede[i]; var d: Dictionary = Avversari.ELENCO[i]; var c: Color = d.colore; var sopra := b.has_focus() or b.is_hovered(); var r := Rect2(Vector2.ZERO, b.size); var m := r.size.x / 2
	if sopra: Stile.bagliore(b, r, c, 0.7)
	b.draw_rect(r, Color(0.035, 0.042, 0.052, 0.97)); b.draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(r.size.x, 0), Vector2(r.size.x, 230), Vector2(0, 230)]), PackedColorArray([Color(c, 0.26 if sopra else 0.15), Color(c, 0.26 if sopra else 0.15), Color(c, 0), Color(c, 0)]))
	b.draw_rect(r, c if sopra else Color(0.42, 0.45, 0.48, 0.55), false, 2.0 if sopra else 1.0); b.draw_rect(Rect2(0, 0, r.size.x, 4), c)
	# difficolta: una tacca per livello
	Stile.scrivi(b, Stile.PIANO, "DIFFICOLTA", Vector2(16, 31), 13, Stile.GRIGIO, 0)
	for k in Avversari.ELENCO.size(): Stile.tacca(b, Rect2(r.size.x - 16 - (Avversari.ELENCO.size() - k) * 30, 19, 26, 14), c if k <= i else Stile.SPENTO)
	_stemma(b, d.id, Vector2(m, 98), 46, c)
	var corpo := 34
	while Stile.largo(Stile.TITOLI, d.nome, corpo) > r.size.x - 28: corpo -= 1
	Stile.centro(b, Stile.TITOLI, d.nome, Vector2(m, 186), corpo, Stile.CHIARO)
	var lp := Stile.largo(Stile.PIANO, d.paese, 15); _bandiera(b, d.paese, Rect2(m - lp / 2 - 18, 199, 27, 17)); Stile.scrivi(b, Stile.PIANO, d.paese, Vector2(m - lp / 2 + 18, 213), 15, Stile.GRIGIO, 0)
	# sotto lo schema: come combattono
	var y := SCHEMA.end.y + 32; Stile.centro(b, Stile.TITOLI, d.stile, Vector2(m, y), 23, c); y += 25
	Stile.centro(b, Stile.PIANO, "\"%s\"" % d.motto, Vector2(m, y), 15, Stile.CHIARO, 0); y += 30
	y = _paragrafo(b, d.fa, y, Stile.CHIARO) + 12
	b.draw_line(Vector2(16, y - 14), Vector2(r.size.x - 16, y - 14), Color(c, 0.35)); Stile.scrivi(b, Stile.PIANO, "COME SI BATTONO", Vector2(16, y + 6), 13, c, 0)
	_paragrafo(b, d.contro, y + 28, Stile.GRIGIO)
	var carte: int = d.carattere.get("carte", 0); var giu := r.size.y - 16
	if carte > 0: Stile.scrivi(b, Stile.PIANO, "+%d %s a testa in partenza" % [carte, "carta" if carte == 1 else "carte"], Vector2(16, giu), 15, Stile.ORO, 0)
	if d.id == _ultima:
		var q := Rect2(m - 66, r.size.y - 13, 132, 24); b.draw_rect(q, Stile.ORO); Stile.centro(b, Stile.TITOLI, "ULTIMA SCELTA", Vector2(m, q.position.y + 17), 13, Color(0.10, 0.06, 0.02), 0)


## Testo a capo da solo. Torna dove comincia la riga dopo.
func _paragrafo(b: Button, t: String, y: float, c: Color) -> float:
	var l := b.size.x - 32; b.draw_multiline_string(Stile.PIANO, Vector2(16, y), Lingua.t(t), HORIZONTAL_ALIGNMENT_LEFT, l, 16, -1, c)
	return y + Stile.PIANO.get_multiline_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, l, 16).y


func _bandiera(b: Button, paese: String, r: Rect2) -> void:
	var bianco := Color(0.92, 0.92, 0.90); var rosso := Color(0.80, 0.16, 0.18); var blu := Color(0.13, 0.25, 0.55); var o := r.position; var s := r.size
	match paese:
		"Italia": for k in 3: b.draw_rect(Rect2(o + Vector2(k * s.x / 3, 0), Vector2(s.x / 3, s.y)), [Color(0.10, 0.55, 0.30), bianco, rosso][k])
		"Russia": for k in 3: b.draw_rect(Rect2(o + Vector2(0, k * s.y / 3), Vector2(s.x, s.y / 3)), [bianco, blu, rosso][k])
		"Stati Uniti":
			for k in 7: b.draw_rect(Rect2(o + Vector2(0, k * s.y / 7), Vector2(s.x, s.y / 7)), rosso if k % 2 == 0 else bianco)
			b.draw_rect(Rect2(o, Vector2(s.x * 0.45, s.y * 4 / 7)), blu)
		"Regno Unito":
			b.draw_rect(r, blu)
			for x in [[bianco, 4.0, 6.0], [rosso, 1.6, 3.4]]:
				b.draw_line(o + Vector2(3, 2), r.end - Vector2(3, 2), x[0], x[1]); b.draw_line(o + Vector2(s.x - 3, 2), o + Vector2(3, s.y - 2), x[0], x[1])
				b.draw_rect(Rect2(o + Vector2((s.x - x[2]) / 2, 0), Vector2(x[2], s.y)), x[0]); b.draw_rect(Rect2(o + Vector2(0, (s.y - x[2]) / 2), Vector2(s.x, x[2])), x[0])
	b.draw_rect(r, Color(0, 0, 0, 0.7), false, 1.0)


## Uno scudo con dentro il modo di combattere: blocco, muro, fulmine, tenaglia, mirino.
func _stemma(b: Button, id: String, p: Vector2, r: float, c: Color) -> void:
	var f := func(punti: Array) -> PackedVector2Array: return PackedVector2Array(punti.map(func(v: Vector2) -> Vector2: return p + v * r))
	var scudo: PackedVector2Array = f.call([Vector2(0, -1.1), Vector2(0.92, -0.78), Vector2(0.86, 0.22), Vector2(0.52, 0.76), Vector2(0, 1.14), Vector2(-0.52, 0.76), Vector2(-0.86, 0.22), Vector2(-0.92, -0.78)])
	b.draw_colored_polygon(scudo, Color(0.02, 0.025, 0.03)); b.draw_colored_polygon(scudo, Color(c, 0.18)); scudo.append(scudo[0]); b.draw_polyline(scudo, c, 3.0, true)
	match id:
		"swat": for v: Vector2 in [Vector2(-0.28, -0.42), Vector2(0.28, -0.42), Vector2(-0.28, 0.12), Vector2(0.28, 0.12), Vector2(0, 0.62)]: b.draw_circle(p + v * r, r * 0.19, c, true, -1, true)
		"gis":
			for k in 3: for j in (3 if k % 2 == 0 else 2): b.draw_rect(Rect2(p + Vector2(-0.6 + j * 0.42 + (0.0 if k % 2 == 0 else 0.21), -0.12 + k * 0.24) * r, Vector2(0.37, 0.19) * r), c)
			for j in 3: b.draw_rect(Rect2(p + Vector2(-0.6 + j * 0.45, -0.52) * r, Vector2(0.28, 0.34) * r), c)
		"spetsnaz": b.draw_colored_polygon(f.call([Vector2(0.20, -0.78), Vector2(-0.42, 0.12), Vector2(-0.06, 0.12), Vector2(-0.22, 0.82), Vector2(0.44, -0.16), Vector2(0.08, -0.16)]), c)
		"sas":
			for k in [-1, 1]:
				b.draw_arc(p + Vector2(0, 0.02) * r, r * 0.56, -PI / 2 - k * 0.35, -PI / 2 + k * (-0.35 - 1.95), 20, c, r * 0.13, true)
				b.draw_colored_polygon(f.call([Vector2(0.10 * k, 0.56), Vector2(0.52 * k, 0.30), Vector2(0.50 * k, 0.78)]), c)
			b.draw_circle(p, r * 0.17, c, true, -1, true)
		"delta":
			b.draw_arc(p, r * 0.46, 0, TAU, 32, c, r * 0.10, true); b.draw_circle(p, r * 0.12, c, true, -1, true)
			for k in 4: var v := Vector2.RIGHT.rotated(k * PI / 2); b.draw_line(p + v * r * 0.30, p + v * r * 0.74, c, r * 0.10)
