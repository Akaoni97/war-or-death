extends SceneTree
const Modulo = preload("res://effetti/arredi_be074.gd")
var prove := 0
var errori := 0

func verifica(ok: bool, motivo: String) -> void:
	prove += 1
	if not ok:
		push_error(motivo)
		errori += 1

func _initialize() -> void: call_deferred("prova")

func prova() -> void:
	var m := Mappa.new()
	root.add_child(m)
	var r := Rottami.new()
	m.add_child(r)
	r.prepara(m,[],[])
	var a := Modulo.new()
	m.add_child(a)
	a.rng.seed = 7475
	var n := MeshInstance3D.new()
	m.add_child(n)
	var vecchia := Ambiente.attiva
	Ambiente.attiva = true
	verifica(not a.supporta("p_cassa_m"),"esclusione casse")
	var pieghe := 0
	var totale := 0
	for tipo in Modulo.TIPI:
		var nome: String = "p_"+tipo+"_m"
		var mesh: Mesh = load("res://mappe/modelli/"+nome+".res")
		var c := {nome=nome,intera=mesh,stadio=0,base=Transform3D(Basis(Vector3.UP,.76),Vector3(3,0,4)),resti=n}
		var prima := mesh.get_aabb()
		var conteggio := 0
		for stadio in [1,2,3]:
			var attesi := 0
			var da := Ripari.posti(nome,mesh,stadio-1)
			var fine := Ripari.posti(nome,mesh,stadio)
			for k in da.size():
				if da[k]!=null and fine[k]==null: attesi+=1
			var prima_del_lancio := r.lanciati
			var num := a.distacco(c,stadio,Vector3.RIGHT,r)
			verifica(num<=attesi and num<=(7 if stadio==3 else 5),nome+" limite")
			verifica(num==r.lanciati-prima_del_lancio,nome+" fisica")
			conteggio+=num
			c.stadio = stadio
			verifica(a.distacco(c,stadio,Vector3.RIGHT,r)==0,"stadio ripetuto")
			if stadio == 3: continue
			var risultato := Ripari.mesh(nome,mesh,stadio)
			n.mesh = risultato
			a.piega(n,c,stadio-1)
			if a.moti.has(n):
				pieghe+=1
				verifica(n.get_blend_shape_count()==1,nome+" transizione")
				a._process(.14)
				verifica(n.get_blend_shape_value(0)<1.,nome+" movimento")
				a._process(.5)
			verifica(n.mesh==risultato and a.moti.is_empty(),nome+" posa finale")
		verifica(mesh.get_aabb()==prima,nome+" originale")
		verifica(conteggio>0,nome+" distacchi")
		totale+=conteggio
		print(nome," ",conteggio)
	verifica(r._originali.size()==28,"riciclo")
	for i in 6: await physics_frame
	for c in r._originali:
		verifica(c.visivo.transform.is_finite() and c.visivo.transform==c.dove,"posa fisica")
		verifica(c.visivo.mesh.get_aabb().size.length()>.05,"parte visibile")
	for i in 85:
		r.lancia("asse",Vector3.ONE*.15,Color.WHITE,Transform3D.IDENTITY,Vector3.ZERO,Vector3.ZERO)
	for c in r._originali: verifica(c.forma!="asse","riuso asse")
	var prova_nome := "p_scaffale_m"
	var base: Mesh = load("res://mappe/modelli/p_scaffale_m.res")
	var uno := Ripari.mesh(prova_nome,base,1)
	var due := Ripari.mesh(prova_nome,base,2)
	var dati := {nome=prova_nome,intera=base,stadio=1,resti=n,base=Transform3D.IDENTITY}
	var gruppo: Array[MeshInstance3D] = []
	for i in 8:
		var mobile := MeshInstance3D.new()
		m.add_child(mobile)
		gruppo.append(mobile)
		mobile.mesh=uno
		a.piega(mobile,dati,0)
	verifica(a.moti.size()==6 and gruppo[0].mesh==uno,"limite simultaneo")
	a.ferma(gruppo[7])
	gruppo[7].mesh=due
	dati.stadio=2
	a.piega(gruppo[7],dati,1)
	gruppo[6].mesh=base
	a._process(.05)
	verifica(gruppo[6].mesh==base and not a.moti.has(gruppo[6]),"sostituzione durante moto")
	Ambiente.attiva=false
	a._process(.01)
	verifica(a.moti.is_empty() and gruppo[7].mesh==due,"stop atmosfera")
	Ambiente.attiva=true
	dati.casa=true
	verifica(a.distacco(dati,3,Vector3.RIGHT,r)==0,"ribaltato")
	dati.erase("casa")
	dati.stadio=0
	verifica(a.distacco(dati,3,Vector3.RIGHT,r) in range(1,8),"crollo diretto")
	a.pulisci()
	r.pulisci()
	verifica(r._originali.is_empty() and r.lanciati==0,"reset")
	Ambiente.attiva = vecchia
	m.free()
	print("BE074/075 ",prove," verifiche, ",errori," errori, ",pieghe," transizioni, ",totale," parti")
	quit(1 if errori else 0)
