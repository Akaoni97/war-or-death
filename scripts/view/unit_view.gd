class_name UnitView
extends Node3D
## Un operatore a schermo: sagoma diversa per ruolo, colore di squadra,
## lettera del ruolo e vita sopra la testa. Solo vista, nessuna regola.

const ROLE_LETTER := {
	Unit.Role.ASSAULT: "A", Unit.Role.MEDIC: "M", Unit.Role.HEAVY: "P",
	Unit.Role.SNIPER: "C", Unit.Role.ENGINEER: "G",
}
const ROLE_NAME := {
	Unit.Role.ASSAULT: "Assalto", Unit.Role.MEDIC: "Medico",
	Unit.Role.HEAVY: "Pesante", Unit.Role.SNIPER: "Cecchino",
	Unit.Role.ENGINEER: "Genio",
}
const TEAM_COLOR := [Color(0.15, 0.48, 1.0), Color(0.95, 0.24, 0.18)]

var unit_id := -1
var _body: Node3D
var _hp_label: Label3D
var _materials: Array[StandardMaterial3D] = []
var _dead := false


func build(unit: Unit) -> void:
	unit_id = unit.id
	var team_color: Color = TEAM_COLOR[unit.team]
	# Base tonda di squadra: si capisce subito di chi e.
	var base := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 0.40
	disc.bottom_radius = 0.43
	disc.height = 0.07
	disc.radial_segments = 24
	disc.material = _mat(team_color.darkened(0.15))
	base.mesh = disc
	base.position.y = 0.035
	add_child(base)

	_body = Node3D.new()
	add_child(_body)
	var uniform := team_color.darkened(0.38)
	var accent := team_color.lightened(0.25)
	match unit.role:
		Unit.Role.HEAVY:
			uniform = uniform.darkened(0.25)
		Unit.Role.MEDIC:
			uniform = Color(0.88, 0.88, 0.86)
			accent = Color(0.90, 0.15, 0.15)
		Unit.Role.ENGINEER:
			accent = Color(1.0, 0.55, 0.10)
		Unit.Role.SNIPER:
			uniform = uniform.darkened(0.45)

	var bulk := 1.30 if unit.role == Unit.Role.HEAVY else 1.0
	# Gambe e torso.
	_box(Vector3(-0.11, 0.22, 0), Vector3(0.16, 0.44, 0.20), uniform.darkened(0.3))
	_box(Vector3(0.11, 0.22, 0), Vector3(0.16, 0.44, 0.20), uniform.darkened(0.3))
	_box(Vector3(0, 0.68, 0), Vector3(0.46 * bulk, 0.52, 0.30 * bulk), uniform)
	# Corazza / giubbotto col colore di squadra ben visibile.
	_box(Vector3(0, 0.72, 0.17 * bulk), Vector3(0.40 * bulk, 0.40, 0.07), accent)
	# Zaino.
	_box(Vector3(0, 0.72, -0.22 * bulk), Vector3(0.34, 0.44, 0.14),
		uniform.darkened(0.35))
	# Testa con elmetto di squadra.
	var head := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.17
	sphere.height = 0.34
	sphere.radial_segments = 16
	sphere.rings = 8
	sphere.material = _mat(Color(0.85, 0.65, 0.50))
	head.mesh = sphere
	head.position.y = 1.12
	_body.add_child(head)
	var helmet := MeshInstance3D.new()
	var dome := SphereMesh.new()
	dome.radius = 0.20
	dome.height = 0.26
	dome.radial_segments = 16
	dome.rings = 8
	dome.material = _mat(team_color.darkened(0.25))
	helmet.mesh = dome
	helmet.position.y = 1.20
	_body.add_child(helmet)
	# Braccia verso l'arma (avanti = +Z locale).
	_box(Vector3(-0.28 * bulk, 0.78, 0.16), Vector3(0.13, 0.13, 0.42), uniform)
	_box(Vector3(0.28 * bulk, 0.78, 0.16), Vector3(0.13, 0.13, 0.42), uniform)
	_build_weapon(unit.role)
	if unit.role == Unit.Role.MEDIC:
		# Croce rossa su petto e zaino: il medico si riconosce da lontano.
		_box(Vector3(0, 0.76, 0.215), Vector3(0.10, 0.30, 0.02), Color(0.92, 0.12, 0.12))
		_box(Vector3(0, 0.76, 0.215), Vector3(0.30, 0.10, 0.02), Color(0.92, 0.12, 0.12))
		_box(Vector3(0, 0.76, -0.30), Vector3(0.10, 0.30, 0.02), Color(0.92, 0.12, 0.12))
		_box(Vector3(0, 0.76, -0.30), Vector3(0.30, 0.10, 0.02), Color(0.92, 0.12, 0.12))
	if unit.role == Unit.Role.HEAVY:
		# Spallacci enormi.
		_box(Vector3(-0.38, 0.92, 0), Vector3(0.24, 0.20, 0.36), accent.darkened(0.2))
		_box(Vector3(0.38, 0.92, 0), Vector3(0.24, 0.20, 0.36), accent.darkened(0.2))

	# Lettera ruolo + vita, sempre rivolte alla camera.
	var letter := Label3D.new()
	letter.text = ROLE_LETTER[unit.role]
	letter.font_size = 128
	letter.pixel_size = 0.0052
	letter.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	letter.modulate = Color.WHITE
	letter.outline_size = 22
	letter.outline_modulate = team_color.darkened(0.45)
	letter.position.y = 1.82
	add_child(letter)
	_hp_label = Label3D.new()
	_hp_label.font_size = 80
	_hp_label.pixel_size = 0.0036
	_hp_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_hp_label.modulate = Color(0.55, 1.0, 0.60)
	_hp_label.outline_size = 16
	_hp_label.outline_modulate = Color(0, 0, 0)
	_hp_label.position.y = 1.46
	add_child(_hp_label)
	set_hp(unit.hp)
	# Blu guarda a est (+X), rosso a ovest (-X).
	rotation.y = deg_to_rad(90.0 if unit.team == 0 else -90.0)


func set_hp(hp: int) -> void:
	_hp_label.text = "♥".repeat(maxi(hp, 0))
	_hp_label.modulate = Color(0.55, 1.0, 0.60) if hp > 2 else (
		Color(1.0, 0.85, 0.30) if hp == 2 else Color(1.0, 0.40, 0.35))


func set_exhausted(exhausted: bool) -> void:
	if _dead:
		return
	_body.position.y = -0.06 if exhausted else 0.0
	for m in _materials:
		m.albedo_color.a = 0.55 if exhausted else 1.0
		m.transparency = (BaseMaterial3D.TRANSPARENCY_ALPHA if exhausted
			else BaseMaterial3D.TRANSPARENCY_DISABLED)


func face_towards(world: Vector3) -> void:
	var flat := Vector3(world.x, global_position.y, world.z)
	if flat.distance_squared_to(global_position) > 0.001:
		look_at(flat, Vector3.UP)
		rotate_y(PI)  # il modello guarda verso +Z locale


func flash_hit() -> void:
	var tween := create_tween()
	tween.tween_property(_body, "scale", Vector3.ONE * 1.18, 0.07)
	tween.tween_property(_body, "scale", Vector3.ONE, 0.16)


func die() -> void:
	_dead = true
	_hp_label.text = ""
	var tween := create_tween()
	tween.tween_property(_body, "rotation:x", deg_to_rad(-88.0), 0.45)
	tween.parallel().tween_property(_body, "position:y", 0.10, 0.45)
	for m in _materials:
		m.albedo_color = m.albedo_color.lerp(Color(0.35, 0.35, 0.35), 0.65)


func _build_weapon(role: Unit.Role) -> void:
	var gun := Color(0.12, 0.12, 0.14)
	match role:
		Unit.Role.SNIPER:
			_box(Vector3(0.10, 0.88, 0.55), Vector3(0.07, 0.09, 1.05), gun)
			_box(Vector3(0.10, 0.99, 0.45), Vector3(0.06, 0.08, 0.22), gun)
		Unit.Role.HEAVY:
			_box(Vector3(0.10, 0.82, 0.42), Vector3(0.13, 0.18, 0.78), gun)
			_box(Vector3(0.10, 0.62, 0.35), Vector3(0.16, 0.24, 0.30),
				Color(0.45, 0.38, 0.18))
		Unit.Role.ENGINEER:
			_box(Vector3(0.10, 0.86, 0.40), Vector3(0.09, 0.11, 0.62), gun)
			_box(Vector3(0.10, 0.80, 0.62), Vector3(0.11, 0.13, 0.20),
				Color(0.55, 0.36, 0.16))
		Unit.Role.MEDIC:
			_box(Vector3(0.10, 0.86, 0.34), Vector3(0.07, 0.09, 0.42), gun)
		_:
			_box(Vector3(0.10, 0.87, 0.45), Vector3(0.08, 0.11, 0.72), gun)
			_box(Vector3(0.10, 0.72, 0.42), Vector3(0.06, 0.20, 0.10), gun)


func _mat(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.85
	_materials.append(m)
	return m


func _box(pos: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = _mat(color)
	mi.mesh = mesh
	mi.position = pos
	_body.add_child(mi)
	return mi
