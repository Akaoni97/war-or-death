class_name NotteZombie
extends MultiMeshInstance3D
## Il supermercato dopo l'epidemia: colori spenti, luce di luna al posto delle insegne accese, sangue secco e sporco per terra. Solo da vedere.

const SPENTE := 0.45         # quanto colore perdono le luci del negozio
const ALTO := 0.012          # sopra il pavimento, sotto acqua e segni di gioco
const POZZE := 11
const STRISCIATE := 7
const SPORCO := 34


func prepara(m: Mappa) -> void:
	if m is MappaAvamposto or m is MappaPresidio or m is MappaCampagna: return   # hanno gia la loro notte: lampade, sangue e sporco stanno nei loro dettagli
	for n in m.get_children():
		if n is WorldEnvironment: _aria(n.environment)
		elif n is DirectionalLight3D: n.light_color = Color(0.74, 0.82, 0.90); n.light_energy *= 0.95
		elif n is OmniLight3D: n.light_color = _spenta(n.light_color)
	_a_terra(m)


static func _spenta(c: Color) -> Color: var g := c.get_luminance(); return c.lerp(Color(g, g, g), SPENTE)


static func _aria(e: Environment) -> void:
	e.ambient_light_color = Color(0.56, 0.60, 0.62); e.ambient_light_energy *= 1.02; e.tonemap_exposure *= 0.90; e.glow_intensity *= 0.45; e.glow_bloom = 0.0; e.glow_hdr_threshold = 1.4
	e.adjustment_enabled = true; e.adjustment_saturation = 0.76; e.adjustment_contrast = 1.04


## Sempre gli stessi posti: sono i segni di quel negozio, non un effetto a caso.
func _a_terra(m: Mappa) -> void:
	var libere: Array[Vector2i] = []
	for y in m.dimensione.y: for x in m.dimensione.x: if m.board.is_walkable(Vector2i(x, y)): libere.append(Vector2i(x, y))
	var r := RandomNumberGenerator.new(); r.seed = 1967; var pose: Array = []
	for k in POZZE + STRISCIATE + SPORCO:
		var c := libere[r.randi() % libere.size()]; var forma := 1 if k < POZZE else (2 if k < POZZE + STRISCIATE else 0); var lungo := r.randf_range(0.9, 1.35) if forma == 1 else (r.randf_range(1.5, 1.9) if forma == 2 else r.randf_range(1.4, 2.4)); var gira := r.randf() * TAU
		if forma == 2:   # lungo la strada libera, senno finisce sotto uno scaffale
			var d := Vector2i(1, 0) if m.board.is_walkable(c + Vector2i(1, 0)) and not m.board.has_wall(c, c + Vector2i(1, 0)) else Vector2i(0, 1)
			if not m.board.is_walkable(c + d) or m.board.has_wall(c, c + d): continue
			gira = (0.0 if d.x != 0 else -PI / 2) + (PI if r.randf() < 0.5 else 0.0) + r.randf_range(-0.12, 0.12)
			pose.append([Transform3D(Basis(Vector3.UP, gira).scaled_local(Vector3(lungo, 1, 1.3)), (Mappa.at(c) + Mappa.at(c + d)) / 2), forma, r.randf()])
		else: pose.append([Transform3D(Basis(Vector3.UP, gira).scaled_local(Vector3(lungo, 1, lungo)), Mappa.at(c) + Vector3(r.randf_range(-0.2, 0.2), 0, r.randf_range(-0.2, 0.2))), forma, r.randf()])
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; var q := PlaneMesh.new(); q.size = Vector2.ONE; mm.mesh = q; mm.instance_count = pose.size()
	for i in pose.size(): var t: Transform3D = pose[i][0]; t.origin.y += ALTO + i * 0.00012; mm.set_instance_transform(i, t); mm.set_instance_custom_data(i, Color(pose[i][1], pose[i][2], 0.75 + 0.25 * pose[i][2], 0))
	var mat := ShaderMaterial.new(); mat.shader = preload("res://effetti/notte_zombie.gdshader"); mat.set_shader_parameter("fog_map", m.fog_tex); mat.set_shader_parameter("map_size", Vector2(m.dimensione)); mat.render_priority = -1
	multimesh = mm; material_override = mat; cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; custom_aabb = AABB(Vector3(0, -1, 0), Vector3(m.dimensione.x, 4, m.dimensione.y))
