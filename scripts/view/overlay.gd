class_name Overlay
extends Control
## Pezzo raccolto da claude/vista (Claude), adattato da Kael 21/12/2026
## ai campi della UnitView ufficiale.
## Disegna sopra il tavolo: targhette con lettera e vita, linea di tiro, testi volanti.
## Le targhette hanno dimensione fissa: restano leggibili a ogni zoom.

const DARK := Color(0.04, 0.05, 0.07, 0.88)

var camera: Camera3D
var views: Array[UnitView] = []
## Linea di tiro in anteprima: [da, a, colore], vuota se non serve.
var aim: Array = []

var _floating: Array[Dictionary] = []


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	for item in _floating:
		item.age += delta
	_floating = _floating.filter(func(item: Dictionary) -> bool: return item.age < 1.3)
	queue_redraw()


func float_text(at: Vector3, text: String, color: Color) -> void:
	_floating.append({at = at, text = text, color = color, age = 0.0})


func clear() -> void:
	_floating.clear()
	aim = []


func _draw() -> void:
	if camera == null:
		return
	if not aim.is_empty():
		draw_line(camera.unproject_position(aim[0]), camera.unproject_position(aim[1]), Color(0, 0, 0, 0.6), 6, true)
		draw_line(camera.unproject_position(aim[0]), camera.unproject_position(aim[1]), aim[2], 3, true)
	for view in views:
		if view.visible and view.hp > 0 and not camera.is_position_behind(
				view.global_position + Vector3(0, UnitView.HEIGHT, 0)):
			_draw_tag(view)
	for item in _floating:
		var at := camera.unproject_position(item.at) - Vector2(0, 26 + item.age * 34)
		_text(at, item.text, 26, item.color, 1.0 - smoothstep(0.8, 1.3, item.age))


func _draw_tag(view: UnitView) -> void:
	var top := camera.unproject_position(view.global_position + Vector3(0, UnitView.HEIGHT, 0))
	var box := Rect2(top - Vector2(35, 26), Vector2(70, 22))
	draw_rect(box, DARK)
	draw_rect(box, UnitView.TEAM_COLOR[view.team], false, 2)
	draw_rect(Rect2(box.position, Vector2(22, 22)), UnitView.TEAM_COLOR[view.team])
	_text(box.position + Vector2(11, 17), view.letter(), 17, Color.WHITE)
	for i in Unit.MAX_HP:
		var pip := Rect2(box.position + Vector2(27 + i * 10, 5), Vector2(8, 12))
		draw_rect(pip, Color(0.45, 0.92, 0.45) if i < view.hp else Color(0.28, 0.29, 0.32))


## Testo centrato con contorno scuro.
func _text(center: Vector2, text: String, font_size: int, color: Color, alpha := 1.0) -> void:
	var font := get_theme_default_font()
	var at := center - Vector2(font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x / 2, 0)
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 6, Color(0, 0, 0, alpha))
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(color, alpha))
