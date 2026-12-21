class_name UnitView
extends Node3D
## Un operatore sul tavolo. Mostra solo cio che la squadra che guarda sa di lui.

const TEAM_NAMES: Array[String] = ["Blu", "Rosso"]
const TEAM_COLORS: Array[Color] = [Color(0.20, 0.50, 1.0), Color(0.95, 0.27, 0.20)]
const ROLE_NAMES: Dictionary[Unit.Role, String] = {
	Unit.Role.ASSAULT: "Assalto", Unit.Role.MEDIC: "Medico", Unit.Role.HEAVY: "Pesante",
	Unit.Role.SNIPER: "Cecchino", Unit.Role.ENGINEER: "Genio"}
const HEIGHT := 1.3
const SKIN := Color(0.80, 0.62, 0.48)
const GUN := Color(0.10, 0.11, 0.12)

var id: int
var team: int
var role: Unit.Role
## Cella e vita mostrate: durante le animazioni possono essere indietro rispetto alle regole.
var cell: Vector2i
var hp := 0

var _ring: MeshInstance3D
var _body: MeshInstance3D


func setup(unit: Unit) -> void:
	id = unit.id
	team = unit.team
	role = unit.role
	_body = MeshInstance3D.new()
	_body.mesh = _build_body()
	add_child(_body)
	_ring = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.40
	torus.outer_radius = 0.48
	torus.rings = 24
	torus.ring_segments = 6
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color(1.0, 0.86, 0.30)
	torus.material = glow
	_ring.mesh = torus
	_ring.position.y = 0.05
	_ring.visible = false
	add_child(_ring)
	face(Vector3.RIGHT if team == 0 else Vector3.LEFT)


func title() -> String:
	return "%s %s" % [ROLE_NAMES[role], TEAM_NAMES[team].to_lower()]


## Nome del ruolo nel colore della squadra, per il registro.
func log_name() -> String:
	return "[color=#%s]%s[/color]" % [TEAM_COLORS[team].lightened(0.35).to_html(false), ROLE_NAMES[role]]


func letter() -> String:
	return ROLE_NAMES[role][0]


func set_selected(selected: bool) -> void:
	_ring.visible = selected


func face(direction: Vector3) -> void:
	direction.y = 0
	if direction.length_squared() > 0.001:
		_body.rotation = Vector3(0, atan2(-direction.x, -direction.z), 0)


func place(at: Vector3, new_cell: Vector2i, new_hp: int) -> void:
	position = at
	cell = new_cell
	hp = new_hp
	scale = Vector3.ONE
	_body.rotation.x = 0
	visible = true


func fall() -> Tween:
	var tween := create_tween()
	tween.tween_property(_body, "rotation:x", PI / 2, 0.35).set_ease(Tween.EASE_IN)
	tween.tween_interval(0.35)
	tween.tween_property(self, "scale", Vector3.ONE * 0.01, 0.2)
	return tween


## Ogni ruolo ha una sagoma sua: si riconosce anche senza leggere la lettera.
func _build_body() -> ArrayMesh:
	var kit := MeshKit.new()
	var main_color := TEAM_COLORS[team]
	var dark := main_color.darkened(0.55)
	var cloth := main_color.lerp(Color(0.30, 0.31, 0.27), 0.45)
	kit.cylinder(0.38, 0.06, Vector3(0, 0.03, 0), main_color)
	var wide := 1.0
	match role:
		Unit.Role.HEAVY: wide = 1.45
		Unit.Role.SNIPER, Unit.Role.MEDIC: wide = 0.85
	for side: float in [-1.0, 1.0]:
		kit.box(Vector3(0.13 * wide, 0.42, 0.16), Vector3(side * 0.10 * wide, 0.27, 0), dark)
		kit.box(Vector3(0.10 * wide, 0.36, 0.13), Vector3(side * 0.24 * wide, 0.70, -0.07), cloth, Basis(Vector3.RIGHT, 0.5))
	kit.box(Vector3(0.36 * wide, 0.44, 0.22 * wide), Vector3(0, 0.70, 0), cloth)
	kit.sphere(0.13, Vector3(0, 1.05, 0), SKIN)
	match role:
		Unit.Role.ASSAULT:
			kit.sphere(0.165, Vector3(0, 1.10, 0.01), main_color, 0.85)
			kit.box(Vector3(0.30, 0.26, 0.06), Vector3(0, 0.74, -0.13), dark)
			_gun(kit, 0.62, 0.06)
		Unit.Role.MEDIC:
			kit.sphere(0.155, Vector3(0, 1.10, 0.01), Color(0.94, 0.95, 0.92), 0.8)
			kit.box(Vector3(0.34, 0.40, 0.18), Vector3(0, 0.74, 0.20), Color(0.94, 0.95, 0.92))
			kit.box(Vector3(0.22, 0.07, 0.02), Vector3(0, 0.76, 0.30), Color(0.10, 0.62, 0.30))
			kit.box(Vector3(0.07, 0.22, 0.02), Vector3(0, 0.76, 0.30), Color(0.10, 0.62, 0.30))
			_gun(kit, 0.38, 0.06)
		Unit.Role.HEAVY:
			kit.sphere(0.20, Vector3(0, 1.08, 0.01), dark, 0.95)
			kit.box(Vector3(0.24, 0.05, 0.05), Vector3(0, 1.06, -0.17), Color(0.85, 0.75, 0.35))
			kit.box(Vector3(0.50, 0.40, 0.08), Vector3(0, 0.74, -0.19), main_color)
			for side: float in [-0.36, 0.36]:
				kit.sphere(0.15, Vector3(side, 0.92, 0), main_color, 0.8)
			_gun(kit, 0.78, 0.13)
		Unit.Role.SNIPER:
			kit.cylinder(0.21, 0.30, Vector3(0, 1.12, 0.03), cloth.darkened(0.3), 0.05)
			kit.box(Vector3(0.40, 0.55, 0.05), Vector3(0, 0.66, 0.15), cloth.darkened(0.3))
			_gun(kit, 1.05, 0.045)
			kit.cylinder(0.035, 0.16, Vector3(0.12, 0.83, -0.28), GUN, -1.0, Basis(Vector3.RIGHT, PI / 2))
		Unit.Role.ENGINEER:
			var yellow := Color(0.98, 0.78, 0.12)
			kit.sphere(0.165, Vector3(0, 1.11, 0), yellow, 0.8)
			kit.cylinder(0.22, 0.03, Vector3(0, 1.08, 0), yellow)
			kit.box(Vector3(0.36, 0.30, 0.20), Vector3(0, 0.68, 0.21), Color(0.36, 0.30, 0.20))
			kit.box(Vector3(0.38, 0.06, 0.05), Vector3(0, 0.76, -0.12), yellow)
			_gun(kit, 0.46, 0.09)
	return kit.build()


func _gun(kit: MeshKit, length: float, thick: float) -> void:
	kit.box(Vector3(thick, thick * 1.3, length), Vector3(0.12, 0.76, -0.05 - length / 2.0), GUN)
	kit.box(Vector3(thick * 0.8, 0.14, 0.06), Vector3(0.12, 0.67, -0.20), GUN)
