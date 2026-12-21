class_name CameraRig
extends Node3D
## Pezzo raccolto da claude/vista (Claude), adattato da Kael 21/12/2026:
## inquadratura iniziale uguale alla vista ufficiale (schede a sinistra).
## Camera del tavolo: WASD/frecce o tasto centrale spostano, Q/E o tasto destro ruotano, rotella zoom.

const PITCH := deg_to_rad(-53)
const ZOOM_MIN := 7.0
const ZOOM_MAX := 24.0
const START_ZOOM := 16.6

var camera := Camera3D.new()
var enabled := false
var limits := Vector2(5, 4)

var _zoom := START_ZOOM


func _ready() -> void:
	camera.fov = 42
	add_child(camera)
	reset()


func reset() -> void:
	position = Vector3(-1.0, 0, 0.35)  # compensa schede a sinistra e barra sotto
	rotation = Vector3.ZERO
	_zoom = START_ZOOM
	_place_camera()


func _process(delta: float) -> void:
	if not enabled:
		return
	var move := Vector2(_axis(KEY_A, KEY_LEFT, KEY_D, KEY_RIGHT), _axis(KEY_W, KEY_UP, KEY_S, KEY_DOWN))
	if move != Vector2.ZERO:
		_pan(move.normalized() * _zoom * 0.6 * delta)
	rotate_y(_axis(KEY_Q, KEY_Q, KEY_E, KEY_E) * 1.8 * delta)


func _unhandled_input(event: InputEvent) -> void:
	if not enabled:
		return
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_set_zoom(_zoom * 0.9)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_set_zoom(_zoom / 0.9)
	elif event is InputEventMouseMotion:
		if event.button_mask & MOUSE_BUTTON_MASK_RIGHT:
			rotate_y(-event.relative.x * 0.006)
		elif event.button_mask & MOUSE_BUTTON_MASK_MIDDLE:
			_pan(-event.relative * _zoom * 0.0011)


func _axis(minus_a: Key, minus_b: Key, plus_a: Key, plus_b: Key) -> float:
	var minus := Input.is_physical_key_pressed(minus_a) or Input.is_physical_key_pressed(minus_b)
	var plus := Input.is_physical_key_pressed(plus_a) or Input.is_physical_key_pressed(plus_b)
	return float(plus) - float(minus)


func _pan(amount: Vector2) -> void:
	position += basis * Vector3(amount.x, 0, amount.y)
	position.x = clampf(position.x, -limits.x, limits.x)
	position.z = clampf(position.z, -limits.y, limits.y)


func _set_zoom(value: float) -> void:
	_zoom = clampf(value, ZOOM_MIN, ZOOM_MAX)
	_place_camera()


func _place_camera() -> void:
	camera.rotation = Vector3(PITCH, 0, 0)
	camera.position = camera.basis.z * _zoom
