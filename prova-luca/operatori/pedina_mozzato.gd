class_name PedinaMozzato
extends PedinaMorto
## Il mutante senza gambe del Colosso, dalla sacca alla fine: bozzo che cresce, mutante attaccato che si agita, preso in mano e tirato, e poi a terra a forza di braccia.
## E sempre la stessa unita e lo stesso pezzo. Finche e attaccato segue la sua culla (PedinaColosso.culla) a ogni fotogramma.

enum {SACCA, ATTACCATO, PRESO, VOLA, LIBERO}
const DENTRO := 0.86         # il punto del modello che sta nella culla: il bacino e poco sotto
const VOLO := 0.72           # secondi in aria
const ESCE := 0.70           # da nasce() a quando e tutto fuori
var stato := SACCA
var capo: PedinaColosso      # a chi e attaccato
var quale := 0               # in quale culla
var sacca := MeshInstance3D.new()
var _fuori := 0.0            # quanto e uscito: 0 niente, 1 tutto
var _gonfia := 0.0           # quanto e cresciuta la sacca
var _tempo := 0.0


func setup(u: Unit, mat: Material, col: Color) -> void:
	super(u, mat, col); _tempo = u.id * 1.37; var z := u as UnitaZombie; quale = maxi(0, z.attacco)
	sacca.mesh = load("res://operatori/modelli/zombie_bozzo_m.res"); var m := mat.duplicate() as ShaderMaterial; m.set_shader_parameter("ossa", 0.0); sacca.material_override = m; sacca.visible = false; add_child(sacca)
	if z.tipo == Zombie.Tipo.MOZZATO: stato = LIBERO; return
	ring.visible = false


## Da adesso sta addosso a lui. subito: senza vederlo crescere.
func attacca(a: PedinaColosso, posto: int, maturo: bool, subito := false) -> void:
	capo = a; quale = posto; stato = ATTACCATO if maturo else SACCA; ring.visible = false; razza = T.BOZZO; _fuori = 1.0 if maturo else 0.0; _gonfia = 1.0 if subito and not maturo else 0.0
	fig.visible = maturo; sacca.visible = not maturo; face(a.verso); _segui(); set_process(true)
	if not subito and not maturo: create_tween().tween_property(self, "_gonfia", 1.0, 0.95).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func alto() -> float: return 0.80 if stato == LIBERO else (0.55 if stato == SACCA else 0.95)
func rest(b: Board) -> void: if stato == LIBERO: super(b)
func addosso_a_lui() -> bool: return stato < VOLA and capo != null


## La sacca si apre e lui viene fuori, coperto di roba.
func nasce() -> void:
	stato = ATTACCATO; fig.visible = true; _si_macchia(0.5); set_process(true); var tw := create_tween(); tw.set_parallel(); tw.tween_property(self, "_fuori", 1.0, ESCE).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); tw.tween_property(self, "_gonfia", 0.0, 0.30).set_trans(Tween.TRANS_QUAD)


func afferrato_da_lui() -> void: stato = PRESO


## Lasciato andare: vola a testa avanti, gira su se stesso, atterra di petto e striscia.
func vola(a: Vector2i) -> void:
	stato = VOLA; var da := fig.global_position; var giro0 := fig.global_basis.orthonormalized(); cell = a; var end := Mappa.at(a); var v := Vector3(end.x - da.x, 0, end.z - da.z); _yaw = atan2(v.x, v.z); _yaw_meta = _yaw
	var arrivo := Basis(Vector3.UP, _yaw); var alto_ := 0.7 + 0.10 * v.length(); var inizio := fig.global_position; position = end
	var tw := create_tween(); tw.tween_method(func(t: float) -> void:
		var p := inizio.lerp(end + Vector3(0, 0.012, 0), t); p.y += alto_ * 4.0 * t * (1 - t); var lungo_ := Basis(arrivo.x, lerpf(0.0, TAU, t)) * giro0.slerp(arrivo, smoothstep(0.1, 0.9, t))
		fig.global_basis = lungo_.scaled(Vector3.ONE * _size); fig.global_position = p; _ora = Scheletro.Posa.mix(_agita(_tempo * 2.4, 1.0), _striscia(0.0), smoothstep(0.55, 1.0, t)); ossa.applica(_ora), 0.0, 1.0, VOLO)
	await tw.finished
	if not is_inside_tree(): return
	stato = LIBERO; razza = T.MOZZATO; _pose.ready = _striscia(0.0); _pose.kneel = _pose.ready; _pose.aim = _pose.ready; fig.position = Vector3(0, 0.012, 0); _ora = _striscia(0.0); _a = _ora; _da = _ora; _t = 1.0; _orienta(); ossa.applica(_ora); ring.visible = true; posa = "ready"; sacca.visible = false; set_process(false)
	_fai([[_schiacciato(), 0.08, 0.26], [_striscia(0.25), 0.26, 0.0]])


static func _schiacciato() -> Scheletro.Posa: var p := _striscia(0.0); p.chs_q = Scheletro.giro(86); p.head_q = Scheletro.giro(40, 30); return _mani(p, Vector3(0.52, 0.06, 0.30), Vector3(-0.50, 0.06, 0.22))


## Attaccato per il bacino, si agita: cerca di afferrare chi passa. Il modello sta dritto, la culla lo gira.
static func _agita(t: float, forza: float) -> Scheletro.Posa:
	var p := Scheletro.Posa.new(); var a := sin(t * 2.1); var b := sin(t * 1.37 + 1.0); var c := sin(t * 3.3 + 2.0); p.pel = Vector3(0, 0.95, 0); p.chs_q = Scheletro.giro(18 + 14 * b * forza, 16 * a * forza, 12 * c * forza); p.head_q = Scheletro.giro(-14 + 10 * c * forza, 26 * a * forza, 10 * b * forza)
	return _mani(p, Vector3(0.34 + 0.10 * b, 1.46 + 0.24 * a * forza, 0.46 + 0.14 * c), Vector3(-0.34 + 0.10 * a, 1.42 - 0.26 * a * forza, 0.44 - 0.14 * b))
static func _raccolto() -> Scheletro.Posa: var p := Scheletro.Posa.new(); p.pel = Vector3(0, 0.80, 0); p.chs_q = Scheletro.giro(64); p.head_q = Scheletro.giro(50); return _mani(p, Vector3(0.12, 0.98, 0.26), Vector3(-0.12, 0.98, 0.26))


## Incollato alla culla, o alla mano che lo ha strappato.
func _segui() -> void:
	if capo == null or not is_instance_valid(capo): return
	var c := capo.culla(quale); var s := _size
	if stato == PRESO: var m := capo.in_mano(quale); position = m - Vector3(0, 0.8, 0); fig.global_basis = (Basis(c.basis.z, 0.5 * sin(_tempo * 9.0)) * c.basis).scaled(Vector3.ONE * s); fig.global_position = m - fig.global_basis * Vector3(0, 1.08, 0); return
	position = c.origin + c.basis.y * 0.30 - Vector3(0, 0.8, 0); var k := maxf(0.02, _fuori)
	fig.global_basis = c.basis.scaled(Vector3.ONE * s * lerpf(0.55, 1.0, k)); fig.global_position = c.origin - fig.global_basis * Vector3(0, DENTRO + 0.42 * (1 - k), 0)
	if sacca.visible:
		var q := maxf(0.02, _gonfia) * (1.0 + 0.045 * sin(_tempo * 3.2) + 0.03 * sin(_tempo * 7.7)); sacca.global_basis = c.basis.scaled(Vector3(q, q * (1.0 + 0.05 * sin(_tempo * 3.2 + 1.5)), q) * s); sacca.global_position = c.origin - c.basis.y * 0.10; sacca.visible = _gonfia > 0.02 or stato == SACCA


func _passo(dt: float) -> void:
	if stato == LIBERO or posa == "morto": super(dt); return
	if stato == VOLA: _tempo += dt; return
	_tempo += dt
	if posa == "spento": ossa.applica(Scheletro.Posa.mix(_agita(0.0, 0.0), _raccolto(), 0.45)); _tempo -= dt; _segui(); return
	if stato != SACCA: ossa.applica(Scheletro.Posa.mix(_raccolto(), _agita(_tempo * (2.0 if stato == PRESO else 1.0), 1.0), clampf(_fuori, 0, 1)))
	_segui()


func _in_piedi() -> Scheletro.Posa: return _striscia(0.0)
func andatura(f: float) -> Scheletro.Posa: return _striscia(f)
func morde() -> void: _fai([[_afferra_basso(0.0), 0.20, 0.03], [_afferra_basso(1.0), 0.10, 0.20], [_afferra_basso(0.6), 0.12, 0.10]])
func urla() -> void: if stato == LIBERO: morde()
func accusa(dir: Vector3, arma: String, ostacoli: Array[AABB]) -> void:
	if stato == LIBERO: super(dir, arma, ostacoli)
	else: _si_macchia(0.4)


## Se cade lui, chi ha addosso si spegne e resta dov'e.
func _spento() -> bool: return capo != null and is_instance_valid(capo) and capo.posa == "morto" and stato <= ATTACCATO


func die(resta := 0.95, arma := "sfinito", dir := Vector3.ZERO, ostacoli: Array[AABB] = [], affonda := true) -> void:
	if _spento(): posa = "spento"; capo.visibility_changed.connect(func() -> void: if capo.sparito: visible = false); return
	if stato == SACCA: _muore(arma, dir, ostacoli); return
	await super(resta, arma, dir, ostacoli, affonda)


## La sacca scoppia e non resta niente. Un mutante ancora attaccato si stacca e cade giu.
func _muore(arma: String, dir: Vector3, ostacoli: Array[AABB]) -> void:
	if stato == SACCA: posa = "morto"; sacca.visible = false; fig.visible = false; ring.visible = false; set_process(false); a_terra.emit(position); return
	if stato != LIBERO:
		var t := fig.global_transform; position = Mappa.at(Vector2i(floori(t.origin.x), floori(t.origin.z))) if capo == null else Vector3(position.x, capo.position.y, position.z); fig.global_transform = t; sacca.visible = false
		if dir == Vector3.ZERO: dir = Vector3(sin(_yaw), 0, cos(_yaw))
	stato = LIBERO; super(arma, dir, ostacoli)


func steso(ostacoli: Array[AABB]) -> void:
	if stato == SACCA: _muore("sfinito", Vector3.ZERO, ostacoli); return
	super(ostacoli)
