class_name PiedeDiPorco
extends Node3D
## Come si apre una cassa: piede di porco nella serratura della cassa armi, due ganci sui rifornimenti di plastica. Muove il soldato e i ferri; il coperchio lo muove AperturaCassa.
## Tutto dipende solo dal tempo: chi salta arriva subito alla fine, senza pezzi a mezz'aria.

const LUNGO := 0.66                 # il ferro, in caselle
const PRESE := [0.34, 0.56]         # dove lo tengono destra e sinistra, dalla punta, in metri del modello
const DURATA := {p_cassa_armi_m = 1.52, p_militare_m = 1.16}
const CEDE := {p_cassa_armi_m = 1.04, p_militare_m = 0.88}      # da qui il coperchio si alza
const DISTANZA := {p_cassa_armi_m = 0.22, p_militare_m = 0.42}  # tra chi apre e la cassa
const PUNTA := 0.53                 # quanto davanti a lui arriva la punta: il bordo della serratura
const SCOSTA := 0.30                # il passo indietro quando i petali scattano
const SUONI := {
	p_cassa_armi_m = [[0.30, "mat_cassa_ferro"], [0.42, "mat_cassa_leva_1"], [0.74, "mat_cassa_leva_2"], [1.04, "mat_cassa_schianto"]],
	p_militare_m = [[0.28, "mat_cassa_gancio_1"], [0.54, "mat_cassa_gancio_2"], [0.78, "mat_cassa_plastica"]]}

var chi: Pedina
var nome := ""
var punta := Vector3.ZERO           # dove il ferro entra, nel mondo
var ganci: Array[Node3D] = []
var _pose := []                     # [quando, Posa]
var _da := Vector3.ZERO
var _a := Vector3.ZERO
var _b := Vector3.ZERO
var _suonati := 0
var _asta: Node3D


## n: la cassa. fronte: verso di chi apre, visto dalla cassa (asse). taglio: altezza del coperchio. bordo: mezza cassa.
func prepara(p: Pedina, n: MeshInstance3D, quale: String, fronte: Vector3, taglio: float, bordo: Vector2) -> void:
	chi = p; nome = quale; var t := n.global_transform; var via := (p.position - n.position) * Vector3(1, 0, 1); var d := via.normalized(); var dl := t.basis.inverse() * d
	var orlo := minf(bordo.x / maxf(absf(dl.x), 0.001), bordo.y / maxf(absf(dl.z), 0.001)); _da = p.position; _a = Vector3(n.position.x, p.position.y, n.position.z) + d * (orlo + DISTANZA[nome])
	var yaw := atan2(-d.x, -d.z); p._yaw_meta = yaw; p.set_process(true)
	var corpo := Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * p._size), _a + Vector3(0, 0.05, 0)).affine_inverse(); var o := p.ossa
	_b = _a
	if nome == CassaArmi.NOME:
		var fin: float = orlo + DISTANZA[nome] - PUNTA; var l := dl * fin; punta = n.position + d * fin + Vector3(0, CassaArmi.COLMO - CassaArmi.PENDE * maxf(absf(l.x), absf(l.z)), 0); _b = _a + d * SCOSTA; var T := corpo * punta
		_pose = [[0.0, p._ora],
			[0.12, o.lavoro(0.93, 0.0, 8, -14, Vector3(0.24, 0.98, -0.02), Vector3(-0.20, 1.12, 0.16))],      # lo sfila dal fianco
			[0.23, o.lavoro(0.94, -0.04, 6, 4, _presa(T, 72, 1, 0.12), _presa(T, 72, 0, 0.12))],
			[0.30, o.lavoro(0.88, 0.03, 22, 4, _presa(T, 54, 1), _presa(T, 54, 0))],                        # la punta sotto la serratura
			[0.42, o.lavoro(0.88, 0.03, 21, 4, _presa(T, 56, 1), _presa(T, 56, 0))],
			[0.60, o.lavoro(0.83, 0.02, 28, 0, _presa(T, 28, 1), _presa(T, 28, 0))],                        # prima spinta
			[0.72, o.lavoro(0.87, 0.03, 21, 4, _presa(T, 42, 1), _presa(T, 42, 0))],
			[1.03, o.lavoro(0.74, 0.00, 38, -3, _presa(T, -3, 1), _presa(T, -3, 0))],                       # seconda, con tutto il peso
			[1.10, o.lavoro(0.80, -0.03, 22, 6, Vector3(0.20, 0.92, 0.34), Vector3(-0.12, 1.02, 0.46))],    # salta: si butta indietro
			[1.24, o.lavoro(0.90, -0.08, -4, 10, Vector3(0.22, 0.98, 0.28), Vector3(-0.12, 1.12, 0.42))],
			[1.52, o.lavoro(0.92, -0.02, 6, 4, Vector3(0.20, 0.94, 0.26), Vector3(-0.10, 1.02, 0.42))]]
		_asta = _ferro(); add_child(_asta); _asta.visible = false
	else:
		var lato := Vector3.UP.cross(fronte); var largo := 0.25 if absf(fronte.z) > 0.5 else 0.15; var fuori: float = bordo.y if absf(fronte.z) > 0.5 else bordo.x; var mani: Array[Vector3] = []; var su: Array[Vector3] = []; var alte: Array[Vector3] = []
		for k: float in [1.0, -1.0]:
			var g := _gancio(n.material_override); n.add_child(g); g.position = fronte * (fuori + 0.013) + lato * largo * k + Vector3(0, 0.355, 0); g.basis = Basis(Vector3.UP.cross(fronte), Vector3.UP, fronte); ganci.append(g)
			mani.append(corpo * (t * (g.position + Vector3(0, 0.05, 0) + fronte * 0.05))); su.append(corpo * (t * (g.position + Vector3(0, 0.12, 0) + fronte * 0.07))); alte.append(corpo * (t * (g.position + Vector3(0, 0.36, 0) - fronte * 0.10)))
		if mani[0].x < mani[1].x: ganci.reverse(); mani.reverse(); su.reverse(); alte.reverse()   # il primo e sotto la sinistra
		var g0 := o.chinato(0.50, 20, mani[0], mani[1])
		_pose = [[0.0, p._ora], [0.20, g0], [0.28, g0], [0.38, o.chinato(0.50, 18, su[0], mani[1])], [0.54, o.chinato(0.50, 20, su[0], mani[1])],
			[0.64, o.chinato(0.50, 18, su[0], su[1])], [0.80, o.chinato(0.51, 22, su[0], su[1])], [1.06, o.chinato(0.60, 10, alte[0], alte[1])], [1.16, o.chinato(0.60, 8, alte[0], alte[1])]]
	corpo_di(0.0)


## Una mano sul ferro infilato in T e inclinato di tanti gradi. fuori: quanto e ancora sfilato.
static func _presa(T: Vector3, gradi: float, mano: int, fuori := 0.0) -> Vector3:
	var a := deg_to_rad(gradi); return T + Vector3(0.0, sin(a), -cos(a)) * (PRESE[mano] + fuori)


## Tutto com'e al secondo t. suona: chiamato una volta per ogni rumore.
func corpo_di(t: float, suona := Callable()) -> void:
	if not is_instance_valid(chi): return
	var i := 0
	while i < _pose.size() - 2 and t >= _pose[i + 1][0]: i += 1
	var q := clampf((t - _pose[i][0]) / (_pose[i + 1][0] - _pose[i][0]), 0, 1); chi.position = _da.lerp(_a, smoothstep(0.0, 0.20, t)).lerp(_b, smoothstep(1.05, 1.26, t)); chi.metti(Scheletro.Posa.mix(_pose[i][1], _pose[i + 1][1], q * q * (3.0 - 2.0 * q)))
	if _asta != null: _segui(t)
	if not ganci.is_empty(): for k in 2: ganci[k].get_child(0).rotation.x = deg_to_rad(128.0) * _scatto((t - (0.28 + 0.26 * k)) / 0.14)
	var s: Array = SUONI[nome]
	while _suonati < s.size() and t >= s[_suonati][0]:
		if suona.is_valid(): suona.call(s[_suonati][1])
		_suonati += 1


static func _scatto(q: float) -> float: q = clampf(q, 0.0, 1.0); return q * q * (3.0 - 2.0 * q) + 0.12 * sin(q * PI) * q


## Quanto cede la serratura, da 0 a 1, mentre la si forza.
func forzato(t: float) -> float:
	if nome != CassaArmi.NOME or t >= CEDE[nome]: return 0.0
	return 0.50 * (smoothstep(0.42, 0.60, t) - 0.6 * smoothstep(0.60, 0.72, t)) + 0.80 * smoothstep(0.72, 1.03, t)


## Il ferro sta sempre nelle mani; quando e infilato, la punta resta nella fessura.
func _segui(t: float) -> void:
	_asta.visible = t > 0.07; var m := chi.ossa.palmi(); var dx := m[1]; var sx := m[0]; var verso := (dx - sx).normalized(); var libera: Vector3 = dx + verso * PRESE[0] * chi._size
	var dentro := smoothstep(0.24, 0.30, t) * (1.0 - smoothstep(1.04, 1.12, t)); var p := libera.lerp(punta, dentro); var su := ((sx + dx) / 2 - p).normalized()
	var lato := Vector3.UP.cross(su).normalized(); _asta.global_transform = Transform3D(Basis(lato, su, lato.cross(su)).scaled(Vector3.ONE * smoothstep(0.05, 0.12, t)), p)


## Rimette via il ferro e torna sulla sua casella.
func fine(subito := false) -> void:
	if _asta != null: _asta.queue_free(); _asta = null
	if not is_instance_valid(chi) or chi.posa != "gesto": return
	var c := chi; c.pose(c._riposo)
	if subito or not c.is_inside_tree(): c.position = _da
	else: c.create_tween().tween_property(c, "position", _da, 0.25)


# --- i ferri

static var _ferro_m: Mesh
static func _ferro() -> Node3D:
	if _ferro_m == null:
		# dalla punta: scalpello piegato, asta esagonale, ricciolo in fondo
		var via: Array[Vector3] = [Vector3(0, 0, 0.0), Vector3(0, 0.035, 0.006), Vector3(0, 0.075, 0.0), Vector3(0, LUNGO - 0.07, 0.0)]; var largo := [Vector2(0.040, 0.005), Vector2(0.034, 0.013), Vector2(0.021, 0.021), Vector2(0.021, 0.021)]
		for k in range(1, 8): var a := PI * k / 8.0; via.append(Vector3(0, LUNGO - 0.07 + sin(a) * 0.055, -0.055 + cos(a) * 0.055)); largo.append(Vector2(0.021 + 0.007 * maxf(0, k - 5), 0.021 - 0.007 * maxf(0, k - 5)))
		var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES); var giri := []
		for i in via.size():
			var d := (via[mini(i + 1, via.size() - 1)] - via[maxi(i - 1, 0)]).normalized(); var y := Vector3.RIGHT.cross(d); var g: Array[Vector3] = []
			for k in 6: var a := TAU * k / 6.0; g.append(via[i] + Vector3.RIGHT * cos(a) * largo[i].x + y * sin(a) * largo[i].y)
			giri.append(g)
		for i in giri.size() - 1:
			for k in 6:
				var j := (k + 1) % 6; var a: Vector3 = giri[i][k]; var b: Vector3 = giri[i][j]; var c: Vector3 = giri[i + 1][j]; var d: Vector3 = giri[i + 1][k]
				for v: Vector3 in [a, b, c, a, c, d]: s.set_color(Color(0.30, 0.33, 0.37)); s.add_vertex(v)
		s.generate_normals(); _ferro_m = s.commit()
	var n := MeshInstance3D.new(); n.mesh = _ferro_m; var m := StandardMaterial3D.new(); m.albedo_color = Color(0.62, 0.68, 0.76); m.metallic = 0.35; m.roughness = 0.35; m.rim_enabled = true; m.rim = 0.6; m.cull_mode = BaseMaterial3D.CULL_DISABLED; n.material_override = m
	var presa := CylinderMesh.new(); presa.top_radius = 0.025; presa.bottom_radius = 0.025; presa.height = 0.15; presa.radial_segments = 8; presa.rings = 0; var q := MeshInstance3D.new(); q.mesh = presa; q.position.y = 0.40; var mq := StandardMaterial3D.new(); mq.albedo_color = Color(0.85, 0.55, 0.08); mq.roughness = 0.8; q.material_override = mq; n.add_child(q)
	return n


## Un gancio: la piastra sulla cassa e la leva che scatta in fuori. Ruota sulla cerniera, in basso.
static func _gancio(mat: Material) -> Node3D:
	var g := Node3D.new(); var perno := Node3D.new(); g.add_child(perno)
	for x in [[g, Vector3(0.115, 0.055, 0.014), Vector3(0, -0.012, 0.0), Color(0.10, 0.11, 0.10)], [perno, Vector3(0.085, 0.135, 0.020), Vector3(0, 0.062, 0.012), Color(0.62, 0.64, 0.66)], [perno, Vector3(0.100, 0.028, 0.036), Vector3(0, 0.118, 0.014), Color(0.10, 0.11, 0.10)]]:
		var m := MeshInstance3D.new(); m.mesh = _scatola(x[1], x[3]); m.material_override = mat; m.position = x[2]; x[0].add_child(m)
	return g


## Una scatola che parla la lingua di uber.gdshader.
static func _scatola(v: Vector3, c: Color) -> Mesh:
	var b := BoxMesh.new(); b.size = v; var a := b.get_mesh_arrays(); var s := SurfaceTool.new(); s.begin(Mesh.PRIMITIVE_TRIANGLES); var metallo := c.r > 0.4
	for i: int in a[Mesh.ARRAY_INDEX]: s.set_normal(a[Mesh.ARRAY_NORMAL][i]); s.set_color(Color(c.r, c.g, c.b, 1.0)); s.set_uv(Vector2(0.4, 0.7) if metallo else Vector2(0.7, 0.0)); s.set_uv2(Vector2(0, 0.4)); s.add_vertex(a[Mesh.ARRAY_VERTEX][i])
	return s.commit()
