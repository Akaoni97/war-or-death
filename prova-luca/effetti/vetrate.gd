class_name Vetrate
extends MultiMeshInstance3D
## I vetri dell'ospedale: lastre sottili che prendono la luce e vanno in pezzi quando ci passa un colpo o c'e uno scoppio. Restano rotte fino alla partita nuova.
## Solo immagini: per le regole attraverso le vetrate ci si vede e si spara comunque. Le lastre le conta MuraturaOspedale.

signal rotta(dove: Vector3)

const SCOPPIO := 3.4          # metri: entro qui uno scoppio le butta giu tutte
const COCCI := 12             # per lastra
const SCOSSA := 0.14          # metri: un colpo sul montante butta giu anche le lastre accanto

var lastre: Array = []        # [posto, posto al contrario, rotta in partenza, rotta adesso, seme]
var rotte := 0                # quante ne sono andate in partita
var _danni: Danni
var _m: MappaOspedale
var _briciole: Array[CPUParticles3D] = []   # quattro a turno: uno scoppio ne rompe tante insieme
var _caso := RandomNumberGenerator.new()


func prepara(m: MappaOspedale, danni: Danni = null) -> void:
	_caso.seed = 77; _danni = danni; _m = m; var q := QuadMesh.new(); q.size = Vector2.ONE
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = q; mm.instance_count = m.muratura.vetri.size(); multimesh = mm; cast_shadow = SHADOW_CASTING_SETTING_OFF
	for i in m.muratura.vetri.size(): var v: Array = m.muratura.vetri[i]; lastre.append([v[0], v[0].affine_inverse(), v[1], false, _caso.randf()]); mm.set_instance_transform(i, v[0])
	var s := ShaderMaterial.new(); s.shader = preload("res://effetti/vetrate.gdshader"); s.set_shader_parameter("rumore", preload("res://effetti/texture/ospedale_rumore.png")); s.set_shader_parameter("fog_map", m.fog_tex); s.set_shader_parameter("map_size", Vector2(m.dimensione)); material_override = s
	intere()
	if danni != null: danni.traccia.connect(passa); danni.scoppiato.connect(scoppio); danni.intero.connect(intere); for i in 4: _briciole.append(_sbriciola())


## Partita nuova: tornano quelle che c'erano.
func intere() -> void:
	rotte = 0; var r := RandomNumberGenerator.new(); r.seed = 5
	for i in lastre.size(): var l: Array = lastre[i]; l[3] = l[2]; multimesh.set_instance_custom_data(i, Color(1.0 if l[2] else 0.0, l[4], r.randf_range(-0.22, 0.22), r.randf_range(-0.22, 0.22)))


## Un proiettile ha fatto questa strada.
func passa(da: Vector3, a: Vector3) -> void:
	for i in lastre.size():
		var l: Array = lastre[i]; if l[3]: continue
		var p: Vector3 = l[1] * da; var q: Vector3 = l[1] * a
		if p.z * q.z >= 0.0: continue
		var o := p.lerp(q, p.z / (p.z - q.z)); if absf(o.x) < 0.5 + SCOSSA / (l[0] as Transform3D).basis.x.length() and absf(o.y) < 0.5: _rompi(i, Vector2(o.x, o.y), (a - da).normalized() * 1.6)


func scoppio(pos: Vector3) -> void:
	for i in lastre.size(): var l: Array = lastre[i]; var o: Vector3 = l[0].origin; if not l[3] and o.distance_to(pos) < SCOPPIO: _rompi(i, Vector2(_caso.randf_range(-0.2, 0.2), _caso.randf_range(-0.2, 0.2)), (o - pos).normalized() * 2.6)


func _rompi(i: int, dove: Vector2, spinta: Vector3) -> void:
	var l: Array = lastre[i]; var t: Transform3D = l[0]; l[3] = true; rotte += 1; multimesh.set_instance_custom_data(i, Color(1.0, l[4], clampf(dove.x, -0.3, 0.3), clampf(dove.y, -0.3, 0.3)))
	if _danni != null:
		for k in COCCI:
			var p := t * Vector3(_caso.randf_range(-0.42, 0.42), _caso.randf_range(-0.42, 0.42), 0); var s := _caso.randf_range(0.045, 0.12)
			_danni.rottami.lancia("coccio", Vector3(s, 0.008, s * _caso.randf_range(0.6, 1.2)), Color(0.70, 0.82, 0.84).darkened(_caso.randf_range(0.0, 0.35)), Transform3D(Basis.from_euler(Vector3(PI / 2, _caso.randf() * TAU, _caso.randf_range(-0.5, 0.5))), p), spinta * _caso.randf_range(0.3, 1.0) + Vector3(_caso.randf_range(-0.4, 0.4), _caso.randf_range(-0.3, 0.7), _caso.randf_range(-0.4, 0.4)), Vector3(_caso.randf_range(-9, 9), _caso.randf_range(-5, 5), _caso.randf_range(-9, 9)))
		var c := Vector2i(clampi(floori(t.origin.x), 0, _m.dimensione.x - 1), clampi(floori(t.origin.z), 0, _m.dimensione.y - 1))
		if _m._fog_goal[c.y * _m.dimensione.x + c.x] > 0.5: var b := _briciole[rotte % _briciole.size()]; b.position = t.origin; b.emission_box_extents = Vector3(absf(t.basis.x.x), t.basis.y.length(), absf(t.basis.x.z)) * 0.45; b.direction = spinta.normalized(); b.restart()   # al buio non si dice niente
	rotta.emit(t.origin)


## Le briciole: luccicano per aria mezzo secondo e a terra non resta niente che brilli.
func _sbriciola() -> CPUParticles3D:
	var p := CPUParticles3D.new(); p.emitting = false; p.one_shot = true; p.explosiveness = 0.95; p.amount = 44; p.lifetime = 0.6; p.lifetime_randomness = 0.4; p.mesh = Effetti._cubo(Vector3(0.018, 0.005, 0.018)); p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var s := StandardMaterial3D.new(); s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; s.albedo_color = Color(0.80, 0.95, 1.0); p.material_override = s
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX; p.spread = 48; p.initial_velocity_min = 0.5; p.initial_velocity_max = 2.8; p.gravity = Vector3(0, -7.5, 0); p.particle_flag_rotate_y = true; p.angle_max = 360; p.angular_velocity_min = -500; p.angular_velocity_max = 500; p.scale_amount_min = 0.5; p.scale_amount_max = 1.5; p.scale_amount_curve = Effetti._curva(1.0, 0.1); add_child(p); return p
