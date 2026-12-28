extends RefCounted
## F7 mantiene gli ordini normali. Solo la posa locale della camera e
## l'HUD cambiano durante le riprese. Nessun comando inviato alla partita.
var attiva := false
var scena := ""
var centro := Vector3.ZERO
var campo := 0.0
var _turno := -1
var _effetti: Node
var _p: Node
var _ultimo: Node3D
var _punto := Vector3.ZERO
var _durata := 0.0
var _blocco := 0.0
var _peso := 0.0
var _tempo := 0.0
var _alzo := 39.0
var _intervallo := 0.0
var _stato := {}
var _base := Transform3D.IDENTITY
var _applicata := false
var _nota: CanvasLayer

func _valida(r: Node3D) -> bool:
	if not is_instance_valid(_p) or not r.cam.current or _p.game != _turno: return false
	if not is_instance_valid(_p.ui) or not is_instance_valid(_p.cover) or _p.cover.visible or _p.battle == null: return false
	if _p.has_method("_online") and _p._online(): return false
	return not _speciale()

func _speciale() -> bool:
	return is_instance_valid(_p) and "decisivo" in _p and is_instance_valid(_p.decisivo) and _p.decisivo.attivo

func _visibile(pos: Vector3) -> bool:
	if not is_instance_valid(_p) or not is_instance_valid(_p.map): return false
	var m: Node = _p.map
	if not ("dimensione" in m and "_fog_goal" in m): return false
	var c := Vector2i(floori(pos.x),floori(pos.z))
	if not Rect2i(Vector2i.ZERO,m.dimensione).has_point(c): return false
	var i: int = c.y*m.dimensione.x+c.x
	return i < m._fog_goal.size() and m._fog_goal[i] > 0.5

func _avviso(r: Node3D, on: bool) -> void:
	_cancella()
	_nota = CanvasLayer.new()
	_nota.layer = 91
	r.add_child(_nota)
	var l := Label.new()
	l.text = "  AUTO   /   ON     •     F7  " if on else "  AUTO   /   OFF  "
	l.position = Vector2(30,26)
	l.add_theme_font_size_override("font_size",19)
	l.modulate = Color("ffc466")
	l.add_theme_color_override("font_outline_color",Color.BLACK)
	l.add_theme_constant_override("outline_size",6)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_nota.add_child(l)
	var tw := _nota.create_tween()
	tw.tween_interval(0.85)
	tw.tween_property(l,"modulate:a",0.0,0.22)
	tw.tween_callback(_nota.queue_free)

func _cancella() -> void:
	if is_instance_valid(_nota):
		_nota.hide()
		_nota.queue_free()
	_nota = null

func avvia(r: Node3D) -> bool:
	var p := r.get_parent()
	if not ("rig" in p and "game" in p and "pieces" in p and "ui" in p and "battle" in p and "cover" in p and "busy" in p and "map" in p and "effetti" in p): return false
	if p.rig != r or not is_instance_valid(p.ui) or not p.ui.visible: return false
	if p.has_method("_mirando") and p._mirando(): return false
	_turno = p.game
	_p = p
	if not _valida(r):
		_p = null
		return false
	_effetti = p.effetti
	if is_instance_valid(_effetti) and _effetti.has_signal("pressione") and not _effetti.is_connected("pressione",_scoppio):
		_effetti.connect("pressione",_scoppio)
	r._annulla()
	r._attesa = null
	attiva = true
	_intervallo = 0.0
	_avviso(r,true)
	return true

func _hud(off: bool) -> void:
	if not is_instance_valid(_p) or not is_instance_valid(_p.ui): return
	if off and _stato.is_empty() and _p.ui.visible:
		_stato.hud = true
		if Input.mouse_mode == Input.MOUSE_MODE_VISIBLE:
			_stato.mouse = Input.mouse_mode
			Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
		if "select_ring" in _p and is_instance_valid(_p.select_ring):
			_stato.ring = _p.select_ring.layers
			_p.select_ring.layers = 0
		_p.ui.hide()
		_cancella()
	elif not off and not _stato.is_empty():
		if _stato.has("mouse") and Input.mouse_mode == Input.MOUSE_MODE_HIDDEN: Input.mouse_mode = _stato.mouse
		if not _speciale():
			_p.ui.show()
			if _stato.has("ring") and is_instance_valid(_p.select_ring): _p.select_ring.layers = _stato.ring
		_stato.clear()

func _rilascia(r: Node3D) -> void:
	_hud(false)
	if _applicata and is_instance_valid(r.cam): r.cam.transform = _base
	_applicata = false
	_ultimo = null
	scena = ""
	_peso = 0.0
	_durata = 0.0
	_blocco = 0.0
	_tempo = 0.0
	_alzo = 39.0

func esci(r: Node3D) -> void:
	_cancella()
	if not attiva: return
	if is_instance_valid(_effetti) and _effetti.is_connected("pressione",_scoppio):
		_effetti.disconnect("pressione",_scoppio)
	_rilascia(r)
	attiva = false
	_effetti = null
	_p = null

func evento(r: Node3D, ev: InputEvent) -> bool:
	if ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode == KEY_F7:
		var focus := r.get_viewport().gui_get_focus_owner()
		if focus is LineEdit or focus is TextEdit: return false
		if attiva:
			esci(r)
			_avviso(r,false)
			return true
		if r._regia.attiva: r._regia.esci(r)
		return avvia(r)
	if ev is InputEventKey and ev.pressed and ev.keycode == KEY_F6: esci(r)
	if not attiva: return false
	if ev is InputEventKey and ev.pressed and ev.keycode == KEY_ESCAPE:
		esci(r)
		return false
	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		_rilascia(r)
	elif (ev is InputEventMouseButton and ev.pressed) or (ev is InputEventMouseMotion and ev.button_mask != 0):
		_rilascia(r)
		_intervallo = 1.0
	return false

func _scoppio(pos: Vector3, _chiusura: float) -> void:
	if not attiva or _intervallo > 0.0 or not is_instance_valid(_p) or not _p.busy or not _valida(_p.rig) or not _visibile(pos): return
	if scena == "blast" and _blocco > 0.0: return
	_punto = pos+Vector3.UP*0.32
	_ultimo = null
	scena = "blast"
	_durata = 1.55
	_blocco = 0.68

func _operatore() -> void:
	if scena == "blast" and _durata > 0.0: return
	var best: Node3D
	var valore := 0
	var tipo := ""
	for u in _p.pieces:
		if not is_instance_valid(u) or not u.is_visible_in_tree(): continue
		var grado := 0
		var azione := ""
		if "_rinculo" in u and u._rinculo > 0.0:
			grado = 40
			azione = "shot"
		elif "_colpito" in u and u._colpito > 0.0:
			grado = 30
			azione = "hit"
		elif "_corre" in u and u._corre:
			grado = 20
			azione = "run"
		if grado == 0 or not _visibile(u.position): continue
		if u == _ultimo: grado += 3
		if grado > valore:
			best = u
			valore = grado
			tipo = azione
	if best == null: return
	if _blocco > 0.0 and best != _ultimo and tipo != "shot": return
	if best != _ultimo: _blocco = 0.38
	_ultimo = best
	scena = tipo
	_punto = best.position + Vector3.UP*0.51
	_durata = 0.56 if tipo == "run" else 0.83

# Dopo _place: prende sempre come riferimento la posa normale del fotogramma.
func passo(r: Node3D, dt: float, manuale: bool) -> void:
	_applicata = false
	if not _valida(r):
		esci(r)
		return
	if "apertura" in _p and is_instance_valid(_p.apertura) and _p.apertura.attiva:   # la scena della cassa ha la sua camera e sta sull'HUD
		if scena != "" or _peso > 0.0: _rilascia(r)
		return
	if manuale: _intervallo = 1.0
	_intervallo = maxf(0.0,_intervallo-dt)
	if _intervallo > 0.0:
		_rilascia(r)
		return
	_durata = maxf(0.0,_durata-dt)
	_blocco = maxf(0.0,_blocco-dt)
	if _p.busy: _operatore()
	if scena != "" and (not _visibile(_punto) or (scena != "blast" and (not is_instance_valid(_ultimo) or not _ultimo.is_visible_in_tree() or not _visibile(_ultimo.position)))):
		_rilascia(r)
		return
	var vivo: bool = _p.busy and _durata > 0.0 and scena != ""
	_hud(vivo)
	if not vivo:
		scena = ""
		_ultimo = null
		_blocco = 0.0
		_peso *= exp(-8.0*dt)
		if _peso < 0.005:
			_rilascia(r)
			return
	else:
		if _peso == 0.0:
			centro = _punto
			campo = maxf(r.dist,15.0)
		_peso = lerpf(_peso,1.0,1.0-exp(-10.0*dt))
		_tempo += dt
		centro = centro.lerp(_punto,1.0-exp(-7.0*dt))
		var meta := 24.0 if scena=="blast" else (18.0 if scena=="shot" else 15.0)
		campo = lerpf(campo,meta,1.0-exp(-3.2*dt))
	_base = r.cam.transform
	var angolo := deg_to_rad(float(r.yaw)+sin(_tempo*0.55)*7.0)
	if vivo: _alzo = lerpf(_alzo,49.0 if scena=="blast" else 39.0,1.0-exp(-4.0*dt))
	var alzo := deg_to_rad(_alzo)
	var dir := Vector3.BACK.rotated(Vector3.RIGHT,-alzo).rotated(Vector3.UP,angolo)
	var posa := Transform3D(Basis.looking_at(-dir),centro-r.position+dir*campo)
	r.cam.transform = _base.interpolate_with(posa,_peso)
	_applicata = true
