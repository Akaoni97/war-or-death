extends SceneTree
var errori := 0
var prove := 0

func verifica(condizione: bool, messaggio: String) -> void:
	prove += 1
	if not condizione:
		errori += 1
		printerr("BE-060/061: ", messaggio)

func _init() -> void:
	call_deferred("_prova")

func _prova() -> void:
	var iniziale := Ambiente.attiva
	Ambiente.attiva = true
	for m: Mappa in [Mappa.new(), MappaUffici.new(), MappaBanca.new()]:
		var scena := Node3D.new()
		root.add_child(scena)
		m.build_rules()
		scena.add_child(m)
		m.build_view()
		var muri := m.walls.duplicate(true)
		var e := Effetti.new()
		scena.add_child(e)
		var v = e.get("_vivo")
		verifica(v != null, m.nome+" aggancio")
		if v == null:
			scena.free()
			continue
		verifica(v.get_parent()==m, "nessun figlio temporaneo")
		verifica(v.get_child_count()==(3 if m.nome=="Magazzino" else 1), "lotti")
		verifica(v.fogli.size() in [12,16,24], "numero fogli")
		verifica(v._mat.get_shader_parameter("nebbia")==m.fog_tex, "nebbia")
		var p: Vector3 = v.fogli[0].p
		verifica(absf(p.y - Mappa.at(Vector2i(floori(p.x),floori(p.z))).y)<0.04, "quota")
		var botta := p + Vector3(0.35,0.12,0.0)
		e.pressione.emit(p+Vector3(40,0,0),0.0)
		verifica(v._voli==0, "fuori portata")
		e.pressione.emit(p+Vector3.UP*1.2,0.0)
		verifica(v._voli==0, "altro piano")
		Ambiente.attiva = false
		v._process(0.2)
		e.pressione.emit(botta,0.0)
		verifica(not v.visible and v._voli==0,"atmosfera spenta")
		Ambiente.attiva = true
		e.pulisci()
		e.pressione.emit(botta,0.1)
		v._process(0.38)
		verifica(v.visible and v.fogli[0].p.y>p.y+0.12,"decollo")
		var rotazione: Quaternion = v.fogli[0].orientamento
		var prima: Vector3 = v.fogli[0].p
		e.pressione.emit(botta,0.0)
		v._process(0.0)
		verifica(prima.is_equal_approx(v.fogli[0].p),"continuita")
		verifica(absf(rotazione.dot(v.fogli[0].orientamento))>0.999,"continuita rotazione")
		for i in 180: v._process(1.0/60)
		verifica(v._voli==0 and is_equal_approx(v.fogli[0].p.y,p.y),"atterraggio")
		verifica(v.fogli[0].p.distance_to(p)>0.01,"posizione persistente")
		e.pulisci()
		verifica(v.fogli[0].p==p and v._voli==0,"ripristino")
		if m.nome=="Magazzino":
			v._process(0.1)
			verifica(v.rotori[0].angolo>0,"motore acceso")
			e.pressione.emit(Vector3(17.5,0.4,6.53),0.0)
			verifica(not v.rotori[0].guasto and v._voli==0,"parete chiusa")
			e.pressione.emit(Vector3(15.6,0.4,6.53),0.0)
			v._process(2.0)
			verifica(v.rotori[0].guasto and v.rotori[0].velocita==0,"arresto")
			e.pressione.emit(Vector3(16.55,0.4,6.53),0.0)
			verifica(v.rotori[0].perso and not v.rotori[1].perso,"danno locale")
			e.pulisci()
			verifica(not v.rotori[0].perso and not v.rotori[0].guasto,"riparazione")
			e.pressione.emit((Mappa.at(Vector2i(16,6)) + Mappa.at(Vector2i(17,6))) / 2,0.0)   # C4: scoppia sulla linea del muro
			verifica(v.rotori[0].perso and v.rotori[1].guasto,"varco nel muro degli aspiratori")
			e.pulisci()
		verifica(muri==m.walls,"muri invariati")
		scena.free()
	Ambiente.attiva = iniziale
	print("BE-060/061 ",prove," verifiche, ",errori," errori")
	quit(1 if errori else 0)
