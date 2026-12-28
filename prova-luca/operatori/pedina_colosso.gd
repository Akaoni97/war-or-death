class_name PedinaColosso
extends PedinaMorto
## IL COLOSSO sul tavolo: nove caselle, quattro metri. Modello: strumenti/colosso.py. Cammina a passi pesanti, da una manata, si strappa di dosso i mutanti (PedinaMozzato) e li tira.
## Due modi di lanciare, come ha chiesto Luca: quello davanti se lo strappa dalla bocca del ventre con due mani; quelli dietro li va a prendere dietro la spalla con una mano sola.

const COLPO := 0.52          # da schianta() a quando la mano arriva
const PRESA_DIETRO := 0.62   # da strappa() a quando la mano si chiude sul mutante
const PRESA_DAVANTI := 0.50
const TIRO_DIETRO := 0.66    # da quando lo stringe a quando lo lascia
const TIRO_DAVANTI := 0.78
const SPALLATA := 0.42       # da sfonda() a quando il muro cede
var sparito := false        # il pavimento se l'e preso
const CADUTA := 1.55         # da _muore a quando tocca terra
## Dove nascono i mutanti, in metri del modello, e da che parte crescono: davanti (la bocca nel ventre), dietro a sinistra, dietro a destra. Come Colosso.ATTACCHI.
const CULLE := [[Vector3(0.02, 1.10, 0.215), Vector3(0, 0.42, 1.0)], [Vector3(0.225, 1.60, -0.30), Vector3(0.50, 0.95, -0.50)], [Vector3(-0.225, 1.60, -0.30), Vector3(-0.50, 0.95, -0.50)]]
const MISURA_SUA := SCALE * 3.0   # GRANDE
const CADENZA := 0.5         # mezzo giro a casella: un passo
signal tonfo(dove: Vector3, forte: float)   # un piede, o tutto il corpo, tocca terra
var _culle: Array[Node3D] = []


func setup(u: Unit, mat: Material, col: Color) -> void:
	super(u, mat, col); _size = MISURA_SUA; _orienta(); fig.extra_cull_margin = 3.0
	for c: Array in CULLE: var n := Node3D.new(); add_child(n); _culle.append(n)
	_culla()


func _segna(_capo: bool) -> void: super(true); (ring.mesh as TorusMesh).inner_radius = 1.38; (ring.mesh as TorusMesh).outer_radius = 1.44; (ring.mesh as TorusMesh).rings = 64


## Dove sta adesso la culla `quale`, in giro per la scena: +Y e la direzione in cui cresce chi ci sta attaccato, +Z guarda avanti.
func culla(quale: int) -> Transform3D: return _culle[quale].global_transform
func _culla() -> void:
	var o := ossa.get_bone_pose(Scheletro.CHS); var f := Transform3D(fig.basis, fig.position)
	for i in _culle.size():
		var su: Vector3 = (CULLE[i][1] as Vector3).normalized(); var x := su.cross(Vector3.FORWARD if i > 0 else Vector3.DOWN).normalized(); var b := Basis(x, su, x.cross(su))
		if i > 0: b = Basis(-x, su, (-x).cross(su))
		var t := f * o * Transform3D(b, (CULLE[i][0] as Vector3) - ossa.g[Scheletro.J_VITA]); _culle[i].transform = Transform3D(t.basis.orthonormalized(), t.origin)


## Il palmo, in giro per la scena. 0 sinistra, 1 destra.
func palmo(i: int) -> Vector3:
	var f := ossa.get_bone_pose(Scheletro.FL + i * 2); var g := ossa.g; var v := g[Scheletro.J_POL + i * 3] - g[Scheletro.J_GOL + i * 3]
	return global_transform * (Transform3D(fig.basis, fig.position) * (f * (v * 1.22)))


# --- pose

func _in_piedi() -> Scheletro.Posa:
	var p := Scheletro.Posa.new(); p.pel = Vector3(0.02, 0.875, -0.03); p.pel_q = Scheletro.giro(5, 0, 0); p.chs_q = Scheletro.giro(17, 4, -2); p.head_q = Scheletro.giro(10, -6, 5)
	p.pie = [Vector3(0.225, 0.105, 0.08), Vector3(-0.235, 0.105, -0.09)]; p.polo = [Vector3(0.35, 0, 1), Vector3(-0.4, 0, 1)]; return _mani(p, Vector3(0.66, 0.62, 0.26), Vector3(-0.67, 0.58, 0.22))


## Un passo a casella. Il busto cade sulla gamba che appoggia, le braccia pendono in ritardo.
func andatura(f: float) -> Scheletro.Posa:
	const APPOGGIO := 0.62; var lungo := APPOGGIO / CADENZA / 2.0 / MISURA_SUA   # il piede a terra non scivola
	var o := sin(f * TAU); var c := cos(f * TAU); var p := Scheletro.Posa.new()
	p.pel = Vector3(0.085 * o, 0.865 + 0.026 * cos(f * 2 * TAU), 0.0); p.pel_q = Scheletro.giro(6, -9 * c, 6 * o); p.chs_q = Scheletro.giro(20 + 3 * cos(f * 2 * TAU), 11 * c, -9 * o); p.head_q = Scheletro.giro(8, -4 * c, 7 * o)
	for i in 2:
		var t := fposmod(f + 0.5 * i, 1.0); var x: float = [0.225, -0.235][i]
		if t < APPOGGIO: p.pie[i] = Vector3(x, 0.105, lerpf(lungo, -lungo, t / APPOGGIO)); p.pie_q[i] = Scheletro.giro(-14 * maxf(0, 1 - t * 9))
		else: var s := (t - APPOGGIO) / (1 - APPOGGIO); p.pie[i] = Vector3(x * (1 + 0.18 * sin(PI * s)), 0.105 + 0.15 * sin(PI * pow(s, 0.8)), lerpf(-lungo, lungo, s * s * (3 - 2 * s))); p.pie_q[i] = Scheletro.giro(lerpf(30, -14, s))
		p.polo[i] = Vector3(x * 1.6, 0, 1)
	var r := sin((f - 0.07) * TAU + PI / 2); return _mani(p, Vector3(0.66, 0.62 + 0.05 * absf(r), 0.22 - 0.26 * r), Vector3(-0.67, 0.62 + 0.05 * absf(r), 0.22 + 0.26 * r))


## La manata: k 0 carica dietro la spalla, 1 a terra davanti.
static func _manata(k: float) -> Scheletro.Posa:
	var p := Scheletro.Posa.new(); p.pel = Vector3(0, lerpf(0.90, 0.74, k), lerpf(-0.10, 0.14, k)); p.pel_q = Scheletro.giro(lerpf(-4, 14, k), lerpf(-16, 14, k)); p.chs_q = Scheletro.giro(lerpf(-10, 52, k), lerpf(-40, 28, k), lerpf(-6, 4, k)); p.head_q = Scheletro.giro(lerpf(2, 26, k), lerpf(-8, 6, k))
	p.pie = [Vector3(0.24, 0.105, lerpf(0.20, 0.34, k)), Vector3(-0.25, 0.105, -0.26)]; p.pie_q = [Quaternion.IDENTITY, Scheletro.giro(18 * k)]
	return _mani(p, Vector3(lerpf(0.52, 0.58, k), lerpf(1.02, 0.55, k), lerpf(0.42, 0.02, k)), Vector3(lerpf(-0.52, -0.05, k), lerpf(1.92, 0.22, k), lerpf(-0.30, 0.86, k)))


## Va a prendere quello dietro la spalla. s: +1 la sinistra, -1 la destra. k: 0 la mano sale, 1 lo stringe, 2 lo ha strappato sopra la testa, 3 il braccio e tutto avanti.
static func _dietro(k: int, s: float) -> Scheletro.Posa:
	var p := Scheletro.Posa.new(); var m: Vector3 = [Vector3(0.60, 1.62, -0.06), Vector3(0.44, 1.80, -0.34), Vector3(0.40, 2.04, -0.16), Vector3(0.16, 1.26, 0.86)][k]; var altra: Vector3 = [Vector3(-0.60, 0.72, 0.36), Vector3(-0.62, 0.78, 0.40), Vector3(-0.56, 1.02, 0.52), Vector3(-0.66, 0.76, -0.22)][k]
	p.pel = [Vector3(0, 0.875, -0.02), Vector3(-0.03 * s, 0.86, -0.04), Vector3(0.03 * s, 0.90, -0.12), Vector3(-0.02 * s, 0.82, 0.16)][k]; var busto: Array = [[8, 10, 4], [2, 22, 10], [-16, 26, 6], [40, -30, -4]][k]; p.chs_q = Scheletro.giro(busto[0], busto[1] * s, busto[2] * s)
	p.head_q = [Scheletro.giro(6, 24 * s, 0), Scheletro.giro(8, 46 * s, 8 * s), Scheletro.giro(-6, 8 * s, 0), Scheletro.giro(16, -8 * s, 0)][k]
	var avanti := 0.30 if k == 3 else 0.12; p.pie = [Vector3(0.24, 0.105, avanti if s < 0 else -0.22), Vector3(-0.25, 0.105, avanti if s > 0 else -0.22)]
	var a := Vector3(m.x * s, m.y, m.z); var b := Vector3(altra.x * s, altra.y, altra.z); return _mani(p, a if s > 0 else b, b if s > 0 else a)


## Quello davanti, con due mani: le affonda nella bocca del ventre, tira, lo alza sopra la testa e lo scaglia.
static func _davanti(k: int) -> Scheletro.Posa:
	var p := Scheletro.Posa.new(); var m: Vector3 = [Vector3(0.40, 1.00, 0.62), Vector3(0.17, 1.12, 0.50), Vector3(0.17, 1.98, 0.10), Vector3(0.19, 1.22, 0.86)][k]
	p.pel = [Vector3(0, 0.87, -0.03), Vector3(0, 0.83, -0.05), Vector3(0, 0.92, -0.10), Vector3(0, 0.80, 0.16)][k]; p.chs_q = Scheletro.giro([12, 30, -20, 42][k]); p.head_q = Scheletro.giro([26, 40, -14, 12][k])
	p.pie = [Vector3(0.24, 0.105, 0.16 if k < 3 else 0.34), Vector3(-0.25, 0.105, -0.20)]; return _mani(p, m, Vector3(-m.x, m.y, m.z))


static func _ruggito(k: float) -> Scheletro.Posa:
	var p := Scheletro.Posa.new(); p.pel = Vector3(0, lerpf(0.80, 0.91, k), lerpf(0.02, -0.06, k)); p.chs_q = Scheletro.giro(lerpf(40, -16, k)); p.head_q = Scheletro.giro(lerpf(36, -26, k)); p.pie = [Vector3(0.27, 0.105, 0.10), Vector3(-0.28, 0.105, -0.10)]
	return _mani(p, Vector3(lerpf(0.40, 0.86, k), lerpf(0.60, 1.16, k), lerpf(0.50, 0.24, k)), Vector3(lerpf(-0.40, -0.86, k), lerpf(0.60, 1.12, k), lerpf(0.50, 0.24, k)))


## Muro o macchina: testa bassa, una spalla avanti, e poi le braccia che spazzano.
static func _spalla(k: float) -> Scheletro.Posa:
	var p := Scheletro.Posa.new(); p.pel = Vector3(0, lerpf(0.88, 0.80, k), lerpf(-0.12, 0.16, k)); p.chs_q = Scheletro.giro(lerpf(4, 34, k), lerpf(26, -34, k)); p.head_q = Scheletro.giro(lerpf(10, 24, k), lerpf(-10, 16, k)); p.pie = [Vector3(0.24, 0.105, lerpf(0.06, 0.30, k)), Vector3(-0.25, 0.105, -0.24)]
	return _mani(p, Vector3(lerpf(0.72, 0.30, k), lerpf(1.10, 0.80, k), lerpf(-0.10, 0.82, k)), Vector3(lerpf(-0.60, -0.72, k), lerpf(1.00, 0.86, k), lerpf(0.40, 0.10, k)))


static func _ginocchio() -> Scheletro.Posa:
	var p := Scheletro.Posa.new(); p.pel = Vector3(0.04, 0.50, -0.06); p.pel_q = Scheletro.giro(8, 0, -4); p.chs_q = Scheletro.giro(14, -10, -8); p.head_q = Scheletro.giro(-18, 12, 12); p.pie = [Vector3(0.24, 0.105, 0.26), Vector3(-0.24, 0.13, -0.42)]; p.pie_q = [Quaternion.IDENTITY, Scheletro.giro(70)]; p.polo = [Vector3(0.35, 0.4, 1), Vector3(-0.3, -0.6, 0.8)]
	return _mani(p, Vector3(0.62, 0.40, 0.30), Vector3(-0.36, 1.02, 0.42))


static func _lungo() -> Scheletro.Posa:
	var p := Scheletro.Posa.new(); p.pel = Vector3(0.02, 0.215, -0.22); p.pel_q = Scheletro.giro(82, 0, 0); p.chs_q = Scheletro.giro(84, 6, 3); p.head_q = Scheletro.giro(70, 44, 0); p.pie = [Vector3(0.22, 0.11, -1.02), Vector3(-0.24, 0.11, -0.94)]; p.pie_q = [Scheletro.giro(86), Scheletro.giro(86, 20)]; p.polo = [Vector3(0.3, -1, 0.1), Vector3(-0.5, -1, 0.1)]
	return _mani(p, Vector3(0.74, 0.10, 0.50), Vector3(-0.62, 0.10, 0.02))


# --- mestieri

func schianta() -> void: _fai([[_manata(0.0), 0.40, 0.02], [_manata(1.0), 0.10, 0.42], [_manata(0.55), 0.30, 0.0]])
func sfonda() -> void: _fai([[_spalla(0.0), 0.32, 0.0], [_spalla(1.0), 0.12, 0.26]])
func urla() -> void: _fai([[_ruggito(0.0), 0.40, 0.08], [_ruggito(1.0), 0.16, 1.00], [_ruggito(0.6), 0.30, 0.0]])
func morde() -> void: schianta()


## quale: il posto di chi strappa. Lo stringe dopo PRESA_*, lo lascia dopo altri TIRO_*.
func strappa(quale: int) -> void:
	if quale == 0: _fai([[_davanti(0), 0.24, 0.04], [_davanti(1), 0.22, 0.14], [_davanti(2), 0.34, 0.10], [_davanti(3), 0.16, 0.34]])
	else: var s := 1.0 if quale == 1 else -1.0; _fai([[_dietro(0, s), 0.30, 0.0], [_dietro(1, s), 0.32, 0.10], [_dietro(2, s), 0.28, 0.08], [_dietro(3, s), 0.16, 0.34]])
static func presa(quale: int) -> float: return PRESA_DAVANTI if quale == 0 else PRESA_DIETRO
static func tiro(quale: int) -> float: return TIRO_DAVANTI if quale == 0 else TIRO_DIETRO
## Il punto da cui penzola chi tiene in mano.
func in_mano(quale: int) -> Vector3: return (palmo(0) + palmo(1)) / 2 if quale == 0 else palmo(0 if quale == 1 else 1)


func step(to: Vector2i, animate: bool) -> void:
	if to != cell: face(to - cell)
	cell = to
	if not animate: position = Mappa.at(to); return
	if posa != "ready": pose("ready")
	_corre = true; _attesa = 0.0; set_process(true); var from := position; var end := Mappa.at(to); var f0 := _fase
	var tw := create_tween(); tw.tween_method(func(t: float) -> void: position = from.lerp(end, t); _fase = f0 + t * CADENZA, 0.0, 1.0, PASSI[T.COLOSSO]); await tw.finished
	_attesa = 0.10; tonfo.emit(position + Vector3(sin(_yaw), 0, cos(_yaw)) * 0.8, 0.55)


func scavalca(to: Vector2i) -> void: await step(to, true)


## Un colpo lo fa solo trasalire: e troppo grosso per il corpo che cade.
func accusa(_dir: Vector3, _arma: String, _ostacoli: Array[AABB]) -> void:
	_si_macchia(0.07)
	if _vivo() and posa != "morto": _colpito = 0.55; set_process(true)


func _muore(_arma: String, _dir: Vector3, _ostacoli: Array[AABB]) -> void:
	_si_macchia(0.6); _ferma_gesto(); ring.visible = false; posa = "morto"; _corre = false; _corsa = 0.0
	if not _vivo(): _ora = _lungo(); _a = _ora; _da = _ora; _t = 1.0; ossa.applica(_ora); return
	_vai(_ginocchio(), 0.62); var tw := create_tween(); tw.tween_interval(0.62 + 0.45); tw.tween_callback(func() -> void: _vai(_lungo(), CADUTA - 1.07))
	tw.tween_interval(CADUTA - 1.07); tw.tween_callback(func() -> void: tonfo.emit(position + Vector3(sin(_yaw), 0, cos(_yaw)) * 1.4, 1.6); a_terra.emit(position))


## Resta li un momento, poi il pavimento se lo prende.
func die(_resta := 0.95, arma := "sfinito", dir := Vector3.ZERO, ostacoli: Array[AABB] = [], _affonda := true) -> void:
	_muore(arma, dir, ostacoli); var tw := create_tween(); tw.tween_interval(CADUTA + 5.0); tw.tween_property(self, "position:y", position.y - 1.9, 4.0); tw.tween_callback(func() -> void: sparito = true; visible = false); await get_tree().create_timer(CADUTA + 0.7).timeout


func steso(ostacoli: Array[AABB]) -> void:
	if posa != "morto": _muore("sfinito", Vector3.ZERO, ostacoli)
	if not _cadendo(): _ora = _lungo(); _a = _ora; _t = 1.0; ossa.applica(_ora); _culla()


func _passo(dt: float) -> void:
	if posa != "morto":
		super(dt); _culla(); return
	_t = minf(1.0, _t + dt / _dur); _ora = Scheletro.Posa.mix(_da, _a, _t * _t); ossa.applica(_ora); _culla()
	if _t >= 1.0 and _a.pel.y < 0.3: set_process(false)


## Respira lento, e con lui tutto quello che ha addosso.
func _vivi(b: Scheletro.Posa) -> Scheletro.Posa:
	var p := Scheletro.Posa.mix(b, b, 0.0); var v := smoothstep(0, 1, _vita); var o := sin(_ore * TAU / 6.4); var r := sin(_ore * TAU / 3.6)
	p.pel += Vector3(0.022 * o, 0.006 * r, 0) * v; p.chs_q = p.chs_q * Scheletro.giro(2.6 * r * v, 0, 2.2 * o * v); p.head_q = p.head_q * Scheletro.giro(-2.0 * r * v, 9.0 * sin(_ore * TAU / 9.1) * v, 0); return p
