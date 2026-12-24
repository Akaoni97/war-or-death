class_name Pedina
extends Node3D
## Un operatore sul tavolo. Ogni ruolo ha il suo modello (strumenti/ruoli.py), mosso da uno scheletro (scheletro.gd).
## Chi lo usa chiama pose(), face(), step(), rest(), die(): qui si passa da una posa all'altra senza scatti.
const SCALE := 0.70
const FILES := {Unit.Role.ASSAULT: "assalto", Unit.Role.MEDIC: "medico", Unit.Role.HEAVY: "pesante", Unit.Role.SNIPER: "cecchino", Unit.Role.ENGINEER: "genio", Unit.Role.SCOUT: "esploratore"}
## Il Pesante e un po' piu grosso: si riconosce anche da lontano.
const SIZE := {Unit.Role.HEAVY: 1.08}
const T_CASELLA := 0.24
## Quando partono i colpi dopo pose("aim"): gli stessi tempi di partita.gd, cosi il rinculo cade sul lampo.
const MIRA := 0.35
## Raffica di ogni ruolo: quanti colpi e ogni quanti secondi. Solo scena: il danno lo decide battle.gd.
const RAFFICA := {Unit.Role.ASSAULT: [3, 0.09], Unit.Role.MEDIC: [2, 0.12], Unit.Role.HEAVY: [6, 0.08], Unit.Role.SNIPER: [1, 0.12], Unit.Role.ENGINEER: [3, 0.1], Unit.Role.SCOUT: [2, 0.11]}
const CANNE := {Unit.Role.HEAVY: 0.98, Unit.Role.SNIPER: 1.17}   # lunghezza dell'arma, per non farla entrare nel pavimento
const GROSSO := {Unit.Role.HEAVY: 1.35, Unit.Role.SNIPER: 1.7}   # vampa e rinculo
var verso := Vector2i.ZERO   # da che parte guarda: serve alla nebbia (partita_vista.gd)
var raffica: Array = [3, 0.09]
var grosso := 1.0
var unit_id: int
var ruolo := Unit.Role.ASSAULT
var cell: Vector2i
signal a_terra(dove: Vector3)   # il busto tocca il pavimento
## Se scende e l'operatore e vivo, accusa il colpo. Se glielo ha gia dato accusa(), basta quello.
var hp := Unit.MAX_HP:
	set(v):
		if v < hp and v > 0 and _vivo() and corpo == null and posa != "morto": _colpito = 1.0; set_process(true)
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
var corpo: Corpo             # quando c'e, comanda lui (corpo.gd)
var _base := MeshInstance3D.new()
var _quanto := 0.0           # quanto si vede il corpo rispetto alla posa
var _steso: Array[Transform3D] = []   # le ossa a terra, da cui ci si rialza
var _corre := false
var _corsa := 0.0            # quanto si vede la corsa, da 0 a 1
var _fase := 0.0
var _attesa := 0.0
var _colpito := 0.0
var _rinculo := 0.0
var _mira_da := -1.0
var _spari := 0
var _alza := false           # si rialza da terra
var _riposo := "ready"       # posa a cui tornare dopo un gesto
var _gesto: Tween
var _tiene: Node3D          # il caricatore in mano mentre ricarica
var _caduta: Tween
var _vita := 0.0             # quanto si vede il respiro, da 0 a 1
var _ore := 0.0              # tempo del respiro, diverso per ognuno

func setup(u: Unit, mat: Material, col: Color) -> void:
	unit_id = u.id; ruolo = u.role; cell = u.cell; position = Mappa.at(cell); _ore = u.id * 7.31
	raffica = RAFFICA[u.role]; grosso = GROSSO.get(u.role, 1.0)
	_size = SCALE * SIZE.get(u.role, 1.0)
	fig.mesh = load("res://operatori/modelli/%s_m.res" % FILES[u.role]); ossa.prepara(fig.mesh.get_meta("giunti")); fig.add_child(ossa); Scheletro.sagoma(fig.mesh, 1)
	fig.skin = ossa.create_skin_from_rest_transforms(); fig.skeleton = fig.get_path_to(ossa)
	if mat is ShaderMaterial: mat.set_shader_parameter("ossa", 1.0)
	fig.extra_cull_margin = 1.2; fig.material_override = mat; fig.position.y = 0.05; add_child(fig)
	_pose = {ready = Scheletro.riposo(), aim = ossa.mira(), kneel = ossa.ginocchio()}
	_ora = _pose.ready; _a = _ora; _da = _ora; ossa.applica(_ora)
	var b := _base; var c := CylinderMesh.new(); c.top_radius = 0.36; c.bottom_radius = 0.39; c.height = 0.05; c.radial_segments = 32; b.mesh = c; b.position.y = 0.025
	var bm := StandardMaterial3D.new(); bm.albedo_color = Color(0.33, 0.335, 0.35); bm.roughness = 0.9; bm.metallic_specular = 0.2; b.material_override = bm; add_child(b)
	var t := TorusMesh.new(); t.inner_radius = 0.365; t.outer_radius = 0.41; t.rings = 32; t.ring_segments = 6; ring.mesh = t; ring.position.y = 0.03; ring.scale.y = 0.6; ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; ring.material_override = glow(col, 1.6); add_child(ring)
	face(Vector2i(1, 0) if u.team == 0 else Vector2i(-1, 0)); _yaw = _yaw_meta; _orienta(); set_process(false)

static func glow(c: Color, e: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = Color(c.r * e, c.g * e, c.b * e); return m

func _vivo() -> bool: return is_inside_tree() and is_visible_in_tree() and _ora != null

## p: "ready", "aim" o "kneel" (accetta anche i vecchi nomi con _m)
func pose(p: String) -> void:
	var da_terra := posa == "morto" and corpo != null and _vivo()
	if posa == "morto": _base.scale = Vector3.ONE; _base.visible = true
	if da_terra: _steso.clear(); for i in 14: _steso.append(ossa.get_bone_pose(i))
	if posa == "morto" or p.trim_suffix("_m") != "ready": corpo = corpo if corpo != null and not corpo.morto else null
	_ferma_gesto(); posa = p.trim_suffix("_m"); _corre = false; _alza = da_terra
	_mira_da = 0.0 if posa == "aim" else -1.0; _spari = 0
	if da_terra:   # prima in ginocchio, poi su
		_ora = _pose.kneel; _vai(_pose.kneel, 0.5); var fine: Scheletro.Posa = _pose[posa]
		_gesto = create_tween(); _gesto.tween_interval(0.52); _gesto.tween_callback(func() -> void: _alza = false; _vai(fine, 0.25)); return
	_vai(_pose[posa], {ready = 0.22, aim = 0.2, kneel = 0.28}[posa])

func _ferma_gesto() -> void:
	if _gesto != null: _gesto.kill(); _gesto = null
	if is_instance_valid(_tiene): _tiene.queue_free()
	_alza = false

## Una sequenza di pose [posa, quanto ci mette, quanto resta], poi torna a riposo.
func _fai(passi: Array) -> void:
	if not _vivo() or posa == "morto": return
	_ferma_gesto(); posa = "gesto"; _corre = false; _mira_da = -1.0; _gesto = create_tween()
	for q in passi: _gesto.tween_callback(_vai.bind(q[0], q[1])); _gesto.tween_interval(q[1] + q[2])
	_gesto.tween_callback(func() -> void: _gesto = null; pose(_riposo))

const RILASCIO := 0.40   # da lancia() a quando la mano si apre
func lancia() -> void: _fai([[Scheletro.lancio(0), 0.24, 0.05], [Scheletro.lancio(1), 0.11, 0.0], [Scheletro.lancio(2), 0.12, 0.22]])
const AFFONDO := 0.30    # da accoltella() a quando la lama arriva
func accoltella() -> void:
	_fai([[Scheletro.affondo(0), 0.18, 0.03], [Scheletro.affondo(1), 0.09, 0.14], [Scheletro.affondo(0), 0.16, 0.0]])
	var l := ossa.lama(); _gesto.finished.connect(l.queue_free); get_tree().create_timer(1.5).timeout.connect(func() -> void: if is_instance_valid(l): l.queue_free())

## L'arma speciale spara un colpo solo, enorme.
func impugna(speciale: bool) -> void: raffica = [1, 0.12] if speciale else RAFFICA[ruolo]; grosso = 2.4 if speciale else GROSSO.get(ruolo, 1.0)

const TASCA := Vector3.INF
const SOTTO := Vector3(0.05, -0.20, 0.34)      # il polso, con la mano sul caricatore
const FUORI := Vector3(0.09, -0.36, 0.30)
const FIANCO := Vector3(0.09, 0.01, 0.22)      # fermo dell'otturatore
const MANETTA := Vector3(0.08, 0.04, 0.30)
const COPERCHIO := Vector3(0.05, 0.13, 0.30)
const POMELLO := Vector3(-0.07, 0.03, 0.20)    # l'otturatore del cecchino, mano destra
## Quando la mano arriva dove, in secondi. I tempi sono quelli dei suoni: RICARICHE in strumenti/suoni_armi.py.
const RICARICHE := {
	assalto = [[0.12, SOTTO], [0.30, FUORI], [0.48, TASCA], [0.64, FUORI], [0.74, SOTTO], [1.08, FIANCO], [1.17, FIANCO + Vector3(-0.05, 0, 0)], [1.38, FIANCO]],
	medico = [[0.12, SOTTO], [0.24, FUORI], [0.36, TASCA], [0.48, SOTTO], [0.80, MANETTA], [0.94, MANETTA + Vector3(0, 0, -0.12)], [1.06, MANETTA]],
	genio = [[0.12, SOTTO], [0.32, FUORI + Vector3(0, 0, 0.10)], [0.52, TASCA], [0.70, SOTTO], [1.20, MANETTA], [1.38, MANETTA + Vector3(0, 0, -0.14)], [1.58, MANETTA]],
	esploratore = [[0.14, TASCA], [0.40, TASCA], [0.58, FUORI], [0.76, SOTTO], [1.12, FIANCO], [1.22, FIANCO + Vector3(-0.05, 0, 0)], [1.42, FIANCO]],
	pesante = [[0.14, COPERCHIO], [0.42, COPERCHIO + Vector3(0.05, 0.14, -0.10)], [0.66, Vector3(0.18, -0.16, 0.30)], [0.98, COPERCHIO + Vector3(0.08, 0.02, 0.02)], [1.14, COPERCHIO + Vector3(0.05, 0.14, -0.10)], [1.27, COPERCHIO], [1.74, MANETTA], [1.94, MANETTA + Vector3(0, 0, -0.15)], [2.14, MANETTA], [2.50, MANETTA]],
	cecchino = [[0.08, POMELLO], [0.22, POMELLO + Vector3(0, 0.05, -0.13)], [0.50, POMELLO + Vector3(0, 0.05, -0.13)], [0.64, POMELLO + Vector3(0, 0.03, 0)], [0.76, POMELLO]],
	speciale = [[0.12, MANETTA], [0.30, MANETTA + Vector3(0, 0, -0.15)], [0.56, SOTTO], [0.76, FUORI], [1.02, SOTTO], [1.52, MANETTA], [1.74, MANETTA + Vector3(0, 0, -0.15)], [1.94, MANETTA], [2.20, MANETTA]]}
## Da quando a quando la sinistra tiene il caricatore; per il Pesante e il nastro.
const IN_MANO := {assalto = [0.12, 0.74], medico = [0.12, 0.48], genio = [0.12, 0.70], esploratore = [0.40, 0.76], pesante = [0.66, 1.10], speciale = [0.56, 1.02]}
func ricarica(arma: String) -> void:
	var passi: Array = []; var t := 0.0
	for q in RICARICHE[arma]: passi.append([ossa.cambio(_pose[_riposo], q[1], arma == "cecchino"), q[0] - t, 0.0]); t = q[0]
	_fai(passi)
	if posa != "gesto" or not IN_MANO.has(arma): return
	_tiene = ossa.caricatore(arma); _tiene.visible = false; var q: Array = IN_MANO[arma]
	var tw := _tiene.create_tween(); tw.tween_interval(q[0]); tw.tween_callback(_tiene.show); tw.tween_interval(q[1] - q[0]); tw.tween_callback(_tiene.queue_free)

func fruga() -> void: _fai([[ossa.chino(0.2, 0), 0.24, 0.0], [ossa.chino(0.5, -1), 0.14, 0.0], [ossa.chino(0.4, 1), 0.16, 0.0], [ossa.chino(0.6, -0.6), 0.14, 0.0], [ossa.chino(0.2, 0.3), 0.14, 0.08]])
## Una posa decisa da fuori, fotogramma per fotogramma (piede_di_porco.gd). Finisce con pose().
func metti(p: Scheletro.Posa) -> void:
	if not _vivo() or posa == "morto": return
	_ferma_gesto(); posa = "gesto"; _corre = false; _mira_da = -1.0; _ora = p; _da = p; _a = p; _t = 1.0; ossa.applica(p)
func soccorre() -> void: _fai([[ossa.chino(0.9, 0), 0.24, 0.05], [ossa.chino(1.0, 0.7), 0.15, 0.0], [ossa.chino(0.9, -0.5), 0.15, 0.0], [ossa.chino(1.0, 0.5), 0.15, 0.1]])
func esulta() -> void:
	var p: Array = []; var ritardo := 0.05 * (unit_id * 3 % 5)
	for k in 3: p.append_array([[Scheletro.esulta(0), 0.16 + (ritardo if k == 0 else 0.0), 0.0], [Scheletro.esulta(1), 0.15, 0.17]])
	_fai(p)

func _vai(p: Scheletro.Posa, dur: float) -> void:
	_da = _ora; _a = p; _t = 0.0 if _vivo() else 1.0; _dur = dur; set_process(true)
	if _t == 1.0: _corsa = 0.0; _passo(0.0)

func face(d: Vector2i) -> void:
	_yaw_meta = atan2(d.x, d.y); verso = d
	if posa == "morto": return   # chi e a terra resta com'e finche non si rialza
	if not _vivo(): _yaw = _yaw_meta
	_orienta(); set_process(true)

func _orienta() -> void: fig.basis = Basis(Vector3.UP, _yaw).scaled(Vector3.ONE * _size)

## A riposo: in ginocchio se accanto c'e un riparo, altrimenti in piedi.
func rest(board: Board) -> void:
	_riposo = "kneel" if Board.DIRS.any(func(d: Vector2i) -> bool: return board.is_crate(cell + d) and board.in_bounds(cell + d)) else "ready"
	pose(_riposo)

func step(to: Vector2i, animate: bool) -> void:
	if to != cell: face(to - cell)
	cell = to
	if not animate: position = Mappa.at(to); return
	if posa != "ready": pose("ready")
	_corre = true; _attesa = 0.0; set_process(true); var from := position; var end := Mappa.at(to); var f0 := _fase
	var tw := create_tween(); tw.tween_method(func(t: float) -> void: position = from.lerp(end, t); _fase = f0 + t * 0.5, 0.0, 1.0, T_CASELLA)
	await tw.finished
	_attesa = 0.08   # se non arriva subito un altro passo, si ferma

# --- quando comanda il corpo (corpo.gd)

## Un proiettile o una scheggia arriva e il soldato lo sente. dir: verso cui viaggia; ZERO se non si deve sapere da dove.
func accusa(dir: Vector3, arma: String, ostacoli: Array[AABB]) -> void:
	if not _vivo() or posa == "morto" or _alza: return
	if corpo == null: _nasce(ostacoli)
	corpo.colpo(_o_indietro(dir), arma); _colpito = 0.0; set_process(true)

func _o_indietro(dir: Vector3) -> Vector3: return dir if dir != Vector3.ZERO else Vector3(-sin(_yaw), 0, -cos(_yaw))

func _nasce(ostacoli: Array[AABB]) -> void:
	var miei: Array[AABB] = []; for b in ostacoli: miei.append(AABB(b.position - position, b.size))
	corpo = Corpo.new(_sul_tavolo(ossa.punti()), ossa.punti_a_riposo(), _size, miei); corpo.sagoma = Scheletro.sagoma(fig.mesh, 1); corpo.canna = CANNE.get(ruolo, 0.82); corpo.arma_su = Basis(Vector3.UP, _yaw) * ossa.arma_su(); _quanto = 1.0

func _sul_tavolo(p: PackedVector3Array) -> PackedVector3Array: return Transform3D(fig.basis, fig.position) * p

func _corpo_fa(dt: float) -> void:
	if corpo == null: set_process(false); return
	if not corpo.morto: corpo.mira = _sul_tavolo(ossa.punti())
	var prima := corpo.caduto; var da: Array[Transform3D] = []
	if not corpo.morto: for i in 14: da.append(ossa.get_bone_pose(i))
	var p := corpo.avanza(dt); ossa.da_punti(Transform3D(fig.basis, fig.position).affine_inverse() * p, Basis(Vector3.UP, -_yaw) * corpo.arma_su)
	if corpo.morto:
		_base.scale = Vector3.ONE * maxf(0.01, 1.0 - corpo.tempo / 0.3); _base.visible = corpo.tempo < 0.3
		if corpo.caduto and not prima: a_terra.emit(position + corpo.busto() * Vector3(1, 0, 1))
		if corpo.fermo: set_process(false)
		return
	# vivo: quando i muscoli hanno ripreso, si torna alla posa senza scatti
	if corpo.tempo > corpo._ripresa: _quanto = move_toward(_quanto, 0.0, dt / 0.22)
	else: _quanto = 1.0
	if _quanto < 1.0: for i in 14: _verso(i, da[i], 1.0 - smoothstep(0, 1, _quanto))
	if _quanto <= 0.0: corpo = null

func _verso(i: int, t: Transform3D, k: float) -> void:
	ossa.set_bone_pose_position(i, ossa.get_bone_pose_position(i).lerp(t.origin, k)); ossa.set_bone_pose_rotation(i, ossa.get_bone_pose_rotation(i).slerp(t.basis.get_rotation_quaternion(), k))

## Muore. arma e dir: cosa l'ha colpito e verso dove viaggiava (Corpo.MODI). resta: secondi a terra. affonda: poi sparisce; se no resta li, da rianimare.
func die(resta := 0.95, arma := "sfinito", dir := Vector3.ZERO, ostacoli: Array[AABB] = [], affonda := true) -> void:
	_muore(arma, dir, ostacoli)
	var tw := create_tween(); _caduta = tw; tw.tween_interval(1.15 + resta)
	if affonda: tw.tween_property(self, "position:y", -0.5, 0.5)
	await tw.finished
	if affonda: visible = false

func _muore(arma: String, dir: Vector3, ostacoli: Array[AABB]) -> void:
	_ferma_gesto(); ring.visible = false; posa = "morto"; _corre = false; _corsa = 0.0; _mira_da = -1.0; _rinculo = 0.0
	if corpo == null or corpo.morto: _nasce(ostacoli)
	corpo.muori(_o_indietro(dir), arma); set_process(true)

## Gia a terra: per chi e caduto senza che nessuno guardasse. Chi e gia steso resta com'e.
func steso(ostacoli: Array[AABB]) -> void:
	ring.visible = false
	if corpo == null or not corpo.morto: _muore("sfinito", Vector3.ZERO, ostacoli)
	if not corpo.fermo and not _cadendo(): corpo.fino_in_fondo(); _corpo_fa(0.0)

func _cadendo() -> bool: return _caduta != null and _caduta.is_running()

## La caduta finisce subito. Se restasse a meta, piu tardi farebbe sparire un corpo che si puo rianimare.
func fine_caduta() -> void: if _cadendo(): _caduta.custom_step(60.0)

func _process(dt: float) -> void: _passo(dt)

func _passo(dt: float) -> void:
	_t = minf(1.0, _t + dt / _dur); var s := _t * _t * (3 - 2 * _t)
	_ora = Scheletro.Posa.mix(_da, _a, s)
	if _corre and _attesa > 0:
		_attesa -= dt
		if _attesa <= 0: _corre = false
	_corsa = move_toward(_corsa, 1.0 if _corre else 0.0, dt / 0.11)
	if posa == "morto": _corpo_fa(dt); return
	if not _alza: _yaw = rotate_toward(_yaw, _yaw_meta, dt * 14.0)   # prima si alza, poi si gira
	_orienta()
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
	_vita = move_toward(_vita, 0.0, dt / 0.15)
	if _vita > 0: _ore += dt; p = _vivi(p)
	ossa.applica(p)
	if _alza: for i in 14: _verso(i, _steso[i], 1.0 - s)
	if corpo != null: _corpo_fa(dt)
	# da fermo non costa niente
	if _t >= 1 and not _corre and _corsa == 0 and _rinculo == 0 and _colpito == 0 and _mira_da < 0 and corpo == null and is_equal_approx(_yaw, _yaw_meta): set_process(false)

# --- vivo anche da fermo

## Chi muove la scena la chiama ogni tanto (partita.gd): da sola la pedina ferma non costa niente.
func respira(dt: float) -> void:
	if is_processing() or posa not in ["ready", "kneel"] or not _vivo(): return
	_ore += dt; _vita = minf(1.0, _vita + dt / 0.6); ossa.applica(_vivi(_ora))

## Numero a caso ma sempre uguale per lo stesso istante e la stessa pedina.
func _caso(k: int) -> float: return float(hash(k * 31 + unit_id * 1009) % 1000) / 999.0

## Dove guarda: ogni tanto gira la testa, si ferma, torna avanti.
func _sguardo(k: int) -> float: return 0.0 if _caso(k) < 0.25 else lerpf(-60, 60, _caso(k + 5000))

func _vivi(b: Scheletro.Posa) -> Scheletro.Posa:
	var p := Scheletro.Posa.mix(b, b, 0.0); var v := smoothstep(0, 1, _vita); var f := 1.0 if posa != "kneel" else 0.45
	var fiato := sin(_ore * TAU / 3.4); var peso := sin(_ore * TAU / 9.7 + unit_id) * f
	var u := _ore / 2.9; var k := floori(u); var occhi := lerpf(_sguardo(k - 1), _sguardo(k), smoothstep(0, 1, minf(1, (u - k) * 4.5)))
	p.pel += Vector3(0.04 * peso, 0.007 * fiato - 0.012 * absf(peso), 0) * v; p.pel_q = p.pel_q * Scheletro.giro(0, 0, -2.2 * peso * v)
	p.chs_q = p.chs_q * Scheletro.giro(-2.3 * fiato * v, 0.22 * occhi * f * v, 2.0 * peso * v); p.head_q = p.head_q * Scheletro.giro(1.2 * fiato * v, 0.8 * occhi * v)
	p.arma.y += 0.008 * fiato * v; return p
