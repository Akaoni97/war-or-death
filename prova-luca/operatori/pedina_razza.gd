class_name PedinaRazza
extends PedinaMorto
## Carrellista, Finto morto e Bruciato sul tavolo (chiesti da Nicholas, 25/12/2026): il carrello fra le mani, chi finge in mezzo ai cadaveri, il fuoco addosso.
## Regole: BattagliaRazze. Quello che resta a terra (corsia, spesa che vola): RazzeVista.

enum Umore { NORMALE, MIRA, CORSA, STORDITO }          # del carrellista: lo decidono le regole, qui si vede
const SUE: Array[Zombie.Tipo] = [Zombie.Tipo.CARRELLISTA, Zombie.Tipo.FINTO, Zombie.Tipo.BRUCIATO]
const CORSA := 0.10              # secondi per casella, quando e partito
const SCATTO := 0.36             # quanto ci mette a prendere velocita
const MANIGLIA := Vector3(0.205, 1.035, -0.515)        # dove la stringe, vista dal carrello. Origine a terra, in mezzo
const DAVANTI := 0.86            # il carrello davanti a lui, in metri del modello
const ARRETRA := 0.24            # stanno tutti e due un po' indietro: il muso non deve entrare nel muro
const PRESA := 0.26              # da prende_le_gambe() a quando la mano si chiude
const FUOCHI := [[Scheletro.CHS, Vector3(0.02, 1.26, -0.13), 1.00], [Scheletro.CHS, Vector3(0.17, 1.40, -0.03), 0.62], [Scheletro.CHS, Vector3(-0.17, 1.36, -0.02), 0.70], [Scheletro.HEAD, Vector3(0.0, 1.69, -0.05), 0.58],
	[Scheletro.PEL, Vector3(0.05, 0.92, -0.10), 0.66], [Scheletro.AR, Vector3(-0.30, 1.16, 0.0), 0.40], [Scheletro.FL, Vector3(0.32, 1.02, 0.06), 0.36], [Scheletro.SL, Vector3(0.13, 0.50, -0.03), 0.40]]   # osso, dove nel corpo a riposo, quanto grande
static var _vampe: Array[ShaderMaterial] = []
var umore := Umore.NORMALE
var carrello: MeshInstance3D
var finge := false               # sta fra i cadaveri ma respira: chi guarda bene se ne accorge
var cerca := Vector3.INF         # il soldato piu vicino: ogni tanto gira la testa verso di lui
var _stringe := 1.0                # quanto le mani stringono la maniglia
var _avanti := 0.0               # il carrello rispetto alle braccia
var _muso := 0.0                 # gradi: quanto si alza dietro
var _balla := 0.0
var _rovescio := 0.0             # 1: su un fianco
var _lato := 1.0
var _mosso: Tween                # muove il carrello
var _fuoco: Array[MeshInstance3D] = []
var _luce: OmniLight3D
var _faville: CPUParticles3D
var _ardore := 1.0               # quanto brucia
var _fermo: Array[Transform3D] = []   # il cadavere com'e caduto


func setup(u: Unit, mat: Material, col: Color) -> void:
	super(u, mat, col)
	match razza:
		T.CARRELLISTA:
			_lato = 1.0 if unit_id % 2 == 0 else -1.0; carrello = MeshInstance3D.new(); carrello.mesh = load("res://operatori/modelli/zombie_carrello_m.res"); carrello.material_override = mat; carrello.extra_cull_margin = 0.5; fig.add_child(carrello)
			_posa_carrello(); _orienta(); ossa.applica(_aggiusta(_ora))
		T.BRUCIATO: _accendi()


# --- il carrello

func _orienta() -> void: super(); if carrello != null: fig.position = Basis(Vector3.UP, _yaw) * Vector3(0, 0, -ARRETRA * _size) + Vector3(0, 0.012, 0)


func _posa_carrello() -> void:
	var t := Transform3D(Basis(), Vector3(0, 0, DAVANTI + _avanti)); var ruote := Vector3(0, 0, 0.40 if _muso > 0 else -0.34); var orlo := Vector3(0.25 * _lato, 0, 0)
	t = t * Transform3D(Basis(Vector3.RIGHT, deg_to_rad(_muso)), ruote) * Transform3D(Basis(), -ruote) * Transform3D(Basis(Vector3.BACK, deg_to_rad(_balla - 87.0 * _lato * _rovescio)), orlo * _rovescio) * Transform3D(Basis(), -orlo * _rovescio); carrello.transform = t


## Le mani stanno sulla maniglia, dovunque sia.
func _aggiusta(p: Scheletro.Posa) -> Scheletro.Posa:
	if carrello == null or _stringe <= 0.0: return p
	var o := Scheletro.Posa.mix(p, p, 0.0); var m := _mani(Scheletro.Posa.mix(p, p, 0.0), carrello.transform * MANIGLIA, carrello.transform * (MANIGLIA * Vector3(-1, 1, 1))); o.mano = p.mano.lerp(m.mano, _stringe); o.destra = p.destra.lerp(m.destra, _stringe); o.libera = 1.0; o.libera_d = 1.0; return o


func _muovi_carrello(passi: Array) -> void:   # [cosa, a quanto, in quanto, come rallenta]
	if _mosso != null: _mosso.kill()
	_mosso = create_tween()
	for q in passi: _mosso.tween_method(func(k: float) -> void: set(q[0], k); _posa_carrello(), get(q[0]) if q.size() < 5 else q[4], q[1], q[2]).set_trans(Tween.TRANS_QUAD).set_ease(q[3])


func _in_piedi() -> Scheletro.Posa:
	if razza == T.BRUCIATO: var b := Scheletro.Posa.new(); var v := 1.0 if unit_id % 2 == 0 else -1.0; b.pel = Vector3(0.02 * v, 0.91, 0); b.chs_q = Scheletro.giro(12, 6 * v, -7 * v); b.head_q = Scheletro.giro(-6, 0, 12 * v); return _mani(b, Vector3(0.36, 1.02, 0.34), Vector3(-0.40, 1.10, 0.26))
	if razza != T.CARRELLISTA: return super()
	var p := Scheletro.Posa.new(); var l := 1.0 if unit_id % 2 == 0 else -1.0
	match umore:
		Umore.MIRA, Umore.CORSA:   # basso dietro la maniglia, una gamba indietro: un toro
			p.pel = Vector3(0, 0.80, -0.20); p.pel_q = Scheletro.giro(20); p.chs_q = Scheletro.giro(50, 0, 3 * l); p.head_q = Scheletro.giro(-14, 0, 8 * l); p.pie = [Vector3(0.15, 0.105, 0.14), Vector3(-0.17, 0.16, -0.62)]; p.pie_q = [Quaternion.IDENTITY, Scheletro.giro(46)]
		Umore.STORDITO:   # piegato sulla maniglia, le braccia dentro
			p.pel = Vector3(0.03 * l, 0.88, 0.04); p.pel_q = Scheletro.giro(24, 0, 5 * l); p.chs_q = Scheletro.giro(74, 6 * l, 10 * l); p.head_q = Scheletro.giro(66, 0, 26 * l); p.pie = [Vector3(0.20, 0.105, -0.06), Vector3(-0.22, 0.105, -0.20)]; return _mani(p, Vector3(0.16, 0.72, 0.66), Vector3(-0.14, 0.78, 0.60))
		_: p.pel = Vector3(0.01 * l, 0.90, -0.04); p.pel_q = Scheletro.giro(5); p.chs_q = Scheletro.giro(27, 4 * l, -5 * l); p.head_q = Scheletro.giro(2, -8 * l, 14 * l); p.pie = [Vector3(0.16, 0.105, 0.08), Vector3(-0.17, 0.105, -0.17)]
	return _libera(p, Vector3(0.2, 0.1, 0.4), Vector3(-0.2, 0.1, 0.4))


func andatura(f: float) -> Scheletro.Posa:
	var o := sin(f * TAU)
	match razza:
		T.BRUCIATO:   # in fretta, con le braccia che cercano: non ci vede piu
			var b := _pesante(f, 0.36, 0.9, 14); b.head_q = Scheletro.giro(-8, 14 * o, 10 * cos(f * TAU)); return _mani(b, Vector3(0.34, 1.12 + 0.10 * o, 0.46 + 0.08 * cos(f * TAU)), Vector3(-0.36, 1.14 - 0.10 * o, 0.44 - 0.08 * cos(f * TAU)))
		T.CARRELLISTA:
			var p: Scheletro.Posa
			if umore == Umore.CORSA: p = Scheletro.corsa(f); p.pel += Vector3(0, -0.05, -0.16); p.pel_q = Scheletro.giro(22, -9 * cos(f * TAU), 3 * o); p.chs_q = Scheletro.giro(46, 7 * cos(f * TAU), -4 * o); p.head_q = Scheletro.giro(-12, 0, 6 * o); for i in 2: p.pie[i].z = p.pie[i].z * 1.2 - 0.22
			else: p = _pesante(f, 0.30, 0.5, 27)
			return _libera(p, Vector3(0.2, 0.1, 0.4), Vector3(-0.2, 0.1, 0.4))
	return super(f)


## Dondola, spinge avanti e indietro, traballa: col carrello si muove anche lui.
func _vivi(b: Scheletro.Posa) -> Scheletro.Posa:
	var p := super(b)
	if carrello == null or _rovescio > 0.0: return p
	var v := smoothstep(0, 1, _vita)
	match umore:
		Umore.MIRA: var o := sin(_ore * TAU / 0.92); _avanti = 0.075 * o * v; p.pel.z += 0.045 * o * v; p.pel.y -= 0.012 * absf(o) * v; p.pie[1] = p.pie[1] + Vector3(0, 0.05 * maxf(0, o), 0.13 * o) * v; _balla = 1.2 * sin(_ore * 21.0) * v
		Umore.STORDITO: _avanti = 0.0; p.pel += Vector3(0.05 * sin(_ore * TAU / 2.3), 0, 0.02 * cos(_ore * TAU / 2.3)) * v; p.head_q = p.head_q * Scheletro.giro(9 * sin(_ore * TAU / 1.7) * v, 0, 14 * cos(_ore * TAU / 2.3) * v)
		_: _avanti = 0.02 * sin(_ore * TAU / 5.3 + unit_id) * v; _balla = 0.0
	if _mosso == null or not _mosso.is_running(): _posa_carrello()
	return _aggiusta(p)


## Come sta secondo le regole. Lo chiama la partita ad azione finita.
func stato(z: UnitaZombie) -> void:
	if carrello == null or hp <= 0 or posa == "morto": return
	var u := Umore.MIRA if z.carica != Vector2i.ZERO else (Umore.STORDITO if z.stordito else Umore.NORMALE)
	if u != umore: _umore_a(u); pose("ready")


func _umore_a(u: Umore) -> void:
	umore = u; _stringe = 0.0 if u == Umore.STORDITO else 1.0; _pose.ready = _in_piedi()
	if u == Umore.NORMALE: _muso = 0.0; _avanti = 0.0; _balla = 0.0; _posa_carrello()


## Da che parte partira: si abbassa dietro la maniglia e gratta il pavimento.
func punta(dir: Vector2i) -> void: face(dir); _umore_a(Umore.MIRA); _riposo = "ready"; pose("ready")


## La rincorsa, tutta d'un fiato. fatti: [dopo quante caselle, cosa succede], in ordine. da_fermo: prende velocita.
func corri(caselle: int, dir: Vector2i, fatti: Array, da_fermo: bool) -> void:
	if umore != Umore.CORSA: _umore_a(Umore.CORSA)
	face(dir); var da := position; var verso_ := Vector3(dir.x, 0, dir.y); var su := SCATTO if da_fermo else 0.0; var v := 1.0 / CORSA; var spinta := v * su * 0.5
	if posa != "ready": pose("ready")
	var dura := sqrt(2.0 * caselle * su / v) if caselle < spinta else (caselle - spinta) * CORSA + su
	_corre = true; _attesa = 0.0; set_process(true); var f0 := _fase; var stato_ := {i = 0}
	var tw := create_tween(); tw.tween_method(func(t: float) -> void:
		var s := float(caselle) if t >= dura else (v * t * t / (2.0 * su) if t < su else spinta + v * (t - su))
		if hp > 0: position = da + verso_ * s; _fase = f0 + s * 0.36; _balla = 1.8 * sin(s * 7.0); _muso = -2.5 - 1.5 * sin(s * 5.0); _posa_carrello()
		while stato_.i < fatti.size() and s >= fatti[stato_.i][0]: var f: Callable = fatti[stato_.i][1]; stato_.i += 1; f.call(), 0.0, dura, maxf(dura, 0.02)); await tw.finished
	while stato_.i < fatti.size(): var f: Callable = fatti[stato_.i][1]; stato_.i += 1; f.call()
	if caselle > 0: cell += dir * caselle
	_attesa = 0.14


## Contro qualcosa: la coda del carrello si alza, lui ci vola sopra, poi resta li piegato.
func sbatte() -> void:
	_corre = false; _attesa = 0.0; _corsa = 0.0; umore = Umore.STORDITO; _stringe = 0.0; _balla = 0.0; _muso = 0.0; _pose.ready = _in_piedi()
	if not _vivo(): _posa_carrello(); return
	_muovi_carrello([["_muso", 19.0, 0.07, Tween.EASE_OUT, 0.0], ["_muso", 0.0, 0.20, Tween.EASE_IN, 19.0], ["_muso", 5.0, 0.07, Tween.EASE_OUT, 0.0], ["_muso", 0.0, 0.10, Tween.EASE_IN, 5.0]])
	_fai([[_sopra(1.0), 0.07, 0.03], [_sopra(0.55), 0.14, 0.02], [_in_piedi(), 0.30, 0.20]])


static func _sopra(k: float) -> Scheletro.Posa:
	var p := Scheletro.Posa.new(); p.pel = Vector3(0, lerpf(0.88, 1.08, k), lerpf(0.04, 0.26, k)); p.pel_q = Scheletro.giro(lerpf(20, 58, k)); p.chs_q = Scheletro.giro(lerpf(66, 100, k), 0, 8); p.head_q = Scheletro.giro(lerpf(50, 74, k), 0, 14)
	p.pie = [Vector3(0.18, lerpf(0.105, 0.52, k), lerpf(-0.06, -0.42, k)), Vector3(-0.20, lerpf(0.105, 0.42, k), lerpf(-0.20, -0.50, k))]; p.pie_q = [Scheletro.giro(50 * k), Scheletro.giro(60 * k)]; return _mani(p, Vector3(0.24, lerpf(0.72, 0.86, k), lerpf(0.66, 0.92, k)), Vector3(-0.26, lerpf(0.78, 0.94, k), lerpf(0.60, 0.86, k)))


func _rovescia(subito: bool) -> void:
	_stringe = 0.0; _muso = 0.0; _balla = 0.0
	if _mosso != null: _mosso.kill()
	if subito or not _vivo(): _rovescio = 1.0; _avanti = 0.10; _posa_carrello(); return
	_avanti = 0.10; _muovi_carrello([["_rovescio", 0.12, 0.16, Tween.EASE_OUT, 0.0], ["_rovescio", 1.0, 0.30, Tween.EASE_IN, 0.12], ["_rovescio", 0.93, 0.08, Tween.EASE_OUT, 1.0], ["_rovescio", 1.0, 0.10, Tween.EASE_IN, 0.93]])


# --- chi cade, chi fa finta

func _muore(arma_: String, dir: Vector3, ostacoli: Array[AABB]) -> void:
	super(arma_, dir, ostacoli)
	if carrello != null: _rovescia(false)
	if not _fuoco.is_empty(): _spegni(1.3 if _vivo() else 0.0)


func steso(ostacoli: Array[AABB]) -> void:
	super(ostacoli)
	if carrello != null: _rovescia(true)
	if not _fuoco.is_empty(): _spegni(0.0)


func rialzati(da: Pedina) -> void:
	super(da)
	if carrello != null and da is PedinaRazza: _rovescio = 1.0; _stringe = 0.0; _posa_carrello(); _muovi_carrello([["_rovescio", 0.0, 0.55, Tween.EASE_IN_OUT, 1.0], ["_stringe", 1.0, 0.25, Tween.EASE_OUT, 0.0]])


## I cadaveri stanno fermi. Lui no: il petto si alza appena, e ogni tanto la testa si gira piano verso chi gli e piu vicino.
func respira(dt: float) -> void:
	if posa != "morto" or not finge: super(dt); _arde(dt); return
	if corpo == null or not corpo.fermo or not is_visible_in_tree(): return
	if _fermo.is_empty(): for i in ossa.get_bone_count(): _fermo.append(ossa.get_bone_pose(i))
	_ore += dt; var fiato := pow(maxf(0.0, sin(_ore * TAU / 3.6)), 0.8); var c := _fermo[Scheletro.CHS]; ossa.set_bone_pose_scale(Scheletro.CHS, Vector3(1.0 + 0.035 * fiato, 1.0 + 0.012 * fiato, 1.0 + 0.075 * fiato)); ossa.set_bone_pose_position(Scheletro.CHS, c.origin + Vector3(0, 0.006 * fiato, 0))
	var u := _ore / 7.5; var k := floori(u); var t := (u - k) * 7.5; var quanto := smoothstep(0.3, 1.5, t) * (1.0 - smoothstep(2.9, 3.6, t)) if _caso(k + 40) > 0.25 else 0.0
	var h := _fermo[Scheletro.HEAD]; if cerca == Vector3.INF or quanto <= 0.0: ossa.set_bone_pose_rotation(Scheletro.HEAD, h.basis.get_rotation_quaternion()); return
	var la := (Transform3D(fig.basis, position + fig.position).affine_inverse() * (cerca + Vector3(0, 0.6, 0)) - h.origin).normalized(); var ora := (h.basis * Vector3.BACK).normalized(); var asse := ora.cross(la)
	if asse.length() > 0.02: ossa.set_bone_pose_rotation(Scheletro.HEAD, Quaternion(asse.normalized(), minf(ora.angle_to(la), deg_to_rad(38)) * quanto) * h.basis.get_rotation_quaternion())


## Smette di fingere e resta li: l'hanno finito.
func scoperto() -> void:
	finge = false; if corpo != null and corpo.morto and _vivo(): corpo.scuoti(1.0); set_process(true)
	if _fermo.is_empty(): return
	ossa.set_bone_pose_scale(Scheletro.CHS, Vector3.ONE); ossa.set_bone_pose_rotation(Scheletro.HEAD, _fermo[Scheletro.HEAD].basis.get_rotation_quaternion())


## Era fra i cadaveri. Un braccio scatta, si chiude sulla caviglia, morde li; poi si tira su.
func prende_le_gambe(da: Pedina, chi: Vector3) -> void:
	var d := (chi - position) * Vector3(1, 0, 1); var via := d.normalized(); _yaw = atan2(via.x, via.z); _yaw_meta = _yaw; _orienta(); ring.visible = true; _riposo = "ready"
	if da == null or not _vivo(): pose("ready"); return
	var qui := Transform3D(fig.basis, position + fig.position).affine_inverse() * Transform3D(da.fig.basis, da.position + da.fig.position); _steso.clear()
	for i in ossa.get_bone_count(): _steso.append(qui * Transform3D(Basis(da.ossa.get_bone_pose_rotation(i)), da.ossa.get_bone_pose_position(i)))
	_ferma_gesto(); posa = "gesto"; _corre = false; _ora = _presa(0.0); _vai(_presa(0.0), 0.15); _alza = true; var casa := Mappa.at(cell); var li := casa + via * maxf(0.0, d.length() - 0.72)
	var tw := create_tween(); tw.tween_property(self, "position", li, PRESA).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT); tw.tween_interval(0.80); tw.tween_property(self, "position", casa, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	_gesto = create_tween(); _gesto.tween_interval(0.16); _gesto.tween_callback(func() -> void: _alza = false; _vai(_presa(1.0), 0.09)); _gesto.tween_interval(0.16)
	for s: float in [1.0, -1.0, 0.7]: _gesto.tween_callback(func() -> void: _vai(_presa(1.0, s), 0.13)); _gesto.tween_interval(0.16)
	_gesto.tween_interval(0.12); _gesto.tween_callback(func() -> void: _vai(_pose.kneel, 0.40)); _gesto.tween_interval(0.42); _gesto.tween_callback(func() -> void: _gesto = null; pose("ready"))


## A pancia in giu, le mani su una caviglia. k: 0 allungato, 1 i denti nel polpaccio.
static func _presa(k: float, scuoti := 0.0) -> Scheletro.Posa:
	var p := Scheletro.Posa.new(); p.pel = Vector3(0, 0.15, lerpf(-0.60, -0.40, k)); p.pel_q = Scheletro.giro(84, 0, 5 * scuoti); p.chs_q = Scheletro.giro(lerpf(78, 54, k), 8 * scuoti, 8 * scuoti); p.head_q = Scheletro.giro(lerpf(26, 2, k), 16 * scuoti, 12 * scuoti)
	p.pie = [Vector3(0.17, 0.09, lerpf(-1.40, -1.20, k)), Vector3(-0.26, 0.10, lerpf(-1.26, -1.00, k))]; p.pie_q = [Scheletro.giro(78), Scheletro.giro(72)]; p.polo = [Vector3(0.4, -1, 0.2), Vector3(-0.8, -1, 0.3)]
	return _mani(p, Vector3(0.13, lerpf(0.09, 0.16, k), lerpf(0.20, 0.62, k)), Vector3(-0.11, lerpf(0.09, 0.20, k), lerpf(0.10, 0.60, k)))


# --- il bruciato

## Ormai e carbone: ai colpi si sporca poco.
func _si_macchia(quanto: float) -> void: super(quanto * (0.4 if razza == T.BRUCIATO else 1.0))


func _accendi() -> void:
	if _vampe.is_empty():
		for i in FUOCHI.size(): var v := ShaderMaterial.new(); v.shader = load("res://effetti/fuoco.gdshader"); v.set_shader_parameter("fisso", 3.0 + i * 7.3); v.set_shader_parameter("copre", 0.45); v.set_shader_parameter("forza", 0.92); v.set_shader_parameter("radice", 0.42); _vampe.append(v)
	for q in FUOCHI:
		var b := _osso(q[0]); var f := MeshInstance3D.new(); f.mesh = Effetti._q(); f.material_override = _vampe[_fuoco.size()]; f.position = q[1] - ossa.get_bone_rest(q[0]).origin; f.scale = Vector3.ONE * q[2]; f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; f.extra_cull_margin = 2.0; b.add_child(f); _fuoco.append(f)
	var petto := _osso(Scheletro.CHS); _luce = OmniLight3D.new(); _luce.light_color = Color(1.0, 0.46, 0.14); _luce.light_energy = 1.0; _luce.omni_range = 2.3; _luce.position = Vector3(0, 0.25, -0.35); petto.add_child(_luce)
	_faville = CPUParticles3D.new(); var g := QuadMesh.new(); g.size = Vector2.ONE * 0.055; var m := StandardMaterial3D.new(); m.albedo_texture = Effetti.ALONE; m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = Color(1.5, 0.66, 0.18); m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; m.vertex_color_use_as_albedo = true; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; g.material = m
	_faville.mesh = g; _faville.amount = 16; _faville.lifetime = 1.2; _faville.lifetime_randomness = 0.5; _faville.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE; _faville.emission_sphere_radius = 0.22; _faville.direction = Vector3.UP; _faville.spread = 25; _faville.gravity = Vector3(0.15, 0.9, 0); _faville.initial_velocity_min = 0.3; _faville.initial_velocity_max = 0.9
	_faville.color_ramp = Effetti._rampa([[0.0, Color(1, 1, 1, 1)], [0.6, Color(1, 0.6, 0.4, 0.9)], [1.0, Color(0.6, 0.1, 0.05, 0)]]); _faville.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _faville.local_coords = false; _faville.position = Vector3(0, 0.2, 0); petto.add_child(_faville)


func _osso(i: int) -> BoneAttachment3D:
	var n := "su%d" % i; if ossa.has_node(n): return ossa.get_node(n)
	var b := BoneAttachment3D.new(); b.name = n; ossa.add_child(b); b.bone_idx = i; return b


## La luce trema come il fuoco.
func _arde(dt: float) -> void: if _luce != null and _ardore > 0.0: _luce.light_energy = _ardore * (0.95 + 0.20 * sin(_ore * 9.0) + 0.13 * sin(_ore * 23.0 + 1.3)); if is_processing(): _ore += dt


func _spegni(dur: float) -> void:
	_faville.emitting = false
	if dur <= 0.0: _brucia_a(0.0); return
	create_tween().tween_method(_brucia_a, _ardore, 0.0, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


func _brucia_a(k: float) -> void:
	_ardore = k; _luce.light_energy = 0.95 * k
	for i in _fuoco.size(): _fuoco[i].scale = Vector3.ONE * maxf(0.001, FUOCHI[i][2] * k); _fuoco[i].visible = k > 0.02
