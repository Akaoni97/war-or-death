class_name CassaMilitare
extends MeshInstance3D
## La cassa bassa con l'arma dentro, nella SOPRAVVIVENZA ZOMBIE: scattano i ganci, il coperchio si ribalta, l'arma si solleva dalla gommapiuma. Poi resta aperta e vuota.
## Modelli di strumenti/bottino.py. Cosa c'e dentro lo decide BattagliaBottino.

const PERNO := Vector3(0, 0.219, -0.223)   # la cerniera, dietro: la stessa di strumenti/bottino.py
const APERTO := deg_to_rad(-112.0)
const LETTO := 0.17                        # dove poggia l'arma
const LUNGA := 0.74                        # quanto spazio ha
const SALE := 0.75                         # quanto si alza
static var _pelle: Skin
var coperchio := MeshInstance3D.new()
var arma: Node3D
var aperta := false
var _tw: Tween


static func posa(su: Mappa, c: Vector2i) -> CassaMilitare:
	var q := CassaMilitare.new(); q.mesh = load("res://mappe/modelli/p_cassa_militare_m.res"); q.material_override = su.mats[0]
	q.position = Mappa.at(c); q.rotation_degrees.y = [0, 90, 180, 270][(c.x * 7 + c.y * 3) % 4] + (c.x * 5 + c.y * 11) % 17 - 8; su.add_child(q)   # storta di poco, sempre uguale nella stessa casella
	q.coperchio.mesh = load("res://mappe/modelli/p_cassa_militare_coperchio_m.res"); q.coperchio.material_override = su.mats[0]; q.coperchio.position = PERNO; q.add_child(q.coperchio); return q


## Il coperchio si alza in un colpo e rimbalza un poco.
func apri() -> void:
	aperta = true; _ferma(); _tw = create_tween(); _tw.tween_property(coperchio, "rotation:x", APERTO, 0.38).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## L'arma vera, la stessa della partita: sta nella cassa, sale, gira di mezzo giro e sparisce in mano a chi l'ha presa.
func mostra(nome: String) -> void:
	_via_arma(); arma = modello(nome, material_override); add_child(arma); arma.position = Vector3(0, LETTO, 0); arma.rotation = Vector3(0, PI / 2, PI / 2); var t := arma.create_tween()
	t.tween_property(arma, "position:y", LETTO + SALE, 0.55).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT); t.parallel().tween_property(arma, "rotation:z", 0.0, 0.45).set_trans(Tween.TRANS_SINE)
	var luce := OmniLight3D.new(); luce.light_color = Color(1.0, 0.84, 0.56); luce.light_energy = 1.6; luce.omni_range = 1.6; luce.position = Vector3(0, 0.55, 0.5); arma.tree_exited.connect(luce.queue_free); add_child(luce)
	t.parallel().tween_property(arma, "rotation:y", PI / 2 + PI, 1.15).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT); t.tween_property(arma, "scale", Vector3.ONE * 0.01, 0.16); t.tween_callback(_via_arma)


func subito_aperta() -> void: aperta = true; _ferma(); coperchio.rotation.x = APERTO
func _ferma() -> void: if _tw != null: _tw.kill()
func _via_arma() -> void: if is_instance_valid(arma): arma.queue_free(); arma = null


## Un'arma da sola, senza i guanti, col centro nell'origine.
static func modello(nome: String, mat: Material) -> Node3D:
	var su := Node3D.new(); var ossa := Skeleton3D.new(); su.add_child(ossa); var m := MeshInstance3D.new(); m.mesh = ArmaInMano.modello(nome); var nuova := _pelle == null
	if nuova: _pelle = Skin.new()
	for i in 19:
		ossa.add_bone("o%d" % i)
		if nuova: _pelle.add_bind(i, Transform3D.IDENTITY)
	for i in [Scheletro.MANO_S, Scheletro.MANO_D]: ossa.set_bone_pose_scale(i, Vector3.ONE * 0.0001)
	var suo := mat.duplicate() as ShaderMaterial; suo.set_shader_parameter("ossa", 1.0); suo.set_shader_parameter("fog_on", 0.0); m.material_override = suo; m.skin = _pelle; ossa.add_child(m); m.skeleton = m.get_path_to(ossa); m.extra_cull_margin = 2.0
	var bb := m.mesh.get_aabb(); var k := minf(1.0, LUNGA / bb.size.z); ossa.scale = Vector3.ONE * k; ossa.position = -Vector3(0, bb.get_center().y, bb.get_center().z) * k; return su
