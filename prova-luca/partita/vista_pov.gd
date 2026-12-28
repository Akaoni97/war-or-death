class_name VistaPov
extends Node
## Dagli occhi dell'operatore, con l'arma imbracciata (Nicholas, 28/12/2026). F5 o il pulsante accanto alla valigetta. Solo vista: nessun ordine, niente di nuovo da vedere, e la partita non sa nemmeno che c'e.
## Le braccia e l'arma sono una seconda pedina attaccata alla camera, con gli stessi modelli; quella vera resta sul tavolo e fa solo ombra. Figlio di camera.gd.

const TASTO := KEY_F5
const CAMPO := 64.0
const MIRINO := 40.0
const CANNOCCHIALE := 15.0       # solo i fucili di precisione: si guarda dentro alla lente
const OCCHI := 0.10             # sopra l'attacco del collo, nel mondo
const SENS := 0.13
const LUCE := 1 << 14           # una luce piccola solo per le braccia e l'arma, cosi non sono mai nere
const ANCA := Vector3(0.125, -0.150, 0.045)    # dove sta il calcio dell'arma visto dagli occhi: destra, su, avanti
var attiva := false
var chi := -1
var mano: Pedina
var _r: CameraTavolo
var _p: Node
var _partita := 0
var _yaw := 0.0
var _pitch := 0.0
var _mira := 0.0                # 0 = al fianco, 1 = guarda lungo la canna
var _mira_si := false
var _sbanda := Vector2.ZERO     # l'arma resta un poco indietro quando si gira la testa
var _ore := 0.0
var _passo := 0.0
var _prima := {}
var _ombre: Array = []          # [cosa, com'era]
var _via: Array = []            # quello che ricorda il tavolo: lettere, carta sotto la mappa, piedistalli. [cosa, i suoi strati]
var _cielo: MeshInstance3D
var _strato: CanvasLayer
var _hud: PovHud
var _bottone: Button


func _ready() -> void: _r = get_parent(); process_priority = 10


func _partita_qui() -> bool:
	_p = _r.get_parent()
	for k in ["rig", "ui", "cover", "game", "battle", "pieces", "selected", "viewer", "map"]: if _p == null or not k in _p: return false
	return _p.rig == _r and is_instance_valid(_p.ui)


## Ha senso adesso? Non sopra a un menu, a una cassa che si apre o al colpo decisivo.
func _si_puo() -> bool:
	if not _partita_qui() or _p.battle == null or _p.cover.visible or not _r.cam.is_inside_tree() or not _r.cam.current: return false
	if "decisivo" in _p and _p.decisivo.attivo or "apertura" in _p and _p.apertura.attiva: return false
	for k in ["storia", "mercato"]: if k in _p and _p.get(k) is Control and _p.get(k).is_visible_in_tree(): return false   # le pagine dei pacchetti zombie
	return not (_r._regia.attiva or _p.has_method("_mirando") and _p._mirando())


## In piedi, della squadra di chi guarda, gia sul tavolo.
func _buono(id: int) -> bool:
	if id < 0 or id >= _p.pieces.size() or not (_p.pieces[id] is Pedina): return false
	var u: Unit = _p.battle.get_unit(id); var q: Pedina = _p.pieces[id]
	return u != null and u.is_alive() and u.team == _p.viewer and q.visible and q.posa != "morto" and q.arma.mesh != null


func entra() -> bool:
	if attiva or not _si_puo() or not _p.ui.visible or not _buono(_p.selected): return false
	_prima = {fov = _r.cam.fov, near = _r.cam.near, mouse = Input.mouse_mode, ring = _p.select_ring.layers}; _partita = _p.game
	_r._auto_reel.esci(_r); _r._annulla(); _r._attesa = null; attiva = true; _p.ui.visible = false; _p.select_ring.layers = 0; _r.cam.near = 0.02; _r.cam.fov = CAMPO; _p.map.senza_segni = true; _p.map.set_marks({}); _senza_tavolo()
	_strato = CanvasLayer.new(); _strato.layer = 60; add_child(_strato); _hud = PovHud.new(); _hud.vista = self; _strato.add_child(_hud); _hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_cielo = MeshInstance3D.new(); var s := SphereMesh.new(); s.radius = 90.0; s.height = 180.0; s.radial_segments = 32; s.rings = 16; _cielo.mesh = s; _cielo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ShaderMaterial.new(); m.shader = preload("res://effetti/cielo_pov.gdshader"); m.render_priority = -100; _cielo.material_override = m; _r.cam.add_child(_cielo); _cielo.top_level = true
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED; _veste(_p.selected); return true


func esci() -> void:
	if not attiva: return
	attiva = false; _spoglia(); Input.mouse_mode = _prima.mouse
	for o in _via: if is_instance_valid(o[0]): o[0].layers = o[1]
	_via.clear()
	for n in [_strato, _cielo]: if is_instance_valid(n): n.queue_free()
	if is_instance_valid(_r.cam): _r.cam.fov = _prima.fov; _r.cam.near = _prima.near
	if is_instance_valid(_p) and is_instance_valid(_p.ui):
		if not ("decisivo" in _p and _p.decisivo.attivo): _p.ui.visible = true; _p.select_ring.layers = _prima.ring
		if is_instance_valid(_p.map): _p.map.senza_segni = false; _p._refresh()
	if _r.cam.is_inside_tree(): _r._place()


func _senza_tavolo() -> void:
	var cose: Array = _p.map.get_children().filter(func(n: Node) -> bool: return n is Label3D and is_equal_approx(n.rotation_degrees.x, -90.0) or n is MeshInstance3D and n.mesh is PlaneMesh and n.mesh.size.x > 100.0)
	for x in _p.pieces: if x is Pedina: cose.append_array([x.ring, x._base])
	for n: VisualInstance3D in cose: _via.append([n, n.layers]); n.layers = 0


## Passa negli occhi di un altro.
func _veste(id: int) -> void:
	_spoglia(); chi = id; var q: Pedina = _p.pieces[id]; var u: Unit = _p.battle.get_unit(id)
	mano = Pedina.new(); _r.cam.add_child(mano); var m: Material = q.fig.material_override.duplicate(); mano.setup(u, m, Mappa.BLUE); _da_vicino(m); mano.prendi(q.arma.nome); mano.raffica = q.raffica; mano.grosso = q.grosso
	for n in [mano.ring, mano._base]: n.visible = false
	if mano._dorso != null: mano._dorso.visible = false
	if mano.kit != null: mano.kit.visible = false
	mano.ossa.set_bone_pose_scale(Scheletro.HEAD, Vector3.ONE * 0.001); mano.fig.position = Vector3.ZERO; mano._yaw = PI; mano._yaw_meta = PI; mano._orienta()
	for g in mano.find_children("*", "GeometryInstance3D", true, false): g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; g.extra_cull_margin = 4.0; g.layers = 1 | LUCE
	var l := OmniLight3D.new(); l.light_cull_mask = LUCE; l.light_color = Color(0.86, 0.92, 1.0); l.light_energy = 0.55; l.omni_range = 2.2; l.shadow_enabled = false; l.position = Vector3(-0.35, 0.45, 0.15); mano.add_child(l)
	mano.pose("aim"); mano._mira_da = -1.0
	for g in q.find_children("*", "GeometryInstance3D", true, false):   # quella vera fa solo ombra
		if g == q.ring or g == q._base: continue
		_ombre.append([g, g.cast_shadow, g.layers])
		if g.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF: g.layers = 0
		else: g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	_yaw = _dove_guarda(q); _pitch = -4.0; _mira = 0.0; _mira_si = false; _sbanda = Vector2(0, 60); _hud.queue_redraw(); _segui(0.0)


func _spoglia() -> void:
	for o in _ombre: if is_instance_valid(o[0]): o[0].cast_shadow = o[1]; o[0].layers = o[2]
	_ombre.clear(); if is_instance_valid(mano): mano.queue_free()
	mano = null; chi = -1


## Il materiale del soldato, senza il filo scuro e senza la nebbia della mappa, e schiacciato verso l'occhio: la canna non entra nei muri.
static var _stoffa: Shader
func _da_vicino(m: Material) -> void:
	if not (m is ShaderMaterial): return
	if _stoffa == null: _stoffa = Shader.new(); _stoffa.code = Pedina.STOFFA.code.replace("void vertex() {", "void vertex() { Z_CLIP_SCALE = 0.12;")
	m.shader = _stoffa; m.next_pass = null; m.set_shader_parameter("fog_on", 0.0)


## Il nemico piu vicino che ha in linea; se no la parte piu aperta, meglio se verso il mezzo della mappa.
func _dove_guarda(q: Pedina) -> float:
	var meglio := INF; var a := 0.0
	for x in _p.pieces:
		var u: Unit = _p.battle.get_unit(x.unit_id)
		if u == null or u.team == _p.viewer or not u.is_alive() or not x.visible or not _p.map.board.has_line_of_sight(q.cell, u.cell): continue
		var v: Vector3 = x.position - q.position
		if v.length() < meglio: meglio = v.length(); a = atan2(v.x, v.z)
	if meglio < INF: return a
	var centro := Vector2(_p.map.dimensione) / 2.0 - Vector2(q.cell); var d := q.verso; var voto := -INF
	for e: Vector2i in Board.DIRS:
		var x := minf(_vuoto(q.cell, e), 6) + 3.0 * centro.normalized().dot(Vector2(e)) + (1.0 if e == q.verso else 0.0)
		if x > voto: voto = x; d = e
	return atan2(d.x, d.y)


func _vuoto(da: Vector2i, d: Vector2i) -> int:
	var b: Board = _p.map.board; var n := 0
	if d == Vector2i.ZERO: return 0
	while n < 8 and b.in_bounds(da + d) and b.is_walkable(da + d) and not (b is TavolaCarte and (b as TavolaCarte).has_wall(da, da + d)): da += d; n += 1
	return n


func _altro(verso: int) -> void:
	var n: int = _p.pieces.size()
	for k in range(1, n + 1):
		var id := posmod(chi + k * verso, n)
		if not _buono(id): continue
		if id != chi: _veste(id)
		if _p._my_turn() and _p.selected != id: _p._select(id)
		return


func _process(dt: float) -> void:
	_pulsante()
	if not attiva: return
	if not is_instance_valid(_p) or _p.game != _partita or not _si_puo() or not _buono(chi): esci(); return
	if mano.arma.nome != _p.pieces[chi].arma.nome: _veste(chi)
	_segui(dt)


func _segui(dt: float) -> void:
	var q: Pedina = _p.pieces[chi]; _ore += dt; var corre := q._corre; _passo = move_toward(_passo, float(corre), dt * 6.0); var sm := 1.0 - exp(-12.0 * dt)
	_mira = lerpf(_mira, float(_mira_si and not corre), sm); _sbanda *= 1.0 - 1.0 / (1.0 + 0.09 / maxf(dt, 0.0001)); var c := _r.cam
	if q._mira_da >= 0.0 and mano._mira_da < 0.0 and q._spari < q.raffica[0]: mano._mira_da = q._mira_da; mano._spari = q._spari   # se spara lui, rincula questa
	var alto: float = (q.ossa.get_bone_pose_position(Scheletro.HEAD).y * q._size) + OCCHI + sin(q._fase * TAU * 2.0) * 0.018 * _passo; var via := Basis.from_euler(Vector3(deg_to_rad(_pitch), _yaw + PI, 0)); var s := _r._scossa * _r._scossa * 0.04
	c.global_transform = Transform3D(via, q.global_position + Vector3(0, alto, 0) + via * Vector3(randf_range(-s, s), randf_range(-s, s), 0)); c.fov = CANNOCCHIALE if in_lente() else lerpf(CAMPO, MIRINO, _mira); mano.visible = not in_lente(); _cielo.global_transform = Transform3D(Basis.IDENTITY, c.global_position)
	# l'arma: calcio al suo posto rispetto agli occhi, respiro, passo, ritardo
	var w := mano.fig.basis * mano.ossa.get_bone_pose_position(Scheletro.ARMA); var al_centro := Vector3(0.0, -_cima() - 0.016, 0.09); var a := ANCA.lerp(al_centro, _mira); var f := 1.0 - 0.75 * _mira
	a += Vector3(sin(_ore * 0.9) * 0.0022, sin(_ore * 1.8) * 0.0028, 0) * f + Vector3(sin(q._fase * TAU) * 0.012, -absf(cos(q._fase * TAU)) * 0.014, 0) * _passo
	mano.rotation = Vector3(deg_to_rad(-_sbanda.y * 0.22 - 7.0 * _passo), deg_to_rad(_sbanda.x * 0.22), deg_to_rad(_sbanda.x * 0.15)) * f; mano.position = Vector3(a.x, a.y, -a.z) - mano.basis * w


func in_lente() -> bool: return _mira > 0.9 and mano.voce.classe == Armeria.Classe.PRECISIONE


## Quanto sporge l'arma sopra il calcio, ottica compresa.
func _cima() -> float: var b := mano.arma.mesh.get_aabb(); return b.end.y * mano._size


func _input(e: InputEvent) -> void:
	if not attiva:
		if e is InputEventKey and e.pressed and not e.echo and e.keycode == TASTO and not (get_viewport().gui_get_focus_owner() is LineEdit) and entra(): get_viewport().set_input_as_handled()
		return
	if e is InputEventMouseMotion:
		var k := SENS * (0.22 if in_lente() else lerpf(1.0, 0.5, _mira)); _yaw = wrapf(_yaw - deg_to_rad(e.relative.x * k), -PI, PI); _pitch = clampf(_pitch - e.relative.y * k, -55.0, 50.0); _sbanda = (_sbanda + e.relative * Vector2(1, 1) * 0.25).limit_length(26.0)
	elif e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_RIGHT: _mira_si = e.pressed
		elif e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]: _altro(1 if e.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1)
	elif e is InputEventKey and e.pressed and not e.echo:
		if e.keycode in [TASTO, KEY_ESCAPE]: esci()
		elif e.keycode == KEY_TAB: _altro(-1 if e.shift_pressed else 1)
	get_viewport().set_input_as_handled()


func _notification(w: int) -> void: if w in [NOTIFICATION_WM_WINDOW_FOCUS_OUT, NOTIFICATION_APPLICATION_FOCUS_OUT]: esci()
func _exit_tree() -> void:
	if attiva: Input.mouse_mode = _prima.mouse; attiva = false


# --- il pulsante sul tavolo, a destra della valigetta chiusa

func _pulsante() -> void:
	if _bottone == null:
		if not _partita_qui() or not "vestito" in _p or _p.vestito == null: return
		_bottone = PovHud.bottone(_p.vestito); _p.ui.add_child(_bottone); _p.ui.move_child(_bottone, _p.vestito.get_index() + 1); _bottone.pressed.connect(entra)
	var v: ValigettaHud = _p.vestito.valigia; _bottone.visible = not attiva and v != null and not _p.cover.visible and v.si_vede() and not v.aperta and _buono(_p.selected)
	if _bottone.visible: var r := v.chiusa(); VestitoHud._posa(_bottone, Rect2(r.end.x + 8, r.end.y - 64, 74, 64))
