class_name GameHud
extends CanvasLayer
## HUD di gioco costruita da codice: barra turno, schede operatore cliccabili,
## anteprima tiro, fine turno, banner (passa il PC / vittoria). Testo grande,
## pannelli scuri, contrasto alto: deve leggersi da lontano.

signal end_turn_pressed
signal restart_pressed
signal mode_selected(vs_cpu: bool)
signal unit_card_pressed(unit_id: int)
signal banner_confirmed

const TEAM_NAME := ["BLU", "ROSSI"]
const TEAM_COLOR := [Color(0.35, 0.65, 1.0), Color(1.0, 0.42, 0.36)]

var _turn_label: Label
var _round_label: Label
var _hint_label: Label
var _preview_label: Label
var _log_label: Label
var _cards: Array[Button] = []
var _end_turn_button: Button
var _mode_cpu_button: Button
var _mode_2p_button: Button
var _banner: PanelContainer
var _banner_title: Label
var _banner_body: Label
var _banner_button: Button


func _ready() -> void:
	_build_top_bar()
	_build_cards()
	_build_bottom_bar()
	_build_banner()


func _panel() -> PanelContainer:
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.06, 0.09, 0.88)
	style.border_color = Color(0.65, 0.70, 0.80, 0.65)
	style.set_border_width_all(2)
	style.set_corner_radius_all(10)
	style.set_content_margin_all(12)
	panel.add_theme_stylebox_override("panel", style)
	return panel


func _label(text: String, size: int, color := Color(0.96, 0.95, 0.92)) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	label.add_theme_constant_override("shadow_offset_x", 2)
	label.add_theme_constant_override("shadow_offset_y", 2)
	return label


func _button(text: String, size := 20) -> Button:
	var button := Button.new()
	button.text = text
	button.add_theme_font_size_override("font_size", size)
	for state in ["normal", "hover", "pressed", "disabled"]:
		var style := StyleBoxFlat.new()
		style.set_corner_radius_all(8)
		style.set_content_margin_all(10)
		style.set_border_width_all(2)
		match state:
			"normal":
				style.bg_color = Color(0.14, 0.17, 0.24, 0.95)
				style.border_color = Color(0.65, 0.70, 0.80)
			"hover":
				style.bg_color = Color(0.22, 0.28, 0.40, 0.98)
				style.border_color = Color(1.0, 0.85, 0.30)
			"pressed":
				style.bg_color = Color(0.35, 0.42, 0.20, 0.98)
				style.border_color = Color(0.55, 1.0, 0.45)
			"disabled":
				style.bg_color = Color(0.10, 0.10, 0.12, 0.80)
				style.border_color = Color(0.35, 0.35, 0.38)
		button.add_theme_stylebox_override(state, style)
	button.add_theme_color_override("font_color", Color(0.97, 0.96, 0.93))
	button.add_theme_color_override("font_disabled_color", Color(0.55, 0.55, 0.58))
	return button


func _build_top_bar() -> void:
	var panel := _panel()
	panel.set_anchors_preset(Control.PRESET_TOP_WIDE)
	panel.offset_left = 12
	panel.offset_right = -12
	panel.offset_top = 10
	panel.offset_bottom = 74
	add_child(panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 24)
	panel.add_child(row)
	row.add_child(_label("WAR OR DEATH", 28, Color(1.0, 0.85, 0.30)))
	_turn_label = _label("", 26)
	row.add_child(_turn_label)
	_round_label = _label("", 22, Color(0.80, 0.85, 0.95))
	row.add_child(_round_label)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer)
	_mode_cpu_button = _button("Contro CPU", 18)
	_mode_cpu_button.pressed.connect(func() -> void: mode_selected.emit(true))
	row.add_child(_mode_cpu_button)
	_mode_2p_button = _button("2 giocatori", 18)
	_mode_2p_button.pressed.connect(func() -> void: mode_selected.emit(false))
	row.add_child(_mode_2p_button)
	var restart := _button("Rigioca", 18)
	restart.pressed.connect(func() -> void: restart_pressed.emit())
	row.add_child(restart)


func _build_cards() -> void:
	var panel := _panel()
	panel.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	panel.offset_left = 12
	panel.offset_top = -190
	panel.offset_bottom = 190
	panel.offset_right = 218
	add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	panel.add_child(column)
	column.add_child(_label("LA TUA SQUADRA", 17, Color(0.80, 0.85, 0.95)))
	for i in 5:
		var card := _button("", 19)
		card.alignment = HORIZONTAL_ALIGNMENT_LEFT
		card.custom_minimum_size = Vector2(182, 58)
		var id := i
		card.pressed.connect(func() -> void: unit_card_pressed.emit(id))
		column.add_child(card)
		_cards.append(card)


func _build_bottom_bar() -> void:
	var panel := _panel()
	panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	panel.offset_left = 12
	panel.offset_right = -12
	panel.offset_top = -104
	panel.offset_bottom = -10
	add_child(panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	panel.add_child(row)
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(texts)
	_hint_label = _label("", 21)
	texts.add_child(_hint_label)
	_preview_label = _label("", 21, Color(1.0, 0.55, 0.45))
	texts.add_child(_preview_label)
	_log_label = _label("", 17, Color(0.75, 0.80, 0.90))
	texts.add_child(_log_label)
	_end_turn_button = _button("FINE TURNO ▸", 26)
	_end_turn_button.custom_minimum_size = Vector2(230, 72)
	_end_turn_button.pressed.connect(func() -> void: end_turn_pressed.emit())
	row.add_child(_end_turn_button)


func _build_banner() -> void:
	_banner = PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.03, 0.04, 0.07, 0.97)
	_banner.add_theme_stylebox_override("panel", style)
	_banner.set_anchors_preset(Control.PRESET_FULL_RECT)
	_banner.visible = false
	add_child(_banner)
	var center := CenterContainer.new()
	_banner.add_child(center)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 22)
	center.add_child(column)
	_banner_title = _label("", 52, Color(1.0, 0.85, 0.30))
	_banner_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_banner_title)
	_banner_body = _label("", 24)
	_banner_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_banner_body)
	_banner_button = _button("", 28)
	_banner_button.custom_minimum_size = Vector2(360, 76)
	_banner_button.pressed.connect(func() -> void: banner_confirmed.emit())
	column.add_child(_banner_button)


## Aggiorna tutta l'HUD dallo stato che la squadra di vista puo conoscere.
func refresh(battle: Battle, view_team: int, selected_id: int,
		vs_cpu: bool, human_turn: bool) -> void:
	_turn_label.text = "Turno: %s" % TEAM_NAME[battle.current_team]
	_turn_label.add_theme_color_override("font_color", TEAM_COLOR[battle.current_team])
	_round_label.text = "Round %d/%d" % [battle.round_number, Battle.MAX_ROUNDS]
	_mode_cpu_button.disabled = vs_cpu
	_mode_2p_button.disabled = not vs_cpu
	_end_turn_button.disabled = not human_turn or battle.is_over
	var squad := battle.units.filter(
		func(u: Unit) -> bool: return u.team == view_team)
	squad.sort_custom(func(a: Unit, b: Unit) -> bool: return a.id < b.id)
	for i in _cards.size():
		var unit: Unit = squad[i]
		var card := _cards[i]
		card.set_meta("unit_id", unit.id)
		var hearts := "♥".repeat(maxi(unit.hp, 0)) + "♡".repeat(maxi(Unit.MAX_HP - unit.hp, 0))
		var actions := "●".repeat(unit.ap) + "○".repeat(maxi(Unit.MAX_AP - unit.ap, 0))
		card.text = "%s %s\n%s  %s" % [UnitView.ROLE_LETTER[unit.role],
			UnitView.ROLE_NAME[unit.role], hearts, actions]
		card.disabled = not unit.is_alive() or not human_turn
		card.modulate = Color(1.25, 1.15, 0.75) if unit.id == selected_id else Color.WHITE


func card_unit_id(index: int) -> int:
	return int(_cards[index].get_meta("unit_id", -1))


func set_hint(text: String) -> void:
	_hint_label.text = text


func set_preview(text: String) -> void:
	_preview_label.text = text


func set_log(text: String) -> void:
	_log_label.text = text


func show_banner(title: String, body: String, button_text: String) -> void:
	_banner_title.text = title
	_banner_body.text = body
	_banner_button.text = button_text
	_banner.visible = true


func hide_banner() -> void:
	_banner.visible = false


func banner_visible() -> bool:
	return _banner.visible
