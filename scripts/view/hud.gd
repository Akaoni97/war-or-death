class_name Hud
extends CanvasLayer
## Turno, schede della squadra, informazioni sul bersaglio, messaggi, schermate a tutto campo.

signal end_turn_pressed
signal continue_pressed
signal card_pressed(unit_id: int)

const BACK := Color(0.05, 0.06, 0.09, 0.92)
const TEXT := Color(0.96, 0.95, 0.91)
const LOG_LINES := 6

@onready var overlay: Overlay = %Overlay
@onready var _root: Control = %Root
@onready var _turn: Label = %Turn
@onready var _round: Label = %Round
@onready var _log: RichTextLabel = %Log
@onready var _info_panel: Control = %InfoPanel
@onready var _info: Label = %Info
@onready var _cards: HBoxContainer = %Cards
@onready var _end_turn: Button = %EndTurn
@onready var _screen: ColorRect = %Screen
@onready var _screen_title: Label = %ScreenTitle
@onready var _screen_text: Label = %ScreenText
@onready var _screen_button: Button = %ScreenButton
@onready var _perf: Label = %Perf

var _lines: Array[String] = []


func _ready() -> void:
	_root.theme = _make_theme()
	_end_turn.pressed.connect(end_turn_pressed.emit)
	_screen_button.pressed.connect(continue_pressed.emit)
	_perf.visible = false
	set_info("")


func _process(_delta: float) -> void:
	if _perf.visible:
		_perf.text = "%d FPS   %s   %s" % [Engine.get_frames_per_second(),
			RenderingServer.get_video_adapter_name(), RenderingServer.get_current_rendering_method()]


func toggle_perf() -> void:
	_perf.visible = not _perf.visible


## `opaque` nasconde del tutto il tavolo: serve quando il PC passa di mano.
func show_screen(title: String, text: String, button: String, color: Color, opaque: bool) -> void:
	_screen.color = Color(0.04, 0.05, 0.07, 1.0 if opaque else 0.55)
	_screen_title.text = title
	_screen_title.add_theme_color_override("font_color", color.lightened(0.25))
	_screen_text.text = text
	_screen_button.text = button
	_screen.visible = true


func hide_screen() -> void:
	_screen.visible = false


func is_screen_open() -> bool:
	return _screen.visible


func is_table_hidden() -> bool:
	return _screen.visible and _screen.color.a == 1.0


func set_turn(team: int, round_number: int) -> void:
	_turn.text = "TURNO %s" % UnitView.TEAM_NAMES[team].to_upper()
	_turn.add_theme_color_override("font_color", UnitView.TEAM_COLORS[team].lightened(0.3))
	_round.text = "Round %d di %d" % [round_number, Battle.MAX_ROUNDS]


func set_info(text: String) -> void:
	_info.text = text
	_info_panel.visible = text != ""


func add_line(text: String) -> void:
	_lines.append(text)
	if _lines.size() > LOG_LINES:
		_lines.pop_front()
	_log.text = "\n".join(_lines)


func clear_log() -> void:
	_lines.clear()
	_log.text = ""


## Schede della squadra che guarda. `shown_hp`: vita mostrata sul tavolo, per id.
## `playing`: puo dare ordini adesso.
func set_squad(squad: Array[Unit], shown_hp: Dictionary, selected: Unit, playing: bool) -> void:
	while _cards.get_child_count() < squad.size():
		var card := Button.new()
		card.custom_minimum_size = Vector2(158, 78)
		card.focus_mode = Control.FOCUS_NONE
		card.alignment = HORIZONTAL_ALIGNMENT_LEFT
		card.add_theme_font_size_override("font_size", 15)
		var index := _cards.get_child_count()
		card.pressed.connect(func() -> void: card_pressed.emit(card.get_meta("unit", index)))
		_cards.add_child(card)
	var ready := 0
	for i in squad.size():
		var unit := squad[i]
		var card: Button = _cards.get_child(i)
		var hp: int = shown_hp[unit.id]
		card.set_meta("unit", unit.id)
		card.disabled = hp == 0 or not playing
		card.modulate.a = 1.0 if hp > 0 else 0.45
		var status := "ELIMINATO"
		if hp > 0:
			status = "Vita %d/%d   Azioni %d\n%s" % [hp, Unit.MAX_HP, unit.ap,
				"Ha sparato" if unit.has_shot else ("Tiro pronto" if unit.ap > 0 else "Finito")]
			ready += int(unit.ap > 0)
		card.text = "%d  %s\n%s" % [i + 1, UnitView.ROLE_NAMES[unit.role].to_upper(), status]
		var border := Color(1.0, 0.86, 0.30) if unit == selected else UnitView.TEAM_COLORS[unit.team].darkened(0.2)
		for state: String in ["normal", "hover", "pressed", "disabled"]:
			card.add_theme_stylebox_override(state, _style(BACK, border, 3 if unit == selected else 1))
	_end_turn.disabled = not playing
	_end_turn.text = "FINE TURNO\n%s" % ("tutti hanno finito" if ready == 0 else "%d con azioni" % ready)


func _make_theme() -> Theme:
	var theme := Theme.new()
	theme.default_font_size = 17
	theme.set_stylebox("panel", "PanelContainer", _style(BACK, Color(0.35, 0.37, 0.42), 1))
	theme.set_color("font_color", "Label", TEXT)
	for state: String in ["font_color", "font_hover_color", "font_pressed_color"]:
		theme.set_color(state, "Button", TEXT)
	theme.set_color("font_disabled_color", "Button", Color(0.70, 0.70, 0.70))
	theme.set_stylebox("normal", "Button", _style(Color(0.16, 0.30, 0.26), Color(0.45, 0.85, 0.70), 2))
	theme.set_stylebox("hover", "Button", _style(Color(0.22, 0.42, 0.36), Color(0.60, 1.0, 0.85), 2))
	theme.set_stylebox("pressed", "Button", _style(Color(0.10, 0.20, 0.17), Color(0.45, 0.85, 0.70), 2))
	theme.set_stylebox("disabled", "Button", _style(BACK, Color(0.35, 0.37, 0.42), 1))
	return theme


func _style(back: Color, border: Color, width: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = back
	style.border_color = border
	style.set_border_width_all(width)
	style.set_corner_radius_all(4)
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 7
	style.content_margin_bottom = 7
	return style
