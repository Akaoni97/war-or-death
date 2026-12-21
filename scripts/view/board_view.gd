class_name BoardView
extends Node3D
## Pavimento, muri e casse. Colora le celle: nebbia, celle raggiungibili, bersagli.

const FLOOR_A := Color(0.47, 0.47, 0.44)
const FLOOR_B := Color(0.42, 0.42, 0.40)
const FOG := Color(0.15, 0.17, 0.22)
const REACH := Color(0.16, 0.62, 0.55)
const PATH := Color(0.45, 0.92, 0.78)
const TARGET := Color(0.85, 0.20, 0.14)
const SELECTED := Color(0.95, 0.80, 0.30)
const WALL := Color(0.62, 0.58, 0.50)
const WALL_TOP := Color(0.86, 0.82, 0.72)
const CRATE := Color(0.52, 0.36, 0.19)
const CRATE_TRIM := Color(0.74, 0.55, 0.31)

var _board: Board
var _image: Image
var _texture: ImageTexture


func setup(board: Board) -> void:
	_board = board
	_build_floor()
	_build_walls()
	_build_crates()


func to_world(cell: Vector2i) -> Vector3:
	return Vector3(cell.x - _board.size.x / 2.0 + 0.5, 0, cell.y - _board.size.y / 2.0 + 0.5)


func to_cell(point: Vector3) -> Vector2i:
	return Vector2i(floori(point.x + _board.size.x / 2.0), floori(point.z + _board.size.y / 2.0))


## `marks`: cella -> colore pieno. Le celle fuori da `lit` sono in nebbia.
func paint(lit: Dictionary, marks: Dictionary) -> void:
	for y in _board.size.y:
		for x in _board.size.x:
			var cell := Vector2i(x, y)
			var color := FLOOR_A if (x + y) % 2 == 0 else FLOOR_B
			if not lit.has(cell):
				color = FOG if (x + y) % 2 == 0 else FOG.darkened(0.12)
			if marks.has(cell):
				var mark: Color = marks[cell]
				color = mark if lit.has(cell) else mark.darkened(0.4)
			_image.set_pixel(x, y, color)
	_texture.update(_image)


func _build_floor() -> void:
	_image = Image.create_empty(_board.size.x, _board.size.y, false, Image.FORMAT_RGBA8)
	_image.fill(FOG)
	_texture = ImageTexture.create_from_image(_image)
	var shader_material := ShaderMaterial.new()
	shader_material.shader = preload("res://scripts/view/floor.gdshader")
	shader_material.set_shader_parameter("cells", _texture)
	shader_material.set_shader_parameter("grid", Vector2(_board.size))
	var plane := PlaneMesh.new()
	plane.size = Vector2(_board.size)
	plane.material = shader_material
	_add_mesh(plane).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Bordo del tavolo.
	var kit := MeshKit.new()
	kit.box(Vector3(_board.size.x + 0.5, 0.3, _board.size.y + 0.5), Vector3(0, -0.17, 0), Color(0.20, 0.19, 0.18))
	_add_mesh(kit.build())


func _build_walls() -> void:
	var kit := MeshKit.new()
	for y in _board.size.y:
		for x in _board.size.x:
			var cell := Vector2i(x, y)
			for dir: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN]:
				if not _board.in_bounds(cell + dir) or not _board.has_wall(cell, cell + dir):
					continue
				var center := (to_world(cell) + to_world(cell + dir)) / 2.0
				var size := Vector3(0.16, 1.1, 1.0) if dir == Vector2i.RIGHT else Vector3(1.0, 1.1, 0.16)
				kit.box(size, center + Vector3(0, 0.55, 0), WALL)
				kit.box(size * Vector3(1, 0, 1) + Vector3(0.03, 0.07, 0.03), center + Vector3(0, 1.12, 0), WALL_TOP)
	_add_mesh(kit.build())


func _build_crates() -> void:
	var kit := MeshKit.new()
	for y in _board.size.y:
		for x in _board.size.x:
			var cell := Vector2i(x, y)
			if not _board.is_crate(cell):
				continue
			var base := to_world(cell)
			kit.box(Vector3(0.74, 0.60, 0.74), base + Vector3(0, 0.31, 0), CRATE)
			for side_x: float in [-0.37, 0.37]:
				for side_z: float in [-0.37, 0.37]:
					kit.box(Vector3(0.10, 0.66, 0.10), base + Vector3(side_x, 0.33, side_z), CRATE_TRIM)
			for side: float in [-0.37, 0.37]:
				kit.box(Vector3(0.84, 0.08, 0.10), base + Vector3(0, 0.63, side), CRATE_TRIM)
				kit.box(Vector3(0.10, 0.08, 0.84), base + Vector3(side, 0.63, 0), CRATE_TRIM)
			kit.box(Vector3(0.95, 0.05, 0.10), base + Vector3(0, 0.62, 0), CRATE_TRIM, Basis(Vector3.UP, PI / 4))
	_add_mesh(kit.build())


func _add_mesh(mesh: Mesh) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	add_child(instance)
	return instance
