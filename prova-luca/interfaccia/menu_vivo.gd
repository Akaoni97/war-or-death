class_name MenuVivo
extends Node3D
## Menu 3D vivo nel Magazzino (Nicholas, 23/12/2026): il diorama vero della
## prima mappa dietro le placche, camera cinematografica lenta, i 5 operatori
## in pattuglia/copertura/mira, polvere nell'aria, luci che respirano e
## insegna radio viva. La mappa e riusata in lettura: nessun file di mappa
## viene toccato. Tutto leggero: una mappa, 5 pedine, poche particelle.

var mappa := Mappa.new()
var cam := Camera3D.new()
var operatori: Array[Pedina] = []
var _t := 0.0
var _luce_radio: OmniLight3D
var _led: MeshInstance3D
var _insegna: Label3D

## Rotte di pattuglia dentro il magazzino e nel cortile: celle libere.
const ROTTE := [
	[Vector2i(8, 8), Vector2i(9, 8), Vector2i(10, 8), Vector2i(10, 9), Vector2i(10, 10), Vector2i(9, 10), Vector2i(8, 10), Vector2i(8, 9)],
	[Vector2i(14, 10), Vector2i(15, 10), Vector2i(15, 9), Vector2i(15, 8), Vector2i(14, 8), Vector2i(14, 9)],
	[Vector2i(4, 8), Vector2i(4, 7), Vector2i(4, 6), Vector2i(4, 7)],
	[Vector2i(12, 6), Vector2i(12, 7)],
	[Vector2i(11, 11), Vector2i(12, 11), Vector2i(13, 11), Vector2i(12, 11)],
]
const POSE := ["ready", "aim", "ready", "kneel", "ready"]


func _ready() -> void:
	mappa.build_rules()
	add_child(mappa)
	mappa.build_view()
	# Tutta la mappa visibile: niente nebbia di guerra nel menu.
	var tutti: Array[Vector2i] = []
	for y in mappa.dimensione.y:
		for x in mappa.dimensione.x:
			tutti.append(Vector2i(x, y))
	mappa.set_seen(tutti, true)
	cam.fov = 34.0
	add_child(cam)
	_operatori()
	_polvere()
	_radio()
	_inquadra(0.0)


func _operatori() -> void:
	var mat := mappa.make_material(Mappa.BLUE, 0.20)
	for i in 5:
		var u := Unit.new(i, 0, i, ROTTE[i][0])
		var p := Pedina.new()
		add_child(p)
		p.setup(u, mat, Mappa.BLUE)
		p.pose(POSE[i])
		operatori.append(p)
		_pattuglia(p, i)


## Pattuglia senza fine: un passo alla volta lungo la rotta, pausa in posa.
func _pattuglia(p: Pedina, i: int) -> void:
	var rotta: Array = ROTTE[i]
	var k := 0
	while is_inside_tree() and is_instance_valid(p):
		await get_tree().create_timer(0.55 + 0.35 * i).timeout
		if not is_inside_tree():
			return
		k = (k + 1) % rotta.size()
		p.pose("ready")
		await p.step(rotta[k], true)
		if POSE[i] != "ready" and k % 2 == 0:
			p.face(Vector2i(1, 0))
			p.pose(POSE[i])
			await get_tree().create_timer(1.6).timeout


func _polvere() -> void:
	var q := GPUParticles3D.new()
	q.amount = 220
	q.lifetime = 7.0
	q.preprocess = 7.0
	q.position = Vector3(12, 1.6, 9)
	var m := ParticleProcessMaterial.new()
	m.direction = Vector3(0.25, -0.06, 0.1)
	m.spread = 35.0
	m.initial_velocity_min = 0.05
	m.initial_velocity_max = 0.22
	m.gravity = Vector3(0, -0.015, 0)
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(10, 1.5, 7)
	m.scale_min = 0.6
	m.scale_max = 1.6
	m.color = Color(1.0, 0.82, 0.58, 0.35)
	q.process_material = m
	var quad := QuadMesh.new()
	quad.size = Vector2(0.035, 0.035)
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.albedo_color = Color(1.0, 0.82, 0.58, 0.35)
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	quad.material = sm
	q.draw_pass_1 = quad
	add_child(q)


## Radio viva sul generatore: LED che pulsa e insegna ambra che respira.
func _radio() -> void:
	_luce_radio = OmniLight3D.new()
	_luce_radio.position = Vector3(1.5, 1.15, 12.5)
	_luce_radio.light_color = Color(1.0, 0.45, 0.15)
	_luce_radio.light_energy = 1.2
	_luce_radio.omni_range = 3.2
	add_child(_luce_radio)
	_led = MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.055
	s.height = 0.11
	_led.mesh = s
	_led.position = _luce_radio.position
	_led.material_override = Pedina.glow(Color(1.0, 0.35, 0.1), 2.2)
	add_child(_led)
	_insegna = Label3D.new()
	_insegna.text = "MAGAZZINO  ·  SETTORE 7"
	_insegna.font_size = 64
	_insegna.pixel_size = 0.006
	_insegna.position = Vector3(11.5, 2.35, 2.85)
	_insegna.modulate = Color(1.0, 0.66, 0.28)
	_insegna.outline_size = 8
	_insegna.outline_modulate = Color(0.05, 0.03, 0.01, 0.9)
	_insegna.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	add_child(_insegna)


func _process(dt: float) -> void:
	_t += dt
	_inquadra(_t)
	var pulso := 0.5 + 0.5 * sin(_t * 2.4)
	_luce_radio.light_energy = 0.55 + 1.15 * pulso
	_led.scale = Vector3.ONE * (0.85 + 0.35 * pulso)
	_insegna.modulate.a = 0.78 + 0.22 * sin(_t * 1.3)


## Camera cinematografica: orbita lenta e dolly leggero sul magazzino,
## inquadratura spostata a destra per lasciare aria alle placche.
func _inquadra(t: float) -> void:
	var centro := Vector3(13.8 + sin(t * 0.07) * 1.1, 0.4, 9.0 + cos(t * 0.055) * 0.7)
	var yaw := deg_to_rad(-34.0 + sin(t * 0.09) * 7.0)
	var pitch := deg_to_rad(38.0 + sin(t * 0.06 + 1.2) * 3.5)
	var dist := 21.5 + sin(t * 0.045) * 1.6
	var d := Vector3(0, 0, 1).rotated(Vector3.RIGHT, -pitch).rotated(Vector3.UP, yaw)
	cam.position = centro + d * dist
	cam.basis = Basis.looking_at(-d)
