class_name GestiZombie
## Le pose nuove della SOPRAVVIVENZA ZOMBIE: calcio del fucile nel vetro, telaio ripulito, finestra scavalcata, colpi a due mani. E i ferri che si vedono in mano.
## Misure in metri del modello, +Z avanti, come in Scheletro.

const CALCIO := 0.34           # da rompi() a quando il calcio tocca il vetro
const PASSATE := [0.30, 0.62, 0.94]     # quando il fucile finisce un lato del telaio
const SCAVALCA := 0.98
const COLPO := 0.36            # da colpisci() a quando il ferro arriva


## L'arma puntata dove si vuole: calcio in w, canna verso dir, tutto visto dal modello.
static func _punta(o: Scheletro, p: Scheletro.Posa, w: Vector3, dir: Vector3, su := Vector3.UP) -> Scheletro.Posa:
	var cb := Basis(p.chs_q); var c := p.pel + Basis(p.pel_q) * (o.g[Scheletro.J_VITA] - o.g[Scheletro.J_PEL]); p.arma = cb.transposed() * (w - c)
	p.arma_q = Quaternion((cb.transposed() * Basis.looking_at(dir, su, true) * Basis(o.g[Scheletro.J_GX], o.g[Scheletro.J_GY], o.g[Scheletro.J_GZ]).orthonormalized().transposed()).orthonormalized()); return p


## k: 0 carica, 1 il calcio e nel vetro.
static func calcio(o: Scheletro, k: float) -> Scheletro.Posa:
	var p := Scheletro.Posa.new(); p.pel = Vector3(0, lerpf(0.90, 0.88, k), lerpf(-0.10, 0.14, k)); p.pel_q = Scheletro.giro(lerpf(-3, 6, k), lerpf(-22, 14, k)); p.chs_q = Scheletro.giro(lerpf(-6, 14, k), lerpf(-34, 26, k)); p.head_q = Scheletro.giro(4, lerpf(-6, 4, k))
	p.pie = [Vector3(0.17, 0.105, lerpf(0.18, 0.30, k)), Vector3(-0.20, 0.105, -0.26)]; p.pie_q = [Quaternion.IDENTITY, Scheletro.giro(0, -20)]
	return _punta(o, p, Vector3(lerpf(-0.24, 0.0, k), lerpf(1.18, 1.02, k), lerpf(0.02, 0.60, k)), Vector3(lerpf(0.55, 0.30, k), lerpf(0.75, 0.62, k), lerpf(0.15, -0.72, k)), Vector3(0, 0.3, 1))


## Il fucile gira lungo il telaio. dove: verso cui punta la canna.
static func telaio(o: Scheletro, dove: Vector3) -> Scheletro.Posa:
	var p := Scheletro.Posa.new(); var g := rad_to_deg(atan2(dove.x, dove.z)); p.pel = Vector3(0, 0.90, 0.02); p.pel_q = Scheletro.giro(2, g * 0.25); p.chs_q = Scheletro.giro(12, g * 0.55); p.head_q = Scheletro.giro(16, g * 0.4)
	p.pie = [Vector3(0.18, 0.105, 0.20), Vector3(-0.20, 0.105, -0.20)]; return _punta(o, p, Vector3(-0.14, 1.06, 0.02), dove)


## Scavalcare: 0 mani sul parapetto, 1 prima gamba di la, 2 a cavallo, 3 giu.
static func scavalca(o: Scheletro, k: int) -> Scheletro.Posa:
	var p: Scheletro.Posa
	match k:
		0: p = o.lavoro(0.84, 0.0, 28, 0, Vector3(0.24, 0.52, 0.50), Vector3(-0.24, 0.52, 0.50))
		1: p = o.lavoro(0.93, 0.02, 24, -10, Vector3(0.30, 0.50, 0.24), Vector3(-0.26, 0.52, 0.30)); p.pie = [Vector3(0.17, 0.62, 0.44), Vector3(-0.17, 0.105, -0.16)]; p.pie_q = [Scheletro.giro(-12), Scheletro.giro(30)]
		2: p = o.lavoro(0.95, 0.06, 20, 14, Vector3(0.36, 0.60, 0.16), Vector3(-0.30, 0.50, -0.02)); p.pie = [Vector3(0.14, 0.14, 0.36), Vector3(-0.20, 0.60, -0.26)]; p.pie_q = [Quaternion.IDENTITY, Scheletro.giro(38)]; p.polo[1] = Vector3(-0.8, 0.2, 0.8)
		_: p = o.lavoro(0.70, 0.04, 30, 0, Vector3(0.28, 0.62, 0.34), Vector3(-0.28, 0.66, 0.26)); p.pie = [Vector3(0.17, 0.105, 0.24), Vector3(-0.18, 0.105, -0.18)]; p.pie_q = [Quaternion.IDENTITY, Scheletro.giro(24)]
	return p


## A due mani, dall'alto in basso. k: 0 sopra la spalla, 1 addosso.
static func dall_alto(o: Scheletro, k: float) -> Scheletro.Posa:
	var p := o.lavoro(lerpf(0.93, 0.82, k), lerpf(-0.08, 0.16, k), lerpf(-10, 30, k), lerpf(-26, 18, k), Vector3(lerpf(-0.06, 0.06, k), lerpf(1.52, 0.86, k), lerpf(0.12, 0.34, k)), Vector3(lerpf(-0.22, 0.02, k), lerpf(1.66, 0.84, k), lerpf(-0.02, 0.62, k)))
	p.head_q = Scheletro.giro(lerpf(0, 14, k), lerpf(-8, 6, k)); p.pie = [Vector3(0.17, 0.105, lerpf(0.06, 0.34, k)), Vector3(-0.20, 0.105, -0.24)]; return p


# --- i morti e le finestre

## 0 sbatte sul parapetto, 1 ci si trascina sopra di pancia, 2 cade di la.
static func striscia(k: int) -> Scheletro.Posa:
	var p := Scheletro.Posa.new()
	match k:
		0: p.pel = Vector3(0, 0.84, 0.05); p.chs_q = Scheletro.giro(48, 6, 5); p.head_q = Scheletro.giro(6, 0, 14); return PedinaZombie._libera(p, Vector3(0.24, 0.30, 0.48), Vector3(-0.24, 0.34, 0.46))
		1: p.pel = Vector3(0, 0.66, -0.06); p.pel_q = Scheletro.giro(70); p.chs_q = Scheletro.giro(98, 0, 8); p.head_q = Scheletro.giro(52, 10, 10); p.pie = [Vector3(0.14, 0.62, -0.78), Vector3(-0.16, 0.44, -0.72)]; p.pie_q = [Scheletro.giro(80), Scheletro.giro(70)]; p.polo = [Vector3(0.1, -1, 0.1), Vector3(-0.1, -1, 0.1)]; return PedinaZombie._libera(p, Vector3(0.22, 0.52, 0.34), Vector3(-0.24, 0.56, 0.22))
		_: p.pel = Vector3(0, 0.40, -0.10); p.pel_q = Scheletro.giro(50); p.chs_q = Scheletro.giro(74, 0, -10); p.head_q = Scheletro.giro(20, 0, -14); p.pie = [Vector3(0.15, 0.12, -0.42), Vector3(-0.17, 0.14, -0.56)]; p.pie_q = [Scheletro.giro(60), Scheletro.giro(70)]; p.polo = [Vector3(0.2, -0.8, 0.8), Vector3(-0.2, -0.8, 0.8)]; return PedinaZombie._libera(p, Vector3(0.26, 0.34, 0.36), Vector3(-0.26, 0.30, 0.40))


## Il corridore la salta e basta.
static func salta() -> Scheletro.Posa:
	var p := Scheletro.Posa.new(); p.pel = Vector3(0, 1.02, 0); p.pel_q = Scheletro.giro(16); p.chs_q = Scheletro.giro(34, 8, 0); p.head_q = Scheletro.giro(-6); p.pie = [Vector3(0.18, 0.62, 0.34), Vector3(-0.20, 0.52, -0.36)]; p.pie_q = [Scheletro.giro(-10), Scheletro.giro(60)]
	return PedinaZombie._libera(p, Vector3(0.36, 0.20, 0.30), Vector3(-0.38, 0.30, 0.10))


# --- ferri e armi: modelli fatti di pezzi semplici, si vedono in piccolo

static func _mat(c: Color, metallo := 0.0, ruvido := 0.7) -> StandardMaterial3D: var m := StandardMaterial3D.new(); m.albedo_color = c; m.metallic = metallo; m.roughness = ruvido; return m
static func _metti(su: Node3D, mesh: Mesh, p: Vector3, m: Material, r := Vector3.ZERO) -> void: var n := MeshInstance3D.new(); n.mesh = mesh; n.position = p; n.rotation_degrees = r; n.material_override = m; su.add_child(n)
static func _scatola(x: float, y: float, z: float) -> BoxMesh: var b := BoxMesh.new(); b.size = Vector3(x, y, z); return b
static func _tubo(r0: float, r1: float, l: float) -> CylinderMesh: var c := CylinderMesh.new(); c.top_radius = r1; c.bottom_radius = r0; c.height = l; c.radial_segments = 10; c.rings = 0; return c


## Un ferro da vicino: impugnatura nell'origine, testa verso +Y, taglio verso +Z.
static func ferro(quale: int) -> Node3D:
	var n := Node3D.new()
	match quale:
		Arsenale.Arma.PIEDE: var f := PiedeDiPorco._ferro(); f.rotation_degrees.x = 180; f.position.y = PiedeDiPorco.LUNGO; n.add_child(f)
		Arsenale.Arma.MAZZA:
			_metti(n, _tubo(0.019, 0.036, 0.66), Vector3(0, 0.31, 0), _mat(Color(0.46, 0.29, 0.14))); _metti(n, _tubo(0.024, 0.024, 0.17), Vector3(0, 0.09, 0), _mat(Color(0.12, 0.12, 0.13))); var chiodo := _mat(Color(0.75, 0.77, 0.80), 0.9, 0.3)
			for i in 12: var a := i * 2.4; _metti(n, _tubo(0.004, 0.001, 0.075), Vector3(cos(a) * 0.045, 0.42 + i * 0.017, sin(a) * 0.045), chiodo, Vector3(rad_to_deg(sin(a)) * 1.57, 0, -rad_to_deg(cos(a)) * 1.57))
		_:
			_metti(n, _tubo(0.016, 0.018, 0.70), Vector3(0, 0.33, 0), _mat(Color(0.52, 0.34, 0.16))); _metti(n, _scatola(0.035, 0.085, 0.10), Vector3(0, 0.62, 0.0), _mat(Color(0.62, 0.05, 0.03), 0.3, 0.5)); var lama := PrismMesh.new(); lama.size = Vector3(0.17, 0.09, 0.022)
			_metti(n, lama, Vector3(0, 0.62, 0.095), _mat(Color(0.80, 0.83, 0.86), 0.9, 0.25), Vector3(-90, 90, 0)); _metti(n, _tubo(0.018, 0.002, 0.09), Vector3(0, 0.62, -0.09), _mat(Color(0.62, 0.05, 0.03), 0.3, 0.5), Vector3(-90, 0, 0))
	return n


## Una seconda arma: calcio nell'origine, canna verso +Z, sopra +Y. Lunga come quelle degli operatori.
static func arma(quale: int) -> Node3D:
	var n := Node3D.new(); var nero := _mat(Color(0.075, 0.08, 0.085), 0.55, 0.42); var legno := _mat(Color(0.42, 0.22, 0.09), 0.0, 0.55)
	if quale == Arsenale.Arma.POMPA:
		_metti(n, _scatola(0.045, 0.12, 0.24), Vector3(0, -0.015, 0.09), legno, Vector3(6, 0, 0)); _metti(n, _scatola(0.05, 0.085, 0.24), Vector3(0, 0.03, 0.32), nero); _metti(n, _tubo(0.019, 0.019, 0.56), Vector3(0, 0.05, 0.70), nero, Vector3(90, 0, 0))
		_metti(n, _tubo(0.017, 0.017, 0.46), Vector3(0, 0.008, 0.65), nero, Vector3(90, 0, 0)); _metti(n, _scatola(0.058, 0.058, 0.19), Vector3(0, 0.0, 0.60), legno); _metti(n, _scatola(0.036, 0.11, 0.05), Vector3(0, -0.055, 0.26), legno, Vector3(24, 0, 0))
	else:
		_metti(n, _scatola(0.05, 0.10, 0.30), Vector3(0, 0.02, 0.30), nero); _metti(n, _scatola(0.018, 0.018, 0.20), Vector3(0, 0.04, 0.08), nero); _metti(n, _scatola(0.03, 0.11, 0.02), Vector3(0, 0.0, -0.01), nero); _metti(n, _scatola(0.034, 0.12, 0.05), Vector3(0, -0.07, 0.24), nero, Vector3(16, 0, 0))
		_metti(n, _scatola(0.03, 0.21, 0.045), Vector3(0, -0.12, 0.38), _mat(Color(0.16, 0.17, 0.17), 0.6, 0.4), Vector3(-8, 0, 0)); _metti(n, _tubo(0.032, 0.032, 0.32), Vector3(0, 0.035, 0.61), _mat(Color(0.05, 0.052, 0.055), 0.4, 0.6), Vector3(90, 0, 0)); _metti(n, _scatola(0.02, 0.035, 0.05), Vector3(0, 0.088, 0.34), nero)
	return n
