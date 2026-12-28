extends SceneTree
const Fx := preload("res://effetti/reazioni.gd")
var errori := 0
var acceso := true

func verifica(ok: bool, testo: String) -> void:
	if not ok: errori += 1
	print("OK " if ok else "ERRORE ", testo)

func _init() -> void:
	await process_frame
	var f := Fx.new()
	root.add_child(f)
	f.prepara(null,Vector2(24,18),func() -> bool: return acceso)
	var numero := 0
	for k in Fx.GRUPPI: numero += Fx.GRUPPI[k].size()
	verifica(numero==89 and f.famiglie.size()==numero,"89 nomi distinti in 12 famiglie")
	var n := Node3D.new()
	root.add_child(n)
	var r := {nome="p_monitor_m",pos=Vector3(2,1,3),normale=Vector3.BACK,nodo=n}
	for k in Fx.GRUPPI:
		var valido := true
		for nome in Fx.GRUPPI[k]:
			r.nome = nome
			f.impatto(r,true,0.0)
			f._process(0.13)
			if k == "dedicato": valido = valido and f.sorgenti.is_empty()
			else: valido = valido and f.sorgenti.size()==1 and f.multimesh.visible_instance_count>0
			f.pulisci()
		verifica(valido,k+" su tutti i modelli del gruppo")
	r.nome="p_furgone_m"
	for i in 26: f.impatto(r,false,0)
	verifica(f.sorgenti.size()==1,"nessuna moltiplicazione nello stesso istante")
	for i in 3:
		f._process(0.15)
		f.impatto(r,false,0)
	verifica(f.sorgenti[0].tipo==Fx.Tipo.SCINTILLE,"nessun falso incendio sul veicolo")
	f.stacca(n)
	f._process(0.05)
	verifica(f.sorgenti.is_empty() and not f.is_processing(),"rimozione su cambio forma")
	r.nome="p_fieno_m"
	f.impatto(r,false,0)
	verifica(f.sorgenti[0].tipo==Fx.Tipo.SCAGLIE,"nessun fuoco sul fieno per proiettile")
	f.impatto(r,true,0)
	verifica(f.sorgenti[0].tipo!=Fx.Tipo.FIAMMA,"nessun incendio inventato allo scoppio")
	f.pulisci()
	for evento in ["prende","spento","allaga","scossa"]:
		var tipi := {"prende":Fx.Tipo.FIAMMA,"spento":Fx.Tipo.VAPORE,"allaga":Fx.Tipo.ACQUA,"scossa":Fx.Tipo.SCINTILLE}
		f.evento(evento,Vector2i.ONE,Vector3.ONE)
		f._process(0.18)
		verifica(f.sorgenti.size()==1 and f.sorgenti[0].tipo==tipi[evento],evento+" da evento")
		if evento!="prende": f.pulisci()
	f.evento("prende",Vector2i.ONE,Vector3.ONE)
	f._process(6.0)
	verifica(f.sorgenti.is_empty() and f.multimesh.visible_instance_count==0,"spegnimento automatico")
	var b:=AABB(Vector3(1,0,2.94),Vector3(1,0.92,0.12))
	var p:={pos=b.get_center(),normale=Vector3.BACK,nodo=null,limiti=b}
	var materiali:={Vector2i(3,6):"legno"}
	var punti:=[{tipo="tubo",box=b,verso=Vector3.BACK}]
	verifica(Fx.famiglia_parete(p,materiali,punti)=="tubo","tubo davanti al rivestimento")
	p.normale=Vector3.FORWARD
	verifica(Fx.famiglia_parete(p,materiali,punti)=="legno","nessuna perdita sulla faccia opposta")
	for tipo in ["sassi","cemento","lamiera","legno","corrente"]:
		f.pulisci()
		f.impatto(p,true,0,tipo)
		f._process(0.12)
		verifica(f.multimesh.visible_instance_count>0,"parete "+tipo)
	f.pulisci()
	for i in 30:
		p.limiti=AABB(Vector3(i,0,0),Vector3.ONE)
		f.impatto(p,true,0,"corrente")
	f._process(0.14)
	verifica(f.sorgenti.size()==12 and f.multimesh.visible_instance_count<=216,"limite sorgenti e particelle")
	acceso=false
	f._process(0.1)
	f.impatto(r,true,0)
	verifica(f.sorgenti.is_empty() and not f.is_processing(),"atmosfera disattivata")
	f.pulisci()
	verifica(f.sorgenti.is_empty() and not f.is_processing(),"nuova partita")
	f.free()
	n.free()
	quit(errori)
