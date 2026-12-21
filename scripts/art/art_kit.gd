class_name ArtKit
extends RefCounted
## Carica modelli e materiali del diorama, una volta sola. I file nascono da tools/diorama/.

const MODELS := "res://assets/diorama/models/%s.glb"
const TEXTURES := "res://assets/diorama/textures/%s.webp"

static var _meshes: Dictionary[String, Mesh] = {}
static var _painted: ShaderMaterial


static func texture(name: String) -> Texture:
	return load(TEXTURES % name)


static func mesh(name: String) -> Mesh:
	if not _meshes.has(name):
		var scene: Node = load(MODELS % name).instantiate()
		var found: Array[Node] = scene.find_children("*", "MeshInstance3D", true, false)
		_meshes[name] = found[0].mesh
		scene.free()
	return _meshes[name]


## Materiale comune di muri e arredi.
static func painted() -> ShaderMaterial:
	if _painted == null:
		_painted = new_painted()
	return _painted


static func new_painted() -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = preload("res://scripts/art/painted.gdshader")
	material.set_shader_parameter("grain", texture("grain"))
	return material


static func wood(tint: Color, scale: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_texture = texture("wood_albedo")
	material.albedo_color = tint
	material.roughness = 0.55
	material.uv1_scale = Vector3.ONE * scale
	return material
