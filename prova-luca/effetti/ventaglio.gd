class_name Ventaglio
extends Node3D
## Da che parte guardera chi si muove: le caselle che vedra si accendono a ventaglio, quattro frecce intorno alla casella,
## e in mezzo la sagoma dell'operatore gia girata. Si apre dal centro e ruota senza scatti. Lo usa partita/partita_mira.gd.

const RAGGIO := 8.5            # fin dove si disegna: la vista va oltre, qui sfuma
const TINTA := Color(0.45, 0.90, 1.0)
const FERMA := Color(0.62, 0.72, 0.78)
var aperto := false
var verso := Vector2i.RIGHT
var scelto := false            # un lato scelto col mouse, o quello della strada
var sagoma: Pedina
var _luce := MeshInstance3D.new()
var _frecce: Array[MeshInstance3D] = []
var _mat := ShaderMaterial.new()
var _mat_sagoma := ShaderMaterial.new()
var _nato := 0.0
var _gira := 0.0
var _forza := 0.0


func _init() -> void:
	_mat.shader = load("res://effetti/ventaglio.gdshader"); _mat.render_priority = 2
	_mat_sagoma.shader = load("res://effetti/sagoma.gdshader"); _mat_sagoma.set_shader_parameter("tinta", TINTA)
	_mat.set_shader_parameter("tinta", TINTA); _mat.set_shader_parameter("raggio", RAGGIO)
	_luce.material_override = _mat; _luce.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(_luce)
	var punta_ := _freccia()
	for d in Board.DIRS:
		var m := MeshInstance3D.new(); m.mesh = punta_; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.rotation.y = atan2(d.x, d.y)
		var c := StandardMaterial3D.new(); c.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; c.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; c.no_depth_test = true; c.cull_mode = BaseMaterial3D.CULL_DISABLED; c.render_priority = 4
		m.material_override = c; add_child(m); _frecce.append(m)
	visible = false; set_process(false)


## Una punta sola, larga e bassa, che guarda verso +Z.
static func _freccia() -> ArrayMesh:
	var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var p: Array[Vector2] = [Vector2(0, 0.17), Vector2(0.23, -0.02), Vector2(0.23, -0.12), Vector2(0, 0.07), Vector2(-0.23, -0.12), Vector2(-0.23, -0.02)]
	for t: Array in [[0, 1, 2], [0, 2, 3], [0, 3, 4], [0, 4, 5]]: for i: int in t: s.add_vertex(Vector3(p[i].x, 0, p[i].y))
	return s.commit()


func apri(board: Board, u: UnitaCarte, c: Vector2i, v: Vector2i, con_sagoma := true) -> void:
	aperto = true; visible = true; position = Mappa.at(c); verso = v; scelto = false; _nato = 0.0; _forza = 0.0; _gira = _angolo(v)
	_luce.mesh = _caselle(board, c)
	if sagoma != null: sagoma.queue_free(); sagoma = null
	_aggiorna(0.0); set_process(true)
	if not con_sagoma: return   # chi si gira da fermo e gia li: si gira lui
	sagoma = Pedina.new(); add_child(sagoma); sagoma.setup(u, _mat_sagoma, TINTA); sagoma._base.visible = false; sagoma.ring.visible = false; sagoma.position = Vector3.ZERO; sagoma.cell = c
	for m: MeshInstance3D in sagoma.find_children("*", "MeshInstance3D", true, false): m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sagoma.rest(board); sagoma.face(v); sagoma._yaw = sagoma._yaw_meta; sagoma._orienta()


func punta(v: Vector2i, deciso: bool) -> void:
	scelto = deciso
	if not aperto or v == Vector2i.ZERO: return
	verso = v
	if sagoma != null: sagoma.face(v)


func chiudi() -> void:
	if not aperto: return
	aperto = false; visible = false; set_process(false)
	if sagoma != null: sagoma.queue_free(); sagoma = null


static func _angolo(v: Vector2i) -> float: return atan2(v.y, v.x)


## Tutto quello che da li non e coperto da muri, fumo o buio. Quale parte accendere lo decide il verso, nello shader.
static func _caselle(board: Board, da: Vector2i) -> ArrayMesh:
	var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES); var r := ceili(RAGGIO); var su := Mappa.at(da)
	for y in range(-r, r + 1): for x in range(-r, r + 1):
		var d := Vector2i(x, y); var c := da + d
		if d.length() > RAGGIO or not board.in_bounds(c) or board.is_crate(c): continue
		if d != Vector2i.ZERO and not (board.si_distingue(da, c) and board.has_line_of_sight(da, c)): continue
		var o := Mappa.at(c) - su + Vector3(-0.5, 0.045, -0.5)
		for q: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
			s.set_uv(q); s.set_uv2(Vector2(d)); s.add_vertex(o + Vector3(q.x, 0, q.y))
	return s.commit()


func _process(dt: float) -> void: _aggiorna(dt)


func _aggiorna(dt: float) -> void:
	_nato = minf(1.0, _nato + dt * 4.5); _forza = move_toward(_forza, 1.0 if scelto else 0.45, dt * 5.0)
	_gira = lerp_angle(_gira, _angolo(verso), 1.0 - exp(-16.0 * dt))
	_mat.set_shader_parameter("nato", ease(_nato, 0.4)); _mat.set_shader_parameter("angolo", _gira); _mat.set_shader_parameter("forza", _forza)
	for i in 4:
		var d := Vector3(Board.DIRS[i].x, 0, Board.DIRS[i].y); var mio: bool = Board.DIRS[i] == verso; var m := _frecce[i]; var c: StandardMaterial3D = m.material_override
		var k := 1.0 - exp(-18.0 * dt) if dt > 0 else 1.0
		m.scale = m.scale.lerp(Vector3.ONE * (1.45 if mio and scelto else (1.1 if mio else 0.85)), k)
		m.position = m.position.lerp(d * (0.86 if mio and scelto else 0.70) * ease(_nato, 0.4) + Vector3(0, 0.07, 0), k)
		c.albedo_color = c.albedo_color.lerp(Color(TINTA.lerp(Color.WHITE, 0.45), 1.0) if mio and scelto else (Color(TINTA, 0.85) if mio else Color(FERMA, 0.45)), k)
