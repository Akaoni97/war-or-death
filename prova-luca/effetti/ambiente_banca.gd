class_name AmbienteBanca
extends Node3D
## La notte in Banca: la luna che entra dal tetto sfondato con la polvere dentro, banconote che volano, foschia in strada, il lampadario che cede. E l'allarme: le luci rosse girano piano, mai a scatti.
## Si spegne da Impostazioni, voce Atmosfera; le luci dell'allarme restano, perche dicono cosa sta succedendo.

const ROSSE := [Vector3(15.1, MappaBanca.H1 + 1.55, 9.6), Vector3(7.6, MappaBanca.H1 + 1.5, 6.6), Vector3(19.0, MappaBanca.H1 + 1.6, 11.0)]
const ROSSO := Color(1.0, 0.13, 0.07)
const GIRO := 1.9                          # secondi per un giro: lento, per gli occhi
var _luci: Array = []                      # [luce, forza, sfasamento]
var _mano := Ambiente.new()
var _fumi := Node3D.new()
var _t := 0.0
var _allarme := 0.0                        # 0 spento, 1 acceso: sale piano
var _suona := false
var _rosse: Array[OmniLight3D] = []
var _aloni: Array[StandardMaterial3D] = []
var _pavimento: ShaderMaterial
var _specchi: Array[Vector4] = []
var _caso := RandomNumberGenerator.new()


func prepara(m: Mappa) -> void:
	add_to_group("atmosfera"); _caso.randomize(); add_child(_fumi); _mano.ready.connect(func() -> void: _mano.set_process(false)); _fumi.add_child(_mano); _mano.set_process(false)
	for l: OmniLight3D in m.find_children("*", "OmniLight3D", true, false): _luci.append([l, l.light_energy, _caso.randf() * TAU])
	var e: Effetti = get_parent().get("effetti")
	if e != null: e.danni = Danni.new(); m.add_child(e.danni); e.danni.prepara(m); e.danni.rottami.gente = func() -> Array: return get_parent().get("pieces")
	if e != null and m is MappaBanca:
		var banca_fx := preload("res://effetti/banca_be082.gd").new()
		e.danni.add_child(banca_fx)
		banca_fx.prepara(e.danni)
	_pavimento = m.floor_mat; _specchi.assign(_pavimento.get_shader_parameter("specchi"))
	for p: Vector3 in ROSSE:
		var l := OmniLight3D.new(); l.light_color = ROSSO; l.omni_range = 5.0; l.omni_attenuation = 1.1; l.light_specular = 0.1; l.light_energy = 0.0; l.position = p; l.visible = false; add_child(l); _rosse.append(l)
		var s := StandardMaterial3D.new(); s.albedo_texture = Effetti.ALONE; s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; s.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; s.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED; s.albedo_color = Color.BLACK
		var n := MeshInstance3D.new(); n.mesh = Effetti._q(1.0); n.material_override = s; n.position = p; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(n); _aloni.append(s)
	var h1 := MappaBanca.H1; var h2 := MappaBanca.H2
	# polvere: tanta nei raggi di luna, poca altrove
	_mano._sciame(AABB(Vector3(10.4, h2 + 0.1, 2.3), Vector3(5.0, 1.5, 2.6)), 34, Effetti.ALONE, {tinta = Color(0.72, 0.84, 1.0, 0.55), vita = 11.0, deriva = Vector3(0.15, -0.35, 0.1), ondeggia = 0.2}, Vector2(0.018, 0.045))
	_mano._sciame(AABB(Vector3(5.5, h1 + 0.2, 7.0), Vector3(9.5, 1.3, 8.0)), 46, Effetti.ALONE, {tinta = Color(1.0, 0.86, 0.62, 0.42), vita = 12.0, deriva = Vector3(0.2, -0.1, 0.12), ondeggia = 0.22}, Vector2(0.016, 0.04))
	_mano._sciame(AABB(Vector3(16.3, h1 + 0.2, 9.4), Vector3(5.4, 1.0, 4.2)), 18, Effetti.ALONE, {tinta = Color(0.80, 1.0, 0.86, 0.40), vita = 12.0, deriva = Vector3(0.05, -0.1, 0.05), ondeggia = 0.12}, Vector2(0.016, 0.036))
	# foschia bassa in strada e fumo dalle macerie
	var foschia := {tinta = Color(0.55, 0.64, 0.76, 0.075), luce = 0.0, vita = 16.0, deriva = Vector3(1.2, 0.08, 0.5), ondeggia = 0.3, crescita = Vector2(0.8, 1.5)}
	for q in [[Rect2(-0.4, 0.5, 3.6, 16.5), 12], [Rect2(4, 16.2, 19, 1.6), 9], [Rect2(22.2, 1, 1.6, 15), 6]]: _mano._sciame(AABB(Vector3(q[0].position.x, 0.68, q[0].position.y), Vector3(q[0].size.x, 0.2, q[0].size.y)), q[1], Effetti.FUMO, foschia, Vector2(1.2, 2.0))
	_mano._sciame(AABB(Vector3(12.0, h1 + 0.1, 5.4), Vector3(2.0, 0.2, 1.0)), 7, Effetti.FUMO, {tinta = Color(0.45, 0.43, 0.42, 0.13), luce = 0.0, vita = 6.0, deriva = Vector3(0.4, 1.6, -0.4), ondeggia = 0.15, crescita = Vector2(0.5, 1.6)}, Vector2(0.5, 1.0))
	_raggi(); _banconote(); aggiorna()


## La luna dai buchi del tetto: due fasci freddi e larghi.
func _raggi() -> void:
	for d in [[Vector3(13.2, MappaBanca.H2 + 3.2, 2.1), Vector3(-0.32, -1.0, 0.46), 3.4, 0.085], [Vector3(11.9, MappaBanca.H2 + 2.5, 4.1), Vector3(-0.32, -1.0, 0.46), 3.9, 0.075]]:
		var c := CylinderMesh.new(); var v: Vector3 = d[1].normalized(); var lungo: float = d[2]; c.top_radius = 0.55; c.bottom_radius = 0.95; c.height = lungo; c.radial_segments = 24; c.rings = 1; c.cap_top = false; c.cap_bottom = false
		var mat := ShaderMaterial.new(); mat.shader = preload("res://effetti/cono.gdshader"); mat.set_shader_parameter("forza", d[3]); mat.set_shader_parameter("tinta", Color(0.66, 0.80, 1.0))
		var n := MeshInstance3D.new(); n.mesh = c; n.material_override = mat; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.position = d[0] + v * lungo / 2; n.basis = Basis(Quaternion(Vector3.DOWN, v)); _fumi.add_child(n)


## Qualche banconota che gira nell'aria davanti al caveau e dietro al furgone.
func _banconote() -> void:
	for a in [AABB(Vector3(13.0, MappaBanca.H1 + 0.9, 9.0), Vector3(3.0, 0.7, 3.5)), AABB(Vector3(7.0, 1.3, 16.5), Vector3(2.5, 0.6, 1.0))]:
		var p := CPUParticles3D.new(); var q := QuadMesh.new(); q.size = Vector2(0.10, 0.045); var m := StandardMaterial3D.new(); m.albedo_color = Color(0.40, 0.56, 0.36); m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.roughness = 0.9; q.material = m
		p.mesh = q; p.amount = 7; p.lifetime = 7.0; p.preprocess = 7.0; p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; p.emission_box_extents = a.size / 2; p.position = a.get_center(); p.direction = Vector3(0.6, -0.2, 0.3); p.spread = 60.0; p.initial_velocity_min = 0.03; p.initial_velocity_max = 0.12; p.gravity = Vector3(0, -0.035, 0)
		p.angular_velocity_min = -90.0; p.angular_velocity_max = 90.0; p.particle_flag_rotate_y = true; p.angle_max = 360.0; p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; p.emitting = false; _fumi.add_child(p); p.ready.connect(func() -> void: p.emitting = true)
		if p.is_inside_tree(): p.emitting = true


func aggiorna() -> void:
	_fumi.visible = Ambiente.attiva
	if not Ambiente.attiva: for l in _luci: l[0].light_energy = l[1]


func allarme(si: bool) -> void:
	_suona = si
	for l in _rosse: l.visible = si
	if not si: _allarme = 0.0; for s in _aloni: s.albedo_color = Color.BLACK


func _process(dt: float) -> void:
	_t += dt
	if _suona:
		_allarme = minf(_allarme + dt * 0.8, 1.0)
		for i in _rosse.size(): var k := (0.22 + 0.78 * pow(0.5 + 0.5 * sin(_t * TAU / GIRO + i * 2.1), 2.0)) * _allarme; _rosse[i].light_energy = 3.0 * k; _aloni[i].albedo_color = ROSSO * k
		_specchi[9].w = 1.5 * _rosse[0].light_energy / 3.0; _pavimento.set_shader_parameter("specchi", _specchi)
	if not Ambiente.attiva: return
	for i in _luci.size():
		var l: Array = _luci[i]; var k := 1.0 + 0.03 * sin(_t * 2.1 + l[2])
		if i == 0: var q := fposmod(_t * 0.09, 1.0); k = 1.0 - 0.45 * smoothstep(0.90, 0.93, q) * (1.0 - smoothstep(0.96, 1.0, q)) + 0.04 * sin(_t * 7.0)   # il lampadario cala e si riprende
		l[0].light_energy = l[1] * k * (1.0 - 0.35 * _allarme)
