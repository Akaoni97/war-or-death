extends SceneTree
var errori := 0
var prove := 0

func verifica(ok: bool, nome: String) -> void:
	prove+=1
	if not ok:
		errori+=1
		push_error(nome)

func _init() -> void: call_deferred("_test")

func _test() -> void:
	var prima := Ambiente.attiva
	Ambiente.attiva=true
	var m := MappaNegozietto.new()
	root.add_child(m)
	m.build_rules()
	m.build_view()
	var d := Danni.new()
	m.add_child(d)
	d.prepara(m)
	var fx := preload("res://effetti/negozio_be080.gd").new()
	d.add_child(fx)
	fx.prepara(m,d)
	var cassa := Vector3(12.5,MappaCampagna.G,9.5)
	var frutta := Vector3(6.5,MappaCampagna.G,8.5)
	var prima_sacchi := m.sacchi.duplicate()
	verifica(fx.banchi.size()==6 and fx.strisce.size()==16,"Banchi e tenda")
	verifica(fx.frigo.size()==2 and fx.carri.size()==1,"Frigo, distributore e carrelli")
	m._fog_goal.fill(0.0)
	d.ceduto.emit("p_frutta_m",frutta,false)
	verifica(fx.pezzi.is_empty(),"Nebbia")
	m._fog_goal.fill(1.0)
	Ambiente.attiva=false
	d.scoppiato.emit(frutta)
	verifica(fx.pezzi.is_empty(),"Atmosfera spenta")
	Ambiente.attiva=true
	d.ceduto.emit("p_banconeA_m",cassa+Vector3.BACK,false)
	verifica(fx.pezzi.is_empty(),"Bancone senza cassa")
	d.colpito.emit("legno",frutta+Vector3.UP*0.52)
	verifica(fx.pezzi.size()==2,"Primo urto")
	d.ceduto.emit("p_frutta_m",frutta,true)
	d.ceduto.emit("p_banconeA_m",cassa,true)
	verifica(fx.pezzi.size()==18,"Caduta merce")
	d.ceduto.emit("p_scaffale_m",Vector3(10,MappaCampagna.G,8.5),false)
	verifica(not fx.voli.is_empty(),"Bottiglie")
	d.colpito.emit("metallo",Vector3(5,MappaCampagna.G+0.38,10.5))
	verifica(fx.frigo[0].stadio==1,"Perdita frigo")
	d.scoppiato.emit(Vector3(8,MappaCampagna.G,11.95))
	verifica(fx.spento,"Insegna")
	for i in 200:
		if fx.is_processing(): fx._process(1.0/30)
	verifica(not fx.is_processing() and fx.voli.is_empty(),"Riposo")
	verifica(fx.strisce[8].n.transform!=fx.strisce[8].base,"Tendone piegato")
	for z in fx.pezzi: verifica(z.fermo and z.p.y>=MappaCampagna.G and z.p.y<MappaCampagna.G+0.08,"Quota")
	for z in fx.pozze: verifica(z.p.y>MappaCampagna.G,"Pozza sopra il pavimento")
	for i in 50:
		d.scoppiato.emit(frutta)
		d.scoppiato.emit(cassa)
	verifica(fx.pezzi.size()<=fx.MAX_PEZZI and fx.voli.size()<=fx.MAX_VOLI,"Limiti")
	verifica(m.sacchi==prima_sacchi and m.sacchi.size()==3,"Tre sacchi")
	d.intero.emit()
	verifica(fx.pezzi.is_empty() and not fx.spento and fx.strisce[8].n.transform==fx.strisce[8].base,"Reset")
	m.free()
	Ambiente.attiva=prima
	print("BE080/081 ",prove," verifiche, errori ",errori)
	quit(errori)
