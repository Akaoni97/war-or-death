class_name PedinaCane
extends Pedina
## Il cane robot del Cinofilo sul tavolo. Modello: strumenti/cane_robot.py. Le ossa sono quelle dei cani (scheletro_cane.gd), le mosse sono sue:
## da fermo sta rigido e gira solo la testa a scatti, va al trotto per un passo e al galoppo se ha strada, quando lo distruggono cade di lato e si spegne.

const PASSO := 0.13      # secondi per casella
const MORSO := 0.33      # da morde() a quando chiude la tenaglia
const ALTO := 0.86       # dove finisce la testa, per scritte e barre


func setup(u: Unit, mat: Material, col: Color) -> void:
	ossa.free(); ossa = ScheletroCane.new(); unit_id = u.id; ruolo = u.role; cell = u.cell; position = Mappa.at(cell); _ore = u.id * 7.31; _size = SCALE * 1.10
	fig.mesh = load("res://operatori/modelli/%s_m.res" % FILES[Unit.Role.DOG]); ossa.prepara(fig.mesh.get_meta("giunti")); fig.add_child(ossa); Scheletro.sagoma(fig.mesh, 1)
	fig.skin = ossa.create_skin_from_rest_transforms(); fig.skeleton = fig.get_path_to(ossa)
	if mat is ShaderMaterial: mat.set_shader_parameter("ossa", 1.0)
	fig.extra_cull_margin = 1.2; fig.material_override = mat; fig.position.y = 0.05; add_child(fig); voce = Armeria.ARMI.levriero
	_pose = {ready = ritto(), aim = ScheletroCane.azzanna(0.0), kneel = ritto(-0.07)}; _ora = _pose.ready; _a = _ora; _da = _ora; ossa.applica(_ora)
	var c := CylinderMesh.new(); c.top_radius = 0.36; c.bottom_radius = 0.39; c.height = 0.05; c.radial_segments = 32; _base.mesh = c; _base.position.y = 0.025
	var bm := StandardMaterial3D.new(); bm.albedo_color = Color(0.33, 0.335, 0.35); bm.roughness = 0.9; bm.metallic_specular = 0.2; _base.material_override = bm; add_child(_base)
	var t := TorusMesh.new(); t.inner_radius = 0.365; t.outer_radius = 0.41; t.rings = 32; t.ring_segments = 6; ring.mesh = t; ring.position.y = 0.03; ring.scale.y = 0.6; ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; ring.material_override = glow(col, 1.5); add_child(ring)
	face(Vector2i(1, 0) if u.team == 0 else Vector2i(-1, 0)); _yaw = _yaw_meta; _orienta(); set_process(false)


## Piantato sulle quattro zampe. giu: quanto si abbassa.
static func ritto(giu := 0.0) -> Scheletro.Posa:
	var p := ScheletroCane.fermo(); p.pel.y = 0.60 + giu; p.chs_q = Scheletro.giro(0); p.head_q = Scheletro.giro(4); p.mano = Vector3(0.148, 0.088, 0.15); p.destra = Vector3(-0.148, 0.088, 0.15); p.pie = [Vector3(0.150, 0.186, -0.375), Vector3(-0.150, 0.186, -0.375)]; return p


## Al trotto: zampe in diagonale, schiena ferma. E una macchina.
static func trotto(f: float) -> Scheletro.Posa:
	var w := f * TAU; var p := ritto(-0.015 + 0.012 * cos(2.0 * w)); p.pel_q = Scheletro.giro(1.5 * sin(2.0 * w)); p.head_q = Scheletro.giro(6 + 2.0 * cos(2.0 * w))
	for i in 2:
		var a := w + PI * i; var b := a + PI; var x := 0.148 if i == 0 else -0.148; var v := Vector3(x, 0.088 + 0.13 * maxf(0.0, sin(a)), 0.15 + 0.20 * cos(a))
		if i == 0: p.mano = v
		else: p.destra = v
		p.pie[i] = Vector3(x, 0.186 + 0.12 * maxf(0.0, sin(b)), -0.36 + 0.20 * cos(b)); p.pie_q[i] = Scheletro.giro(-20 * cos(b))
	return p


func rest(_board: Board) -> void: _riposo = "ready"; pose("ready")
func impugna(_speciale: bool) -> void: pass
func prendi(_quale: String) -> void: pass
func ricarica() -> void: pass
func fruga() -> void: morde()
func bocca() -> Vector3: return position + Vector3(0, 0.6, 0)
func testa() -> float: return ALTO + 0.22


func step(to: Vector2i, animate: bool) -> void:
	if to != cell: face(to - cell)
	cell = to
	if not animate: position = Mappa.at(to); return
	if posa != "ready": pose("ready")
	_corre = true; _attesa = 0.0; set_process(true); var from := position; var end := Mappa.at(to); var f0 := _fase
	var tw := create_tween(); tw.tween_method(func(t: float) -> void: position = from.lerp(end, t); _fase = f0 + t * 0.5, 0.0, 1.0, PASSO); await tw.finished
	_attesa = 0.10


func morde() -> void: _fai([[ScheletroCane.azzanna(0.0), 0.20, 0.03], [ScheletroCane.azzanna(1.0), 0.10, 0.08], [ScheletroCane.azzanna(0.9, 1.0), 0.09, 0.0], [ScheletroCane.azzanna(0.9, -1.0), 0.10, 0.0], [ScheletroCane.azzanna(0.9, 1.0), 0.10, 0.04]])
func esulta() -> void: _fai([[ritto(-0.16), 0.12, 0.03], [ritto(0.04), 0.10, 0.05], [ritto(-0.16), 0.12, 0.03], [ritto(0.04), 0.10, 0.10]])


## Si apre: da ripiegato a terra a piantato sulle zampe.
func accendi() -> void:
	visible = true; _base.visible = true; ring.visible = true; posa = "gesto"; _ora = _ripiegato(); ossa.applica(_ora)
	_gesto = create_tween(); _gesto.tween_interval(0.12); _gesto.tween_callback(func() -> void: _vai(ritto(-0.20), 0.18)); _gesto.tween_interval(0.26); _gesto.tween_callback(func() -> void: _vai(ritto(0.03), 0.16)); _gesto.tween_interval(0.18); _gesto.tween_callback(func() -> void: _gesto = null; pose("ready"))


static func _ripiegato() -> Scheletro.Posa:
	var p := ritto(); p.pel.y = 0.20; p.head_q = Scheletro.giro(30); p.mano = Vector3(0.13, 0.07, 0.24); p.destra = Vector3(-0.13, 0.07, 0.24); p.pie = [Vector3(0.14, 0.10, -0.12), Vector3(-0.14, 0.10, -0.12)]; return p


# --- non ha un corpo da operatore: accusa di scatto e cade su un fianco

func accusa(_dir: Vector3, _arma: String, _ostacoli: Array[AABB]) -> void: if _vivo() and posa != "morto": _colpito = 1.0; set_process(true)


func _muore(_arma: String, dir: Vector3, _ostacoli: Array[AABB]) -> void:
	_ferma_gesto(); ring.visible = false; _base.visible = false; posa = "morto"; _corre = false; _corsa = 0.0
	if _vivo() and dir != Vector3.ZERO: create_tween().tween_property(self, "position", position + Vector3(dir.x, 0, dir.z).normalized() * 0.25, 0.24).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	_vai(ScheletroCane.a_terra(unit_id), 0.26)


func steso(ostacoli: Array[AABB]) -> void:
	if posa != "morto": _muore("sfinito", Vector3.ZERO, ostacoli)
	if not _cadendo(): _t = 1.0; _passo(0.0)


func _passo(dt: float) -> void:
	var prima := _t; _t = minf(1.0, _t + dt / _dur)
	if posa == "morto":
		_ora = Scheletro.Posa.mix(_da, _a, _t * _t); ossa.applica(_ora)
		if _t >= 1.0:
			set_process(false)
			if prima < 1.0: a_terra.emit(position)
		return
	var s := _t * _t * (3 - 2 * _t); _ora = Scheletro.Posa.mix(_da, _a, s)
	if _corre and _attesa > 0:
		_attesa -= dt
		if _attesa <= 0: _corre = false
	_corsa = move_toward(_corsa, 1.0 if _corre else 0.0, dt / 0.09); _yaw = rotate_toward(_yaw, _yaw_meta, dt * 16.0); _orienta()
	var p := _ora
	if _corsa > 0: p = Scheletro.Posa.mix(p, trotto(_fase), smoothstep(0, 1, _corsa))
	if _colpito > 0:
		if p == _ora: p = Scheletro.Posa.mix(p, p, 0.0)
		var c := sin(_colpito * PI) * _colpito * 1.6; p.pel += Vector3(0, -0.06, -0.05) * c; p.head_q = p.head_q * Scheletro.giro(-10 * c, 22 * c); _colpito = maxf(0, _colpito - dt / 0.34)
	_vita = move_toward(_vita, 0.0, dt / 0.15)
	if _vita > 0: _ore += dt; p = _vivi(p)
	ossa.applica(p)
	if _t >= 1 and not _corre and _corsa == 0 and _colpito == 0 and is_equal_approx(_yaw, _yaw_meta): set_process(false)


## La testa scatta da un punto all'altro, il resto e fermo.
func _vivi(b: Scheletro.Posa) -> Scheletro.Posa:
	var p := Scheletro.Posa.mix(b, b, 0.0); var v := smoothstep(0, 1, _vita); var u := _ore / 2.3; var k := floori(u)
	p.head_q = p.head_q * Scheletro.giro(0, 0.8 * lerpf(_sguardo(k - 1), _sguardo(k), smoothstep(0, 1, minf(1, (u - k) * 14.0))) * v); p.pel.y += 0.003 * sin(_ore * TAU / 2.1) * v; return p
