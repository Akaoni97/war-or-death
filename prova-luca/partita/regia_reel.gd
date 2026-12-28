extends RefCounted
## BE Regia • camera locale. Non legge unita, non modifica round o tempo di gioco.
var attiva := false
var pulita := false
var guide := true
var viaggio := false
var auto_giro := false
var durata := 6.0
var tempo := 0.0
var a := {}
var b := {}
var _prima := {}
var _strato: CanvasLayer
var _cornice: Control
var _vel := Vector3.ZERO
var _rot := Vector2.ZERO
var _zoom := 0.0
var _avviso := ""
var _vita := 0.0

class Cornice extends Control:
	var testo := ""
	func area() -> Rect2:
		var w := minf(size.x, size.y * 9.0 / 16.0)
		var d := Vector2(w,w*16.0/9.0)
		return Rect2((size-d)*0.5,d)
	func _draw() -> void:
		var r := area()
		var velo := Color(0.01,0.02,0.03,0.6)
		var oro := Color("ffbf5d")
		for x in [0.0,r.end.x]:
			draw_rect(Rect2(x,0,r.position.x,size.y),velo)
		for y in [0.0,r.end.y]:
			draw_rect(Rect2(r.position.x,y,r.size.x,r.position.y),velo)
		draw_rect(r,oro,false,2.0)
		for i in [1,2]:
			var p := r.position + r.size*float(i)/3.0
			draw_line(Vector2(p.x,r.position.y),Vector2(p.x,r.end.y),Color(1,1,1,.21))
			draw_line(Vector2(r.position.x,p.y),Vector2(r.end.x,p.y),Color(1,1,1,.21))
		var font := ThemeDB.fallback_font
		var fs := clampi(int(size.x/82.0),12,22)
		var l := testo.split("\n")
		var base := size.y - (fs+8)*l.size()-22
		draw_rect(Rect2(10,base-8,minf(size.x-20,fs*26.0),size.y-base),Color(.02,.035,.04,.90))
		for i in l.size():
			draw_string(font,Vector2(21,base+fs+i*(fs+8)),l[i],HORIZONTAL_ALIGNMENT_LEFT,size.x-40,fs,oro if i==0 else Color.WHITE)

func _ok(r: Node3D) -> bool:
	var p := r.get_parent()
	if not is_instance_valid(p) or not ("rig" in p and "ui" in p and "cover" in p and "game" in p and "battle" in p): return false
	if p.rig != r or not is_instance_valid(p.ui) or not is_instance_valid(p.cover) or p.battle == null or p.cover.visible: return false
	if not r.cam.current or (p.has_method("_online") and p._online()): return false
	if "decisivo" in p and is_instance_valid(p.decisivo) and p.decisivo.attivo: return false
	if attiva and p.game != _prima.game: return false
	return true

func _stato(r: Node3D) -> Dictionary:
	return {"pos":r.position,"yaw":r.yaw,"pitch":r.pitch,"dist":r.dist}

func entra(r: Node3D) -> bool:
	if attiva or not _ok(r): return false
	var p := r.get_parent()
	if not p.ui.visible or (p.has_method("_mirando") and p._mirando()): return false
	if "apertura" in p and is_instance_valid(p.apertura) and p.apertura.attiva: return false   # la cassa sta gia muovendo la camera: al ritorno resterebbe zoomata
	var focus := r.get_viewport().gui_get_focus_owner()
	if focus is LineEdit or focus is TextEdit: return false
	_prima = _stato(r)
	_prima.merge({"goal":r.goal,"game":p.game,"mouse":Input.mouse_mode,"hud":p.ui.visible})
	if "select_ring" in p and is_instance_valid(p.select_ring): _prima.ring = p.select_ring.layers
	r._annulla()
	r._attesa = null
	r._scossa = 0.0
	r.goal = r.position
	r.dist = clampf(r.dist*1.22,10.0,90.0)
	r._place()
	attiva = true
	guide = true
	_strato = CanvasLayer.new()
	_strato.layer = 90
	r.add_child(_strato)
	_cornice = Cornice.new()
	_cornice.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_strato.add_child(_cornice)
	_cornice.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hud(r,true)
	_messaggio("9:16")
	return true

func _hud(r: Node3D, off: bool) -> void:
	pulita = off
	var p := r.get_parent()
	p.ui.visible = not off
	if _prima.has("ring") and is_instance_valid(p.select_ring):
		p.select_ring.layers = 0 if off else _prima.ring
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN if off and not guide else _prima.mouse

func _ferma() -> void:
	viaggio = false
	auto_giro = false
	_vel = Vector3.ZERO
	_rot = Vector2.ZERO
	_zoom = 0.0

func esci(r: Node3D) -> void:
	if not attiva: return
	attiva = false
	_ferma()
	var p := r.get_parent()
	if is_instance_valid(p):
		var speciale: bool = "decisivo" in p and is_instance_valid(p.decisivo) and p.decisivo.attivo
		if not speciale:
			if is_instance_valid(p.ui): p.ui.visible = _prima.hud
			if _prima.has("ring") and is_instance_valid(p.select_ring): p.select_ring.layers = _prima.ring
		if p.game == _prima.game:
			r.position = _prima.pos
			r.goal = _prima.goal
			r.dist = _prima.dist
			r.yaw = _prima.yaw
			r.pitch = _prima.pitch
			r._scossa = 0.0
			if r.cam.is_inside_tree(): r._place()
	Input.mouse_mode = _prima.mouse
	if is_instance_valid(_strato):
		_strato.hide()
		_strato.queue_free()
	a.clear()
	b.clear()
	_prima.clear()
	r._annulla()
	r._attesa = null

func _messaggio(t: String) -> void:
	_avviso = t
	_vita = 1.2
	_testo()

func _testo() -> void:
	var posto := ("A" if not a.is_empty() else "–") + " / " + ("B" if not b.is_empty() else "–")
	_cornice.testo = "REEL    /    %s    •    %d s    %s\n1   A      2   B      SPACE   A → B\nP   ORBIT      + / −   TIME\nH   HUD      G   9:16      ESC   EXIT" % [posto,int(durata),_avviso]
	_cornice.queue_redraw()

func _key(r: Node3D, k: Key) -> void:
	match k:
		KEY_ESCAPE, KEY_F6: esci(r)
		KEY_H: _hud(r,not pulita)
		KEY_G:
			guide = not guide
			_strato.visible = guide
			_hud(r,pulita)
		KEY_P:
			var avvia := not auto_giro
			_ferma()
			auto_giro = avvia
			tempo = 0.0
			_messaggio("ORBIT" if avvia else "STOP")
		KEY_1, KEY_2:
			_ferma()
			if k == KEY_1: a = _stato(r)
			else: b = _stato(r)
			_messaggio("A OK" if k == KEY_1 else "B OK")
		KEY_SPACE:
			if viaggio:
				_ferma()
				_messaggio("STOP")
			elif a.is_empty() or b.is_empty(): _messaggio("1 + 2 ?")
			else:
				_ferma()
				tempo = 0.0
				viaggio = true
				_interpola(r,0.0)
				r._place()
				_messaggio("A → B")
		KEY_PLUS, KEY_EQUAL, KEY_KP_ADD, KEY_MINUS, KEY_KP_SUBTRACT:
			if not viaggio:
				durata = clampf(durata + (-1.0 if k in [KEY_MINUS,KEY_KP_SUBTRACT] else 1.0),2.0,20.0)
				_messaggio("TIME")

func evento(r: Node3D, e: InputEvent) -> bool:
	if not attiva:
		if e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_F6:
			return entra(r)
		return false
	if not _ok(r):
		esci(r)
		return false
	if e is InputEventKey:
		if e.pressed and not e.echo: _key(r,e.keycode)
		return true
	if e is InputEventMouseButton and e.pressed:
		if e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			if viaggio or auto_giro: _ferma()
			_zoom = clampf(_zoom+(-0.09 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 0.09)*e.factor,-1.5,1.5)
	if e is InputEventMouseMotion:
		if e.button_mask & (MOUSE_BUTTON_MASK_LEFT | MOUSE_BUTTON_MASK_MIDDLE | MOUSE_BUTTON_MASK_RIGHT):
			if viaggio or auto_giro: _ferma()
			if e.button_mask & MOUSE_BUTTON_MASK_RIGHT:
				_rot += Vector2(-e.relative.x*.23,e.relative.y*.16)
			else:
				var scala: float = 2.0*r.dist*tan(deg_to_rad(r.cam.fov)*.5)/maxf(1.0,r.get_viewport().get_visible_rect().size.y)
				r._pan(Vector3(-e.relative.x,0,-e.relative.y/sin(deg_to_rad(r.pitch)))*scala)
	return e is InputEventMouse or e is InputEventScreenTouch or e is InputEventScreenDrag or e is InputEventJoypadButton

func _interpola(r: Node3D, x: float) -> void:
	var t := smoothstep(0.0,1.0,x)
	r.position = a.pos.lerp(b.pos,t)
	r.goal = r.position
	r.yaw = lerpf(a.yaw,a.yaw+wrapf(float(b.yaw-a.yaw),-180.0,180.0),t)
	r.pitch = lerpf(a.pitch,b.pitch,t)
	r.dist = exp(lerpf(log(a.dist),log(b.dist),t))

func passo(r: Node3D, dt: float) -> bool:
	if not _ok(r):
		esci(r)
		return false
	if _vita > 0.0:
		_vita -= dt
		if _vita <= 0.0:
			_avviso = ""
			_testo()
	var m := Vector3(r._k(KEY_D,KEY_RIGHT)-r._k(KEY_A,KEY_LEFT),0,r._k(KEY_S,KEY_DOWN)-r._k(KEY_W,KEY_UP))
	var y: float = r._k(KEY_Q,KEY_Q)-r._k(KEY_E,KEY_E)
	if (viaggio or auto_giro) and (m != Vector3.ZERO or y != 0.0): _ferma()
	if viaggio:
		tempo += dt
		_interpola(r,tempo/durata)
		if tempo >= durata:
			viaggio = false
			_messaggio("B")
	else:
		var sm := 1.0-exp(-9.0*dt)
		if auto_giro:
			tempo += dt
			r.yaw += dt*8.0*smoothstep(0.0,.75,tempo)
		var lento := .28 if Input.is_key_pressed(KEY_SHIFT) else 1.0
		_vel = _vel.lerp(m.normalized()*r.dist*.26*lento,sm)
		if _vel.length_squared()>.000001: r._pan(_vel*dt)
		r.yaw += y*38.0*dt*lento + _rot.x*sm
		r.pitch = clampf(r.pitch+_rot.y*sm,25,85)
		_rot *= 1.0-sm
		r.dist = clampf(r.dist*exp(_zoom*sm),3.5,90.0)
		_zoom *= 1.0-sm
		r.position = r.position.lerp(r.goal,sm)
	r._scossa = 0.0
	r._place()
	return true
