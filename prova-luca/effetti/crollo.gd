extends Node3D
## BE-024. Solo la transizione fra le due pose decise da Ripari.
const R:=preload("res://effetti/ripari.gd")
const MASSIMO:=3
const MAX_PARTI:=96
var attivi:Array[Dictionary]=[]
static var modelli:Dictionary={}   # restano da una partita all'altra
var rottami:Node3D
var abilitato:Callable

func prepara(fisica:Node3D,attivo:Callable) -> void:
	rottami=fisica
	abilitato=attivo
	set_process(false)

# Un solo passaggio sugli indici. Le superfici conservano colore, occlusione e UV del modello.
func _parti(m:Mesh,s:Dictionary,dopo:Array) -> Dictionary:
	if modelli.has(m): return modelli[m]
	var dati:Array=s.dati
	var triangoli:PackedInt32Array=dati[Mesh.ARRAY_INDEX]
	var sezioni:Dictionary={}
	for i in range(0,triangoli.size(),3):
		var k:int=s.di[triangoli[i]]
		if dopo[k]==null: continue
		if not sezioni.has(k):
			var t:=SurfaceTool.new()
			t.begin(Mesh.PRIMITIVE_TRIANGLES)
			sezioni[k]=t
		var st:SurfaceTool=sezioni[k]
		for j in 3:
			var id:=triangoli[i+j]
			var colore:Color=dati[Mesh.ARRAY_COLOR][id]
			colore.a=maxf(colore.a,0.72)
			st.set_color(colore)
			st.set_normal(dati[Mesh.ARRAY_NORMAL][id])
			st.set_uv(dati[Mesh.ARRAY_TEX_UV][id])
			st.set_uv2(dati[Mesh.ARRAY_TEX_UV2][id])
			st.add_vertex(dati[Mesh.ARRAY_VERTEX][id])
	var forme:Dictionary={}
	for i in sezioni: forme[i]=sezioni[i].commit()
	modelli[m]=forme
	return forme

## I pezzi staccati si fanno mentre si carica la mappa: al primo colpo costerebbero un fotogramma intero.
func pronto(nome:String,m:Mesh) -> void:
	var dopo:=R.posti(nome,m,3)
	if dopo.size()-dopo.count(null)<=MAX_PARTI: _parti(m,R.smonta(m),dopo)

func avvia(c:Dictionary,stadio:int,via:Vector3) -> void:
	if not abilitato.call() or not R.PEZZO.has(c.nome) or c.has("casa"): return
	var s:=R.smonta(c.intera)
	var prima:=R.posti(c.nome,c.intera,stadio)
	var dopo:=R.posti(c.nome,c.intera,3)
	var carico:=dopo.size()-dopo.count(null)
	if carico>MAX_PARTI: return
	for a in attivi: carico+=a.parti.size()
	while attivi.size()>=MASSIMO or carico>MAX_PARTI:
		carico-=attivi[0].parti.size()
		_chiudi(0)
	var forme:=_parti(c.intera,s,dopo)
	var parti:Array[Dictionary]=[]
	var base:Transform3D=c.base
	var direzione:=base.basis.inverse()*via
	var gruppo:=Node3D.new()
	gruppo.transform=base
	add_child(gruppo)
	var lastre:=0
	var profilo:Variant=c.resti.get_instance_shader_parameter("officina")
	for i in prima.size():
		if prima[i]==null: continue
		var b:AABB=s.box[i]
		var centro:=b.get_center()
		var da:Transform3D=prima[i]
		if dopo[i]==null:
			# Ripiani larghi esclusi da Ripari.persi, già usato per il carico leggero.
			if c.nome.begins_with("p_scaffale") and b.size.x>0.75 and b.size.z>0.42 and b.size.y<0.08 and lastre<2:
				var p:=base*(da*centro)
				var v:=via*(0.39+0.19*lastre)+Vector3.UP*0.22
				rottami.lancia("piastra",Vector3(b.size.x*0.91,0.026,b.size.z*0.91),s.colore[i],Transform3D((base.basis*da.basis).orthonormalized(),p),v,base.basis*Vector3(1.7,-0.38,0.67-lastre))
				lastre+=1
			continue
		if not forme.has(i): continue
		var n:=MeshInstance3D.new()
		n.mesh=forme[i]
		n.material_override=c.resti.material_override
		if profilo!=null: n.set_instance_shader_parameter("officina",profilo)
		n.transform=da
		gruppo.add_child(n)
		var fine:Transform3D=dopo[i]
		var h:=maxf(0.0,(da*centro).y-(fine*centro).y)
		var ritardo:=clampf(0.105+centro.dot(direzione)*0.084+float(i%4)*0.018,0.0,0.23)
		var durata:=clampf(sqrt(2.0*h/9.81),0.21,0.57)
		parti.append({n=n,da=da,fine=fine,centro=centro,box=b,ritardo=ritardo,durata=durata})
	if parti.is_empty():
		gruppo.queue_free()
		return
	c.resti.visible=false
	attivi.append({gruppo=gruppo,parti=parti,resti=c.resti,via=direzione,eta=0.0,botta=false,pos=base.origin})
	set_process(true)

static func posa(p:Dictionary,tempo:float,via:Vector3) -> Transform3D:
	var t:=maxf(0.0,tempo-float(p.ritardo))
	if t<=0.0: return p.da
	var u:=minf(t/float(p.durata),1.0)
	var c:Vector3=p.centro
	var da:Transform3D=p.da
	var fine:Transform3D=p.fine
	var ang:=u*u*(1.55-0.55*u)
	var b:=da.basis.slerp(fine.basis,ang) if da.basis.is_conformal() and fine.basis.is_conformal() else da.interpolate_with(fine,ang).basis
	var punto:Vector3=(da*c).lerp(fine*c,u*u)
	punto+=via*(sin(PI*u)*0.12)
	# Conserva l'appoggio inferiore durante la rotazione dei montanti.
	var box:AABB=p.box
	var minimo:float=(Transform3D(b,-(b*c))*box).position.y
	punto.y=maxf(punto.y,-minimo)
	if u>=1.0:
		var r:=clampf((t-p.durata)/0.14,0.0,1.0)
		if r>=1.0: return fine
		punto.y+=0.12*r*(1.0-r)
	return Transform3D(b,punto-b*c)

func _process(dt:float) -> void:
	if not abilitato.call():
		pulisci()
		return
	for i in range(attivi.size()-1,-1,-1):
		var g:=attivi[i]
		g.eta+=dt
		if not g.botta and g.eta>=0.49:
			g.botta=true
			rottami.ricaduta(g.pos)
		if g.eta>=0.96:
			_chiudi(i)
			continue
		for p in g.parti: p.n.transform=posa(p,g.eta,g.via)

func _chiudi(i:int) -> void:
	var g:=attivi[i]
	if is_instance_valid(g.resti): g.resti.visible=true
	g.gruppo.visible=false
	g.gruppo.queue_free()
	attivi.remove_at(i)
	if attivi.is_empty(): set_process(false)

func pulisci() -> void:
	while not attivi.is_empty(): _chiudi(attivi.size()-1)
