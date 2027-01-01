class_name ComandoScena
extends SubViewport
## Il Comando in 3D: la casa (comando_muri.gd), i mobili, le lampade, chi ci vive e quello che si e riportato a casa. La finestra coi comandi e interfaccia/preparazione_estrazione.gd.
## Tre fucili nell'armadio = tre fucili al muro. I soldati hanno in mano quello che indossano davvero.

const T := ComandoMuri.T
const Z := ComandoMuri.Z
const SU := ComandoMuri.SU
const GIU := ComandoMuri.GIU
const DIETRO := ComandoMuri.FONDO
const LETTO := ComandoMuri.LETTI

## camera: da dove, verso dove, quanti gradi. zona: il suo strato di luce. scatola: il pezzo di mondo che si clicca da fuori.
const VISTE := {
	"base": {da = Vector3(-3.6, 8.2, 33.5), a = Vector3(0, 1.95, 1.4), fov = 25.5},
	"camerata": {da = Vector3(-0.4, 4.05, 6.6), a = Vector3(-0.1, 3.30, -0.8), fov = 40.0, zona = Z.CAMERATA, scatola = AABB(Vector3(-3.3, SU, -1.9), Vector3(6.4, 2.0, 2.9))},
	"armeria": {da = Vector3(-0.75, 1.75, 4.3), a = Vector3(-0.98, 1.10, -1.4), fov = 38.0, zona = Z.ARMERIA, scatola = AABB(Vector3(-3.3, GIU, -1.9), Vector3(4.6, 1.95, 2.9))},
	"magazzino": {da = Vector3(3.9, 1.75, 4.6), a = Vector3(4.0, 1.02, -1.4), fov = 40.0, zona = Z.MAGAZZINO, scatola = AABB(Vector3(1.5, GIU, -1.9), Vector3(5.4, 1.95, 2.9))},
	"ufficio": {da = Vector3(4.75, 3.95, 3.7), a = Vector3(5.0, 3.42, -1.4), fov = 38.0, zona = Z.UFFICIO, scatola = AABB(Vector3(3.3, SU, -1.9), Vector3(3.6, 2.0, 2.9))},
	"cortile": {da = Vector3(4.7, 2.7, 12.8), a = Vector3(4.1, 0.95, 4.4), fov = 31.0, zona = Z.FUORI, scatola = AABB(Vector3(3.2, 0, 3.6), Vector3(3.0, 1.5, 3.4))}}
## Dove sta ognuno quando si guarda la base intera: [stanza, dove, verso]. Entrando in camerata sono tutti accanto alla branda, in cortile davanti al mezzo.
const POSTI := [["camerata", Vector3(-2.15, SU, 0.55), 20.0], ["ufficio", Vector3(5.75, SU, 0.45), 215.0], ["camerata", Vector3(1.38, SU, 0.60), -20.0], ["magazzino", Vector3(5.55, GIU, 0.15), 205.0], ["armeria", Vector3(-2.02, GIU, 0.30), 240.0], ["magazzino", Vector3(2.15, GIU, 0.25), 150.0]]
## Dove si mette chi si sta vestendo, stanza per stanza.
const DAVANTI := {"armeria": [Vector3(0.72, GIU, 0.55), -24.0], "magazzino": [Vector3(6.02, GIU, 0.45), -28.0], "ufficio": [Vector3(3.78, SU, 0.35), 32.0]}
const GRIGLIA := Vector2i(3, 3)      # fucili al muro: colonne e file
const PISTOLE := Vector2i(2, 3)
const COPIE := 4                     # quante cose uguali stanno in un ripiano
const CAMBIO := 0.95                 # secondi da una stanza all'altra

## Il Covo del Bottino e un altro posto con gli stessi comandi: interfaccia/covo/covo_scena.gd cambia queste.
func _viste() -> Dictionary: return VISTE
func _missioni() -> Array: return Estrazione.STORIE
func _scritto(i: int) -> String: return Estrazione.STORIE[i].cosa
func _dove_foglio(i: int) -> Vector3: return Vector3(4.43 + i * 0.42, SU + 1.35, DIETRO + 0.05)

var muri := ComandoMuri.new()
var viaggio := ViaggioComando.new()  # la partenza e il ritorno
var pedine: Array[Pedina] = []       # la squadra: cinque, o sei quando si gioca in tre
var quanti := Battle.IN_SQUADRA      # se cambia, la scena si rifa
var armi: Array[Dictionary] = []     # {nome, scatola, prima}
var roba: Array[Dictionary] = []     # {id, scatola}
var fogli: Array[AABB] = []          # le storie sulla lavagna dell'ufficio
var vista := "base"
var giro := 0.0                      # quanto si e girata la base col mouse
var mouse := Vector2.ZERO
var buio := 0.0                      # 0..1, a meta del passaggio fra due stanze
var _cam := Camera3D.new()
var _mappa: Mappa
var _uber: ShaderMaterial
var _divisa: ShaderMaterial
var _di_guardia: Array[Pedina] = []
var _cose := Node3D.new()            # armi e roba: si rifanno quando cambia l'armadio
var _letti: Array[Node3D] = []       # [intatto, vuoto] per ognuno
var _targhe: Array[MeshInstance3D] = []
var _segni: Array[MeshInstance3D] = []
var _lampade := {}                   # stanza -> luce
var _fuoco: OmniLight3D
var _scelto := 0
var _da := {}
var _k := 1.0                        # quanto del passaggio e fatto
var _t := 0.0
var _ombre := true
var _riapre := 0.0                   # dopo il viaggio si riapre dal nero


func _init() -> void: own_world_3d = true; handle_input_locally = false; msaa_3d = Viewport.MSAA_2X; positional_shadow_atlas_size = 1024; render_target_update_mode = SubViewport.UPDATE_DISABLED


func _ready() -> void:
	var c := ConfigFile.new(); if c.load(Impostazioni.percorso) == OK: _ombre = int(c.get_value("grafica", "ombre", 2)) > 0
	_mappa = Mappa.new(); _uber = _mappa.make_material(Mappa.BLUE); _divisa = _mappa.make_material(Mappa.BLUE, 0.05, false)
	for m: ShaderMaterial in [_uber, _divisa]: m.set_shader_parameter("fog_on", 0.0)
	_uber.set_shader_parameter("grana", load("res://mappe/magazzino_grana.png")); _uber.set_shader_parameter("marcature", load("res://mappe/marcature.png"))
	add_child(muri); muri.costruisci(); add_child(_cose); _aria(); _mobili(); _lavagna(); _gente(); _braciere(); add_child(viaggio); viaggio.prepara(_uber, pedine, _di_guardia[0], _schiera); add_child(_cam); _cam.current = true; _inquadra()


## La mappa serve solo per i materiali e non sta nell'albero: se la porta via chi muore.
func _notification(cosa: int) -> void: if cosa == NOTIFICATION_PREDELETE and is_instance_valid(_mappa): _mappa.free()


# --- mobili e luci

func _metti(nome: String, dove: Vector3, gradi := 0.0, k := 1.0, zona := Z.FUORI) -> MeshInstance3D:
	var n := MeshInstance3D.new(); n.mesh = load("res://mappe/modelli/%s.res" % nome); n.material_override = _uber; n.layers = ComandoMuri.strato(zona)
	if Mappa.FINITURE.has(nome): n.set_instance_shader_parameter("officina", float(Mappa.FINITURE[nome]))
	n.position = dove; n.rotation_degrees.y = gradi; n.scale = Vector3.ONE * k; add_child(n); return n


func _aria() -> void:
	var w := WorldEnvironment.new(); var e := Environment.new(); w.environment = e; e.background_mode = Environment.BG_COLOR; e.background_color = Color(0.007, 0.009, 0.013); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(0.56, 0.60, 0.70); e.ambient_light_energy = 0.40; e.tonemap_mode = Environment.TONE_MAPPER_FILMIC; add_child(w)
	var l := DirectionalLight3D.new(); l.rotation_degrees = Vector3(-34, -52, 0); l.light_color = Color(0.80, 0.84, 0.96); l.light_energy = 1.0; l.shadow_enabled = _ombre; l.set_meta("ombra", true); l.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL; l.directional_shadow_max_distance = 48; l.shadow_blur = 1.4; add_child(l)
	var f := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(130, 70); f.mesh = q; f.position = Vector3(0, 0, -26); f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; var m := ShaderMaterial.new(); m.shader = preload("res://interfaccia/comando/fondale.gdshader"); f.material_override = m; add_child(f)
	for x: Array in [["armeria", Vector3(-1.2, 1.94, -0.10), Color(1, 0.72, 0.44), 3.4, 4.3], ["magazzino", Vector3(4.2, 1.94, 0.05), Color(0.88, 0.95, 1.0), 2.6, 4.6], ["camerata", Vector3(-1.6, 4.08, 0.2), Color(1, 0.64, 0.34), 2.8, 4.6], ["ufficio", Vector3(5.05, 4.44, 0.15), Color(1, 0.72, 0.42), 3.0, 4.3]]: _lampadario(x[0], x[1], x[2], x[3], x[4])
	_luce(Vector3(1.8, 3.80, 0.1), Color(1, 0.64, 0.34), 1.5, 3.4, Z.CAMERATA); _luce(Vector3(-4.4, 1.95, 2.65), Color(1, 0.66, 0.34), 1.5, 2.8, Z.FUORI); _luce(Vector3(1.75, 1.45, 6.95), Color(1, 0.68, 0.36), 1.1, 2.2, Z.FUORI); _fuoco = _luce(Vector3(-1.6, 0.95, 4.7), Color(1, 0.46, 0.14), 3.0, 3.6, Z.FUORI)
	var v := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = Vector3(0.60, 0.84, 0.01); v.mesh = b; v.position = Vector3(-6.05, ComandoMuri.PIANO + 1.12, ComandoMuri.DAVANTI + 0.122); v.material_override = Pedina.glow(Color(1, 0.58, 0.24), 0.85); add_child(v)   # una finestra accesa
	for r: Array in [[Vector3(-6.05, ComandoMuri.PIANO + 1.12, 2.031), Vector3(0.035, 0.84, 0.012)], [Vector3(-6.05, ComandoMuri.PIANO + 1.22, 2.031), Vector3(0.60, 0.035, 0.012)]]: var t := MeshInstance3D.new(); var g := BoxMesh.new(); g.size = r[1]; t.mesh = g; t.position = r[0]; t.material_override = Pedina.glow(Color(0.16, 0.10, 0.06), 0.4); add_child(t)


func _luce(dove: Vector3, c: Color, forza: float, raggio: float, zona: int) -> OmniLight3D:
	var l := OmniLight3D.new(); l.position = dove; l.light_color = c; l.light_energy = forza; l.omni_range = raggio; l.omni_attenuation = 1.2; l.light_specular = 0.3; l.light_cull_mask = ComandoMuri.strato(zona); l.shadow_bias = 0.04; l.set_meta("ombra", false); add_child(l); return l


func _lampadario(stanza: String, dove: Vector3, c: Color, forza: float, raggio: float) -> void:
	for q: Array in [[Vector3(0, 0.16, 0), 0.008, 0.008, 0.30, Pedina.glow(Color(0.03, 0.03, 0.03), 1.0)], [Vector3.ZERO, 0.04, 0.17, 0.11, Pedina.glow(Color(0.045, 0.075, 0.05), 1.0)], [Vector3(0, -0.06, 0), 0.045, 0.045, 0.05, Pedina.glow(Color(1, 0.82, 0.55), 1.6)]]:
		var n := MeshInstance3D.new(); var m := CylinderMesh.new(); m.top_radius = q[1]; m.bottom_radius = q[2]; m.height = q[3]; m.radial_segments = 20; m.rings = 0; n.mesh = m; n.material_override = q[4]; n.position = dove + q[0]; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(n)
	_lampade[stanza] = _luce(dove - Vector3(0, 0.16, 0), c, forza, raggio, _viste()[stanza].zona)


func _mobili() -> void:
	_metti("p_officina_m", Vector3(-2.93, GIU, 0.15), 90, 0.72, Z.ARMERIA); _metti("p_munizioni_m", Vector3(0.98, GIU, -0.95), -20, 0.72, Z.ARMERIA); _metti("p_cassa_armi_m", Vector3(0.02, GIU, -1.30), 8, 0.62, Z.ARMERIA)
	_metti("p_armadietti_m", Vector3(5.72, GIU, DIETRO + 0.30), 0, 1.0, Z.MAGAZZINO); _metti("p_armadietti_m", Vector3(6.55, GIU, DIETRO + 0.30), 0, 0.85, Z.MAGAZZINO); _metti("p_scatoloni_m", Vector3(6.45, GIU, -0.45), -12, 0.75, Z.MAGAZZINO); _metti("p_taniche_m", Vector3(1.95, GIU, 0.95), 20, 0.9, Z.MAGAZZINO)
	for i in quanti:
		var dove := Vector3(LETTO + i * ComandoMuri.passo_letti(), SU, DIETRO + 1.05); _letti.append(_metti("p_branda_m", dove, 0, 0.92, Z.CAMERATA)); _letti.append(_branda_vuota(dove)); var chi: String = Estrazione.NOMI[Estrazione.ASPETTI[i]]
		var t := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = Vector3(0.86, 0.17, 0.03); t.mesh = b; t.position = Vector3(dove.x, SU + 1.36, DIETRO + 0.02); t.layers = ComandoMuri.strato(Z.CAMERATA); add_child(t); _targhe.append(t)
		_scritta(chi.to_upper(), Vector3(dove.x, SU + 1.36, DIETRO + 0.04), 0.0018 if chi.length() < 9 else 0.0015, Color(0.80, 0.74, 0.58))
	_metti("p_tavolo_piano_m", Vector3(4.75, SU, -0.75), 0, 0.92, Z.UFFICIO); _metti("p_libreria_m", Vector3(6.44, SU, DIETRO + 0.30), 0, 1.0, Z.UFFICIO); _metti("p_schedario_m", Vector3(3.74, SU, DIETRO + 0.42), 0, 0.86, Z.UFFICIO)
	_metti("p_cassa_armi_m", Vector3(6.35, 0, 4.15), 20, 0.85); _metti("p_scatoloni_m", Vector3(7.15, 0, 5.0), -15, 0.8); _metti("p_stufa_m", Vector3(-1.6, 0, 4.7), 20, 0.95)
	for q: Array in [[-7.3, 6.9, 0], [-6.25, 6.95, 4], [-0.6, 7.0, -3], [0.35, 6.95, 2], [7.3, 6.9, 0], [8.3, 6.95, -5]]: _metti("d_sacchi_m", Vector3(q[0], 0, q[1]), q[2], 1.05)
	_metti("p_generatore_m", Vector3(8.2, 0, 2.6), -70); _metti("p_barile_m", Vector3(8.9, 0, 3.5), 0, 0.9); _metti("p_munizioni_m", Vector3(-6.4, 0, 3.4), 15, 0.9); _metti("p_tronco_m", Vector3(8.4, 0, 5.4), 70, 0.8)
	for i in 3: var f := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(0.55, 0.75); f.mesh = q; var m := ShaderMaterial.new(); m.shader = load("res://effetti/fiamma.gdshader"); f.material_override = m; f.position = Vector3(-1.72 + 0.08 * (i - 1), 0.36, 4.72 + 0.05 * i); f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(f)
	_scritta("IL COMANDO", Vector3(0, -0.60, 8.93), 0.0052, Color(0.75, 0.62, 0.36))


func _scritta(testo: String, dove: Vector3, fitta: float, c: Color) -> Label3D:
	var l := Label3D.new(); l.text = testo; l.font = Stile.TITOLI; l.font_size = 64; l.pixel_size = fitta; l.outline_size = 0; l.modulate = c; l.position = dove; add_child(l); return l


## La branda di chi l'ultima volta non e tornato: rete nuda, coperta piegata e il suo elmetto.
func _branda_vuota(dove: Vector3) -> Node3D:
	var m := ComandoMuri.new(); m.zona = Z.CAMERATA; const F := Color(0.16, 0.18, 0.15)
	for x: float in [-0.36, 0.36]: m.da_a(Vector3(x - 0.02, 0.30, -0.80), Vector3(x + 0.02, 0.34, 0.80), T.TINTA, F); for z: float in [-0.76, 0.76]: m.da_a(Vector3(x - 0.02, 0, z - 0.02), Vector3(x + 0.02, 0.34, z + 0.02), T.TINTA, F)
	m.da_a(Vector3(-0.34, 0.30, -0.78), Vector3(0.34, 0.325, 0.78), T.TINTA, Color(0.25, 0.27, 0.20))
	for i in 3: m.da_a(Vector3(-0.24, 0.33 + i * 0.05, -0.70), Vector3(0.24, 0.375 + i * 0.05, -0.36), T.TINTA, Color(0.32, 0.32, 0.29).darkened(0.12 * (i % 2)))
	m.chiudi(); m.position = dove; m.visible = false; add_child(m)
	var e := ViaggioComando.elmetto(Z.CAMERATA); e.position = Vector3(0, 0.475, -0.53); m.add_child(e); return m


## Le tre storie sulla lavagna: quella di stavolta ha la puntina accesa.
func _lavagna() -> void:
	var tutte := _missioni()
	for i in tutte.size():
		var p := _dove_foglio(i); var n := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = Vector3(0.48, 0.66, 0.008); n.mesh = b; n.position = p; n.rotation_degrees.z = [-2.0, 1.5, -1.0, 2.0][i]; n.scale = Vector3.ONE * 0.80; n.material_override = _carta(_bianco()); n.layers = ComandoMuri.strato(Z.UFFICIO); add_child(n)
		var f := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(0.42, 0.27); f.mesh = q; f.position = Vector3(0, 0.15, 0.006); var m := StandardMaterial3D.new(); m.albedo_texture = load("res://interfaccia/anteprime/%s.jpg" % Estrazione.dove(tutte[i].id)); m.uv1_scale = Vector3(0.42, 0.42, 1); m.uv1_offset = Vector3([0.46, 0.34, 0.12, 0.40][i], [0.36, 0.24, 0.30, 0.30][i], 0); m.roughness = 0.9; f.material_override = m; f.layers = n.layers; n.add_child(f)
		var l := _scritta(_scritto(i), p + Vector3(0, -0.08, 0.008), 0.00058, Color(0.10, 0.09, 0.08)); l.width = 600; l.autowrap_mode = TextServer.AUTOWRAP_WORD
		for k in 3: var r := MeshInstance3D.new(); var g := BoxMesh.new(); g.size = Vector3(0.36 - 0.10 * int(k == 2), 0.010, 0.002); r.mesh = g; r.position = Vector3(-0.05 * int(k == 2), -0.18 - k * 0.042, 0.005); r.material_override = Pedina.glow(Color(0.16, 0.14, 0.12), 0.6); n.add_child(r)
		var s := MeshInstance3D.new(); var u := SphereMesh.new(); u.radius = 0.024; u.height = 0.048; s.mesh = u; s.position = p + Vector3(0, 0.25, 0.02); add_child(s); _segni.append(s); fogli.append(AABB(p - Vector3(0.20, 0.28, 0), Vector3(0.40, 0.58, 0.02)))


func _bianco() -> Color: return Color(0.62, 0.57, 0.45)      # la carta dei fogli: nel Covo la luce e piu vicina
static func _carta(c := Color(0.62, 0.57, 0.45)) -> StandardMaterial3D: var m := StandardMaterial3D.new(); m.albedo_color = c; m.roughness = 0.95; m.metallic_specular = 0.1; return m


# --- chi ci vive

func _pedina(ruolo: int, quale: String) -> Pedina:
	var p := Pedina.new(); add_child(p); p.setup(Unit.new(3 + pedine.size() + _di_guardia.size(), 0, ruolo, Vector2i.ZERO), _divisa, Mappa.BLUE); p.ring.visible = false; p._base.visible = false; p._vita = 1.0
	if quale != "": p.prendi(quale)
	return p


func _gente() -> void:
	for r: int in Estrazione.ASPETTI.slice(0, quanti): pedine.append(_pedina(r, Estrazione.SERVIZIO))
	for x: Array in [[Unit.Role.HEAVY, Vector3(1.75, 0, 6.85), 12.0], [Unit.Role.ASSAULT, Vector3(-2.45, 0, 4.35), 70.0], [Unit.Role.SNIPER, Vector3(-0.75, 0, 4.25), -60.0]]: var p := _pedina(x[0], ""); _sta(p, x[1], x[2], Z.FUORI); _di_guardia.append(p)
	_schiera()


func _sta(p: Pedina, dove: Vector3, gradi: float, zona: int) -> void:
	p.position = dove; p._yaw = deg_to_rad(gradi); p._yaw_meta = p._yaw; p._orienta(); p.set_meta("zona", zona)
	for n: GeometryInstance3D in p.find_children("*", "GeometryInstance3D", true, false): n.layers = ComandoMuri.strato(zona)


## Ognuno al suo posto per la stanza che si guarda.
func _schiera() -> void:
	for i in pedine.size():
		var letto := Vector3(LETTO + i * ComandoMuri.passo_letti() + (0.50 if quanti < 6 else 0.42), SU, 0.42); var q := [POSTI[i][1], POSTI[i][2], _viste()[POSTI[i][0]].zona]
		if vista == "camerata": q = [letto, 8.0 - 8.0 * i, Z.CAMERATA]
		elif vista == "cortile": q = [ViaggioComando.fila(i), ViaggioComando.verso(i), Z.FUORI]
		elif DAVANTI.has(vista) and i == _scelto: q = [DAVANTI[vista][0], DAVANTI[vista][1], _viste()[vista].zona]
		elif vista != "base": q = [letto, 8.0 - 8.0 * i, Z.CAMERATA]
		_sta(pedine[i], q[0], q[1], q[2])


func scegli(i: int) -> void:
	if i == _scelto: return
	_scelto = i; if _k >= 0.5 and not viaggio.attivo(): _schiera()


# --- quello che c'e in casa

## Rimette a posto armi, roba e soldati com'e l'armadio adesso.
func aggiorna(a: Armadio) -> void:
	for n in _cose.get_children(): _cose.remove_child(n); n.queue_free()
	armi.clear(); roba.clear(); var lunghe := []; var corte := []
	for n: String in Armeria.ARMI: if a.armi.has(n): (lunghe if _lunga(n) else corte).append(n)
	_appendi(lunghe, a, GRIGLIA, Vector2(-2.62, 1.67), Vector2(1.06, 0.38), 0.98); _appendi(corte, a, PISTOLE, Vector2(0.50, 1.67), Vector2(0.49, 0.38), 0.44); _riempi(a)
	for i in pedine.size():
		var p: Dictionary = a.posti[i]; var mano := PreparazioneEstrazione._in_mano(p); var altra: String = p.altra if mano == p.arma else p.arma
		if pedine[i].arma.nome != mano: pedine[i].prendi(mano)
		pedine[i].porta(altra); _sta(pedine[i], pedine[i].position, rad_to_deg(pedine[i]._yaw), pedine[i].get_meta("zona", Z.CAMERATA))
		var perso: bool = i < a.ultimi.size() and not a.ultimi[i]; _letti[i * 2].visible = not perso; _letti[i * 2 + 1].visible = perso; _targhe[i].material_override = _targa(perso)


static var _tinte := {}
static func _targa(perso: bool) -> StandardMaterial3D:
	if not _tinte.has(perso): var m := StandardMaterial3D.new(); m.albedo_color = Color(0.34, 0.06, 0.04) if perso else Color(0.16, 0.18, 0.13); m.roughness = 0.8; _tinte[perso] = m
	return _tinte[perso]


static func _lunga(n: String) -> bool: return Armeria.ARMI[n].classe != Armeria.Classe.PISTOLA


## Quante copie di ogni cosa si vedono in tanti posti: prima una di tutte, poi il resto in ordine.
static func spartisci(quante: Array, posti: int) -> Array:
	var out := quante.map(func(_n: int) -> int: return 0); var liberi := posti; var ancora := true
	while liberi > 0 and ancora:
		ancora = false
		for i in quante.size(): if liberi > 0 and out[i] < quante[i]: out[i] += 1; liberi -= 1; ancora = true
	return out


func _appendi(nomi: Array, a: Armadio, griglia: Vector2i, primo: Vector2, passo: Vector2, lungo: float) -> void:
	var quante := spartisci(nomi.map(func(n: String) -> int: return a.armi[n]), griglia.x * griglia.y); var posto := 0
	for i in nomi.size():
		for k: int in quante[i]:
			var m := MeshInstance3D.new(); m.mesh = ArmaAddosso.senza_guanti(nomi[i]); m.material_override = _uber; m.layers = ComandoMuri.strato(Z.ARMERIA); var g: AABB = m.mesh.get_meta("ingombro"); var grande := minf(1.14, lungo / g.size.z)
			var b := Basis(Vector3.BACK, 0.05) * Basis(Vector3.UP, PI / 2) * Basis.from_scale(Vector3.ONE * grande); var c := Vector3(primo.x + passo.x * (posto % griglia.x), primo.y - passo.y * floorf(posto / float(griglia.x)), DIETRO + 0.12)
			m.transform = Transform3D(b, c - b * g.get_center()); _cose.add_child(m); var mezza := Vector3(g.size.z, maxf(g.size.y, 0.18), 0.02) * grande / 2; armi.append({nome = nomi[i], scatola = AABB(c - mezza, mezza * 2), prima = k == 0}); posto += 1


func _riempi(a: Armadio) -> void:
	var ids := []
	for id: int in Carte.ELENCO: if a.roba.has(id): ids.append(id)
	var campate := ComandoMuri.SCAFFALI.size() * 2; var posti := campate * ComandoMuri.RIPIANI.size()
	for i in mini(ids.size(), posti):
		var ripiano: int = [1, 2, 0][i / campate]; var c := i % campate; var x: float = ComandoMuri.SCAFFALI[c / 2] + ComandoMuri.CAMPATA * (c % 2 + 0.5); var y: float = ComandoMuri.RIPIANI[ripiano]
		for k in mini(a.roba[ids[i]], COPIE):
			var n := OggettiComando.nuovo(ids[i], _uber); var uno: bool = a.roba[ids[i]] == 1; n.position = Vector3(x + (0.0 if uno else -0.19 + 0.38 * (k % 2)), y, DIETRO + (0.44 if k < 2 else 0.20)); n.rotation_degrees.y = [4.0, -7.0, 6.0, -3.0][k]; _cose.add_child(n)
			for g: GeometryInstance3D in [n] + n.find_children("*", "GeometryInstance3D", true, false): g.layers = ComandoMuri.strato(Z.MAGAZZINO)
		roba.append({id = ids[i], scatola = AABB(Vector3(x - 0.38, y - 0.02, DIETRO + 0.5), Vector3(0.76, 0.44, 0.02))})
	_sacchi(a.soldi)


## I sacchi della Banca, a catasta davanti agli scaffali: file da sei, e sopra una in meno ogni volta. Oltre TANTI lo dice la targa.
const TANTI := 30
const CATASTA := Vector3(2.95, GIU, -0.62)
func _sacchi(quanti: int) -> void:
	var n := 0; var piano := 0; var r := RandomNumberGenerator.new(); r.seed = 8
	while n < mini(quanti, TANTI):
		var larga := 6 - piano; for f in 2: for i in larga:
			if n >= mini(quanti, TANTI): break
			var s := SaccoSoldi.nuovo(r.randf_range(0.84, 0.94)); s.position = CATASTA + Vector3((i - (larga - 1) / 2.0) * 0.36, piano * 0.235, 0.17 - f * 0.34); s.rotation = Vector3(0, r.randf_range(-0.5, 0.5), r.randf_range(-0.07, 0.07)); s.layers = ComandoMuri.strato(Z.MAGAZZINO); _cose.add_child(s); n += 1
		piano += 1

func segna_storia(id: String) -> void:
	for i in _segni.size(): var si: bool = _missioni()[i].id == id; _segni[i].material_override = Pedina.glow(Color(1.0, 0.16, 0.06), 1.9) if si else Pedina.glow(Color(0.30, 0.30, 0.30), 0.6); _segni[i].scale = Vector3.ONE * (1.5 if si else 1.0)


# --- la camera

func vai(dove: String, subito := false) -> void:
	if dove == vista and not subito: return
	_da = _posa(vista); vista = dove; _k = 1.0 if subito else 0.0; giro = 0.0 if subito else giro
	if subito: _schiera(); _accendi(); _inquadra()


func ferma() -> bool: return _k >= 1.0


func _posa(v: String) -> Dictionary:
	var d: Dictionary = _viste()[v]; var da: Vector3 = d.da; var a: Vector3 = d.a
	if v == "base": da = a + (da - a).rotated(Vector3.UP, giro)
	# sotto c'e il pannello con la squadra: la stanza sta nella parte libera dello schermo
	else: a -= Vector3.UP * da.distance_to(a) * tan(deg_to_rad(d.fov) / 2) * 0.24
	return {da = da, a = a, fov = d.fov}


## Ombre della lampada solo nella stanza che si guarda: le altre da lontano non le mostrano.
func _accendi() -> void: for s: String in _lampade: _lampade[s].shadow_enabled = s == vista and _ombre; _lampade[s].set_meta("ombra", s == vista)


func _inquadra() -> void:
	var q := _posa(vista)
	if viaggio.attivo(): q = viaggio.camera()
	elif _k < 1.0:
		var k := _k * _k * (3.0 - 2.0 * _k); q = {da = _da.da.lerp(q.da, k), a = _da.a.lerp(q.a, k), fov = lerpf(_da.fov, q.fov, k)}
	var lontano: float = q.da.distance_to(q.a); var lato: Vector3 = (q.a - q.da).cross(Vector3.UP).normalized(); _cam.fov = q.fov
	_cam.look_at_from_position(q.da + (lato * mouse.x * 0.030 - Vector3.UP * mouse.y * 0.014) * lontano, q.a)


## Il rettangolo sullo schermo di un pezzo di mondo, in punti del viewport.
func rettangolo(s: AABB) -> Rect2:
	var r := Rect2()
	for i in 8:
		var p := s.get_endpoint(i)
		if _cam.is_position_behind(p): return Rect2()
		var q := _cam.unproject_position(p); r = Rect2(q, Vector2.ZERO) if i == 0 else r.expand(q)
	return r


func sagoma(i: int) -> AABB: return AABB(pedine[i].position + Vector3(-0.30, 0, -0.1), Vector3(0.60, 1.38, 0.2))


func passa(dt: float) -> void:
	_t += dt
	if viaggio.attivo():
		viaggio.passa(dt); buio = viaggio.buio; _riapre = 1.0; for p in pedine + _di_guardia: p.respira(dt)
		_brace(); _inquadra(); return
	var prima := _k; _k = minf(_k + dt / CAMBIO, 1.0)
	if prima < 0.5 and _k >= 0.5: _schiera(); _accendi()
	if _k >= 1.0 and vista != "base": giro = 0.0
	_riapre = maxf(_riapre - dt / 0.45, 0.0); buio = maxf(0.0 if _k >= 1.0 else pow(sin(_k * PI), 3.0), _riapre)
	for p in pedine + _di_guardia: p.respira(dt)
	_brace(); _inquadra()


## Scintille e fumo dal bidone, e lo scarico del generatore: si vedono solo da fuori.
func _braciere() -> void:
	var s := CPUParticles3D.new(); var q := QuadMesh.new(); q.size = Vector2.ONE * 0.022; var m := ViaggioComando._morbido(Color(1.0, 0.55, 0.16)); m.albedo_texture = null; m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; q.material = m; s.mesh = q
	s.position = Vector3(-1.6, 0.80, 4.7); s.amount = 14; s.lifetime = 1.9; s.lifetime_randomness = 0.5; s.randomness = 1.0; s.direction = Vector3.UP; s.spread = 16; s.gravity = Vector3(0.10, 0.25, 0); s.initial_velocity_min = 0.35; s.initial_velocity_max = 0.9; s.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE; s.emission_sphere_radius = 0.14; s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var g := Gradient.new(); g.offsets = PackedFloat32Array([0.0, 0.7, 1.0]); g.colors = PackedColorArray([Color.WHITE, Color(1.0, 0.5, 0.3), Color(0.4, 0.05, 0, 0)]); s.color_ramp = g; s.preprocess = 2.0; s.emitting = false; s.ready.connect(func() -> void: s.emitting = true); add_child(s)
	var f := ViaggioComando._nuvola(Color(0.36, 0.36, 0.40, 0.13), 14, 3.6, 0.85); f.position = Vector3(-1.6, 1.25, 4.7); f.spread = 10; f.gravity = Vector3(0.10, 0.12, 0); f.initial_velocity_min = 0.35; f.initial_velocity_max = 0.55; f.preprocess = 4.0; f.ready.connect(func() -> void: f.emitting = true); add_child(f)


## Chi sta al fuoco non e una statua: ogni tanto si volta a guardare il cancello o il compagno.
func _guardie() -> void:
	for i in [1, 2]:
		var p := _di_guardia[i]; var y: float = p.get_meta("verso", p._yaw_meta); p.set_meta("verso", y); var k := sin(_t * 0.23 + i * 2.1); var meta := y + (0.75 if k > 0.72 else (-0.55 if k < -0.80 else 0.0)) * (1.0 if i == 1 else -1.0)
		if not is_equal_approx(p._yaw_meta, meta): p._yaw_meta = meta; p.set_process(true)


func _brace() -> void: _guardie(); _fuoco.light_energy = 2.7 + 0.35 * sin(_t * 7.3) + 0.25 * sin(_t * 12.7 + 1.0)
