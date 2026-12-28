extends SceneTree
class Scena extends Node3D:
	var effetti := Effetti.new()
	var pieces := []

var errori := 0
var frame := 0
func ok(b: bool,msg: String) -> void:
	print("OK " if b else "ERRORE ",msg)
	if not b: errori += 1

func _init() -> void: call_deferred("_prova")
func _prova() -> void:
	var prima := Ambiente.attiva
	Ambiente.attiva = true
	for m: MappaCampagna in [MappaCasa.new(),MappaStrada.new()]:
		var scena := Scena.new()
		root.add_child(scena)
		m.build_rules()
		scena.add_child(m)
		m.build_view()
		scena.add_child(scena.effetti)
		var a := AmbienteCampagna.new()
		scena.add_child(a)
		a.prepara(m)
		var d := scena.effetti.danni
		var r := a.dettagli.reazioni
		m._fog_goal.fill(1.0)
		m._fog_now.fill(1.0)
		m.fog_tex.update(m._fog_image())
		var muri := m.walls.duplicate(true)
		var casa := m is MappaCasa
		var c := Vector2i(15,11) if casa else Vector2i(10,3)
		var p := Vector3(c.x+0.5,m.G,c.y+1.36)
		var q: Dictionary = r.pezzi[0]
		ok(d.is_in_group("be051_pareti") and is_instance_valid(r.carta),m.nome+" acustica e carta")
		m._fog_goal.fill(0.0)
		d.colpito.emit("muro",q.p)
		ok(not q.rotto,"nebbia")
		m._fog_goal.fill(1.0)
		Ambiente.attiva = false
		a.aggiorna()
		d.colpito.emit("muro",q.p)
		ok(not q.rotto and not a.dettagli.vento.is_processing(),"atmosfera spenta")
		Ambiente.attiva = true
		a.aggiorna()
		d.colpito.emit("muro",q.p)
		ok(q.rotto,"distacco "+q.tipo)
		d.scoppio(p)
		await process_frame
		ok(m.scavi.has(c*2+Vector2i.ONE+Vector2i.DOWN),"scavo")
		ok(a.crollo_cella(c,Vector2i.DOWN) and not a.crollo_cella(c,Vector2i.DOWN),"crollo unico")
		ok(m.walls==muri,"pianta intatta")
		if casa:
			ok(a.crollo_cella(Vector2i(9,7)),"libreria")
		else:
			ok(r.merce.frigo.size()==6,"quattro lavatrici e due distributori")
			d.colpito.emit("metallo",Vector3(14.5,m.G+0.36,15.5))
			ok(not r.merce.pozze.is_empty() and r.merce.pozze[0].p.y>m.G,"quota acqua")
			d.colpito.emit("muro",Vector3(6,m.G+0.69,0.16))
			ok(r.pezzi.any(func(x):return x.tipo=="vetro" and x.rotto),"bottiglia")
			ok(a.crollo_cella(Vector2i(19,9)) and not a.crollo_cella(Vector2i(17,8)),"ambulanza multicella")
			ok(a.crollo_cella(Vector2i(8,5)),"auto")
			ok(a.crollo_cella(Vector2i(16,0)),"scaffale")
		await process_frame
		d.pulisci()
		await process_frame
		ok(m.scavi.is_empty() and not q.rotto and r.schiacciati.is_empty(),"ripristino")
		scena.queue_free()
		await process_frame
	Ambiente.attiva = prima
	print("Errori ",errori)
	quit(1 if errori else 0)
