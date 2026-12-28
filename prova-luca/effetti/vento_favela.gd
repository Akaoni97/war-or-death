extends Node3D
## Geometria in coordinate mappa. UV2 = tipo/indice e peso della campata.
var _st := SurfaceTool.new()
var _mat := ShaderMaterial.new()
var _d: Danni
var _tempo := 0.0
var _onde := PackedVector4Array()
var _slot := 0
var _polvere: Array[CPUParticles3D] = []
var pannelli: Array[Dictionary] = []
var staccate := 0
var tessuti := 0
var _base := 0

func _init() -> void:
	_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_mat.shader = preload("res://effetti/vento_favela.gdshader")

func _punto(p: Vector3, n: Vector3, c: Color, uv: Vector2, tipo: int, peso: float) -> void:
	_st.set_color(c)
	_st.set_normal(n)
	_st.set_uv(uv)
	_st.set_uv2(Vector2(tipo, peso))
	_st.add_vertex(p)

func _griglia(w: int, h: int) -> void:
	for y in h:
		for x in w:
			var i := _base + y * (w + 1) + x
			for j in [i, i+1, i+w+1, i+1, i+w+2, i+w+1]: _st.add_index(j)
	_base += (w+1)*(h+1)

func filo(a: Vector3, b: Vector3, curva: float, c: Color, diam: float) -> void:
	var lato := (b-a).cross(Vector3.UP).normalized()
	for i in 25:
		var t := i / 24.0
		var peso := 4*t*(1-t)
		var p := a.lerp(b,t) - Vector3.UP*curva*peso
		for k in 5:
			var n := lato*cos(k*PI/2) + Vector3.UP*sin(k*PI/2)
			_punto(p+n*diam*0.5,n,c,Vector2.ZERO,0,peso)
	_griglia(4,24)

func stoffa(a: Vector3, b: Vector3, curva: float, centro: float, w: float, h: float, c: Color, festa: bool) -> void:
	tessuti += 1
	var n := (b-a).cross(Vector3.UP).normalized()
	var maglia := not festa and tessuti%3 != 0
	if maglia: h = minf(h,w*1.12)
	for y in 6:
		var v := y/5.0
		for x in 5:
			var u := x/4.0
			var taglio := 1.0-0.985*v if festa else 1.0
			if maglia: taglio = [0.73,1.0,0.96,0.62,0.64,0.68][y]
			var t := centro + (u-0.5)*w*taglio/a.distance_to(b)
			var peso := 4*t*(1-t)
			var p := a.lerp(b,t) - Vector3.UP*(curva*peso+h*v)
			if maglia and y==3 and x in [0,4]: p.y += h*0.25
			p += n*(sin(u*8+centro*14)*v*h*0.06)
			_punto(p,n,c,Vector2(u,v),-1 if maglia else 1,peso)
	_griglia(4,5)

func lamiera(a: Vector3, b: Vector3, w: float, c: Color) -> void:
	var tipo := 2+pannelli.size()
	pannelli.append({p=(a+b)*0.5, colore=c})
	for y in 7:
		for x in 13:
			var u := x/12.0
			var v := y/6.0
			var p := a.lerp(b,v) + Vector3((u-0.5)*w,0.004*cos(u*TAU*3),0)
			_punto(p,Vector3(0.48*sin(u*TAU*3),1,-0.16).normalized(),c,Vector2(u,v),tipo,0)
	_griglia(12,6)

func fine(m: Mappa) -> void:
	if m is MappaCampagna:
		# Lotti corti: nessuna campata prende tutte le luci della strada.
		var a := _st.commit_to_arrays()
		var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		var lotti := {}
		for i in range(0,ix.size(),3):
			var p: Vector3 = a[Mesh.ARRAY_VERTEX][ix[i]]
			var k := Vector2i(floori(p.x/6),floori(p.z/4))
			if not lotti.has(k):
				lotti[k] = SurfaceTool.new()
				lotti[k].begin(Mesh.PRIMITIVE_TRIANGLES)
			var st: SurfaceTool = lotti[k]
			for j in 3:
				var v := ix[i+j]
				st.set_color(a[Mesh.ARRAY_COLOR][v])
				st.set_uv(a[Mesh.ARRAY_TEX_UV][v])
				st.set_uv2(a[Mesh.ARRAY_TEX_UV2][v])
				st.set_normal(a[Mesh.ARRAY_NORMAL][v])
				st.add_vertex(a[Mesh.ARRAY_VERTEX][v])
		for st in lotti.values(): _monta(st.commit())
	else: _monta(_st.commit())
	_st = null
	_mat.set_shader_parameter("nebbia",m.fog_tex)
	_mat.set_shader_parameter("misura",Vector2(m.dimensione))
	for i in 4: _polvere.append(_nube())
	ripristina()
	aggiorna()

func _monta(forma: ArrayMesh) -> void:
	var rete := MeshInstance3D.new()
	rete.mesh = forma

	rete.material_override = _mat
	rete.extra_cull_margin = 0.5
	rete.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON   # le tettoie facevano ombra anche prima
	add_child(rete)

func collega(d: Danni) -> void:
	_d = d
	d.scoppiato.connect(_scoppio)
	d.intero.connect(ripristina)

func _calma() -> void:
	_onde.fill(Vector4(0,0,0,-10))
	_mat.set_shader_parameter("onde",_onde)
	for n in _polvere:
		n.emitting = false
		n.hide()

func ripristina() -> void:
	staccate = 0
	_mat.set_shader_parameter("rotte",0)
	_slot = 0
	_onde.resize(4)
	_calma()

func aggiorna() -> void:
	set_process(Ambiente.attiva)
	_mat.set_shader_parameter("attivo",Ambiente.attiva)
	if not Ambiente.attiva: _calma()

func _process(dt: float) -> void:
	_tempo += dt
	_mat.set_shader_parameter("tempo",_tempo)
	for n in _polvere:
		if n.visible and not _d._udibile(n.position): n.hide()

func _nube() -> CPUParticles3D:
	var n := CPUParticles3D.new()
	n.emitting = false
	n.one_shot = true
	n.amount = 16
	n.lifetime = 1.15
	n.explosiveness = 0.94
	n.direction = Vector3.UP
	n.spread = 83
	n.initial_velocity_min = 0.35
	n.initial_velocity_max = 1.05
	n.gravity = Vector3(0.32,-0.31,0.12)
	n.angle_max = 360
	n.scale_amount_min = 0.6
	n.scale_amount_max = 1.25
	n.scale_amount_curve = Curve.new()
	n.scale_amount_curve.add_point(Vector2(0,0.18))
	n.scale_amount_curve.add_point(Vector2(1,1))
	n.color_ramp = Gradient.new()
	n.color_ramp.colors = PackedColorArray([Color(0.74,0.44,0.21,0.48),Color(0.95,0.76,0.53,0)])
	var q := QuadMesh.new()
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = Effetti.FUMO
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	q.material = mat
	n.mesh = q
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	n.finished.connect(n.hide)
	return n

func _scoppio(p: Vector3) -> void:
	if not Ambiente.attiva or not _d._udibile(p): return
	_onde[_slot] = Vector4(p.x,p.y,p.z,_tempo)
	_mat.set_shader_parameter("onde",_onde)
	var n := _polvere[_slot]
	_slot = (_slot+1)%4
	n.position = p + Vector3.UP*0.1
	n.show()
	n.restart()
	var vicini: Array[int] = []
	for i in pannelli.size():
		if staccate & (1<<i): continue
		var q: Vector3 = pannelli[i].p
		if absf(q.y-p.y)>1.45 or q.distance_to(p)>1.72 or not _d._udibile(q): continue
		if not _d.ostacolo(p+Vector3.UP*0.45,q).is_empty(): continue
		vicini.append(i)
	vicini.sort_custom(func(i:int,j:int) -> bool: return p.distance_squared_to(pannelli[i].p)<p.distance_squared_to(pannelli[j].p))
	for k in mini(3,vicini.size()):
		var i := vicini[k]
		var q: Vector3 = pannelli[i].p
		if k>0 and q.distance_to(p)>1.4: break
		staccate |= 1<<i
		var vel := (q-p).normalized()*2.2 + Vector3((k-1)*0.85,1.3,0.2)
		_d.rottami.lancia("lamiera",Vector3(0.155,0.018,1.13),pannelli[i].colore,Transform3D(Basis(Vector3.RIGHT,-0.16),q),vel,Vector3(3+k,2,-5+k*5))
	_mat.set_shader_parameter("rotte",staccate)
