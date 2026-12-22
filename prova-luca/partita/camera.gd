class_name CameraTavolo
extends Node3D
## WASD o frecce o tasto centrale spostano, Q/E o tasto destro ruotano, rotella zoom.
var cam := Camera3D.new()
var dist := 26.0
var yaw := -28.0
var pitch := 52.0
var goal := Vector3(6, 0, 9)
var limiti := Vector2(24, 18)   # dimensione della mappa, la imposta la partita
var _scossa := 0.0

func _ready() -> void:
	cam.fov = 28; add_child(cam); position = goal; _place()

## Scuote la vista. 0.1 uno sparo, 1 una granata: le scosse non si sommano, vince la piu forte.
func scossa(forza: float) -> void: _scossa = maxf(_scossa, forza)

func look(p: Vector3) -> void: goal = p

func _process(dt: float) -> void:
	var m := Vector3(_k(KEY_D, KEY_RIGHT) - _k(KEY_A, KEY_LEFT), 0, _k(KEY_S, KEY_DOWN) - _k(KEY_W, KEY_UP))
	if m != Vector3.ZERO: _pan(m.normalized() * dist * 0.5 * dt)
	yaw += (_k(KEY_Q, KEY_Q) - _k(KEY_E, KEY_E)) * 90.0 * dt
	position = position.lerp(goal, 1.0 - exp(-8.0 * dt)); _scossa = move_toward(_scossa, 0.0, dt * 2.4); _place()

func _k(a: Key, b: Key) -> float: return float(Input.is_physical_key_pressed(a) or Input.is_physical_key_pressed(b))

func _pan(v: Vector3) -> void:
	goal += v.rotated(Vector3.UP, deg_to_rad(yaw)); goal = goal.clamp(Vector3(0, 0, 0), Vector3(limiti.x, 0, limiti.y))

func _place() -> void:
	var d := Vector3(0, 0, 1).rotated(Vector3.RIGHT, -deg_to_rad(pitch)).rotated(Vector3.UP, deg_to_rad(yaw))
	cam.position = d * dist; cam.basis = Basis.looking_at(-d)
	if _scossa > 0: var k := _scossa * _scossa * dist * 0.012 + _scossa * 0.03; cam.position += cam.basis.x * randf_range(-k, k) + cam.basis.y * randf_range(-k, k)

func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.pressed:
		if ev.button_index == MOUSE_BUTTON_WHEEL_UP: dist = maxf(7, dist * 0.9)
		elif ev.button_index == MOUSE_BUTTON_WHEEL_DOWN: dist = minf(90, dist / 0.9)
	elif ev is InputEventMouseMotion:
		if ev.button_mask & MOUSE_BUTTON_MASK_RIGHT: yaw -= ev.relative.x * 0.3; pitch = clampf(pitch + ev.relative.y * 0.2, 25, 85)
		elif ev.button_mask & MOUSE_BUTTON_MASK_MIDDLE: _pan(Vector3(-ev.relative.x, 0, -ev.relative.y) * dist * 0.0009)
