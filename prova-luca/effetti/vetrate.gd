class_name Vetrate
extends MultiMeshInstance3D
## I vetri dell'ospedale: lastre sottili che prendono la luce e vanno in pezzi quando ci passa un colpo o c'e uno scoppio. Restano rotte fino alla partita nuova.
## Solo immagini: per le regole attraverso le vetrate ci si vede e si spara comunque. Le lastre le conta MuraturaOspedale.

signal rotta(dove: Vector3)

const SCOPPIO := 3.4          # metri: entro qui uno scoppio le butta giu tutte
const COCCI := 9              # per lastra

var lastre: Array = []        # [posto, posto al contrario, rotta in partenza, rotta adesso, seme]
var rotte := 0                # quante ne sono andate in partita
var _danni: Danni
var _caso := RandomNumberGenerator.new()


func prepara(m: MappaOspedale, danni: Danni = null) -> void:
	_caso.seed = 77; _danni = danni; var q := QuadMesh.new(); q.size = Vector2.ONE
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = q; mm.instance_count = m.muratura.vetri.size(); multimesh = mm; cast_shadow = SHADOW_CASTING_SETTING_OFF
	for i in m.muratura.vetri.size(): var v: Array = m.muratura.vetri[i]; lastre.append([v[0], v[0].affine_inverse(), v[1], false, _caso.randf()]); mm.set_instance_transform(i, v[0])
	var s := ShaderMaterial.new(); s.shader = preload("res://effetti/vetrate.gdshader"); s.set_shader_parameter("rumore", preload("res://effetti/texture/ospedale_rumore.png")); s.set_shader_parameter("fog_map", m.fog_tex); s.set_shader_parameter("map_size", Vector2(m.dimensione)); material_override = s
	intere()
	if danni != null: danni.traccia.connect(passa); danni.scoppiato.connect(scoppio); danni.intero.connect(intere)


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
		var o := p.lerp(q, p.z / (p.z - q.z)); if absf(o.x) < 0.5 and absf(o.y) < 0.5: _rompi(i, Vector2(o.x, o.y), (a - da).normalized() * 1.6)


func scoppio(pos: Vector3) -> void:
	for i in lastre.size(): var l: Array = lastre[i]; var o: Vector3 = l[0].origin; if not l[3] and o.distance_to(pos) < SCOPPIO: _rompi(i, Vector2(_caso.randf_range(-0.2, 0.2), _caso.randf_range(-0.2, 0.2)), (o - pos).normalized() * 2.6)


func _rompi(i: int, dove: Vector2, spinta: Vector3) -> void:
	var l: Array = lastre[i]; var t: Transform3D = l[0]; l[3] = true; rotte += 1; multimesh.set_instance_custom_data(i, Color(1.0, l[4], clampf(dove.x, -0.3, 0.3), clampf(dove.y, -0.3, 0.3)))
	if _danni != null:
		for k in COCCI:
			var p := t * Vector3(_caso.randf_range(-0.42, 0.42), _caso.randf_range(-0.42, 0.42), 0); var s := _caso.randf_range(0.035, 0.095)
			_danni.rottami.lancia("coccio", Vector3(s, 0.008, s * _caso.randf_range(0.6, 1.2)), Color(0.50, 0.60, 0.60).darkened(_caso.randf_range(0.0, 0.35)), Transform3D(Basis.from_euler(Vector3(PI / 2, _caso.randf() * TAU, _caso.randf_range(-0.5, 0.5))), p), spinta * _caso.randf_range(0.3, 1.0) + Vector3(_caso.randf_range(-0.4, 0.4), _caso.randf_range(-0.3, 0.7), _caso.randf_range(-0.4, 0.4)), Vector3(_caso.randf_range(-9, 9), _caso.randf_range(-5, 5), _caso.randf_range(-9, 9)))
	rotta.emit(t.origin)
