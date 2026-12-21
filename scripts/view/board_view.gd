class_name BoardView
extends Node3D
## Vista del tavolo tattico: pavimento unico, muri sottili sui bordi cella,
## casse, zone riconoscibili ed evidenziazioni. Nessuna regola qui dentro:
## disegna cio che Battle/Board dicono.

const TILE := 1.0

var board_size := Vector2i(14, 10)

var _move_marks: Array[MeshInstance3D] = []
var _target_marks: Array[Node3D] = []
var _selected_mark: MeshInstance3D
var _hover_mark: MeshInstance3D


func cell_to_world(cell: Vector2i) -> Vector3:
	return Vector3(cell.x - board_size.x / 2.0 + 0.5, 0.0,
		cell.y - board_size.y / 2.0 + 0.5) * TILE


func world_to_cell(world: Vector3) -> Vector2i:
	return Vector2i(floori(world.x / TILE + board_size.x / 2.0),
		floori(world.z / TILE + board_size.y / 2.0))


func in_bounds(cell: Vector2i) -> bool:
	return Rect2i(Vector2i.ZERO, board_size).has_point(cell)


func build(board: Board) -> void:
	board_size = board.size
	_build_floor()
	_build_zones()
	_build_walls(board)
	_build_crates(board)
	_selected_mark = _flat_ring(Color(1.0, 0.85, 0.15), 0.46, 0.035)
	_hover_mark = _flat_ring(Color(1.0, 1.0, 1.0, 0.55), 0.48, 0.03)
	_hover_mark.visible = false


func show_moves(cells: Array) -> void:
	clear_moves()
	for cell: Vector2i in cells:
		var mark := _flat_box(cell_to_world(cell) + Vector3(0, 0.025, 0),
			Vector3(0.86, 0.03, 0.86), Color(0.25, 0.95, 0.45, 0.38))
		_move_marks.append(mark)


func clear_moves() -> void:
	for mark in _move_marks:
		mark.queue_free()
	_move_marks.clear()


## Bersagli sparabili: anello rosso + percentuale sopra l'operatore.
func show_targets(targets: Array) -> void:
	clear_targets()
	for entry: Dictionary in targets:
		var holder := Node3D.new()
		holder.position = cell_to_world(entry.cell)
		add_child(holder)
		var ring := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = 0.38
		torus.outer_radius = 0.47
		torus.rings = 24
		torus.ring_segments = 6
		torus.material = _mat(Color(1.0, 0.2, 0.15), true)
		ring.mesh = torus
		ring.position.y = 0.06
		holder.add_child(ring)
		var label := Label3D.new()
		label.text = "%d%%" % int(entry.chance)
		label.font_size = 96
		label.pixel_size = 0.005
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.modulate = Color(1.0, 0.35, 0.3)
		label.outline_size = 18
		label.outline_modulate = Color(0, 0, 0)
		label.position.y = 2.10
		holder.add_child(label)
		_target_marks.append(holder)


func clear_targets() -> void:
	for mark in _target_marks:
		mark.queue_free()
	_target_marks.clear()


func set_selected(cell: Variant) -> void:
	_selected_mark.visible = cell is Vector2i
	if cell is Vector2i:
		_selected_mark.position = cell_to_world(cell) + Vector3(0, 0.04, 0)


func set_hover(cell: Variant) -> void:
	_hover_mark.visible = cell is Vector2i and in_bounds(cell)
	if _hover_mark.visible:
		_hover_mark.position = cell_to_world(cell) + Vector3(0, 0.035, 0)


func _mat(color: Color, unshaded := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.92
	if color.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if unshaded:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m


func _box(parent: Node3D, pos: Vector3, size: Vector3, color: Color,
		unshaded := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = _mat(color, unshaded)
	mi.mesh = mesh
	mi.position = pos
	parent.add_child(mi)
	return mi


func _flat_box(pos: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	return _box(self, pos, size, color, true)


func _flat_ring(color: Color, radius: float, height: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = radius - 0.055
	torus.outer_radius = radius
	torus.rings = 32
	torus.ring_segments = 6
	torus.material = _mat(color, true)
	mi.mesh = torus
	mi.position.y = height
	add_child(mi)
	return mi


func _build_floor() -> void:
	var w := board_size.x * TILE
	var h := board_size.y * TILE
	# Un solo pezzo di pavimento (niente una mesh per casella) + bordo tavolo.
	_box(self, Vector3(0, -0.16, 0), Vector3(w + 1.6, 0.22, h + 1.6),
		Color(0.10, 0.09, 0.08))
	_box(self, Vector3(0, -0.05, 0), Vector3(w, 0.1, h), Color(0.23, 0.25, 0.28))
	# Scacchiera leggera: strisce alternate in un'unica direzione, poche mesh.
	for x in board_size.x:
		if x % 2 == 0:
			_box(self, Vector3(x - w / 2.0 + 0.5, 0.006, 0), Vector3(1, 0.012, h),
				Color(0.27, 0.29, 0.33))
	# Griglia.
	var line := Color(0.55, 0.60, 0.68, 0.55)
	for x in board_size.x + 1:
		_flat_box(Vector3(x - w / 2.0, 0.015, 0), Vector3(0.025, 0.012, h), line)
	for y in board_size.y + 1:
		_flat_box(Vector3(0, 0.015, y - h / 2.0), Vector3(w, 0.012, 0.025), line)


func _build_zones() -> void:
	# Zone leggibili a colpo d'occhio: schieramenti e magazzino centrale.
	_flat_box(Vector3(-board_size.x / 2.0 + 0.5, 0.02, 0),
		Vector3(1, 0.015, board_size.y), Color(0.15, 0.45, 1.0, 0.20))
	_flat_box(Vector3(board_size.x / 2.0 - 0.5, 0.02, 0),
		Vector3(1, 0.015, board_size.y), Color(1.0, 0.25, 0.18, 0.20))
	_flat_box(Vector3(0.5, 0.018, 0), Vector3(6, 0.012, 3.4),
		Color(0.95, 0.75, 0.30, 0.10))
	_floor_label("MAGAZZINO", Vector3(-2.4, 0.03, -2.3), Color(0.95, 0.80, 0.40, 0.75))
	_floor_label("UFFICI", Vector3(-5.0, 0.03, 3.6), Color(0.75, 0.85, 1.0, 0.65))
	_floor_label("UFFICI", Vector3(5.0, 0.03, -3.6), Color(1.0, 0.75, 0.70, 0.65))


func _floor_label(text: String, pos: Vector3, color: Color) -> void:
	var label := Label3D.new()
	label.text = text
	label.font_size = 128
	label.pixel_size = 0.0045
	label.modulate = color
	label.outline_size = 10
	label.outline_modulate = Color(0, 0, 0, 0.55)
	label.position = pos
	label.rotation_degrees = Vector3(-90, 0, 0)
	add_child(label)


func _build_walls(board: Board) -> void:
	var wall_color := Color(0.62, 0.58, 0.50)
	var cap_color := Color(0.80, 0.74, 0.62)
	# Muri orizzontali (tra riga y e y+1), uniti in tratti continui.
	for y in board_size.y - 1:
		var x := 0
		while x < board_size.x:
			if not board.has_wall(Vector2i(x, y), Vector2i(x, y + 1)):
				x += 1
				continue
			var start := x
			while x < board_size.x and board.has_wall(Vector2i(x, y), Vector2i(x, y + 1)):
				x += 1
			var length := float(x - start)
			var center := Vector3(start + length / 2.0 - board_size.x / 2.0, 0,
				y + 1 - board_size.y / 2.0)
			_box(self, center + Vector3(0, 0.55, 0), Vector3(length, 1.1, 0.16), wall_color)
			_box(self, center + Vector3(0, 1.13, 0), Vector3(length, 0.07, 0.24), cap_color)
	# Muri verticali (tra colonna x e x+1).
	for x in board_size.x - 1:
		var y := 0
		while y < board_size.y:
			if not board.has_wall(Vector2i(x, y), Vector2i(x + 1, y)):
				y += 1
				continue
			var start := y
			while y < board_size.y and board.has_wall(Vector2i(x, y), Vector2i(x + 1, y)):
				y += 1
			var length := float(y - start)
			var center := Vector3(x + 1 - board_size.x / 2.0, 0,
				start + length / 2.0 - board_size.y / 2.0)
			_box(self, center + Vector3(0, 0.55, 0), Vector3(0.16, 1.1, length), wall_color)
			_box(self, center + Vector3(0, 1.13, 0), Vector3(0.24, 0.07, length), cap_color)


func _build_crates(board: Board) -> void:
	var wood := Color(0.58, 0.40, 0.20)
	var wood_dark := Color(0.42, 0.28, 0.13)
	for x in board_size.x:
		for y in board_size.y:
			var cell := Vector2i(x, y)
			if not board.is_crate(cell):
				continue
			var pos := cell_to_world(cell)
			_box(self, pos + Vector3(0, 0.36, 0), Vector3(0.92, 0.72, 0.92), wood)
			_box(self, pos + Vector3(0, 0.75, 0), Vector3(0.98, 0.07, 0.98), wood_dark)
			for offset in [-0.30, 0.30]:
				_box(self, pos + Vector3(offset, 0.36, 0.47), Vector3(0.12, 0.72, 0.03), wood_dark)
				_box(self, pos + Vector3(offset, 0.36, -0.47), Vector3(0.12, 0.72, 0.03), wood_dark)
