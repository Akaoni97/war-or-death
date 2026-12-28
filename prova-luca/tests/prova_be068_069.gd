extends SceneTree
var errori := 0
var prove := 0
func ok(b: bool,msg: String) -> void:
	prove += 1
	if not b:
		printerr("ERRORE ",msg)
		errori += 1

func _init() -> void: call_deferred("_prova")
func _prova() -> void:
	var attiva := Ambiente.attiva
	Ambiente.attiva = true
	var m := MappaSupermercato.new()
	m.build_rules()
	root.add_child(m)
	m.build_view()
	var d := Danni.new()
	m.add_child(d)
	d.prepara(m)
	m._fog_goal.fill(1.0)
	m._fog_now.fill(1.0)
	var a := Vector2i(3,5)
	var b := Vector2i(4,5)
	var v := m.vetrate
	var f := v._di[v.chiave(a,b)]
	var p := f.nodo.to_global(Vector3(0.27,0.64,0))
	v.rompi(a,b,Finestre.Stato.CREPATA,1,p)
	ok(f.crepa.visible and f.origine.distance_to(Vector2(0.27,0.64))<0.005,"origine")
	v.rompi(a,b,Finestre.Stato.SCHEGGE)
	var prima := f.pezzi
	v.rompi(a,b,Finestre.Stato.SCHEGGE)
	ok(f.pezzi==prima and f.vivi==52,"nessuna doppia rottura")
	var avanti := 0
	for i in f.vivi:
		if (f.nodo.basis*f.vel[i]).x>0: avanti += 1
	ok(avanti>36,"direzione")
	for i in 100: v._vola(f,0.02)
	ok(not f.crepa.visible and f.pos[0].y<0.025,"si posano")
	for i in 3: v.pulisci(a,b,i)
	ok(f.stato==Finestre.Stato.PULITA,"telaio pulito")
	var g := d.veicoli
	var modelli := []
	for nome in g.PARTI:
		var scheda: Array = g.PARTI[nome]
		var mesh: Mesh = load("res://mappe/modelli/"+nome+".res")
		var dati := mesh.surface_get_arrays(0)
		var ix: PackedInt32Array = dati[Mesh.ARRAY_INDEX]
		ok(ix.size()==scheda[0],"versione "+nome)
		var usati := {}
		for parte in scheda[1]:
			var tratti: Array = parte[2]
			var box := AABB(parte[1],Vector3.ZERO)
			var valido := true
			for i in range(0,tratti.size(),2):
				valido = valido and tratti[i]%3==0 and tratti[i+1]%3==0
				for j in range(tratti[i],tratti[i+1]):
					if usati.has(j): valido = false
					usati[j] = true
					box = box.expand(dati[0][ix[j]])
			ok(valido and box.get_center().distance_to(parte[1])<0.002,nome+" "+parte[0])
		for lato in [-1,1]:
			var n := MeshInstance3D.new()
			n.mesh = mesh
			n.position = Vector3(8+lato,0,9)
			m.add_child(n)
			modelli.append([n,mesh])
			var punto: Vector3 = n.position+scheda[1][0 if lato<0 else 1][1]
			var r := {nome=nome,nodo=n,pos=punto,normale=Vector3.RIGHT}
			for j in 3:
				d._ammacca(r,true)
				g.impatto(r,true)
				ok(n.mesh.surface_get_array_index_len(0)<ix.size(),nome+" parti mancanti")
			ok(g.stato[n].nero and g.stato[n].tolti.has(0 if lato<0 else 1),nome+" ruota vicina")
			ok(g.liberi.size()<=g.LIMITE,"limite")
	await physics_frame
	d.pulisci()
	for pair in modelli: ok(pair[0].mesh==pair[1],"ripristino")
	ok(g.liberi.is_empty() and g.stato.is_empty(),"nessun resto")
	for c in d._cose:
		if c[3]!="p_furgone_m": continue
		var n: MeshInstance3D = c[0]
		var punto := n.transform*Vector3(0.44,0.27,0.98)
		var r := {nome=c[3],nodo=n,pos=punto,normale=Vector3.RIGHT,cosa="metallo"}
		m._fog_goal.fill(0.0)
		d._segna(r,1.0)
		ok(g.liberi.is_empty(),"nebbia")
		m._fog_goal.fill(1.0)
		Ambiente.attiva = false
		d._segna(r,1.0)
		ok(g.liberi.is_empty(),"atmosfera")
		Ambiente.attiva = true
		for i in 9: d._segna(r,1.0)
		ok(not g.liberi.is_empty(),"proiettili")
		d.pulisci()
		d.scoppio(n.position+n.basis*Vector3(0.74,0,0.83))
		ok(g.stato.has(n) and not g.liberi.is_empty(),"esplosione vera")
		break
	m.queue_free()
	await process_frame
	Ambiente.attiva = attiva
	print("BE068/069 ",prove," verifiche, errori ",errori)
	quit(1 if errori else 0)
