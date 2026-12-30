class_name AmbienteRapina
extends Node3D
## L'allarme dei colpi del Bottino senza caveau (Negozietto, Supercolpo): luci rosse che girano piano, mai a scatti, dove dice la mappa (rosse()). Al Negozietto anche foschia in strada e polvere in negozio.
## L'atmosfera si spegne da Impostazioni; le luci dell'allarme restano, perche dicono cosa sta succedendo. Per la Banca: AmbienteBanca.

var _mano := Ambiente.new()
var _fumi := Node3D.new()
var _t := 0.0
var _allarme := 0.0
var _suona := false
var _rosse: Array[OmniLight3D] = []
var _aloni: Array[StandardMaterial3D] = []


func prepara(m: Mappa) -> void:
	add_to_group("atmosfera"); add_child(_fumi); _mano.ready.connect(func() -> void: _mano.set_process(false)); _fumi.add_child(_mano); _mano.set_process(false)
	for p: Vector3 in m.call("rosse"):
		var l := OmniLight3D.new(); l.light_color = AmbienteBanca.ROSSO; l.omni_range = 5.0; l.omni_attenuation = 1.1; l.light_specular = 0.1; l.light_energy = 0.0; l.position = p; l.visible = false; add_child(l); _rosse.append(l)
		var s := StandardMaterial3D.new(); s.albedo_texture = Effetti.ALONE; s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; s.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; s.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED; s.albedo_color = Color.BLACK
		var n := MeshInstance3D.new(); n.mesh = Effetti._q(1.0); n.material_override = s; n.position = p; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(n); _aloni.append(s)
	if m is MappaNegozietto:      # il Supermercato ha gia il suo ambiente
		var e: Effetti = get_parent().get("effetti"); var y := MappaCampagna.G
		if e != null: e.danni = Danni.new(); m.add_child(e.danni); e.danni.prepara(m); e.danni.rottami.gente = func() -> Array: return get_parent().get("pieces")
		if e != null:
			var negozio := preload("res://effetti/negozio_be080.gd").new()
			e.danni.add_child(negozio)
			negozio.prepara(m,e.danni)
		var foschia := {tinta = Color(0.55, 0.64, 0.76, 0.08), luce = 0.0, vita = 16.0, deriva = Vector3(1.2, 0.08, 0.3), ondeggia = 0.3, crescita = Vector2(0.8, 1.5)}
		for q in [[Rect2(-0.4, 12.2, 19, 3.4), 14], [Rect2(0, 0.4, 19, 2.0), 9]]: _mano._sciame(AABB(Vector3(q[0].position.x, y + 0.08, q[0].position.y), Vector3(q[0].size.x, 0.2, q[0].size.y)), q[1], Effetti.FUMO, foschia, Vector2(1.2, 2.0))
		_mano._sciame(AABB(Vector3(4.5, y + 0.2, 6.4), Vector3(10.5, 1.2, 4.2)), 40, Effetti.ALONE, {tinta = Color(1.0, 0.86, 0.62, 0.42), vita = 12.0, deriva = Vector3(0.2, -0.1, 0.12), ondeggia = 0.22}, Vector2(0.016, 0.04))
	aggiorna()


func aggiorna() -> void: _fumi.visible = Ambiente.attiva


func allarme(si: bool) -> void:
	_suona = si
	for l in _rosse: l.visible = si
	if not si: _allarme = 0.0; for s in _aloni: s.albedo_color = Color.BLACK


func _process(dt: float) -> void:
	if not _suona: return
	_t += dt; _allarme = minf(_allarme + dt * 0.8, 1.0)
	for i in _rosse.size(): var k := (0.22 + 0.78 * pow(0.5 + 0.5 * sin(_t * TAU / AmbienteBanca.GIRO + i * 2.1), 2.0)) * _allarme; _rosse[i].light_energy = 3.0 * k; _aloni[i].albedo_color = AmbienteBanca.ROSSO * k
