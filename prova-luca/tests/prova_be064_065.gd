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
	var m := MappaFavela.new()
	m.build_rules()
	scena.add_child(m)
	m.build_view()
	scena.add_child(scena.effetti)
	var a := AmbienteFavela.new()
	scena.add_child(a)
	a.prepara(m)
	var v = a._vento
	var d := scena.effetti.danni
	m._fog_goal.fill(1.0)
	ok(v.pannelli.size()==14 and v.tessuti==106,"due tettoie e tessuti")
	var p := Vector3(5.55,1.2,1.93)
	m._fog_goal.fill(0.0)
	d.scoppiato.emit(p)
	ok(v.staccate==0 and v._slot==0,"nebbia")
	m._fog_goal.fill(1.0)
	Ambiente.attiva = false
	a.aggiorna()
	d.scoppiato.emit(p)
	ok(v.staccate==0 and not v.is_processing(),"spento")
	Ambiente.attiva = true
	a.aggiorna()
	d.scoppiato.emit(Vector3(12,0,8))
	ok(v.staccate==0 and v._slot==1,"lontano")
	d.scoppio(p)
	ok(v.staccate>0 and v.staccate<128,"prima tettoia")
	var prima: int = v.staccate
	d.scoppiato.emit(Vector3(18.45,1.2,14.07))
	ok(v.staccate>=128 and v.staccate & 127 == prima,"seconda tettoia")
	ok(prima==28,"solo i tre pannelli centrali")
	d.scoppiato.emit(p)
	ok((v.staccate & 127)>prima,"secondo scoppio progressivo")
	for i in 12: d.scoppiato.emit(Vector3(12,0,8))
	ok(v._polvere.size()==4 and v._onde.size()==4,"limiti raffica")
	Ambiente.attiva = false
	a.aggiorna()
	ok(v.staccate!=0 and not v._polvere[0].visible,"stop senza ricostruire")
	d.pulisci()
	ok(v.staccate==0 and not v._polvere[0].visible,"ripristino")
	Ambiente.attiva = iniziale
	await create_timer(1.5).timeout
	scena.queue_free()
	await process_frame
	await process_frame
	print("BE064-065 ",prove," prove, errori ",errori)
	quit(1 if errori else 0)
