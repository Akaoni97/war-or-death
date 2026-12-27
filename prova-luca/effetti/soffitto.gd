extends RefCounted
## BE-046/047. Controsoffitto implicito del Magazzino. Solo effetti locali.
const PIOGGIA := preload("res://effetti/calce.gdshader")
const INTERNO := Rect2(7.0, 3.0, 16.0, 11.0)
const ALTEZZA:= 2.48
const MAX_ZONE := 2
var carico := {}
var zone: Array[Dictionary] = []
var rng := RandomNumberGenerator.new()

func _dentro(p: Vector3) -> bool:
	return INTERNO.has_point(Vector2(p.x,p.z))

func _chiave(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.x), floori(p.z))

func scoppio(fx: Node3D, pos: Vector3, fronti: Array) -> void:
	if fx.mappa.get("nome") != "Magazzino" or fx.mappa.dimensione != Vector2i(24,18): return
	if not _dentro(pos) or pos.y > ALTEZZA : return
	var forza := 0.0
	var punto := pos
	var normale := Vector3.RIGHT
	# Solo pareti raggiunte dai raggi dello scoppio, sul lato della detonazione.
	for q in fronti:
		var r: Dictionary = q.urto
		if q.peso <= forza or r.get("cosa","") != "muro" or not r.has("limiti"): continue
		var via: Vector3 = r.normale
		if absf(via.y) > 0.1 or via.dot(pos-r.pos) < 0.0: continue
		var centro: Vector3 = r.limiti.get_center() + via * 0.51
		if not _dentro(centro) or not fx.visto.call(centro): continue
		normale = via
		punto = centro
		forza = q.peso
	punto.y = ALTEZZA
	if not fx.visto.call(punto): return
	var id := _chiave(punto)
	var prima := float(carico.get(id,0.0))
	if prima >= 1.0: return
	# Un secondo scoppio aggiorna la stessa zona anche durante la coda di polvere.
	for i in range(zone.size()-1,-1,-1):
		var q := zone[i]
		if _chiave(q.p) == id:
			if q.t < 0.12: return
			_togli(i)
			break
	if zone.size() >= MAX_ZONE: return
	var dopo := minf(1.0, prima + 0.28 + forza * 1.02)
	carico[id] = dopo
	var lato := normale.cross(Vector3.UP)
	var nube := _pioggia(fx,punto,lato,dopo >= 1.0)
	zone.append({p=punto, asse=lato, via=normale, forte=dopo>=1.0, fase=0, t=0.0, nube=nube})

func _pioggia(fx: Node3D, p: Vector3, lato: Vector3, forte: bool) -> MultiMeshInstance3D:
	var n := MultiMeshInstance3D.new()
	n.position = p
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.custom_aabb = AABB(Vector3(-1.6,-2.8,-1.6),Vector3(3.2,3.2,3.2))
	var m := MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.use_custom_data = true
	m.mesh = QuadMesh.new()
	m.instance_count = 132 if forte else 62
	for i in m.instance_count:
		m.set_instance_transform(i,Transform3D.IDENTITY)
		m.set_instance_custom_data(i,Color(rng.randf(),rng.randf(),rng.randf(),rng.randf()))
	n.multimesh = m
	var mat := ShaderMaterial.new()
	mat.shader = PIOGGIA
	mat.set_shader_parameter("fog_map",fx.mappa.fog_tex)
	mat.set_shader_parameter("fumo",fx.FUMO)
	mat.set_shader_parameter("asse",lato)
	mat.set_shader_parameter("forte",forte)
	n.material_override = mat
	fx.add_child(n)
	return n

func _stacca(fx: Node3D, q: Dictionary) -> void:
	var a: Vector3 = q.asse
	var v: Vector3 = q.via
	var p: Vector3 = q.p
	var fase: int = q.fase
	var pieno: bool = q.forte and fase == 1
	var base := Basis(a,Vector3.UP,-v)
	var centro: Vector3 = p + a * [-0.28,0.0,0.29][fase]
	if not _dentro(centro) or not fx.visto.call(centro): return
	if pieno:
		# Due lembi si separano ruotando in versi opposti. Infine il profilo portante.
		for j in [-1,1]:
			var t := Transform3D(base.rotated(a,j*0.41),centro+v*(j*.156))
			fx.rottami.lancia("piastra",Vector3(.58,.038,.29),Color("a7a398") if j>0 else Color("787873"),t,v*(j*.26)+Vector3.DOWN*.49,a*(j*4.4)+Vector3.UP*.45)
	if fase==2 and q.forte:
		var t := Transform3D(base.rotated(v,.35),p+v*.19-Vector3.UP*.14)
		fx.rottami.lancia("piastra",Vector3(.78,.048,.052),Color("575450"),t,-a*.28+Vector3.DOWN*.18,v*4.2)
	fx._nube(centro-Vector3.UP*.16,false,1.76 if pieno else .88)
	if fase == 1: fx.suoni.prenota("muro",centro,.08,pieno)
	for i in (9 if pieno else 4):
		var g := rng.randf_range(.047,.132) * (1.25 if pieno else .78)
		var dove := centro + a*rng.randf_range(-.19,.19) + v*rng.randf_range(-.24,.24) - Vector3.UP*rng.randf_range(.11,.26)
		if not _dentro(dove) or not fx.visto.call(dove): continue
		var vel := Vector3.DOWN*rng.randf_range(.24,1.34) + a*rng.randf_range(-.74,.74) + v*rng.randf_range(-.27,.45)
		fx.rottami.lancia("sasso",Vector3(g,g*.34,g*1.28),Color("c5bbac").darkened(rng.randf_range(.0,.43)),Transform3D(base.rotated(v,i*.74),dove),vel,a*rng.randf_range(-7.,7.)+v*4.5)

func avanza(fx: Node3D, dt: float) -> void:
	for i in range(zone.size()-1,-1,-1):
		var q := zone[i]
		q.t += dt
		if q.t > 3.72 or not fx.visto.call(q.p):
			_togli(i)
			continue
		q.nube.material_override.set_shader_parameter("eta",q.t)
		if q.fase < 3 and q.t >= [.18,1.36,2.06][q.fase]:
			_stacca(fx,q)
			q.fase += 1

func _togli(i: int) -> void:
	zone[i].nube.visible = false
	zone[i].nube.queue_free()
	zone.remove_at(i)

func pulisci() -> void:
	while not zone.is_empty(): _togli(zone.size()-1)
	carico.clear()
