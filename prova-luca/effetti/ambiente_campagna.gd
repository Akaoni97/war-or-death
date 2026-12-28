class_name AmbienteCampagna
extends Node3D
## L'aria di Casa e Strada: nebbia bassa, lucciole in giardino, il bidone che brucia, tombini che fumano, l'insegna del bar che ronza, il lampeggiante dell'ambulanza. Tutto piano: mai lampi veloci.
## Si spegne da Impostazioni, voce Atmosfera: restano la mappa, i dettagli e le lampade ferme.

const BIDONE := Vector3(23.5, MappaCampagna.G + 0.62, 10.5)
const AMBULANZA := Vector3(19.2, MappaCampagna.G + 1.12, 8.9)
var _luci: Array = []                      # [luce, forza di partenza, sfasamento]
var _mano := Ambiente.new()                # solo per i suoi disegni
var _fuoco: OmniLight3D
var _blu: OmniLight3D
var _strada := false
var _t := 0.0
var dettagli: DettagliCampagna

func crollo_cella(cella: Vector2i, verso := Vector2i.ZERO) -> bool:
	return is_instance_valid(dettagli) and dettagli.reazioni.crollo_cella(cella,verso)

func prepara(m: Mappa) -> void:
	add_to_group("atmosfera"); add_child(_mano); _mano.set_process(false); _strada = m is MappaStrada; var y := MappaCampagna.G; var d := Vector2(m.dimensione)
	for l: OmniLight3D in m.find_children("*", "OmniLight3D", true, false): _luci.append([l, l.light_energy, _luci.size() * 1.7])
	var v := DettagliCampagna.new(); m.add_child(v); v.prepara(m)   # sulla mappa: restano anche con l'atmosfera spenta
	dettagli = v
	var e: Effetti = get_parent().get("effetti")
	if e != null: e.danni = Danni.new(); m.add_child(e.danni); e.danni.prepara(m); e.danni.rottami.gente = func() -> Array: return get_parent().get("pieces")
	if e != null:
		v.vento.collega(e.danni)
		v.reazioni.collega(m,e.danni,e._vivo)
	var nebbia := {tinta = Color(0.52, 0.62, 0.74, 0.085), luce = 0.0, vita = 17.0, deriva = Vector3(1.6, 0.08, 0.2), ondeggia = 0.3, crescita = Vector2(0.8, 1.5)}
	for q: Rect2 in ([Rect2(-0.4, 5.2, d.x, 5.4), Rect2(0, 12.2, 8.6, 3.4), Rect2(20.2, 12.2, 7, 3.4)] if _strada else [Rect2(0, 0.4, d.x, 2.2), Rect2(0, 3, 5.4, 9.4), Rect2(18.4, 3, 5, 5), Rect2(0, 13, d.x, 2.6)]):
		_mano._sciame(AABB(Vector3(q.position.x, y + 0.08, q.position.y), Vector3(q.size.x, 0.25, q.size.y)), clampi(int(q.get_area() * 0.16), 5, 18), Effetti.FUMO, nebbia, Vector2(1.2, 2.1))
	for l in m.lampade().slice(0, 3): _mano._sciame(AABB(l[0] - Vector3(0.6, 0.5, 0.6), Vector3(1.2, 0.8, 1.2)), 8, Effetti.ALONE, {tinta = Color(1.0, 0.86, 0.62, 0.8), vita = 5.0, deriva = Vector3(0.15, 0.1, 0.1), ondeggia = 0.25}, Vector2(0.02, 0.045))
	if _strada:
		for t: Vector2 in DettagliCampagna.TOMBINI_C: _mano._sciame(AABB(Vector3(t.x - 0.15, y + 0.05, t.y - 0.15), Vector3(0.3, 0.05, 0.3)), 9, Effetti.FUMO, {tinta = Color(0.56, 0.62, 0.68, 0.20), luce = 0.0, vita = 5.0, deriva = Vector3(0.6, 1.7, -0.3), ondeggia = 0.14, crescita = Vector2(0.5, 1.8)}, Vector2(0.4, 0.8))
		_bidone(); _blu = _luce(AMBULANZA, Color(0.16, 0.38, 1.0), 3.2)
	else:
		for q in [Rect2(0.6, 2.5, 4.6, 9.0), Rect2(19, 0.6, 4, 5.5)]: _mano._sciame(AABB(Vector3(q.position.x, y + 0.25, q.position.y), Vector3(q.size.x, 0.7, q.size.y)), 16, Effetti.ALONE, {tinta = Color(0.72, 1.0, 0.35, 1.0), forza = 2.0, vita = 6.0, deriva = Vector3(0.4, 0.25, 0.3), ondeggia = 0.45}, Vector2(0.03, 0.05))
	aggiorna()


func _luce(p: Vector3, c: Color, raggio: float) -> OmniLight3D: var l := OmniLight3D.new(); l.light_color = c; l.omni_range = raggio; l.omni_attenuation = 1.1; l.light_specular = 0.1; l.position = p; add_child(l); return l


func _bidone() -> void:
	var m := ShaderMaterial.new(); m.shader = preload("res://effetti/fiamma.gdshader"); m.render_priority = 1
	for f in [[Vector3.ZERO, 0.66], [Vector3(-0.12, 0, 0.08), 0.44], [Vector3(0.12, 0, 0.09), 0.40]]: var n := MeshInstance3D.new(); n.mesh = Effetti._q(); n.material_override = m; n.position = BIDONE + f[0] + Vector3(0, 0.22, 0); n.scale = Vector3.ONE * f[1]; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.extra_cull_margin = 1.0; add_child(n)
	_mano._sciame(AABB(BIDONE + Vector3(-0.1, 0.5, -0.1), Vector3(0.2, 0.05, 0.2)), 9, Effetti.FUMO, {tinta = Color(0.36, 0.35, 0.37, 0.24), luce = 0.0, vita = 5.0, deriva = Vector3(0.8, 2.6, -0.6), ondeggia = 0.12, crescita = Vector2(0.5, 2.0)}, Vector2(0.3, 0.6))
	_mano._sciame(AABB(BIDONE + Vector3(-0.12, 0.1, -0.12), Vector3(0.24, 0.1, 0.24)), 12, Effetti.ALONE, {tinta = Color(1.0, 0.45, 0.12, 1.0), forza = 3.0, vita = 2.4, deriva = Vector3(0.3, 1.7, -0.2), ondeggia = 0.18}, Vector2(0.02, 0.045))
	_fuoco = _luce(BIDONE + Vector3(0, 0.5, 0), Color(1.0, 0.50, 0.18), 4.0)


func aggiorna() -> void:
	visible = Ambiente.attiva
	if is_instance_valid(dettagli): dettagli.vento.aggiorna()
	if not Ambiente.attiva: for l in _luci: l[0].light_energy = l[1]


func _process(dt: float) -> void:
	if not Ambiente.attiva: return
	_t += dt
	for i in _luci.size():   # le lampade respirano appena; quella del bar e quella del bagno cedono piano
		var l: Array = _luci[i]; var k := 1.0 + 0.04 * sin(_t * 1.3 + l[2]); if i == (3 if _strada else 4): k = 0.82 + 0.18 * sin(_t * 0.9) * sin(_t * 0.37 + 1.0)
		l[0].light_energy = l[1] * k
	if _fuoco != null: _fuoco.light_energy = 2.0 + 0.16 * sin(_t * 5.1) + 0.12 * sin(_t * 8.3 + 1.0)
	if _blu != null: _blu.light_energy = 0.25 + 1.6 * pow(maxf(0.0, sin(_t * 1.6)), 2.0)
