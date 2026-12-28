extends Node3D
## BE-060/061. Solo disegno, in coordinate locali della mappa.
## Nessun corpo fisico, chiamata casuale globale o ricerca di nodi per fotogramma.
const MATERIALE := preload("res://effetti/ambiente_vivo.gdshader")
const VENTOLE := [Vector3(16.89,0.475,6.53), Vector3(16.89,0.475,7.47)]
const ASSE := Vector3.LEFT
const RAGGIO := 3.8

var fogli: Array[Dictionary] = []
var rotori: Array[Dictionary] = []
var _carta: MultiMesh
var _telaio: MultiMesh
var _pale: MultiMesh
var _mat: ShaderMaterial
var _attiva: Callable
var _muri: Array
var _tempo := 0.0
var _tipo := 0
var _voli := 0

func prepara(m: Node3D, attiva: Callable) -> void:
	_attiva = attiva
	_muri = m.walls
	var centri: Array[Vector2]
	match m.nome:
		"Casa":
			_tipo = 1
			centri = [Vector2(8.4,9),Vector2(9.5,8.2),Vector2(13.5,5.8),Vector2(7.5,10.7)]
		"Strada":
			_tipo = 1
			centri = [Vector2(6,4.8),Vector2(16,4.7),Vector2(16.4,11.3),Vector2(14.6,8)]
		"Magazzino":
			centri = [Vector2(15.6,6.85), Vector2(9.4,5.55), Vector2(9.1,11.44)]
		"Uffici":
			_tipo = 1
			centri = [Vector2(5.35,1.63), Vector2(18.65,14.37), Vector2(14.55,14.45), Vector2(10.03,4.52)]
		"Banca":
			_tipo = 2
			centri = [Vector2(9.6,7.51), Vector2(11.9,7.47), Vector2(13.45,7.47), Vector2(11.83,9.42)]
		_:
			queue_free()
			return
	_mat = ShaderMaterial.new()
	_mat.shader = MATERIALE
	_mat.set_shader_parameter("nebbia", m.fog_tex)
	_mat.set_shader_parameter("dimensione", Vector2(m.dimensione))
	_mat.set_shader_parameter("tipo", _tipo)
	if _tipo == 0:
		var ferro := _mat.duplicate() as ShaderMaterial
		ferro.set_shader_parameter("tipo", 3)
		_telaio = _lotto(_metallo(false), ferro, 2)
		_pale = _lotto(_metallo(true), ferro, 2)
		for p: Vector3 in VENTOLE:
			rotori.append({p=p, angolo=0.0, velocita=0.0, guasto=false, perso=false})
	var piano := PlaneMesh.new()
	piano.size = [Vector2(0.16,0.22), Vector2(0.21,0.29), Vector2(0.173,0.088)][_tipo]
	if m is MappaStrada: piano.size = Vector2(0.17,0.22)
	piano.subdivide_depth = 4
	piano.subdivide_width = 2
	var quanti := 6 if _tipo == 2 else 4
	_carta = _lotto(piano, _mat, centri.size()*quanti)
	for c in centri:
		var cella := Vector2i(c)
		var quota := float(m.livello(cella)) * Quota.MEZZO
		for i in quanti:
			var fase := 2.4 * i + 1.7 * c.x
			var r := 0.095 + 0.051 * i
			var inizio := Vector3(c.x + r*cos(fase), quota + 0.014 + i*0.002, c.y + r*sin(fase))
			fogli.append({inizio=inizio, fase=fase, centro=Vector3(c.x,inizio.y,c.y)})
	ripristina()

func _lotto(mesh: Mesh, mat: ShaderMaterial, n: int) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = n
	var vista := MultiMeshInstance3D.new()
	vista.multimesh = mm
	vista.material_override = mat
	vista.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	vista.extra_cull_margin = 0.15
	add_child(vista)
	return mm

func ripristina() -> void:
	_tempo = 0.0
	_voli = 0
	visible = _attiva.call()
	_mat.set_shader_parameter("tempo", 0.0)
	for i in fogli.size():
		var f := fogli[i]
		f.p = f.inizio
		f.yaw = f.fase
		f.volo = false
		_posa(i, f.p, Basis(Vector3.UP, f.yaw), 0.0)
	for i in rotori.size():
		var v := rotori[i]
		v.angolo = i * 0.63
		v.velocita = 5.2 if i == 0 else -4.1
		v.guasto = false
		v.perso = false
		_motore(i, true)

func _libero(a: Vector3, b: Vector3) -> bool:
	var da := Vector2(a.x,a.z)
	var fine := Vector2(b.x,b.z)
	for w in _muri:
		var u := Vector2(w[0])
		var v := Vector2(w[1])
		var centro := (u+v+Vector2.ONE)*0.5
		var bordo := (v-u).orthogonal()*0.5
		if Geometry2D.get_closest_point_to_segment(da,centro-bordo,centro+bordo).distance_to(da) < 0.05: continue   # la carica sta su questo muro e lo apre: non ripara nessuno
		if Geometry2D.segment_intersects_segment(da,fine,centro-bordo,centro+bordo) != null:
			return false
	return true

func onda(pos: Vector3, _chiusura: float) -> void:
	# La rottura resta anche se si riattiva Atmosfera dopo il colpo.
	for i in rotori.size():
		var v := rotori[i]
		var d := pos.distance_to(v.p)
		if d < 2.35 and _libero(pos, v.p):
			v.guasto = true
			v.perso = v.perso or d < 0.85
			_motore(i,true)
	if not _attiva.call(): return
	for i in fogli.size():
		var f := fogli[i]
		var delta: Vector3 = f.p - pos
		var forza := 1.0 - delta.length()/RAGGIO
		if absf(pos.y-f.inizio.y) > 1.05 or forza <= 0.0 or not _libero(pos, f.p): continue
		# Anche due scoppi ravvicinati partono dalla posa corrente.
		if not f.volo: _voli += 1
		f.volo = true
		f.da = f.p
		f.base = f.orientamento
		f.t = 0.0
		f.durata = 0.65 + forza*0.84 + 0.12*sin(f.fase)
		f.altezza = minf(1.45 - (f.p.y - f.inizio.y), forza*(0.83 + 0.27*cos(f.fase)))
		var verso := Vector3(delta.x,0,delta.z).normalized().rotated(Vector3.UP,0.43*sin(f.fase))
		# Ogni gruppo resta nella porzione libera della sua stanza.
		var scarto: Vector3 = f.p - f.centro
		scarto.y = 0
		var fine: Vector3 = f.centro + (scarto + verso*forza*(0.62+0.18*cos(f.fase))).limit_length(0.45+0.09*sin(f.fase))
		f.fine = fine if _libero(f.p,fine) else f.inizio
		f.yaw += forza*(1.9 + sin(f.fase))
		f.giri = 1 if forza > 0.32 else 0
		f.forza = forza

func _process(dt: float) -> void:
	visible = _attiva.call()
	for i in rotori.size():
		var v := rotori[i]
		if v.perso or is_zero_approx(v.velocita): continue
		if v.guasto: v.velocita = move_toward(v.velocita,0,dt*3.1)
		v.angolo = fposmod(v.angolo + v.velocita*dt, TAU)
		if visible or v.guasto: _motore(i,false)
	if not visible and _voli == 0: return
	_tempo = fmod(_tempo + dt, TAU*10.0)
	_mat.set_shader_parameter("tempo", _tempo)
	if _voli == 0: return
	for i in fogli.size():
		var f := fogli[i]
		if not f.volo: continue
		f.t = minf(f.t + dt/f.durata,1.0)
		var t: float = f.t
		var arco := 4*t*(1-t)
		var p: Vector3 = f.da.lerp(f.fine,1.0-pow(1.0-t,2.4))
		p.y = lerpf(f.da.y,f.fine.y,t) + arco*f.altezza
		p.x += arco*0.072*sin(t*9.0+f.fase)
		var q: Quaternion = f.base.slerp(Quaternion(Vector3.UP,f.yaw),smoothstep(0.0,1.0,t))
		var b := Basis(q).rotated(Vector3.RIGHT,TAU*f.giri*t+arco*f.forza*sin(t*11.0+f.fase))
		f.p = p
		_posa(i,p,b,arco)
		if t >= 1.0:
			f.volo = false
			_voli -= 1

func _posa(i: int, p: Vector3, b: Basis, aria: float) -> void:
	fogli[i].orientamento = b.get_rotation_quaternion()
	fogli[i].aria = aria
	_carta.set_instance_transform(i,Transform3D(b,p))
	_carta.set_instance_custom_data(i,Color(fogli[i].fase,aria,0,1))

func _motore(i: int, telaio: bool) -> void:
	var v := rotori[i]
	var base := Basis(Vector3.UP,-PI/2)
	var posto: Vector3 = v.p
	if v.perso: posto.y -= 4
	var stato := Color(0,0,2.0 if v.perso else float(v.guasto),1)
	if telaio:
		_telaio.set_instance_transform(i,Transform3D(base,posto))
		_telaio.set_instance_custom_data(i,stato)
		_pale.set_instance_custom_data(i,stato)
	_pale.set_instance_transform(i,Transform3D(base.rotated(ASSE,v.angolo),posto))

# Carcassa, cornice zincata, griglia, rotore a sei pale inclinate e mozzo.
func _metallo(mobile: bool) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var acciaio := Color(0.24,0.28,0.29)
	var buio := Color(0.027,0.035,0.04)
	var ocra := Color(0.68,0.29,0.04)
	if mobile:
		for i in 6:
			var b := Basis(Vector3.BACK,TAU*i/6.0)
			_pezzo(st,b*Vector3(0,0.166,0.047),Vector3(0.11,0.23,0.012),b*Basis(Vector3.UP,0.34),acciaio)
			_pezzo(st,b*Vector3(0,0.27,0.047),Vector3(0.11,0.022,0.014),b*Basis(Vector3.UP,0.34),ocra)
		_pezzo(st,Vector3(0,0,0.06),Vector3(0.114,0.114,0.06),Basis.IDENTITY,ocra)
	else:
		_pezzo(st,Vector3(0,0,-0.019),Vector3(0.72,0.72,0.058),Basis.IDENTITY,buio)
		for i in 4:
			var b := Basis(Vector3.BACK,PI*i/2)
			_pezzo(st,b*Vector3(0,0.34,0.043),Vector3(0.68,0.035,0.133),b,acciaio)
			_pezzo(st,b*Vector3(0.304,0.304,0.024),Vector3(0.036,0.036,0.035),b,ocra)
		for i in 24:
			var b := Basis(Vector3.BACK,TAU*i/24)
			_pezzo(st,b*Vector3(0,0.305,0.083),Vector3(0.084,0.018,0.03),b,acciaio)
		for i in range(-3,4):
			_pezzo(st,Vector3(0.08*i,0,0.104),Vector3(0.009,0.66,0.009),Basis.IDENTITY,Color(0.08,0.1,0.105))
	st.generate_normals()
	return st.commit()

func _pezzo(st: SurfaceTool, p: Vector3, misura: Vector3, b: Basis, colore: Color) -> void:
	var cubo := BoxMesh.new()
	cubo.size = misura
	var a := cubo.get_mesh_arrays()
	st.set_color(colore)
	for i in a[Mesh.ARRAY_INDEX]:
		st.add_vertex(p+b*a[Mesh.ARRAY_VERTEX][i])
