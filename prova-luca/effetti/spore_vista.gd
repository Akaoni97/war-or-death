class_name SporeVista
extends Node3D
## La nube che lascia lo Sporoso: qualche nuvola bassa e chiara per casella (lo shader del fumo), polvere che gira, un velo sul pavimento. Ci si vede attraverso. Regole: BattagliaInfezione.

const COLORE := Color(0.90, 0.80, 0.50)
const NUVOLE := 4                # per casella
var _celle := {}                 # casella -> [nuvole, velo]
static var _nube: ShaderMaterial
static var _terra: StandardMaterial3D


## Porta la nube a queste caselle: casella -> turni che mancano. All'ultimo turno e gia piu rada.
func mostra(celle: Dictionary) -> void:
	for c: Vector2i in _celle.keys(): if not celle.has(c): var q: Array = _celle[c]; _celle.erase(c); _verso(q, 0.0, 1.1); var tw := (q[0] as Node).create_tween(); tw.tween_interval(1.15); tw.tween_callback(q[0].queue_free); tw.tween_callback(q[1].queue_free)
	for c: Vector2i in celle:
		var quanto := 1.0 if celle[c] > 2 else 0.68
		if not _celle.has(c): _celle[c] = _casella(c)
		if not is_equal_approx(_celle[c][3], quanto): _verso(_celle[c], quanto, 0.8)


func _verso(q: Array, a: float, dura: float) -> void:
	var da: float = q[2]; q[3] = a; var n := q[0] as MultiMeshInstance3D; var v := q[1] as MeshInstance3D
	n.create_tween().tween_method(func(k: float) -> void: q[2] = k; n.set_instance_shader_parameter("quanto", k); v.transparency = 1.0 - k, da, a, dura).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _casella(c: Vector2i) -> Array:
	if _nube == null:
		_nube = ShaderMaterial.new(); _nube.shader = Effetti.SHADER_FUMO; _nube.set_shader_parameter("nuvola", Effetti.FUMO); _nube.set_shader_parameter("chiaro", Color(0.78, 0.70, 0.46)); _nube.set_shader_parameter("scuro", Color(0.36, 0.31, 0.18)); _nube.set_shader_parameter("densita", 0.29)
		_terra = StandardMaterial3D.new(); _terra.albedo_texture = Effetti.ALONE; _terra.albedo_color = Color(0.74, 0.65, 0.40, 0.42); _terra.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; _terra.roughness = 1.0; _terra.metallic_specular = 0.0
	var r := RandomNumberGenerator.new(); r.seed = c.x * 61 + c.y * 17; var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = Effetti._q(); mm.instance_count = NUVOLE
	for i in NUVOLE: var h := float(i) / (NUVOLE - 1); mm.set_instance_transform(i, Transform3D(Basis(), Vector3(r.randf_range(-0.5, 0.5), 0.16 + h * 0.60, r.randf_range(-0.5, 0.5)))); mm.set_instance_custom_data(i, Color(r.randf(), 1.85 - h * 0.45, h, 0))
	mm.custom_aabb = AABB(Vector3(-1.4, -0.6, -1.4), Vector3(2.8, 2.6, 2.8)); var n := MultiMeshInstance3D.new(); n.multimesh = mm; n.material_override = _nube; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.position = Mappa.at(c); add_child(n); n.set_instance_shader_parameter("quanto", 0.0); n.add_child(_granelli())
	var v := MeshInstance3D.new(); var p := PlaneMesh.new(); p.size = Vector2.ONE * 1.7; v.mesh = p; v.material_override = _terra; v.transparency = 1.0; v.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; v.position = Mappa.at(c) + Vector3(0, 0.02, 0); v.rotation.y = r.randf() * TAU; add_child(v); return [n, v, 0.0, 0.0]


func _granelli() -> CPUParticles3D:
	var p := CPUParticles3D.new(); var q := QuadMesh.new(); q.size = Vector2.ONE * 0.05; var m := StandardMaterial3D.new(); m.albedo_texture = Effetti.ALONE; m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = Color(COLORE, 0.75); m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; m.vertex_color_use_as_albedo = true; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; q.material = m
	p.mesh = q; p.amount = 7; p.lifetime = 3.2; p.lifetime_randomness = 0.4; p.preprocess = 0.6; p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; p.emission_box_extents = Vector3(0.5, 0.35, 0.5); p.position.y = 0.55; p.direction = Vector3.UP; p.spread = 180; p.gravity = Vector3.ZERO; p.initial_velocity_min = 0.04; p.initial_velocity_max = 0.16; p.scale_amount_min = 0.4; p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.color_ramp = Effetti._rampa([[0.0, Color(1, 1, 1, 0)], [0.3, Color(1, 1, 1, 1)], [1.0, Color(1, 1, 1, 0)]]); return p


## Le vesce che cedono tutte insieme.
func sbuffo(pos: Vector3) -> void:
	var p := CPUParticles3D.new(); var q := QuadMesh.new(); q.size = Vector2.ONE * 0.9; var m := StandardMaterial3D.new(); m.albedo_texture = Effetti.FUMO; m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = Color(0.80, 0.71, 0.46, 0.50); m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; m.vertex_color_use_as_albedo = true; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; q.material = m
	p.mesh = q; p.amount = 26; p.lifetime = 1.1; p.one_shot = true; p.explosiveness = 0.92; p.direction = Vector3(0, 0.35, 0); p.spread = 90; p.flatness = 0.55; p.gravity = Vector3(0, -0.15, 0); p.initial_velocity_min = 1.0; p.initial_velocity_max = 2.6; p.damping_min = 1.6; p.damping_max = 2.6; p.angle_min = 0; p.angle_max = 360; p.scale_amount_min = 0.5; p.scale_amount_max = 1.2; p.scale_amount_curve = Effetti._curva(0.4, 1.4); p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.color_ramp = Effetti._rampa([[0.0, Color(1, 1, 1, 0.9)], [0.4, Color(1, 1, 1, 0.7)], [1.0, Color(1, 1, 1, 0)]]); add_child(p); p.position = pos + Vector3(0, 0.45, 0); p.emitting = true; var tw := p.create_tween(); tw.tween_interval(1.7); tw.tween_callback(p.queue_free)


## Un colpo di tosse: due sbuffi davanti alla bocca.
func tosse(bocca: Vector3, verso: Vector3) -> void:
	var p := _granelli(); p.amount = 14; p.one_shot = true; p.explosiveness = 0.7; p.lifetime = 0.7; p.preprocess = 0.0; p.emission_box_extents = Vector3.ONE * 0.03; p.direction = verso + Vector3(0, 0.1, 0); p.spread = 22; p.initial_velocity_min = 0.6; p.initial_velocity_max = 1.5; add_child(p); p.position = bocca; p.emitting = true; var tw := p.create_tween(); tw.tween_interval(1.2); tw.tween_callback(p.queue_free)


func pulisci() -> void:
	for q: Array in _celle.values(): q[0].queue_free(); q[1].queue_free()
	_celle.clear()
