extends "res://effetti/merce.gd"
## BE-080/081. Solo Negozietto. I sacchi, le chiavi e l'allarme non sono bersagli.
const PIANO := MappaCampagna.G
const MATERIALI := preload("res://effetti/merce_be080.gdshader")
const MAX_PEZZI := 36
var banchi: Array[Dictionary] = []
var strisce: Array[Dictionary] = []
var insegna: MeshInstance3D
var luce: Material
var spento := false
var lotti: Array[MultiMesh] = []
var pezzi: Array[Dictionary] = []

func prepara(m: Mappa, d: Danni) -> void:
	if not m is MappaNegozietto: return
	super(m,d)
	for n in m.get_children():
		if not n is MeshInstance3D or n.mesh == null: continue
		var modello: String = n.mesh.resource_path.get_file().get_basename()
		if modello == "p_distributore_m": frigo.append({n=n,p=n.position})
		if modello in ["p_scaffale_m","p_scaffale_corto_m","p_frutta_m","p_banconeA_m"]:
			if modello == "p_banconeA_m" and Vector2i(n.position.x,n.position.z) != Vector2i(12,9): continue
			banchi.append({n=n,p=n.position,b=n.basis,nome=modello,box=n.transform*n.mesh.get_aabb()})
		if n.mesh is TextMesh and n.mesh.text=="ALIMENTARI":
			insegna=n
			luce=n.material_override
		if n.mesh is BoxMesh and n.mesh.size.is_equal_approx(Vector3(0.25,0.02,0.62)) and absf(n.position.z-11.34)<0.02:
			strisce.append({n=n,base=n.transform})
	var mela := SphereMesh.new()
	mela.radius=0.072
	mela.height=0.134
	mela.radial_segments=10
	mela.rings=5
	var moneta := CylinderMesh.new()
	moneta.top_radius=0.042
	moneta.bottom_radius=0.042
	moneta.height=0.009
	moneta.radial_segments=12
	var carta := PlaneMesh.new()
	carta.size=Vector2(0.088,0.20)
	for forma in [mela,moneta,carta]:
		var mat := ShaderMaterial.new()
		mat.shader=MATERIALI
		mat.set_shader_parameter("tipo",lotti.size())
		mat.set_shader_parameter("nebbia",m.fog_tex)
		mat.set_shader_parameter("dimensione",Vector2(m.dimensione))
		var lotto := _lotto(forma,MAX_PEZZI,mat)
		lotto.instance_count=0
		lotto.use_colors=true
		lotto.instance_count=MAX_PEZZI
		lotto.visible_instance_count=0
		lotti.append(lotto)
	d.traccia.connect(_traccia)
	ripristina()

func ripristina() -> void:
	super()
	for b in banchi:
		b.usati=0
		b.fine=false
	for s in strisce:
		s.n.transform=s.base
		s.t=-1.0
	if is_instance_valid(insegna): insegna.material_override=luce
	spento=false
	pezzi.clear()
	for l in lotti: l.visible_instance_count=0

func _macchia(p: Vector3, acqua: bool) -> void:
	var posto := numero%MAX_MACCHIE
	super(p,acqua)
	pozze[posto].p.y += PIANO

func _perdita(f: Dictionary, p: Vector3, forte: bool) -> void:
	if f.n.mesh.resource_path.ends_with("p_frigo_m.res"):
		super(f,p,forte)
		return
	if f.stadio>=2: return
	f.stadio=2 if forte else f.stadio+1
	f.t=0.0
	f.via=f.n.basis.z.normalized()
	f.buco=f.p+Vector3.UP*0.52+f.via*0.32
	_macchia(f.buco+f.via*0.25,true)
	_cocci(f.buco,3)
	set_process(true)

func _traccia(da: Vector3,a: Vector3) -> void:
	if not Ambiente.attiva or spento or not is_instance_valid(insegna): return
	var box := insegna.transform*insegna.mesh.get_aabb()
	if box.grow(0.035).intersects_segment(da,a)!=null and danni._udibile(insegna.position):
		_spegni(insegna.position.x)

func _spegni(x: float) -> void:
	if not spento and is_instance_valid(insegna):
		var mat := StandardMaterial3D.new()
		mat.albedo_color=Color(0.19,0.135,0.09)
		insegna.material_override=mat
		spento=true
		_cocci(insegna.position,4)
	for s in strisce:
		var dx := absf(s.base.origin.x-x)
		if dx<0.92 and s.t<0.0:
			s.t=0.0
			s.peso=1.0-dx
			set_process(true)

func _scoppio(p: Vector3) -> void:
	if not Ambiente.attiva or not danni._udibile(p): return
	super(p)
	for b in banchi:
		if _raggiunto(b,p,2.38): _rilascia(b,5,p)
	if is_instance_valid(insegna) and p.z>=11.0 and absf(p.x-8.0)<2.4 and p.z<12.85 and danni._udibile(insegna.position):
		if danni.ostacolo(p+Vector3.UP*0.35,insegna.position+Vector3.BACK*0.16).is_empty():
			_spegni(p.x)

func _colpito(cosa: String,p: Vector3) -> void:
	if cosa=="terra" or not Ambiente.attiva or not danni._udibile(p): return
	super(cosa,p)
	for b in banchi:
		if b.n.visible and b.box.grow(0.016).has_point(p):
			_rilascia(b,2,p)
			break

func _ceduto(nome: String,p: Vector3,giu: bool) -> void:
	for b in banchi:
		if b.nome!=nome or b.p.distance_squared_to(p)>0.05: continue
		if Ambiente.attiva and danni._udibile(p): _rilascia(b,8 if giu else 3,p)
		b.fine=giu
		break

func _rilascia(b: Dictionary,n: int,p: Vector3) -> void:
	if b.fine: return
	var scaffale: bool = b.nome.begins_with("p_scaffale")
	var frutta: bool = b.nome=="p_frutta_m"
	var limite := 5 if scaffale else (16 if frutta else 14)
	var lato := 1.0 if (p-b.p).dot(b.b.z)>=0.0 else -1.0
	for i in mini(n,limite-b.usati):
		var k: int=b.usati
		var fase := 2.39996*k+0.23
		if scaffale:
			if voli.size()>=MAX_VOLI: break
			var x := sin(fase)*(0.32 if b.nome=="p_scaffale_corto_m" else 0.77)
			var da: Vector3=b.p+b.b*Vector3(x,1.32-0.31*(k%3),0.34*lato)
			var fine: Vector3=da+b.b*Vector3(0.22*cos(fase),0,lato*(0.43+0.12*(k%3)))
			fine.y=PIANO+0.045
			var hit := danni.ostacolo(da,fine)
			if not hit.is_empty() and hit.nodo!=b.n:
				b.usati+=1
				continue
			voli.append({da=da,fine=fine,t=-0.047*i,angolo=fase,durata=0.43+0.055*(k%3)})
		else:
			if pezzi.size()>=MAX_PEZZI: break
			var tipo := 0 if frutta else (2 if k%3==0 else 1)
			var via := Vector3(cos(fase),0,sin(fase))
			if not frutta: via=Vector3(-1 if k%2==0 else 1,0,sin(fase)*0.45).normalized()
			var origine: Vector3=b.p+Vector3.UP*(0.65 if frutta else 0.91)+via*(0.24 if frutta else 0.32)
			var velocita := via*(1.12+0.26*(k%4))+Vector3.UP*(0.68+0.23*(k%3))
			pezzi.append({tipo=tipo,p=origine,v=velocita,t=-i*0.036,fase=fase,ang=0.0,fermo=false,fonte=b.n})
		b.usati+=1
	set_process(true)

func _passo(z: Dictionary,dt: float) -> void:
	z.t+=dt
	if z.t<0.0 or z.fermo: return
	var carta: bool=z.tipo==2
	var base := PIANO+[0.073,0.008,0.006][z.tipo] as float
	var prima: Vector3=z.p
	z.v.y=maxf(z.v.y-9.81*dt,-0.94 if carta else -8.0)
	if carta: z.v.z=0.55*sin(10.0*z.t+z.fase)
	z.p+=z.v*dt
	if z.p.y<=base:
		z.p.y=base
		z.v.y=-z.v.y*([0.38,0.48,0.0][z.tipo] as float)
		if z.v.y<0.27: z.v.y=0.0
		z.v*=exp(-dt*(4.4 if z.tipo==0 else 10.0))
		if carta or z.v.length()<0.08: z.fermo=true
	if not MappaNegozietto.NEGOZIO.has_point(Vector2i(floori(z.p.x),floori(z.p.z))):
		z.p=prima
		z.v.x=0.0
		z.v.z=0.0
	for b in banchi:
		if b.n!=z.fonte and b.n.visible and b.box.has_point(z.p):
			z.p=prima
			z.v.x=0.0
			z.v.z=0.0
			break
	if z.t>2.6:
		z.p.y=base
		z.fermo=true
	z.ang+=prima.distance_to(z.p)*13.7

func _process(dt: float) -> void:
	super(dt)
	var attivo := is_processing()
	for s in strisce:
		if s.t<0.0 or s.t>=1.55: continue
		s.t+=dt
		var a: float=s.peso*(1.06*(1.0-exp(-5*s.t))+sin(15*s.t)*exp(-3*s.t))
		var perno: Vector3=s.base*Vector3(0,0,-0.31)
		var rot: Basis = Basis(Vector3.RIGHT,a)*s.base.basis
		s.n.transform=Transform3D(rot,perno+rot*Vector3(0,0,0.31))
		attivo=true
	var conteggio := [0,0,0]
	for z in pezzi:
		if not z.fermo:
			var passi := clampi(ceili(dt*60),1,8)
			for i in passi: _passo(z,minf(dt,0.13)/passi)
			attivo=true
		if z.t<0.0: continue
		var lotto := lotti[z.tipo]
		var j: int=conteggio[z.tipo]
		var g := Basis(Vector3.UP,z.fase)
		if z.tipo==0: g*=Basis(Vector3.RIGHT,z.ang)
		elif not z.fermo: g*=Basis(Vector3.RIGHT,sin(11*z.t+z.fase)*(0.62 if z.tipo==2 else 1.55))
		var c: Color=[Color("aa3221"),Color("e58b1f"),Color("94a348")][j%3] if z.tipo==0 else (Color("dbab55") if z.tipo==1 else Color("f6ead3"))
		lotto.set_instance_color(j,c)
		lotto.set_instance_transform(j,Transform3D(g,z.p))
		conteggio[z.tipo]+=1
	for i in lotti.size(): lotti[i].visible_instance_count=conteggio[i]
	set_process(attivo)
