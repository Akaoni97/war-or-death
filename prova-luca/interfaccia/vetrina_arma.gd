class_name VetrinaArma
extends SubViewportContainer
## Un'arma da sola, in 3D, che gira piano: il modello e il materiale della partita, senza i guanti. La usa la finestra dell'arma appena sbloccata (sblocco.gd).
## Si disegna solo mentre la si vede. spara() la fa scalciare, con la vampa e i bossoli veri (effetti/effetti.gd).

const DA := Vector3(-1, 0.13, 0.10)    # da dove si guarda: la canna punta a destra, come nelle immagini dell'ARMERIA
const VISTA := 16.0
const CAMPO := 1.28                    # metri inquadrati in larghezza: le armi corte s'ingrandiscono, cosi vampa e fumo restano in proporzione
const GIRO := 0.42                     # quanto dondola, in radianti
const ARRIVO := 1.15                   # secondi per arrivare girando
const VAMPA := 0.42                    # qui l'arma e piu vicina che nell'ARMERIA

var nome := ""
var _scena := SubViewport.new()
var _perno := Node3D.new()             # l'arma gira intorno al suo centro
var _ossa := Skeleton3D.new()
var _arma := MeshInstance3D.new()
var _cam := Camera3D.new()
var _effetti: EffettiVetrina
var _centro := Vector3.ZERO
var _punti := PackedVector3Array()
var _grande := 1.0
var _ora := 0.0
var _colpo := 0.0                      # il rinculo che resta
var _spara := false


func _ready() -> void:
	stretch = true; mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scena.own_world_3d = true; _scena.transparent_bg = true; _scena.msaa_3d = Viewport.MSAA_4X; add_child(_scena)
	var e := WorldEnvironment.new(); e.environment = Environment.new(); e.environment.background_mode = Environment.BG_COLOR; e.environment.background_color = Color(0, 0, 0, 0); e.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.environment.ambient_light_color = Color(0.72, 0.80, 0.95); e.environment.ambient_light_energy = 0.42; _scena.add_child(e)
	# chiave dall'alto e da davanti, luce fredda da dietro: il ferro nero stacca dal fondo scuro
	for q: Array in [[Vector3(-0.9, 1.5, 0.7), Color(1.0, 0.93, 0.83), 2.0], [Vector3(0.5, 1.2, -0.7), Color(0.55, 0.76, 1.0), 3.4], [Vector3(-0.6, -0.8, -0.3), Color(0.70, 0.80, 1.0), 0.5]]:
		var l := DirectionalLight3D.new(); _scena.add_child(l); l.look_at_from_position(q[0], Vector3.ZERO); l.light_color = q[1]; l.light_energy = q[2]
	_cam.fov = VISTA; _scena.add_child(_cam); _cam.make_current(); _effetti = EffettiVetrina.new(); _effetti.misura = VAMPA; _scena.add_child(_effetti)
	var m := Mappa.new(); var mat := m.make_material(Mappa.BLUE, 0.16); mat.set_shader_parameter("fog_on", 0.0); mat.set_shader_parameter("ossa", 1.0); m.free()
	_scena.add_child(_perno); _perno.add_child(_ossa); var pelle := Skin.new()
	for i in 19: _ossa.add_bone("o%d" % i); pelle.add_bind(i, Transform3D.IDENTITY)
	for i in [Scheletro.MANO_S, Scheletro.MANO_D]: _ossa.set_bone_pose_scale(i, Vector3.ONE * 0.0001)   # via i guanti
	_ossa.add_child(_arma); _arma.material_override = mat; _arma.skin = pelle; _arma.skeleton = _arma.get_path_to(_ossa); _arma.extra_cull_margin = 2.0


## dentro: quanto spazio ha l'arma, al centro. Il resto della vetrina serve a fumo e bossoli.
func mostra(quale: String, dentro: Vector2) -> void:
	nome = quale; _arma.mesh = ArmaInMano.modello(quale); _punti = _arma.mesh.get_meta("punti"); _ora = 0.0; _colpo = 0.0; _spara = false
	# le corte si vedono piu corte, ma non minuscole
	var bb := _arma.mesh.get_aabb(); _centro = bb.get_center(); _centro.x = 0.0; var spazio := lerpf(0.46, 0.96, clampf(inverse_lerp(0.22, 1.10, bb.size.z), 0.0, 1.0))
	_grande = minf(CAMPO * spazio / bb.size.z, CAMPO * dentro.y / dentro.x * 0.88 / bb.size.y)
	_cam.look_at_from_position(DA.normalized() * CAMPO * size.y / dentro.x / (2.0 * tan(deg_to_rad(VISTA / 2.0))), Vector3.ZERO); _posa()


func _process(dt: float) -> void:
	if not is_visible_in_tree() or nome == "": return
	_ora += dt; _colpo = move_toward(_colpo, 0.0, dt * 6.0); _posa()


## Arriva girando su se stessa, poi dondola piano. Il rinculo la spinge indietro e le alza la canna.
func _posa() -> void:
	var a := clampf(_ora / ARRIVO, 0.0, 1.0); a = 1.0 - pow(1.0 - a, 3.0)
	_perno.rotation = Vector3(0, lerpf(-TAU * 0.62, 0.0, a) + GIRO * sin(maxf(0.0, _ora - ARRIVO * 0.6) * 0.75) * a, 0); _perno.scale = Vector3.ONE * _grande * lerpf(0.72, 1.0, a)
	var su := 0.05 * _colpo; _ossa.basis = Basis(Vector3.RIGHT, -su); _ossa.position = -(_ossa.basis * _centro) + Vector3(0, 0.0, -0.035 * _colpo)


func _nel_mondo(p: Vector3) -> Vector3: return _ossa.global_transform * p


func occupata() -> bool: return _spara


## Una raffica nel vuoto. Il suono lo mette chi la chiama.
func spara() -> void:
	if _spara or nome == "": return
	_spara = true; var n := nome; var a: Dictionary = Armeria.ARMI[n]
	for i: int in a.raffica[0]:
		_colpo = minf(1.4, _colpo + 0.55 + 0.35 * a.grosso); _posa()
		_effetti.sparo(_nel_mondo(_punti[ArmaInMano.BOCCA]), _perno.global_basis.z.normalized(), a.grosso, _nel_mondo(_punti[ArmaInMano.ESPELLE]) if a.gesto not in ["tamburo", "doppietta", "pompa", "cecchino"] else Vector3.INF, a.classe == Armeria.Classe.POMPA)
		await get_tree().create_timer(a.raffica[1]).timeout
		if not is_instance_valid(self) or nome != n: return
	_spara = false
