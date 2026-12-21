class_name BoardView
extends Node3D
## Vista del tavolo tattico: pavimento unico, muri sottili sui bordi cella,
## casse, zone riconoscibili ed evidenziazioni. Nessuna regola qui dentro:
## disegna cio che Battle/Board dicono.
## Pavimento a shader con nebbia per cella e muri/casse fusi in una mesh:
## pezzi raccolti da claude/vista (Claude: floor.gdshader, MeshKit, paint),
## adattati da Kael 21/12/2026 alla palette e alle zone ufficiali.

const TILE := 1.0

var board_size := Vector2i(14, 10)

const FLOOR_A := Color(0.30, 0.32, 0.36)
const FLOOR_B := Color(0.26, 0.28, 0.32)
const FOG_TINT := Color(0.09, 0.10, 0.14)

var _image: Image
var _texture: ImageTexture
var _lit: Dictionary = {}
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


## Nebbia sul pavimento: celle fuori vista scure. `lit` = celle che la
## squadra di vista puo vedere (le calcola main con le regole di vista).
func paint_fog(lit: Dictionary) -> void:
	_lit = lit
	if _image == null:
		return
	for y in board_size.y:
		for x in board_size.x:
			var cell := Vector2i(x, y)
			var color := _cell_color(cell)
			if not lit.has(cell):
				color = color.lerp(FOG_TINT, 0.78)
			_image.set_pixel(x, y, color)
	_texture.update(_image)


func is_lit(cell: Vector2i) -> bool:
	return _lit.has(cell)


func _cell_color(cell: Vector2i) -> Color:
	var color := FLOOR_A if (cell.x + cell.y) % 2 == 0 else FLOOR_B
	if cell.x == 0:
		color = color.lerp(Color(0.15, 0.45, 1.0), 0.28)  # schieramento blu
	elif cell.x == board_size.x - 1:
		color = color.lerp(Color(1.0, 0.25, 0.18), 0.28)  # schieramento rosso
	elif cell.x >= 4 and cell.x <= 10 and cell.y >= 3 and cell.y <= 6:
		color = color.lerp(Color(0.95, 0.75, 0.30), 0.14)  # magazzino
	return color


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
		label.position.y = 2.55  # sopra la targhetta Overlay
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
	# Bordo tavolo.
	_box(self, Vector3(0, -0.16, 0), Vector3(w + 1.6, 0.22, h + 1.6),
		Color(0.10, 0.09, 0.08))
	# Pavimento unico a shader (Claude): un pixel per cella, griglia dal
	# fragment. I colori cella li scrive paint_fog.
	_image = Image.create_empty(board_size.x, board_size.y, false,
		Image.FORMAT_RGBA8)
	for y in board_size.y:
		for x in board_size.x:
			_image.set_pixel(x, y, _cell_color(Vector2i(x, y)))
	_texture = ImageTexture.create_from_image(_image)
	var shader_material := ShaderMaterial.new()
	shader_material.shader = preload("res://scripts/view/floor.gdshader")
	shader_material.set_shader_parameter("cells", _texture)
	shader_material.set_shader_parameter("grid", Vector2(board_size))
	var plane := PlaneMesh.new()
	plane.size = Vector2(w, h)
	plane.material = shader_material
	var floor_mi := MeshInstance3D.new()
	floor_mi.mesh = plane
	floor_mi.position.y = 0.001
	floor_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(floor_mi)
	_lit = {}


func _build_zones() -> void:
	# Tinte di zona nel colore cella (vedi _cell_color); qui le etichette.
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


func _add_kit(kit: MeshKit) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = kit.build()
	add_child(mi)


func _build_walls(board: Board) -> void:
	# Tutti i muri in una sola mesh (MeshKit di Claude): una draw call.
	var kit := MeshKit.new()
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
			kit.box(Vector3(length, 1.1, 0.16), center + Vector3(0, 0.55, 0), wall_color)
			kit.box(Vector3(length, 0.07, 0.24), center + Vector3(0, 1.13, 0), cap_color)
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
			kit.box(Vector3(0.16, 1.1, length), center + Vector3(0, 0.55, 0), wall_color)
			kit.box(Vector3(0.24, 0.07, length), center + Vector3(0, 1.13, 0), cap_color)
	_add_kit(kit)


func _build_crates(board: Board) -> void:
	var kit := MeshKit.new()
	var wood := Color(0.58, 0.40, 0.20)
	var wood_dark := Color(0.42, 0.28, 0.13)
	for x in board_size.x:
		for y in board_size.y:
			var cell := Vector2i(x, y)
			if not board.is_crate(cell):
				continue
			var pos := cell_to_world(cell)
			kit.box(Vector3(0.92, 0.72, 0.92), pos + Vector3(0, 0.36, 0), wood)
			kit.box(Vector3(0.98, 0.07, 0.98), pos + Vector3(0, 0.75, 0), wood_dark)
			for offset in [-0.30, 0.30]:
				kit.box(Vector3(0.12, 0.72, 0.03), pos + Vector3(offset, 0.36, 0.47), wood_dark)
				kit.box(Vector3(0.12, 0.72, 0.03), pos + Vector3(offset, 0.36, -0.47), wood_dark)
	_add_kit(kit)
