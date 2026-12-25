class_name PedinaInfetta
extends PedinaMorto
## Ospite, Cieco e Sporoso sul tavolo (proposta di Luca, scelti da Nicholas il 25/12/2026): il gozzo che pulsa e quello che c'e dentro, chi cammina a tentoni con l'orecchio teso, la polvere delle vesce.
## Regole: BattagliaInfezione. La nube che resta: SporeVista. La spina: Spina.

const SUE: Array[Zombie.Tipo] = [Zombie.Tipo.OSPITE, Zombie.Tipo.CIECO, Zombie.Tipo.SPOROSO]
const FRUSTATA := 0.40           # da frusta() a quando l'uncino arriva
const ESCE := 0.62               # da schiudi() a quando il collo cede
var aperto := false
var spina: Spina
var gozzo: MeshInstance3D
var _battito := 0.0
var _gonfio := 0.0               # quanto si gonfia prima di cedere
var _collo := Vector3.ZERO       # dove sta il collo, visto dall'osso del busto
var _origine := Vector3.ZERO
var _teso := 0.0                 # il cieco ha sentito qualcosa
var _verso_suono := 0.0
var _anima: Tween
var _polvere: CPUParticles3D


func alto() -> float: return 2.2 if aperto else super()


func setup(u: Unit, mat: Material, col: Color) -> void:
	aperto = (u as UnitaZombie).aperto; super(u, mat, col); var g: PackedVector3Array = fig.mesh.get_meta("giunti"); _origine = ossa.get_bone_rest(Scheletro.CHS).origin; _collo = g[Scheletro.J_COLLO] - _origine
	match razza:
		T.OSPITE:
			if aperto:
				fig.mesh = load("res://operatori/modelli/zombie_ospite_aperto_m.res"); Scheletro.sagoma(fig.mesh, 1); spina = Spina.new(); fig.add_child(spina); spina.prepara(mat, unit_id); spina.muovi(0.0, _attacco(), true)
			else: gozzo = MeshInstance3D.new(); gozzo.mesh = load("res://operatori/modelli/zombie_gola_m.res"); gozzo.material_override = mat; var b := BoneAttachment3D.new(); ossa.add_child(b); b.bone_idx = Scheletro.CHS; b.add_child(gozzo); _pulsa(0.0)
		T.SPOROSO: _spolvera()


# --- come stanno e come camminano

func _in_piedi() -> Scheletro.Posa:
	var p := Scheletro.Posa.new(); var l := 1.0 if unit_id % 2 == 0 else -1.0
	match razza:
		T.OSPITE:
			if aperto: p.pel = Vector3(0, 0.90, 0); p.chs_q = Scheletro.giro(-4, 6 * l, 4 * l); return _mani(p, Vector3(0.44, 0.98, 0.22), Vector3(-0.46, 0.90, 0.12))
			p.pel = Vector3(0.02, 0.92, 0); p.chs_q = Scheletro.giro(10, 6, -7); p.head_q = Scheletro.giro(8, -6, 10); return _mani(p, Vector3(0.36, 0.86, 0.20), Vector3(-0.20, 1.28, 0.30))   # una mano va sempre li, a tenersi il collo
		T.CIECO: p.pel = Vector3(0.02 * l, 0.90, 0); p.chs_q = Scheletro.giro(9, 8 * l, 4 * l); p.head_q = Scheletro.giro(-4, 26 * l, 18 * l); return _mani(p, Vector3(0.24, 1.14, 0.46), Vector3(-0.28, 0.98, 0.40))
		T.SPOROSO: p.pel = Vector3(0, 0.90, -0.06); p.chs_q = Scheletro.giro(36, 4 * l, 3 * l); p.head_q = Scheletro.giro(4, 0, 9 * l); return _mani(p, Vector3(0.24, 0.72, 0.34), Vector3(-0.26, 0.66, 0.30))
	return super()


func andatura(f: float) -> Scheletro.Posa:
	var o := sin(f * TAU); var c := cos(f * TAU)
	match razza:
		T.OSPITE:
			if aperto: return _mani(_pesante(f, 0.36, 1.2, 2), Vector3(0.44, 0.92 + 0.10 * c, 0.20 - 0.26 * o), Vector3(-0.46, 0.92 - 0.10 * c, 0.20 + 0.26 * o))   # le gambe vanno da sole, le braccia seguono
			return _mani(_pesante(f, 0.30, 1.1, 16), Vector3(0.36, 0.86, 0.16 - 0.16 * o), Vector3(-0.20, 1.27, 0.32))
		T.CIECO:   # una mano spazza davanti, poi l'altra; i piedi non si staccano quasi
			var p := _pesante(f, 0.27, 0.6, 12); p.pie[0].y = minf(p.pie[0].y, 0.14); p.pie[1].y = minf(p.pie[1].y, 0.14); p.head_q = Scheletro.giro(-2, 24 * c, 16 * signf(c) * absf(c)); return _mani(p, Vector3(0.20 + 0.20 * o, 1.12 + 0.05 * c, 0.54 + 0.05 * c), Vector3(-0.20 + 0.20 * o, 1.02 - 0.05 * c, 0.54 - 0.05 * c))
		T.SPOROSO: return _mani(_pesante(f, 0.27, 1.5, 37), Vector3(0.25, 0.70, 0.34 - 0.10 * o), Vector3(-0.26, 0.66, 0.34 + 0.10 * o))
	return super(f)


func _vivi(b: Scheletro.Posa) -> Scheletro.Posa:
	var p := super(b); var v := smoothstep(0, 1, _vita)
	if razza == T.CIECO:   # scatti brevi dell'orecchio, le dita che cercano
		var u := _ore / 2.1; var k := floori(u); var ora := lerpf(_sguardo(k + 70), _sguardo(k + 71), smoothstep(0.0, 1.0, minf(1.0, (u - k) * 9.0))); p.head_q = p.head_q * Scheletro.giro(0, 0.5 * ora * v * (1.0 - _teso), 0.16 * ora * v)
		p.mano += Vector3(0.05 * sin(_ore * 2.3), 0.05 * sin(_ore * 3.1), 0.04 * sin(_ore * 1.7)) * v; p.destra += Vector3(0.05 * sin(_ore * 2.0 + 2.0), 0.05 * sin(_ore * 2.7 + 1.0), 0.04 * sin(_ore * 1.9)) * v
		if _teso > 0.0: p.head_q = p.head_q.slerp(Scheletro.giro(4, clampf(rad_to_deg(wrapf(_verso_suono - _yaw, -PI, PI)), -75, 75), 24), _teso)
	elif razza == T.OSPITE and aperto: p.chs_q = p.chs_q * Scheletro.giro(3.0 * sin(_ore * 1.9) * v, 5.0 * sin(_ore * 1.3) * v, 4.0 * sin(_ore * 1.9 + 1.0) * v)   # e lei che lo muove
	return p


## Ha sentito qualcosa la: la testa ci va di colpo e ci resta.
func ascolta(dove: Vector3) -> void:
	if razza != T.CIECO or hp <= 0 or posa == "morto": return
	var d := dove - position; if d.length() < 0.1: return
	_verso_suono = atan2(d.x, d.z)
	if _anima != null: _anima.kill()
	_anima = create_tween(); _anima.tween_method(func(k: float) -> void: _teso = k, _teso, 1.0, 0.09); _anima.tween_interval(1.5); _anima.tween_method(func(k: float) -> void: _teso = k, 1.0, 0.0, 0.5)


# --- l'ospite

func _attacco() -> Transform3D: var b := Basis(ossa.get_bone_pose_rotation(Scheletro.CHS)); return Transform3D(b, ossa.get_bone_pose_position(Scheletro.CHS) + b * (_collo + Vector3(0, 0.05, 0.01)))


## Due battiti e una pausa, come un cuore. Piu lo si ferisce, piu ha fretta di uscire.
func _pulsa(dt: float) -> void:
	_battito += dt * (1.0 + 0.45 * maxf(0.0, 3 - hp)); var t := fposmod(_battito, 1.25); var k := exp(-pow((t - 0.12) / 0.075, 2.0)) + 0.7 * exp(-pow((t - 0.40) / 0.09, 2.0)); if posa == "morto" and _gonfio <= 0.0: k = 0.0
	var s := Vector3(1.0 + 0.085 * k, 1.0 + 0.060 * k, 1.0 + 0.10 * k) * (1.0 + _gonfio * (0.55 + 0.10 * sin(_battito * 60.0))); var c := _origine + _collo; gozzo.transform = Transform3D(Basis.from_scale(s), c - _origine - s * c)


## Il corpo e appena caduto e il gozzo si gonfia fino a cedere. Dura ESCE, poi tocca alla pedina nuova.
func schiudi() -> void:
	if gozzo == null: return
	if _anima != null: _anima.kill()
	_anima = create_tween(); _anima.tween_method(func(k: float) -> void: _gonfio = k; _pulsa(0.016), 0.0, 1.0, ESCE).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)


## Appena nata: la spina viene fuori mentre il corpo si tira su.
func cresce() -> void:
	if spina == null: return
	spina.lunga = 0.0; spina.muovi(0.0, _attacco(), true)
	if _anima != null: _anima.kill()
	_anima = create_tween(); _anima.tween_method(func(k: float) -> void: spina.lunga = k, 0.0, 1.0, 0.95).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Si carica all'indietro e parte. dove: il punto colpito, sul tavolo.
func frusta(dove: Vector3) -> void:
	if spina == null: morde(); return
	var a := _tira(0.0); _fai([[a, 0.28, 0.02], [_tira(1.0), 0.08, 0.34], [a, 0.30, 0.0]])
	var qui := Transform3D(Basis(Vector3.UP, atan2(dove.x - position.x, dove.z - position.z)).scaled(Vector3.ONE * _size), position + fig.position); spina.bersaglio = qui.affine_inverse() * dove
	if _anima != null: _anima.kill()
	spina.lunga = 1.0; _anima = create_tween(); _anima.tween_property(spina, "carica", 1.0, 0.30).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT); _anima.tween_property(spina, "colpo", 1.0, FRUSTATA - 0.30).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_anima.tween_callback(func() -> void: spina.carica = 0.0); _anima.tween_interval(0.16); _anima.tween_property(spina, "colpo", 0.0, 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)


static func _tira(k: float) -> Scheletro.Posa:
	var p := Scheletro.Posa.new(); p.pel = Vector3(0, lerpf(0.90, 0.84, k), lerpf(-0.10, 0.12, k)); p.chs_q = Scheletro.giro(lerpf(-24, 34, k), lerpf(10, -6, k)); p.pie = [Vector3(0.16, 0.105, lerpf(0.06, 0.32, k)), Vector3(-0.19, 0.105, -0.18)]
	return _mani(p, Vector3(0.50, lerpf(1.10, 0.96, k), lerpf(0.30, -0.12, k)), Vector3(-0.52, lerpf(1.06, 0.92, k), lerpf(0.26, -0.16, k)))


## Dove arriva l'uncino adesso, sul tavolo.
func uncino() -> Vector3: return Transform3D(fig.basis, position + fig.position) * spina.punta() if spina != null else position


func _vive(dt: float) -> void:
	if gozzo != null and (posa != "morto" or _gonfio > 0.0): _pulsa(dt)
	if spina != null: spina.muovi(dt, _attacco())


func respira(dt: float) -> void: super(dt); if not is_processing() and posa != "morto" and is_visible_in_tree(): _vive(dt)
func _passo(dt: float) -> void: super(dt); _vive(dt)


func _muore(arma: String, dir: Vector3, ostacoli: Array[AABB]) -> void:
	super(arma, dir, ostacoli)
	if _polvere != null: _polvere.emitting = false
	if spina == null: return
	if _anima != null: _anima.kill()
	spina.colpo = 0.0; spina.carica = 0.0
	if _vivo(): _anima = create_tween(); _anima.tween_method(func(k: float) -> void: spina.molle = k; spina.muovi(0.016, _attacco()), 0.0, 1.0, 0.75).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN); _anima.tween_method(func(_k: float) -> void: spina.muovi(0.016, _attacco()), 0.0, 1.0, 0.9)
	else: spina.molle = 1.0


func steso(ostacoli: Array[AABB]) -> void: super(ostacoli); if spina != null: spina.molle = 1.0; spina.muovi(0.0, _attacco(), true)


# --- lo sporoso

func _spolvera() -> void:
	_polvere = CPUParticles3D.new(); _polvere.name = "polvere"; var q := QuadMesh.new(); q.size = Vector2.ONE * 0.07; var m := StandardMaterial3D.new(); m.albedo_texture = Effetti.ALONE; m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = Color(0.86, 0.80, 0.58, 0.55); m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; m.vertex_color_use_as_albedo = true; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; q.material = m
	_polvere.mesh = q; _polvere.amount = 22; _polvere.lifetime = 2.6; _polvere.lifetime_randomness = 0.5; _polvere.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE; _polvere.emission_sphere_radius = 0.20; _polvere.direction = Vector3.UP; _polvere.spread = 70; _polvere.gravity = Vector3(0.03, 0.02, 0); _polvere.initial_velocity_min = 0.05; _polvere.initial_velocity_max = 0.22; _polvere.scale_amount_min = 0.4; _polvere.local_coords = false; _polvere.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_polvere.color_ramp = Effetti._rampa([[0.0, Color(1, 1, 1, 0)], [0.2, Color(1, 1, 1, 1)], [1.0, Color(1, 1, 1, 0)]]); var b := BoneAttachment3D.new(); ossa.add_child(b); b.bone_idx = Scheletro.CHS; _polvere.position = Vector3(0, 0.12, -0.22); b.add_child(_polvere)
