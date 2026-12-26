class_name AmbientePresidio
extends Node3D
## La notte al Presidio: il falo, il faro che gira dalla torre, nebbia bassa sulla strada, razzi rossi a terra, luci che cedono in farmacia e giu nella metropolitana.
## Si spegne da Impostazioni, voce Atmosfera: restano la mappa, le lampade ferme e i segni per terra.

const FARO := Vector3(18.0, 4.55, 2.0)
const RAZZI := [5, 7, 8, 9]                # quali di MappaPresidio.LUCI sfrigolano: il campo no (0 e il falo)
var _luci: Array = []                      # [luce, forza di partenza, sfasamento]
var _mano := Ambiente.new()                # solo per i suoi disegni, come all'Avamposto
var _faro := Node3D.new()
var _t := 0.0
var _caso := RandomNumberGenerator.new()


func prepara(m: Mappa) -> void:
	add_to_group("atmosfera"); _caso.randomize(); add_child(_mano); _mano.set_process(false)
	for l: OmniLight3D in m.find_children("*", "OmniLight3D", true, false): _luci.append([l, l.light_energy, _caso.randf() * TAU])
	var d := DettagliPresidio.new(); m.add_child(d); d.prepara(m)   # sulla mappa: restano anche con l'atmosfera spenta
	var e: Effetti = get_parent().get("effetti")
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
	_cono(); aggiorna()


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


func aggiorna() -> void:
	visible = Ambiente.attiva
	if not Ambiente.attiva: for l in _luci: l[0].light_energy = l[1]


func _process(dt: float) -> void:
	if not Ambiente.attiva: return
	_t += dt; _faro.rotation.y = 0.75 * sin(_t * 0.16) - 0.1
	for i in _luci.size():
		var l: Array = _luci[i]; var k := 1.0 + 0.03 * sin(_t * 2.1 + l[2])
		if i in [0, 5]: k = 0.90 + 0.10 * sin(_t * 9.0 + l[2]) + 0.09 * sin(_t * 23.0 + l[2])                              # il falo, e un fornello acceso nell'autobus
		elif i in RAZZI: k = 0.86 + 0.20 * absf(sin(_t * 13.0 + l[2])) * absf(sin(_t * 5.3))                               # i razzi
		elif i in [10, 13]: var q := fposmod(_t * 0.11 + l[2], 1.0); k = 1.0 if q > 0.07 or sin(_t * 47.0) > 0.0 else 0.35   # i neon che cedono
		l[0].light_energy = l[1] * k
