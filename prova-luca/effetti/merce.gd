extends Node3D
## BE-062 / 063. Solo disegno, in coordinate locali. Nessun aggiornamento a riposo.
const SH := preload("res://effetti/merce.gdshader")
const MAX_VOLI := 12
const MAX_MACCHIE := 24
const FIOCCHI := 12
var corsie: Array[Dictionary] = []
var frigo: Array[Dictionary] = []
var carri: Array[Dictionary] = []
var voli: Array[Dictionary] = []
var pozze: Array[Dictionary] = []
var aria: MultiMesh
var liquido: MultiMesh
var vetro: MultiMesh
var danni: Danni
var numero := 0

func prepara(m: Mappa, d: Danni) -> void:
	danni = d
	for n in m.get_children():
		if not n is MeshInstance3D or n.mesh == null: continue
		var modello: String = n.mesh.resource_path.get_file().get_basename()
		if modello in ["p_corsiaA_m","p_corsiaB_m","p_corsiaC_m"]:
			corsie.append({n=n,p=n.position,b=n.basis,nome=modello})
		elif modello == "p_frigo_m" or (m is MappaStrada and modello in ["p_distributore_m","p_lavatrice_m"]):
			frigo.append({n=n,p=n.position})
		elif modello == "p_carrelli_m":
			# Solo la copia grafica si sposta, il bersaglio resta al suo posto.
			var copia := MeshInstance3D.new()
			copia.mesh = n.mesh
			copia.material_override = n.material_override
			copia.visible = false
			add_child(copia)
			var finitura: Variant = n.get_instance_shader_parameter("officina")
			if finitura != null: copia.set_instance_shader_parameter("officina",finitura)
			carri.append({n=n,p=n.position,copia=copia,strati=n.layers})
	var piano := PlaneMesh.new()
	piano.size = Vector2.ONE
	liquido = _lotto(piano,MAX_MACCHIE,_materiale(m,false))
	aria = _lotto(QuadMesh.new(),maxi(1,frigo.size()*FIOCCHI),_materiale(m,true))
	vetro = _lotto(_bottiglia(),MAX_VOLI,null)
	d.ceduto.connect(_ceduto)
	d.colpito.connect(_colpito)
	d.scoppiato.connect(_scoppio)
	d.intero.connect(ripristina)
	ripristina()

func _materiale(m: Mappa, freddo: bool) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = SH
	mat.set_shader_parameter("nebbia",m.fog_tex)
	mat.set_shader_parameter("dimensione",Vector2(m.dimensione))
	mat.set_shader_parameter("brina",freddo)
	return mat

func _lotto(mesh: Mesh, quanti: int, mat: Material) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = quanti
	mm.visible_instance_count = 0
	var vista := MultiMeshInstance3D.new()
	vista.multimesh = mm
	vista.material_override = mat
	vista.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	vista.extra_cull_margin = 0.65
	add_child(vista)
	return mm

func ripristina() -> void:
	for c in corsie:
		c.esaurita = false
		c.uscite = 0
	for f in frigo:
		f.stadio = 0
		f.t = 10.0
	for c in carri: _ferma(c)
	voli.clear()
	pozze.clear()
	numero = 0
	for lotto in [aria,liquido,vetro]: lotto.visible_instance_count = 0
	set_process(false)

## Un carrello gia rovinato si sposta rovinato: la copia prende la forma e i buchi che ha in questo momento.
func _come_adesso(c: Dictionary) -> void:
	if c.copia.mesh != c.n.mesh: c.copia.mesh = c.n.mesh
	for i in Danni.SCAVI:
		var s: Variant = c.n.get_instance_shader_parameter("scavo%d" % i)
		if s != null and s != c.copia.get_instance_shader_parameter("scavo%d" % i): c.copia.set_instance_shader_parameter("scavo%d" % i,s)

func _ferma(c: Dictionary) -> void:
	if is_instance_valid(c.n) and c.copia.visible: c.n.layers = c.strati
	c.copia.visible = false
	c.t = 1.0

func _exit_tree() -> void:
	for c in carri:
		if is_instance_valid(c.copia): _ferma(c)

func _ceduto(nome: String, p: Vector3, giu: bool) -> void:
	for c in corsie:
		if c.nome != nome or c.esaurita or c.p.distance_squared_to(p)>0.04: continue
		c.esaurita = giu
		if not Ambiente.attiva or not danni._udibile(p): return
		# Le confezioni sono gia lanciate da Danni._butta.
		for i in (3 if giu else 1):
			if voli.size() >= MAX_VOLI or c.uscite >= 5: break
			var k: int = c.uscite
			c.uscite += 1
			var lato := 1.0 if k%2==0 else -1.0
			var x := -0.67+0.33*((k*3+1)%5)
			var da: Vector3 = p+c.b*Vector3(x,0.99-0.16*(k%3),0.21*lato)
			var fine: Vector3 = p+c.b*Vector3(x+0.12*sin(k*2.7),0.065,lato*(0.62+0.12*(k%3)))
			var urto := danni.ostacolo(da,fine)
			if not urto.is_empty() and urto.nodo != c.n:
				fine = da.lerp(urto.pos,0.66)
				fine.y = 0.065
			voli.append({da=da,fine=fine,t=-0.068*i,angolo=1.3*k,durata=0.48+0.04*(k%3)})
		set_process(true)
		return

func _colpito(cosa: String, p: Vector3) -> void:
	if cosa == "terra" or not Ambiente.attiva or not danni._udibile(p): return
	for f in frigo:
		var limiti: AABB = f.n.transform * f.n.mesh.get_aabb()
		if limiti.grow(0.025).has_point(p):
			_perdita(f,p,false)
			return

func _raggiunto(o: Dictionary, p: Vector3, raggio: float) -> bool:
	if not o.n.visible or p.distance_to(o.p)>raggio or not danni._udibile(o.p): return false
	# Le vetrine sono escluse dai muri di Danni. Intera o crepata ferma la spinta.
	var m: Variant = danni.mappa
	var da := Vector2(p.x,p.z)
	var a := Vector2(o.p.x,o.p.z)
	for coppia in m.finestre:
		var u := Vector2(coppia[0])
		var v := Vector2(coppia[1])
		var centro := (u+v+Vector2.ONE)*0.5
		var bordo := (v-u).orthogonal()*0.5
		if Geometry2D.segment_intersects_segment(da,a,centro-bordo,centro+bordo)!=null:
			if m.vetrate.stato(coppia[0],coppia[1])<Finestre.Stato.SCHEGGE: return false
	var urto := danni.ostacolo(p+Vector3.UP*0.36,o.p+Vector3.UP*0.31)
	return urto.is_empty() or urto.nodo==o.n

func _scoppio(p: Vector3) -> void:
	if not Ambiente.attiva or (danni.mappa is MappaStrada and not danni._udibile(p)): return
	for f in frigo:
		if _raggiunto(f,p,2.7): _perdita(f,p,true)
	for c in carri:
		if not _raggiunto(c,p,2.55): continue
		var via: Vector3 = c.p-p
		via.y = 0
		if via.is_zero_approx(): via = Vector3.BACK
		c.da = c.copia.position-c.n.position if c.copia.visible else Vector3.ZERO
		c.impulso = via.normalized()*lerpf(0.16,0.045,clampf(via.length()/2.55,0,1))
		c.t = 0.0
		if not c.copia.visible:
			c.strati = c.n.layers
			c.copia.layers = c.strati
			c.copia.transform = c.n.transform
			_come_adesso(c)
			c.copia.visible = true
			c.n.layers = 0
		set_process(true)

func _perdita(f: Dictionary, p: Vector3, forte: bool) -> void:
	if f.stadio>=2: return
	f.stadio = 2 if forte else f.stadio+1
	f.t = 0.0
	var lato := signf(p.z-f.p.z)
	if lato==0.0: lato = 1.0
	f.via = Vector3(0,0,lato)
	f.buco = f.p+Vector3(clampf(p.x-f.p.x,-0.83,0.83),0.51,lato*0.405)
	if danni.mappa is MappaStrada:
		f.via = f.n.basis.z.normalized()
		f.buco = f.p + Vector3.UP*0.41 + f.via*0.4
	_macchia(f.buco*Vector3(1,0,1)+f.via*0.30,true)
	_cocci(f.buco,3)
	set_process(true)

func _cocci(p: Vector3, n: int) -> void:
	for i in n:
		var rad := 2.4*i+numero
		var via := Vector3(cos(rad),0,sin(rad))
		danni.rottami.lancia("coccio",Vector3(0.035+0.007*i,0.013,0.052),Color(0.3,0.64,0.56),Transform3D(Basis(Vector3.UP,rad),p),via*(0.48+0.09*i)+Vector3.UP*(0.67+0.23*(i%3)),via*7.0)

func _macchia(p: Vector3, acqua: bool) -> void:
	var posto := numero%MAX_MACCHIE
	numero += 1
	p.y = 0.011+0.0004*(numero%5)
	if danni.mappa is MappaStrada: p.y += MappaCampagna.G
	var z := {p=p,t=0.0,acqua=acqua,fase=fposmod(0.618*numero,1.0)}
	if posto==pozze.size(): pozze.append(z)
	else: pozze[posto] = z

func _process(dt: float) -> void:
	var in_moto := false
	var quanti := 0
	for c in carri:
		if not c.copia.visible: continue
		c.t += dt/0.85
		if c.t>=1.0 or not Ambiente.attiva or not c.n.visible:
			_ferma(c)
			continue
		var t: float = c.t
		var spinta := sin(PI*pow(t,0.57))*(1.0-0.11*sin(t*16.0))
		c.copia.transform = c.n.transform
		_come_adesso(c)
		var scarto: Vector3 = c.da*pow(1.0-t,6.0)+c.impulso*spinta
		c.copia.position += scarto.limit_length(0.16)
		c.copia.rotate_y(0.07*spinta)
		in_moto = true
	for i in range(voli.size()-1,-1,-1):
		var v := voli[i]
		v.t += dt
		if v.t<0.0: continue
		var u: float = minf(v.t/v.durata,1.0)
		var p: Vector3 = v.da.lerp(v.fine,u)
		p.y = lerpf(v.da.y,v.fine.y,u*u)+0.26*u*(1.0-u)
		if u>=1.0:
			if Ambiente.attiva and danni._udibile(p):
				_cocci(p,5)
				_macchia(p,false)
			voli.remove_at(i)
		elif Ambiente.attiva and danni._udibile(p):
			var b := Basis(Vector3.UP,v.angolo+u*2.1)*Basis(Vector3.RIGHT,4.7*u)
			vetro.set_instance_transform(quanti,Transform3D(b,p))
			quanti += 1
	vetro.visible_instance_count = quanti
	var nuvole := 0
	for f in frigo:
		if f.t>=5.0: continue
		f.t += dt
		var durata := 4.8 if f.stadio==2 else 1.65
		if f.t>=durata:
			f.t = 10.0
			continue
		in_moto = true
		if not Ambiente.attiva or not danni._udibile(f.buco): continue
		for i in FIOCCHI:
			var eta: float = f.t-i*0.066
			if eta<0.0: continue
			var u := fmod(eta,0.8)/0.8
			var amp := 0.15+u*(0.78 if f.stadio==2 else 0.56)
			var p: Vector3 = f.buco+f.via*(0.085+0.62*u)+Vector3(sin(i*3.8+eta)*0.30*u,0.25*u-0.54*u*u,0)
			aria.set_instance_transform(nuvole,Transform3D(Basis.from_scale(Vector3.ONE*amp),p))
			aria.set_instance_custom_data(nuvole,Color(0.61*sin(PI*u)*(1.0-smoothstep(0.43,1.0,f.t/durata)),u+i*0.031,0,1))
			nuvole += 1
	aria.visible_instance_count = nuvole
	for i in pozze.size():
		var z := pozze[i]
		if z.t>=1.0: continue
		z.t = minf(1.0,z.t+dt*(0.48 if z.acqua else 1.6))
		var r := (1.0-pow(1.0-z.t,3.0))*(0.78 if z.acqua else 0.49)
		var b := Basis(Vector3.UP,z.fase*TAU).scaled_local(Vector3(maxf(0.001,r),1,maxf(0.001,r*0.74)))
		liquido.set_instance_transform(i,Transform3D(b,z.p))
		liquido.set_instance_custom_data(i,Color(z.t,z.fase,float(z.acqua),1))
		in_moto = in_moto or z.t<1.0
	liquido.visible_instance_count = pozze.size()
	set_process(in_moto or not voli.is_empty())

# Profilo tornito, vetro verde, etichetta e capsula.
func _bottiglia() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var profilo := [Vector2(0,-0.102),Vector2(0.038,-0.1),Vector2(0.039,-0.067),Vector2(0.039,0.011),Vector2(0.037,0.031),Vector2(0.016,0.057),Vector2(0.015,0.092),Vector2(0.019,0.092),Vector2(0.019,0.106),Vector2(0,0.106)]
	for j in profilo.size()-1:
		st.set_color(Color(0.72,0.59,0.29) if j==2 else (Color(0.63,0.11,0.035) if j>=6 else Color(0.045,0.26,0.13)))
		for i in 10:
			for k in [0,1,2,2,1,3]:
				var a: float = TAU*(i+k%2)/10
				var v: Vector2 = profilo[j+(1 if k>=2 else 0)]
				st.add_vertex(Vector3(cos(a)*v.x,v.y,sin(a)*v.x))
	st.generate_normals()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.24
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	st.set_material(mat)
	return st.commit()
