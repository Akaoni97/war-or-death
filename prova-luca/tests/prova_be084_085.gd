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
	var m := MappaSupercolpo.new()
	d.mappa = m
	m._fog_goal.resize(24*18)
	m._fog_goal.fill(1.0)
	var fx := preload("res://effetti/supercolpo_be084.gd").new()
	d.add_child(fx)
	fx.prepara(d)
	var prima := Ambiente.attiva
	Ambiente.attiva = true
	var p := Vector3(15.5,0,13.5)
	for fps in [15,30,60,120]:
		d.intero.emit()
		fx.caso.seed = 85
		d.colpito.emit("muro",Vector3(17.5,0.6,15.1))
		d.colpito.emit("muro",Vector3(14,0.6,16.5))
		d.scoppiato.emit(Vector3(17.5,0,16.5))
		for q in [Vector3(14.5,0,15.5),Vector3(15.5,0,17.5),Vector3(19.5,0,15.5),Vector3(19.5,0,17.5)]:
			d.ceduto.emit("banca_sacco",q,true)
		d.ceduto.emit("p_distributore_m",Vector3(1,0,1),true)
		verifica(fx.residui.is_empty(),"porte e obiettivi")
		m._fog_goal.fill(0.0)
		d.ceduto.emit("p_distributore_m",p,true)
		d.scoppiato.emit(Vector3(15.5,0,15.7))
		verifica(fx.residui.is_empty(),"nebbia")
		m._fog_goal.fill(1.0)
		d.ceduto.emit("p_distributore_m",p,false)
		d.ceduto.emit("p_distributore_m",p,false)
		verifica(fx.residui.size()==4,"primo danno")
		d.ceduto.emit("p_distributore_m",p,true)
		d.ceduto.emit("p_distributore_m",p,true)
		verifica(fx.residui.size()==13,"crollo")
		d.ceduto.emit("p_scrivania_m",Vector3(5.5,0,0.5),true)
		d.ceduto.emit("p_banconeA_m",Vector3(10.5,0,4.5),true)
		verifica(fx.residui.size()==31,"documenti")
		for i in fps*5: fx._process(1.0/fps)
		for f in fx.residui: verifica(f.fermo and f.n.position.y<0.05,"arresto")
		Ambiente.attiva = false
		d.colpito.emit("muro",Vector3(16,0.6,14.9))
		fx._process(0.01)
		verifica(not fx.visible and fx.nebbia.is_empty(),"atmosfera")
		Ambiente.attiva = true
		d.colpito.emit("muro",Vector3(16,0.6,14.9))
		verifica(fx.nebbia.size()==3,"perdita")
		m._fog_goal[14*24+16] = 0.0
		fx._process(0.001)
		verifica(not fx.nebbia[0].n.visible,"cella oscurata")
		m._fog_goal[14*24+16] = 1.0
		for i in 12:
			for z in [14.5,15.5]:
				for x in [16.0,18.5]: d.scoppiato.emit(Vector3(x,0,z))
		verifica(fx.residui.size()==48 and fx.nebbia.size()==12 and fx.get_child_count()==60,"limiti")
		for i in fps*3: fx._process(1.0/fps)
		for f in fx.nebbia: verifica(not f.n.visible,"dissolvenza")
		for f in fx.residui: verifica(f.fermo and floori(f.n.position.x)!=17,"corridoio")
		d.intero.emit()
		await process_frame
		verifica(not fx.is_processing() and fx.get_child_count()==0 and fx.perdite.is_empty() and fx.stadi.is_empty(),"reset")
	Ambiente.attiva = prima
	m.free()
	print("BE084/085 ",totale," controlli, errori ",errori)
	quit(1 if errori else 0)
