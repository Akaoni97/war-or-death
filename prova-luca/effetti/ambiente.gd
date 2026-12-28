class_name Ambiente
extends Node3D
## Il magazzino vivo: polvere, fumo, fuoco, fari, lampada difettosa, allarme, spie. Solo immagini: non tocca regole, caselle o vista.
## Si appoggia sopra la mappa senza modificarla: usa le sue luci, trovandole dalla posizione. Si spegne da Impostazioni, voce Atmosfera.

const GUASTA := Vector3(14, 2.7, 11.5)     # lampada del capannone che cede
const LAMPADE := [Vector3(9.5, 2.7, 6), Vector3(13.5, 2.7, 7), Vector3(9, 2.7, 11)]   # le altre del capannone
const CALDO := 2.0                         # quanto le lampade del capannone rendono di piu con l'atmosfera accesa
const ALLARME := Vector3(18, 2.2, 8.5)     # corridoio
const SERVER := Vector3(21.2, 1.7, 8.5)
const FARI := [[Vector3(6.42, 1.32, 12.42), Vector3(3.5, 0, 9.5)], [Vector3(6.41, 1.32, 4.56), Vector3(3.5, 0, 6.5)]]
const ROGO := Vector3(3.8, 1.60, 1.7)      # tetto del container rosso
const SCARICO := Vector3(1.3, 0.85, 12.3)  # generatore

static var attiva := true

var guasti := 0               # quante volte ha ceduto la lampada
var _luci := {}               # nome -> [luce, forza di partenza]
var _fuoco: OmniLight3D
var _coni := []               # fascio di ogni faro
var _spie_mm: MultiMesh
var _armadi := 3              # server ancora in piedi
var _fari_luce := []          # le lampade dei fari, sulla mappa
var _scintille: CPUParticles3D
var _lampione: Light3D; var _fari_camion: Light3D
var _t := 0.0
var _tra := 4.0               # secondi al prossimo guasto
var _guasto := -1.0           # secondi dall'inizio del guasto, sotto zero = va bene
var _caso := RandomNumberGenerator.new()


static func adatta(m: Mappa) -> bool: return m.dimensione == Mappa.SIZE and not m is MappaCitta and not m is MappaSupermercato and not m is MappaAvamposto and not m is MappaBanca


func prepara(m: Mappa) -> void:
	add_to_group("atmosfera"); _caso.randomize()
	for l: Light3D in m.find_children("*", "OmniLight3D", true, false):
		for k in [["guasta", GUASTA], ["allarme", ALLARME], ["server", SERVER], ["calda0", LAMPADE[0]], ["calda1", LAMPADE[1]], ["calda2", LAMPADE[2]]]:
			if l.position.distance_to(k[1]) < 0.1: _luci[k[0]] = [l, l.light_energy]
	for l: Light3D in m.find_children("*", "SpotLight3D", true, false): for f in FARI: if l.position.distance_to(f[0]) < 0.1: _fari_luce.append(l)
	for l: Light3D in m.find_children("*", "SpotLight3D", true, false):
		if l.position.distance_to(Mappa.LAMPIONE) < 0.1: _lampione = l
		elif l.position.distance_to(Mappa.FARI_CAMION) < 0.1: _fari_camion = l
	var d := Dettagli.new(); m.add_child(d); d.prepara(m)   # sulla mappa: restano anche con l'atmosfera spenta
	var e: Effetti = get_parent().get("effetti") if get_parent() != null else null
	if e != null: e.danni = Danni.new(); m.add_child(e.danni); e.danni.prepara(m); e.danni.rottami.gente = func() -> Array: return get_parent().get("pieces")   # sulla mappa, come i dettagli
	_polvere(); _fari(); _rogo(); _spie()
	_sciame(AABB(SCARICO, Vector3(0.05, 0, 0.05)), 9, Effetti.FUMO, {tinta = Color(0.52, 0.55, 0.62, 0.55), luce = 0.0, vita = 3.2, deriva = Vector3(0.35, 1.5, -0.2), ondeggia = 0.06, crescita = Vector2(0.35, 1.5)}, Vector2(0.45, 0.7))
	for c in [Vector3(22.3, 0.15, 15.6), Vector3(21.2, 0.15, 16.6)]:   # quello che esce dalle cisterne evapora
		_sciame(AABB(c, Vector3(0.7, 0.05, 0.7)), 7, Effetti.FUMO, {tinta = Color(0.35, 0.62, 0.38, 0.30), luce = 0.0, vita = 4.5, deriva = Vector3(0.25, 0.7, 0.15), ondeggia = 0.12, crescita = Vector2(0.5, 1.4)}, Vector2(0.5, 0.8))
	if e != null: e.danni.ceduto.connect(_guasta); e.danni.intero.connect(_ripara); e.danni.colpito.connect(func(_c: String, dove: Vector3) -> void: _camion(dove, 0.55)); e.danni.tremato.connect(func(dove: Vector3) -> void: _camion(dove, 2.3))
	_scintille = _fai_scintille(); aggiorna()


func aggiorna() -> void:
	visible = attiva; set_process(attiva)
	for k: String in _luci: _forza(k, CALDO if attiva and (k == "guasta" or k.begins_with("calda")) else 1.0)


# --- le luci

func _process(dt: float) -> void:
	_t += dt
	_forza("allarme", 0.4 + 2.4 * pow(0.5 + 0.5 * sin(_t * 1.9), 2.0))
	_forza("server", (0.94 + 0.06 * sin(_t * 9.0) * sin(_t * 2.3)) * _armadi / 3.0)
	_fuoco.light_energy = 2.3 + 0.45 * sin(_t * 11.0) + 0.35 * sin(_t * 17.3 + 1.0) + 0.3 * sin(_t * 5.1)
	if _guasto >= 0.0:
		_guasto += dt; _forza("guasta", CALDO * tremolio(_guasto))
		if _guasto > 1.6: _guasto = -1.0; _tra = _caso.randf_range(7.0, 16.0)
	else:
		_tra -= dt
		if _tra <= 0.0: _guasto = 0.0; guasti += 1; if _luci["guasta"][0].light_cull_mask != 0: _scintille.restart()   # senza corrente niente scintille


## La lampada che cede: due cali morbidi e poi si riprende. Mai lampi veloci: danno fastidio agli occhi.
static func tremolio(t: float) -> float:
	return clampf(1.0 - 0.75 * exp(-pow((t - 0.22) / 0.10, 2.0)) - 0.88 * exp(-pow((t - 0.85) / 0.20, 2.0)), 0.0, 1.0)


## Un quadro elettrico ha spento o riacceso delle lampade: via anche il fascio dei fari.
func segui_luci() -> void:
	for i in FARI.size(): for l: Light3D in _fari_luce: if l.position.distance_to(FARI[i][0]) < 0.1: _coni[i].layers = 1 if l.light_cull_mask != 0 else 0


func _forza(k: String, f: float) -> void:
	if _luci.has(k): _luci[k][0].light_energy = _luci[k][1] * f


# --- le cose

## Quadretti sparsi in una scatola, un solo disegno per tutti.
func _sciame(dove: AABB, quanti: int, disegno: Texture2D, valori: Dictionary, misura: Vector2) -> void:
	var m := ShaderMaterial.new(); m.shader = preload("res://effetti/sospese.gdshader"); m.set_shader_parameter("disegno", disegno)
	for k in valori: m.set_shader_parameter(k, valori[k])
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = Effetti._q(); mm.instance_count = quanti
	for i in quanti:
		mm.set_instance_transform(i, Transform3D(Basis(), dove.position + dove.size * Vector3(_caso.randf(), _caso.randf(), _caso.randf())))
		mm.set_instance_custom_data(i, Color((i + _caso.randf()) / quanti, _caso.randf_range(misura.x, misura.y), _caso.randf_range(0.85, 1.15), _caso.randf()))
	var cresce: Vector2 = valori.get("crescita", Vector2.ONE); var bordo: float = misura.y * maxf(cresce.x, cresce.y) + valori.get("ondeggia", 0.15)
	_nodo(mm, m).custom_aabb = dove.merge(AABB(dove.position + valori.deriva, dove.size)).grow(bordo)


func _nodo(mm: MultiMesh, m: Material) -> MultiMeshInstance3D:
	var n := MultiMeshInstance3D.new(); n.multimesh = mm; n.material_override = m; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(n); return n


func _polvere() -> void:
	var v := {tinta = Color(1.0, 0.80, 0.55, 0.55), vita = 11.0, deriva = Vector3(0.5, -0.35, 0.25), ondeggia = 0.22}
	_sciame(AABB(Vector3(7.3, 0.7, 3.3), Vector3(9.2, 1.9, 10.2)), 150, Effetti.ALONE, v, Vector2(0.035, 0.085))
	for f in FARI: _sciame(AABB(f[0].min(f[1]) + Vector3(0.4, 0.2, 0), Vector3(2.3, 0.9, 2.3)), 26, Effetti.ALONE, v.merged({tinta = Color(1, 0.94, 0.8, 0.8)}, true), Vector2(0.03, 0.07))


func _fari() -> void:
	var m := ShaderMaterial.new(); m.shader = preload("res://effetti/cono.gdshader")
	var muso := []   # un fascio stretto per ogni faro del camion, dritto
	for z in [-0.35, 0.35]: muso.append([Mappa.FARI_CAMION + Vector3(0, 0, z), Mappa.FARI_CAMION + Vector3(-1.95, -0.32, z * 1.1), 0.07, 0.42])
	for f in FARI + muso + [[Mappa.LAMPIONE, Mappa.LAMPIONE + Vector3(0, -2.4, 0.25)]]:
		var lungo: float = f[0].distance_to(f[1]); var c := CylinderMesh.new(); c.top_radius = f[2] if f.size() > 2 else 0.16; c.bottom_radius = f[3] if f.size() > 3 else lungo * 0.42; c.height = lungo; c.radial_segments = 28; c.rings = 1; c.cap_top = false; c.cap_bottom = false
		var n := MeshInstance3D.new(); n.mesh = c; n.material_override = m; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(n); _coni.append(n)
		n.position = (f[0] + f[1]) / 2; n.basis = Basis(Quaternion(Vector3.DOWN, (f[1] - f[0]).normalized()))


func _rogo() -> void:
	var s := MeshInstance3D.new(); s.mesh = Effetti._q(1.5); s.rotation.x = -PI / 2; s.position = ROGO + Vector3(0, 0.03, 0); s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var b := StandardMaterial3D.new(); b.albedo_texture = Effetti.BRUCIATURA; b.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; b.roughness = 1.0; s.material_override = b; add_child(s)
	var m := ShaderMaterial.new(); m.shader = preload("res://effetti/fiamma.gdshader"); m.render_priority = 1   # davanti al suo fumo
	for f in [[Vector3(0, 0, 0), 1.15], [Vector3(-0.35, 0, 0.22), 0.75], [Vector3(0.32, 0, 0.28), 0.65]]:
		var n := MeshInstance3D.new(); n.mesh = Effetti._q(); n.material_override = m; n.position = ROGO + f[0]; n.scale = Vector3.ONE * f[1]; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.extra_cull_margin = 1.0; add_child(n)
	_fuoco = OmniLight3D.new(); _fuoco.light_color = Color(1.0, 0.45, 0.14); _fuoco.omni_range = 5.0; _fuoco.omni_attenuation = 1.2; _fuoco.light_specular = 0.08; _fuoco.position = ROGO + Vector3(0.2, 0.9, 0.3); add_child(_fuoco)
	_sciame(AABB(ROGO + Vector3(-0.3, 0.95, -0.3), Vector3(0.6, 0.1, 0.4)), 14, Effetti.FUMO, {tinta = Color(0.27, 0.25, 0.26, 0.75), luce = 0.0, vita = 5.5, deriva = Vector3(-1.1, 3.4, -1.3), ondeggia = 0.12, crescita = Vector2(0.5, 1.9)}, Vector2(0.7, 1.1))
	_sciame(AABB(ROGO + Vector3(-0.3, 0.1, -0.1), Vector3(0.6, 0.2, 0.5)), 16, Effetti.ALONE, {tinta = Color(1.0, 0.42, 0.10, 1.0), forza = 3.0, vita = 2.6, deriva = Vector3(-0.5, 2.3, -0.5), ondeggia = 0.2}, Vector2(0.04, 0.08))


func _spie() -> void:
	var b := BoxMesh.new(); b.size = Vector3(0.012, 0.014, 0.022); var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.use_custom_data = true; mm.mesh = b; mm.instance_count = 3 * 10 * 2
	var i := 0
	for z in [7.5, 8.5, 9.5]: for riga in 10: for col in 2:
		mm.set_instance_transform(i, _posto_spia(i))
		mm.set_instance_color(i, [Color(0.02, 1, 0.2), Color(0.02, 1, 0.2), Color(0.02, 1, 0.2), Color(1, 0.35, 0.02)][_caso.randi() % 4]); mm.set_instance_custom_data(i, Color(_caso.randf_range(0.3, 0.75), 0, _caso.randf_range(1.0, 3.0), _caso.randf())); i += 1
	var m := ShaderMaterial.new(); m.shader = preload("res://effetti/spie.gdshader"); _nodo(mm, m); _spie_mm = mm


## Un riparo rotto che faceva luce: il faro crollato si spegne, le spie del server colpito pure.
func _guasta(nome: String, dove: Vector3, giu: bool) -> void:
	if nome == "p_server_m":
		var k := clampi(floori(dove.z) - 7, 0, 2); for i in range(k * 20, k * 20 + 20): _spie_mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
		if giu: _armadi -= 1; _forza("server", _armadi / 3.0)
	elif nome == "p_lampione_m" and giu: _lampione.visible = false; _coni[-1].visible = false
	elif nome == "p_faro_m" and giu:
		for i in FARI.size(): if FARI[i][0].distance_to(dove + Vector3(0, 1.3, 0)) < 0.6: _coni[i].visible = false; for l in _fari_luce: if l.position.distance_to(FARI[i][0]) < 0.1: l.visible = false


## Un colpo sul muso del camion o uno scoppio vicino: i fari si spengono e restano spenti.
func _camion(dove: Vector3, entro: float) -> void:
	if _fari_camion.visible and Mappa.FARI_CAMION.distance_to(dove) < entro: _fari_camion.visible = false; _coni[-2].visible = false; _coni[-3].visible = false


func _ripara() -> void:
	_lampione.visible = true; _fari_camion.visible = true
	_armadi = 3; _forza("server", 1.0); for i in 60: _spie_mm.set_instance_transform(i, _posto_spia(i))
	for c in _coni: c.visible = true
	for l in _fari_luce: l.visible = true


static func _posto_spia(i: int) -> Transform3D: return Transform3D(Basis(), Vector3(22.15, 0.2 + (i % 20) / 2 * 0.1, 7.56 + i / 20 + (i % 2) * 0.05))


func _fai_scintille() -> CPUParticles3D:
	var p := CPUParticles3D.new(); p.emitting = false; p.one_shot = true; p.explosiveness = 0.8; p.amount = 22; p.lifetime = 0.95; p.lifetime_randomness = 0.4; p.mesh = Effetti._cubo(Vector3(0.018, 0.018, 0.07)); p.material_override = Pedina.glow(Color(1, 0.72, 0.32), 3.0); p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.direction = Vector3.DOWN; p.spread = 70; p.initial_velocity_min = 0.6; p.initial_velocity_max = 2.2; p.gravity = Vector3(0, -6.5, 0); p.scale_amount_min = 0.5; p.scale_amount_max = 1.1; p.scale_amount_curve = Effetti._curva(1.0, 0.1); p.position = GUASTA; add_child(p); return p
