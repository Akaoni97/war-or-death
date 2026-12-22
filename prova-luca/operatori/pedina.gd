class_name Pedina
extends Node3D
## Un operatore sul tavolo. Ogni ruolo ha il suo modello (strumenti/ruoli.py), mosso da uno scheletro (scheletro.gd).
## Chi lo usa chiama pose(), face(), step(), rest(), die(): qui si passa da una posa all'altra senza scatti.
const SCALE := 0.70
const FILES := {Unit.Role.ASSAULT: "assalto", Unit.Role.MEDIC: "medico", Unit.Role.HEAVY: "pesante", Unit.Role.SNIPER: "cecchino", Unit.Role.ENGINEER: "genio"}
## Il Pesante e un po' piu grosso: si riconosce anche da lontano.
const SIZE := {Unit.Role.HEAVY: 1.08}
const T_CASELLA := 0.24
## Quando partono i colpi dopo pose("aim"): gli stessi tempi di partita.gd, cosi il rinculo cade sul lampo.
const MIRA := 0.35
## Raffica di ogni ruolo: quanti colpi e ogni quanti secondi. Solo scena: il danno lo decide battle.gd.
const RAFFICA := {Unit.Role.ASSAULT: [3, 0.09], Unit.Role.MEDIC: [2, 0.12], Unit.Role.HEAVY: [6, 0.08], Unit.Role.SNIPER: [1, 0.12], Unit.Role.ENGINEER: [3, 0.1]}
const GROSSO := {Unit.Role.HEAVY: 1.35, Unit.Role.SNIPER: 1.7}   # vampa e rinculo
var raffica: Array = [3, 0.09]
var grosso := 1.0
var unit_id: int
var cell: Vector2i
## Se scende e l'operatore e vivo, accusa il colpo.
var hp := Unit.MAX_HP:
	set(v):
		if v < hp and v > 0 and _vivo(): _colpito = 1.0; set_process(true)
		hp = v
var fig := MeshInstance3D.new()
var ring := MeshInstance3D.new()
var ossa := Scheletro.new()
var posa := "ready"   # ultima posa chiesta
var _size := SCALE
var _pose := {}
var _ora: Scheletro.Posa     # posa di adesso, senza corsa ne scosse
var _da: Scheletro.Posa
var _a: Scheletro.Posa
var _t := 1.0
var _dur := 0.2
var _yaw := 0.0
var _yaw_meta := 0.0
var _pitch := 0.0
var _corre := false
var _corsa := 0.0            # quanto si vede la corsa, da 0 a 1
var _fase := 0.0
var _attesa := 0.0
var _colpito := 0.0
var _rinculo := 0.0
var _mira_da := -1.0
var _spari := 0
var _cade := false

func setup(u: Unit, mat: Material, col: Color) -> void:
	unit_id = u.id; cell = u.cell; position = Mappa.at(cell)
	raffica = RAFFICA[u.role]; grosso = GROSSO.get(u.role, 1.0)
	_size = SCALE * SIZE.get(u.role, 1.0)
	fig.mesh = load("res://operatori/modelli/%s_m.res" % FILES[u.role]); ossa.prepara(fig.mesh.get_meta("giunti")); fig.add_child(ossa)
	fig.skin = ossa.create_skin_from_rest_transforms(); fig.skeleton = fig.get_path_to(ossa)
	if mat is ShaderMaterial: mat.set_shader_parameter("ossa", 1.0)
	fig.material_override = mat; fig.position.y = 0.05; add_child(fig)
	_pose = {ready = Scheletro.riposo(), aim = ossa.mira(), kneel = ossa.ginocchio()}
	_ora = _pose.ready; _a = _ora; _da = _ora; ossa.applica(_ora)
	var b := MeshInstance3D.new(); var c := CylinderMesh.new(); c.top_radius = 0.36; c.bottom_radius = 0.39; c.height = 0.05; c.radial_segments = 32; b.mesh = c; b.position.y = 0.025
	var bm := StandardMaterial3D.new(); bm.albedo_color = Color(0.03, 0.032, 0.036); bm.roughness = 0.4; b.material_override = bm; add_child(b)
	var t := TorusMesh.new(); t.inner_radius = 0.365; t.outer_radius = 0.41; t.rings = 32; t.ring_segments = 6; ring.mesh = t; ring.position.y = 0.03; ring.scale.y = 0.6; ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; ring.material_override = glow(col, 1.6); add_child(ring)
	face(Vector2i(1, 0) if u.team == 0 else Vector2i(-1, 0)); _yaw = _yaw_meta; _orienta(); set_process(false)

static func glow(c: Color, e: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = Color(c.r * e, c.g * e, c.b * e); return m

func _vivo() -> bool: return is_inside_tree() and is_visible_in_tree() and _ora != null

## p: "ready", "aim" o "kneel" (accetta anche i vecchi nomi con _m)
func pose(p: String) -> void:
	posa = p.trim_suffix("_m"); _corre = false; _cade = false; _pitch = 0.0
	_mira_da = 0.0 if posa == "aim" else -1.0; _spari = 0
	_vai(_pose[posa], {ready = 0.22, aim = 0.2, kneel = 0.28}[posa])

func _vai(p: Scheletro.Posa, dur: float) -> void:
	_da = _ora; _a = p; _t = 0.0 if _vivo() else 1.0; _dur = dur; set_process(true)
	if _t == 1.0: _corsa = 0.0; _passo(0.0)

func face(d: Vector2i) -> void:
	_yaw_meta = atan2(d.x, d.y); _pitch = 0.0
	if not _vivo(): _yaw = _yaw_meta
	_orienta(); set_process(true)

func _orienta() -> void: fig.basis = (Basis(Vector3.UP, _yaw) * Basis(Vector3.RIGHT, _pitch)).scaled(Vector3.ONE * _size)

## A riposo: in ginocchio se accanto c'e un riparo, altrimenti in piedi.
func rest(board: Board) -> void:
	pose("kneel" if Board.DIRS.any(func(d: Vector2i) -> bool: return board.is_crate(cell + d) and board.in_bounds(cell + d)) else "ready")

func step(to: Vector2i, animate: bool) -> void:
	if to != cell: face(to - cell)
	cell = to
	if not animate: position = Mappa.at(to); return
	if posa != "ready": pose("ready")
	_corre = true; _attesa = 0.0; set_process(true); var from := position; var end := Mappa.at(to); var f0 := _fase
	var tw := create_tween(); tw.tween_method(func(t: float) -> void: position = from.lerp(end, t); _fase = f0 + t * 0.5, 0.0, 1.0, T_CASELLA)
	await tw.finished
	_attesa = 0.08   # se non arriva subito un altro passo, si ferma

func die() -> void:
	ring.visible = false; posa = "morto"; _corre = false; _mira_da = -1.0; _vai(Scheletro.cedimento(), 0.2)
	var tw := create_tween(); tw.tween_interval(0.16); tw.tween_callback(func() -> void: _cade = true; _vai(Scheletro.a_terra(), 0.36))
	tw.tween_interval(0.95); tw.tween_property(self, "position:y", -0.5, 0.5)
	await tw.finished; visible = false

func _process(dt: float) -> void: _passo(dt)

func _passo(dt: float) -> void:
	_t = minf(1.0, _t + dt / _dur); var s := _t * _t * (3 - 2 * _t)
	if _cade: s = _t * _t; _pitch = -PI / 2 * s   # la caduta accelera
	_ora = Scheletro.Posa.mix(_da, _a, s)
	if _corre and _attesa > 0:
		_attesa -= dt
		if _attesa <= 0: _corre = false
	_corsa = move_toward(_corsa, 1.0 if _corre else 0.0, dt / 0.11)
	_yaw = rotate_toward(_yaw, _yaw_meta, dt * 14.0); _orienta()
	if _mira_da >= 0:
		_mira_da += dt
		while _spari < raffica[0] and _mira_da >= MIRA + _spari * raffica[1]: _spari += 1; _rinculo = grosso
		if _spari == raffica[0]: _mira_da = -1.0
	var p := _ora
	if _corsa > 0: p = Scheletro.Posa.mix(p, Scheletro.corsa(_fase), smoothstep(0, 1, _corsa))
	if _rinculo > 0 or _colpito > 0:
		if p == _ora: p = Scheletro.Posa.mix(p, p, 0.0)
		p.arma.z -= 0.035 * _rinculo; p.arma_q = p.arma_q * Scheletro.giro(-3.0 * _rinculo); p.chs_q = p.chs_q * Scheletro.giro(-3.0 * _rinculo)
		var c := sin(_colpito * PI) * _colpito * 1.6
		p.chs_q = p.chs_q * Scheletro.giro(-17 * c, 14 * c, 6 * c); p.head_q = p.head_q * Scheletro.giro(-12 * c, 8 * c); p.pel += Vector3(0, -0.05, -0.05) * c
		_rinculo = maxf(0, _rinculo - dt / 0.12); _colpito = maxf(0, _colpito - dt / 0.38)
	ossa.applica(p)
	# da fermo non costa niente
	if _t >= 1 and not _corre and _corsa == 0 and _rinculo == 0 and _colpito == 0 and _mira_da < 0 and is_equal_approx(_yaw, _yaw_meta): set_process(false)
