extends Node3D
## BE-070/071. Coordinate locali come Ricadute. Il terreno può fornire
## materiale_be070(p) -> "fango", "cenere", "polvere" o "pulito".
const SH = preload("res://effetti/dopobattaglia.gdshader")
const MAX_SEGNI := 192
const MAX_VOLI := 96
var mappa: Node3D
var attivo: Callable
var visto: Callable
var libero: Callable
var segni: MultiMesh
var voli: MultiMesh
var mat := ShaderMaterial.new()
var zone: Array[Dictionary] = []
var aria: Array[Dictionary] = []
var lastre: Array[Dictionary] = []
var rng := RandomNumberGenerator.new()
var indice := 0
var occhio := 1
var tempo := 0.0
var ultimo := 0.0
var rottami: Node3D

func prepara(m: Node3D, r: Node3D, accendi: Callable, osserva: Callable, spazio: Callable) -> void:
	mappa = m
	rottami = r
	attivo = accendi
	visto = osserva
	libero = spazio
	mat.shader = SH
	mat.set_shader_parameter("fog_map", m.get("fog_tex"))
	mat.set_shader_parameter("misura", Vector2(m.get("dimensione")))
	segni = _lotto(QuadMesh.new(), MAX_SEGNI)
	voli = _lotto(BoxMesh.new(), MAX_VOLI)
	pulisci()

func _lotto(mesh: Mesh, limite: int) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = limite
	mm.visible_instance_count = 0
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.material_override = mat
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	return mm

func guarda(squadra: int) -> void:
	occhio = 1 << squadra
	mat.set_shader_parameter("occhio", occhio)

func pulisci() -> void:
	zone.clear()
	aria.clear()
	lastre.clear()
	tempo = 0.0
	ultimo = 0.0
	indice = 0
	if segni != null:
		segni.visible_instance_count = 0
		voli.visible_instance_count = 0
	mat.set_shader_parameter("ora", tempo)
	set_process(false)

func _segno(p: Vector3, dir: Vector3, mis: Vector2, c: Color, tipo: int, chi: int, fra: float) -> void:
	var asse := dir.cross(Vector3.UP)
	var t := Transform3D(Basis(asse * mis.x, dir * mis.y, Vector3.UP), p + Vector3.UP * .008)
	ultimo = maxf(ultimo,tempo+fra)
	segni.set_instance_transform(indice, t)
	segni.set_instance_color(indice, c)
	segni.set_instance_custom_data(indice, Color(tipo, chi, tempo + fra, rng.randf()))
	indice = (indice + 1) % MAX_SEGNI
	segni.visible_instance_count = mini(MAX_SEGNI, segni.visible_instance_count + 1)
	set_process(true)

func terreno(p: Vector3) -> String:
	for zona in zone:
		if zona.chi != occhio: continue
		var z: Vector3 = zona.p
		if absf(z.y-p.y) < .24 and p.distance_squared_to(z) < 1.65:
			return "cenere"
	if mappa.has_method("materiale_be070"):
		return str(mappa.call("materiale_be070", p))
	if rottami.has_method("sotto") and rottami.call("sotto", p):
		return "polvere"
	return "velo"

func passo(p: Vector3, dir: Vector3, piede: int, chi: int, fra: float, sporco: bool, trascina: bool) -> void:
	if not attivo.call() or (chi & occhio) == 0 or not visto.call(p): return
	var base := terreno(p)
	if base == "pulito": return
	var lato := dir.cross(Vector3.UP) * (1 if piede == 0 else -1)
	var c := Color("907955", .27)
	match base:
		"fango": c = Color("39271a", .80)
		"cenere": c = Color("211e1a", .71)
		"polvere": c = Color("bca98c", .58)
	if not sporco:
		_segno(p, dir.rotated(Vector3.UP, -.09 if piede == 0 else .09), Vector2(.134,.302), c, piede, chi, fra)
	if trascina and piede == 0:
		_segno(p + lato*.104, dir, Vector2(.048,.36), c, 2, chi, fra)
	if base == "fango": return
	set_process(true)
	for i in (2 if base == "velo" else 6):
		var v := -dir*rng.randf_range(.04,.31) + lato*rng.randf_range(-.09,.23) + Vector3.UP*rng.randf_range(.08,.27)
		_volo(p, v, .54, fra, chi, 3)

func _volo(p: Vector3, v: Vector3, durata: float, fra: float, chi: int, tipo: int) -> void:
	if aria.size() >= MAX_VOLI: return
	aria.append({p=p, v=v, vita=durata, da=tempo+fra, chi=chi, tipo=tipo, giro=rng.randf()*TAU})
	set_process(true)

func scoppio(p: Vector3) -> void:
	if not attivo.call() or not visto.call(p) or not mappa.has_method("suolo"): return
	p.y = mappa.call("suolo", p + Vector3.UP*.30)
	if zone.size() >= 16: zone.pop_front()
	zone.append({p=p, chi=occhio})
	for i in 28:
		var v := Vector3.RIGHT.rotated(Vector3.UP, rng.randf()*TAU)*rng.randf_range(.12,.96)
		if not libero.call(p+Vector3.UP*.19, p+Vector3.UP*.19+v): continue
		var fine := p + v
		if absf(float(mappa.call("suolo",fine+Vector3.UP*.3))-p.y) > .10: continue
		if i < 12:
			_volo(fine, Vector3.ZERO, rng.randf_range(3.5,8.0), rng.randf()*.42, occhio, 4)
		else:
			_volo(p+v*.45, v*.075+Vector3.UP*rng.randf_range(.12,.31), rng.randf_range(2.5,5.2), rng.randf()*.6, occhio, 5)

func scheggia(p: Vector3, n: Vector3, b: AABB) -> void:
	if not attivo.call() or lastre.size() >= 4 or not visto.call(p): return
	lastre.append({p=p, n=n, b=b, da=tempo, fine=rng.randf_range(1.35,2.4), chi=occhio})
	set_process(true)

func varco(b: AABB) -> void:
	for i in range(lastre.size()-1,-1,-1):
		if lastre[i].b == b: lastre.remove_at(i)
	_disegna()

func _pezzo(i: int, t: Transform3D, c: Color, tipo: int, chi: int) -> void:
	voli.set_instance_transform(i,t)
	voli.set_instance_color(i,c)
	voli.set_instance_custom_data(i, Color(tipo,chi,0,0))

func _disegna() -> void:
	var k := 0
	for i in range(lastre.size()-1,-1,-1):
		var q := lastre[i]
		var n: Vector3 = q.n
		var lato := n.cross(Vector3.UP)
		var a: float = (tempo-q.da)/q.fine
		var dim := Vector3(.186,.129,.061)
		var rot := Basis(lato, -.52*pow(a,4.0)-.044*sin(17*a)) * Basis(lato,Vector3.UP,-n)
		var p: Vector3 = q.p + n*(.045+.038*a*a)
		var tinta := Color("91614a")
		if q.chi != occhio or not visto.call(p):
			lastre.remove_at(i)
		elif a >= 1.0:
			rottami.call("lancia","sasso",dim,tinta,Transform3D(rot,p),n*.34+Vector3.DOWN*.22,-lato*3.1)
			lastre.remove_at(i)
		else:
			_pezzo(k,Transform3D(rot.scaled_local(dim),p),tinta,6,q.chi)
			k += 1
	for i in range(aria.size()-1,-1,-1):
		var q := aria[i]
		var t: float = tempo-q.da
		if t >= q.vita:
			aria.remove_at(i)
			continue
		if t < 0 or k >= MAX_VOLI: continue
		var u: float = t/q.vita
		var p: Vector3 = q.p+q.v*t
		var s := Vector3.ONE*.009
		var c := Color("eadbbf", .61*sin(PI*u))
		if q.tipo == 4:
			p.y += .012
			s = Vector3(.052,.018,.024)*(.65+.45*sin(q.giro))
			c = Color("28221f").lerp(Color("ff671a"),pow(1-u,2.2))
			c.a = 1.0-smoothstep(.86,1.0,u)
		elif q.tipo == 3:
			s = Vector3.ONE*(.029+.072*u)
			c.a = .095*sin(PI*u)
		else:
			p.x += .048*sin(t*3+q.giro)
			p.z += .04*cos(t*2+q.giro)
		_pezzo(k,Transform3D(Basis(Vector3.UP,q.giro).scaled_local(s),p),c,q.tipo,q.chi)
		k += 1
	voli.visible_instance_count = k

func _process(dt: float) -> void:
	if not attivo.call():
		pulisci()
		return
	tempo += dt
	if tempo-dt <= ultimo: mat.set_shader_parameter("ora",tempo)
	if not aria.is_empty() or not lastre.is_empty() or voli.visible_instance_count > 0: _disegna()
	if aria.is_empty() and lastre.is_empty() and segni.visible_instance_count == 0: set_process(false)
