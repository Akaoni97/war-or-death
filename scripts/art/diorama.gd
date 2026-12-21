class_name Diorama
extends Node3D
## Plastico della mappa: pavimento, muri, coperture, arredi, cornice. Costruito da una Board.
## Nessuna regola qui. Il centro del campo e l'origine, una cella misura 1.
##
## Uso: build(board), poi paint(lit, marks) quando cambia cio che si vede.

## Fascia decorata attorno al campo, in celle. Qui stanno solo arredi: non si gioca.
const MARGIN := 2
const CONTACT_PIXELS := 16
const LAYERS := {"c": 0, "p": 1, "a": 2, "t": 3}
## Materiale di ogni cella della mappa di prova: c cemento, p parquet, a asfalto.
const FIRST_SLICE_ZONES: Array[String] = [
	"aacccccccppppa", "aacccccccppppa", "aacccccccppppa", "aacccccccppppa", "aaccccccccccaa",
	"aaccccccccccaa", "appppcccccccaa", "appppcccccccaa", "appppcccccccaa", "appppcccccccaa"]
## Coperture basse: aspetto diverso, stessa regola per tutte.
const COVERS: Array[String] = ["cop_casse", "cop_fusti", "cop_munizioni", "cop_sacchi", "cop_scatole"]
const WALLS: Array[String] = ["muro_a", "muro_b", "muro_c"]

var _board: Board
var _zones: Array[String]
var _grid: Vector2i
var _cells: Image
var _marks: Image
var _cells_texture: ImageTexture
var _marks_texture: ImageTexture


func build(board: Board, zones: Array[String] = FIRST_SLICE_ZONES) -> void:
	_board = board
	_zones = zones
	_grid = board.size + Vector2i.ONE * MARGIN * 2
	_build_floor()
	_build_walls()
	_build_covers()
	_build_surroundings()
	_build_decals()
	_build_frame()


func to_world(cell: Vector2i) -> Vector3:
	return Vector3(cell.x - _board.size.x / 2.0 + 0.5, 0, cell.y - _board.size.y / 2.0 + 0.5)


func to_cell(point: Vector3) -> Vector2i:
	return Vector2i(floori(point.x + _board.size.x / 2.0), floori(point.z + _board.size.y / 2.0))


## `lit`: celle in vista (le altre vanno in nebbia). `marks`: cella -> colore da evidenziare.
func paint(lit: Dictionary, marks: Dictionary) -> void:
	_marks.fill(Color(0, 0, 0, 0))
	for y in _board.size.y:
		for x in _board.size.x:
			var cell := Vector2i(x, y)
			var pixel := cell + Vector2i.ONE * MARGIN
			_cells.set_pixelv(pixel, Color8(_layer(cell), 255 if lit.has(cell) else 0, 0))
			if marks.has(cell):
				_marks.set_pixelv(pixel, marks[cell])
	_cells_texture.update(_cells)
	_marks_texture.update(_marks)


func _layer(cell: Vector2i) -> int:
	if not _board.in_bounds(cell):
		return LAYERS.t
	if cell.y >= _zones.size() or cell.x >= _zones[cell.y].length():
		return LAYERS.c
	return LAYERS[_zones[cell.y][cell.x]]


func _build_floor() -> void:
	_cells = Image.create_empty(_grid.x, _grid.y, false, Image.FORMAT_RGB8)
	_marks = Image.create_empty(_grid.x, _grid.y, false, Image.FORMAT_RGBA8)
	for y in _grid.y:
		for x in _grid.x:
			_cells.set_pixel(x, y, Color8(_layer(Vector2i(x, y) - Vector2i.ONE * MARGIN), 255, 0))
	_cells_texture = ImageTexture.create_from_image(_cells)
	_marks_texture = ImageTexture.create_from_image(_marks)
	var material := ShaderMaterial.new()
	material.shader = preload("res://scripts/art/diorama_floor.gdshader")
	material.set_shader_parameter("albedo_layers", ArtKit.texture("floors_albedo"))
	material.set_shader_parameter("normal_layers", ArtKit.texture("floors_normal"))
	material.set_shader_parameter("cells", _cells_texture)
	material.set_shader_parameter("marks", _marks_texture)
	material.set_shader_parameter("contact", ImageTexture.create_from_image(_contact_shadows()))
	material.set_shader_parameter("grid", Vector2(_grid))
	var plane := PlaneMesh.new()
	plane.size = Vector2(_grid)
	_add(plane, material).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Ombra morbida dove muri e casse toccano terra. Calcolata una volta: a ogni fotogramma non costa nulla.
func _contact_shadows() -> Image:
	var image := Image.create_empty(_grid.x * CONTACT_PIXELS, _grid.y * CONTACT_PIXELS, false, Image.FORMAT_L8)
	image.fill(Color.WHITE)
	for y in _board.size.y:
		for x in _board.size.x:
			var cell := Vector2i(x, y)
			var center := Vector2(cell) + Vector2(0.5, 0.5)
			if _board.is_crate(cell):
				_stamp(image, center, Vector2(0.40, 0.40), 0.30)
			if _wall_at(cell, Vector2i.RIGHT):
				_stamp(image, center + Vector2(0.5, 0), Vector2(0.08, 0.5), 0.38)
			if _wall_at(cell, Vector2i.DOWN):
				_stamp(image, center + Vector2(0, 0.5), Vector2(0.5, 0.08), 0.38)
	return image


func _stamp(image: Image, center: Vector2, half: Vector2, reach: float) -> void:
	var middle := (center + Vector2.ONE * MARGIN) * CONTACT_PIXELS
	var extent := (half + Vector2.ONE * reach) * CONTACT_PIXELS
	for y in range(floori(middle.y - extent.y), ceili(middle.y + extent.y)):
		for x in range(floori(middle.x - extent.x), ceili(middle.x + extent.x)):
			var away := ((Vector2(x + 0.5, y + 0.5) - middle).abs() / CONTACT_PIXELS - half).max(Vector2.ZERO).length()
			var light := 0.15 + 0.85 * smoothstep(0.0, reach, away)
			image.set_pixel(x, y, Color.from_hsv(0, 0, minf(image.get_pixel(x, y).r, light)))


func _wall_at(cell: Vector2i, dir: Vector2i) -> bool:
	return _board.in_bounds(cell + dir) and _board.has_wall(cell, cell + dir)


func _build_walls() -> void:
	var places := {}
	var ends: Dictionary[Vector2i, int] = {}
	for y in _board.size.y:
		for x in _board.size.x:
			var cell := Vector2i(x, y)
			for dir: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN]:
				if not _wall_at(cell, dir):
					continue
				var at := (to_world(cell) + to_world(cell + dir)) / 2.0
				var turn := PI / 2 if dir == Vector2i.RIGHT else 0.0
				var pick := hash(cell * 7 + dir)
				turn += PI if pick % 2 == 0 else 0.0
				_place(places, WALLS[(pick >> 3) % WALLS.size()], Transform3D(Basis(Vector3.UP, turn), at))
				# Vertici della griglia toccati dal tratto: dove finisce un muro va un pilastro.
				var corner := cell + dir
				ends[corner] = ends.get(corner, 0) + 1
				ends[cell + Vector2i.ONE] = ends.get(cell + Vector2i.ONE, 0) + 1
	for corner in ends:
		if ends[corner] == 1:
			var at := to_world(corner) - Vector3(0.5, 0, 0.5)
			_place(places, "pilastro", Transform3D(Basis.IDENTITY, at))
	_spawn(places)


func _build_covers() -> void:
	var places := {}
	var next := 0
	for y in _board.size.y:
		for x in _board.size.x:
			var cell := Vector2i(x, y)
			if not _board.is_crate(cell):
				continue
			var model := "cop_scrivania"
			if _layer(cell) != LAYERS.p:
				model = COVERS[next % COVERS.size()]
				next += 1
			var turn := (hash(cell) % 4) * PI / 2
			_place(places, model, Transform3D(Basis(Vector3.UP, turn), to_world(cell)))
	_spawn(places)


## Arredi sulla fascia esterna. Coordinate dal centro del campo, per lati che si allungano con la mappa.
func _build_surroundings() -> void:
	var w := _board.size.x / 2.0
	var h := _board.size.y / 2.0
	var places := {}
	var list := [
		["arr_container", -w + 3.0, -h - 1.05, 0.03], ["arr_container", w - 2.2, -h - 1.1, PI - 0.05],
		["arr_lampione", -0.6, -h - 1.2, PI], ["arr_lampione", w + 1.2, h - 3.2, PI / 2], ["arr_lampione", -w - 1.2, -h + 3.2, -PI / 2],
		["arr_barriera", 1.2, -h - 0.75, 0.10], ["arr_barriera", 2.65, -h - 0.85, -0.06],
		["arr_barriera", -w - 0.85, 0.4, PI / 2 + 0.05], ["arr_barriera", -w - 0.8, 1.9, PI / 2 - 0.08],
		["arr_barriera", w + 0.85, -0.6, PI / 2 - 0.05], ["arr_barriera", w + 0.8, -2.1, PI / 2 + 0.09],
		["arr_cono", -w - 0.7, 3.0, 0.4], ["arr_cono", w + 0.7, -3.2, 0.9], ["arr_cono", -1.9, h + 0.7, 0.2], ["arr_cono", 3.4, h + 0.75, 1.2],
		["arr_gomme", w + 1.0, h - 0.6, 0.6], ["arr_gomme", -w + 0.3, -h - 1.1, 2.4], ["cop_scatole", 4.0, -h - 1.2, 0.2],
		["cop_fusti", -w - 1.2, -h - 0.6, 0.8],
		["arr_macerie_a", -w - 1.0, 4.4, 0.0], ["arr_macerie_b", w + 1.1, 1.3, 1.0], ["arr_macerie_b", 0.7, h + 1.1, 2.0], ["arr_macerie_a", w - 0.2, -h - 1.0, 2.5],
		["arr_cespuglio_a", -w - 1.35, -1.2, 0.0], ["arr_cespuglio_b", -w - 1.2, h + 0.9, 1.0], ["arr_cespuglio_a", w + 1.3, h + 1.1, 2.0],
		["arr_cespuglio_b", w + 1.3, -h - 1.2, 0.5], ["arr_cespuglio_a", -3.6, h + 1.2, 3.0], ["arr_cespuglio_b", 5.0, h + 1.3, 4.0],
		["arr_cespuglio_b", 2.2, h + 1.35, 1.7], ["arr_cespuglio_a", w + 1.45, -h + 1.0, 1.1], ["arr_cespuglio_b", -w - 1.4, h - 1.8, 5.0]]
	for item: Array in list:
		_place(places, item[0], Transform3D(Basis(Vector3.UP, item[3]), Vector3(item[1], 0, item[2])))
	_spawn(places)


## Segni piatti a terra (macchie, strisce, scritte): un'unica mesh, mai scambiabili per coperture.
func _build_decals() -> void:
	# [riquadro dell'atlante, cella x, cella y, larghezza, altezza, rotazione]
	var list := [
		[0, 5.3, 3.2, 1.3, 1.3, 0.0], [1, 8.9, 6.7, 1.5, 1.5, 1.0], [0, 12.6, 7.4, 1.1, 1.1, 2.0], [1, 1.2, 2.0, 1.2, 1.2, 0.5],
		[2, 3.5, 4.02, 1.0, 1.0, 0.0], [2, 10.5, 5.98, 1.0, 1.0, 0.0], [2, 2.5, 4.02, 1.0, 1.0, 0.0], [2, 11.5, 5.98, 1.0, 1.0, 0.0],
		[4, 1.5, 4.9, 0.8, 0.8, -PI / 2], [4, 12.5, 5.1, 0.8, 0.8, PI / 2],
		[7, 7.0, 3.4, 1.7, 1.7, 0.0], [5, 3.5, 5.5, 0.8, 0.8, 0.0], [6, 10.5, 4.5, 0.8, 0.8, 0.0],
		[9, 2.6, 6.9, 1.0, 1.0, 0.3], [9, 11.3, 3.1, 1.0, 1.0, 2.2], [9, 3.4, 9.2, 0.9, 0.9, 4.0], [9, 10.4, 0.7, 0.9, 0.9, 1.2],
		[10, 0.6, 6.0, 1.3, 2.2, 0.1], [10, 13.3, 3.6, 1.3, 2.2, 0.1], [11, 1.0, 9.4, 0.62, 0.62, 0.0], [11, 13.0, 0.6, 0.62, 0.62, 0.7],
		[12, 4.3, 4.4, 1.2, 1.2, 0.0], [12, 9.6, 5.7, 1.2, 1.2, 1.4], [12, 3.4, 2.4, 1.1, 1.1, 2.7], [12, 10.4, 7.6, 1.1, 1.1, 3.9]]
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in list.size():
		var item: Array = list[i]
		var center := Vector3(item[1] - _board.size.x / 2.0, 0.004 + i * 0.0003, item[2] - _board.size.y / 2.0)
		var turn := Basis(Vector3.UP, item[5])
		var slot := Vector2(int(item[0]) % 4, int(item[0]) / 4)
		for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
			tool.set_normal(Vector3.UP)
			tool.set_uv((slot + corner) / 4.0)
			tool.add_vertex(center + turn * Vector3((corner.x - 0.5) * item[3], 0, (corner.y - 0.5) * item[4]))
	var material := StandardMaterial3D.new()
	material.albedo_texture = ArtKit.texture("decals")
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.roughness = 0.85
	material.albedo_color = Color(1, 1, 1, 0.85)
	_add(tool.commit(), material).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Cornice in legno con filetti del colore delle squadre, targa in ottone, tavolo sotto.
func _build_frame() -> void:
	# Profilo: [distanza dal bordo, altezza].
	var profile: Array[Vector2] = [Vector2(0, -0.05), Vector2(0, 0.07), Vector2(0.04, 0.11), Vector2(0.24, 0.11),
		Vector2(0.30, 0.05), Vector2(0.32, -0.12), Vector2(0.44, -0.20), Vector2(0.46, -0.44), Vector2(0.54, -0.50), Vector2(0.54, -0.60)]
	var half := Vector2(_grid) / 2.0
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(-1)
	for side in 4:
		var turn := Basis(Vector3.UP, side * PI / 2)
		var length := half.x if side % 2 == 0 else half.y
		var depth := half.y if side % 2 == 0 else half.x
		for i in profile.size() - 1:
			var a := profile[i]
			var b := profile[i + 1]
			var quad := [Vector3(-length - a.x, a.y, depth + a.x), Vector3(length + a.x, a.y, depth + a.x),
				Vector3(length + b.x, b.y, depth + b.x), Vector3(-length - b.x, b.y, depth + b.x)]
			for index: int in [0, 1, 2, 0, 2, 3]:
				var point: Vector3 = quad[index]
				tool.set_uv(Vector2(point.x * 0.25, (i + (1 if index > 1 else 0)) * 0.13 + side * 0.31))
				tool.add_vertex(turn * point)
	tool.generate_normals()
	tool.generate_tangents()
	_add(tool.commit(), ArtKit.wood(Color(1.5, 1.35, 1.2), 1.0))
	for team in 2:
		var strip := BoxMesh.new()
		strip.size = Vector3(0.07, 0.02, _board.size.y)
		var enamel := StandardMaterial3D.new()
		enamel.albedo_color = Miniature.TEAM_COLORS[team]
		enamel.roughness = 0.3
		_add(strip, enamel).position = Vector3((half.x + 0.14) * (1 if team else -1), 0.112, 0)
	var plate := BoxMesh.new()
	plate.size = Vector3(3.0, 0.24, 0.03)
	var brass := StandardMaterial3D.new()
	brass.albedo_color = Color(0.72, 0.53, 0.24)
	brass.metallic = 0.5
	brass.roughness = 0.4
	var plaque := _add(plate, brass)
	plaque.position = Vector3(0, -0.32, half.y + 0.455)
	var label := Label3D.new()
	label.text = "WAR OR DEATH"
	label.font_size = 96
	label.pixel_size = 0.0021
	label.modulate = Color(0.12, 0.08, 0.04)
	label.outline_size = 0
	label.position.z = 0.02
	plaque.add_child(label)
	var top := PlaneMesh.new()
	top.size = Vector2(70, 70)
	var table := _add(top, ArtKit.wood(Color(0.50, 0.50, 0.54), 7.0))
	table.position.y = -0.60
	table.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _place(places: Dictionary, model: String, at: Transform3D) -> void:
	if not places.has(model):
		places[model] = [] as Array[Transform3D]
	places[model].append(at)


## Una draw call per modello, quante che siano le copie.
func _spawn(places: Dictionary) -> void:
	for model: String in places:
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.mesh = ArtKit.mesh(model)
		multi.instance_count = places[model].size()
		for i in multi.instance_count:
			multi.set_instance_transform(i, places[model][i])
		var node := MultiMeshInstance3D.new()
		node.multimesh = multi
		node.material_override = ArtKit.painted()
		node.name = model
		add_child(node, true)


func _add(shape: Mesh, material: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = shape
	node.material_override = material
	add_child(node)
	return node
