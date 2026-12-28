class_name CameraTavolo
extends Node3D
## WASD o frecce o trascinamento sinistro (non da una casella dove si puo andare: li si sceglie dove guardare) o centrale spostano, Q/E o tasto destro ruotano, rotella zoom.
var cam := Camera3D.new()
var dist := 26.0
var yaw := -28.0
var pitch := 52.0
var goal := Vector3(6, 0, 9)
var limiti := Vector2(24, 18)   # dimensione della mappa, la imposta la partita
var _scossa := 0.0
var _auto_reel := preload("res://partita/regia_auto.gd").new()
var _regia := preload("res://partita/regia_reel.gd").new()
var pov := VistaPov.new()   # dagli occhi dell'operatore, F5 (vista_pov.gd): finche e attiva la camera la muove lei

func _ready() -> void:
	cam.fov = 28; add_child(cam); position = goal; _place(); add_child(pov)

## Scuote la vista. 0.1 uno sparo, 1 una granata: le scosse non si sommano, vince la piu forte.
func scossa(forza: float) -> void: _scossa = maxf(_scossa, forza)

func look(p: Vector3) -> void:
	if not _regia.attiva: goal = p

func _process(dt: float) -> void:
	if pov.attiva: _scossa = move_toward(_scossa, 0.0, dt * 2.4); return
	if _regia.attiva and _regia.passo(self, dt): return
	var m := Vector3(_k(KEY_D, KEY_RIGHT) - _k(KEY_A, KEY_LEFT), 0, _k(KEY_S, KEY_DOWN) - _k(KEY_W, KEY_UP))
	if m != Vector3.ZERO: _pan(m.normalized() * dist * 0.5 * dt)
	yaw += (_k(KEY_Q, KEY_Q) - _k(KEY_E, KEY_E)) * 90.0 * dt
	position = position.lerp(goal, 1.0 - exp(-8.0 * dt)); _scossa = move_toward(_scossa, 0.0, dt * 2.4); _place()
	if _auto_reel.attiva: _auto_reel.passo(self,dt,m != Vector3.ZERO or _k(KEY_Q,KEY_E)>0.0)

func _k(a: Key, b: Key) -> float: return float(Input.is_physical_key_pressed(a) or Input.is_physical_key_pressed(b))

func _pan(v: Vector3) -> void:
	goal += v.rotated(Vector3.UP, deg_to_rad(yaw)); goal = goal.clamp(Vector3(0, 0, 0), Vector3(limiti.x, 0, limiti.y))

func _place() -> void:
	var d := Vector3(0, 0, 1).rotated(Vector3.RIGHT, -deg_to_rad(pitch)).rotated(Vector3.UP, deg_to_rad(yaw))
	cam.position = d * dist; cam.basis = Basis.looking_at(-d)
	if _scossa > 0: var k := _scossa * _scossa * dist * 0.012 + _scossa * 0.03; cam.position += cam.basis.x * randf_range(-k, k) + cam.basis.y * randf_range(-k, k)

# Il figlio riceve _unhandled_input prima della partita. I controlli HUD hanno
# gia consumato le pressioni sui pulsanti. Solo un clic confermato arriva al gioco.
const SOGLIA := 6.0
var _pressione: InputEventMouseButton
var _trascina := false
var _prima := Vector2.ZERO
var _partita: Node
var _turno := 0
var _valido := false

# Zoom prospettico sul punto del tavolo sotto il cursore.
func _zoom(p: Vector2, fattore: float) -> void:
	var nuova := clampf(dist * fattore, 3.5, 90.0)
	if is_equal_approx(nuova, dist): return
	var piano := Plane(Vector3.UP, position.y)
	var punto: Variant = piano.intersects_ray(cam.project_ray_origin(p), cam.project_ray_normal(p))
	if punto != null:
		var centro := Vector3(punto).lerp(position, nuova / dist)
		goal = centro.clamp(Vector3.ZERO, Vector3(limiti.x, maxf(0.0, position.y), limiti.y))
		position = goal
	dist = nuova
	_place()

# Solo sui compagni attendiamo il secondo clic: il primo potrebbe usare una carta.
var _attesa: InputEventMouseButton
var _id := -1

func _operatore(p: Vector2) -> int:
	if not _partita.has_method("_mine") or _partita.battle == null: return -1
	var id: int = _partita._mine(_partita._pick(p))
	if id < 0 or id >= _partita.pieces.size() or not _partita.pieces[id].visible: return -1
	return id

func _conferma(e: InputEventMouseButton) -> void:
	var id := _operatore(e.position)
	if id < 0:
		_attesa = null
		_partita._unhandled_input(e)
		return
	if _attesa != null and id == _id and (e.double_click or e.position.distance_to(_attesa.position) <= 8.0):
		_attesa = null
		look(_partita.pieces[id].position + Vector3.UP * 0.45)
		return
	_attesa = e
	_id = id
	var numero: int = _partita.game
	await get_tree().create_timer(0.30).timeout
	if _attesa != e: return
	if _pressione != null: _attesa = null; return
	_attesa = null
	if numero != _partita.game or _partita.busy or _partita.cover.visible: return
	if _operatore(e.position) == id: _partita._unhandled_input(e)

func _annulla() -> void:
	_pressione = null
	_trascina = false

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_auto_reel.esci(self)
		if _regia.attiva: _regia.esci(self)
		_attesa = null
		_annulla()
		if is_instance_valid(_partita) and _partita.has_method("mira_via"): _partita.mira_via()

func _exit_tree() -> void:
	_auto_reel.esci(self)
	if _regia.attiva: _regia.esci(self)

func _input(ev: InputEvent) -> void:
	if _auto_reel.evento(self,ev) or _regia.evento(self, ev):
		get_viewport().set_input_as_handled()
		return
	# chi sta scegliendo da che parte guardare tiene lui il mouse (partita_mira.gd)
	if is_instance_valid(_partita) and _partita.has_method("mira_evento") and _partita.mira_evento(ev): get_viewport().set_input_as_handled(); return
	if ev is InputEventKey and ev.pressed: _attesa = null
	if ev is InputEventMouseButton and ev.pressed and _attesa != null:
		if ev.button_index != MOUSE_BUTTON_LEFT: _attesa = null
		else: _verifica_hud.call_deferred(_attesa)
	if _pressione == null: return
	if ev is InputEventKey and ev.pressed and ev.keycode == KEY_ESCAPE:
		_annulla()
	elif ev is InputEventMouseButton:
		if ev.button_index == MOUSE_BUTTON_LEFT and not ev.pressed:
			# Anche se il rilascio viene consumato da un Control.
			_fine_gui.call_deferred(_pressione)
		elif ev.pressed: _annulla()
	elif ev is InputEventMouseMotion:
		if not (ev.button_mask & MOUSE_BUTTON_MASK_LEFT) or ev.button_mask & (MOUSE_BUTTON_MASK_RIGHT | MOUSE_BUTTON_MASK_MIDDLE):
			_annulla()
		else:
			_sposta(ev.position)
			if _trascina: get_viewport().set_input_as_handled()

func _verifica_hud(e: InputEventMouseButton) -> void:
	if _attesa == e and _pressione == null: _attesa = null

func _fine_gui(inizio: InputEventMouseButton) -> void:
	if _pressione == inizio: _annulla()

func _sposta(p: Vector2) -> void:
	if _partita.game != _turno or _partita.cover.visible:
		_annulla()
		return
	if not _trascina and p.distance_squared_to(_prima) < SOGLIA * SOGLIA: return
	_attesa = null
	_trascina = true
	var piano := Plane(Vector3.UP, 0)
	var a: Variant = piano.intersects_ray(cam.project_ray_origin(_prima),cam.project_ray_normal(_prima))
	var b: Variant = piano.intersects_ray(cam.project_ray_origin(p),cam.project_ray_normal(p))
	_prima = p
	if a == null or b == null: return
	goal = (position + Vector3(a - b)).clamp(Vector3.ZERO,Vector3(limiti.x,0,limiti.y))
	position = goal

func _unhandled_input(ev: InputEvent) -> void:
	if _regia.attiva: return
	if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
		if ev.pressed:
			var padre := get_parent()
			if not ("rig" in padre and padre.rig == self and "battle" in padre and "cover" in padre and "game" in padre and "busy" in padre): return
			if padre.battle == null or padre.cover.visible: return
			_partita = padre
			_turno = padre.game
			if padre.has_method("mira_inizia") and padre.mira_inizia(ev): get_viewport().set_input_as_handled(); return
			_valido = not padre.busy
			_pressione = ev.duplicate()
			_prima = ev.position
			_trascina = false
			get_viewport().set_input_as_handled()
		elif _pressione != null:
			get_viewport().set_input_as_handled()
			if ev.canceled: _annulla(); return
			_sposta(ev.position)
			var clic := _pressione
			var invia: bool = clic != null and not _trascina and _valido and not _partita.busy and not _partita.cover.visible
			_annulla()
			if invia: _conferma(clic)
		return
	if ev is InputEventMouseButton and ev.pressed:
		if ev.button_index == MOUSE_BUTTON_WHEEL_UP: _zoom(ev.position, 0.9)
		elif ev.button_index == MOUSE_BUTTON_WHEEL_DOWN: _zoom(ev.position, 1.0 / 0.9)
	elif ev is InputEventMouseMotion:
		if ev.button_mask & MOUSE_BUTTON_MASK_RIGHT: yaw -= ev.relative.x * 0.3; pitch = clampf(pitch + ev.relative.y * 0.2, 25, 85)
		elif ev.button_mask & MOUSE_BUTTON_MASK_MIDDLE: _pan(Vector3(-ev.relative.x, 0, -ev.relative.y) * dist * 0.0009)
