class_name Liquidi
extends MultiMeshInstance3D
## Acqua, benzina e corrente sul pavimento. Solo da vedere: chi lo usa dice le caselle, qui si allargano, si ritirano e fanno scintille.

const FINEZZA := 4             # punti della maschera per casella
const ALTO := 0.022            # sopra il pavimento
const SI_ALLARGA := 2.6        # caselle al secondo, piu o meno
var _mat := ShaderMaterial.new()
var _maschera: Image
var _tex: ImageTexture
var _dim := Vector2i.ZERO
var _vivo: Dictionary[Vector2i, Vector3] = {}      # casella -> quanta acqua, benzina, corrente si vedono adesso
var _voluto: Dictionary[Vector2i, Vector3] = {}
var _tra: Dictionary[Vector2i, float] = {}         # casella -> secondi prima che cominci: si allarga da dove esce
var _luce := OmniLight3D.new()


func prepara(m: Mappa) -> void:
	_dim = m.dimensione; _maschera = Image.create(_dim.x * FINEZZA, _dim.y * FINEZZA, false, Image.FORMAT_RGB8); _tex = ImageTexture.create_from_image(_maschera)
	_mat.shader = preload("res://effetti/liquidi.gdshader"); _mat.set_shader_parameter("maschera", _tex); _mat.set_shader_parameter("fog_map", m.fog_tex); _mat.set_shader_parameter("map_size", Vector2(_dim))
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; var q := PlaneMesh.new(); q.size = Vector2.ONE; mm.mesh = q; multimesh = mm; material_override = _mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; custom_aabb = AABB(Vector3(0, -2, 0), Vector3(_dim.x, 8, _dim.y))
	_luce.light_color = Color(0.45, 0.8, 1.0); _luce.omni_range = 4.5; _luce.light_energy = 0.0; add_child(_luce); set_process(false)


func pulisci() -> void:
	_vivo.clear(); _voluto.clear(); _tra.clear(); _luce.light_energy = 0.0
	if multimesh != null: multimesh.instance_count = 0
	set_process(false)


## da: caselle da cui esce quello che c'e di nuovo. subito: senza allargarsi (partita ripresa, prove).
func mostra(acqua: Array, benzina: Array, corrente: Array, da := [], subito := false) -> void:
	if _maschera == null: return
	var v: Dictionary[Vector2i, Vector3] = {}
	for c: Vector2i in acqua: v[c] = Vector3(1, 0, 1.0 if c in corrente else 0.0)
	for c: Vector2i in benzina: v[c] = v.get(c, Vector3.ZERO) + Vector3(0, 1, 0)
	if v == _voluto and not subito: return
	for c in v: if not _voluto.has(c) and not da.is_empty() and not subito: _tra[c] = da.map(func(q: Vector2i) -> float: return Vector2(q - c).length()).min() / SI_ALLARGA
	_voluto = v
	if subito: _vivo = v.duplicate(); _tra.clear()
	for c in v: if not _vivo.has(c): _vivo[c] = Vector3.ZERO
	_posa(); _dipingi(); set_process(not _vivo.is_empty())


func _posa() -> void:
	multimesh.instance_count = _vivo.size(); var i := 0
	for c in _vivo: multimesh.set_instance_transform(i, Transform3D(Basis(), Mappa.at(c) + Vector3(0, ALTO, 0))); i += 1


func _dipingi() -> void:
	_maschera.fill(Color.BLACK)
	for c in _vivo: var x := _vivo[c]; _maschera.fill_rect(Rect2i(c * FINEZZA, Vector2i.ONE * FINEZZA), Color(x.x, x.y, x.z))
	# un bordo morbido largo mezza casella: si rimpicciolisce e si riallarga
	var p := _maschera.duplicate() as Image; p.resize(_dim.x * 2, _dim.y * 2, Image.INTERPOLATE_BILINEAR); p.resize(_dim.x * FINEZZA, _dim.y * FINEZZA, Image.INTERPOLATE_CUBIC); _tex.update(p)


func _process(dt: float) -> void:
	var mosso := false; var via := false; var centro := Vector3.ZERO; var quante := 0
	for c: Vector2i in _vivo.keys():
		if _tra.has(c): _tra[c] -= dt; if _tra[c] > 0.0: continue
		_tra.erase(c); var a := _vivo[c]; var b: Vector3 = _voluto.get(c, Vector3.ZERO)
		if a != b: a = Vector3(move_toward(a.x, b.x, dt * 2.2), move_toward(a.y, b.y, dt * 2.2), move_toward(a.z, b.z, dt * 5.0)); _vivo[c] = a; mosso = true
		if a == Vector3.ZERO and not _voluto.has(c): _vivo.erase(c); via = true
		elif a.z > 0.5: centro += Mappa.at(c); quante += 1
	if via: _posa()
	if mosso: _dipingi()
	if quante > 0: _luce.position = centro / quante + Vector3(0, 0.5, 0); _luce.light_energy = randf_range(0.4, 2.4) if randf() < 0.5 else _luce.light_energy
	else: _luce.light_energy = 0.0
	if _vivo.is_empty(): set_process(false)
