class_name OperatoriVista
extends Node3D
## La cassa speciale sulla mappa e i colpi del lanciagranate in volo. Regole in BattagliaOperatori.

const LUCE := Color(0.20, 1.0, 0.72)   # il colore della cassa speciale: nessun'altra cosa in campo e di questo verde
var materiale: Material                # quello degli oggetti della mappa


func _pezzo(su: Node3D, m: Mesh, mat: Material, pos := Vector3.ZERO, ombra := false) -> MeshInstance3D:
	var x := MeshInstance3D.new(); x.mesh = m; x.material_override = mat; x.position = pos; su.add_child(x)
	if not ombra: x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return x


## Un colpo da quaranta: bossolo e ogiva, col colore del suo tipo.
func colpo(tipo: int, grande := 1.0) -> Node3D:
	var n := Node3D.new(); var b := CylinderMesh.new(); b.top_radius = 0.045; b.bottom_radius = 0.048; b.height = 0.10; b.radial_segments = 16
	var o := CapsuleMesh.new(); o.radius = 0.044; o.height = 0.17; o.radial_segments = 16; o.rings = 5; var ottone := StandardMaterial3D.new(); ottone.albedo_color = Color(0.72, 0.56, 0.26); ottone.metallic = 0.8; ottone.roughness = 0.35
	_pezzo(n, b, ottone, Vector3(0, -0.05, 0)); _pezzo(n, o, Pedina.glow(Lanciagranate.COLORI[tipo], 0.9), Vector3(0, 0.02, 0)); n.scale = Vector3.ONE * grande; return n


## Chiusa: colpi che girano sopra, cerchio e colonna di luce, si trova da lontano. Aperta: resta la cassa e basta.
func cassa(c: Vector2i, piena: bool) -> Node3D:
	var n := Node3D.new(); n.position = Mappa.at(c); var x := _pezzo(n, load("res://mappe/modelli/p_militare_m.res"), materiale, Vector3.ZERO, true); x.rotation_degrees.y = 25.0 * (c.x % 3) - 20.0
	if not piena: return n
	var t := TorusMesh.new(); t.inner_radius = 0.66; t.outer_radius = 0.71; t.rings = 40; t.ring_segments = 4; _pezzo(n, t, Pedina.glow(LUCE, 1.0), Vector3(0, 0.03, 0))
	var g := Gradient.new(); g.colors = PackedColorArray([Color(LUCE, 0.0), Color(LUCE, 0.30)]); var im := GradientTexture2D.new(); im.gradient = g; im.fill_from = Vector2(0, 0); im.fill_to = Vector2(0, 1); im.width = 4; im.height = 64
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.albedo_texture = im; m.disable_fog = true; m.uv1_scale = Vector3(1, 2, 1)
	var f := CylinderMesh.new(); f.top_radius = 0.26; f.bottom_radius = 0.14; f.height = 2.4; f.cap_top = false; f.cap_bottom = false; f.radial_segments = 24; _pezzo(n, f, m, Vector3(0, 2.0, 0))
	var l := OmniLight3D.new(); l.light_color = LUCE; l.light_energy = 1.4; l.omni_range = 2.8; l.position.y = 1.3; n.add_child(l)
	var giostra := Node3D.new(); giostra.name = "Giostra"; giostra.position.y = 0.98; n.add_child(giostra)
	for k in 3: var q := colpo(k, 1.35); q.position = Vector3(0.21, 0, 0).rotated(Vector3.UP, TAU * k / 3.0); q.rotation_degrees.z = -14; giostra.add_child(q)
	n.tree_entered.connect(func() -> void: var tw := n.create_tween().set_loops(); tw.tween_property(giostra, "rotation:y", TAU, 5.0).from(0.0), CONNECT_ONE_SHOT)
	return n


## Il colpo parte dalla canna, sale poco e scende sul bersaglio.
func vola(da: Vector3, a: Vector3, tipo: int) -> void:
	var n := colpo(tipo, 1.25); n.position = da; add_child(n); var alto := 0.5 + da.distance_to(a) * 0.13; var dura := 0.22 + da.distance_to(a) * 0.045
	var dove := func(t: float) -> Vector3: return da.lerp(a, t) + Vector3(0, 4 * alto * t * (1 - t), 0)
	var tw := n.create_tween(); tw.tween_method(func(t: float) -> void:
		n.position = dove.call(t); var v: Vector3 = dove.call(minf(1.0, t + 0.02)) - dove.call(maxf(0.0, t - 0.02))
		if v.length() > 0.001 and absf(v.normalized().x) + absf(v.normalized().z) > 0.01: n.basis = Basis(Quaternion(Vector3.UP, v.normalized())).scaled(Vector3.ONE * 1.25), 0.0, 1.0, dura)
	await tw.finished; n.queue_free()


## Lo stordente: un lampo bianco, due anelli freddi e la polvere che si alza.
func lampo(pos: Vector3, effetti: Effetti) -> void:
	var l := OmniLight3D.new(); l.light_color = Color(0.85, 0.95, 1.0); l.light_energy = 14.0; l.omni_range = 7.0; l.position = pos + Vector3(0, 0.9, 0); add_child(l)
	var tw := l.create_tween(); tw.tween_property(l, "light_energy", 0.0, 0.45).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD); tw.tween_callback(l.queue_free)
	var b := SphereMesh.new(); b.radius = 0.5; b.height = 1.0; b.radial_segments = 24; b.rings = 12
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; m.albedo_color = Color(0.8, 0.93, 1.0, 0.5); m.disable_fog = true
	var s := _pezzo(self, b, m, pos + Vector3(0, 0.5, 0)); s.scale = Vector3.ONE * 0.3
	var t2 := s.create_tween().set_parallel(); t2.tween_property(s, "scale", Vector3.ONE * 3.0, 0.28).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUART); t2.tween_property(m, "albedo_color:a", 0.0, 0.30); t2.chain().tween_callback(s.queue_free)
	effetti.onda(pos, Color(0.75, 0.92, 1.0, 0.95), 2.1, 0.45); effetti.onda(pos + Vector3(0, 0.5, 0), Color(0.62, 0.85, 1.0, 0.6), 1.7, 0.6); effetti.polvere(pos, 1.3)


## Il cane si rompe: scintille, un anello corto, fumo.
func guasto(pos: Vector3, effetti: Effetti) -> void:
	effetti.polvere(pos, 1.0); effetti.onda(pos, Color(1.0, 0.72, 0.25, 0.8), 0.9, 0.35)
	for k in 5: effetti._scheggia({pos = pos + Vector3(randf_range(-0.15, 0.15), randf_range(0.15, 0.45), randf_range(-0.15, 0.15)), normale = Vector3(randf_range(-1, 1), 1.0, randf_range(-1, 1)).normalized(), cosa = "metallo"})
