extends Node3D

## Autoload audio via nodo: i test caricano questo script prima degli autoload.
func _ag() -> Node: return get_node_or_null("/root/AudioGioco")
## Menu principale 3D vivo nel Magazzino (Nicholas, 23/12/2026): diorama
## vero dietro, camera cinematografica, operatori che recitano scene di gioco (menu_vivo.gd).
## A sinistra la radio militare intera della foto B approvata da Nicholas
## (menu_radio.gd): badge, titolo, manopole, LED, griglia e cavo sopra il
## Magazzino vivo. Le sei placche disegnate sono cliccabili davvero: zone
## invisibili esatte, luce calda sotto la placca (niente contorno), frecce + Invio.
## Ogni tanto un gracchio breve, LED e indicatore respirano.
## Funzioni v0.14 invariate: DeathMatch, Cooperativa Locale con nomi,
## Cooperativa Online in arrivo, aiuto, opzioni, crediti, esci. Musica dall'autoload Musica.
const AMBRA := Color(1.0, 0.62, 0.25)
const KHAKI := Color(0.87, 0.80, 0.62)
const CHIARO := Color(0.93, 0.91, 0.84)
var vivo := MenuVivo.new()
var titolo: Label
var sottotitolo: Label
var velo: ColorRect
var placche: Array[Button] = []
var radio: Control
var radio_img: TextureRect
var luci: Array[Control] = []
var _radio_scala := 1.0
var _ultimo_vp := Vector2.ZERO
var animazione_radio: Control
var _tempo := 0.0
var _prossimo_gracchio := 8.0 ## primo gracchio dopo qualche secondo, poi raro
var _gracchio_resta := 0.0
var _radio_pos_base := Vector2.ZERO

## Luce calda SOTTO la placca disegnata (Nicholas 23/12): alone ambra
## morbido che si accende sotto il pulsante, nessun contorno arancione.
## La radio e girata di qualche grado: alone e filo seguono l'asse reale
## del bordo inferiore della placca (paralleli, estremita rientrate lungo
## l'asse), mai orizzontali e mai fuori dal pulsante.
class LucePlacca:
	extends Control
	var quad := PackedVector2Array()
	var stile := "sotto_placca_inclinata" ## per le prove: mai un bordo intorno
	var neutralizza := false ## DeathMatch e arancione gia nella foto: spenta se non scelta
	var attiva := 0.0:
		set(v):
			attiva = v
			queue_redraw()
	## I quadrilateri misurati sono a circa -4 gradi, le placche disegnate
	## a circa -7,4: ruota il quadrilatero sul suo centro finche i bordi
	## sono paralleli alla placca vera nella foto.
	func quad_corretto() -> PackedVector2Array:
		var centro := (quad[0] + quad[1] + quad[2] + quad[3]) * 0.25
		var q := PackedVector2Array()
		for punto in quad:
			q.append(centro + (punto - centro).rotated(-0.056))
		return q
	## Asse del bordo inferiore (sinistra -> destra, inclinato come la radio)
	## e normale uscente verso il basso, perpendicolare all'asse.
	func asse_luce() -> Vector2:
		var q := quad_corretto()
		return (q[2] - q[3]).normalized()
	func normale_luce() -> Vector2:
		var asse := asse_luce()
		return Vector2(-asse.y, asse.x)
	## Striscia di luce sotto il bordo inferiore: quadrilatero parallelo al
	## bordo, estremita rientrate lungo l'asse (niente sbordi laterali).
	func striscia_luce(profondita_da: float, profondita_a: float, rientro: float) -> PackedVector2Array:
		var q := quad_corretto()
		var asse := asse_luce()
		var normale := normale_luce()
		var b0 := q[3] + asse * rientro
		var b1 := q[2] - asse * rientro
		return PackedVector2Array([
			b0 + normale * profondita_da, b1 + normale * profondita_da,
			b1 + normale * profondita_a, b0 + normale * profondita_a])
	func _draw() -> void:
		if quad.size() < 4:
			return
		var q := quad_corretto()
		var asse := asse_luce()
		if neutralizza and attiva < 0.5:
			## Velo scuro solo dentro la placca: rientrato lungo l'asse e
			## verso il centro, mai una banda fuori dal pulsante.
			var centro := (q[0] + q[1] + q[2] + q[3]) * 0.25
			var dentro := PackedVector2Array()
			for idx in q.size():
				var rientro := asse * (14.0 if idx == 0 or idx == 3 else -14.0)
				dentro.append(q[idx].lerp(centro, 0.07) + rientro)
			draw_colored_polygon(dentro, Color(0.10, 0.09, 0.06, 0.66 * (1.0 - attiva * 2.0)))
		if attiva <= 0.01:
			return
		var a := clampf(attiva, 0.0, 1.6)
		## Alone sotto la placca: strisce parallele al bordo inferiore,
		## sempre piu profonde, rientrate e trasparenti (luce che filtra
		## da sotto seguendo l'inclinazione della radio).
		for strato in [[0.0, 5.0, 22.0, 0.14], [5.0, 10.0, 30.0, 0.09], [10.0, 16.0, 40.0, 0.05], [16.0, 22.0, 52.0, 0.03]]:
			draw_colored_polygon(striscia_luce(strato[0], strato[1], strato[2]),
				Color(1.0, 0.55, 0.14, strato[3] * a))
		## Velo caldo sulla placca stessa, piu forte in basso, rientrato
		## lungo l'asse alle estremita.
		draw_colored_polygon(q, Color(1.0, 0.60, 0.18, 0.05 * a))
		var basso := PackedVector2Array([
			q[3].lerp(q[0], 0.45) + asse * 12.0, q[2].lerp(q[1], 0.45) - asse * 12.0,
			q[2] - asse * 12.0, q[3] + asse * 12.0])
		draw_colored_polygon(basso, Color(1.0, 0.62, 0.20, 0.10 * a))
		## Filo di luce sotto il bordo inferiore: strisce parallele al
		## bordo inclinato, non una linea orizzontale.
		for strato in [[6.0, 11.0, 36.0, 0.08], [3.0, 7.0, 30.0, 0.18], [0.5, 3.5, 26.0, 0.36]]:
			draw_colored_polygon(striscia_luce(strato[0], strato[1], strato[2]),
				Color(1.0, 0.66, 0.24, strato[3] * a))
		## Indicatore LED acceso a destra della placca, rientrato lungo
		## l'asse inclinato (non in orizzontale).
		var led := q[1].lerp(q[2], 0.5) - asse * 34.0
		draw_circle(led, 13.0, Color(1.0, 0.55, 0.15, 0.20 * a))
		draw_circle(led, 6.0, Color(1.0, 0.72, 0.30, 0.75 * a))
		draw_circle(led, 2.6, Color(1.0, 0.92, 0.72, 0.95 * a))

## Animazioni della radio disegnata: LED rosso che pulsa, indicatore ambra
## che respira, ago sulla manopola grande che si muove appena, sfarfallio
## al gracchio. Coordinate nella radio (menu_radio.gd, 613x1100).
class AnimazioneRadio:
	extends Control
	var tempo := 0.0:
		set(v):
			tempo = v
			queue_redraw()
	var gracchio := 0.0 ## 0..1, sfarfallio durante il gracchio
	func _draw() -> void:
		var pulso := 0.5 + 0.5 * sin(tempo * 2.6)
		var flicker := gracchio * (0.5 + 0.5 * sin(tempo * 47.0))
		## LED rosso PWR in alto a destra.
		var led := Vector2(392, 57)
		draw_circle(led, 20.0 + 5.0 * pulso, Color(1.0, 0.16, 0.06, 0.10 + 0.10 * pulso + 0.18 * flicker))
		draw_circle(led, 8.0, Color(1.0, 0.22, 0.10, 0.35 + 0.40 * pulso + 0.25 * flicker))
		draw_circle(led, 3.2, Color(1.0, 0.75, 0.62, 0.85))
		## Indicatore ambra sotto le manopole PWR: respira.
		var respiro := 0.5 + 0.5 * sin(tempo * 1.4)
		var ind := Rect2(383, 138, 44, 20)
		draw_rect(ind.grow(7.0), Color(1.0, 0.58, 0.16, 0.08 + 0.10 * respiro + 0.16 * flicker))
		draw_rect(ind, Color(1.0, 0.64, 0.22, 0.16 + 0.22 * respiro + 0.30 * flicker))
		## Ago sulla manopola grande in basso: oscilla appena, come sintonia.
		var centro := Vector2(500, 888)
		var angolo := -2.25 + sin(tempo * 0.35) * 0.16 + gracchio * sin(tempo * 31.0) * 0.05
		var punta := centro + Vector2(cos(angolo), sin(angolo)) * 38.0
		draw_line(centro, punta, Color(1.0, 0.70, 0.32, 0.55), 4.0, true)
		draw_circle(punta, 5.0, Color(1.0, 0.78, 0.40, 0.80))
var piede: Label
var versione: Label
var fascia: ColorRect
var panel: PanelContainer
var panel_title: Label
var panel_body: VBoxContainer
var first_btn: Button
var nomi := FinestraNomi.new() ## chiede i nomi prima della cooperativa
var selezione := SelezioneMappa.new() ## scelta mappa prima di DeathMatch e Cooperativa Locale
var avversario := SelezioneAvversario.new() ## poi contro chi
var squadra := SelezioneSquadra.new() ## poi la squadra
var _modo_partenza := "" ## "deathmatch" o "coop": cosa parte dopo la carta mappa
var _nomi_coop: Array[String] = []
var impostazioni := Impostazioni.new()

func _ready() -> void:
	_ag().ambiente_ferma()
	_build_ui()
	Musica.in_menu()
	first_btn.grab_focus()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--focus="):
			placche[clampi(int(a.trim_prefix("--focus=")), 0, placche.size() - 1)].grab_focus()
		if a == "--selezione-mappa":
			_apri_selezione("deathmatch")
		if a.begins_with("--screenshot="):
			await get_tree().create_timer(1.2).timeout
			get_viewport().get_texture().get_image().save_png(a.trim_prefix("--screenshot="))
			get_tree().quit()

func _style(bg: Color, border: Color, bw := 1) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(bw)
	s.set_corner_radius_all(4)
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
	b.add_theme_font_override("font", Stile.TITOLI)
	b.add_theme_font_size_override("font_size", 20)
	b.add_theme_color_override("font_color", KHAKI)
	b.add_theme_color_override("font_hover_color", Color(1, 0.86, 0.5))
	b.add_theme_color_override("font_focus_color", Color(1, 0.86, 0.5))
	b.add_theme_color_override("font_disabled_color", Color(0.55, 0.52, 0.45))
	b.add_theme_stylebox_override("normal", _style(Color(0.07, 0.065, 0.05, 0.96), Color(0.45, 0.40, 0.30, 0.95)))
	b.add_theme_stylebox_override("hover", _style(Color(0.16, 0.10, 0.04, 0.97), AMBRA, 2))
	b.add_theme_stylebox_override("focus", _style(Color(0.16, 0.10, 0.04, 0.97), AMBRA, 2))
	b.add_theme_stylebox_override("pressed", _style(Color(0.24, 0.14, 0.04, 0.98), AMBRA, 2))
	b.add_theme_stylebox_override("disabled", _style(Color(0.05, 0.05, 0.045, 0.85), Color(0.28, 0.26, 0.22, 0.8)))
	b.mouse_entered.connect(func() -> void: _ag().ui_hover())
	b.focus_entered.connect(func() -> void: _ag().ui_hover())
	b.pressed.connect(func() -> void: _ag().ui_click(); f.call())
	parent.add_child(b)
	return b

func _placca(nome: String, f: Callable, parent: Node) -> Button:
	var i := placche.size()
	var b := Button.new()
	b.text = nome
	b.tooltip_text = nome
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	## Invisibile: si vede la placca disegnata sulla radio, il testo resta
	## per accessibilita e prove.
	for stato in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_disabled_color"]:
		b.add_theme_color_override(stato, Color(0, 0, 0, 0))
	for stato in ["normal", "hover", "focus", "pressed", "disabled"]:
		b.add_theme_stylebox_override(stato, StyleBoxEmpty.new())
	b.position = MenuRadio.PLACCHE[i].position
	b.size = MenuRadio.PLACCHE[i].size
	var luce := LucePlacca.new()
	luce.quad = PackedVector2Array(MenuRadio.QUAD[i])
	luce.neutralizza = i == 0
	luce.queue_redraw()
	luce.size = MenuRadio.DIMENSIONE
	luce.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(luce)
	luci.append(luce)
	b.mouse_entered.connect(func() -> void: _ag().ui_hover(); b.grab_focus())
	b.focus_entered.connect(func() -> void:
		_ag().ui_hover()
		create_tween().tween_property(luce, "attiva", 1.0, 0.14))
	b.focus_exited.connect(func() -> void:
		create_tween().tween_property(luce, "attiva", 0.0, 0.14))
	b.button_down.connect(func() -> void: luce.attiva = 1.6)
	b.button_up.connect(func() -> void: luce.attiva = 1.0)
	b.pressed.connect(func() -> void: _ag().ui_click(); f.call())
	parent.add_child(b)
	placche.append(b)
	return b

func _build_ui() -> void:
	add_child(vivo)
	var ui := CanvasLayer.new()
	add_child(ui)
	velo = ColorRect.new()
	velo.color = Color(0.01, 0.008, 0.006, 0.10)
	velo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(velo)
	titolo = _label("WAR OR DEATH", 76, CHIARO, ui)
	titolo.add_theme_font_override("font", Stile.TITOLI)
	sottotitolo = _label("[ TACTICAL SQUAD WARFARE ]", 20, AMBRA, ui)
	sottotitolo.add_theme_font_override("font", Stile.TITOLI)
	titolo.visible = false ## titolo e badge sono disegnati sulla radio
	sottotitolo.visible = false
	radio = Control.new()
	radio.size = MenuRadio.DIMENSIONE
	radio.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(radio)
	radio_img = TextureRect.new()
	radio_img.texture = MenuRadio.texture()
	radio_img.size = MenuRadio.DIMENSIONE
	radio_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	radio_img.stretch_mode = TextureRect.STRETCH_SCALE
	radio_img.mouse_filter = Control.MOUSE_FILTER_IGNORE
	radio.add_child(radio_img)
	animazione_radio = AnimazioneRadio.new()
	animazione_radio.size = MenuRadio.DIMENSIONE
	animazione_radio.mouse_filter = Control.MOUSE_FILTER_IGNORE
	radio.add_child(animazione_radio)
	first_btn = _placca("DeathMatch", func() -> void: _apri_selezione("deathmatch"), radio)
	_placca("Cooperativa", _show_coop, radio)
	_placca("Come si gioca", _show_help, radio)
	_placca("Opzioni", _show_options, radio)
	_placca("Crediti", _show_credits, radio)
	_placca("Esci", func() -> void: get_tree().quit(), radio)
	for i in placche.size():
		placche[i].focus_neighbor_top = placche[i].get_path_to(placche[maxi(i - 1, 0)])
		placche[i].focus_neighbor_bottom = placche[i].get_path_to(placche[mini(i + 1, placche.size() - 1)])
	fascia = ColorRect.new()
	fascia.color = Color(0.01, 0.008, 0.006, 0.72)
	fascia.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(fascia)
	piede = _label("Un gioco di Nicholas & Luca  •  Musica: “Before the First Shell Falls”  •  Prototipo", 15, Color(KHAKI, 0.95), ui)
	versione = _label(Carte.VERSIONE, 15, Color(KHAKI, 0.95), ui)
	versione.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	panel = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _style(Color(0.075, 0.075, 0.045, 0.97), Color(0.72, 0.55, 0.28), 3))
	panel.visible = false
	ui.add_child(panel)
	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 12)
	panel.add_child(pv)
	panel_title = _label("", 32, AMBRA, pv)
	panel_title.add_theme_font_override("font", Stile.TITOLI)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	pv.add_child(scroll)
	panel_body = VBoxContainer.new()
	panel_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel_body.add_theme_constant_override("separation", 10)
	scroll.add_child(panel_body)
	var close := _button("←   INDIETRO", pv, func() -> void: panel.visible = false; first_btn.grab_focus())
	close.custom_minimum_size = Vector2(240, 48)
	ui.add_child(nomi)
	nomi.pronti.connect(func(due: Array[String]) -> void: _nomi_coop = due; _apri_selezione("coop"))
	ui.add_child(selezione)
	selezione.scelta.connect(func(_id: String) -> void: avversario.apri(selezione._modo.text))
	selezione.indietro.connect(_torna_da_selezione)
	ui.add_child(avversario)
	avversario.scelta.connect(func(_id: String) -> void: squadra.apri(selezione._modo.text))
	avversario.indietro.connect(func() -> void: selezione.apri(selezione._modo.text))
	ui.add_child(squadra)
	squadra.pronta.connect(_parti)
	squadra.indietro.connect(func() -> void: avversario.apri(selezione._modo.text))
	ui.add_child(impostazioni) ## per ultimo: copre tutto
	impostazioni.visibility_changed.connect(func() -> void: if not impostazioni.visible and panel.visible: _show_options())
	get_viewport().size_changed.connect(_layout)
	_layout()

func _process(dt: float) -> void:
	if not radio:
		return
	_tempo += dt
	if get_viewport().get_visible_rect().size != _ultimo_vp:
		_layout()
	var fuoco := placche.any(func(b: Button) -> bool: return b.has_focus())
	var meta := Vector2.ONE * _radio_scala * (1.012 if fuoco else 1.0)
	radio.scale = radio.scale.lerp(meta, minf(1.0, dt * 10.0))
	## Gracchio raro e breve: statica bassa sotto la musica, LED che
	## sfarfalla e micro vibrazione della radio. Mai sopra la canzone.
	_prossimo_gracchio -= dt
	if _prossimo_gracchio <= 0.0:
		_prossimo_gracchio = randf_range(9.0, 16.0)
		_gracchio_resta = 0.45
		if _ag():
			_ag().suona("radio_statica", Vector3.INF, Vector3.INF, -19.0, 0.10)
	if _gracchio_resta > 0.0:
		_gracchio_resta = maxf(_gracchio_resta - dt, 0.0)
	var g := clampf(_gracchio_resta / 0.45, 0.0, 1.0)
	if animazione_radio:
		animazione_radio.tempo = _tempo
		animazione_radio.gracchio = g
	radio.position = _radio_pos_base + (Vector2(sin(_tempo * 61.0), cos(_tempo * 53.0)) * 1.6 * g if g > 0.0 else Vector2.ZERO)

func _layout() -> void:
	var vp: Vector2 = get_viewport().get_visible_rect().size
	_ultimo_vp = vp
	var k := minf(vp.x / 1920.0, vp.y / 1080.0)
	## Radio intera a sinistra, alta quasi tutto lo schermo come in foto.
	var radio_h := vp.y - 112.0 * k
	_radio_scala = radio_h / MenuRadio.DIMENSIONE.y
	var radio_w := MenuRadio.DIMENSIONE.x * _radio_scala
	_radio_pos_base = Vector2(14.0 * k, 6.0 * k)
	radio.position = _radio_pos_base
	radio.pivot_offset = MenuRadio.DIMENSIONE * Vector2(0.5, 0.5)
	var fuoco := placche.any(func(b: Button) -> bool: return b.has_focus())
	radio.scale = Vector2.ONE * _radio_scala * (1.012 if fuoco else 1.0)
	velo.position = Vector2.ZERO
	velo.size = Vector2(radio_w + 70.0 * k, vp.y)
	fascia.position = Vector2(0, vp.y - 52 * k)
	fascia.size = Vector2(vp.x, 52 * k)
	piede.position = Vector2(radio_w + 44.0 * k, vp.y - 40 * k)
	piede.size = Vector2(maxf(vp.x - radio_w - 340.0 * k, 200.0), 30)
	versione.position = Vector2(vp.x - 260 * k, vp.y - 40 * k)
	versione.size = Vector2(204 * k, 30)
	panel.position = Vector2(radio_w + 64.0 * k, 64 * k)
	panel.size = Vector2(vp.x - radio_w - 128.0 * k, vp.y - 150 * k)

func _open_panel(t: String) -> void:
	panel_title.text = t
	for c in panel_body.get_children():
		c.queue_free()
	panel.visible = true
	panel.modulate.a = 0.0
	var meta := panel.position.x
	panel.position.x = meta + 46.0
	var tw := create_tween().set_parallel()
	tw.tween_property(panel, "modulate:a", 1.0, 0.25)
	tw.tween_property(panel, "position:x", meta, 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func _body_text(t: String) -> void:
	var l := _label(t, 18, CHIARO, panel_body)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

func _show_coop() -> void:
	_open_panel("COOPERATIVA")
	_body_text("In due nella stessa squadra, un soldato a testa a ruota. Il computer gioca dopo tutti e cinque.")
	_button("Cooperativa Locale", panel_body, nomi.apri)
	var online := _button("Cooperativa Online   ·   IN ARRIVO", panel_body, func() -> void: pass)
	online.disabled = true
	online.focus_mode = Control.FOCUS_NONE

func _show_help() -> void:
	_open_panel("COME SI GIOCA")
	_body_text("Comandi la tua squadra di %d operatori, scelti dalla libreria prima della partita. L'avversario lo scegli tu: cinque squadre, dalla piu facile alla piu dura, ognuna con le sue tattiche. Ogni operatore ha 2 azioni a turno: muoversi e sparare (un solo tiro a turno, 75%% di colpire)." % Battle.IN_SQUADRA)
	_body_text("Le coperture dimezzano il danno. Vedi solo cio che vede la tua squadra: il resto e nebbia di guerra.")
	_body_text("VISTA: un soldato vede solo davanti, nella direzione in cui ha camminato, piu chi gli e addosso. Il ventaglio a terra mostra dove guarda. GUARDATI ATTORNO (V, 1 azione) gli fa vedere tutto intorno finche resta li. Se ti sparano dal buio, un ? segna da dove.")
	_body_text("TELECAMERA (T, 1 azione, solo l'Esploratore): si mette nella casella accanto e si sceglie da che parte guarda. Vede a 90 gradi fino a 8 caselle, non attraverso muri e fumo, e non spara. Ne ha una sola: da accanto la riprende con 1 azione, se il nemico la distrugge e persa. Si distrugge con un tiro (75%) o con un'esplosione.")
	_body_text("CARTE: ogni operatore ha la sua mano, al massimo %d. Se ne trovano altre nelle casse segnate in giallo; ogni %d round arrivano rifornimenti." % [Carte.MANO_MASSIMA, Carte.RIFORNIMENTO_OGNI])
	_body_text("TRAPPOLE: claymore (%d danni) e filo a strappo (%d) fermano chi ci passa. Quelle nemiche le scopri solo finendo il movimento li accanto: chi corre non le vede. Disinnescarle costa 1 azione, al Genio niente." % [Carte.CLAYMORE_DANNO, Carte.FILO_DANNO])
	_body_text("AL POSTO DEL TIRO: GUARDIA (G) spara al primo nemico che gli spunta davanti nel turno avversario, al %d%%. SOPPRIMI (R) non fa danni ma toglie 1 azione al bersaglio; il Pesante ne prende due vicini." % Carte.GUARDIA_PERCENTO)
	_body_text("FUOCO INCROCIATO: se due compagni sparano allo stesso nemico da lati opposti, il secondo ignora la copertura.")
	_body_text("FERITE: un colpo pieno puo far sanguinare: -1 vita a turno per %d turni. Si chiude con BENDA (B, 1 azione), un kit o un dardo." % Carte.SANGUE_TURNI)
	_body_text("BARILI: sparaci e scoppiano, %d danni in 3x3. FUOCO: brucia chi ci entra o ci resta. BARRICATE: chiudono un passaggio; %d azioni o un'esplosione per buttarle giu." % [Carte.BARILE_DANNO, Carte.SFONDA_COSTO])
	_body_text("RUMORE: chi si muove due volte nello stesso turno si fa sentire entro %d caselle. ZAINI: chi cade lascia le sue carte, 1 azione per prenderne una." % Carte.RUMORE_RAGGIO)
	_body_text("ARMA SPECIALE: dal round %d, una sola, al centro. %d colpi da %d danni; se chi la porta cade, resta a terra." % [Carte.ARMA_ROUND, Carte.ARMA_COLPI, Carte.ARMA_DANNO])
	_body_text("MEDICO: %d dardi curativi da lontano, e rialza chi e a terra entro %d turni." % [Carte.DARDI, Carte.A_TERRA_TURNI])
	_body_text("COOPERATIVA: in due nella stessa squadra, un soldato a testa a ruota. Il computer gioca dopo tutti e cinque.")
	_body_text("Vince chi elimina la squadra avversaria, oppure chi ha piu vita totale dopo %d round." % BattagliaCarte.ROUND_MASSIMI)
	_body_text("CONTROLLI\nClic: scegli, muovi, spara, gioca una carta, apri una cassa\nTab o 1-5: cambia operatore\nSpazio: fine turno\nV: guardati attorno  •  G: guardia  •  R: sopprimi  •  B: benda\nWASD / frecce: sposta la camera\nQ/E o tasto destro: ruota  •  Rotella: zoom\nEsc: pausa")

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
	mute_fx.add_theme_color_override("font_color", CHIARO)
	mute_fx.toggled.connect(func(on: bool) -> void: _ag().set_muto(on))
	panel_body.add_child(mute_fx)
	var mute := CheckBox.new()
	mute.text = "Musica muta"
	mute.button_pressed = Musica.muto
	mute.add_theme_font_size_override("font_size", 20)
	mute.add_theme_color_override("font_color", CHIARO)
	mute.toggled.connect(func(on: bool) -> void: Musica.set_muto(on))
	panel_body.add_child(mute)
	var full := CheckBox.new()
	full.text = "Schermo intero"
	full.button_pressed = Musica.schermo_intero()
	full.add_theme_font_size_override("font_size", 20)
	full.add_theme_color_override("font_color", CHIARO)
	full.toggled.connect(func(on: bool) -> void: Musica.set_schermo_intero(on))
	panel_body.add_child(full)
	_body_text("In partita la musica si abbassa da sola e risale nel menu. Le scelte restano salvate.")

func _show_credits() -> void:
	_open_panel("CREDITI")
	_body_text("WAR OR DEATH\nUn gioco di Nicholas & Luca.")
	_body_text("Design e decisioni: Nicholas e Luca.\nPrototipo e mappa: Luca.\nRegole, vista e integrazione: squadra IA (Claude, Kael) con Nicholas e Luca.")
	_body_text("Musica: “Before the First Shell Falls”\nCreata da Nicholas con Gemini Pro.")
	_body_text("Audio effetti e voci soldato: Kenney (kenney.nl) CC0; spari reali: kurt via OpenGameArt CC0; passi e ambiente: TinyWorlds, Luke.RUSTLTD, Wolfgang_/Ted Kerr CC0. Dettaglio in docs/CREDITI-AUDIO.md.")
	_body_text("Fatto con Godot. Obiettivo: Steam.")


## DeathMatch e Cooperativa Locale passano dalla scelta della mappa:
## click su una carta (o CASUALE), poi si sceglie la squadra e si parte.
func _apri_selezione(modo: String) -> void:
	_modo_partenza = modo
	panel.visible = false
	selezione.apri("DEATHMATCH  ·  tu contro il computer" if modo == "deathmatch" else "COOPERATIVA LOCALE  ·  in due contro il computer")


func _parti() -> void:
	if _modo_partenza == "coop":
		Musica.vai_coop(_nomi_coop)
	else:
		Musica.vai_partita(true)


func _torna_da_selezione() -> void:
	(placche[1] if _modo_partenza == "coop" else first_btn).grab_focus()
