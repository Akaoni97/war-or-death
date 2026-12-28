extends SceneTree
class Banco extends Node3D:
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

func prova() -> void:
	p.decisivo.free()
	p.decisivo = Speciale.new()
	root.add_child(p)
	p.add_child(p.battle)
	p.add_child(p.decisivo)
	p.add_child(p.select_ring)
	p.add_child(p.ui)
	p.ui.add_child(p.cover)
	p.cover.hide()
	p.add_child(r)
	await process_frame
	r.set_process(false)
	var pos := r.position
	var goal := r.goal
	var dist := r.dist
	var yaw := r.yaw
	var pitch := r.pitch
	var mouse := Input.mouse_mode
	verifica(r.cam.current,"camera")
	p.rete = true
	verifica(not d.entra(r),"online")
	p.rete = false
	p.mira = true
	verifica(not d.entra(r),"mira")
	p.mira = false
	p.cover.show()
	verifica(not d.entra(r),"pausa")
	p.cover.hide()
	r._attesa = InputEventMouseButton.new()
	tasto(KEY_F6)
	verifica(d.attiva and d.guide and not p.ui.visible and p.select_ring.layers == 0,"ingresso")
	verifica(r._attesa == null and r.dist > dist,"clic in sospeso e apertura")
	await process_frame
	var rect: Rect2 = d._cornice.area()
	verifica(rect.size.y > 0 and is_equal_approx(rect.size.aspect(),9.0/16.0),"guida verticale")
	tasto(KEY_H)
	verifica(p.ui.visible and p.select_ring.layers==1,"HUD")
	tasto(KEY_H)
	tasto(KEY_G)
	verifica(not p.ui.visible and not d._strato.visible,"pulita")
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	e.position = Vector2(225,200)
	root.push_input(e,true)
	e.pressed = false
	root.push_input(e,true)
	verifica(p.azioni==0 and r._pressione==null,"blocca ordini")
	e.button_index = MOUSE_BUTTON_WHEEL_UP
	e.factor = 1.0
	e.pressed = true
	root.push_input(e,true)
	d.passo(r,.4)
	verifica(r.dist<dist*1.22,"zoom")
	r.yaw = 170
	tasto(KEY_1)
	r.position = Vector3(15,0,9)
	r.goal = r.position
	r.dist = 42
	r.yaw = -170
	tasto(KEY_2)
	tasto(KEY_SPACE)
	verifica(d.viaggio and r.position.is_equal_approx(pos),"partenza")
	r.look(Vector3.ZERO)
	d.passo(r,3.0)
	verifica(is_equal_approx(r.yaw,180.0) and r.position.is_equal_approx(Vector3(10.5,0,9)),"arco breve")
	d.passo(r,3.0)
	verifica(not d.viaggio and is_equal_approx(r.dist,42.0) and r.position.is_equal_approx(Vector3(15,0,9)),"fine")
	for i in 30: tasto(KEY_MINUS)
	verifica(d.durata==2,"tempo minimo")
	for i in 30: tasto(KEY_EQUAL)
	verifica(d.durata==20,"tempo massimo")
	tasto(KEY_P)
	var y := r.yaw
	d.passo(r,1)
	verifica(d.auto_giro and r.yaw>y,"orbita")
	tasto(KEY_ESCAPE)
	verifica(not d.attiva and p.ui.visible and Input.mouse_mode==mouse,"uscita")
	verifica(r.goal==goal and r.position==pos and r.pitch==pitch and r.yaw==yaw and r.dist==dist,"ripristino")
	verifica(p.azioni==0,"nessuna azione")
	tasto(KEY_F6)
	p.cover.show()
	r._process(0.01)
	verifica(not d.attiva and p.ui.visible,"pausa durante regia")
	p.cover.hide()
	tasto(KEY_F6)
	p.decisivo.attivo = true
	r._process(0.01)
	verifica(not d.attiva and not p.ui.visible,"priorita decisivo")
	p.decisivo.attivo = false
	p.ui.show()
	p.select_ring.layers=1
	tasto(KEY_F6)
	r._notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	verifica(not d.attiva and p.ui.visible,"perdita focus")
	for j in 10:
		tasto(KEY_F6)
		tasto(KEY_F6)
	await process_frame
	verifica(r.get_child_count()==2,"pulizia")   # la camera e la vista POV (partita/vista_pov.gd): la regia non lascia niente
	tasto(KEY_F6)
	p.queue_free()
	await process_frame
	print("REGIA OK ",tot)
	quit()

