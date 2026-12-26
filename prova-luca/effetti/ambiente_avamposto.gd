class_name AmbienteAvamposto
extends Node3D
## La notte attorno alla fattoria: nebbia bassa nel campo, polvere sotto le lampade, fumo del generatore e della cucina, falene, fasci dei riflettori.
## Ogni tanto il generatore perde un colpo e tutte le lampade calano insieme per un attimo. Si spegne da Impostazioni, voce Atmosfera.
## GIORNO E NOTTE (Nicholas, 26/12/2026): di giorno si costruiscono le difese, di notte si combatte. La luce segue da sola battle.preparazione(), anche con l'atmosfera spenta; se la partita non ce l'ha, resta notte.

const CAMINO := Vector3(8.8, 4.08, 10.32)
const SCARICO := Vector3(17.86, 2.34, 10.28)

const TRAMONTO := 5.0         # secondi per passare dal giorno alla notte, e all'alba

var giorno := 0.0             # 1 giorno pieno, 0 notte: a meta strada il sole e sull'orizzonte
var meta := 0.0               # dove sta andando
var cali := 0                 # quante volte la luce e calata, per le prove
var _luci: Array = []         # [luce, forza di partenza, sfasamento]
var _mano := Ambiente.new()   # solo per i suoi disegni, come nella Favela
var _mappa: MappaAvamposto
var _aria: Environment
var _sole: DirectionalLight3D
var _fasci: Array[ShaderMaterial] = []
var _falene: Array[Node3D] = []
var _partita := false         # gia visto in che fase si comincia
var _t := 0.0
var _tra := 16.0
var _dal := -1.0
var _caso := RandomNumberGenerator.new()


func prepara(m: Mappa) -> void:
	add_to_group("atmosfera"); _caso.randomize(); add_child(_mano); _mano.set_process(false)
	for l: Light3D in m.find_children("*", "OmniLight3D", true, false): _luci.append([l, l.light_energy, _caso.randf() * TAU])
	_mappa = m
	for n in m.get_children():
		if n is WorldEnvironment: _aria = n.environment
		elif n is DirectionalLight3D: _sole = n
	var d := DettagliAvamposto.new(); m.add_child(d); d.prepara(m)   # sulla mappa: restano anche con l'atmosfera spenta
	var e: Effetti = get_parent().get("effetti")
	if e != null: e.danni = Danni.new(); m.add_child(e.danni); e.danni.prepara(m); e.danni.rottami.gente = func() -> Array: return get_parent().get("pieces")
	# nebbia bassa fuori dalle mura: sottile, non nasconde nessuno
	var nebbia := {tinta = Color(0.55, 0.62, 0.74, 0.10), luce = 0.0, vita = 16.0, deriva = Vector3(1.4, 0.10, 0.4), ondeggia = 0.3, crescita = Vector2(0.8, 1.5)}
	for q in [[AABB(Vector3(-0.4, 1.32, -0.2), Vector3(26, 0.2, 1.6)), 16], [AABB(Vector3(-0.4, 1.32, 18.4), Vector3(26, 0.2, 1.4)), 16], [AABB(Vector3(-0.4, 1.32, 2), Vector3(1.6, 0.2, 16)), 9], [AABB(Vector3(26.0, 1.32, 2), Vector3(1.4, 0.2, 16)), 9], [AABB(Vector3(22.2, 0.75, 6), Vector3(2.0, 0.2, 7)), 7]]: _mano._sciame(q[0], q[1], Effetti.FUMO, nebbia, Vector2(0.9, 1.6))
	# polvere e falene nella luce calda
	for q in [AABB(Vector3(6.3, 1.5, 10.2), Vector3(7.4, 1.2, 3.6)), AABB(Vector3(6.3, 2.7, 6.3), Vector3(7.4, 1.2, 3.4)), AABB(Vector3(14.3, 1.5, 2.3), Vector3(7.4, 1.9, 3.5)), AABB(Vector3(14.4, 1.5, 6.4), Vector3(7.2, 1.4, 7.0))]: _mano._sciame(q, 42, Effetti.ALONE, {tinta = Color(1.0, 0.80, 0.52, 0.42), vita = 11.0, deriva = Vector3(0.35, -0.25, 0.2), ondeggia = 0.22}, Vector2(0.025, 0.055))
	for i in [0, 3, 5, 9, 11]: var p: Vector3 = DettagliAvamposto.LUCI[i][0]; _mano._sciame(AABB(p - Vector3(0.18, 0.16, 0.18), Vector3(0.36, 0.26, 0.36)), 5, Effetti.ALONE, {tinta = Color(1.0, 0.88, 0.66, 0.85), vita = 2.4, deriva = Vector3(0.05, 0.04, -0.05), ondeggia = 0.24}, Vector2(0.022, 0.036)); _falene.append(_mano.get_child(-1))
	_mano._sciame(AABB(CAMINO - Vector3(0.04, 0, 0.04), Vector3(0.08, 0.05, 0.08)), 10, Effetti.FUMO, {tinta = Color(0.50, 0.50, 0.53, 0.28), luce = 0.0, vita = 6.0, deriva = Vector3(1.0, 2.4, -0.5), ondeggia = 0.12, crescita = Vector2(0.4, 1.7)}, Vector2(0.35, 0.6))
	_mano._sciame(AABB(CAMINO - Vector3(0.03, 0, 0.03), Vector3(0.06, 0.05, 0.06)), 6, Effetti.ALONE, {tinta = Color(1.0, 0.45, 0.12, 0.9), vita = 2.0, deriva = Vector3(0.3, 1.0, -0.1), ondeggia = 0.12}, Vector2(0.02, 0.04))
	_mano._sciame(AABB(SCARICO, Vector3(0.03, 0, 0.03)), 8, Effetti.FUMO, {tinta = Color(0.30, 0.30, 0.32, 0.34), luce = 0.0, vita = 3.2, deriva = Vector3(0.4, 1.3, -0.2), ondeggia = 0.08, crescita = Vector2(0.3, 1.3)}, Vector2(0.25, 0.45))
	for r in MappaAvamposto.RIFLETTORI: _fascio(r[0], r[1])
	aggiorna()


## Il fascio del riflettore: solo i primi metri, poi si perde nell'aria.
func _fascio(da: Vector3, a: Vector3) -> void:
	var v := (a - da).normalized(); var lungo := 5.0; var c := CylinderMesh.new(); c.top_radius = 0.20; c.bottom_radius = 1.0; c.height = lungo; c.radial_segments = 28; c.rings = 1; c.cap_top = false; c.cap_bottom = false
	var mat := ShaderMaterial.new(); mat.shader = preload("res://effetti/cono.gdshader"); mat.set_shader_parameter("forza", 0.13)
	var n := MeshInstance3D.new(); n.mesh = c; n.material_override = mat; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(n); _fasci.append(mat); n.position = da + v * lungo / 2; n.basis = Basis(Quaternion(Vector3.DOWN, v))


func aggiorna() -> void:
	visible = Ambiente.attiva; _dal = -1.0; _luce()


## Dal giorno alla notte e ritorno. subito: senza passaggio.
func fase(di_giorno: bool, subito := false) -> void:
	meta = 1.0 if di_giorno else 0.0
	if _mappa != null: _mappa.scoperta = di_giorno
	if subito: giorno = meta; _luce()


func _segui() -> void:
	var b: Variant = get_parent().get("battle") if get_parent() != null else null
	if b == null or not (b as Object).has_method("preparazione"): return
	var pausa: bool = b.preparazione()
	if not _partita: _partita = true; fase(pausa, true); return
	if b.is_over or pausa == (meta > 0.5): return
	fase(pausa); var a := get_node_or_null("/root/AudioGioco") if is_inside_tree() else null
	if a: a.suona("amb_corvo" if pausa else "amb_sirena_lontana", Vector3.INF, Vector3.INF, -6.0)


## Giorno coperto e freddo (Nicholas, 26/12/2026: piu cupa), tramonto arancione, poi luna fredda e lampade accese.
func _luce(calo := 1.0) -> void:
	var buio := 1.0 - smoothstep(0.35, 0.80, giorno); var acceso := buio
	for l in _luci: l[0].visible = buio > 0.0; l[0].light_energy = l[1] * acceso * (calo * (1.0 + 0.03 * sin(_t * 2.1 + l[2])) if Ambiente.attiva else 1.0)
	for f in _fasci: f.set_shader_parameter("forza", 0.13 * buio)
	for f in _falene: f.visible = buio > 0.5
	if _sole == null or _aria == null: return
	if giorno >= 0.5:
		var k := (giorno - 0.5) * 2.0; _sole.rotation_degrees = Vector3(lerpf(-9.0, -50.0, k), lerpf(-62.0, -34.0, k), 0); _sole.light_color = Color(1.0, 0.46, 0.20).lerp(Color(0.92, 0.94, 0.94), smoothstep(0.1, 0.8, k)); _sole.light_energy = 1.25 * smoothstep(0.0, 0.4, k)
	else: _sole.rotation_degrees = Vector3(-50, 40, 0); _sole.light_color = Color(0.66, 0.75, 1.0); _sole.light_energy = 0.95 * smoothstep(0.5, 0.0, giorno)
	var alba := 1.0 - absf(giorno - 0.5) * 2.0
	_aria.ambient_light_color = Color(0.50, 0.55, 0.70).lerp(Color(0.60, 0.67, 0.74), giorno).lerp(Color(0.80, 0.56, 0.52), alba * 0.7); _aria.ambient_light_energy = lerpf(0.40, 0.52, giorno) + 0.12 * alba


func _process(dt: float) -> void:
	_t += dt; _segui(); var calo := 1.0
	if not is_equal_approx(giorno, meta): giorno = move_toward(giorno, meta, dt / TRAMONTO)
	elif not Ambiente.attiva: return
	if Ambiente.attiva and giorno < 0.3:
		if _dal >= 0.0: _dal += dt; calo = 1.0 - 0.38 * absf(sin(_dal * 13.0)) * (1.0 - _dal / 0.7); if _dal > 0.7: _dal = -1.0
		_tra -= dt
		if _tra <= 0.0: _tra = _caso.randf_range(18.0, 40.0); _dal = 0.0; cali += 1
	_luce(calo)
