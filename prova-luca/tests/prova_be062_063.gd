extends SceneTree
var prove := 0
var errori := 0
class Scena extends Node3D:
	var effetti := Effetti.new()
	var pieces := []

func ok(b: bool, msg: String) -> void:
	prove += 1
	if not b:
		printerr("ERRORE ",msg)
		errori += 1

func _init() -> void: call_deferred("_prova")

func _prova() -> void:
	var iniziale := Ambiente.attiva
	Ambiente.attiva = true
	var scena := Scena.new()
	root.add_child(scena)
	var m := MappaSupermercato.new()
	m.build_rules()
	scena.add_child(m)
	m.build_view()
	scena.add_child(scena.effetti)
	var a := AmbienteSupermercato.new()
	scena.add_child(a)
	a.prepara(m)
	var v = a.get_node("Merce")
	var d := scena.effetti.danni
	ok(v.corsie.size()==18 and v.frigo.size()==2 and v.carri.size()==2,"modelli veri")
	ok(not v.is_processing(),"riposo")
	var c: Dictionary = v.corsie[0]
	var f: Dictionary = v.frigo[0]
	var k: Dictionary = v.carri[0]
	var strati: int = k.n.layers
	var base: Transform3D = k.n.transform
	m._fog_goal.fill(0.0)
	d.scoppiato.emit(f.p)
	d.ceduto.emit(c.nome,c.p,false)
	ok(v.voli.is_empty() and f.stadio==0,"nebbia")
	m._fog_goal.fill(1.0)
	Ambiente.attiva = false
	d.scoppiato.emit(k.p)
	d.colpito.emit("metallo",f.p)
	d.ceduto.emit(c.nome,c.p,false)
	ok(v.voli.is_empty() and f.stadio==0 and not k.copia.visible,"atmosfera")
	Ambiente.attiva = true
	var g: Array = m.pezzi()[0][0]
	var celle := [g[0][0],g[0][1],g[1][0],g[1][1]]
	d.rovina(celle,1,c.p+Vector3.BACK)
	ok(v.voli.size()==1,"danno parziale")
	d.rovina(celle,3,c.p+Vector3.BACK)
	ok(v.voli.size()==4 and c.esaurita,"crollo")
	d.ceduto.emit(c.nome,c.p,true)
	ok(v.voli.size()==4,"nessun doppione")
	v._process(0.2)
	ok(v.vetro.visible_instance_count==4,"bottiglie in volo")
	var n := d.rottami.lanciati
	v._process(0.65)
	ok(v.voli.is_empty() and v.pozze.size()==4,"impatto")
	ok(d.rottami.lanciati==n+20,"cocci fisici")
	d.colpito.emit("terra",f.p)
	ok(f.stadio==0,"pavimento")
	d.colpito.emit("metallo",f.p+Vector3(0,0.42,0.404))
	v._process(0.33)
	ok(f.stadio==1 and v.aria.visible_instance_count>0,"prima perdita")
	v._process(2.0)
	ok(v.aria.visible_instance_count==0,"fine soffio breve")
	d.scoppio(f.p+Vector3(0,0,-0.87))
	v._process(2.0)
	ok(f.stadio==2 and v.aria.visible_instance_count>0,"getto da esplosione")
	d.colpito.emit("metallo",f.p+Vector3.UP*0.2)
	ok(v.pozze.size()==6,"limite perdite")
	v._process(3.0)
	ok(v.aria.visible_instance_count==0 and not v.is_processing(),"arresto")
	d.scoppiato.emit(Vector3(4.5,0,k.p.z))
	ok(not k.copia.visible,"vetrina intatta")
	var bordo := Vector2i(3,floori(k.p.z))
	m.vetrate.rompi(bordo,bordo+Vector2i.RIGHT,Finestre.Stato.CREPATA)
	d.scoppiato.emit(Vector3(4.5,0,k.p.z))
	ok(not k.copia.visible,"vetrina crepata")
	m.vetrate.rompi(bordo,bordo+Vector2i.RIGHT,Finestre.Stato.SCHEGGE)
	d.scoppiato.emit(Vector3(4.5,0,k.p.z))
	ok(k.copia.visible,"vetrina rotta")
	v._process(0.9)
	d.scoppiato.emit(k.p+Vector3.BACK)
	v._process(0.22)
	ok(k.copia.visible and k.copia.position.distance_to(k.p)>0.03,"spinta")
	var rovinato := BoxMesh.new(); var intero: Mesh = k.n.mesh; k.n.mesh = rovinato; v._process(0.01); ok(k.copia.mesh==rovinato,"si sposta con la forma che ha adesso"); k.n.mesh = intero
	ok(k.n.transform==base and k.n.visible and k.copia.position.distance_to(k.p)<=0.161,"copertura invariata")
	v._process(0.9)
	ok(k.n.layers==strati and not k.copia.visible,"ritorno")
	for x in v.corsie: d.ceduto.emit(x.nome,x.p,false)
	ok(v.voli.size()==12,"limite voli")
	for i in 3:
		v._process(1.0)
		for x in v.corsie: d.ceduto.emit(x.nome,x.p,false)
	v._process(1.0)
	ok(v.pozze.size()==24 and v.liquido.visible_instance_count==24,"limite pozze")
	d.scoppiato.emit(k.p+Vector3.BACK)
	d.pulisci()
	ok(k.n.layers==strati and f.stadio==0 and not c.esaurita,"ripristino")
	ok(v.pozze.is_empty() and v.voli.is_empty() and not v.is_processing(),"nessun residuo")
	scena.free()
	Ambiente.attiva = iniziale
	print("BE-062/063 ",prove," verifiche, ",errori," errori")
	quit(1 if errori else 0)
