class_name AmbienteIncursione
extends Node3D
## Un po' di vita nel covo: polvere nella luce, la stufa che arde, il generatore che fuma, una lampada che ogni tanto cede. Spento con l'atmosfera (Ambiente.attiva). Solo immagini.

const STUFA := Vector3(11.9, 0.0, -2.2)
const GENERATORE := Vector3(15.6, 0.75, -2.3)

var _mano := Ambiente.new(); var _luci := {}; var _caso := RandomNumberGenerator.new(); var _t := 0.0; var _tra := 6.0; var _dal := -1.0


func prepara(m: Mappa) -> void:
	_caso.randomize(); add_child(_mano); _mano.set_process(false)
	for l: OmniLight3D in m.find_children("*", "OmniLight3D", true, false):
		if l.position.distance_to(STUFA) < 1.4: _luci.fuoco = [l, l.light_energy]
		elif l.position.distance_to(DettagliIncursione.LAMPADE[0][0]) < 1.4: _luci.lampada = [l, l.light_energy]
	for k in 2: _mano._sciame(AABB(Vector3(0.6 + 9.0 * k, 0.6, 0.6), Vector3(7.8, 1.5, 7.8)), 60, Effetti.ALONE, {tinta = Color(0.70, 0.84, 1.0, 0.42) if k == 0 else Color(1.0, 0.82, 0.60, 0.42), vita = 11.0, deriva = Vector3(0.3, -0.3, 0.2), ondeggia = 0.22}, Vector2(0.03, 0.07))
	_mano._sciame(AABB(GENERATORE, Vector3(0.05, 0, 0.05)), 7, Effetti.FUMO, {tinta = Color(0.42, 0.42, 0.44, 0.30), luce = 0.0, vita = 3.6, deriva = Vector3(0.25, 1.2, -0.2), ondeggia = 0.08, crescita = Vector2(0.3, 1.2)}, Vector2(0.3, 0.5))
	_mano._sciame(AABB(STUFA + Vector3(-0.1, 0.65, -0.1), Vector3(0.2, 0.05, 0.2)), 8, Effetti.ALONE, {tinta = Color(1.0, 0.45, 0.12, 0.9), vita = 1.6, deriva = Vector3(0.1, 0.8, 0.05), ondeggia = 0.12}, Vector2(0.02, 0.05))
	_mano.visible = true; _segui()


func _segui() -> void: _mano.visible = Ambiente.attiva


func _process(dt: float) -> void:
	if _mano.visible != Ambiente.attiva: _segui(); for k: String in _luci: _forza(k, 1.0)
	if not Ambiente.attiva: return
	_t += dt; _forza("fuoco", 1.0 + 0.16 * sin(_t * 7.0) + 0.12 * sin(_t * 11.3 + 1.0))
	if _dal >= 0.0:
		_dal += dt; _forza("lampada", Ambiente.tremolio(_dal))
		if _dal > 1.6: _dal = -1.0; _forza("lampada", 1.0); _tra = _caso.randf_range(8.0, 18.0)
	else:
		_tra -= dt
		if _tra <= 0.0: _dal = 0.0


func _forza(k: String, f: float) -> void: if _luci.has(k): _luci[k][0].light_energy = _luci[k][1] * f
