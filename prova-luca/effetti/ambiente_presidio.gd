class_name AmbientePresidio
extends Node3D
## La notte al Presidio: il falo, il faro che gira dalla torre, pioggia e lampi lontani, l'auto che brucia sul ponte, il lampeggiante, il cavo che scintilla, vapore dai tombini, nebbia bassa, razzi rossi a terra, luci che cedono in farmacia e giu nella metropolitana.
## Si spegne da Impostazioni, voce Atmosfera: restano la mappa, le lampade ferme e i segni per terra.

const FARO := Vector3(18.0, 4.55, 2.0)
const RAZZI := [5, 7, 8]                   # quali di MappaPresidio.LUCI sfrigolano (0 il falo, 9 l'auto)
const ROGO := Vector3(24.75, MappaPresidio.H2 + 0.42, 2.5)
var _luci: Array = []                      # [luce, forza di partenza, sfasamento]
var _mano := Ambiente.new()                # solo per i suoi disegni, come all'Avamposto
var _faro := Node3D.new()
var _t := 0.0
var _blu: OmniLight3D
var _aloni: Array[StandardMaterial3D] = []  # due del lampeggiante, uno in cima all'antenna
var _pavimento: ShaderMaterial              # per lo specchio del lampeggiante
var _specchi: Array[Vector4] = []
var _luna: DirectionalLight3D
var _luna_forza := 1.0
var _scintille: CPUParticles3D
var _tra_scintille := 3.0
var _lampo := -1.0
var _tra_lampi := 18.0
var _tuono := -1.0                          # il tuono arriva dopo
var _in_gioco := false                      # nella scelta della mappa niente tuoni
var _caso := RandomNumberGenerator.new()


func prepara(m: Mappa) -> void:
	add_to_group("atmosfera"); _caso.randomize(); add_child(_mano); _mano.set_process(false)
	for l: OmniLight3D in m.find_children("*", "OmniLight3D", true, false): _luci.append([l, l.light_energy, _caso.randf() * TAU])
	for l: DirectionalLight3D in m.find_children("*", "DirectionalLight3D", true, false): _luna = l; _luna_forza = l.light_energy
	var d := DettagliPresidio.new(); m.add_child(d); d.prepara(m); var v := RilieviPresidio.new(); m.add_child(v); v.prepara(m)   # sulla mappa: restano anche con l'atmosfera spenta
	var e: Effetti = get_parent().get("effetti")
	_in_gioco = e != null
	if e != null: e.danni = Danni.new(); m.add_child(e.danni); e.danni.prepara(m); e.danni.rottami.gente = func() -> Array: return get_parent().get("pieces")
	_falo(Vector3(MappaPresidio.FALO.x + 0.5, MappaPresidio.H2 + 0.06, MappaPresidio.FALO.y + 0.5))
	var y := Mappa.at(Vector2i(0, 11)).y
	var nebbia := {tinta = Color(0.52, 0.62, 0.74, 0.085), luce = 0.0, vita = 17.0, deriva = Vector3(1.7, 0.08, 0.3), ondeggia = 0.3, crescita = Vector2(0.8, 1.5)}
	for q in [[Rect2(-0.4, 9.6, 27, 4.2), 20], [Rect2(21, 5, 6, 4), 6], [Rect2(0, 14.4, 11, 5), 9], [Rect2(16, 18.4, 11, 1.4), 6]]: _mano._sciame(AABB(Vector3(q[0].position.x, y + 0.08, q[0].position.y), Vector3(q[0].size.x, 0.22, q[0].size.y)), q[1], Effetti.FUMO, nebbia, Vector2(1.7, 2.8))
	_mano._sciame(AABB(Vector3(12.2, 0.12, 17.0), Vector3(2.5, 0.2, 2.8)), 6, Effetti.FUMO, nebbia.merged({tinta = Color(0.40, 0.72, 0.56, 0.11), deriva = Vector3(0.2, 0.10, -0.5)}, true), Vector2(1.0, 1.7))
	for i in RAZZI:   # fumo e scintille dei razzi rossi
		var p: Vector3 = MappaPresidio.LUCI[i][0]; if i == 5: continue
		_mano._sciame(AABB(p - Vector3(0.05, 0.2, 0.05), Vector3(0.1, 0.05, 0.1)), 7, Effetti.FUMO, {tinta = Color(0.62, 0.20, 0.15, 0.24), luce = 0.25, vita = 4.0, deriva = Vector3(0.5, 1.5, -0.3), ondeggia = 0.10, crescita = Vector2(0.3, 1.5)}, Vector2(0.4, 0.8))
		_mano._sciame(AABB(p - Vector3(0.03, 0.2, 0.03), Vector3(0.06, 0.04, 0.06)), 7, Effetti.ALONE, {tinta = Color(1.0, 0.35, 0.20, 1.0), forza = 3.0, vita = 0.7, deriva = Vector3(0.05, 0.22, 0.0), ondeggia = 0.09}, Vector2(0.03, 0.07))
	for i in [0, 1, 6, 12]: var p: Vector3 = MappaPresidio.LUCI[i][0]; _mano._sciame(AABB(p - Vector3(0.3, 0.1, 0.3), Vector3(0.6, 0.5, 0.6)), 6, Effetti.ALONE, {tinta = Color(1.0, 0.86, 0.62, 0.8), vita = 2.6, deriva = Vector3(0.06, 0.05, 0.04), ondeggia = 0.16}, Vector2(0.014, 0.026))
	_mano._sciame(AABB(Vector3(20.2, y + 0.3, 15.2), Vector3(6.4, 1.2, 3.4)), 34, Effetti.ALONE, {tinta = Color(0.65, 1.0, 0.82, 0.42), vita = 11.0, deriva = Vector3(0.3, -0.2, 0.15), ondeggia = 0.2}, Vector2(0.02, 0.05))
	_cono(); _pioggia(m as MappaPresidio); _rogo(); _lampeggiante(m); _fari(); _vapore(); aggiorna()


func _falo(p: Vector3) -> void:
	var m := ShaderMaterial.new(); m.shader = preload("res://effetti/fiamma.gdshader"); m.render_priority = 1
	for f in [[Vector3.ZERO, 0.62], [Vector3(-0.13, 0, 0.09), 0.42], [Vector3(0.12, 0, 0.10), 0.38]]: var n := MeshInstance3D.new(); n.mesh = Effetti._q(); n.material_override = m; n.position = p + f[0]; n.scale = Vector3.ONE * f[1]; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.extra_cull_margin = 1.0; add_child(n)
	_mano._sciame(AABB(p + Vector3(-0.1, 0.55, -0.1), Vector3(0.2, 0.05, 0.2)), 9, Effetti.FUMO, {tinta = Color(0.36, 0.35, 0.37, 0.24), luce = 0.0, vita = 5.0, deriva = Vector3(0.8, 2.6, -0.6), ondeggia = 0.12, crescita = Vector2(0.4, 1.7)}, Vector2(0.4, 0.8))
	_mano._sciame(AABB(p + Vector3(-0.12, 0.1, -0.12), Vector3(0.24, 0.1, 0.24)), 12, Effetti.ALONE, {tinta = Color(1.0, 0.45, 0.12, 1.0), forza = 3.0, vita = 2.4, deriva = Vector3(0.3, 1.7, -0.2), ondeggia = 0.18}, Vector2(0.025, 0.05))


## Il faro della torre: la testa e il fascio, che spazza piano la strada. Solo da vedere: non scopre nessuno.
func _cono() -> void:
	add_child(_faro); _faro.position = FARO; var lungo := 6.0
	var c := CylinderMesh.new(); c.top_radius = 0.13; c.bottom_radius = 1.05; c.height = lungo; c.radial_segments = 28; c.rings = 1; c.cap_top = false; c.cap_bottom = false
	var mat := ShaderMaterial.new(); mat.shader = preload("res://effetti/cono.gdshader"); mat.set_shader_parameter("forza", 0.10)
	var v := Vector3(0, -0.36, 1.0).normalized(); var n := MeshInstance3D.new(); n.mesh = c; n.material_override = mat; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.position = v * lungo / 2; n.basis = Basis(Quaternion(Vector3.DOWN, v)); _faro.add_child(n)
	var scatola := CylinderMesh.new(); scatola.top_radius = 0.15; scatola.bottom_radius = 0.11; scatola.height = 0.22; var f := StandardMaterial3D.new(); f.albedo_color = Color(0.12, 0.13, 0.14); f.metallic = 0.5; f.roughness = 0.5
	var t := MeshInstance3D.new(); t.mesh = scatola; t.material_override = f; t.basis = Basis(Quaternion(Vector3.UP, v)); _faro.add_child(t)


## Piove all'aperto: in casa, in officina, in farmacia e nell'autobus il tetto c'e, anche se non lo si disegna. Come all'Ospedale.
func _pioggia(m: MappaPresidio) -> void:
	var gocce := []; var anelli := []
	for y in 20: for x in 28:
		var c := Vector2i(x, y); var z := m._zona(c); if z in [MappaPresidio.Z.OFFICINA, MappaPresidio.Z.FARMACIA, MappaPresidio.Z.BUS] or (z == MappaPresidio.Z.CASA and m.board.quota(c) < MappaPresidio.TETTO): continue
		var h := Mappa.at(c).y; for i in 4: gocce.append(Vector3(x + 0.5, h, y + 0.5))
		if m.board.is_crate(c) or m.board.quota(c) % 2 == 1 or z in [MappaPresidio.Z.ERBA, MappaPresidio.Z.CAMPO]: continue
		for i in 4: anelli.append(Vector3(x + _caso.randf(), h + 0.016, y + _caso.randf()))
	_tante(gocce, Vector2(0.24, 0.46), Vector2(1.7, 2.3), _materiale_pioggia(m, {forza = 0.15}), Vector2.ONE)
	_tante(anelli, Vector2(0.05, 0.11), Vector2(0.45, 0.95), _materiale_pioggia(m, {anelli = true, forza = 0.24}), Vector2(2, 2))


func _materiale_pioggia(m: Mappa, valori: Dictionary) -> ShaderMaterial:
	var s := ShaderMaterial.new(); s.shader = preload("res://effetti/pioggia.gdshader"); s.set_shader_parameter("fog_map", m.fog_tex); s.set_shader_parameter("map_size", Vector2(m.dimensione))
	s.set_shader_parameter("lampada_a", MappaPresidio.LUCI[6][0]); s.set_shader_parameter("lampada_b", MappaPresidio.LUCI[9][0]); s.set_shader_parameter("vento", Vector2(0.16, -0.08))
	for k in valori: s.set_shader_parameter(k, valori[k])
	return s


func _tante(punti: Array, misura: Vector2, veloce: Vector2, s: ShaderMaterial, quadro: Vector2) -> void:
	var q := QuadMesh.new(); q.size = quadro; var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = q; mm.instance_count = punti.size()
	for i in punti.size(): mm.set_instance_transform(i, Transform3D(Basis(), punti[i])); mm.set_instance_custom_data(i, Color(_caso.randf(), _caso.randf_range(misura.x, misura.y), _caso.randf_range(veloce.x, veloce.y), _caso.randf()))
	_mano._nodo(mm, s).custom_aabb = AABB(Vector3(-1, 0, -1), Vector3(30, 8, 22))


## L'auto sul ponte e in fiamme: il faro di tutta la mappa. Sta su una casella chiusa, non brucia nessuno.
func _rogo() -> void:
	var m := ShaderMaterial.new(); m.shader = preload("res://effetti/fiamma.gdshader"); m.render_priority = 1
	for f in [[Vector3(0, 0.05, 0), 2.1], [Vector3(-0.34, 0.0, 0.16), 1.5], [Vector3(0.40, 0.0, -0.05), 1.6], [Vector3(0.66, -0.15, 0.20), 0.95], [Vector3(-0.68, -0.10, -0.08), 1.05], [Vector3(0.1, -0.1, 0.36), 1.1]]:
		var n := MeshInstance3D.new(); n.mesh = Effetti._q(); n.material_override = m; n.position = ROGO + f[0]; n.scale = Vector3.ONE * f[1]; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.extra_cull_margin = 1.5; add_child(n)
	_mano._sciame(AABB(ROGO + Vector3(-0.4, 1.2, -0.2), Vector3(0.8, 0.1, 0.4)), 22, Effetti.FUMO, {tinta = Color(0.300, 0.255, 0.235, 0.62), luce = 0.0, vita = 6.5, deriva = Vector3(1.9, 5.2, -1.0), ondeggia = 0.22, crescita = Vector2(0.5, 2.4)}, Vector2(0.8, 1.3))
	_mano._sciame(AABB(ROGO + Vector3(-0.4, 0.1, -0.2), Vector3(0.8, 0.3, 0.4)), 34, Effetti.ALONE, {tinta = Color(1.0, 0.45, 0.12, 1.0), forza = 3.0, vita = 2.8, deriva = Vector3(0.9, 3.0, -0.5), ondeggia = 0.30}, Vector2(0.025, 0.06))


func _alone(p: Vector3, misura: float) -> void:
	var s := StandardMaterial3D.new(); s.albedo_texture = Effetti.ALONE; s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; s.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; s.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED; _aloni.append(s)
	var n := MeshInstance3D.new(); n.mesh = Effetti._q(misura); n.material_override = s; n.position = p; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(n)


func _lampeggiante(m: Mappa) -> void:
	var p: Vector3 = MappaPresidio.BLU; _blu = OmniLight3D.new(); _blu.light_color = Color(0.16, 0.38, 1.0); _blu.omni_range = 3.4; _blu.omni_attenuation = 1.1; _blu.light_specular = 0.1; _blu.position = p + Vector3(0, 0.3, 0); add_child(_blu)
	for k in [-1, 1]: _alone(p + Vector3(0, 0, 0.18 * k), 0.95)
	_alone(RilieviPresidio.ANTENNA + Vector3(0, 0.45, 0), 0.7); _pavimento = m.floor_mat; _specchi.assign(_pavimento.get_shader_parameter("specchi"))
	_scintille = _mano._fai_scintille(); _scintille.position = RilieviPresidio.CAVO_ROTTO; _scintille.direction = Vector3.UP; _scintille.material_override = Pedina.glow(Color(0.62, 0.82, 1.0), 4.0)


## I fari rimasti accesi e i coni sotto le lampade: nella pioggia si vedono.
func _fari() -> void:
	for d in [[Vector3(10.86, MappaPresidio.G + 0.36, 11.88), Vector3(-1, -0.05, 0.10), 2.4, 0.16, Color(1.0, 0.86, 0.62)], [Vector3(18.02, MappaPresidio.G + 0.50, 12.24), Vector3(-1, -0.10, -0.06), 1.9, 0.15, Color(1.0, 0.86, 0.62)], [Vector3(18.4, MappaPresidio.G + 1.95, 13.75), Vector3(0, -1, 0), 1.9, 0.13, Color(1.0, 0.72, 0.42)]]:
		var c := CylinderMesh.new(); var v: Vector3 = d[1].normalized(); var lungo: float = d[2]; c.top_radius = 0.07; c.bottom_radius = lungo * 0.30; c.height = lungo; c.radial_segments = 24; c.rings = 1; c.cap_top = false; c.cap_bottom = false
		var mat := ShaderMaterial.new(); mat.shader = preload("res://effetti/cono.gdshader"); mat.set_shader_parameter("forza", d[3]); mat.set_shader_parameter("tinta", d[4])
		var n := MeshInstance3D.new(); n.mesh = c; n.material_override = mat; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.position = d[0] + v * lungo / 2; n.basis = Basis(Quaternion(Vector3.DOWN, v)); add_child(n)


func _vapore() -> void:
	for t: Vector2 in RilieviPresidio.TOMBINI: _mano._sciame(AABB(Vector3(t.x - 0.15, MappaPresidio.G + 0.05, t.y - 0.15), Vector3(0.3, 0.05, 0.3)), 9, Effetti.FUMO, {tinta = Color(0.56, 0.62, 0.68, 0.20), luce = 0.0, vita = 5.0, deriva = Vector3(0.6, 1.7, -0.3), ondeggia = 0.12, crescita = Vector2(0.35, 1.6)}, Vector2(0.45, 0.8))


func aggiorna() -> void:
	visible = Ambiente.attiva; _lampo = -1.0; _tuono = -1.0; if _luna != null: _luna.light_energy = _luna_forza
	if not Ambiente.attiva: for l in _luci: l[0].light_energy = l[1]


## Un lampo lontano: si accende e si spegne piano, mai di scatto. Il tuono arriva dopo.
func lampo() -> void: _tra_lampi = _caso.randf_range(28.0, 60.0); _lampo = 0.0; _tuono = _caso.randf_range(1.4, 3.6)


func _suona(nome: String, dove: Vector3, db: float) -> void:
	var ag := get_node_or_null("/root/AudioGioco"); if ag == null or not _in_gioco or get_parent().battle == null: return
	ag.suona(nome, dove, get_parent().rig.goal if dove != Vector3.INF else dove, db, 0.06)


func _process(dt: float) -> void:
	if not Ambiente.attiva: return
	_t += dt; _faro.rotation.y = 0.75 * sin(_t * 0.16) - 0.1
	for i in _luci.size():
		var l: Array = _luci[i]; var k := 1.0 + 0.03 * sin(_t * 2.1 + l[2])
		if i in [0, 5, 9]: k = 0.90 + 0.10 * sin(_t * 9.0 + l[2]) + 0.09 * sin(_t * 23.0 + l[2])                              # il falo, un fornello acceso nell'autobus, l'auto sul ponte
		elif i in RAZZI: k = 0.86 + 0.20 * absf(sin(_t * 13.0 + l[2])) * absf(sin(_t * 5.3))                               # i razzi
		elif i in [10, 13]: var q := fposmod(_t * 0.11 + l[2], 1.0); k = 1.0 if q > 0.07 or sin(_t * 47.0) > 0.0 else 0.35   # i neon che cedono
		l[0].light_energy = l[1] * k
	# il lampeggiante gira piano: prima uno, poi l'altro. Lo specchio per terra lo segue
	var a := [pow(maxf(0.0, sin(_t * 2.3)), 2.0), pow(maxf(0.0, -sin(_t * 2.3)), 2.0)]; _blu.light_energy = 0.2 + 2.2 * maxf(a[0], a[1])
	for i in 2: _aloni[i].albedo_color = Color(0.10, 0.34, 1.0) * (0.08 + 0.95 * a[i])
	_aloni[2].albedo_color = Color(1.0, 0.10, 0.06) * (0.10 + 0.9 * smoothstep(0.2, 0.9, sin(_t * 1.7)))
	_specchi[9].w = 0.1 + 1.1 * maxf(a[0], a[1]); _pavimento.set_shader_parameter("specchi", _specchi)
	_tra_scintille -= dt
	if _tra_scintille <= 0.0: _tra_scintille = _caso.randf_range(1.6, 7.0); _scintille.restart(); _suona("mat_scintilla", _scintille.position, -14.0)
	if _lampo >= 0.0:
		_lampo += dt; _luna.light_energy = _luna_forza * (1.0 + 1.5 * smoothstep(0.0, 0.22, _lampo) * exp(-maxf(_lampo - 0.22, 0.0) * 2.2))
		if _lampo > 2.6: _lampo = -1.0; _luna.light_energy = _luna_forza
	if _tuono >= 0.0:
		_tuono -= dt; if _tuono < 0.0: _suona("amb_tuono_lontano", Vector3.INF, -5.0)
	if not _in_gioco: return
	_tra_lampi -= dt; if _tra_lampi <= 0.0: lampo()
