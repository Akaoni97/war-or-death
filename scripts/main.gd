extends Node3D
## WAR OR DEATH - scheletro di partenza della repo.
## Tavolo tattico di prova: griglia, coperture e segnaposto 5 contro 5.
## Il gameplay a turni vero si costruisce da qui, dopo le decisioni di design.

const GRID_W := 14
const GRID_H := 10
const TILE := 1.0

func _ready() -> void:
	_build_light_and_camera()
	_build_board()
	_build_cover()
	_build_operators()
	_build_hud()
	print("WAR OR DEATH: scheletro repo avviato, griglia %dx%d, operatori 5v5" % [GRID_W, GRID_H])

func _mat(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.9
	return m

func _box(pos: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = _mat(color)
	mi.mesh = mesh
	mi.position = pos
	add_child(mi)
	return mi

func _build_light_and_camera() -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -35, 0)
	sun.light_energy = 1.1
	sun.shadow_enabled = true
	add_child(sun)
	var cam := Camera3D.new()
	cam.look_at_from_position(Vector3(0, 13.5, 10.5), Vector3(0, 0, -0.5), Vector3.UP)
	add_child(cam)

func _build_board() -> void:
	for x in GRID_W:
		for z in GRID_H:
			var shade := 0.16 if (x + z) % 2 == 0 else 0.20
			_box(Vector3(x - GRID_W / 2.0 + 0.5, -0.06, z - GRID_H / 2.0 + 0.5),
				Vector3(TILE * 0.96, 0.12, TILE * 0.96), Color(shade, shade * 1.05, shade * 1.15))

func _build_cover() -> void:
	# Blocchi segnaposto: magazzino al centro, uffici ai lati, angoli ciechi.
	var wall := Color(0.45, 0.42, 0.38)
	var crate := Color(0.55, 0.40, 0.22)
	_box(Vector3(-1.5, 0.7, 0), Vector3(3.0, 1.4, 0.35), wall)
	_box(Vector3(1.5, 0.7, 0), Vector3(3.0, 1.4, 0.35), wall)
	_box(Vector3(-4.5, 0.7, -2.5), Vector3(0.35, 1.4, 3.0), wall)
	_box(Vector3(4.5, 0.7, 2.5), Vector3(0.35, 1.4, 3.0), wall)
	_box(Vector3(-3.0, 0.35, 2.5), Vector3(1.0, 0.7, 1.0), crate)
	_box(Vector3(3.0, 0.35, -2.5), Vector3(1.0, 0.7, 1.0), crate)
	_box(Vector3(0, 0.35, 3.2), Vector3(1.4, 0.7, 0.8), crate)
	_box(Vector3(0, 0.35, -3.2), Vector3(1.4, 0.7, 0.8), crate)

func _operator(pos: Vector3, color: Color) -> void:
	var mi := MeshInstance3D.new()
	var mesh := CapsuleMesh.new()
	mesh.radius = 0.28
	mesh.height = 1.05
	mesh.material = _mat(color)
	mi.mesh = mesh
	mi.position = pos + Vector3(0, 0.55, 0)
	add_child(mi)
	_box(pos + Vector3(0, 0.03, 0), Vector3(0.72, 0.06, 0.72), color.darkened(0.35))

func _build_operators() -> void:
	for i in 5:
		_operator(Vector3(-5.5 + i * 0.0, 0, -3.6 + i * 1.8), Color(0.15, 0.45, 0.95))
		_operator(Vector3(5.5, 0, 3.6 - i * 1.8), Color(0.90, 0.22, 0.18))

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var label := Label.new()
	label.text = "WAR OR DEATH\nScheletro repo Godot - tavolo tattico 5 contro 5 (gameplay da costruire)"
	label.position = Vector2(24, 18)
	label.add_theme_font_size_override("font_size", 26)
	label.add_theme_color_override("font_color", Color(0.95, 0.93, 0.88))
	label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	label.add_theme_constant_override("shadow_offset_x", 2)
	label.add_theme_constant_override("shadow_offset_y", 2)
	layer.add_child(label)
