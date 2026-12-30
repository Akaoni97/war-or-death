extends Node3D
## BE-084/085 • Supercolpo. Residui locali senza corpo fisico o valore di gioco.
const LIMITE := 48
const VAPORI := 12
enum Tipo {FOGLIO, SCONTRINO, ROSSA, BLU, GHIACCIO, VAPORE}
var danni: Danni
var forme: Array[Mesh] = []
var residui: Array[Dictionary] = []
var nebbia: Array[Dictionary] = []
var stadi := {}
var perdite := {}
var caso := RandomNumberGenerator.new()

func prepara(d: Danni) -> void:
	danni = d
	for i in 6:
		var mat := StandardMaterial3D.new()
		mat.albedo_color = [Color("e4ddc4"),Color("c4d2cb"),Color("cb3627"),Color("237694"),Color("96d3ea"),Color.WHITE][i]
		var mesh: Mesh
		if i in [Tipo.ROSSA,Tipo.BLU]:
			var cilindro := CylinderMesh.new()
			cilindro.radial_segments = 10
			cilindro.rings = 1
			cilindro.height = 0.145
			cilindro.top_radius = 0.043
			cilindro.bottom_radius = 0.043
			mesh = cilindro
			mat.metallic = 0.46
			mat.roughness = 0.29
			var etichetta := Image.create(32,32,false,Image.FORMAT_RGBA8)
			etichetta.fill(mat.albedo_color)
			for y in 32:
				for x in 32:
					if y<2 or y>=15 or absf(y-8.0-2*sin(x*TAU/16))<1.6:
						etichetta.set_pixel(x,y,Color("d9deda"))
			etichetta.generate_mipmaps()
			mat.albedo_texture = ImageTexture.create_from_image(etichetta)
			mat.albedo_color = Color.WHITE
		elif i==Tipo.VAPORE:
			mesh = QuadMesh.new()
			var img := Image.create(64,64,false,Image.FORMAT_RGBA8)
			for y in 64:
				for x in 64:
					var v := Vector2(x-31.5,y-31.5)/32.0
					var a := pow(maxf(0,1.0-v.length()),1.7)
					img.set_pixel(x,y,Color(0.7,0.87,1,a*(0.78+0.15*sin(x*0.4+y*0.21))))
			mat.albedo_texture = ImageTexture.create_from_image(img)
			mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		else:
			var scatola := BoxMesh.new()
			scatola.size = [Vector3(0.17,0.003,0.115),Vector3(0.065,0.003,0.18),Vector3.ZERO,Vector3.ZERO,Vector3(0.046,0.024,0.075)][i]
			mesh = scatola
		mesh.material = mat
		forme.append(mesh)
	d.ceduto.connect(_ceduto)
	d.colpito.connect(_colpo)
	d.scoppiato.connect(_onda)
	d.intero.connect(pulisci)
	set_process(false)

func pulisci() -> void:
	for n in get_children():
		n.hide()
		n.queue_free()
	residui.clear()
	nebbia.clear()
	stadi.clear()
	perdite.clear()
	set_process(false)

func _crea(tipo: int, p: Vector3, v: Vector3, zona: Rect2) -> void:
	var nube := tipo==Tipo.VAPORE
	var elenco := nebbia if nube else residui
	var n: MeshInstance3D
	if elenco.size()>=(VAPORI if nube else LIMITE):
		var vecchio: Dictionary = elenco.pop_front()
		n = vecchio.n
	else:
		n = MeshInstance3D.new()
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(n)
	n.mesh = forme[tipo]
	n.transform = Transform3D(Basis.IDENTITY,p)
	n.transparency = 0
	n.show()
	elenco.append({n=n,tipo=tipo,v=v,tempo=0.0,rollio=0.0,ang=caso.randf_range(-PI,PI),zona=zona,fermo=false})
	set_process(true)

func _ceduto(nome: String, p: Vector3, giu: bool) -> void:
	if not Ambiente.attiva or not danni._udibile(p): return
	var c := Vector2i(floori(p.x),floori(p.z))
	var bibite := nome=="p_distributore_m" and c in [Vector2i(15,13),Vector2i(5,16)]
	var ufficio := nome=="p_scrivania_m" and c in [Vector2i(5,0),Vector2i(7,0)]
	var banco := nome=="p_banconeA_m" and c in [Vector2i(15,2),Vector2i(10,4)]
	if not (bibite or ufficio or banco): return
	var stadio := 2 if giu else 1
	if int(stadi.get(c,0))>=stadio: return
	stadi[c] = stadio
	var zona := Rect2(4.1,0.1,5.8,2.8) if ufficio else Rect2(4.1,0.1,15.8,17.8)
	if c==Vector2i(15,13): zona = Rect2(14.1,11.1,5.8,3.8)
	var dir := Vector3.RIGHT if c==Vector2i(5,16) else Vector3.BACK
	for i in (9 if giu else 4):
		var tipo := (Tipo.ROSSA if bibite else Tipo.SCONTRINO if banco else Tipo.FOGLIO)
		if bibite: tipo += i%2
		var via := dir.rotated(Vector3.UP,caso.randf_range(-1.22,1.22))
		var pos := Vector3(c.x+0.5,0.69,c.y+0.5)+via*0.32
		var v := via*caso.randf_range(0.65,1.65)+Vector3.UP*caso.randf_range(0.45,1.55)
		_crea(tipo,pos,v*(1.3 if giu else 1.0),zona)

func _colpo(cosa: String, p: Vector3) -> void:
	if cosa not in ["muro","metallo"] or absf(p.z-15)>0.18 or p.y<0.08 or p.y>1.3: return
	_perdita(p,false)

func _onda(p: Vector3) -> void:
	if absf(p.z-15)>1.35 or absf(p.y)>1.0 or p.x<14 or p.x>=20: return
	for x in [15.5,16.5,18.5]:
		if absf(p.x-x)<1.2: _perdita(Vector3(x,0.62,p.z),true)

func _perdita(p: Vector3, forte: bool) -> void:
	# Lascia libera la porta x=17 e le due estremita con i sacchi.
	if not Ambiente.attiva or floori(p.x) not in [15,16,18]: return
	var lato := 1 if p.z>=15 else -1
	var chiave := Vector2i(floori(p.x),lato)
	var livello := 2 if forte else 1
	if int(perdite.get(chiave,0))>=livello: return
	var origine := Vector3(clampf(p.x,chiave.x+0.17,chiave.x+0.83),p.y,15+lato*0.16)
	if not danni._udibile(origine): return
	perdite[chiave] = livello
	var zona := Rect2(15.1 if p.x<17 else 18.1,15.13 if lato>0 else 13.17,1.8 if p.x<17 else 0.8,1.70)
	for i in (12 if forte else 6):
		var v := Vector3(caso.randf_range(-0.88,0.88),caso.randf_range(0.2,1.5),lato*caso.randf_range(0.65,1.8))
		_crea(Tipo.GHIACCIO,origine,v,zona)
		if i%2==0: _crea(Tipo.VAPORE,origine,v*0.48,zona)

func _process(dt: float) -> void:
	visible = Ambiente.attiva
	for elenco in [nebbia,residui]:
		for f: Dictionary in elenco:
			var n: MeshInstance3D = f.n
			if not f.fermo:
				var resto := minf(dt,0.12)
				while resto>0.00001 and not f.fermo:
					var h := minf(resto,1.0/60)
					_passo(f,n,h)
					resto -= h
			n.visible = not (f.fermo and f.tipo==Tipo.VAPORE) and danni._udibile(n.position)

func _passo(f: Dictionary, n: MeshInstance3D, h: float) -> void:
	f.tempo += h
	var t: float = f.tempo
	var v: Vector3 = f.v
	var carta: bool = f.tipo<=Tipo.SCONTRINO
	var lattina: bool = f.tipo in [Tipo.ROSSA,Tipo.BLU]
	var nube: bool = f.tipo==Tipo.VAPORE
	var fase: float = f.ang+t*7
	var quota := 0.043 if lattina else 0.004 if carta else 0.013
	if nube:
		n.scale = Vector3.ONE*(0.23+0.79*t)
		n.transparency = 1.0-clampf(sin(t*PI/1.65)*0.68,0,1)
		v.y = maxf(-0.49,v.y-1.6*h)
		if t>=1.65: f.fermo = true
	elif carta:
		v.y = maxf(-0.86,v.y-h*4.5)
		v.x += sin(fase)*h*2.7
		v *= exp(-0.94*h)
		n.rotation = Vector3(sin(fase)*0.61,f.ang+t*2,cos(fase)*0.58)
	else:
		v.y -= 9.81*h
		if lattina:
			n.rotation = Vector3(0,f.ang,PI/2)
			f.rollio += h*clampf(v.z/quota,-24.0,24.0)
			n.rotate_object_local(Vector3.UP,f.rollio)
		else: n.rotation = Vector3(fase,f.ang,fase*1.65)
	var p := n.position+v*h
	var zona: Rect2 = f.zona
	if p.x<zona.position.x or p.x>zona.end.x: v.x *= -0.35
	if p.z<zona.position.y or p.z>zona.end.y: v.z *= -0.35
	p.x = clampf(p.x,zona.position.x,zona.end.x)
	p.z = clampf(p.z,zona.position.y,zona.end.y)
	if p.y<=quota:
		p.y = quota
		if nube: v.y = 0
		elif not carta and absf(v.y)>0.85:
			v *= Vector3(0.73,-0.36,0.73)
		else:
			v.y = 0
			v *= exp(-h*(2.45 if lattina else 8.0))
			if carta or v.length()<0.055:
				f.fermo = true
				n.rotation = Vector3(0,f.ang,PI/2 if lattina else 0.0)
	n.position = p
	f.v = v
