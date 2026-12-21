class_name MeshKit
extends RefCounted
## Pezzo raccolto da claude/vista (Claude), integrato da Kael 21/12/2026.
## Unisce piu forme semplici in una sola mesh a colori di vertice: un pezzo, una draw call.

static var _material: StandardMaterial3D

var _vertices := PackedVector3Array()
var _normals := PackedVector3Array()
var _colors := PackedColorArray()
var _indices := PackedInt32Array()


static func material() -> StandardMaterial3D:
	if _material == null:
		_material = StandardMaterial3D.new()
		_material.vertex_color_use_as_albedo = true
		_material.vertex_color_is_srgb = true
		_material.roughness = 0.85
	return _material


func add(shape: PrimitiveMesh, at: Transform3D, color: Color) -> void:
	var arrays := shape.get_mesh_arrays()
	var base := _vertices.size()
	for vertex: Vector3 in arrays[Mesh.ARRAY_VERTEX]:
		_vertices.append(at * vertex)
		_colors.append(color)
	for normal: Vector3 in arrays[Mesh.ARRAY_NORMAL]:
		_normals.append((at.basis * normal).normalized())
	for index: int in arrays[Mesh.ARRAY_INDEX]:
		_indices.append(base + index)


func box(size: Vector3, center: Vector3, color: Color, turn := Basis.IDENTITY) -> void:
	var shape := BoxMesh.new()
	shape.size = size
	add(shape, Transform3D(turn, center), color)


func cylinder(radius: float, height: float, center: Vector3, color: Color, top_radius := -1.0, turn := Basis.IDENTITY) -> void:
	var shape := CylinderMesh.new()
	shape.bottom_radius = radius
	shape.top_radius = radius if top_radius < 0.0 else top_radius
	shape.height = height
	shape.radial_segments = 16
	shape.rings = 1
	add(shape, Transform3D(turn, center), color)


func sphere(radius: float, center: Vector3, color: Color, squash := 1.0) -> void:
	var shape := SphereMesh.new()
	shape.radius = radius
	shape.height = radius * 2.0
	shape.radial_segments = 14
	shape.rings = 7
	add(shape, Transform3D(Basis.from_scale(Vector3(1, squash, 1)), center), color)


func build() -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _vertices
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_COLOR] = _colors
	arrays[Mesh.ARRAY_INDEX] = _indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, material())
	return mesh
