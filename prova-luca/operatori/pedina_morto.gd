class_name PedinaMorto
extends PedinaZombie
## I morti della v0.71 sul tavolo: undici razze, ognuna col suo corpo e il suo modo di muoversi, tutti col cerchiolino viola.
## Per chi c'e sopra (PedinaZombie) "tipo" resta l'andatura piu simile; quella vera e "razza". Modelli: strumenti/morti.py. Gli infetti sono quelli di prima.

const T := Zombie.Tipo
const VIOLA := Color(0.74, 0.36, 1.0)        # il colore dei morti: nessun operatore ce l'ha
const ANELLO := Color(0.44, 0.20, 0.68)      # il cerchiolino a terra: spento, non fa luce
const CAPO := Color(0.66, 0.26, 0.92)         # i boss
## I modelli di ogni razza. Chi ne ha piu d'uno prende faccia e vestiti da UnitaZombie.persona.
const GENTE: Array[String] = ["vagante_commesso", "vagante_cliente", "vagante_operaio", "vagante_nonno", "vagante_ragazzo", "vagante_guardia"]
const FILE := {T.VAGANTE: GENTE, T.CORRIDORE: ["corridore", "corridore_donna"], T.URLATORE: ["urlatore"], T.CANE: ["cane"], T.STRISCIANTE: GENTE, T.BESTIONE: ["bestione"], T.VOMITATORE: ["vomitatore"], T.GONFIO: ["gonfio"], T.CORAZZATO: ["corazzato"], T.MACELLAIO: ["macellaio"], T.VEDOVA: ["vedova"], T.CARRELLISTA: ["carrellista"], T.FINTO: GENTE, T.BRUCIATO: ["bruciato"], T.OSPITE: ["ospite"], T.CIECO: ["cieco"], T.SPOROSO: ["sporoso"], T.COLOSSO: ["colosso"], T.BOZZO: ["mozzato", "mozzato_due"], T.MOZZATO: ["mozzato", "mozzato_due"]}
const ANDATURE := {T.CORRIDORE: T.CORRIDORE, T.CANE: T.CORRIDORE, T.URLATORE: T.URLATORE, T.VEDOVA: T.URLATORE}
const GRANDE := {T.VAGANTE: 1.03, T.CORRIDORE: 0.97, T.URLATORE: 1.0, T.CANE: 1.06, T.STRISCIANTE: 1.0, T.BESTIONE: 1.24, T.VOMITATORE: 1.02, T.GONFIO: 1.10, T.CORAZZATO: 1.05, T.MACELLAIO: 1.30, T.VEDOVA: 1.16, T.CARRELLISTA: 1.04, T.FINTO: 1.03, T.BRUCIATO: 1.05, T.OSPITE: 1.05, T.CIECO: 1.07, T.SPOROSO: 1.03, T.COLOSSO: 3.0, T.BOZZO: 1.30, T.MOZZATO: 1.30}
## Secondi per casella.
const PASSI := {T.VAGANTE: 0.40, T.CORRIDORE: 0.17, T.URLATORE: 0.30, T.CANE: 0.13, T.STRISCIANTE: 0.66, T.BESTIONE: 0.62, T.VOMITATORE: 0.42, T.GONFIO: 0.46, T.CORAZZATO: 0.40, T.MACELLAIO: 0.46, T.VEDOVA: 0.42, T.CARRELLISTA: 0.30, T.FINTO: 0.40, T.BRUCIATO: 0.27, T.OSPITE: 0.38, T.CIECO: 0.36, T.SPOROSO: 0.44, T.COLOSSO: 1.35, T.BOZZO: 0.56, T.MOZZATO: 0.56}
const SGUARDI := {T.CORRIDORE: Color(1.0, 0.26, 0.40), T.URLATORE: Color(0.72, 0.90, 1.0), T.CANE: Color(1.0, 0.26, 0.40), T.VOMITATORE: Color(0.55, 1.0, 0.20), T.GONFIO: Color(1.0, 0.55, 0.12), T.MACELLAIO: Color(1.0, 0.25, 0.75), T.VEDOVA: Color(1.0, 0.25, 0.75), T.BRUCIATO: Color(1.0, 0.58, 0.16), T.SPOROSO: Color(0.95, 0.90, 0.62), T.COLOSSO: Color(1.0, 0.52, 0.12), T.BOZZO: Color(1.0, 0.52, 0.12), T.MOZZATO: Color(1.0, 0.52, 0.12)}
const ALTEZZA := {T.CANE: 1.06, T.STRISCIANTE: 0.78, T.BESTIONE: 1.74, T.MACELLAIO: 1.86, T.VEDOVA: 1.72, T.VOMITATORE: 1.66, T.BRUCIATO: 1.78, T.OSPITE: 1.66, T.CIECO: 1.80, T.COLOSSO: 4.15, T.BOZZO: 1.30, T.MOZZATO: 0.80}
const VOMITO := 0.44     # da vomita() a quando esce
const GANCIO := 0.34     # da aggancia() a quando la catena parte
const EVOCA := 0.95      # da evoca() a quando i corpi si muovono
var razza := Zombie.Tipo.VAGANTE
var _ferite := 0.0


static func sguardo(r: Zombie.Tipo) -> Color: return SGUARDI.get(r, Color(0.90, 0.55, 1.0))
func colore() -> Color: return CAPO if razza in Bestiario.BOSS and not infetto else VIOLA
func alto() -> float: return 1.58 if infetto else ALTEZZA.get(razza, 1.58)


func setup(u: Unit, mat: Material, _col: Color) -> void:
	var z := u as UnitaZombie; razza = z.tipo; var col := CAPO if z.boss() else VIOLA
	if z.era >= 0: super(u, mat, col)
	else:
		unit_id = u.id; cell = u.cell; position = Mappa.at(cell); _ore = u.id * 7.31; tipo = ANDATURE.get(razza, T.VAGANTE); _size = SCALE * GRANDE[razza] * (1.0 + 0.03 * sin(z.persona * 2.4)); _fase = fposmod(unit_id * 0.37, 1.0)   # nessuno e alto uguale, nessuno marcia al passo
		if razza == T.CANE: ossa.free(); ossa = ScheletroCane.new()
		var suoi: Array = FILE[razza]; fig.mesh = load("res://operatori/modelli/zombie_%s_m.res" % suoi[posmod(z.persona, suoi.size())]); ossa.prepara(fig.mesh.get_meta("giunti")); fig.add_child(ossa); Scheletro.sagoma(fig.mesh, 1)
		fig.skin = ossa.create_skin_from_rest_transforms(); fig.skeleton = fig.get_path_to(ossa)
		if mat is ShaderMaterial: mat.set_shader_parameter("ossa", 1.0)
		fig.extra_cull_margin = 1.2; fig.material_override = mat; fig.position.y = 0.05; add_child(fig); add_child(_base); add_child(ring)
		_pose = {ready = _in_piedi(), aim = afferra(0.0), kneel = _a_terra()}
		if razza == T.CANE: _pose.aim = ScheletroCane.azzanna(0.0); _pose.kneel = ScheletroCane.azzanna(0.0)
		elif razza == T.STRISCIANTE: _pose.kneel = _pose.ready; _taglia_in_due()
		_ora = _pose.ready; _a = _ora; _da = _ora; ossa.applica(_ora)
		face([Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)][unit_id % 4]); _yaw = _yaw_meta; _orienta(); set_process(false)
	_segna(z.boss())


## Chi e un morto lo dicono il cerchiolino viola e lo stemma sul nome. Niente pedana e niente luci: i piedi stanno sul pavimento (Luca, 25/12/2026).
func _segna(capo: bool) -> void:
	_base.mesh = null; fig.position.y = 0.012; var r := 0.40 if capo else 0.32
	var t := TorusMesh.new(); t.inner_radius = r; t.outer_radius = r + (0.035 if capo else 0.024); t.rings = 36; t.ring_segments = 6; ring.mesh = t; ring.position.y = 0.03; ring.scale.y = 0.5; ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; ring.material_override = glow(ANELLO, 1.0)


## Gli restano il busto e quello che si trascina dietro.
func _taglia_in_due() -> void:
	for i in [Scheletro.TL, Scheletro.SL, Scheletro.FTL, Scheletro.TR, Scheletro.SR, Scheletro.FTR]: ossa.set_bone_pose_scale(i, Vector3.ONE * 0.001)
	var b := MeshInstance3D.new(); b.mesh = load("res://operatori/modelli/zombie_budella_m.res"); b.material_override = fig.material_override; b.skin = fig.skin; b.extra_cull_margin = 1.2; fig.add_child(b); b.skeleton = b.get_path_to(ossa)


## Piu colpi prende, piu sangue ha addosso.
func _si_macchia(quanto: float) -> void: _ferite = clampf(_ferite + quanto, 0.0, 1.0); fig.set_instance_shader_parameter("ferite", _ferite)


# --- come stanno e come camminano

## Le mani dove dico io, in metri del modello: dal busto le vede la Posa.
static func _mani(p: Scheletro.Posa, sin: Vector3, des: Vector3) -> Scheletro.Posa:
	var c := p.pel + p.pel_q * Vector3(0, 0.08, 0); var q := p.chs_q.inverse(); return _libera(p, q * (sin - c), q * (des - c))


func _in_piedi() -> Scheletro.Posa:
	var p := Scheletro.Posa.new(); var l := 1.0 if unit_id % 2 == 0 else -1.0
	match razza:
		T.CANE: return ScheletroCane.fermo()
		T.STRISCIANTE: return _striscia(0.0)
		T.BESTIONE: p.pel = Vector3(0.02 * l, 0.89, 0); p.chs_q = Scheletro.giro(20, 5 * l, -4 * l); p.head_q = Scheletro.giro(6, -6 * l, 5 * l); return _mani(p, Vector3(0.52, 0.82, 0.24), Vector3(-0.54, 0.86, 0.20))
		T.GONFIO: p.pel = Vector3(0, 0.92, -0.02); p.chs_q = Scheletro.giro(-5, 0, 3 * l); p.head_q = Scheletro.giro(12, 8 * l, 14 * l); return _mani(p, Vector3(0.50, 0.98, 0.16), Vector3(-0.50, 1.00, 0.18))
		T.VOMITATORE: p.pel = Vector3(0, 0.91, -0.02); p.chs_q = Scheletro.giro(24, 6 * l, 5 * l); p.head_q = Scheletro.giro(2, 0, -14 * l); return _mani(p, Vector3(0.14, 1.12, 0.38), Vector3(-0.34, 0.86, 0.26))
		T.CORAZZATO: p.pel = Vector3(0, 0.90, 0); p.chs_q = Scheletro.giro(12, -20, 0); p.head_q = Scheletro.giro(6, 8, 4 * l); return _mani(p, Vector3(0.14, 1.20, 0.44), Vector3(-0.36, 0.90, 0.10))
		T.MACELLAIO: p.pel = Vector3(0, 0.91, 0); p.chs_q = Scheletro.giro(12, 8, 0); p.head_q = Scheletro.giro(8, -8, 8 * l); return _mani(p, Vector3(0.50, 0.84, 0.18), Vector3(-0.50, 1.00, 0.30))
		T.VEDOVA: p.pel = Vector3(0, 0.95, 0); p.chs_q = Scheletro.giro(8, 0, 3 * l); p.head_q = Scheletro.giro(16, 0, 20 * l); p.pie = [Vector3(0.09, 0.105, 0.03), Vector3(-0.10, 0.105, -0.03)]; return _mani(p, Vector3(0.28, 0.88, 0.24), Vector3(-0.30, 0.92, 0.20))
	return fermo_in_piedi(tipo, unit_id)


## Avanti a forza di braccia. f: due bracciate.
static func _striscia(f: float) -> Scheletro.Posa:
	var o := sin(f * TAU); var p := Scheletro.Posa.new(); p.pel = Vector3(0.03 * o, 0.145, -0.28); p.pel_q = Scheletro.giro(84, 0, 7 * o); p.chs_q = Scheletro.giro(66, 9 * o, 8 * o); p.head_q = Scheletro.giro(6, -8 * o, 10 * o); p.pie = [Vector3(0.09, 0.12, -0.34), Vector3(-0.09, 0.12, -0.34)]
	return _mani(p, Vector3(0.27, 0.06 + 0.12 * maxf(0, cos(f * TAU)), 0.42 + 0.20 * o), Vector3(-0.27, 0.06 + 0.12 * maxf(0, -cos(f * TAU)), 0.42 - 0.20 * o))


## Il passo dei grossi: peso su una gamba, poi sull'altra. lungo: mezza falcata.
static func _pesante(f: float, lungo: float, dondola: float, chino: float) -> Scheletro.Posa:
	var o := sin(f * TAU); var p := Scheletro.Posa.new(); p.pel = Vector3(0.06 * dondola * o, 0.875 + 0.022 * cos(f * 2 * TAU), 0.02); p.pel_q = Scheletro.giro(4, -7 * cos(f * TAU), 5 * dondola * o); p.chs_q = Scheletro.giro(chino, 9 * cos(f * TAU), -9 * dondola * o); p.head_q = Scheletro.giro(4, 0, 7 * dondola * o)
	for i in 2:
		var t := fposmod(f + 0.5 * i, 1.0); var x: float = [0.17, -0.18][i]
		if t < 0.6: p.pie[i] = Vector3(x, 0.105, lerpf(lungo, -lungo, t / 0.6))
		else: var s := (t - 0.6) / 0.4; p.pie[i] = Vector3(x, 0.105 + 0.11 * sin(PI * s), lerpf(-lungo, lungo, s * s * (3 - 2 * s))); p.pie_q[i] = Scheletro.giro(22 * (1 - s))
		p.polo[i] = Vector3(x * 1.6, 0, 1)
	return p


func andatura(f: float) -> Scheletro.Posa:
	if infetto: return super(f)
	var o := sin(f * TAU)
	match razza:
		T.CANE: return ScheletroCane.galoppo(f)
		T.STRISCIANTE: return _striscia(f)
		T.BESTIONE: return _mani(_pesante(f, 0.34, 1.3, 24), Vector3(0.50, 0.84 + 0.05 * o, 0.26 - 0.22 * o), Vector3(-0.52, 0.84 - 0.05 * o, 0.26 + 0.22 * o))
		T.GONFIO: return _mani(_pesante(f, 0.20, 1.8, -4), Vector3(0.52, 1.00 + 0.08 * o, 0.14), Vector3(-0.52, 1.00 - 0.08 * o, 0.14))
		T.VOMITATORE: return _mani(_pesante(f, 0.30, 1.0, 26), Vector3(0.14, 1.10, 0.40), Vector3(-0.32, 0.90, 0.30 + 0.12 * o))
		T.CORAZZATO: var p := _pesante(f, 0.32, 0.5, 16); p.chs_q = p.chs_q * Scheletro.giro(0, -18, 0); return _mani(p, Vector3(0.12, 1.20 + 0.02 * o, 0.46), Vector3(-0.38, 0.90, 0.10 + 0.16 * o))
		T.MACELLAIO: return _mani(_pesante(f, 0.38, 0.9, 16), Vector3(0.50, 0.84, 0.18 - 0.20 * o), Vector3(-0.50, 0.98 + 0.05 * o, 0.26 + 0.16 * o))
		T.VEDOVA:   # non cammina: scivola
			var p := _in_piedi(); p.pel = Vector3(0.02 * o, 0.955, 0.03); p.chs_q = Scheletro.giro(13, 5 * o, 3 * o); p.pie = [Vector3(0.09, 0.11 + 0.02 * maxf(0, o), 0.13 * cos(f * TAU)), Vector3(-0.10, 0.11 + 0.02 * maxf(0, -o), -0.13 * cos(f * TAU))]; return _mani(p, Vector3(0.30, 0.92, 0.30 + 0.03 * o), Vector3(-0.30, 0.94, 0.30 - 0.03 * o))
	return super(f)


func step(to: Vector2i, animate: bool) -> void:
	if infetto: await super(to, animate); return
	if to != cell: face(to - cell)
	cell = to
	if not animate: position = Mappa.at(to); return
	if posa != "ready": pose("ready")
	_corre = true; _attesa = 0.0; set_process(true); var from := position; var end := Mappa.at(to); var f0 := _fase; var giri := 0.5 if tipo == T.CORRIDORE else 1.0
	var tw := create_tween(); tw.tween_method(func(t: float) -> void: position = from.lerp(end, t); _fase = f0 + t * giri, 0.0, 1.0, PASSI[razza]); await tw.finished
	_attesa = 0.10


func scavalca(to: Vector2i) -> void:
	if infetto or razza != T.CANE: await super(to); return
	face(to - cell); cell = to; var da := position; var a := Mappa.at(to)
	if not _vivo(): position = a; return
	_fai([[ScheletroCane.azzanna(0.0), 0.10, 0.02], [ScheletroCane.galoppo(0.02), 0.12, 0.20], [ScheletroCane.azzanna(0.0), 0.10, 0.04]]); _base.visible = false; ring.visible = false
	var tw := create_tween(); tw.tween_interval(0.10); tw.tween_method(func(t: float) -> void: position = da.lerp(a, t) + Vector3(0, 0.62 * sin(t * PI), 0), 0.0, 1.0, 0.34); await tw.finished
	if is_instance_valid(self) and hp > 0: _base.visible = true; ring.visible = visible


# --- mestieri

func morde() -> void:
	if infetto: super(); return
	match razza:
		T.CANE: _fai([[ScheletroCane.azzanna(0.0), 0.20, 0.03], [ScheletroCane.azzanna(1.0), 0.10, 0.06], [ScheletroCane.azzanna(0.9, 1.0), 0.09, 0.0], [ScheletroCane.azzanna(0.9, -1.0), 0.10, 0.0], [ScheletroCane.azzanna(0.9, 1.0), 0.10, 0.04]])
		T.STRISCIANTE: _fai([[_afferra_basso(0.0), 0.20, 0.03], [_afferra_basso(1.0), 0.10, 0.20], [_afferra_basso(0.6), 0.12, 0.10]])
		T.BESTIONE: _fai([[_pugno(0.0), 0.24, 0.02], [_pugno(1.0), 0.08, 0.28]])
		T.MACELLAIO: _fai([[_mannaia(0.0), 0.24, 0.02], [_mannaia(1.0), 0.08, 0.28]])
		_: super()


static func _afferra_basso(k: float) -> Scheletro.Posa:
	var p := _striscia(0.0); p.pel.z += 0.16 * k; p.chs_q = Scheletro.giro(lerpf(58, 40, k)); p.head_q = Scheletro.giro(lerpf(-6, 18, k)); return _mani(p, Vector3(0.20, lerpf(0.10, 0.30, k), lerpf(0.40, 0.72, k)), Vector3(-0.20, lerpf(0.10, 0.34, k), lerpf(0.40, 0.70, k)))


## Tutti e due i pugni sopra la testa, poi giu.
static func _pugno(k: float) -> Scheletro.Posa:
	var p := Scheletro.Posa.new(); p.pel = Vector3(0, lerpf(0.93, 0.80, k), lerpf(-0.06, 0.18, k)); p.chs_q = Scheletro.giro(lerpf(-16, 42, k)); p.head_q = Scheletro.giro(lerpf(-10, 12, k)); p.pie = [Vector3(0.18, 0.105, lerpf(0.08, 0.36, k)), Vector3(-0.20, 0.105, -0.18)]
	return _mani(p, Vector3(0.16, lerpf(1.92, 0.78, k), lerpf(0.0, 0.76, k)), Vector3(-0.16, lerpf(1.92, 0.78, k), lerpf(0.0, 0.76, k)))


static func _mannaia(k: float) -> Scheletro.Posa:
	var p := Scheletro.Posa.new(); p.pel = Vector3(0, lerpf(0.92, 0.83, k), lerpf(-0.05, 0.18, k)); p.chs_q = Scheletro.giro(lerpf(-8, 34, k), lerpf(-34, 26, k)); p.head_q = Scheletro.giro(lerpf(-4, 8, k)); p.pie = [Vector3(0.18, 0.105, lerpf(0.08, 0.36, k)), Vector3(-0.20, 0.105, -0.18)]
	return _mani(p, Vector3(lerpf(0.36, 0.46, k), lerpf(1.10, 0.92, k), lerpf(0.36, 0.05, k)), Vector3(lerpf(-0.36, 0.06, k), lerpf(1.88, 0.86, k), lerpf(-0.06, 0.74, k)))


func vomita() -> void: _fai([[_conato(0.0), 0.32, 0.06], [_conato(1.0), 0.08, 0.50], [_conato(0.8), 0.10, 0.20]])
static func _conato(k: float) -> Scheletro.Posa:
	var p := Scheletro.Posa.new(); p.pel = Vector3(0, lerpf(0.93, 0.87, k), lerpf(0.06, -0.06, k)); p.chs_q = Scheletro.giro(lerpf(-18, 40, k)); p.head_q = Scheletro.giro(lerpf(-30, 6, k)); return _mani(p, Vector3(0.16, lerpf(1.16, 1.02, k), lerpf(0.34, 0.36, k)), Vector3(-0.16, lerpf(1.14, 1.00, k), lerpf(0.34, 0.36, k)))


func aggancia() -> void: _fai([[_lancio(0.0), 0.26, 0.04], [_lancio(1.0), 0.09, 0.34], [_lancio(0.25), 0.22, 0.20]])
static func _lancio(k: float) -> Scheletro.Posa:
	var p := Scheletro.Posa.new(); p.pel = Vector3(0, 0.89, lerpf(-0.08, 0.12, k)); p.chs_q = Scheletro.giro(lerpf(-6, 22, k), lerpf(38, -26, k)); p.pie = [Vector3(0.18, 0.105, lerpf(0.05, 0.34, k)), Vector3(-0.20, 0.105, -0.20)]; return _mani(p, Vector3(lerpf(0.55, 0.12, k), lerpf(1.55, 1.30, k), lerpf(-0.28, 0.72, k)), Vector3(-0.48, 0.96, 0.12))


func evoca() -> void: _fai([[_richiamo(0.0), 0.40, 0.08], [_richiamo(1.0), 0.45, 1.0], [_richiamo(0.3), 0.30, 0.0]])
static func _richiamo(k: float) -> Scheletro.Posa:
	var p := Scheletro.Posa.new(); p.pel = Vector3(0, lerpf(0.86, 0.98, k), 0); p.chs_q = Scheletro.giro(lerpf(30, -14, k)); p.head_q = Scheletro.giro(lerpf(28, -26, k)); p.pie = [Vector3(0.10, 0.105, 0.05), Vector3(-0.11, 0.105, -0.06)]; return _mani(p, Vector3(lerpf(0.22, 0.52, k), lerpf(0.72, 1.62, k), lerpf(0.36, 0.20, k)), Vector3(lerpf(-0.22, -0.52, k), lerpf(0.72, 1.62, k), lerpf(0.36, 0.20, k)))


func urla() -> void:
	if razza == T.CANE and not infetto: _fai([[ScheletroCane.azzanna(0.0), 0.16, 0.04], [ScheletroCane.azzanna(0.25), 0.08, 0.25]])
	elif razza == T.STRISCIANTE and not infetto: morde()
	else: super()


## Il gonfio, un attimo prima. Torna com'era se nel frattempo qualcuno lo ferma.
func si_tende(quanto_dura: float) -> void:
	var prima := _size; var tw := create_tween(); tw.tween_method(func(t: float) -> void: _size = prima * (1.0 + 0.22 * t + 0.03 * sin(t * 40.0)); _orienta(), 0.0, 1.0, quanto_dura); await tw.finished


# --- il cane cade a modo suo: su un fianco

func accusa(dir: Vector3, arma: String, ostacoli: Array[AABB]) -> void:
	if not infetto: _si_macchia(0.34)
	if razza != T.CANE or infetto: super(dir, arma, ostacoli)
	elif _vivo() and posa != "morto": _colpito = 1.0; set_process(true)


func _muore(arma: String, dir: Vector3, ostacoli: Array[AABB]) -> void:
	if not infetto: _si_macchia(0.5)
	if razza != T.CANE or infetto: super(arma, dir, ostacoli); return
	_ferma_gesto(); ring.visible = false; _base.visible = false; posa = "morto"; _corre = false; _corsa = 0.0
	if _vivo() and dir != Vector3.ZERO: create_tween().tween_property(self, "position", position + Vector3(dir.x, 0, dir.z).normalized() * 0.22, 0.26).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	_vai(ScheletroCane.a_terra(unit_id), 0.28)


func steso(ostacoli: Array[AABB]) -> void:
	if razza != T.CANE or infetto: super(ostacoli); return
	if posa != "morto": _muore("sfinito", Vector3.ZERO, ostacoli)
	if not _cadendo(): _t = 1.0; _passo(0.0)


func rialzati(da: Pedina) -> void:
	if da is PedinaMorto and not infetto: _si_macchia((da as PedinaMorto)._ferite)
	if razza != T.CANE or infetto: super(da); return
	posa = "morto"; _ora = ScheletroCane.a_terra(da.unit_id if da != null else unit_id)
	if da != null: _yaw = da._yaw; _yaw_meta = da._yaw
	ossa.applica(_ora); ring.visible = true; pose("ready"); _dur = 0.6


func _passo(dt: float) -> void:
	if posa != "morto" or razza != T.CANE or infetto: super(dt); return
	var prima := _t; _t = minf(1.0, _t + dt / _dur); _ora = Scheletro.Posa.mix(_da, _a, _t * _t); ossa.applica(_ora)
	if _t < 1.0: return
	set_process(false)
	if prima < 1.0: a_terra.emit(position)
