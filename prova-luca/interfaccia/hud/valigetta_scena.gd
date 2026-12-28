class_name ValigettaScena
extends SubViewport
## La valigetta delle armi in 3D: guscio, coperchio, chiusure, griglia e quello che c'e dentro. Solo figura: cosa c'e dentro e i clic li sa valigetta_hud.gd.
## Modelli e misure da strumenti/valigetta.py. La vasca ha il centro nell'origine, il coperchio gira sulla cerniera in alto. L'arma in mano non sta nel suo posto: e appesa nel coperchio.

const C := 0.105
const COL := 10
const RIG := 6
const W := COL * C + 0.09
const H := RIG * C + 0.09
const M := H / 2 + 0.030              # dalla cerniera al centro del coperchio
const VANO := Vector3(0, M + 0.088, -0.012)   # dove sta appesa l'arma, nel coperchio
const NUMERI := [-0.408, -0.204, 0.0, 0.204, 0.408]   # le cinque finestre della targa
const PENDE := 0.44                    # coperchio aperto: quanto resta indietro, in radianti
const DURA := 1.05                     # secondi per aprirsi
const CHIUDE := 0.45
## x, y, larghezza, altezza in quadretti. Gli stessi di strumenti/valigetta.py.
const POSTI := {
	morti = {lunga = Rect2(0, 0, 8, 2), giubbotto = Rect2(8, 0, 2, 2), media = Rect2(0, 2, 6, 2), pistola = Rect2(6, 2, 4, 2), lama = Rect2(0, 4, 6, 1), bende = Rect2(0, 5, 2, 1), antidoti = Rect2(2, 5, 2, 1), stecche = Rect2(4, 5, 2, 1), h = Rect2(6, 4, 2, 2), j = Rect2(8, 4, 2, 2)},
	armi = {lunga = Rect2(0, 0, 10, 2), media = Rect2(0, 2, 6, 2), pistola = Rect2(6, 2, 4, 2), lama = Rect2(0, 4, 6, 1), colpi = Rect2(0, 5, 6, 1)}}
## tinta, sotto la vernice, quanto e vissuta, macchia, quanto e sporca, luce
const TEMI := {
	dm = [Color("3a4450"), Color("8f9aa5"), 0.25, Color("20262c"), 0.0, Color("dcebff")],
	inc = [Color("33353a"), Color("a98b2c"), 0.40, Color("1c1c1e"), 0.10, Color("fff0d0")],
	zombie = [Color("5a5f45"), Color("8a7f6a"), 0.75, Color("3d1a10"), 0.90, Color("ffdca8")],
	dif = [Color("4c5558"), Color("9aa4a8"), 0.50, Color("2a3033"), 0.35, Color("ffd9a0")],
	est = [Color("2f4339"), Color("a7b3aa"), 0.30, Color("1c2620"), 0.08, Color("e6ffe9")]}

var aperta := 0.0                      # 0 chiusa, 1 aperta: il tempo dell'animazione
var guarda := Vector2.ZERO             # il puntatore, da -1 a 1: la valigetta si gira appena
var _tipo := "armi"
var _perno := Node3D.new()
var _coperchio := Node3D.new()
var _chiusure: Array[Node3D] = []
var _maniglia: Node3D
var _cam := Camera3D.new()
var _luce := OmniLight3D.new()
var _uber: ShaderMaterial
var _cose := {}                        # posto -> {nodo, base: Transform3D, su, arma, scala}
var _appesa := ""                      # il posto dell'arma in mano
var _sopra := ""
var _ora := 0.0
var _arriva := 1.0                     # le cose di un altro soldato che salgono


func vesti(tema: String, morti: bool) -> void:
	_tipo = "morti" if morti else "armi"; own_world_3d = true; transparent_bg = true; msaa_3d = MSAA_4X; render_target_update_mode = UPDATE_DISABLED; positional_shadow_atlas_size = 0
	var t: Array = TEMI[tema]; var e := WorldEnvironment.new(); var x := Environment.new(); e.environment = x; x.background_mode = Environment.BG_COLOR; x.background_color = Color(0, 0, 0, 0); x.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	x.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; x.ambient_light_color = Color(0.72, 0.79, 0.92); x.ambient_light_energy = 0.50; add_child(e)
	for q: Array in [[Vector3(-1.1, 1.7, 2.0), Color(1.0, 0.93, 0.83), 1.9, true], [Vector3(1.7, 0.2, 1.0), Color(0.55, 0.74, 1.0), 0.9, false]]:
		var l := DirectionalLight3D.new(); add_child(l); l.look_at_from_position(q[0], Vector3.ZERO); l.light_color = q[1]; l.light_energy = q[2]; l.shadow_enabled = q[3]; l.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL; l.directional_shadow_max_distance = 8.0; l.shadow_blur = 1.4
	var m := Mappa.new(); _uber = m.make_material(Mappa.BLUE, 0.10); _uber.set_shader_parameter("fog_on", 0.0); _uber.set_shader_parameter("ossa", 1.0); m.free()
	var g := ShaderMaterial.new(); g.shader = load("res://interfaccia/hud/valigetta.gdshader"); g.set_shader_parameter("grana", load("res://mappe/magazzino_grana.png"))
	for k in 5: g.set_shader_parameter(["tinta", "sotto", "vissuta", "macchia", "sporca"][k], t[k])
	add_child(_perno); _pezzo(_perno, "guscio", g); _pezzo(_perno, "letto_" + _tipo, _uber); _coperchio.position = Vector3(0, H / 2 + 0.030, 0.004); _perno.add_child(_coperchio); _pezzo(_coperchio, "coperchio_guscio", g); _pezzo(_coperchio, "coperchio_dentro", _uber)
	for s in [-1, 1]:
		var c := _pezzo(_perno, "chiusura", _uber); c.position = Vector3(s * W * 0.30, -H / 2 - 0.020, 0.014); _chiusure.append(c); _pezzo(_perno, "cerniera", _uber).position = Vector3(s * W * 0.32, H / 2 + 0.030, 0.012)
	_maniglia = _pezzo(_perno, "maniglia", _uber); _maniglia.position = Vector3(0, -H / 2 - 0.036, -0.045)
	_luce.position = Vector3(0, M + 0.20, 0.10); _luce.light_color = t[5]; _luce.omni_range = 0.85; _luce.omni_attenuation = 1.2; _coperchio.add_child(_luce); _cam.fov = 20.0; add_child(_cam); _cam.make_current(); passa(0.0)


func _pezzo(padre: Node3D, nome: String, mat: Material) -> MeshInstance3D:
	var o := MeshInstance3D.new(); o.mesh = load("res://mappe/modelli/p_valigia_%s_m.res" % nome); o.material_override = mat; o.extra_cull_margin = 1.0; padre.add_child(o); return o


func centro(posto: String) -> Vector3: var q: Rect2 = POSTI[_tipo][posto]; return Vector3(-COL * C / 2 + q.get_center().x * C, RIG * C / 2 - q.get_center().y * C, 0)


## cose: posto -> {arma} del roster, oppure {pezzo} di strumenti/valigetta.py. in_mano: il posto di quella nel coperchio. altro: e un altro soldato, e le cose risalgono.
func riempi(cose: Dictionary, in_mano: String, altro: bool) -> void:
	for p: String in _cose.keys(): if not cose.has(p) or cose[p] != _cose[p].voce: _cose[p].nodo.queue_free(); _cose.erase(p)
	for p: String in cose: if not _cose.has(p): _cose[p] = _metti(p, cose[p])
	_appesa = in_mano; if altro: _arriva = 0.0
	for p: String in _cose: if altro: _cose[p].volo = float(p == in_mano)


func _metti(p: String, voce: Dictionary) -> Dictionary:
	var q: Rect2 = POSTI[_tipo][p]; var spazio := q.size * C - Vector2(0.03, 0.03); var d := centro(p); var nodo := Node3D.new(); _perno.add_child(nodo)
	if voce.has("pezzo"): _pezzo(nodo, voce.pezzo, _uber); return {nodo = nodo, voce = voce, base = Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * voce.get("scala", 1.0)), d + Vector3(0, 0, -0.048)), su = 0.0, volo = 0.0, grande = 1.0}
	var ossa := Skeleton3D.new(); var pelle := Skin.new(); nodo.add_child(ossa)
	for i in 19: ossa.add_bone("o%d" % i); pelle.add_bind(i, Transform3D.IDENTITY)
	for i in [Scheletro.MANO_S, Scheletro.MANO_D]: ossa.set_bone_pose_scale(i, Vector3.ONE * 0.0001)   # via i guanti
	var a := MeshInstance3D.new(); a.mesh = ArmaInMano.modello(voce.arma); a.material_override = _uber; a.skin = pelle; ossa.add_child(a); a.skeleton = a.get_path_to(ossa); a.extra_cull_margin = 2.0
	# di fianco, canna a destra. L'altezza vera si legge dall'immagine: nel modello ci sono anche i guanti
	var foto := FotoArma.pieno(voce.arma).size; var bb := a.mesh.get_aabb(); var alta := bb.size.z * foto.y / foto.x; ossa.transform = Transform3D(Basis(Vector3(0, 0, -1), Vector3(0, 1, 0), Vector3(1, 0, 0)), Vector3.ZERO); var ce := bb.get_center(); ossa.position = -Vector3(ce.z, bb.position.y + bb.size.y * 0.52, 0)
	var corta := lerpf(0.72, 1.0, smoothstep(0.25, 0.60, bb.size.z)); var k := minf(spazio.x * corta / bb.size.z, spazio.y * 1.02 / alta)
	return {nodo = nodo, voce = voce, base = Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * k), d + Vector3(0, 0, -0.045)), su = 0.0, volo = 0.0, grande = minf(0.93 * corta / bb.size.z, 0.30 / alta)}


static func _tratto(t: float, da: float, a: float) -> float: return clampf(inverse_lerp(da, a, t), 0.0, 1.0)
static func _molla(t: float) -> float: var q := t - 1.0; return 1.0 + q * q * (2.35 * q + 1.35)   # arriva, passa appena oltre e torna
static func _piano(t: float) -> float: return t * t * (3.0 - 2.0 * t)


## Un passo del tempo. Le parti si muovono una dopo l'altra: arriva, scattano le chiusure, si alza il coperchio, si accende la luce, l'arma in mano sale al suo posto.
func passa(dt: float) -> void:
	_ora += dt; _arriva = minf(1.0, _arriva + dt * 3.2); var t := aperta; var viene := _piano(_tratto(t, 0.0, 0.32)); var scatto := _molla(_tratto(t, 0.22, 0.36)); var alza := _tratto(t, 0.34, 0.80); alza = _molla(alza) if alza > 0.0 else 0.0
	var urto := sin(_tratto(t, 0.62, 0.98) * PI * 2.0) * (1.0 - _tratto(t, 0.62, 0.98)) * 0.035
	var chiusa := Transform3D(Basis.from_euler(Vector3(-0.72, 0.42, 0.10)).scaled(Vector3.ONE * 0.36), Vector3(-0.365, -0.315, 0.0)); var qui := Transform3D(Basis.from_euler(Vector3(urto + guarda.y * 0.05, guarda.x * 0.07, 0)), Vector3(0, -0.015, 0))
	_perno.transform = Transform3D(Basis(chiusa.basis.get_rotation_quaternion().slerp(qui.basis.get_rotation_quaternion(), viene)).scaled(Vector3.ONE * lerpf(0.36, 1.0, viene)), chiusa.origin.lerp(qui.origin, viene) + Vector3(0, sin(viene * PI) * 0.10, 0))
	_coperchio.rotation.x = lerpf(PI, PENDE, alza); _coperchio.position.z = lerpf(0.016, 0.004, minf(alza, 1.0)); for c in _chiusure: c.rotation.x = -2.0 * scatto * float(t > 0.0)
	_maniglia.rotation.x = lerpf(-0.12, 0.9, viene) + urto * 4.0; _luce.light_energy = 0.30 * _piano(_tratto(t, 0.62, 0.95))
	var i := 0
	for p: String in _cose:
		var o: Dictionary = _cose[p]; o.su = move_toward(o.su, float(p == _sopra and p != _appesa), dt * 6.0); o.volo = move_toward(o.volo, float(p == _appesa) * float(t > 0.70), dt * 3.4)
		var sale := _piano(clampf(_arriva * 1.8 - i * 0.09, 0.0, 1.0)); var nel: Transform3D = o.base; nel.origin.z += -0.07 * (1.0 - sale) + 0.055 * _piano(o.su); nel.basis = Basis.from_euler(Vector3(0.16, -0.20, 0.0) * _piano(o.su)) * nel.basis
		var v := _piano(o.volo); var tr := nel
		if v > 0.0:
			var su := _coperchio.transform * Transform3D(Basis.from_euler(Vector3(0.03 * sin(_ora * 0.9), 0.07 * sin(_ora * 0.7) - 0.05, 0)).scaled(Vector3.ONE * o.grande), VANO + Vector3(0, 0, 0.02)); var dove := nel.origin.lerp(su.origin, v) + Vector3(0, 0, sin(v * PI) * 0.28)
			tr = Transform3D(Basis(nel.basis.get_rotation_quaternion().slerp(su.basis.get_rotation_quaternion(), v)).scaled(Vector3.ONE * lerpf(nel.basis.get_scale().x, su.basis.get_scale().x, v)), dove)
		o.nodo.transform = tr; o.nodo.visible = t > 0.30; i += 1
	_cam.look_at_from_position(Vector3(0.14, -0.60, 4.74), Vector3(0, 0.330, 0))


func sopra(posto: String) -> void: _sopra = posto
## Si muove ancora qualcosa? Se no non serve ridisegnarla.
func ferma() -> bool: return aperta <= 0.0 or false


# --- dal 3D allo schermo, in punti di questa finestra

func punto(p: Vector3) -> Vector2: return _cam.unproject_position(_perno.transform * p)
func nel_coperchio(x: float, y: float, z := -0.02) -> Vector2: return _cam.unproject_position(_perno.transform * (_coperchio.transform * Vector3(x, M + y, z)))
func riquadro(posto: String) -> Rect2:
	var q: Rect2 = POSTI[_tipo][posto]; var d := centro(posto); var m := q.size * C / 2; var r := Rect2(punto(d + Vector3(-m.x, m.y, -0.02)), Vector2.ZERO)
	for s: Vector2 in [Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1)]: r = r.expand(punto(d + Vector3(m.x * s.x, m.y * s.y, -0.02)))
	return r.grow(-0.005 * r.size.x - 2.0)   # di profilo i bordi vicini si toccano: un filo piu dentro
