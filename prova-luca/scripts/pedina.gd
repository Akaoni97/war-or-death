class_name Pedina
extends Node3D
## Un operatore sul tavolo. Ogni ruolo ha il suo modello (strumenti/ruoli.py); le pose sono modelli diversi: per ora niente scheletro ne animazioni.
const SCALE := 0.70
const FILES := {Unit.Role.ASSAULT: "assalto", Unit.Role.MEDIC: "medico", Unit.Role.HEAVY: "pesante", Unit.Role.SNIPER: "cecchino", Unit.Role.ENGINEER: "genio"}
## Il Pesante e un po' piu grosso: si riconosce anche da lontano.
const SIZE := {Unit.Role.HEAVY: 1.08}
var unit_id: int
var cell: Vector2i
var hp := Unit.MAX_HP
var fig := MeshInstance3D.new()
var ring := MeshInstance3D.new()
var _meshes := {}
var _size := SCALE

func setup(u: Unit, mat: Material, col: Color) -> void:
	unit_id = u.id; cell = u.cell; position = Mappa.at(cell); _size = SCALE * SIZE.get(u.role, 1.0)
	# tutte le pose subito: nessuno scatto al primo sparo
	for k in ["ready", "aim", "kneel"]: _meshes[k] = load("res://meshes/%s_%s_m.res" % [FILES[u.role], k])
	fig.material_override = mat; fig.position.y = 0.05; add_child(fig); pose("ready")
	var b := MeshInstance3D.new(); var c := CylinderMesh.new(); c.top_radius = 0.36; c.bottom_radius = 0.39; c.height = 0.05; c.radial_segments = 32; b.mesh = c; b.position.y = 0.025
	var bm := StandardMaterial3D.new(); bm.albedo_color = Color(0.03, 0.032, 0.036); bm.roughness = 0.4; b.material_override = bm; add_child(b)
	var t := TorusMesh.new(); t.inner_radius = 0.365; t.outer_radius = 0.41; t.rings = 32; t.ring_segments = 6; ring.mesh = t; ring.position.y = 0.03; ring.scale.y = 0.6; ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; ring.material_override = glow(col, 1.6); add_child(ring)
	face(Vector2i(1, 0) if u.team == 0 else Vector2i(-1, 0))

static func glow(c: Color, e: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = Color(c.r * e, c.g * e, c.b * e); return m

## p: "ready", "aim" o "kneel" (accetta anche i vecchi nomi con _m)
func pose(p: String) -> void: fig.mesh = _meshes[p.trim_suffix("_m")]
func face(d: Vector2i) -> void: fig.basis = Basis(Vector3.UP, atan2(d.x, d.y)).scaled(Vector3.ONE * _size)

## A riposo: in ginocchio se accanto c'e un riparo, altrimenti in piedi.
func rest(board: Board) -> void:
	pose("kneel" if Board.DIRS.any(func(d: Vector2i) -> bool: return board.is_crate(cell + d) and board.in_bounds(cell + d)) else "ready")

func step(to: Vector2i, animate: bool) -> void:
	face(to - cell); cell = to
	if not animate: position = Mappa.at(to); return
	pose("ready"); var from := position; var end := Mappa.at(to)
	var tw := create_tween(); tw.tween_method(func(t: float) -> void: position = from.lerp(end, t) + Vector3(0, sin(t * PI) * 0.12, 0), 0.0, 1.0, 0.17)
	await tw.finished

func die() -> void:
	ring.visible = false; var tw := create_tween(); tw.tween_property(fig, "rotation:x", -PI / 2, 0.45).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD); tw.tween_interval(0.5); tw.tween_property(self, "position:y", -0.5, 0.5)
	await tw.finished; visible = false
