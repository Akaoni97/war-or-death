class_name MenuVivo
extends Node3D
## Menu 3D vivo nel Magazzino (Nicholas, 23/12/2026): il diorama vero della
## prima mappa dietro le placche, camera cinematografica lenta, polvere
## nell'aria, luci che respirano e insegna radio viva. Gli operatori recitano
## scene di gioco, con la nebbia della partita (scene_menu.gd, richiesta di
## Luca, 24/12/2026). La mappa e riusata in lettura: nessun file di mappa
## viene toccato. Tutto leggero: una mappa, 6 pedine, poche particelle.

var mappa := Mappa.new()
var cam := Camera3D.new()
var scene := SceneMenu.new()
var _t := 0.0
var _luce_radio: OmniLight3D
var _led: MeshInstance3D
var _insegna: Label3D
var _aria: Environment
var _centro := CENTRO          # dove tende la camera: segue la scena, piano

const CENTRO := Vector3(15.0, 0.4, 8.5)
const SPAZIO_RADIO := 2.8       # quanto la scena sta a destra del centro, per lasciare aria alle placche
const ACCESO := 1.35           # esposizione della mappa mentre si recita
const SPENTO := 0.75           # e al buio, tra una scena e l'altra

func _ready() -> void:
	mappa.build_rules()
	add_child(mappa)
	mappa.build_view()
	for n in mappa.get_children(): if n is WorldEnvironment: _aria = n.environment
	_stipiti()
	cam.fov = 34.0
	add_child(cam)
	add_child(scene)
	scene.prepara(mappa)
	_polvere()
	_radio()
	_inquadra(0.0)
	scene.gira()


## In partita gli stipiti gialli restano accesi anche dove non si vede. Qui il
## nero deve essere nero: stesso colore, ma con la nebbia.
func _stipiti() -> void:
	var m := ShaderMaterial.new()
	m.shader = preload("res://interfaccia/stipiti_menu.gdshader")
	m.set_shader_parameter("fog_map", mappa.fog_tex)
	m.set_shader_parameter("map_size", Vector2(mappa.dimensione))
	for n in mappa.get_children():
		if n is MeshInstance3D and n.mesh is BoxMesh and is_equal_approx(n.mesh.size.y, Mappa.WALL_H + 0.05):
			n.material_override = m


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
	_insegna.position = Vector3(15.2, 2.35, 2.85)
	_insegna.modulate = Color(1.0, 0.66, 0.28)
	_insegna.outline_size = 8
	_insegna.outline_modulate = Color(0.05, 0.03, 0.01, 0.9)
	_insegna.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	add_child(_insegna)


func _process(dt: float) -> void:
	_t += dt
	_centro = _centro.lerp(SceneMenu.SCENE[scene.scena].centro, 1.0 - exp(-dt * 1.1))
	_aria.tonemap_exposure = lerpf(ACCESO, SPENTO, scene.oscuro)
	_inquadra(_t)
	var pulso := 0.5 + 0.5 * sin(_t * 2.4)
	_luce_radio.light_energy = 0.55 + 1.15 * pulso
	_led.scale = Vector3.ONE * (0.85 + 0.35 * pulso)
	# l'insegna si legge solo se qualcuno guarda il muro che ha sotto
	_insegna.modulate.a = (0.78 + 0.22 * sin(_t * 1.3)) * mappa._fog_now[3 * mappa.dimensione.x + 15]
	_insegna.outline_modulate.a = 0.9 * _insegna.modulate.a


## Camera cinematografica: orbita lenta e dolly leggero sul magazzino,
## scena spostata a destra per lasciare aria alle placche.
func _inquadra(t: float) -> void:
	var centro := _centro + Vector3(sin(t * 0.07) * 0.5, 0.0, cos(t * 0.055) * 0.35)
	var yaw := deg_to_rad(-34.0 + sin(t * 0.09) * 7.0)
	var pitch := deg_to_rad(38.0 + sin(t * 0.06 + 1.2) * 3.5)
	var dist := 17.0 + sin(t * 0.045) * 0.9
	centro -= Vector3.RIGHT.rotated(Vector3.UP, yaw) * SPAZIO_RADIO
	var d := Vector3(0, 0, 1).rotated(Vector3.RIGHT, -pitch).rotated(Vector3.UP, yaw)
	cam.position = centro + d * dist
	cam.basis = Basis.looking_at(-d)
