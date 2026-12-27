extends RefCounted
## Sostituzione locale dei soli pannelli pieni standard. Le feritoie e le mappe
## con geometrie proprie mantengono le fratture superficiali.
const MAX_PANNELLI := 24
const X := 32
const Y := 28
var catalogo := {}
var danni := {}
var attivi := {}
var attesa := {}
var tolti := {}           # tratti aperti da un varco: qui non si disegna piu niente
var in_coda := false
var padre: Node3D
var intonaco: Material
var anima: Material
var lavoro := -1          # il muro che si sta rifacendo su un altro filo
var in_corso := {}

func prepara(mappa: Node3D, radice: Node3D, parete: Material, interno: Material) -> void:
	padre = radice
	intonaco = parete
	anima = interno
	if parete == null: return
	for oggetto in mappa.get_children():
		if not oggetto is MultiMeshInstance3D or oggetto.material_override != parete: continue
		var mm: MultiMesh = oggetto.multimesh
		if mm == null or not mm.mesh is BoxMesh or mm.mesh.size != Vector3.ONE: continue
		if not oggetto.transform.is_equal_approx(Transform3D.IDENTITY): continue
		var originali: Array = oggetto.get_meta("pannelli_pieni", [])
		if originali.size() != mm.instance_count: continue
		var luogo := _ingombro(originali)
		for i in mm.instance_count:
			var t: Transform3D = originali[i]
			var g := t.basis.get_scale()
			if not t.basis.is_equal_approx(Basis.from_scale(g)): continue
			if not (g.is_equal_approx(Vector3(1.12,0.92,0.12)) or g.is_equal_approx(Vector3(0.12,0.92,1.12))): continue
			catalogo[chiave(t.origin)] = {mm=mm, indice=i, base=t, verticale=g.z > g.x, luogo=luogo}

static func _ingombro(pannelli: Array) -> AABB:
	var b := AABB()
	for i in pannelli.size():
		var uno: AABB = pannelli[i] * AABB(Vector3.ONE * -0.5, Vector3.ONE)
		b = uno if i == 0 else b.merge(uno)
	return b

static func chiave(p: Vector3) -> Vector3i:
	return Vector3i((p * 1000).round())

func pulisci() -> void:
	ferma()
	for k in attivi:
		var s: Dictionary = catalogo[k]
		s.mm.set_instance_transform(s.indice, s.base)
		attivi[k].queue_free()
	danni.clear()
	attivi.clear()
	attesa.clear()
	tolti.clear()

## Il tratto non c'e piu (un varco): il pezzo scheggiato sparisce, fino a partita nuova.
func togli(centro: Vector3) -> void:
	var k := chiave(centro)
	if tolti.has(k): return
	tolti[k] = true
	if catalogo.has(k):
		_fianco(k,-1)
		_fianco(k,1)
	attesa.erase(k)
	if attivi.has(k): attivi[k].visible = false

## Da che parte del varco (+1, -1 lungo `asse`) il muro accanto finisce rotto: li VarchiVista non mette il suo bordo.
func fianchi(v: AABB, asse: Vector3) -> Array:
	var out := []
	for k in tolti:
		if not catalogo.has(k) or not v.has_point(catalogo[k].base.origin): continue
		for lato: float in [-1.0, 1.0]:
			var q := chiave(catalogo[k].base.origin + asse * lato)
			if tolti.has(q) or attivi.has(q) and int(danni[q].get("taglio", 0)) != 0: out.append(lato)   # due varchi in fila: in mezzo non resta un pilastrino
	return out

func colpo(r: Dictionary, scoppio: bool) -> bool:
	if not r.has("limiti") or absf(r.normale.y) > 0.1: return false
	var b: AABB = r.limiti
	var k := chiave(b.get_center())
	if not catalogo.has(k) or tolti.has(k): return false
	var s: Dictionary = catalogo[k]
	var verticale: bool = s.verticale
	if not b.size.is_equal_approx(Vector3(0.12,0.92,1) if verticale else Vector3(1,0.92,0.12)): return false
	var asse := Vector3.RIGHT if verticale else Vector3.BACK
	var lato := asse.dot(r.normale)
	if absf(lato) < 0.99: return false
	if not danni.has(k): danni[k] = {centri=[], energia=0}
	var q: Dictionary = danni[k]
	var p: Vector3 = r.pos - b.get_center()
	var centro := Vector2(-p.z if verticale else p.x, p.y)
	var z := {}
	var vicino := INF
	for c in q.centri:
		if c.lato != lato: continue
		var d := centro.distance_to(c.p)
		if d < vicino:
			vicino = d
			z = c
	if vicino > 0.23 and q.centri.size() < 5:
		z = {p=centro,lato=lato,forza=0,nero=false}
		q.centri.append(z)
	if z.is_empty() or vicino > 0.23 and z.forza > 0: return false
	var prima: int = z.forza
	z.forza = mini(8, prima + (4 if scoppio else 1))
	var aggiungi_fumo: bool = scoppio and not z.nero
	z.nero = z.nero or scoppio
	q.energia += z.forza - prima
	if q.energia < 3: return false
	if not attivi.has(k):
		if attivi.size() >= MAX_PANNELLI: return false
		var n := MeshInstance3D.new()
		n.transform = Transform3D(Basis(Vector3.UP, PI/2 if verticale else 0.0), s.base.origin)
		# Il motore da a ogni oggetto al massimo 8 luci. Con l'ingombro di tutti i muri
		# il pezzo rotto riceve le stesse luci dei vicini, se no diventa piu chiaro.
		n.custom_aabb = n.transform.affine_inverse() * s.luogo
		padre.add_child(n)
		attivi[k] = n
		r.prima_rottura = true
	if prima != z.forza or aggiungi_fumo:
		if not in_coda:
			in_coda = true
			pubblica.call_deferred()
		attesa[k] = true
	return true

# Un solo pannello per volta, anche se una granata raggiunge un angolo. I conti li fa
# un altro filo: qui costerebbero un fotogramma a ogni colpo.
func pubblica() -> void:
	in_coda = false
	if not is_instance_valid(padre): return
	if lavoro >= 0:
		if WorkerThreadPool.is_task_completed(lavoro):
			WorkerThreadPool.wait_for_task_completion(lavoro)
			lavoro = -1
			var k: Vector3i = in_corso.k
			var s: Dictionary = catalogo[k]
			attivi[k].mesh = _monta(in_corso.pezzi)
			# Scala minima al centro della muratura, niente trasformazioni singolari.
			s.mm.set_instance_transform(s.indice, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), s.base.origin))
			in_corso = {}
	if lavoro < 0 and not attesa.is_empty():
		var k: Vector3i = attesa.keys()[0]
		attesa.erase(k)
		var q := {k=k,taglio=int(danni[k].get("taglio",0)), centri=danni[k].centri.duplicate(true), pezzi=[]}
		in_corso = q
		lavoro = WorkerThreadPool.add_task(func() -> void: q.pezzi = _calcola(q.centri, q.k, q.taglio), true)
	if lavoro >= 0 and padre.is_inside_tree():
		in_coda = true
		var giro := padre.get_tree().process_frame
		if not giro.is_connected(pubblica): giro.connect(pubblica,CONNECT_ONE_SHOT)

## Partita nuova o uscita: si aspetta il filo e si butta quello che stava facendo.
func ferma() -> void:
	if lavoro >= 0: WorkerThreadPool.wait_for_task_completion(lavoro)
	lavoro = -1
	in_corso = {}

func costruisci(centri: Array, k: Vector3i) -> ArrayMesh:
	return _monta(_calcola(centri, k))

func _monta(pezzi: Array) -> ArrayMesh:
	var m := ArrayMesh.new()
	for p in pezzi:
		if p[0].is_empty() or p[0][Mesh.ARRAY_VERTEX] == null or p[0][Mesh.ARRAY_VERTEX].is_empty(): continue
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, p[0])
		m.surface_set_material(m.get_surface_count() - 1, p[1])
	return m

static func _tri(t: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, verso: Vector3, tinta: Color) -> void:
	var normale := (c-a).cross(b-a).normalized()
	var gira := normale.dot(verso) < 0.0
	t.set_normal(-normale if gira else normale)
	t.set_color(tinta)
	t.add_vertex(a)
	t.add_vertex(c if gira else b)
	t.add_vertex(b if gira else c)

static func _quad(t: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, verso: Vector3, colore: Color) -> void:
	_tri(t,a,b,c,verso,colore)
	_tri(t,c,d,a,verso,colore)

# BE-028. Il taglio esiste solo quando il gioco ha già rimosso la sezione.
func _fianco(k:Vector3i,segno:int) -> void:
	var asse:=Vector3i(0,0,-1000) if catalogo[k].verticale else Vector3i(1000,0,0)
	var vicino:=k-asse*segno
	if not catalogo.has(vicino) or tolti.has(vicino): return
	var s:Dictionary=catalogo[vicino]
	if s.verticale!=catalogo[k].verticale: return
	if not attivi.has(vicino):
		if attivi.size()>=MAX_PANNELLI: return
		var n:=MeshInstance3D.new()
		n.transform=Transform3D(Basis(Vector3.UP,PI/2 if s.verticale else 0.0),s.base.origin)
		n.custom_aabb=n.transform.affine_inverse()*s.luogo
		padre.add_child(n)
		attivi[vicino]=n
	if not danni.has(vicino): danni[vicino]={centri=[],energia=0}
	var q:Dictionary=danni[vicino]
	q.taglio=int(q.get("taglio",0)) | (1 if segno<0 else 2)
	attesa[vicino]=true
	if not in_coda:
		in_coda=true
		pubblica.call_deferred()

# BE-029. Laterizi chiusi sui fianchi, incastrati nel letto di malta.
static func _cotto(t:SurfaceTool,k:Vector3i,lato:float,centri:Array,bordo:PackedFloat32Array,taglio:int) -> void:
	var r:=RandomNumberGenerator.new()
	for fila in 11:
		for col in 7:
			var x:=-0.48+0.188*col-0.095*(fila%2)
			var y:=-0.414+0.080*fila
			if absf(x)>0.464: continue
			var sx0:=maxf(x-0.090,-0.422 if taglio&1 else -0.55)
			var sx1:=minf(x+0.090,0.422 if taglio&2 else 0.55)
			if sx1-sx0<0.035: continue
			var semi:=(sx1-sx0)*0.5
			x=(sx0+sx1)*0.5
			var vicino:=false
			var fuliggine:=0.0
			for c in centri:
				if c.lato!=lato: continue
				var d:=Vector2(x,y).distance_to(c.p)
				var raggio:=0.068+0.039*float(c.forza)
				if d<raggio*1.22+0.105: vicino=true
				if c.nero: fuliggine=maxf(fuliggine,1.0-smoothstep(0.0,raggio,d))
			if not vicino: continue
			var libero:=true
			for i in X+1:
				if absf(1.12*i/X-0.56-x)<semi+0.036 and y+0.045>0.46-bordo[i]: libero=false
			if not libero: continue
			r.seed=hash([k,fila,col])
			var z:=r.randf_range(0.037,0.043)
			var tono:=Color(0.93,0.88,0.82,0).darkened(0.43*fuliggine+r.randf_range(0.0,0.13))
			var centro:=Vector3(x,y,z*lato)
			var anello:=PackedVector3Array()
			for sx:float in [-1.0,1.0]:
				for sy:float in [-sx,sx]:
					var angolo:=Vector3(sx*semi,sy*0.036,0)
					var morso:=r.randf_range(0.002,0.012)
					var a:=angolo-Vector3(sx*morso,0,0)
					var b:=angolo-Vector3(0,sy*morso*0.77,0)
					anello.append(a if sx*sy<0 else b)
					anello.append(b if sx*sy<0 else a)
			t.set_uv(Vector2(3,r.randf()))
			for i in 8:
				var a:=anello[i]
				var b:=anello[(i+1)%8]
				var u:=centro+a*Vector3(0.966,0.91,1)
				var v:=centro+b*Vector3(0.966,0.91,1)
				var e:=centro+a-Vector3.BACK*lato*0.004
				var f:=centro+b-Vector3.BACK*lato*0.004
				var fondo:=Vector3.BACK*lato*(z-0.006)
				_tri(t,centro,u,v,Vector3.BACK*lato,tono)
				_quad(t,u,v,f,e,Vector3.BACK*lato,tono.lightened(0.06))
				_quad(t,e,f,f-fondo,e-fondo,a+b,tono.darkened(0.32))
	t.set_uv(Vector2.ZERO)

static func _costa(t:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,d:Vector3,n:Vector3,seme:float) -> void:
	# Gradino esterno chiaro, nucleo di laterizio e costa spezzata.
	var u:=a
	var v:=b
	for h in 4:
		var s:float=[0.16,0.49,0.84,1.0][h]
		var rilievo:float=[0.006,0.013,0.006,0.0][h]
		var w:=a.lerp(d,s)+n*rilievo
		var z:=b.lerp(c,s)+n*rilievo
		t.set_uv(Vector2(4.0 if h in [1,2] else 1.0,seme))
		_quad(t,u,v,z,w,n,Color(0.78,0.71,0.61,0) if h in [1,2] else Color(0.41,0.36,0.29,0))
		u=w
		v=z
	t.set_uv(Vector2.ZERO)

func _calcola(centri: Array, k: Vector3i, taglio:=0) -> Array:
	var pelle := SurfaceTool.new()
	var scavo := SurfaceTool.new()
	pelle.begin(Mesh.PRIMITIVE_TRIANGLES)
	scavo.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(k)
	var bordo := PackedFloat32Array()
	for i in X+1:
		var x := 1.12 * i / X - 0.56
		var morso := 0.0
		for c in centri:
			var raggio := 0.10 + 0.046 * float(c.forza)
			var d := Vector2(x,0.46).distance_to(c.p)
			morso = maxf(morso, (raggio * 1.22 - d) * 0.58)
		# Il bordo cede in blocchi irregolari, senza aprire un varco tattico.
		var crollo := 0.0
		for c in centri:
			if not c.get("nero",false): continue
			var energia := clampf(float(c.forza)/8.0,0.0,1.0)
			var dx := absf(x-c.p.x)
			var altezza := smoothstep(-0.41,0.09,c.p.y)
			var profilo := 1.0-smoothstep(0.055,0.24+0.18*energia,dx)
			var strappo := 0.72+0.28*rng_blocco(k,i >> 1,4)
			crollo = maxf(crollo,profilo*strappo*altezza*(0.15+0.26*energia))
		bordo.append(maxf(crollo,clampf(morso * rng.randf_range(0.58,1.28),0.0,0.22)))
	for i: int in [0,X]:
		var passo := 1 if i == 0 else -1
		if bordo[i] > 0.02: bordo[i] = maxf(bordo[i],bordo[i+passo]*0.94)
	var cima := 0.0
	for valore in bordo: cima = maxf(cima,valore)
	var facce := []
	for lato: float in [-1.0, 1.0]:
		var punti := PackedVector3Array()
		var bruciato := PackedFloat32Array()
		for j in Y+1:
			for i in X+1:
				var p := Vector2(1.12 * i / X - 0.56, 0.92 * j / Y - 0.46)
				p.y -= bordo[i] * (smoothstep(-0.46,0.46,p.y) if cima>0.27 else smoothstep(0.0,0.46,p.y))
				if i>0 and i<X and j>0 and j<Y and (taglio==0 or mini(i,X-i)>6):
					p.x += rng.randf_range(-0.009,0.009)
					p.y += rng.randf_range(-0.006,0.006) * maxf(0.0,1.0-bordo[i]*3.0)
				var strappo:=0.0
				if taglio!=0:
					var lato_x:=1 if i<X/2 else 2
					var margine:=mini(i,X-i)
					if (taglio & lato_x)!=0 and margine<6:
						var scarto:=0.022+0.062*rng_blocco(k,j>>1,lato_x)+0.026*rng_blocco(k,j,7)
						p.x+=scarto*(1.0-margine/6.0)*(1.0 if lato_x==1 else -1.0)
						strappo=(1.0-smoothstep(0.0,3.8,float(margine)))*rng_blocco(k,j,11)
				var rumore := rng.randf_range(0.78,1.19)
				var forza := strappo
				var nero := 0.0
				for z in centri:
					if z.lato != lato: continue
					var raggio := (0.068 + 0.039 * float(z.forza)) * rumore
					var d := p.distance_to(z.p)
					forza = maxf(forza, smoothstep(0.0,0.54,1.0-d/raggio))
					if z.nero:
						nero = maxf(nero,clampf(1.3-d/raggio,0.0,1.0))
						# Fratture radiali incise nella griglia, con bordo frastagliato.
						var angolo := (p-Vector2(z.p)).angle()
						var vena := absf(sin(angolo*3.5+float(k.x%7)+sin(d*31.0)*0.27))
						var crepa := (1.0-smoothstep(0.07,0.34,vena))*(1.0-smoothstep(raggio,raggio+0.24,d))
						forza = maxf(forza,crepa*0.52)
						nero = maxf(nero,crepa)
				var prof := forza * rng.randf_range(0.028,0.037) if j>0 else 0.0
				punti.append(Vector3(p.x,p.y,lato * (0.06-prof)))
				bruciato.append(nero)
		facce.append(punti)
		for j in Y:
			for i in X:
				var a := j*(X+1)+i
				var b := a+X+1
				var minimo := minf(absf(punti[a].z),absf(punti[b+1].z))
				minimo = minf(minimo,minf(absf(punti[b].z),absf(punti[a+1].z)))
				var rotto := minimo < 0.059 or (j == Y-1 and bordo[i] > 0.01)
				var tinta := Color("6f675b") if minimo > 0.035 else Color("695f51")
				tinta = tinta.darkened(clampf(rng.randf_range(0.0,0.28)+bruciato[a]*0.55,0.0,0.83))
				tinta.a = 0.0
				var t := scavo if rotto else pelle
				# Il canale UV distingue i corsi di laterizio dal fondo e dai ferri.
				if rotto:
					var blocco := minimo < 0.041 and j < Y-1
					scavo.set_uv(Vector2(2,0) if blocco else Vector2(1,0))
					if blocco: tinta = Color(0.38,0.34,0.28,0).darkened(0.19*rng_blocco(k,i,j)+bruciato[a]*0.42)
				_tri(t,punti[a],punti[a+1],punti[b+1],Vector3.BACK*lato,tinta)
				_tri(t,punti[b+1],punti[b],punti[a],Vector3.BACK*lato,tinta.darkened(rng.randf_range(0.0,0.23)))
		scavo.set_uv(Vector2.ZERO)
		_cotto(scavo,k,lato,centri,bordo,taglio)
		# Una sola gabbia per faccia. Le estremità restano sotto la superficie.
		var scoperto := false
		for z in centri:
			if z.lato == lato and z.nero and z.forza >= 5: scoperto = true
		if scoperto and taglio==0:
			for i in 4:
				var u := -0.36 + i * 0.24
				var x := roundi((u+0.56)*X/1.12)
				_ferro(scavo,Vector3(u,-0.44,0.029*lato),Vector3(u,0.44-bordo[x],0.029*lato))
			for j in 3:
				var y := minf(-0.27 + j * 0.235,0.44-cima)
				_ferro(scavo,Vector3(-0.55,y,0.043*lato),Vector3(0.55,y,0.043*lato))
	var dietro: PackedVector3Array = facce[0]
	var fronte: PackedVector3Array = facce[1]
	for i in X:
		var a := Y*(X+1)+i
		var t := scavo if bordo[i]+bordo[i+1]>0.01 else pelle
		if t==scavo:
			_costa(scavo,fronte[a],fronte[a+1],dietro[a+1],dietro[a],Vector3.UP,rng_blocco(k,i>>2,19))
		else: _quad(t,fronte[a],fronte[a+1],dietro[a+1],dietro[a],Vector3.UP,Color(0.42,0.39,0.33,0))
		_quad(pelle,fronte[i],fronte[i+1],dietro[i+1],dietro[i],Vector3.DOWN,Color.WHITE)
	for j in Y:
		for i: int in [0,X]:
			var a := j*(X+1)+i
			var b := a+X+1
			var scheggia := absf(fronte[a].z) < 0.059 or absf(dietro[a].z) < 0.059 or absf(fronte[b].z) < 0.059 or absf(dietro[b].z) < 0.059
			if (taglio & (1 if i==0 else 2))!=0:
				_costa(scavo,fronte[a],fronte[b],dietro[b],dietro[a],Vector3.LEFT if i==0 else Vector3.RIGHT,rng_blocco(k,i,j>>1))
			else: _quad(scavo if scheggia else pelle,fronte[a],fronte[b],dietro[b],dietro[a],Vector3.LEFT if i==0 else Vector3.RIGHT,Color(0.43,0.35,0.26,0))
	return [[pelle.commit_to_arrays(), intonaco], [scavo.commit_to_arrays(), anima], [_depositi(centri,k), anima]]

static func _ferro(t: SurfaceTool, da: Vector3, a: Vector3) -> void:
	var d := (a-da).normalized()
	var colore := Color(0.32,0.16,0.075,0.68)
	for h in 5:
		var f := Vector3.BACK.rotated(d,TAU*h/5.0)*0.007
		var g := Vector3.BACK.rotated(d,TAU*(h+1)/5.0)*0.007
		_quad(t,da+f,da+g,a+g,a+f,f+g,colore)

static func rng_blocco(k: Vector3i, i: int, j: int) -> float:
	return float(hash(Vector3i(k.x+i,k.y+j,k.z)) & 255) / 255.0

# Una sola superficie aggiuntiva per pannello. Ogni zona ha una sequenza
# stabile, cosi i pezzi gia caduti restano fermi al colpo successivo.
static func _depositi(centri: Array, k: Vector3i) -> Array:
	var t := SurfaceTool.new()
	t.begin(Mesh.PRIMITIVE_TRIANGLES)
	var totale := 0
	for z in centri:
		var r := RandomNumberGenerator.new()
		r.seed = hash([k,z.p,z.lato])
		var lato: float = z.lato
		var quanti := mini(16, 2 * int(z.forza))
		for i in quanti:
			var lastra := i % 4 == 0
			var x := clampf(z.p.x + r.randf_range(-0.175,0.175),-0.50,0.50)
			var d := r.randf_range(0.122,0.244)
			var origine := Vector3(x,-0.459,d*lato)
			var largo := r.randf_range(0.042,0.057) if lastra else r.randf_range(0.014,0.036)
			var alto := r.randf_range(0.006,0.013) if lastra else largo*r.randf_range(0.55,1.3)
			var tinta := Color(0.43,0.39,0.33,0) if lastra else (Color(0.39,0.16,0.083,0) if i%3==0 else Color(0.33,0.29,0.24,0))
			tinta = tinta.darkened(r.randf_range(0.0,0.32))
			var giro := r.randf_range(0.0,TAU)
			var base := PackedVector3Array()
			var cima := PackedVector3Array()
			for j in 5:
				var a := giro + TAU*j/5.0
				var v := Vector3(cos(a),0,sin(a))*largo*r.randf_range(0.65,1.0)
				base.append(origine+v)
				cima.append(origine+v*(0.89 if lastra else 0.49)+Vector3.UP*alto*(1.0+v.x*7.0))
			for j in 5:
				var b := (j+1)%5
				_quad(t,base[j],base[b],cima[b],cima[j],base[j]-origine,tinta.darkened(0.26))
				_tri(t,cima[j],cima[b],origine+Vector3.UP*alto,Vector3.UP,tinta)
			totale += 1
	return t.commit_to_arrays() if totale > 0 else []
