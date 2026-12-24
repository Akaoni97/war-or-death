class_name AmbienteOspedale
extends Node3D
## L'ospedale vivo: pioggia nel cortile, lampi lontani, neon che cede nei corridoi, lampeggiante dell'ambulanza, monitor che segnano ancora il battito, vapore dal cratere, polvere. Solo immagini e suoni.
## Come AmbienteTrincee: sopra la mappa, si spegne da Impostazioni, voce Atmosfera. Niente lampi veloci: danno fastidio agli occhi.

const G := MuraturaOspedale.G
const NEON := [Vector3(6, G + 1.7, 7.5), Vector3(18, G + 1.7, 8.5)]          # corridoi vetrati
const EMERGENZA := [Vector3(6.8, G + 1.6, 1.6), Vector3(17.2, G + 1.6, 14.4)]   # vani scale
const LAMPEGGIANTI := [Vector3(14.86, G + 1.335, 10.365), Vector3(14.86, G + 1.335, 10.865)]
const SCHERMO := Transform3D(Basis(Vector3(0.99255, 0, -0.12187), Vector3(-0.02116, 0.98481, -0.17235), Vector3(0.12002, 0.17365, 0.97747)), Vector3(0.0808, 0.9783, 0.0139))   # sul modello p_monitor_m
const VAPORE := [Vector3(11.4, 0.62, 8.5), Vector3(12.7, 0.62, 7.6)]

var guasti := 0               # quante volte ha ceduto un neon
var lampi := 0
var vetrate := Vetrate.new()
var _luci := {}               # nome -> [luce, forza di partenza]
var _mano := Ambiente.new()   # solo per i suoi disegni, come nella Favela
var _luna: DirectionalLight3D
var _blu: OmniLight3D
var _aloni: Array[StandardMaterial3D] = []
var _tubi: Array[StandardMaterial3D] = []   # i due neon che cedono
var _schermi: MultiMesh
var _posti: Array[Transform3D] = []
var _spenti := {}             # monitor rotti
var _ecg := ShaderMaterial.new()
var _bip := 0.0; var _vicino := 0.0
var _scintille: CPUParticles3D
var _in_gioco := false        # nella scelta della mappa niente tuoni
var _t := 0.0
var _tra := 5.0               # secondi al prossimo guasto
var _guasto := -1.0           # secondi dall'inizio del guasto, sotto zero = va bene
var _quale := 0
var _lampo := -1.0
var _tra_lampi := 16.0
var _tuono := -1.0            # il tuono arriva dopo
var _caso := RandomNumberGenerator.new()


func prepara(m: Mappa) -> void:
	add_to_group("atmosfera"); _caso.randomize(); add_child(_mano); _mano.set_process(false)
	for l: Light3D in m.find_children("*", "OmniLight3D", true, false):
		for i in 2: for k in [["neon%d" % i, NEON[i]], ["emergenza%d" % i, EMERGENZA[i]]]: if l.position.distance_to(k[1]) < 0.1: _luci[k[0]] = [l, l.light_energy]
	for l: DirectionalLight3D in m.find_children("*", "DirectionalLight3D", true, false): _luna = l; _luci.luna = [l, l.light_energy]
	var d := DettagliOspedale.new(); m.add_child(d); d.prepara(m)   # sulla mappa: restano anche con l'atmosfera spenta
	var e: Effetti = get_parent().get("effetti"); _in_gioco = e != null
	if e != null:
		e.danni = Danni.new(); m.add_child(e.danni); e.danni.prepara(m); e.danni.ceduto.connect(_ceduto); e.danni.intero.connect(_ripara)
		e.danni.rottami.gente = func() -> Array: return get_parent().get("pieces")
	m.add_child(vetrate); vetrate.prepara(m, e.danni if e != null else null)
	_neon(m); _pioggia(m); _lampeggiante(); _monitor(m); _aria(); _scintille = _mano._fai_scintille(); aggiorna()


func aggiorna() -> void:
	visible = Ambiente.attiva; set_process(Ambiente.attiva); _guasto = -1.0; _lampo = -1.0; _tuono = -1.0
	for k: String in _luci: _forza(k, 1.0)
	for i in 2: _tubo(i, 1.0)


func _forza(k: String, f: float) -> void: if _luci.has(k): _luci[k][0].light_energy = _luci[k][1] * f


func _tubo(i: int, f: float) -> void: _tubi[i].emission_energy_multiplier = 0.15 + 2.2 * f


func _process(dt: float) -> void:
	_t += dt; _ecg.set_shader_parameter("tempo", _t)
	for i in 2: _forza("emergenza%d" % i, 0.55 + 0.75 * pow(0.5 + 0.5 * sin(_t * 1.5 + i * 2.0), 2.0))
	# il lampeggiante gira piano: prima uno, poi l'altro
	var a := [pow(maxf(0.0, sin(_t * 2.3)), 2.0), pow(maxf(0.0, -sin(_t * 2.3)), 2.0)]; _blu.light_energy = 0.25 + 2.3 * maxf(a[0], a[1]); _blu.position.z = lerpf(LAMPEGGIANTI[0].z, LAMPEGGIANTI[1].z, 0.5 - 0.5 * sin(_t * 2.3))
	for i in 2: _aloni[i].albedo_color = Color(0.10, 0.34, 1.0) * (0.10 + 0.95 * a[i])
	if _guasto >= 0.0:
		_guasto += dt; var f := Ambiente.tremolio(_guasto); _forza("neon%d" % _quale, f); _tubo(_quale, f)
		if _guasto > 1.6: _forza("neon%d" % _quale, 1.0); _tubo(_quale, 1.0); _guasto = -1.0; _tra = _caso.randf_range(5.0, 12.0); _quale = 1 - _quale
	else:
		_tra -= dt
		if _tra <= 0.0: _guasto = 0.0; guasti += 1; _scintille.position = NEON[_quale] + Vector3(0, 0, -0.8 if _quale == 0 else 0.8); _scintille.restart(); _suona("mat_scintilla", NEON[_quale], -9.0)
	if _lampo >= 0.0:
		_lampo += dt; _forza("luna", 1.0 + 1.6 * smoothstep(0.0, 0.22, _lampo) * exp(-maxf(_lampo - 0.22, 0.0) * 2.2))
		if _lampo > 2.6: _lampo = -1.0; _forza("luna", 1.0)
	if _tuono >= 0.0:
		_tuono -= dt
		if _tuono < 0.0: _suona("amb_tuono_lontano", Vector3.INF, -4.0)
	if not _in_gioco: return
	_battiti(dt)
	_tra_lampi -= dt
	if _tra_lampi <= 0.0: lampo()


## Un lampo lontano: si accende e si spegne piano. Il tuono arriva dopo.
func lampo() -> void: lampi += 1; _tra_lampi = _caso.randf_range(26.0, 60.0); _lampo = 0.0; _tuono = _caso.randf_range(1.4, 3.6)


## In gioco soltanto: con dove si sente da li, senza e in cielo.
func _suona(nome: String, dove: Vector3, db: float) -> void:
	var ag := get_node_or_null("/root/AudioGioco"); if ag == null or not _in_gioco or get_parent().battle == null: return
	ag.suona(nome, dove, get_parent().rig.goal if dove != Vector3.INF else dove, db, 0.0 if nome == "mat_bip" else 0.06)


## Il bip di un monitor acceso, se la camera ci sta sopra: cade sul picco del tracciato. Dopo un po' l'orecchio si abitua e tace.
func _battiti(dt: float) -> void:
	var qui: Vector3 = get_parent().rig.goal; var quale := -1; var lontano := 6.0
	for i in _posti.size(): var l := qui.distance_to(_posti[i].origin); if not _spenti.has(i) and l < lontano: lontano = l; quale = i
	if quale < 0: _vicino = maxf(_vicino - dt, 0.0); return
	_vicino = minf(_vicino + dt, 26.0); var ora := (_t * 0.28 + 0.13 + 0.31 * quale) * 3.6 - 0.30   # gli stessi numeri di tracciato.gdshader
	if floorf(ora) != _bip: _bip = floorf(ora); if _vicino < 16.0: _suona("mat_bip", _posti[quale].origin, -13.0 - 2.0 * lontano - 12.0 * smoothstep(8.0, 16.0, _vicino))


# --- le cose

## I due neon dei corridoi: sono a parte perche si spengono e si riaccendono.
func _neon(m: Mappa) -> void:
	for i in 2:
		var b := BoxMesh.new(); b.size = Vector3(0.06, 0.026, 1.08); var s := StandardMaterial3D.new(); s.albedo_color = Color(0.25, 0.28, 0.26); s.emission_enabled = true; s.emission = Color(0.80, 1.0, 0.88); _tubi.append(s)
		var n := MeshInstance3D.new(); n.mesh = b; n.material_override = s; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.position = NEON[i] + Vector3(0, 0.046, -0.8 if i == 0 else 0.8); m.add_child(n)


func _materiale_pioggia(m: Mappa, valori: Dictionary) -> ShaderMaterial:
	var s := ShaderMaterial.new(); s.shader = preload("res://effetti/pioggia.gdshader"); s.set_shader_parameter("fog_map", m.fog_tex); s.set_shader_parameter("map_size", Vector2(m.dimensione))
	var f := DettagliOspedale.FARO + Vector3(0, G + 1.0, 0); s.set_shader_parameter("lampada_a", f); s.set_shader_parameter("lampada_b", Vector3(24.0 - f.x, f.y, 16.0 - f.z))
	for k in valori: s.set_shader_parameter(k, valori[k])
	return s


func _tante(punti: Array, misura: Vector2, veloce: Vector2, s: ShaderMaterial, quadro: Vector2) -> void:
	var q := QuadMesh.new(); q.size = quadro; var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = q; mm.instance_count = punti.size()
	for i in punti.size(): mm.set_instance_transform(i, Transform3D(Basis(), punti[i])); mm.set_instance_custom_data(i, Color(_caso.randf(), _caso.randf_range(misura.x, misura.y), _caso.randf_range(veloce.x, veloce.y), _caso.randf()))
	_mano._nodo(mm, s).custom_aabb = AABB(Vector3(6, 0, 3), Vector3(12, 6, 10))


## Piove solo dove non c'e tetto: il cortile. Dove cade c'e lo schizzo, e dal ciglio del primo piano gocciola.
func _pioggia(m: MappaOspedale) -> void:
	var gocce := []; var anelli := []; var ciglio := []
	for y in range(4, 12): for x in range(7, 17):
		var c := Vector2i(x, y); if m._zona(c) != MappaOspedale.Z.CORTILE and m._zona(c) != MappaOspedale.Z.MACERIE: continue
		var h := m.muratura.altezza(Vector2(x + 0.5, y + 0.5)); for i in 9: gocce.append(Vector3(x + 0.5, h, y + 0.5))
		if m.board.is_crate(c) or m._zona(c) == MappaOspedale.Z.MACERIE: continue
		for i in 6: var p := Vector2(x + _caso.randf(), y + _caso.randf()); anelli.append(Vector3(p.x, m.muratura.altezza(p) + 0.014, p.y))
	for s in m.muratura._salti():
		var q: Vector2i = s[0] + s[1]; if m.board.in_bounds(q) and m._zona(q) == MappaOspedale.Z.CORTILE: for i in 4: var n := Vector3(s[1].x, 0, s[1].y); ciglio.append(Vector3(s[0].x + 0.5, G, s[0].y + 0.5) + n * 0.60 + n.cross(Vector3.UP) * _caso.randf_range(-0.5, 0.5))
	_tante(gocce, Vector2(0.22, 0.42), Vector2(1.7, 2.3), _materiale_pioggia(m, {forza = 0.17}), Vector2.ONE)
	_tante(anelli, Vector2(0.05, 0.10), Vector2(0.45, 0.95), _materiale_pioggia(m, {anelli = true, forza = 0.22}), Vector2(2, 2))
	_tante(ciglio, Vector2(0.06, 0.10), Vector2(0.7, 1.4), _materiale_pioggia(m, {alto = 1.08, sparge = 0.0, vento = Vector2.ZERO, forza = 0.55}), Vector2.ONE)


func _lampeggiante() -> void:
	_blu = OmniLight3D.new(); _blu.light_color = Color(0.16, 0.38, 1.0); _blu.omni_range = 4.6; _blu.omni_attenuation = 1.1; _blu.light_specular = 0.1; _blu.position = LAMPEGGIANTI[0] + Vector3(0, 0.35, 0); add_child(_blu)
	for p in LAMPEGGIANTI:
		var s := StandardMaterial3D.new(); s.albedo_texture = Effetti.ALONE; s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; s.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; s.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED; s.no_depth_test = false; _aloni.append(s)
		var n := MeshInstance3D.new(); n.mesh = Effetti._q(0.95); n.material_override = s; n.position = p; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(n)


func _monitor(m: Mappa) -> void:
	for p in m._props(): if p[0] == "p_monitor_m": _posti.append(Transform3D(Basis(Vector3.UP, deg_to_rad(p[2])), p[1]) * SCHERMO)
	var q := QuadMesh.new(); q.size = Vector2(0.318, 0.196); _schermi = MultiMesh.new(); _schermi.transform_format = MultiMesh.TRANSFORM_3D; _schermi.use_custom_data = true; _schermi.mesh = q; _schermi.instance_count = _posti.size()
	for i in _posti.size(): _schermi.set_instance_custom_data(i, Color(0.13 + 0.31 * i, 0, 0, 0))
	_ecg.shader = preload("res://effetti/tracciato.gdshader"); _ecg.set_shader_parameter("fog_map", m.fog_tex); _ecg.set_shader_parameter("map_size", Vector2(m.dimensione)); _mano._nodo(_schermi, _ecg); _posa_schermi()


func _posa_schermi() -> void: for i in _posti.size(): _schermi.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO) if _spenti.has(i) else _posti[i])


## Vapore dal cratere, polvere nelle stanze, il fascio dei fari da campo sotto la pioggia.
func _aria() -> void:
	for p in VAPORE: _mano._sciame(AABB(p - Vector3(0.25, 0, 0.25), Vector3(0.5, 0.05, 0.5)), 8, Effetti.FUMO, {tinta = Color(0.56, 0.62, 0.68, 0.22), luce = 0.0, vita = 5.5, deriva = Vector3(0.45, 1.5, -0.25), ondeggia = 0.12, crescita = Vector2(0.4, 1.6)}, Vector2(0.45, 0.8))
	var polvere := {tinta = Color(0.80, 0.95, 0.92, 0.34), vita = 12.0, deriva = Vector3(0.30, -0.35, 0.22), ondeggia = 0.20}
	for r in [[Rect2(0.5, 0.5, 5, 4), 40, 0.0], [Rect2(18.5, 11.5, 5, 4), 44, 0.0], [Rect2(18.5, 0.5, 5, 4), 34, 0.0], [Rect2(0.5, 11.5, 5, 4), 34, 0.0], [Rect2(0.5, 5.5, 4, 5), 44, 1.0], [Rect2(19.5, 5.5, 4, 5), 40, 0.0], [Rect2(8.5, 0.4, 7, 2.4), 40, 0.0], [Rect2(8.5, 13.2, 7, 2.4), 40, 0.0]]:
		var su := G * 2.0 if r[0].size.x > 6.5 else G; _mano._sciame(AABB(Vector3(r[0].position.x, su + 0.5, r[0].position.y), Vector3(r[0].size.x, 1.2, r[0].size.y)), r[1], Effetti.ALONE, polvere.merged({tinta = Color(1.0, 0.82, 0.58, 0.26)}, true) if r[2] > 0.0 else polvere, Vector2(0.028, 0.065))
	var cono := ShaderMaterial.new(); cono.shader = preload("res://effetti/cono.gdshader"); cono.set_shader_parameter("tinta", Color(1.0, 0.76, 0.46)); cono.set_shader_parameter("forza", 0.17)
	for f in DettagliOspedale.fari():
		var lungo: float = f[0].distance_to(f[1]); var c := CylinderMesh.new(); c.top_radius = 0.09; c.bottom_radius = lungo * 0.27; c.height = lungo; c.radial_segments = 24; c.rings = 1; c.cap_top = false; c.cap_bottom = false
		var n := MeshInstance3D.new(); n.mesh = c; n.material_override = cono; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(n); n.position = (f[0] + f[1]) / 2; n.basis = Basis(Quaternion(Vector3.DOWN, (f[1] - f[0]).normalized()))


## Un monitor colpito fa la linea piatta e si spegne.
func _ceduto(nome: String, dove: Vector3, _giu: bool) -> void:
	if nome != "p_monitor_m": return
	for i in _posti.size(): if not _spenti.has(i) and _posti[i].origin.distance_to(dove) < 1.6: _spenti[i] = true; _posa_schermi(); _suona("mat_monitor_piatto", _posti[i].origin, -7.0)


func _ripara() -> void: _spenti.clear(); _posa_schermi()
