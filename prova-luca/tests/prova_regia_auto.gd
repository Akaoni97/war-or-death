extends SceneTree
class Banco extends Node3D:
	var map := Campo.new()
	var effetti := Vfx.new()
	var pieces := []
	var rig := preload("res://partita/camera.gd").new()
	var ui := CanvasLayer.new()
	var cover := ColorRect.new()
	var game := 1
	var battle := Node.new()
	var busy := false
	var decisivo := Node.new()
	var rete := false
	var mira := false
	var select_ring := MeshInstance3D.new()
	var azioni := 0
	func _online() -> bool: return rete
	func _mirando() -> bool: return mira
	func _unhandled_input(e: InputEvent) -> void:
		if e is InputEventKey or e is InputEventMouseButton: azioni += 1
class Campo extends Node:
	var dimensione := Vector2i(24,18)
	var _fog_goal := PackedFloat32Array()
class Vfx extends Node:
	signal pressione(pos: Vector3, chiusura: float)
class Operatore extends Node3D:
	var _corre := false
	var _rinculo := 0.0
	var _colpito := 0.0
class Speciale extends Node:
	var attivo := false

var p := Banco.new()
var r := p.rig
var d := r._regia
var tot := 0

func tasto(k: Key) -> void:
	var e := InputEventKey.new()
	e.keycode = k
	e.pressed = true
	root.push_input(e,true)

func verifica(ok: bool, msg: String) -> void:
	if not ok:
		printerr("FAIL ",msg)
		quit(1)
		assert(ok,msg)
	tot += 1

func _initialize() -> void: call_deferred("prova")

var auto := r._auto_reel
func tick(n: int) -> void:
	for i in n: r._process(1.0/60.0)
func prova() -> void:
	p.decisivo.free()
	p.decisivo = Speciale.new()
	root.add_child(p)
	for n in [p.battle,p.decisivo,p.select_ring,p.ui,p.map,p.effetti,p.rig]: p.add_child(n)
	p.ui.add_child(p.cover)
	p.cover.hide()
	p.map._fog_goal.resize(24*18)
	p.map._fog_goal.fill(1.0)
	p.map._fog_goal[0] = 0.0
	var soldato := Operatore.new()
	var altro := Operatore.new()
	for n in [soldato,altro]:
		p.add_child(n)
		p.pieces.append(n)
	soldato.position=Vector3(7,0,9)
	altro.position=Vector3(8,0,9)
	await process_frame
	r.set_process(false)
	var base := r.cam.transform
	var mouse := Input.mouse_mode
	var goal := r.goal
	p.rete = true
	verifica(not auto.avvia(r),"blocco online")
	p.rete = false
	tasto(KEY_F7)
	verifica(auto.attiva and p.ui.visible,"armata")
	verifica(p.effetti.pressione.get_connections().size()==1,"connessione")
	tick(2)
	verifica(base.is_equal_approx(r.cam.transform),"ferma")
	var e := InputEventMouseButton.new()
	e.button_index=MOUSE_BUTTON_LEFT
	e.pressed=true
	root.push_input(e,true)
	e.pressed=false
	root.push_input(e,true)
	verifica(p.azioni==1,"clic normale")
	soldato._corre=true
	p.busy=true
	tick(18)
	verifica(auto.scena=="run" and not p.ui.visible,"movimento")
	soldato.position.x+=1.0
	tick(14)
	verifica(auto.centro.x>7.5 and r.goal==goal,"segui senza alterare mira")
	altro._rinculo=1.0
	tick(1)
	verifica(auto.scena=="shot","priorita sparo")
	p.effetti.pressione.emit(Vector3(.5,0,.5),1.0)
	tick(1)
	verifica(auto.scena=="shot","esplosione nascosta")
	p.effetti.pressione.emit(Vector3(9,0,8),1.0)
	tick(22)
	verifica(auto.scena=="blast" and auto.campo>20.0,"campo largo")
	p.effetti.pressione.emit(Vector3(14,0,9),1.0)
	tick(1)
	verifica(auto._punto.x==9.0,"niente rimbalzo")
	altro._rinculo=0
	soldato._corre=false
	tick(125)
	verifica(p.ui.visible and auto.scena=="","recupero")
	altro._colpito=1.0
	tick(2)
	verifica(auto.scena=="hit","impatto")
	altro.hide()
	tick(1)
	verifica(p.ui.visible and auto.scena=="","nascosto")
	altro.show()
	altro.position=Vector3(.1,0,.1)
	tick(2)
	verifica(auto.scena=="","nebbia")
	soldato._corre=true
	tick(6)
	p.busy=false
	tick(1)
	verifica(p.ui.visible and p.select_ring.layers==1,"fine turno")
	verifica(Input.mouse_mode==mouse,"mouse ripristinato")
	tick(60)
	verifica(base.is_equal_approx(r.cam.transform),"posa ripristinata")
	p.busy=true
	tick(9)
	tasto(KEY_F7)
	verifica(not auto.attiva and p.ui.visible and base.is_equal_approx(r.cam.transform),"stop immediato")
	verifica(p.effetti.pressione.get_connections().is_empty(),"disconnessione")
	tasto(KEY_F7)
	tick(10)
	p.cover.show()
	tick(1)
	verifica(not auto.attiva and p.ui.visible,"schermata coperta")
	p.cover.hide()
	tasto(KEY_F7)
	tick(3)
	p.decisivo.attivo=true
	tick(1)
	verifica(not auto.attiva and not p.ui.visible,"priorita speciale")
	p.decisivo.attivo=false
	p.ui.show()
	p.select_ring.layers=1
	tasto(KEY_F7)
	tasto(KEY_F6)
	verifica(d.attiva and not auto.attiva,"passaggio manuale")
	tasto(KEY_F7)
	verifica(not d.attiva and auto.attiva,"ritorno auto")
	tick(6)
	r._notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	verifica(not auto.attiva and p.ui.visible,"focus")
	tasto(KEY_F7)
	tick(9)
	p.game+=1
	tick(1)
	verifica(not auto.attiva and p.ui.visible,"nuova partita")
	tasto(KEY_F7)
	tick(3)
	p.queue_free()
	await process_frame
	print("AUTO OK ",tot)
	quit()
