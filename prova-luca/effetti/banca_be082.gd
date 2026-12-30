extends Node3D
## BE-082/083. Solo scenografia. Coordinate locali di MappaBanca.
const H := MappaBanca.H1
const MAX_PEZZI := 64
const MAX_CASSETTI := 8
const TINTE := [Color("c4b598"), Color("835036"), Color("c29a52"), Color("81a981"), Color("becaa3"), Color("24282c"), Color("89949d")]
var danni: Danni
var pezzi: Array[Dictionary] = []
var cassetti := {}
var stadi := {}
var segni: Array[Node3D] = []
var forme: Array[BoxMesh] = []
var rng := RandomNumberGenerator.new()
var svegli := 0

func prepara(d: Danni) -> void:
	danni = d
	for tinta: Color in TINTE:
		var mat := StandardMaterial3D.new()
		mat.albedo_color = tinta
		if forme.size() in [3,4]:
			var img := Image.create(64,32,false,Image.FORMAT_RGBA8)
			img.fill(Color.WHITE)
			for y in 32:
				for x in 64:
					if x in [3,60] or y in [3,28] or Vector2(x-32,y-16).length()<8 or (x>=48 and x<=50):
						img.set_pixel(x,y,Color(0.39,0.55,0.48))
			img.generate_mipmaps()
			mat.albedo_texture = ImageTexture.create_from_image(img)
		if forme.size() in [2,5,6]:
			mat.metallic = 0.62
			mat.roughness = 0.36
		var mesh := BoxMesh.new()
		mesh.material = mat
		forme.append(mesh)
	d.traccia.connect(_passaggio)
	d.colpito.connect(_colpo)
	d.scoppiato.connect(_onda)
	d.intero.connect(pulisci)
	set_process(false)

func pulisci() -> void:
	for n in get_children(): n.queue_free(); n.hide()
	pezzi.clear()
	cassetti.clear()
	stadi.clear()
	segni.clear()
	svegli = 0
	set_process(false)

func _blocco(padre: Node3D, p: Vector3, scala: Vector3, tipo: int) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = forme[tipo]
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.position = p
	n.scale = scala
	padre.add_child(n)
	return n

# Le grate fanno parte della geometria unita, senza collider separati.
func _passaggio(a: Vector3, b: Vector3) -> void:
	if not Ambiente.attiva or absf(a.z-b.z)<0.001: return
	var t := (8.52-a.z)/(b.z-a.z)
	if t<0 or t>1: return
	var p := a.lerp(b,t)
	if p.y<H or p.y>H+1.04 or p.x<9 or p.x>=14: return
	if p.y>H+0.545 and p.y<H+0.965 and absf(fposmod(p.x,1.0)-0.5)<0.10 and floori(p.x)!=12: return
	var fronte := 1.0 if a.z>8.52 else -1.0
	_sportello(p,fronte,false)

func _colpo(tipo: String, p: Vector3) -> void:
	if not Ambiente.attiva or tipo=="terra" or p.y<H or p.y>H+1.05: return
	if p.z>=9.0 and p.z<=9.43 and p.x>=16 and p.x<22:
		_apri(p,false,false)
	elif p.x>=21.64 and p.x<=22.05 and floori(p.z) in [9,10,12,13]:
		_apri(p,true,false)

func _onda(p: Vector3) -> void:
	if not Ambiente.attiva or absf(p.y-H)>1.1: return
	if p.z>=7 and p.z<=10:
		for c in MappaBanca.BANCO:
			var q := Vector3(c.x+0.5,H+0.49,c.y+0.52)
			if q.distance_to(p)<1.72: _sportello(q,signf(p.z-q.z) if p.z!=q.z else 1.0,true)
	if p.x<16 or p.x>=22 or p.z<9.15 or p.z>=14: return
	for i in [-1,0,1]:
		var q := p+Vector3(i*0.36,H+0.51-p.y+i*0.13,0)
		if p.z<10.75 and q.x>=16 and q.x<22: _apri(q,false,true)
		q = p+Vector3(0,H+0.51-p.y-i*0.13,i*0.36)
		if p.x>20.42 and floori(q.z) in [9,10,12,13]: _apri(q,true,true)

func _sportello(p: Vector3, lato: float, forte: bool) -> void:
	var x := floori(p.x)
	if not danni._udibile(p): return
	var prima := int(stadi.get(x,0))
	if prima>=3: return
	stadi[x] = 3 if forte else prima+1
	var dir := Vector3.BACK*lato
	if lato>0 and p.y<=H+0.55:
		var ferita := Node3D.new()
		add_child(ferita)
		ferita.position = Vector3(clampf(p.x,x+0.18,x+0.82),clampf(p.y,H+0.17,H+0.37),8.799)
		segni.append(ferita)
		var r := 0.145 if forte else 0.062
		_blocco(ferita,Vector3.ZERO,Vector3(r,r*0.68,0.010),5).rotation.z = -0.23
		for i in 4:
			var a := i*1.57+0.36+0.19*i
			var punta := Vector3(cos(a),sin(a),0)*r*0.53
			_blocco(ferita,punta,Vector3(r*0.86,0.009,0.006),5).rotation.z = a
			if i%2==0:
				_blocco(ferita,punta+Vector3.BACK*0.008,Vector3(r*0.54,0.014,0.014),0).rotation.z = a+0.34
	var origine := Vector3(p.x,maxf(H+0.15,p.y),8.5)+dir*0.36
	for i in (10 if forte else 4):
		_lancia(origine,dir,i%3,forte,false)
	if prima<2 and stadi[x]>=2:
		for i in 7: _lancia(Vector3(x+0.5,H+0.63,8.5)+dir*0.37,dir,3+i%2,forte,false)

func _apri(p: Vector3, est: bool, forte: bool) -> void:
	var asse := p.z if est else p.x
	var u := (floorf(asse)+(floorf(fposmod(asse,1.0)*5)+0.5)/5.0)
	var y := H+0.18+0.13*clampi(roundi((p.y-H-0.18)/0.13),0,5)
	var base := Vector3(21.805,y,u) if est else Vector3(u,y,9.245)
	if not danni._udibile(base) or cassetti.has(base) or cassetti.size()>=MAX_CASSETTI: return
	var n := Node3D.new()
	add_child(n)
	n.position = base
	n.rotation.y = -PI/2 if est else 0.0
	_blocco(n,Vector3.ZERO,Vector3(0.19,0.12,0.009),5)
	var slitta := Node3D.new()
	n.add_child(slitta)
	_blocco(slitta,Vector3(0,0,-0.10),Vector3(0.16,0.08,0.20),5)
	_blocco(slitta,Vector3.ZERO,Vector3(0.177,0.104,0.018),6)
	_blocco(slitta,Vector3(0,0,0.016),Vector3(0.065,0.018,0.021),2)
	cassetti[base] = {n=n,s=slitta,t=0.0,lungo=0.19 if forte else 0.115}
	var dir := n.basis.z
	for i in (9 if forte else 5):
		_lancia(base+dir*0.24,dir,2 if i%4==0 else 3+i%2,forte,true)
	set_process(true)

func _lancia(p: Vector3, dir: Vector3, tipo: int, forte: bool, caveau: bool) -> void:
	var carta := tipo in [3,4]
	var dim := Vector3(0.145,0.003,0.074) if carta else Vector3(rng.randf_range(0.03,0.09),0.022,0.032)
	var n: MeshInstance3D
	if pezzi.size()>=MAX_PEZZI:
		var vecchio: Dictionary = pezzi.pop_front()
		n = vecchio.n
		n.mesh = forme[tipo]
		n.scale = dim
		n.position = p
	else: n = _blocco(self,p,dim,tipo)
	n.show()
	var v := dir*rng.randf_range(0.65,1.35)+Vector3(rng.randf_range(-0.49,0.49),rng.randf_range(0.8,1.8),rng.randf_range(-0.49,0.49))
	pezzi.append({n=n,v=v*(1.55 if forte else 1.0),carta=carta,t=0.0,r=rng.randf_range(-PI,PI),fine=false,caveau=caveau})
	set_process(true)

func _process(dt: float) -> void:
	visible = Ambiente.attiva
	svegli = 0
	for segno in segni: segno.visible = danni._udibile(segno.position)
	for c: Dictionary in cassetti.values():
		c.n.visible = danni._udibile(c.n.position)
		if c.t>=1.0: continue
		c.t = minf(c.t+dt*3.4,1.0)
		var t: float = c.t
		c.s.position.z = c.lungo*(1.0-pow(1.0-t,3)+0.14*sin(PI*2*t)*(1-t))
		c.s.rotation.x = 0.14*t
		svegli += 1
	for f in pezzi:
		var n: MeshInstance3D = f.n
		if not f.fine:
			var resto := minf(dt,0.1)
			while resto>0.00001 and not f.fine:
				var h := minf(resto,1.0/60)
				_passo(f,n,h)
				resto -= h
			svegli += 1
		n.visible = danni._udibile(n.position)

func _passo(f: Dictionary, n: MeshInstance3D, h: float) -> void:
	f.t += h
	var v: Vector3 = f.v
	var fase: float = f.r+f.t*8
	if f.carta:
		v.y = maxf(-0.89,v.y-4.1*h)
		v.x += sin(fase)*h*2.7
		v *= exp(-0.85*h)
		n.rotation = Vector3(sin(fase)*0.64,f.r+f.t*2,cos(fase)*0.47)
	else:
		v.y -= 9.81*h
		n.rotation = Vector3(fase,f.r,fase*1.6)
	var p := n.position+v*h
	if f.caveau:
		p.x = clampf(p.x,16.1,21.69)
		p.z = clampf(p.z,9.36,13.85)
	else:
		p.z = clampf(p.z,6.35,10.95)
	var sol := H+(0.005 if f.carta else 0.014)
	if p.y<=sol:
		p.y = sol
		if f.carta or absf(v.y)<1.2:
			n.rotation = Vector3(0,f.r,0)
			f.fine = true
		else:
			v *= Vector3(0.62,-0.32,0.62)
	n.position = p
	f.v = v
