class_name TesseraModalita
extends Button
## Una modalita dentro GIOCA: foto vera del gioco, colore del suo tema (finestre_tematiche.gd), nome e una riga di spiegazione.
## Tutte uguali di misura (scelta di Luca). Il testo del bottone resta il nome: chi cerca "DeathMatch" lo trova.
## Uso: var g := TesseraModalita.griglia(); g.add_child(TesseraModalita.nuova("DeathMatch", "deathmatch", "Cinque contro cinque", "magazzino", azione))

const MISURA := Vector2(446, 160)
var sotto := ""
var presto := false               # si puo aprire, ma non si gioca ancora
var _foto: Texture2D
var _tema: Dictionary = FinestraTematica.TEMI.coop
var _luce := 0.0                  # 0 a riposo, 1 sotto il mouse o col fuoco


static func griglia() -> GridContainer:
	var g := GridContainer.new(); g.columns = 2; g.add_theme_constant_override("h_separation", 14); g.add_theme_constant_override("v_separation", 14)
	return g


static func nuova(nome: String, tema: String, riga: String, foto: String, azione: Callable, in_preparazione := false) -> TesseraModalita:
	var t := TesseraModalita.new(); t.text = nome; t.sotto = riga; t.presto = in_preparazione
	if foto != "": t._foto = AnteprimeMappa.texture(foto)
	t._tema = FinestraTematica.TEMI.get(tema, t._tema); t.pressed.connect(azione)
	return t


func _init() -> void:
	custom_minimum_size = MISURA; size_flags_horizontal = Control.SIZE_EXPAND_FILL; clip_contents = true; clip_text = true
	for s in ["normal", "hover", "pressed", "focus", "disabled"]: add_theme_stylebox_override(s, StyleBoxEmpty.new())
	for c in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]: add_theme_color_override(c, Color.TRANSPARENT)   # il nome lo disegna _draw


func _ready() -> void:
	var ag := get_node_or_null("/root/AudioGioco")
	if ag != null: mouse_entered.connect(ag.ui_hover); focus_entered.connect(ag.ui_hover); pressed.connect(ag.ui_click)


func _process(dt: float) -> void:
	var meta := 1.0 if is_hovered() or has_focus() else 0.0
	if _luce != meta: _luce = move_toward(_luce, meta, dt * 7.0); queue_redraw()


func _draw() -> void:
	var a: Color = _tema.accento; var r := Rect2(Vector2.ZERO, size); var spenta := 0.55 if presto else 1.0
	draw_rect(r, _tema.fondo)
	if _foto != null:   # riempie la tessera tagliando sopra e sotto, mai stirata
		var f := _foto.get_size(); var alta := f.x * size.y / size.x
		draw_texture_rect_region(_foto, r, Rect2(0, (f.y - alta) * 0.5, f.x, alta), Color(1, 1, 1, (0.50 + 0.35 * _luce) * spenta))
	var buio := Color(_tema.fondo, 0.96)
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(size.x * 0.78, 0), Vector2(size.x * 0.62, size.y), Vector2(0, size.y)]), PackedColorArray([buio, Color(buio, 0), Color(buio, 0), buio]))
	draw_rect(Rect2(0, 0, 7, size.y), a); draw_rect(r.grow(-1), Color(a, 0.55 + 0.45 * _luce), false, 1.5 + 1.5 * _luce)
	var corpo := 30
	while Stile.largo(Stile.TITOLI, text, corpo) > size.x - 48 and corpo > 14: corpo -= 1
	Stile.scrivi(self, Stile.TITOLI, text, Vector2(24, size.y - 48), corpo, (_tema.titolo as Color).lerp(Color.WHITE, _luce * 0.5), 8)
	Stile.scrivi(self, Stile.PIANO, sotto, Vector2(25, size.y - 22), 16, Color(Stile.CHIARO, 0.92), 6)
	if presto: Stile.scrivi(self, Stile.TITOLI, "IN PREPARAZIONE", Vector2(24, 30), 15, a, 5)
