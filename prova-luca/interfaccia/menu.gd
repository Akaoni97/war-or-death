extends Node3D

## Autoload audio via nodo: i test caricano questo script prima degli autoload.
func _ag() -> Node: return get_node_or_null("/root/AudioGioco")
## Menu principale: il magazzino di Luca vivo dietro, camera lenta in orbita,
## titolo e voci a sinistra, pannelli a destra. Stile diorama notturno:
## blu freddo, lampade arancioni. Musica dall'autoload Musica.
const ORANGE := Color(1.0, 0.62, 0.25)
const ICE := Color(0.82, 0.90, 1.0)
var cam := Camera3D.new()
var yaw := -0.6
var panel: PanelContainer
var panel_title: Label
var panel_body: VBoxContainer
var first_btn: Button
var nomi := FinestraNomi.new() ## chiede i nomi prima della cooperativa
var impostazioni := Impostazioni.new() ## FPS e grafica: stesso pannello della partita

func _ready() -> void:
	_ag().ambiente_ferma()
	var map := Mappa.new()
	map.build_rules()
	add_child(map)
	map.build_view()
	var viewers: Array[Vector2i] = []
	for x in range(0, 24, 3):
		for y in range(0, 18, 3):
			viewers.append(Vector2i(x, y))
	map.set_seen(viewers, true) ## menu: tavolo tutto visibile, niente nebbia
	cam.fov = 30.0
	add_child(cam)
	_build_ui()
	Musica.in_menu()
	first_btn.grab_focus()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--screenshot="):
			await get_tree().create_timer(1.2).timeout
			get_viewport().get_texture().get_image().save_png(a.trim_prefix("--screenshot="))
			get_tree().quit()

func _process(dt: float) -> void:
	yaw += dt * 0.045
	var c := Vector3(12, 0, 9)
	cam.position = c + Vector3(sin(yaw), 0.95, cos(yaw)) * 27.0
	cam.look_at(c + Vector3(0, 0.4, 0))

func _style(bg: Color, border: Color, bw := 1) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(bw)
	s.set_corner_radius_all(6)
	s.set_content_margin_all(14)
	return s

func _label(t: String, size: int, col: Color, parent: Node) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("shadow_offset_x", 2)
	l.add_theme_constant_override("shadow_offset_y", 2)
	parent.add_child(l)
	return l

func _button(t: String, parent: Node, f: Callable) -> Button:
	var b := Button.new()
	b.text = t
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size = Vector2(380, 47)
	b.add_theme_font_size_override("font_size", 21)
	b.add_theme_color_override("font_color", ICE)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_focus_color", Color.WHITE)
	b.add_theme_stylebox_override("normal", _style(Color(0.02, 0.04, 0.07, 0.78), Color(0.30, 0.42, 0.58, 0.9)))
	b.add_theme_stylebox_override("hover", _style(Color(0.10, 0.07, 0.03, 0.92), ORANGE, 2))
	b.add_theme_stylebox_override("focus", _style(Color(0.10, 0.07, 0.03, 0.92), ORANGE, 2))
	b.add_theme_stylebox_override("pressed", _style(Color(0.22, 0.12, 0.04, 0.95), ORANGE, 2))
	for s in ["normal", "hover", "focus", "pressed"]: ## bassi: le voci devono stare sopra il pie di pagina
		b.get_theme_stylebox(s).content_margin_top = 8
		b.get_theme_stylebox(s).content_margin_bottom = 8
	b.mouse_entered.connect(func() -> void: _ag().ui_hover())
	b.focus_entered.connect(func() -> void: _ag().ui_hover())
	b.pressed.connect(func() -> void: _ag().ui_click(); f.call())
	parent.add_child(b)
	return b

## La modalita principale: piu grande delle altre voci, col carattere delle carte.
func _modalita(nome: String, sotto: String, parent: Node) -> Button:
	var b := _button(nome, parent, func() -> void: Musica.vai_partita(true))
	b.custom_minimum_size.y = 86
	b.add_theme_font_override("font", Stile.TITOLI)
	b.add_theme_font_size_override("font_size", 36)
	b.add_theme_color_override("font_color", ORANGE)
	b.add_theme_stylebox_override("normal", _style(Color(0.08, 0.05, 0.02, 0.86), Color(ORANGE, 0.75), 2))
	for s in ["normal", "hover", "focus", "pressed"]: ## il nome sta in alto, sotto resta il posto per la riga piccola
		b.get_theme_stylebox(s).content_margin_top = 8
		b.get_theme_stylebox(s).content_margin_bottom = 32
	var l := _label(sotto, 16, ICE, b)
	l.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	l.offset_left = 16
	l.offset_top = -34
	return b

## Modalita decisa ma non ancora costruita: si vede, non si preme.
func _in_arrivo(nome: String, parent: Node) -> void:
	var b := _button(nome, parent, func() -> void: pass)
	b.disabled = true
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_color_override("font_disabled_color", Color(0.62, 0.69, 0.78))
	b.add_theme_stylebox_override("disabled", _style(Color(0.02, 0.04, 0.07, 0.6), Color(0.22, 0.30, 0.40, 0.7)))
	b.get_theme_stylebox("disabled").content_margin_top = 8
	b.get_theme_stylebox("disabled").content_margin_bottom = 8
	var l := _label("IN ARRIVO", 14, ORANGE, b)
	l.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	l.offset_left = -110
	l.offset_top = 0
	l.offset_bottom = 0
	l.offset_right = -14
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

func _build_ui() -> void:
	var ui := CanvasLayer.new()
	add_child(ui)
	var grad := Gradient.new()
	grad.set_color(0, Color(0.005, 0.01, 0.02, 0.88))
	grad.set_color(1, Color(0.005, 0.01, 0.02, 0.0))
	var gt := GradientTexture2D.new()
	gt.gradient = grad
	gt.fill_from = Vector2(0, 0.5)
	gt.fill_to = Vector2(1, 0.5)
	gt.width = 1024
	gt.height = 16
	var veil := TextureRect.new()
	veil.texture = gt
	veil.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(veil)
	var bottom := ColorRect.new()
	bottom.color = Color(0.005, 0.01, 0.02, 0.45)
	bottom.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bottom.offset_top = -64
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(bottom)

	var col := VBoxContainer.new()
	col.set_anchors_preset(Control.PRESET_LEFT_WIDE) ## tutta l'altezza meno la fascia in basso
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.offset_left = 72
	col.offset_top = 24
	col.offset_right = 560
	col.offset_bottom = -80
	col.add_theme_constant_override("separation", 12)
	ui.add_child(col)
	_label("TACTICAL  •  5 CONTRO 5  •  A TURNI", 16, ORANGE, col)
	var title := _label("WAR\nOR DEATH", 78, Color.WHITE, col)
	title.add_theme_constant_override("line_spacing", -14)
	_label("Elimina la squadra avversaria. Dopo %d round\nvince chi ha piu vita. La nebbia nasconde il resto." % BattagliaCarte.ROUND_MASSIMI, 18, Color(0.72, 0.80, 0.90), col)
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(1, 6)
	col.add_child(spacer)
	first_btn = _modalita("DeathMatch", "La tua squadra contro il computer", col)
	_button("Cooperativa Locale", col, nomi.apri)
	_in_arrivo("Cooperativa Online", col)
	_button("?    COME SI GIOCA", col, _show_help)
	_button("⚙   OPZIONI", col, _show_options)
	_button("★   CREDITI", col, _show_credits)
	_button("✕   ESCI", col, func() -> void: get_tree().quit())

	var foot := _label("Un gioco di Nicholas & Luca  •  Musica: “Before the First Shell Falls”  •  Prototipo", 15, Color(0.75, 0.82, 0.92, 0.9), ui)
	foot.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	foot.offset_left = 72
	foot.offset_top = -44
	foot.offset_right = 900
	foot.offset_bottom = -14
	var ver := _label(Carte.VERSIONE, 15, Color(0.75, 0.82, 0.92, 0.9), ui)
	ver.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	ver.offset_left = -240
	ver.offset_top = -44
	ver.offset_right = -36
	ver.offset_bottom = -14
	ver.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

	panel = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _style(Color(0.015, 0.03, 0.05, 0.94), Color(0.35, 0.48, 0.65), 2))
	panel.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	panel.offset_left = -620
	panel.offset_top = -300
	panel.offset_right = -64
	panel.offset_bottom = 300
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH ## se il testo e lungo resta centrato
	panel.visible = false
	ui.add_child(panel)
	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 12)
	panel.add_child(pv)
	panel_title = _label("", 30, ORANGE, pv)
	panel_body = VBoxContainer.new()
	panel_body.add_theme_constant_override("separation", 10)
	pv.add_child(panel_body)
	var close := _button("←   INDIETRO", pv, func() -> void: panel.visible = false; first_btn.grab_focus())
	close.custom_minimum_size = Vector2(240, 48)
	ui.add_child(nomi)
	nomi.pronti.connect(func(due: Array[String]) -> void: _ag().ui_click(); Musica.vai_coop(due))
	ui.add_child(impostazioni) ## per ultimo: copre tutto
	impostazioni.visibility_changed.connect(func() -> void: if not impostazioni.visible and panel.visible: _show_options()) ## rilegge lo schermo intero

func _open_panel(t: String) -> void:
	panel_title.text = t
	for c in panel_body.get_children():
		c.queue_free()
	panel.visible = true
	panel.modulate.a = 0.0
	create_tween().tween_property(panel, "modulate:a", 1.0, 0.25)

func _body_text(t: String) -> void:
	var l := _label(t, 18, ICE, panel_body)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

func _show_help() -> void:
	_open_panel("COME SI GIOCA")
	_body_text("Comandi la tua squadra di 5 operatori: Assalto, Medico, Pesante, Cecchino e Genio. Ogni operatore ha 2 azioni a turno: muoversi e sparare (un solo tiro a turno, 75% di colpire).")
	_body_text("Le coperture dimezzano il danno. Vedi solo cio che vede la tua squadra: il resto e nebbia di guerra.")
	_body_text("CARTE: ogni operatore ha la sua mano, al massimo %d. Se ne trovano altre nelle casse segnate in giallo; ogni %d round arrivano rifornimenti." % [Carte.MANO_MASSIMA, Carte.RIFORNIMENTO_OGNI])
	_body_text("MEDICO: %d dardi curativi da lontano, e rialza chi e a terra entro %d turni." % [Carte.DARDI, Carte.A_TERRA_TURNI])
	_body_text("COOPERATIVA: in due nella stessa squadra, un soldato a testa a ruota. Il computer gioca dopo tutti e cinque.")
	_body_text("Vince chi elimina la squadra avversaria, oppure chi ha piu vita totale dopo %d round." % BattagliaCarte.ROUND_MASSIMI)
	_body_text("CONTROLLI\nClic: scegli, muovi, spara, gioca una carta, apri una cassa\nTab o 1-5: cambia operatore\nSpazio: fine turno\nWASD / frecce: sposta la camera\nQ/E o tasto destro: ruota  •  Rotella: zoom\nEsc: pausa")

func _show_options() -> void:
	_open_panel("OPZIONI")
	_button("FPS E GRAFICA", panel_body, impostazioni.apri)
	_body_text("Volume musica")
	var slider := HSlider.new()
	slider.min_value = 0
	slider.max_value = 100
	slider.value = Musica.volume * 100.0
	slider.custom_minimum_size = Vector2(460, 36)
	slider.value_changed.connect(func(v: float) -> void: Musica.set_volume(v / 100.0))
	panel_body.add_child(slider)
	_body_text("Volume effetti (spari, passi, radio) — tasto M in partita per mutarli")
	var slider_fx := HSlider.new()
	slider_fx.min_value = 0
	slider_fx.max_value = 100
	slider_fx.value = _ag().volume * 100.0
	slider_fx.custom_minimum_size = Vector2(460, 36)
	slider_fx.value_changed.connect(func(v: float) -> void: _ag().set_volume(v / 100.0))
	slider_fx.drag_ended.connect(func(_c: bool) -> void: _ag().suona("selezione"))
	panel_body.add_child(slider_fx)
	var mute_fx := CheckBox.new()
	mute_fx.text = "Effetti muti"
	mute_fx.button_pressed = _ag().muto
	mute_fx.add_theme_font_size_override("font_size", 20)
	mute_fx.add_theme_color_override("font_color", ICE)
	mute_fx.toggled.connect(func(on: bool) -> void: _ag().set_muto(on))
	panel_body.add_child(mute_fx)
	var mute := CheckBox.new()
	mute.text = "Musica muta"
	mute.button_pressed = Musica.muto
	mute.add_theme_font_size_override("font_size", 20)
	mute.add_theme_color_override("font_color", ICE)
	mute.toggled.connect(func(on: bool) -> void: Musica.set_muto(on))
	panel_body.add_child(mute)
	var full := CheckBox.new()
	full.text = "Schermo intero"
	full.button_pressed = Musica.schermo_intero()
	full.add_theme_font_size_override("font_size", 20)
	full.add_theme_color_override("font_color", ICE)
	full.toggled.connect(func(on: bool) -> void: Musica.set_schermo_intero(on))
	panel_body.add_child(full)
	_body_text("In partita la musica si abbassa da sola e risale nel menu. Le scelte restano salvate.")

func _show_credits() -> void:
	_open_panel("CREDITI")
	_body_text("WAR OR DEATH\nUn gioco di Nicholas & Luca.")
	_body_text("Design e decisioni: Nicholas e Luca.\nPrototipo e mappa: Luca.\nRegole, vista e integrazione: squadra IA (Claude, Kael) con Nicholas e Luca.")
	_body_text("Musica: “Before the First Shell Falls”\nCreata da Nicholas con Gemini Pro.")
	_body_text("Audio effetti: Kenney (kenney.nl) CC0; spari reali: kurt via OpenGameArt CC0. Dettaglio in docs/CREDITI-AUDIO.md.")
	_body_text("Fatto con Godot. Obiettivo: Steam.")
