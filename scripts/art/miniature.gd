class_name Miniature
extends MeshInstance3D
## Miniatura dipinta di un operatore, su basetta. Fronte verso -Z, alta circa 1,25.

const MODELS: Dictionary[Unit.Role, String] = {
	Unit.Role.ASSAULT: "mini_assalto", Unit.Role.MEDIC: "mini_medico", Unit.Role.HEAVY: "mini_pesante",
	Unit.Role.SNIPER: "mini_cecchino", Unit.Role.ENGINEER: "mini_genio"}
const TEAM_COLORS: Array[Color] = [Color(0.10, 0.36, 0.92), Color(0.88, 0.14, 0.09)]


func setup(role: Unit.Role, team: int) -> void:
	mesh = ArtKit.mesh(MODELS[role])
	var material := ArtKit.new_painted()
	material.set_shader_parameter("team", TEAM_COLORS[team])
	material.set_shader_parameter("rim", 0.9)
	material_override = material


## Spenta quando ha finito le azioni.
func set_faded(faded: bool) -> void:
	material_override.set_shader_parameter("faded", 1.0 if faded else 0.0)


func flash() -> void:
	var tween := create_tween()
	tween.tween_method(func(v: float) -> void: material_override.set_shader_parameter("flash", v), 0.9, 0.0, 0.35)
