extends SceneTree
var totale := 0
var errori := 0
func _initialize(): call_deferred("_test")
func verifica(ok: bool, motivo: String):
	totale += 1
	if not ok:
		push_error(motivo)
		errori += 1

func _test():
	var d := Danni.new()
	root.add_child(d)
	var m := MappaBanca.new()
	root.add_child(m)
	m.set_process(false)  # Kael: la prova pilota _fog_goal a mano, senza texture nebbia
	d.mappa = m
	m._fog_goal.resize(24*18)
	m._fog_goal.fill(1.0)
	var fx := preload("res://effetti/banca_be082.gd").new()
	d.add_child(fx)
	fx.prepara(d)
	var prima := Ambiente.attiva
	Ambiente.attiva = true
	var p := Vector3(18.5,1.74,9.2)
	for fps in [15,30,60,120]:
		d.intero.emit()
		fx.rng.seed = 83
		d.traccia.emit(Vector3(10,2.4,10),Vector3(10,2.4,7))
		d.traccia.emit(Vector3(14,1.75,10),Vector3(14,1.75,7))
		d.traccia.emit(Vector3(10,1.7,10),Vector3(10,1.7,9))
		d.colpito.emit("terra",p)
		d.scoppiato.emit(Vector3(18,1.2,8.5))
		verifica(fx.pezzi.is_empty(),"fuori zona")
		for i in 4: d.traccia.emit(Vector3(10.5,1.7,10),Vector3(10.5,1.7,7))
		verifica(fx.pezzi.size()==19 and fx.stadi[10]==3,"stadi")
		verifica(fx.segni.size()==3,"segni")
		for i in 3: d.colpito.emit("muro",p)
		verifica(fx.cassetti.size()==1,"singola apertura")
		d.colpito.emit("metallo",Vector3(21.86,1.85,11.4))
		verifica(fx.cassetti.size()==1,"varco est")
		d.colpito.emit("metallo",Vector3(21.86,1.85,12.4))
		verifica(fx.cassetti.size()==2,"est")
		m._fog_goal.fill(0.0)
		d.scoppiato.emit(Vector3(20,1.2,10))
		fx._process(0.016)
		verifica(fx.cassetti.size()==2 and not fx.pezzi[0].n.visible,"nebbia")
		m._fog_goal.fill(1.0)
		Ambiente.attiva = false
		d.scoppiato.emit(Vector3(20,1.2,10))
		fx._process(0.016)
		verifica(not fx.visible and fx.cassetti.size()==2,"atmosfera")
		Ambiente.attiva = true
		for i in 15:
			d.scoppiato.emit(Vector3(16.5+i*0.3,1.2,10))
			d.scoppiato.emit(Vector3(12,1.2,9))
		verifica(fx.cassetti.size()==8 and fx.pezzi.size()==64,"limiti")
		for i in fps*5: fx._process(1.0/fps)
		verifica(fx.svegli==0 and fx.visible,"riposo")
		for f in fx.pezzi: verifica(f.fine and absf(f.n.position.y-1.21)<0.009,"pavimento")
		for c in fx.cassetti.values(): verifica(c.s.position.z>0.1 and c.n.visible,"persistenza")
		d.intero.emit()
		verifica(not fx.is_processing() and fx.stadi.is_empty() and fx.cassetti.is_empty() and fx.pezzi.is_empty(),"reset")
		await process_frame
		verifica(fx.get_child_count()==0,"rilascio")
	Ambiente.attiva = prima
	print("BE082/083 ",totale," controlli, errori ",errori)
	quit(1 if errori else 0)
