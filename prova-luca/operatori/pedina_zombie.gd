class_name PedinaZombie
extends Pedina
## Un morto sul tavolo: stesse ossa e stesso corpo che cade degli operatori, ma si muove a modo suo.
## Tre modelli (strumenti/zombie.py). Chi si rialza infetto tiene il modello e la divisa di quando era vivo, senza arma.
const MODELLI := {Zombie.Tipo.VAGANTE: "zombie_vagante_commesso", Zombie.Tipo.CORRIDORE: "zombie_corridore", Zombie.Tipo.URLATORE: "zombie_urlatore"}
const MISURA := {Zombie.Tipo.VAGANTE: 1.03, Zombie.Tipo.CORRIDORE: 0.97, Zombie.Tipo.URLATORE: 1.0}
## Secondi per casella e passi per casella. Il corridore corre, gli altri strisciano i piedi.
const LENTO := {Zombie.Tipo.VAGANTE: 0.40, Zombie.Tipo.CORRIDORE: 0.17, Zombie.Tipo.URLATORE: 0.30}
const OCCHI := {Zombie.Tipo.VAGANTE: Color(1.0, 0.82, 0.42), Zombie.Tipo.CORRIDORE: Color(1.0, 0.30, 0.10), Zombie.Tipo.URLATORE: Color(0.70, 0.95, 1.0)}
const MORSO := 0.34      # da morde() a quando arrivano i denti
const URLO := 0.42       # da urla() a quando parte la voce
var tipo := Zombie.Tipo.VAGANTE
var infetto := false


## Pelle, stracci, sangue e occhi (operatori/morto.gdshader). Un materiale per tipo, piu uno per gli infetti: loro tengono la divisa, spenta.
static func materiale(map: Mappa, occhi: Color, ex_soldato := false) -> ShaderMaterial:
	if ex_soldato:
		var d := map.make_material(occhi, 0.10, true)
		for i in 4: d.set_shader_parameter("camo_" + "abcd"[i], [Color(0.20, 0.215, 0.17), Color(0.13, 0.14, 0.11), Color(0.27, 0.25, 0.19), Color(0.10, 0.045, 0.035)][i])
		return d
	var m := ShaderMaterial.new(); m.shader = load("res://operatori/morto.gdshader"); m.set_shader_parameter("team", occhi)
	m.set_shader_parameter("fog_map", map.fog_tex); m.set_shader_parameter("fog_on", 1.0); m.set_shader_parameter("map_size", Vector2(map.dimensione))
	for t in ["stoffa", "carne", "rilievo"]: m.set_shader_parameter(t, load("res://operatori/texture/%s.png" % t))
	return m


func setup(u: Unit, mat: Material, col: Color) -> void:
	var z := u as UnitaZombie; unit_id = u.id; cell = u.cell; position = Mappa.at(cell); _ore = u.id * 7.31; tipo = z.tipo; infetto = z.era >= 0
	if infetto: ruolo = z.era as Unit.Role
	_size = SCALE * (SIZE.get(ruolo, 1.0) if infetto else MISURA[tipo])
	fig.mesh = load("res://operatori/modelli/%s_m.res" % (FILES[ruolo] if infetto else MODELLI[tipo])); ossa.prepara(fig.mesh.get_meta("giunti")); fig.add_child(ossa); Scheletro.sagoma(fig.mesh, 1)
	fig.skin = ossa.create_skin_from_rest_transforms(); fig.skeleton = fig.get_path_to(ossa)
	if mat is ShaderMaterial: mat.set_shader_parameter("ossa", 1.0)
	fig.extra_cull_margin = 1.2; fig.material_override = mat; fig.position.y = 0.05; add_child(fig)
	if infetto: fig.add_child(arma); arma.material_override = mat; arma.impugna("mani", ossa, true)   # l'arma l'ha lasciata a terra: restano i guanti
	_pose = {ready = fermo_in_piedi(tipo, unit_id), aim = afferra(0.0), kneel = _a_terra()}; _ora = _pose.ready; _a = _ora; _da = _ora; ossa.applica(_ora)
	var c := CylinderMesh.new(); c.top_radius = 0.36; c.bottom_radius = 0.39; c.height = 0.05; c.radial_segments = 32; _base.mesh = c; _base.position.y = 0.025
	var bm := StandardMaterial3D.new(); bm.albedo_color = Color(0.17, 0.155, 0.15); bm.roughness = 0.95; bm.metallic_specular = 0.1; _base.material_override = bm; add_child(_base)
	var t := TorusMesh.new(); t.inner_radius = 0.365; t.outer_radius = 0.40; t.rings = 32; t.ring_segments = 6; ring.mesh = t; ring.position.y = 0.03; ring.scale.y = 0.6; ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; ring.material_override = glow(col, 0.75); add_child(ring)
	face([Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)][unit_id % 4]); _yaw = _yaw_meta; _orienta(); set_process(false)


func rest(_board: Board) -> void: _riposo = "ready"; pose("ready")
func impugna(_speciale: bool) -> void: pass
func prendi(_quale: String) -> void: pass
func fruga() -> void: morde()


## Il corpo del soldato caduto passa allo zombie, nella stessa posizione. Poi si tira su.
func rialzati(da: Pedina) -> void:
	if da != null and da.corpo != null:
		corpo = da.corpo; posa = "morto"; _yaw = da._yaw; _yaw_meta = da._yaw; _orienta()
		for i in ossa.get_bone_count():
			ossa.set_bone_pose_position(i, da.ossa.get_bone_pose_position(i)); ossa.set_bone_pose_rotation(i, da.ossa.get_bone_pose_rotation(i))
	_riposo = "ready"; ring.visible = true; pose("ready")


func step(to: Vector2i, animate: bool) -> void:
	if to != cell: face(to - cell)
	cell = to
	if not animate: position = Mappa.at(to); return
	if posa != "ready": pose("ready")
	_corre = true; _attesa = 0.0; set_process(true); var from := position; var end := Mappa.at(to); var f0 := _fase; var giri := 0.5 if tipo == Zombie.Tipo.CORRIDORE else 1.0
	var tw := create_tween(); tw.tween_method(func(t: float) -> void: position = from.lerp(end, t); _fase = f0 + t * giri, 0.0, 1.0, LENTO[tipo])
	await tw.finished
	_attesa = 0.10


func morde() -> void: _fai([[afferra(0.0), 0.20, 0.04], [afferra(1.0), 0.10, 0.10], [afferra(0.8, 1.0), 0.11, 0.02], [afferra(1.0, -1.0), 0.12, 0.05], [afferra(0.3), 0.18, 0.0]])
func urla() -> void: _fai([[grido(0.0), 0.34, 0.06], [grido(1.0), 0.10, 0.20], [grido(0.93), 0.10, 0.0], [grido(1.0), 0.10, 0.25], [grido(0.95), 0.10, 0.10]])
func esulta() -> void: urla()


## Passa da una finestra rotta: il corridore la salta, gli altri ci strisciano sopra con la pancia e cadono di la.
func scavalca(to: Vector2i) -> void:
	face(to - cell); cell = to; var da := position; var a := Mappa.at(to); var salta := tipo == Zombie.Tipo.CORRIDORE
	if not _vivo(): position = a; return
	if salta: _fai([[GestiZombie.salta(), 0.20, 0.22], [_a_terra(), 0.12, 0.05]])
	else: _fai([[GestiZombie.striscia(0), 0.26, 0.06], [GestiZombie.striscia(1), 0.36, 0.14], [GestiZombie.striscia(2), 0.24, 0.14]])
	_base.visible = false; ring.visible = false; var tw := create_tween(); var alto := 0.30 if salta else 0.0
	tw.tween_method(func(t: float) -> void: position = da.lerp(a, t if salta else PedinaSuperstite._strada(t)) + Vector3(0, alto * sin(t * PI), 0), 0.0, 1.0, 0.46 if salta else 1.05); await tw.finished
	if is_instance_valid(self) and hp > 0: _base.visible = true; ring.visible = visible


# --- pose. Le mani sono sempre libere: mano e destra sono viste dal busto.

static func _libera(p: Scheletro.Posa, sin: Vector3, des: Vector3) -> Scheletro.Posa: p.libera = 1.0; p.libera_d = 1.0; p.mano = sin; p.destra = des; return p


static func fermo_in_piedi(t: Zombie.Tipo, seme: int) -> Scheletro.Posa:
	var p := Scheletro.Posa.new(); var k := float(hash(seme * 77) % 1000) / 999.0; var l := 1.0 if seme % 2 == 0 else -1.0
	match t:
		Zombie.Tipo.VAGANTE:
			p.pel = Vector3(0.02 * l, 0.925, 0); p.pel_q = Scheletro.giro(2, 6 * l, 4 * l); p.chs_q = Scheletro.giro(15 + 8 * k, 9 * l, -7 * l); p.head_q = Scheletro.giro(12, -10 * l, (12 + 8 * k) * l)
			return _libera(p, Vector3(0.25, 0.10 if l > 0 else -0.10, 0.34 if l > 0 else 0.16), Vector3(-0.25, -0.10 if l > 0 else 0.08, 0.15 if l > 0 else 0.35))
		Zombie.Tipo.CORRIDORE:
			p.pel = Vector3(0, 0.84, -0.03); p.pel_q = Scheletro.giro(14, 0, 0); p.chs_q = Scheletro.giro(34, 8 * l, 4 * l); p.head_q = Scheletro.giro(-4, 6 * l, -8 * l); p.pie = [Vector3(0.18, 0.105, 0.17), Vector3(-0.18, 0.105, -0.16)]
			return _libera(p, Vector3(0.31, 0.02, 0.24), Vector3(-0.32, 0.06, 0.18))
		_:
			p.pel = Vector3(0, 0.945, 0); p.chs_q = Scheletro.giro(6, 0, 5 * l); p.head_q = Scheletro.giro(20, 0, 16 * l); p.pie = [Vector3(0.10, 0.105, 0.03), Vector3(-0.11, 0.105, -0.04)]
			return _libera(p, Vector3(0.20, -0.13, 0.10), Vector3(-0.21, -0.12, 0.09))


static func _a_terra() -> Scheletro.Posa:
	var p := Scheletro.Posa.new(); p.pel = Vector3(0, 0.55, 0); p.chs_q = Scheletro.giro(42, 0, 8); p.head_q = Scheletro.giro(24, 0, 14); p.pie = [Vector3(0.13, 0.10, 0.34), Vector3(-0.15, 0.115, -0.36)]
	p.pie_q = [Quaternion.IDENTITY, Scheletro.giro(75)]; p.polo = [Vector3(0.1, 0.6, 1), Vector3(-0.1, -0.7, 0.8)]; return _libera(p, Vector3(0.24, -0.06, 0.30), Vector3(-0.26, -0.10, 0.26))


## Si butta addosso. k: 0 braccia larghe, 1 denti dentro. scuoti: strattona di lato.
static func afferra(k: float, scuoti := 0.0) -> Scheletro.Posa:
	var p := Scheletro.Posa.new(); p.pel = Vector3(0, lerpf(0.91, 0.86, k), lerpf(-0.05, 0.24, k)); p.pel_q = Scheletro.giro(lerpf(-2, 12, k), 6 * scuoti, 0); p.chs_q = Scheletro.giro(lerpf(-6, 32, k), 12 * scuoti, 5 * scuoti); p.head_q = Scheletro.giro(lerpf(-16, 22, k), 18 * scuoti, 14 * scuoti)
	p.pie = [Vector3(0.165, 0.105, lerpf(0.05, 0.42, k)), Vector3(-0.185, 0.105, -0.18)]; return _libera(p, Vector3(lerpf(0.38, 0.13, k), lerpf(0.42, 0.30, k), lerpf(0.32, 0.50, k)), Vector3(lerpf(-0.38, -0.13, k), lerpf(0.42, 0.32, k), lerpf(0.32, 0.50, k)))


## L'urlo: prima si raccoglie, poi testa indietro e braccia aperte.
static func grido(k: float) -> Scheletro.Posa:
	var p := Scheletro.Posa.new(); p.pel = Vector3(0, lerpf(0.86, 0.93, k), lerpf(-0.02, 0.05, k)); p.chs_q = Scheletro.giro(lerpf(36, -20, k)); p.head_q = Scheletro.giro(lerpf(30, -34, k)); p.pie = [Vector3(0.15, 0.105, 0.10), Vector3(-0.16, 0.105, -0.12)]
	return _libera(p, Vector3(lerpf(0.10, 0.40, k), lerpf(0.10, -0.02, k), lerpf(0.30, -0.10, k)), Vector3(lerpf(-0.10, -0.40, k), lerpf(0.10, -0.02, k), lerpf(0.30, -0.10, k)))


## Come cammina. f da 0 a 1 in due passi.
func andatura(f: float) -> Scheletro.Posa:
	var o := sin(f * TAU)
	if tipo == Zombie.Tipo.CORRIDORE:   # corre storto, con le braccia che non servono a niente
		var r := Scheletro.corsa(f); r.chs_q = Scheletro.giro(36, 12 * cos(f * TAU), 7 * o); r.head_q = Scheletro.giro(-2, -8, 10 * o)
		return _libera(r, Vector3(0.33, 0.04 + 0.10 * o, 0.10 + 0.20 * o), Vector3(-0.34, 0.06 - 0.10 * o, 0.10 - 0.20 * o))
	var p := Scheletro.Posa.new(); var u := tipo == Zombie.Tipo.URLATORE; const APPOGGIO := 0.56; var lungo := 0.38
	p.pel = Vector3(0.045 * o, 0.885 + 0.018 * cos(f * 2 * TAU), 0.02); p.pel_q = Scheletro.giro(5, -8 * cos(f * TAU), 5 * o); p.chs_q = Scheletro.giro(10 if u else 21, 8 * cos(f * TAU), (-4 if u else -11) * o); p.head_q = Scheletro.giro(4, 0, (8 if u else 14) * sin(f * TAU + 0.9))
	for i in 2:
		var t := fposmod(f + 0.5 * i, 1.0); var x: float = [0.12, -0.13][i]; var trascina := i == 1 and not u
		if t < APPOGGIO: var s := t / APPOGGIO; p.pie[i] = Vector3(x, 0.105 + 0.05 * maxf(0, s - 0.6) / 0.4, lerpf(lungo, -lungo, s)); p.pie_q[i] = Scheletro.giro(28 * maxf(0, s - 0.6) / 0.4)
		else: var s := (t - APPOGGIO) / (1 - APPOGGIO); p.pie[i] = Vector3(x - 0.05 * sin(PI * s) if trascina else x, 0.105 + 0.05 * (1 - s) + (0.02 if trascina else 0.10) * sin(PI * s), lerpf(-lungo, lungo, s * s * (3 - 2 * s))); p.pie_q[i] = Scheletro.giro(lerpf(28, 0, s), -24 * sin(PI * s) if trascina else 0.0)
		p.polo[i] = Vector3(x, 0, 1)
	if u: return _libera(p, Vector3(0.20, -0.12, 0.12 - 0.08 * o), Vector3(-0.21, -0.12, 0.12 + 0.08 * o))
	return _libera(p, Vector3(0.21, 0.22 + 0.04 * o, 0.47), Vector3(-0.23, 0.10 - 0.05 * o, 0.42))


func _passo(dt: float) -> void:
	_t = minf(1.0, _t + dt / _dur); var s := _t * _t * (3 - 2 * _t); _ora = Scheletro.Posa.mix(_da, _a, s)
	if _corre and _attesa > 0:
		_attesa -= dt
		if _attesa <= 0: _corre = false
	_corsa = move_toward(_corsa, 1.0 if _corre else 0.0, dt / 0.14)
	if posa == "morto": _corpo_fa(dt); return
	if not _alza: _yaw = rotate_toward(_yaw, _yaw_meta, dt * 9.0)
	_orienta(); var p := _ora
	if _corsa > 0: p = Scheletro.Posa.mix(p, andatura(_fase), smoothstep(0, 1, _corsa))
	if _colpito > 0:
		if p == _ora: p = Scheletro.Posa.mix(p, p, 0.0)
		var c := sin(_colpito * PI) * _colpito * 1.6; p.chs_q = p.chs_q * Scheletro.giro(-20 * c, 18 * c, 8 * c); p.head_q = p.head_q * Scheletro.giro(-16 * c, 10 * c); _colpito = maxf(0, _colpito - dt / 0.38)
	_vita = move_toward(_vita, 0.0, dt / 0.15)
	if _vita > 0: _ore += dt; p = _vivi(p)
	ossa.applica(_aggiusta(p))
	if _alza: for i in ossa.get_bone_count(): _verso(i, _steso[i], 1.0 - s)
	if corpo != null: _corpo_fa(dt)
	if _t >= 1 and not _corre and _corsa == 0 and _colpito == 0 and corpo == null and is_equal_approx(_yaw, _yaw_meta): set_process(false)


## L'ultima parola sulla posa, prima che le ossa si muovano: chi ha qualcosa in mano (PedinaRazza).
func _aggiusta(p: Scheletro.Posa) -> Scheletro.Posa: return p


## Da fermo dondola piano, e ogni tanto uno scatto della testa.
func _vivi(b: Scheletro.Posa) -> Scheletro.Posa:
	var p := Scheletro.Posa.mix(b, b, 0.0); var v := smoothstep(0, 1, _vita); var o := sin(_ore * TAU / 5.3 + unit_id); var u := _ore / 1.7; var k := floori(u)
	var tic := (_caso(k) - 0.5) * 50.0 * exp(-(u - k) * 6.0) if _caso(k + 900) > 0.55 else 0.0
	p.pel += Vector3(0.035 * o, 0, 0) * v; p.pel_q = p.pel_q * Scheletro.giro(0, 0, -3.0 * o * v); p.chs_q = p.chs_q * Scheletro.giro(2.5 * sin(_ore * TAU / 4.1) * v, 0, 4.0 * o * v); p.head_q = p.head_q * Scheletro.giro(0, tic * 0.5 * v, (tic + 3.0 * o) * v); return p
