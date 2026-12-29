class_name ScenaViva
extends SubViewport
## Quello che si vede nella finestra di una schermata: soldati e morti veri, che respirano, si guardano intorno e ogni tanto fanno qualcosa.
## Dietro il fumo del colore della modalita (fumo.gdshaderinc). La camera segue il mouse. In GIOCA, al posto del 3D, i riquadri disegnati (riquadri).

const T := Zombie.Tipo
const R := Unit.Role
const AMB := Color(1.0, 0.55, 0.15)
## gente: [chi, x, z, gradi]. Soldati: ruolo e squadra 0 blu, 1 rossa. Morti: tipo e quale faccia.
## camera: quanto lontana, a che altezza guarda, quanto alto e il pezzo di mondo che si vede.
const SCENE := {
	"deathmatch": {tinte = [Color(0.06, 0.26, 1.0), Color(1.0, 0.07, 0.04)], taglio = 1.0, faro = Vector2(0.24, 0.25), camera = [3.6, 0.93, 0.90], chiave = 1.25,
		soldati = [[R.HEAVY, 0, -1.34, -0.42, 34], [R.ASSAULT, 0, -0.80, 0.0, 30], [R.ENGINEER, 0, -0.46, -0.34, 24], [R.HEAVY, 1, 1.34, -0.42, -34], [R.ASSAULT, 1, 0.80, 0.0, -30], [R.ENGINEER, 1, 0.46, -0.34, -24]]},
	"zombie": {tinte = [Color(0.16, 0.50, 0.08), Color(1.0, 0.1, 0.05)], faro = Vector2(0.5, 0.28), camera = [6.2, 1.31, 1.80], chiave = 0.95, luce = Color(0.55, 1.0, 0.35),
		morti = [[T.MACELLAIO, 0, 0.72, -0.8, -8], [T.VAGANTE, 4, -2.00, -0.7, 20], [T.URLATORE, 0, 1.62, -0.75, -20], [T.CIECO, 0, -1.42, 0.10, 20], [T.VAGANTE, 2, -0.88, -0.35, 8], [T.VAGANTE, 5, -0.58, 0.45, 10], [T.VAGANTE, 1, 1.10, 0.35, -12], [T.OSPITE, 0, 0.02, 0.45, 4]]},
	"difendi": {tinte = [Color(0.62, 0.42, 0.03), Color(0.05, 0.16, 0.42)], faro = Vector2(0.30, 0.28), camera = [3.6, 0.90, 1.20], chiave = 1.2, luce = Color(1.0, 0.78, 0.25), altra = Color(0.35, 0.65, 1.0), scintille = 1.8,
		soldati = [[R.HEAVY, 0, 0.40, 0.0, 20], [R.ENGINEER, 0, -0.40, -0.1, 14]]},
	"coop": {tinte = [Color(0.04, 0.34, 0.60), Color(0.62, 0.22, 0.02)], taglio = 0.0, faro = Vector2(0.5, 0.3), camera = [3.6, 0.90, 1.20], chiave = 1.25, luce = Color(0.45, 0.85, 1.0), altra = Color(1.0, 0.55, 0.15),
		soldati = [[R.ASSAULT, 0, -0.36, 0.0, -44], [R.HEAVY, 0, 0.36, -0.06, 50]]},
	"incursione": {tinte = [Color(1.0, 0.30, 0.05), Color(1.0, 0.30, 0.05)], faro = Vector2(0.95, 0.4), camera = [3.6, 0.90, 1.16], chiave = 1.2, luce = Color(1.0, 0.55, 0.15), scintille = 2.0,
		soldati = [[R.HEAVY, 0, 0.56, 0.0, 72], [R.ASSAULT, 0, -0.06, 0.10, 68], [R.ENGINEER, 0, -0.66, -0.04, 72], [R.MEDIC, 0, -1.26, 0.08, 66]]},
	"crediti": {tinte = [Color(0.85, 0.30, 0.05), Color(0.05, 0.12, 0.45)], faro = Vector2(0.24, 0.42), camera = [4.2, 0.93, 1.24], chiave = 1.15, luce = Color(1.0, 0.55, 0.20), altra = Color(0.35, 0.55, 1.0), scintille = 1.6,
		soldati = [[R.ASSAULT, 0, -0.70, 0.15, 14], [R.HEAVY, 0, -1.10, -0.35, 22], [R.MEDIC, 0, -0.34, -0.25, 6], [R.ENGINEER, 1, -0.52, -0.95, 0]], morti = [[T.MACELLAIO, 0, -0.94, -1.30, 6]]},
	"estrazione": {tinte = [Color(0.06, 0.55, 0.36), Color(0.06, 0.55, 0.36)], faro = Vector2(0.98, 0.3), camera = [3.8, 1.03, 1.52], chiave = 1.0, luce = Color(0.30, 1.0, 0.66), corre = 0.9,
		soldati = [[R.ASSAULT, 0, 1.26, 0.0, 76], [R.MEDIC, 0, 0.62, -0.22, 74], [R.SCOUT, 0, -0.02, 0.10, 78], [R.HEAVY, 0, -0.72, -0.10, 74]]},
	"bottino": {tinte = [Color(0.34, 0.10, 0.62), Color(0.16, 0.42, 0.06)], faro = Vector2(0.92, 0.3), camera = [3.8, 1.03, 1.52], chiave = 1.05, luce = Color(0.72, 0.42, 1.0), altra = Color(0.55, 1.0, 0.38), corre = 0.7, sacchi = [0, 2],
		soldati = [[R.HEAVY, 0, 1.02, 0.0, 74], [R.ASSAULT, 0, 0.36, -0.22, 76], [R.SCOUT, 0, -0.30, 0.10, 72]]},
}
var pedine: Array[Pedina] = []
var riquadri: Array[ColorRect] = []
var quale := ""
var mouse := Vector2.ZERO             # -1..1
var _cam := Camera3D.new()
var _fumo := ShaderMaterial.new()
var _dati := {}
var _t := 0.0
var _gesto := 3.0
var _corre := false
var _mappa: Mappa


func _init() -> void: own_world_3d = true; handle_input_locally = false; render_target_update_mode = SubViewport.UPDATE_ALWAYS; msaa_3d = Viewport.MSAA_2X


## mappa: serve solo per i materiali della partita (Mappa.make_material).
func prepara(nome: String, mappa: Mappa, lungo: float) -> void:
	quale = nome; _mappa = mappa; _dati = SCENE[nome]; var d := _dati; var e := WorldEnvironment.new(); e.environment = Environment.new(); add_child(e); var luce: Color = d.get("luce", Color(0.6, 0.66, 0.85))
	e.environment.background_mode = Environment.BG_COLOR; e.environment.background_color = Color.BLACK; e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.environment.ambient_light_color = luce.lerp(Color(0.5, 0.55, 0.65), 0.45); e.environment.ambient_light_energy = 0.20 if d.has("morti") else 0.30; e.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var c: Array = d.camera; _cam.fov = rad_to_deg(2.0 * atan(c[2] * 0.5 / c[0])); add_child(_cam); _cam.current = true
	_fumo.shader = preload("res://interfaccia/schermate/fumo.gdshader"); var q := MeshInstance3D.new(); var m := QuadMesh.new(); var dietro: float = (c[0] + 2.6) / c[0] * c[2] * 1.12; m.size = Vector2(dietro * lungo, dietro); q.mesh = m; q.material_override = _fumo; q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; q.position = Vector3(0, c[1], -2.6); add_child(q)
	veste(_fumo, d, lungo); _corre = d.has("corre")
	if d.has("soldati"): _soldati(d.soldati)
	if d.has("morti"): _morti(d.morti)
	var due: bool = d.get("taglio", 0.0) > 0.5
	_direzionale(Vector3(-34, -24, 0), Color(1.0, 0.93, 0.84), d.chiave, 3, true)
	for lato in (2 if due else 1):
		var col: Color = [Color(0.35, 0.58, 1.0), Color(1.0, 0.22, 0.12)][lato] if due else luce; var chi := 1 << lato if due else 3
		_direzionale(Vector3(-18, 150, 0), col, 5.0, chi); _direzionale(Vector3(-14, 214, 0), d.get("altra", col.lerp(Color.WHITE, 0.25)), 4.4, chi)
	for p in pedine: p._vita = 1.0
	_muovi(0.016)


static func veste(m: ShaderMaterial, d: Dictionary, lungo: float) -> void:
	for k in ["a", "b"]: var c: Color = d.tinte[0 if k == "a" else 1]; m.set_shader_parameter("tinta_" + k, Vector3(c.r, c.g, c.b))
	var f: Vector2 = d.get("faro", Vector2(0.5, 0.25)); m.set_shader_parameter("faro", f); m.set_shader_parameter("faro_b", Vector2(1.0 - f.x, f.y)); m.set_shader_parameter("taglio", d.get("taglio", 0.0)); m.set_shader_parameter("lungo", lungo)
	m.set_shader_parameter("scintille", d.get("scintille", 1.0)); m.set_shader_parameter("corre", d.get("corre", 0.0))


## La mappa tiene un elenco dei materiali che ha fatto: chi se ne va toglie i suoi.
func _exit_tree() -> void: if is_instance_valid(_mappa): for p in pedine: _mappa.mats.erase(p.fig.material_override)


func _direzionale(giro: Vector3, col: Color, f: float, chi: int, ombra := false) -> void:
	var l := DirectionalLight3D.new(); l.rotation_degrees = giro; l.light_color = col; l.light_energy = f; l.light_cull_mask = chi; l.shadow_enabled = ombra; l.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL; l.directional_shadow_max_distance = _dati.camera[0] + 2.0; l.shadow_bias = 0.03; l.shadow_blur = 1.4; add_child(l)


func _metti(p: Pedina, strato: int, x: float, z: float, gradi: float) -> void:
	p.position = Vector3(x, 0, z); p._yaw = deg_to_rad(gradi); p._yaw_meta = p._yaw; p._orienta(); p.ring.visible = false; p._base.visible = false; p.visible = true; pedine.append(p)
	for n in p.find_children("*", "GeometryInstance3D", true, false): n.layers = strato


func _soldati(chi: Array) -> void:
	var mat := {}
	for x: Array in chi:
		if not mat.has(x[1]): mat[x[1]] = _mappa.make_material([Mappa.BLUE, Mappa.RED][x[1]], 0.13, x[1] == 1); mat[x[1]].set_shader_parameter("fog_on", 0.0)
		var p := Pedina.new(); add_child(p); p.setup(Unit.new(pedine.size() + 3, x[1], x[0], Vector2i.ZERO), mat[x[1]], [Mappa.BLUE, Mappa.RED][x[1]]); if pedine.size() in _dati.get("sacchi", []): SaccoAddosso.metti(p, true)
		_metti(p, 1 << x[1], x[2], x[3], x[4])


func _morti(chi: Array) -> void:
	var mat := {}
	for x: Array in chi:
		var z := UnitaZombie.new(pedine.size() + 11, x[0], Vector2i.ZERO); z.persona = x[1]; if x[0] == T.OSPITE: z.aperto = true
		if not mat.has(x[0]): mat[x[0]] = PedinaZombie.materiale(_mappa, PedinaMorto.sguardo(x[0])); mat[x[0]].set_shader_parameter("fog_on", 0.0)
		var p: PedinaMorto = PedinaInfetta.new() if x[0] in PedinaInfetta.SUE else PedinaMorto.new(); add_child(p); p.setup(z, mat[x[0]], PedinaMorto.VIOLA); _metti(p, 1, x[2], x[3], x[4])


func _muovi(dt: float) -> void:
	for p in pedine:
		if _corre: p._corre = true; p._attesa = 9.0; p._corsa = 1.0; p._fase += dt * (1.72 + 0.05 * (p.unit_id % 3)); p.set_process(false); p._passo(dt); p.position.y = 0.0
		else: p.respira(dt)


func _process(dt: float) -> void:
	_t += dt; _fumo.set_shader_parameter("ora", _t); for r in riquadri: (r.material as ShaderMaterial).set_shader_parameter("ora", _t + r.get_index() * 7.0)
	if pedine.is_empty(): return
	_muovi(dt); var c: Array = _dati.camera; var x := mouse.x * 0.20 + sin(_t * 0.35) * 0.035; _cam.position = Vector3(x, c[1] - mouse.y * 0.05 + sin(_t * 0.27) * 0.012, c[0]); _cam.look_at(Vector3(x * 0.25, c[1], 0))
	_gesto -= dt
	if _gesto <= 0.0 and not _corre: _gesto = randf_range(3.5, 6.5); fai_qualcosa()


## Un gesto a caso, uno alla volta.
func fai_qualcosa() -> void:
	var p: Pedina = pedine.pick_random(); if p.is_processing(): return
	if p is PedinaInfetta and p.spina != null: p.frusta(Vector3(randf_range(-0.6, 0.6), 1.0, 2.0))
	elif p is PedinaMorto: (p.urla if randf() < 0.4 else p.morde).call()
	elif quale == "coop" or randf() < 0.5: p.ricarica()
	else: p.comanda()


# --- GIOCA: un riquadro per modalita

const GENTE := {"deathmatch": ["blu", "rosso"], "zombie": ["orda"], "difendi": ["difesa"], "coop": ["coppia"], "incursione": ["fila"], "estrazione": ["fuga"], "bottino": ["sacchi"]}
## alto: quanto e alta la gente rispetto al riquadro; centro: dove sta, da 0 a 1; testa: aria sopra.
const POSTO := {"deathmatch": [1.42, 0.24, 0.10], "zombie": [1.24, 0.51, 0.05], "difendi": [0.80, 0.50, 0.08], "coop": [1.45, 0.62, 0.06], "incursione": [1.26, 0.52, 0.12], "estrazione": [1.26, 0.50, 0.12], "bottino": [1.20, 0.52, 0.10]}


func riquadro(nome: String, r: Rect2, k: float) -> void:
	disable_3d = true; var c := ColorRect.new(); c.position = r.position * k; c.size = r.size * k; var m := ShaderMaterial.new(); m.shader = preload("res://interfaccia/schermate/riquadro.gdshader"); c.material = m; add_child(c); riquadri.append(c)
	var lungo := r.size.x / r.size.y; veste(m, SCENE[nome], lungo); var p: Array = POSTO[nome]
	for i in GENTE[nome].size():
		var t: Texture2D = load("res://interfaccia/schermate/immagini/gente_%s.webp" % GENTE[nome][i]); var larga: float = p[0] * t.get_width() / t.get_height() / lungo; var cx: float = p[1] if i == 0 else 1.0 - p[1]
		m.set_shader_parameter(["gente", "gente_b"][i], t); m.set_shader_parameter(["dove", "dove_b"][i], Vector4(cx - larga * 0.5, p[2], larga, p[0]))


## Un foglio disegnato al posto della scena, o sopra di lei. Si ridisegna solo quando cambia (rifai).
func foglio(c: Control, solo: bool) -> void: add_child(c); if solo: disable_3d = true; render_target_update_mode = SubViewport.UPDATE_ONCE
func rifai() -> void: render_target_update_mode = SubViewport.UPDATE_ONCE


func accendi(i: int, quanto: float) -> void: var m: ShaderMaterial = riquadri[i].material; m.set_shader_parameter("acceso", quanto); m.set_shader_parameter("sposta", -mouse * Vector2(0.012, 0.008))
