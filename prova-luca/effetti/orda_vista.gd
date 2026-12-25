class_name OrdaVista
extends Node3D
## Quello che i morti nuovi lasciano in giro: il viola che li segna, l'acido, il getto, lo scoppio, la catena. Le regole stanno in BattagliaOrda.

const ACIDO := Color(0.48, 0.95, 0.16)
var _pozze := {}             # casella -> pozza
var _bave: Array[Node] = []


# --- il segno viola

static var _bordi := {}
## Un filo di luce sul bordo del corpo, sopra il materiale vero: si stacca dal pavimento anche nel buio.
static func contorno(c: Color, forza: float) -> ShaderMaterial:
	var k := "%s%.2f" % [c.to_html(), forza]
	if not _bordi.has(k):
		var s := Shader.new(); s.code = "shader_type spatial; render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled; uniform vec3 tinta; uniform float forza;
void fragment() { float f = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 2.4); ALBEDO = tinta * (f * forza + 0.035); }"
		var m := ShaderMaterial.new(); m.shader = s; m.set_shader_parameter("tinta", Vector3(c.r, c.g, c.b)); m.set_shader_parameter("forza", forza); _bordi[k] = m
	return _bordi[k]


## La luce per terra attorno alla pedana.
static func alone(c: Color, raggio: float) -> MeshInstance3D:
	var k := "a" + c.to_html()
	if not _bordi.has(k):
		var s := Shader.new(); s.code = "shader_type spatial; render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled; uniform vec3 tinta;
void fragment() { float d = length(UV - 0.5) * 2.0; float a = smoothstep(1.0, 0.30, d); ALBEDO = tinta * a * a * (0.30 + 0.07 * sin(TIME * 2.6)); }"
		var m := ShaderMaterial.new(); m.shader = s; m.set_shader_parameter("tinta", Vector3(c.r, c.g, c.b)); _bordi[k] = m
	var q := QuadMesh.new(); q.size = Vector2.ONE * raggio * 2.0; q.orientation = PlaneMesh.FACE_Y
	var x := MeshInstance3D.new(); x.mesh = q; x.material_override = _bordi[k]; x.position.y = -0.02; x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; return x


# --- acido

const POZZA := "shader_type spatial; render_mode blend_mix, depth_draw_never, cull_disabled; uniform float seme; uniform float resta = 1.0; uniform vec3 tinta;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7)) + seme) * 43758.5); }
float n(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void fragment() {
	vec2 p = UV - 0.5; float bordo = 0.40 * resta - 0.15 * n(UV * 5.0) - 0.05 * n(UV * 14.0); float a = smoothstep(bordo + 0.02, bordo - 0.02, length(p) - 0.04); if (a < 0.02) discard;
	vec2 c = UV * 9.0; vec2 i = floor(c); float vita = fract(TIME * (0.35 + 0.5 * h(i)) + h(i + 7.0)); float d = length(fract(c) - 0.5 - 0.25 * (vec2(h(i + 3.0), h(i + 5.0)) - 0.5)); float r = 0.32 * vita; float bolla = smoothstep(0.07, 0.0, abs(d - r)) * (1.0 - vita) * step(0.45, h(i + 9.0));
	float orlo = smoothstep(0.10, 0.0, bordo + 0.04 - length(p)); ALBEDO = tinta * (0.22 + 0.25 * n(UV * 8.0 + TIME * 0.15)); EMISSION = tinta * (0.35 + 0.8 * orlo + 1.3 * bolla) * 0.8; ROUGHNESS = 0.08; SPECULAR = 0.8; ALPHA = a * 0.90; }"
static var _sh: Shader


## Le pozze di adesso. celle: casella -> turni che mancano.
func mostra_acido(celle: Dictionary) -> void:
	for c in _pozze.keys(): if not celle.has(c): var p: Node3D = _pozze[c]; _pozze.erase(c); var tw := p.create_tween(); tw.tween_property(p, "scale", Vector3(0.01, 1, 0.01), 0.5); tw.tween_callback(p.queue_free)
	for c: Vector2i in celle:
		if not _pozze.has(c): _pozze[c] = _pozza(c)
		((_pozze[c] as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("resta", 1.0 if celle[c] > 2 else 0.78)


func _pozza(c: Vector2i) -> MeshInstance3D:
	if _sh == null: _sh = Shader.new(); _sh.code = POZZA
	var m := ShaderMaterial.new(); m.shader = _sh; m.set_shader_parameter("seme", float(hash(c) % 100)); m.set_shader_parameter("tinta", Vector3(ACIDO.r, ACIDO.g, ACIDO.b)); var q := PlaneMesh.new(); q.size = Vector2.ONE * 1.75
	var x := MeshInstance3D.new(); x.mesh = q; x.material_override = m; x.position = Mappa.at(c) + Vector3(0, 0.018, 0); x.rotation.y = hash(c) % 7; x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(x)
	if is_inside_tree(): x.scale = Vector3(0.05, 1, 0.05); x.create_tween().tween_property(x, "scale", Vector3.ONE, 0.35).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	return x


func pulisci() -> void:
	for c in _pozze: _pozze[c].queue_free()
	_pozze.clear()
	for b in _bave: if is_instance_valid(b): b.queue_free()
	_bave.clear()


# --- getti e scoppi

static func _goccia(c: Color, luce: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.albedo_color = c; m.roughness = 0.35; m.metallic_specular = 0.45; m.emission_enabled = luce > 0.0; m.emission = c; m.emission_energy_multiplier = luce; return m


func _spruzzo(pos: Vector3, dir: Vector3, c: Color, luce: float, quante: int, dura: float, v: Vector2, apre: float, misura: float, uno := false) -> CPUParticles3D:
	var p := CPUParticles3D.new(); var s := SphereMesh.new(); s.radius = 0.5; s.height = 1.0; s.radial_segments = 8; s.rings = 4; p.mesh = s; p.material_override = _goccia(c, luce); p.amount = quante; p.lifetime = dura; p.one_shot = uno; p.explosiveness = 0.95 if uno else 0.0; p.local_coords = false
	p.direction = dir; p.spread = apre; p.initial_velocity_min = v.x; p.initial_velocity_max = v.y; p.gravity = Vector3(0, -9.0, 0); p.scale_amount_min = misura * 0.4; p.scale_amount_max = misura; p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(p); p.global_position = pos; p.emitting = true; _bave.append(p); return p


func _via(n: Node, dopo: float) -> void: var tw := n.create_tween(); tw.tween_interval(dopo); tw.tween_callback(n.queue_free)


func _lampo(pos: Vector3, c: Color, forza: float, raggio: float, vita: float) -> void:
	var l := OmniLight3D.new(); l.light_color = c; l.light_energy = forza; l.omni_range = raggio; add_child(l); l.global_position = pos; var tw := l.create_tween(); tw.tween_property(l, "light_energy", 0.0, vita); tw.tween_callback(l.queue_free)


## Dalla bocca fino ai piedi di chi lo prende: la parabola giusta per arrivarci.
func getto(bocca: Vector3, a: Vector3) -> void:
	const VOLO := 0.42; var d := a - bocca; var v := Vector3(d.x / VOLO, d.y / VOLO + 4.5 * VOLO, d.z / VOLO); var f := v.length()
	var p := _spruzzo(bocca, v / f, Color(0.36, 0.62, 0.08), 0.35, 260, VOLO, Vector2(f * 0.90, f * 1.07), 5.5, 0.085); _via(p, 1.3); var tw := p.create_tween(); tw.tween_interval(0.55); tw.tween_property(p, "emitting", false, 0.0)
	tw = create_tween(); tw.tween_interval(VOLO * 0.9); tw.tween_callback(func() -> void: _via(_spruzzo(a, Vector3.UP, Color(0.36, 0.62, 0.08), 0.35, 70, 0.6, Vector2(1.0, 3.2), 70.0, 0.06, true), 1.2); _lampo(a + Vector3(0, 0.4, 0), ACIDO, 2.5, 2.6, 0.8))


func scoppio(pos: Vector3) -> void:
	_via(_spruzzo(pos + Vector3(0, 0.7, 0), Vector3.UP, Color(0.20, 0.008, 0.015), 0.0, 170, 0.95, Vector2(2.0, 6.5), 95.0, 0.085, true), 1.6); _via(_spruzzo(pos + Vector3(0, 0.8, 0), Vector3.UP, Color(0.42, 0.40, 0.06), 0.3, 110, 0.8, Vector2(1.5, 5.5), 110.0, 0.07, true), 1.6); _lampo(pos + Vector3(0, 0.9, 0), Color(1.0, 0.62, 0.22), 7.0, 4.5, 0.5)
	for k in 7:   # la nube che resta un attimo
		var s := SphereMesh.new(); s.radius = 0.28; s.height = 0.56; var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.albedo_color = Color(0.70, 0.62, 0.20, 0.34); m.proximity_fade_enabled = false
		var x := MeshInstance3D.new(); x.mesh = s; x.material_override = m; x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(x); x.global_position = pos + Vector3(0, 0.6, 0); var a := TAU * k / 7.0; var tw := x.create_tween().set_parallel()
		tw.tween_property(x, "position", x.position + Vector3(cos(a) * 1.05, 0.35 + 0.25 * (k % 2), sin(a) * 1.05), 0.7).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD); tw.tween_property(x, "scale", Vector3.ONE * 2.2, 0.7); tw.tween_property(m, "albedo_color:a", 0.0, 0.7); tw.chain().tween_callback(x.queue_free)


func schizzo(pos: Vector3, forza := 1.0) -> void: _via(_spruzzo(pos, Vector3.UP, Color(0.20, 0.008, 0.015), 0.0, int(50 * forza), 0.6, Vector2(0.8, 3.0), 80.0, 0.06, true), 1.2)


## La luce viola che sale da un cadavere richiamato.
func richiamo(da: Vector3, a: Vector3) -> void:
	_lampo(a + Vector3(0, 0.4, 0), PedinaMorto.CAPO, 4.0, 2.8, 1.4); _via(_spruzzo(a + Vector3(0, 0.1, 0), Vector3.UP, PedinaMorto.CAPO, 2.2, 40, 0.9, Vector2(1.4, 3.4), 28.0, 0.05, true), 1.4)
	var p := _spruzzo(da, (a - da).normalized(), PedinaMorto.CAPO, 2.4, 30, 0.45, Vector2(0.2, 0.9), 50.0, 0.055); p.gravity = Vector3.ZERO; var tw := p.create_tween(); tw.tween_property(p, "global_position", a + Vector3(0, 0.3, 0), 0.55); tw.tween_property(p, "emitting", false, 0.0); _via(p, 1.4)


# --- la catena del macellaio

const MAGLIE := 34
## Un filo di maglie tra due punti. Si sposta con tendi(); chi la chiede la libera.
func catena() -> MultiMeshInstance3D:
	var t := TorusMesh.new(); t.inner_radius = 0.022; t.outer_radius = 0.045; t.rings = 10; t.ring_segments = 5; var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = t; mm.instance_count = MAGLIE
	var m := StandardMaterial3D.new(); m.albedo_color = Color(0.36, 0.33, 0.34); m.metallic = 0.85; m.roughness = 0.38; m.emission_enabled = true; m.emission = Color(0.10, 0.02, 0.07); var x := MultiMeshInstance3D.new(); x.multimesh = mm; x.material_override = m; add_child(x)
	var g := MeshInstance3D.new(); var u := TorusMesh.new(); u.inner_radius = 0.07; u.outer_radius = 0.115; u.rings = 14; u.ring_segments = 6; g.mesh = u; g.material_override = m; x.add_child(g); _bave.append(x); return x


func tendi(x: MultiMeshInstance3D, da: Vector3, a: Vector3, molle := 0.0) -> void:
	var d := a - da; var z := d.normalized() if d.length() > 0.01 else Vector3.FORWARD; var lato := z.cross(Vector3.UP).normalized(); var su := lato.cross(z)
	for i in MAGLIE:
		var k := float(i) / (MAGLIE - 1); var b := Basis(lato, z, su) if i % 2 == 0 else Basis(su, z, -lato); x.multimesh.set_instance_transform(i, Transform3D(Basis(b.x, b.z, -b.y).scaled_local(Vector3(1, 1, 1.5)), da + d * k - Vector3(0, molle * sin(PI * k), 0)))
	(x.get_child(0) as Node3D).position = a
