class_name AmbienteUffici
extends Node3D
## Gli uffici vivi: neon che cede, luce fredda dalle finestre, spie dei server, polvere, fumo dalle macerie, danni che restano. Solo immagini.
## Come Ambiente: si appoggia sopra la mappa, trova le luci dalla posizione, si spegne da Impostazioni, voce Atmosfera.

const FUMI := [Vector3(3.5, 0.45, 3.5), Vector3(20.5, 0.45, 12.5), Vector3(14.6, 0.75, 6.4)]   # macerie e una postazione bruciata
const PER_ARMADIO := 20

var guasti := 0
var _luci := {}               # nome -> [luce, forza di partenza]
var _mano := Ambiente.new()   # solo per i suoi disegni: polvere, fumo, scintille. Fermo e fuori dal gruppo: non e lui l'atmosfera
var _scintille: CPUParticles3D
var _spie: MultiMesh
var _armadi: Array[Vector3] = []   # server: centro a terra
var _spenti := {}
var _t := 0.0
var _tra := 4.0
var _dal := -1.0              # secondi dall'inizio del guasto, sotto zero = va bene
var _caso := RandomNumberGenerator.new()


func prepara(m: Mappa) -> void:
	add_to_group("atmosfera"); _caso.randomize(); add_child(_mano); _mano.set_process(false)
	for l: Light3D in m.find_children("*", "OmniLight3D", true, false):
		for k in [["neon", MappaUffici.NEON[0]], ["server", MappaUffici.SERVER], ["bibite0", MappaUffici.DISTRIBUTORI[0]], ["bibite1", MappaUffici.DISTRIBUTORI[1]]]: if l.position.distance_to(k[1]) < 0.1: _luci[k[0]] = [l, l.light_energy]
	var d := DettagliUffici.new(); m.add_child(d); d.prepara(m)   # sulla mappa: restano anche con l'atmosfera spenta
	for p in m._props(): if p[0] == "p_server_m": _armadi.append(p[1])
	var e: Effetti = get_parent().get("effetti")
	if e != null:
		e.danni = Danni.new(); m.add_child(e.danni); e.danni.prepara(m); e.danni.rottami.gente = func() -> Array: return get_parent().get("pieces")
		e.danni.ceduto.connect(_ceduto); e.danni.intero.connect(_ripara)
	var polvere := {tinta = Color(1.0, 0.86, 0.66, 0.50), vita = 11.0, deriva = Vector3(0.35, -0.35, 0.25), ondeggia = 0.22}
	for r in [[Rect2(4.6, 8.6, 6.8, 6.8), 90], [Rect2(12.6, 0.6, 6.8, 6.8), 80], [Rect2(4.6, 4.5, 6.8, 3.0), 36], [Rect2(12.6, 8.5, 6.8, 3.0), 36], [Rect2(7.0, 0.8, 2.4, 2.4), 40], [Rect2(14.6, 12.8, 2.4, 2.4), 40]]:
		_mano._sciame(AABB(Vector3(r[0].position.x, 0.6, r[0].position.y), Vector3(r[0].size.x, 1.6, r[0].size.y)), r[1], Effetti.ALONE, polvere, Vector2(0.03, 0.08))
	var cono := ShaderMaterial.new(); cono.shader = preload("res://effetti/cono.gdshader"); cono.set_shader_parameter("tinta", Color(0.42, 0.62, 1.0)); cono.set_shader_parameter("forza", 0.16)
	for f in MappaUffici.FINESTRE:   # la luna entra a fasci
		var giu: Vector3 = f[1]; var da := Vector3(clampf(f[0].x, 0.12, 23.88), 0.70, clampf(f[0].z, 0.12, 15.88)); var lungo := da.distance_to(giu); var c := CylinderMesh.new(); c.top_radius = 0.30; c.bottom_radius = 0.72; c.height = lungo; c.radial_segments = 24; c.rings = 1; c.cap_top = false; c.cap_bottom = false
		var n := MeshInstance3D.new(); n.mesh = c; n.material_override = cono; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(n); n.position = (da + giu) / 2; n.basis = Basis(Quaternion(Vector3.DOWN, (giu - da).normalized()))
		_mano._sciame(AABB(da.min(giu) + Vector3(0, 0.2, 0), (da - giu).abs() + Vector3(0.5, 0, 0.5)), 22, Effetti.ALONE, polvere.merged({tinta = Color(0.60, 0.76, 1.0, 0.6)}, true), Vector2(0.03, 0.06))
	for p in FUMI: _mano._sciame(AABB(p - Vector3(0.2, 0, 0.2), Vector3(0.4, 0.05, 0.4)), 8, Effetti.FUMO, {tinta = Color(0.46, 0.46, 0.48, 0.30), luce = 0.0, vita = 5.0, deriva = Vector3(0.25, 1.5, -0.15), ondeggia = 0.10, crescita = Vector2(0.45, 1.6)}, Vector2(0.4, 0.7))
	_fai_spie(); _scintille = _mano._fai_scintille(); _scintille.position = MappaUffici.NEON[0] - Vector3(0, 0.4, 0); aggiorna()


func aggiorna() -> void:
	visible = Ambiente.attiva; set_process(Ambiente.attiva); _dal = -1.0
	for k: String in _luci: _forza(k, 1.0)


func _process(dt: float) -> void:
	_t += dt; _forza("server", (0.90 + 0.10 * sin(_t * 1.7)) * _vivi())
	if _dal >= 0.0:
		_dal += dt; _forza("neon", Ambiente.tremolio(_dal))
		if _dal > 1.6: _dal = -1.0; _forza("neon", 1.0); _tra = _caso.randf_range(7.0, 16.0)
	else:
		_tra -= dt
		if _tra <= 0.0: _dal = 0.0; guasti += 1; _scintille.restart()


func _forza(k: String, f: float) -> void: _luci[k][0].light_energy = _luci[k][1] * f


func _vivi() -> float: return 0.4 + 0.6 * (1.0 - _spenti.size() / float(maxi(1, _armadi.size())))


# --- spie dei server, solo sul lato che guarda la stanza

func _fai_spie() -> void:
	var b := BoxMesh.new(); b.size = Vector3(0.022, 0.014, 0.012); _spie = MultiMesh.new(); _spie.transform_format = MultiMesh.TRANSFORM_3D; _spie.use_colors = true; _spie.use_custom_data = true; _spie.mesh = b; _spie.instance_count = _armadi.size() * PER_ARMADIO
	for i in _spie.instance_count:
		_spie.set_instance_color(i, [Color(0.02, 1, 0.2), Color(0.05, 0.6, 1.0), Color(0.02, 1, 0.2), Color(1, 0.35, 0.02)][_caso.randi() % 4]); _spie.set_instance_custom_data(i, Color(_caso.randf_range(0.3, 0.75), 0, _caso.randf_range(1.0, 3.0), _caso.randf()))
	var m := ShaderMaterial.new(); m.shader = preload("res://effetti/spie.gdshader"); _mano._nodo(_spie, m); _posa_spie()


func _posa_spie() -> void:
	for i in _spie.instance_count:
		var a := i / PER_ARMADIO; var k := i % PER_ARMADIO
		_spie.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO) if _spenti.has(a) else Transform3D(Basis(), _armadi[a] + Vector3(0.10 + 0.05 * (k % 2), 0.15 + 0.105 * (k / 2), 0.325)))


## Quello che si rompe si spegne: vetrina del distributore, spie del server.
func _ceduto(nome: String, dove: Vector3, giu: bool) -> void:
	if nome == "p_distributore_m": for i in 2: if MappaUffici.DISTRIBUTORI[i].distance_to(dove) < 1.6: _luci["bibite%d" % i][0].visible = not giu; _forza("bibite%d" % i, 0.35)
	if nome == "p_server_m": for i in _armadi.size(): if _armadi[i].distance_to(dove) < 0.4: _spenti[i] = true; _posa_spie()


func _ripara() -> void:
	_spenti.clear(); _posa_spie(); for i in 2: _luci["bibite%d" % i][0].visible = true; _forza("bibite%d" % i, 1.0)
