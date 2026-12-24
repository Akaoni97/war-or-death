class_name AmbienteTrincee
extends Node3D
## Il passo di montagna vivo: neve che scende, foschia nel burrone, fumo delle stufe dei bunker, lanterne che respirano. Ogni tanto un colpo d'artiglieria lontano fa cadere terra dalle pareti. Solo immagini e suoni.
## Come AmbienteFavela: sopra la mappa, si spegne da Impostazioni, voce Atmosfera.

const STUFA := Vector3(8.62, 3.94, 0.42)

var tremori := 0              # quanti colpi lontani si sono sentiti
var _luci: Array = []         # [luce, forza di partenza, sfasamento]
var _mano := Ambiente.new()   # solo per i suoi disegni, come nella Favela
var _terra := CPUParticles3D.new()
var _in_gioco := false        # nella scelta della mappa niente colpi
var _t := 0.0
var _tra := 14.0
var _dopo := -1.0             # il suono arriva prima, la terra cade un attimo dopo
var _caso := RandomNumberGenerator.new()


func prepara(m: Mappa) -> void:
	add_to_group("atmosfera"); _caso.randomize(); add_child(_mano); _mano.set_process(false)
	for l: Light3D in m.find_children("*", "OmniLight3D", true, false): _luci.append([l, l.light_energy, _caso.randf() * TAU])
	var d := DettagliTrincee.new(); m.add_child(d); d.prepara(m)   # sulla mappa: restano anche con l'atmosfera spenta
	var e: Effetti = get_parent().get("effetti"); _in_gioco = e != null
	if e != null: e.danni = Danni.new(); m.add_child(e.danni); e.danni.prepara(m); e.danni.rottami.gente = func() -> Array: return get_parent().get("pieces")
	var neve := {tinta = Color(0.86, 0.91, 1.0, 0.85), vita = 6.5, deriva = Vector3(1.6, -4.2, 0.9), ondeggia = 0.22}
	for x in 3: _mano._sciame(AABB(Vector3(x * 8.0 - 0.6, 3.6, -0.6), Vector3(8.0, 2.2, 16.0)), 130, Effetti.ALONE, neve, Vector2(0.030, 0.062))
	_mano._sciame(AABB(Vector3(11.1, 0.25, 0.8), Vector3(1.8, 0.35, 14.4)), 16, Effetti.FUMO, {tinta = Color(0.62, 0.70, 0.80, 0.13), luce = 0.0, vita = 14.0, deriva = Vector3(0.2, 0.15, 1.6), ondeggia = 0.25, crescita = Vector2(0.8, 1.3)}, Vector2(1.1, 1.9))
	for p in [STUFA, Vector3(24 - STUFA.x, STUFA.y, 16 - STUFA.z)]: _mano._sciame(AABB(p - Vector3(0.04, 0, 0.04), Vector3(0.08, 0.05, 0.08)), 9, Effetti.FUMO, {tinta = Color(0.52, 0.53, 0.56, 0.30), luce = 0.0, vita = 6.0, deriva = Vector3(1.1, 1.5, 0.5), ondeggia = 0.10, crescita = Vector2(0.3, 1.7)}, Vector2(0.28, 0.5))
	_frana(m); aggiorna()


func aggiorna() -> void:
	visible = Ambiente.attiva; set_process(Ambiente.attiva); _dopo = -1.0
	for l in _luci: l[0].light_energy = l[1]


func _process(dt: float) -> void:
	_t += dt
	for l in _luci: l[0].light_energy = l[1] * (1.0 + 0.05 * sin(_t * 2.3 + l[2]) + 0.04 * sin(_t * 5.1 + l[2] * 3.0))   # fiamma a olio: respira, non lampeggia
	if _dopo >= 0.0:
		_dopo -= dt
		if _dopo < 0.0: _terra.restart()
	if not _in_gioco: return
	_tra -= dt
	if _tra <= 0.0: colpo_lontano()


func colpo_lontano() -> void:
	tremori += 1; _tra = _caso.randf_range(28.0, 55.0); _dopo = 0.45
	var a := get_node_or_null("/root/AudioGioco"); if a: a.suona("amb_artiglieria_lontana", Vector3.INF, Vector3.INF, -5.0, 0.08)


## La terra che si stacca dal ciglio delle trincee.
func _frana(m: MappaTrincee) -> void:
	var punti := PackedVector3Array()
	for c: Vector2i in m.board.quote: if m.in_trincea(c): for d in Board.DIRS: if m.board.quota(c + d) > m.board.quota(c): for k in 3: punti.append(Mappa.at(c) + Vector3(d.x, 0, d.y) * 0.43 + Vector3(absf(d.y), 0, absf(d.x)) * _caso.randf_range(-0.48, 0.48) + Vector3(0, 0.60, 0))
	_terra.emitting = false; _terra.one_shot = true; _terra.amount = 110; _terra.lifetime = 0.9; _terra.explosiveness = 0.55; _terra.emission_shape = CPUParticles3D.EMISSION_SHAPE_POINTS; _terra.emission_points = punti
	_terra.direction = Vector3.DOWN; _terra.spread = 25.0; _terra.initial_velocity_min = 0.1; _terra.initial_velocity_max = 0.5; _terra.gravity = Vector3(0, -3.2, 0); _terra.scale_amount_min = 0.5; _terra.scale_amount_max = 1.3
	var b := BoxMesh.new(); b.size = Vector3(0.026, 0.020, 0.024); var t := StandardMaterial3D.new(); t.albedo_color = Color(0.21, 0.155, 0.11); t.roughness = 1.0; b.material = t; _terra.mesh = b; _terra.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(_terra)
