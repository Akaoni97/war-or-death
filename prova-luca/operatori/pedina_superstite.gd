class_name PedinaSuperstite
extends Pedina
## Un operatore nella SOPRAVVIVENZA ZOMBIE: gli stessi modelli e gesti, piu finestre, ferri a due mani e l'arma trovata al posto della sua (GestiZombie).

const RAFFICHE := {Arsenale.Arma.POMPA: [1, 0.12], Arsenale.Arma.SILENZIATA: [3, 0.075]}
const VAMPE := {Arsenale.Arma.POMPA: 1.9, Arsenale.Arma.SILENZIATA: 0.35}
const SPARITA := Vector3.ONE * 0.02     # l'arma del modello e cucita addosso: mentre usa l'altra si ritira nel calcio

var quale := -1                         # arma trovata in mano, o -1
var _nuova: Node3D
var _ferro: Node3D


func imbraccia(q: int) -> void:
	if q == quale: return
	if _nuova != null: _nuova.queue_free(); _nuova = null
	quale = q; ossa.set_bone_pose_scale(Scheletro.ARMA, SPARITA if q >= 0 else Vector3.ONE)
	if q >= 0: _nuova = GestiZombie.arma(q); ossa.add_child(_nuova); _segui()
	impugna(false)


func impugna(speciale: bool) -> void:
	super(speciale)
	if not speciale and quale >= 0: raffica = RAFFICHE[quale]; grosso = VAMPE[quale]


func _segui() -> void:
	if _nuova != null: _nuova.transform = Transform3D(Basis(ossa.get_bone_pose_rotation(Scheletro.ARMA)) * Basis(ossa.g[Scheletro.J_GX], ossa.g[Scheletro.J_GY], ossa.g[Scheletro.J_GZ]).orthonormalized(), ossa.get_bone_pose_position(Scheletro.ARMA))
	if _ferro == null or not is_instance_valid(_ferro): return
	var m := ossa.palmi(); var su := (m[1] - m[0]).normalized(); var avanti := Vector3(sin(_yaw), 0, cos(_yaw)); avanti = (avanti - su * avanti.dot(su)).normalized()
	_ferro.global_transform = Transform3D(Basis(su.cross(avanti), su, avanti).scaled(Vector3.ONE * _size * 1.15), m[0] - su * 0.05)


func _passo(dt: float) -> void: super(dt); _segui()
func respira(dt: float) -> void: super(dt); _segui()
func metti(p: Scheletro.Posa) -> void: super(p); _segui()


## Il corpo che cade misura l'arma dalle ossa: per quel momento torna intera.
func _nasce(ostacoli: Array[AABB]) -> void: _intera(true); super(ostacoli); _intera(false)
func _corpo_fa(dt: float) -> void: _intera(true); super(dt); _intera(false)
func _intera(si: bool) -> void: if quale >= 0: ossa.set_bone_pose_scale(Scheletro.ARMA, Vector3.ONE if si else SPARITA)


# --- gesti

func rompi() -> void: _fai([[GestiZombie.calcio(ossa, 0), 0.20, 0.05], [GestiZombie.calcio(ossa, 1), 0.09, 0.13], [GestiZombie.calcio(ossa, 0.55), 0.14, 0.02]])


func ripulisci() -> void:
	_fai([[GestiZombie.telaio(ossa, Vector3(0.75, 0.05, 1)), 0.18, 0.0], [GestiZombie.telaio(ossa, Vector3(0.72, -0.42, 1)), 0.14, 0.02], [GestiZombie.telaio(ossa, Vector3(0.0, -0.46, 1)), 0.14, 0.0], [GestiZombie.telaio(ossa, Vector3(-0.62, -0.42, 1)), 0.14, 0.02],
		[GestiZombie.telaio(ossa, Vector3(-0.66, 0.08, 1)), 0.20, 0.06]])


## Dall'altra parte. Chi la chiama sa gia che la casella e libera.
func scavalca(to: Vector2i) -> void:
	face(to - cell); cell = to; var da := position; var a := Mappa.at(to)
	if not _vivo(): position = a; return
	_base.visible = false; ring.visible = false
	_fai([[GestiZombie.scavalca(ossa, 0), 0.20, 0.02], [GestiZombie.scavalca(ossa, 1), 0.20, 0.0], [GestiZombie.scavalca(ossa, 2), 0.20, 0.02], [GestiZombie.scavalca(ossa, 3), 0.20, 0.06]])
	var tw := create_tween(); tw.tween_method(func(t: float) -> void: position = da.lerp(a, _strada(t)), 0.0, 1.0, GestiZombie.SCAVALCA); await tw.finished
	if is_instance_valid(self) and hp > 0: _base.visible = true; ring.visible = true


## Prima si avvicina al parapetto, poi ci sta sopra, poi scende.
static func _strada(t: float) -> float: return lerpf(0.0, 0.16, smoothstep(0.0, 0.2, t)) + 0.32 * smoothstep(0.22, 0.52, t) + 0.52 * smoothstep(0.52, 0.92, t)


## Un colpo a due mani col ferro trovato.
func colpisci(q: int) -> void:
	if not _vivo(): return
	_togli_ferro(); _ferro = GestiZombie.ferro(q); add_child(_ferro)
	_fai([[GestiZombie.dall_alto(ossa, 0), 0.22, 0.05], [GestiZombie.dall_alto(ossa, 1), 0.10, 0.16], [GestiZombie.dall_alto(ossa, 0.6), 0.16, 0.0]])
	if _gesto != null: _gesto.finished.connect(_togli_ferro)
	get_tree().create_timer(1.6).timeout.connect(_togli_ferro)


func _togli_ferro() -> void: if _ferro != null and is_instance_valid(_ferro): _ferro.queue_free(); _ferro = null


## Ha trovato un'arma: la alza e la guarda.
func ammira(q: int) -> void:
	if not _vivo(): return
	if not Arsenale.ARMI[q].vicino: imbraccia(q); _fai([[GestiZombie.telaio(ossa, Vector3(0.5, 0.55, 1)), 0.22, 0.45]]); return
	_togli_ferro(); _ferro = GestiZombie.ferro(q); add_child(_ferro); _fai([[GestiZombie.dall_alto(ossa, 0.75), 0.24, 0.5]])
	if _gesto != null: _gesto.finished.connect(_togli_ferro)
	get_tree().create_timer(1.4).timeout.connect(_togli_ferro)
