class_name Effetti
extends Node3D
## Tutto cio che esplode, fuma, brilla o vola. Solo immagini: non sa niente di regole ne di suoni.
## Chi lo usa decide cosa si puo vedere; qui si riceve solo un punto sulla mappa. Texture: strumenti/effetti_texture.py

signal pressione(pos: Vector3, chiusura: float)
const Fronte := preload("res://effetti/pressione.gd")
var _fronti: Array[MeshInstance3D] = []

const FUMO := preload("res://effetti/texture/fumo.png")
const LAMPO := preload("res://effetti/texture/lampo.png")
const ALONE := preload("res://effetti/texture/alone.png")
const BRUCIATURA := preload("res://effetti/texture/bruciatura.png")
const SHADER_FUMO := preload("res://effetti/fumo.gdshader")
const NUVOLE := 7             # per casella di fumo
const SEGNI_MASSIMI := 10     # bruciature che restano a terra
const VOLO := 0.55            # secondi in aria di granata e fumogeno
const ALTEZZA_DRONE := 2.3

var fumo := {}                # casella -> MultiMeshInstance3D
var droni: Array[Node3D] = []
var _segni: Array[Node3D] = []
var _mat := {}
var _mat_fumo: ShaderMaterial
var danni: Danni                # se la mappa li ha: i colpi lasciano il segno
var _canna := {}              # ultimo sparo visto: {bocca, dir, grosso, ora}


# La mappa viene costruita prima di Effetti. Il dettaglio vive sulla mappa,
# fuori dai figli temporanei che pulisci() elimina a ogni nuova partita.
var _vivo: Node3D

func _ready() -> void:
	for m in get_parent().get_children():
		if m is Mappa and m.nome in ["Magazzino", "Uffici", "Banca", "Casa", "Strada"] and m.fog_tex != null:
			var v := preload("res://effetti/ambiente_vivo.gd").new()
			m.add_child(v)
			v.prepara(m, func() -> bool: return Ambiente.attiva)
			if not m is MappaCampagna: pressione.connect(v.onda)
			_vivo = v
			break


## Nuova partita: via tutto.
func pulisci() -> void:
	if is_instance_valid(_vivo): _vivo.call("ripristina")
	for n in get_children(): n.queue_free()
	_fronti.clear(); fumo.clear(); droni.clear(); _segni.clear(); _canna = {}
	if danni != null: danni.pulisci()


# --- mattoni

## Materiale per quadretti rivolti alla camera. luce: si somma a cio che c'e dietro.
func _quadro(t: Texture2D, luce: bool, forza := 1.0) -> StandardMaterial3D:
	var k := [t, luce, forza]
	if _mat.has(k): return _mat[k]
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.albedo_texture = t; m.albedo_color = Color(forza, forza, forza)
	m.vertex_color_use_as_albedo = true; m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; m.billboard_keep_scale = true; m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if luce: m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_mat[k] = m; return m


func _solido(c: Color, metallo := 0.0) -> StandardMaterial3D:
	var k := [c, metallo]
	if not _mat.has(k): var m := StandardMaterial3D.new(); m.albedo_color = c; m.metallic = metallo; m.roughness = 0.45; _mat[k] = m
	return _mat[k]


static func _rampa(punti: Array) -> Gradient:
	var g := Gradient.new(); var o := PackedFloat32Array(); var c := PackedColorArray()
	for p in punti: o.append(p[0]); c.append(p[1])
	g.offsets = o; g.colors = c; return g


static func _curva(da: float, a: float) -> Curve:
	var c := Curve.new(); c.add_point(Vector2(0, da)); c.add_point(Vector2(1, a)); return c


## Una nuvola di particelle usa e getta. v: velocita minima e massima, m: misura minima e massima.
func _getto(pos: Vector3, mesh: Mesh, mat: Material, quante: int, vita: float, dir: Vector3, apertura: float, v: Vector2, m: Vector2, peso: float, rampa: Gradient, crescita := Vector2.ONE, raggio := 0.0, freno := 0.0) -> CPUParticles3D:
	var p := CPUParticles3D.new(); p.emitting = false; p.one_shot = true; p.explosiveness = 0.96; p.amount = quante; p.lifetime = vita; p.lifetime_randomness = 0.35; p.mesh = mesh; p.material_override = mat; p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.direction = dir; p.spread = apertura; p.initial_velocity_min = v.x; p.initial_velocity_max = v.y; p.scale_amount_min = m.x; p.scale_amount_max = m.y; p.gravity = Vector3(0, -peso, 0); p.damping_min = freno; p.damping_max = freno; p.angle_min = -180; p.angle_max = 180
	p.color_ramp = rampa; p.scale_amount_curve = _curva(crescita.x, crescita.y)
	if raggio > 0: p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE; p.emission_sphere_radius = raggio
	p.position = pos; add_child(p); p.emitting = true; _via(p, vita * 1.1 + 0.1); return p


static func _q(s := 1.0) -> QuadMesh: var q := QuadMesh.new(); q.size = Vector2(s, s); return q
static func _cubo(v: Vector3) -> BoxMesh: var b := BoxMesh.new(); b.size = v; return b
static func _tubo(v: Vector3) -> CylinderMesh: var c := CylinderMesh.new(); c.top_radius = v.x / 2; c.bottom_radius = v.x / 2; c.height = v.y; c.radial_segments = 8; c.rings = 1; return c


func _via(n: Node, dopo: float) -> void: var tw := n.create_tween(); tw.tween_interval(dopo); tw.tween_callback(n.queue_free)


func _luce(pos: Vector3, c: Color, forza: float, raggio: float, vita: float) -> void:
	var l := OmniLight3D.new(); l.light_color = c; l.light_energy = forza; l.omni_range = raggio; l.position = pos; add_child(l)
	var tw := l.create_tween(); tw.tween_property(l, "light_energy", 0.0, vita).set_ease(Tween.EASE_IN); tw.tween_callback(l.queue_free)


## Un solo quadretto che si allarga e sparisce.
func _guizzo(pos: Vector3, t: Texture2D, c: Color, forza: float, da: float, a: float, vita: float) -> void:
	_getto(pos, _q(), _quadro(t, true, forza), 1, vita, Vector3.UP, 0, Vector2.ZERO, Vector2(a, a), 0, _rampa([[0.0, c], [1.0, Color(c, 0)]]), Vector2(da / a, 1))


## Anello piatto che si allarga a terra.
func onda(pos: Vector3, c: Color, raggio: float, vita: float) -> void:
	var t := TorusMesh.new(); t.inner_radius = 0.93; t.outer_radius = 1.0; t.rings = 40; t.ring_segments = 3
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.albedo_color = c
	var n := MeshInstance3D.new(); n.mesh = t; n.material_override = m; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.position = pos + Vector3(0, 0.06, 0); n.scale = Vector3(0.2, 0.2, 0.2); add_child(n)
	var tw := n.create_tween().set_parallel(); tw.tween_property(n, "scale", Vector3(raggio, 0.3, raggio), vita).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUART); tw.tween_property(m, "albedo_color:a", 0.0, vita); tw.chain().tween_callback(n.queue_free)


func polvere(pos: Vector3, forza := 1.0) -> void:
	_getto(pos + Vector3(0, 0.08, 0), _q(), _quadro(FUMO, false), int(8 * forza), 0.9, Vector3.UP, 80, Vector2(0.4, 1.3) * forza, Vector2(0.35, 0.7) * forza, -0.15, _rampa([[0.0, Color(0.42, 0.42, 0.44, 0.5)], [1.0, Color(0.34, 0.35, 0.4, 0)]]), Vector2(0.45, 1), 0.18 * forza, 1.6)


# --- armi

## Vampa alla bocca e un filo di fumo. grosso: 1 fucile, di piu per le armi pesanti, molto meno per quelle silenziate.
## da: da dove esce il bossolo; ZERO = non si sa, poco dietro la bocca; INF = quest'arma non lo butta fuori da sola (bossoli()).
func sparo(bocca: Vector3, dir: Vector3, grosso := 1.0, da := Vector3.ZERO, cartuccia := false) -> void:
	_canna = {bocca = bocca, dir = dir, grosso = grosso, ora = Time.get_ticks_msec()}
	_guizzo(bocca, LAMPO, Color(1, 0.74, 0.36), 2.8, 0.6 * grosso, 1.15 * grosso, 0.07); _guizzo(bocca + dir * 0.22 * grosso, LAMPO, Color(1, 0.6, 0.25), 2.2, 0.35 * grosso, 0.7 * grosso, 0.06)
	_luce(bocca, Color(1, 0.72, 0.38), 5.0 * grosso, 3.2 + grosso, 0.08)
	_getto(bocca, _q(), _quadro(FUMO, false), 3, 0.7, dir, 14, Vector2(0.5, 1.4), Vector2(0.25, 0.45) * maxf(0.6, grosso), -0.4, _rampa([[0.0, Color(0.6, 0.62, 0.66, 0.35)], [1.0, Color(0.5, 0.52, 0.58, 0)]]), Vector2(0.4, 1), 0.0, 1.5)
	if da.is_finite(): bossoli(da if da != Vector3.ZERO else bocca - dir * 0.42 + dir.cross(Vector3.UP).normalized() * 0.06, dir, 1, grosso, cartuccia)


const OTTONE := Color(0.86, 0.62, 0.22)
const PLASTICA := Color(0.62, 0.07, 0.05)

## Bossoli d'ottone, o cartucce rosse dei fucili a pompa. piano: cadono dal tamburo o dalle canne aperte, nessuna molla li lancia.
func bossoli(da: Vector3, dir: Vector3, quanti := 1, grosso := 1.0, cartuccia := false, piano := false) -> void:
	var lato := dir.cross(Vector3.UP).normalized(); var tinta := PLASTICA if cartuccia else OTTONE; var mis := Vector3(0.032, 0.088, 0.032) if cartuccia else Vector3(0.022, 0.058, 0.022) * (0.8 + 0.3 * clampf(grosso, 0.5, 2.0))
	for i in quanti:
		var via := lato * randf_range(0.9, 1.5) + Vector3(0, randf_range(1.3, 1.9), 0) - dir * randf_range(0.0, 0.4) if not piano else lato * randf_range(-0.35, 0.35) - dir * randf_range(0.1, 0.5) + Vector3(0, randf_range(-0.2, 0.3), 0)
		if danni != null:   # dove c'e la fisica il bossolo cade, rotola e resta
			danni.rottami.lancia("bossolo", mis, tinta, Transform3D(Basis(lato, dir, lato.cross(dir)).orthonormalized(), da + (Vector3(randf_range(-0.03, 0.03), randf_range(-0.03, 0.03), randf_range(-0.03, 0.03)) if quanti > 1 else Vector3.ZERO)), via, Vector3(randf_range(-20, 20), randf_range(-9, 9), randf_range(-20, 20))); continue
		var b := _getto(da, _tubo(mis), _solido(tinta, 0.0 if cartuccia else 0.8), 1, 0.55, via.normalized(), 12, Vector2(0.9, 1.1) * via.length(), Vector2.ONE, 8.0, null); b.lifetime_randomness = 0.0; b.particle_flag_align_y = true


## Il proiettile arriva. cosa: "carne", "scudo" o "terra".
func impatto(pos: Vector3, dir: Vector3, cosa: String) -> void:
	if danni != null:
		# chi spara dal buio non si svela: senza vampa la linea parte da poco prima del bersaglio, come il tracciante
		var vista: bool = not _canna.is_empty() and _canna.dir.is_equal_approx(dir) and Time.get_ticks_msec() - _canna.ora < 1000
		var r := danni.colpo(_canna.bocca if vista else pos - dir * 2.0 + Vector3(0, 0.9 if cosa == "terra" else 0.0, 0), pos, dir, cosa != "terra", _canna.grosso if vista else 1.0)
		if not r.is_empty():
			if r.has("da"): _scia(r.da, r.pos)
			_scheggia(r)
			if cosa == "terra": return
	var c := Color(1, 0.7, 0.35) if cosa != "scudo" else Color(0.4, 0.75, 1)
	_getto(pos, _cubo(Vector3(0.02, 0.02, 0.09)), Pedina.glow(c, 2.6), 9 if cosa != "carne" else 5, 0.32, (-dir + Vector3.UP * 0.9).normalized(), 48, Vector2(1.8, 4.2), Vector2(0.5, 1.0), 9.0, null, Vector2(1, 0.1))
	_guizzo(pos, LAMPO if cosa != "scudo" else ALONE, c, 2.4, 0.15, 0.5 if cosa != "scudo" else 1.1, 0.1)
	if cosa == "carne":   # nebbia fine: esce dalla parte opposta allo sparo, se chi spara si vede
		var visto: bool = not _canna.is_empty() and _canna.dir.is_equal_approx(dir) and Time.get_ticks_msec() - _canna.ora < 3000
		if Sangue.attivo: _getto(pos, _q(), _quadro(FUMO, false), 9, 0.34, dir + Vector3.UP * 0.15 if visto else Vector3.UP, 24 if visto else 80, Vector2(0.6, 2.6), Vector2(0.10, 0.26), 1.5, _rampa([[0.0, Color(0.34, 0.025, 0.02, 0.7)], [1.0, Color(0.20, 0.02, 0.02, 0)]]), Vector2(0.4, 1), 0.04, 2.5)
	elif cosa == "terra":
		polvere(pos, 0.7); _getto(pos, _cubo(Vector3.ONE * 0.035), _solido(Color(0.3, 0.3, 0.32)), 6, 0.5, Vector3.UP, 40, Vector2(1.2, 2.6), Vector2(0.5, 1.2), 8.0, null)


## Il colpo che prosegue oltre il bersaglio.
func _scia(da: Vector3, a: Vector3) -> void:
	var n := MeshInstance3D.new(); n.mesh = _cubo(Vector3(0.025, 0.025, 0.6)); n.material_override = Pedina.glow(Color(1, 0.7, 0.3), 3.0); n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(n); n.look_at_from_position(da, a)
	var tw := n.create_tween(); tw.tween_property(n, "position", a, 0.05); tw.tween_callback(n.queue_free)


## Scintille e polvere sulla superficie colpita, dalla parte giusta.
func _scheggia(r: Dictionary) -> void:
	var n: Vector3 = r.normale; var p: Vector3 = r.pos + n * 0.03; var legno: bool = r.cosa == "legno"; var c := Color(0.50, 0.38, 0.26, 0.55) if legno or r.cosa == "sacco" else Color(0.55, 0.54, 0.52, 0.55)
	if not legno: _getto(p, _cubo(Vector3(0.02, 0.02, 0.08)), Pedina.glow(Color(1, 0.7, 0.35), 2.6), 8 if r.cosa == "metallo" else 4, 0.3, (n + Vector3.UP * 0.5).normalized(), 50, Vector2(1.6, 3.8), Vector2(0.5, 1.0), 9.0, null, Vector2(1, 0.1)); _guizzo(p, LAMPO, Color(1, 0.7, 0.35), 2.0, 0.12, 0.4, 0.08)
	if r.cosa != "metallo": _getto(p, _q(), _quadro(FUMO, false), 6, 0.8, (n + Vector3.UP * 0.3).normalized(), 35, Vector2(0.4, 1.3), Vector2(0.22, 0.45), -0.1, _rampa([[0.0, c], [1.0, Color(c, 0)]]), Vector2(0.4, 1), 0.04, 1.8)


# --- lanci

## Fa volare granata o fumogeno e aspetta che arrivi. Chi non si vede lancia dal buio: il punto di partenza non va svelato.
## Chi mette in scena puo far muovere il braccio prima che l'oggetto parta: riceve il punto di partenza.
var prima_del_lancio := Callable()

func lancio(da: Vector3, a: Vector3, colore: Color) -> void:
	if prima_del_lancio.is_valid(): await prima_del_lancio.call(da)
	var g := Node3D.new(); var c := CapsuleMesh.new(); c.radius = 0.07; c.height = 0.2; c.radial_segments = 10; c.rings = 3
	var corpo := MeshInstance3D.new(); corpo.mesh = c; corpo.material_override = _solido(colore, 0.3); g.add_child(corpo); var s := MeshInstance3D.new(); s.mesh = _cubo(Vector3(0.05, 0.05, 0.05)); s.position.y = 0.11; s.material_override = _solido(Color(0.7, 0.7, 0.7), 0.8); g.add_child(s)
	g.position = da; add_child(g); var alto := 1.0 + da.distance_to(a) * 0.22
	var tw := g.create_tween(); tw.tween_method(func(t: float) -> void: g.position = da.lerp(a, t) + Vector3(0, 4 * alto * t * (1 - t), 0); g.rotation = Vector3(t * 13, t * 5, 0), 0.0, 1.0, VOLO)
	await tw.finished; g.queue_free()


func _fronte(pos: Vector3) -> void:
	for i in range(_fronti.size()-1,-1,-1):
		if not is_instance_valid(_fronti[i]): _fronti.remove_at(i)
	if _fronti.size()>=4:
		var vecchio: MeshInstance3D=_fronti.pop_front()
		vecchio.hide()
		vecchio.queue_free()
	var muri: Array[AABB]=[]
	if danni!=null: muri=danni._muri
	var fronte:=Fronte.new()
	fronte.avvia(pos,muri,FUMO)
	add_child(fronte)
	_fronti.append(fronte)
	pressione.emit(pos,fronte.chiusura)

func esplosione(pos: Vector3) -> void:
	var p := pos + Vector3(0, 0.35, 0)
	_luce(p + Vector3(0, 0.6, 0), Color(1, 0.52, 0.21), 9, 6, 0.24); _guizzo(p, ALONE, Color(1, 0.6, 0.25), 1.6, 1.2, 3.6, 0.12); _guizzo(p, LAMPO, Color(1, 0.84, 0.57), 2.75, 0.75, 3.7, 0.085)
	_getto(p, _q(), _quadro(FUMO, false, 2.2), 20, 0.54, Vector3.UP, 73, Vector2(1.5, 4.2), Vector2(0.7, 1.4), 0, _rampa([[0.0, Color(1, 0.78, 0.35, 1)], [0.3, Color(1, 0.36, 0.07, 1)], [0.65, Color(0.3, 0.06, 0.02, 0.8)], [1.0, Color(0.05, 0.03, 0.03, 0)]]), Vector2(0.5, 1), 0.2, 6.0)
	_getto(p, _q(), _quadro(FUMO, false), 26, 2.75, Vector3.UP, 49, Vector2(0.8, 2.8), Vector2(1.2, 2.3), -0.5, _rampa([[0.0, Color(0.12, 0.1, 0.1, 0)], [0.15, Color(0.07, 0.065, 0.065, 0.95)], [0.5, Color(0.15, 0.15, 0.165, 0.7)], [1.0, Color(0.28, 0.29, 0.33, 0)]]), Vector2(0.4, 1), 0.35, 1.8)
	_getto(p, _cubo(Vector3.ONE * 0.07), _solido(Color(0.2, 0.2, 0.21)), 18, 0.95, Vector3.UP, 62, Vector2(2.5, 6.0), Vector2(0.4, 1.3), 10.0, null)
	_getto(p, _cubo(Vector3(0.025, 0.025, 0.13)), Pedina.glow(Color(1, 0.6, 0.22), 3.0), 20, 0.6, Vector3.UP, 75, Vector2(3.0, 7.5), Vector2(0.5, 1.0), 9.0, null, Vector2(1, 0.1))
	_fronte(pos)
	polvere(pos, 1.25)
	_segno(pos)
	if danni != null: danni.scoppio(pos)


## Bruciatura sul pavimento: resta fino a fine partita, le piu vecchie lasciano il posto.
func _segno(pos: Vector3) -> void:
	var m := StandardMaterial3D.new(); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.albedo_texture = BRUCIATURA; m.roughness = 1.0
	var s := MeshInstance3D.new(); var q := PlaneMesh.new(); q.size = Vector2(3.2, 3.2); s.mesh = q; s.material_override = m; s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; s.position = Vector3(pos.x, pos.y + 0.035 + 0.0015 * (_segni.size() % 5), pos.z); s.rotation.y = randf() * TAU; add_child(s); _segni.append(s)
	if _segni.size() > SEGNI_MASSIMI: _segni.pop_front().queue_free()


# --- fumo

## Porta il fumo sulla mappa a queste caselle: quelle nuove si gonfiano, quelle finite si diradano.
func mostra_fumo(celle: Array, subito := false) -> void:
	for c: Vector2i in fumo.keys():
		if c in celle: continue
		var n: MultiMeshInstance3D = fumo[c]; fumo.erase(c)
		if subito: n.queue_free(); continue
		var tw := n.create_tween(); tw.tween_method(_quanto.bind(n), 1.0, 0.0, 1.2); tw.tween_callback(n.queue_free)
	for c: Vector2i in celle:
		if fumo.has(c): continue
		var n := _casella_fumo(c); fumo[c] = n; add_child(n); _quanto(1.0 if subito else 0.0, n)
		if not subito: var tw := n.create_tween(); tw.tween_method(_quanto.bind(n), 0.0, 1.0, 0.9 + randf() * 0.5).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)


func _quanto(v: float, n: MultiMeshInstance3D) -> void: n.set_instance_shader_parameter("quanto", v)


func _casella_fumo(c: Vector2i) -> MultiMeshInstance3D:
	if _mat_fumo == null: _mat_fumo = ShaderMaterial.new(); _mat_fumo.shader = SHADER_FUMO; _mat_fumo.set_shader_parameter("nuvola", FUMO)
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = _q(); mm.instance_count = NUVOLE; var r := RandomNumberGenerator.new(); r.seed = c.x * 97 + c.y * 31
	for i in NUVOLE:
		var h := float(i) / (NUVOLE - 1); mm.set_instance_transform(i, Transform3D(Basis(), Vector3(r.randf_range(-0.4, 0.4), 0.25 + h * 0.85, r.randf_range(-0.4, 0.4)))); mm.set_instance_custom_data(i, Color(r.randf(), 1.75 - h * 0.5, h, 0))
	mm.custom_aabb = AABB(Vector3(-1.2, -0.5, -1.2), Vector3(2.4, 2.8, 2.4))
	var n := MultiMeshInstance3D.new(); n.multimesh = mm; n.material_override = _mat_fumo; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.position = Mappa.at(c); return n


# --- drone

## Il drone arriva sopra l'area e ci resta finche non si chiama droni_via(). lato: quante caselle vede.
func drone(pos: Vector3, lato: float) -> void:
	var d := Node3D.new(); var nero := Pedina.glow(Color(0.2, 0.215, 0.235), 1.0); var chiaro := Pedina.glow(Color(0.42, 0.45, 0.49), 1.0)
	var eliche := StandardMaterial3D.new(); eliche.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; eliche.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; eliche.albedo_color = Color(0.5, 0.56, 0.64, 0.16)
	var pezzi := [[Vector3(0.3, 0.09, 0.42), Vector3.ZERO], [Vector3(0.16, 0.06, 0.2), Vector3(0, 0.07, -0.02)]]
	for k in 4: var a := PI / 4 + k * PI / 2; pezzi.append([Vector3(0.05, 0.04, 0.05), Vector3(cos(a) * 0.42, 0.06, sin(a) * 0.42)])
	for z in pezzi: var m := MeshInstance3D.new(); m.mesh = _cubo(z[0]); m.position = z[1]; m.material_override = chiaro if m.position.z < 0 and m.position.x == 0 else nero; d.add_child(m)
	for k in 2: var b := MeshInstance3D.new(); b.mesh = _cubo(Vector3(0.86, 0.03, 0.045)); b.rotation.y = PI / 4 + k * PI / 2; b.position.y = 0.03; b.material_override = nero; d.add_child(b)
	for k in 4:
		var a := PI / 4 + k * PI / 2; var disco := CylinderMesh.new(); disco.top_radius = 0.25; disco.bottom_radius = 0.25; disco.height = 0.006; disco.radial_segments = 24
		var e := MeshInstance3D.new(); e.mesh = disco; e.position = Vector3(cos(a) * 0.42, 0.1, sin(a) * 0.42); e.material_override = eliche; e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; d.add_child(e)
	for k in 2: var s := MeshInstance3D.new(); s.mesh = _cubo(Vector3(0.05, 0.03, 0.03)); s.position = Vector3(-0.12 + 0.24 * k, 0.0, 0.22); s.material_override = Pedina.glow(Color(1, 0.15, 0.1) if k == 0 else Color(0.2, 1, 0.4), 2.5); d.add_child(s)
	# fascio verso terra
	var co := CylinderMesh.new(); co.top_radius = 0.05; co.bottom_radius = lato * 0.42; co.height = ALTEZZA_DRONE; co.radial_segments = 28; co.cap_top = false; co.cap_bottom = false
	var cm := StandardMaterial3D.new(); cm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; cm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; cm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; cm.cull_mode = BaseMaterial3D.CULL_DISABLED; cm.albedo_color = Color(0.45, 0.8, 1, 0.06)
	var f := MeshInstance3D.new(); f.mesh = co; f.material_override = cm; f.position.y = -ALTEZZA_DRONE / 2; f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; f.visible = false; d.add_child(f)
	var l := SpotLight3D.new(); l.light_color = Color(0.6, 0.85, 1); l.light_energy = 0.0; l.spot_range = ALTEZZA_DRONE * 2.2; l.spot_angle = rad_to_deg(atan(lato * 0.5 / ALTEZZA_DRONE)); l.rotation.x = -PI / 2; d.add_child(l)
	d.position = pos + Vector3(-4, ALTEZZA_DRONE + 3, 3); d.rotation = Vector3(-0.35, 0.9, 0); add_child(d); droni.append(d)
	var tw := d.create_tween(); tw.tween_property(d, "position", pos + Vector3(0, ALTEZZA_DRONE, 0), 0.7).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC); tw.parallel().tween_property(d, "rotation:x", 0.0, 0.7)
	await tw.finished
	f.visible = true; l.light_energy = 3.0; onda(pos, Color(0.4, 0.8, 1, 0.9), lato * 0.5, 0.6)
	var su := d.create_tween().set_loops(); su.tween_property(d, "position:y", ALTEZZA_DRONE + 0.12, 0.9).set_trans(Tween.TRANS_SINE); su.tween_property(d, "position:y", ALTEZZA_DRONE, 0.9).set_trans(Tween.TRANS_SINE)


func droni_via(subito := false) -> void:
	for d in droni:
		if subito: d.queue_free(); continue
		var tw := d.create_tween().set_parallel(); tw.tween_property(d, "position", d.position + Vector3(5, 5, -4), 0.8).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD); tw.chain().tween_callback(d.queue_free)
	droni.clear()


# --- operatori e casse

## Cura, rianimazione, scudo: scintille che salgono e un anello del colore giusto.
func aura(pos: Vector3, c: Color) -> void:
	onda(pos, Color(c, 0.9), 0.75, 0.55); _luce(pos + Vector3(0, 0.8, 0), c, 2.5, 2.5, 0.5)
	_getto(pos + Vector3(0, 0.3, 0), _q(), _quadro(ALONE, true, 1.3), 18, 0.9, Vector3.UP, 10, Vector2(0.7, 1.6), Vector2(0.08, 0.17), 0, _rampa([[0.0, c], [0.6, c], [1.0, Color(c, 0)]]), Vector2(1, 0.3), 0.4)


func cassa(pos: Vector3) -> void:
	polvere(pos + Vector3(0, 0.5, 0), 0.9); _luce(pos + Vector3(0, 1.0, 0), Color(1, 0.75, 0.3), 4, 3, 0.6)
	_getto(pos + Vector3(0, 0.75, 0), _q(), _quadro(ALONE, true, 1.4), 18, 0.8, Vector3.UP, 35, Vector2(1.0, 2.4), Vector2(0.08, 0.18), 2.0, _rampa([[0.0, Color(1, 0.8, 0.35)], [1.0, Color(1, 0.55, 0.1, 0)]]), Vector2(1, 0.3), 0.3)
