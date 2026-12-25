class_name Terreno
extends Node3D
## Le cose lasciate sul terreno durante la partita: trappole, zaini, arma speciale, barricate, fuoco.
## Solo modelli. Chi lo usa passa cosa si deve vedere e qui si aggiunge o si toglie il necessario.

const LEGNO := Color(0.30, 0.19, 0.10)
const OLIVA := Color(0.20, 0.24, 0.12)
const FERRO := Color(0.34, 0.35, 0.38)
const NEMICO := Color(1.0, 0.25, 0.15)
const AMICO := Color(0.35, 0.75, 1.0)
## Le lingue di una casella che brucia: [dove, quanto larghe, quanto alte], dietro e davanti a chi ci sta dentro.
const FILE_DI_FUOCO := [[Vector2(-0.28, -0.30), 0.78, 0.80], [Vector2(0.27, -0.24), 0.70, 0.62], [Vector2(-0.04, 0.0), 0.95, 0.98], [Vector2(-0.30, 0.27), 0.64, 0.56], [Vector2(0.25, 0.30), 0.74, 0.70]]

var cose := {}                # chiave -> Node3D
var _mat := {}


func pulisci() -> void:
	for n in cose.values(): n.queue_free()
	cose.clear()


## voluto: chiave -> [funzione che crea il modello, argomenti]. Restituisce quante cose sono cambiate.
func mostra(voluto: Dictionary) -> int:
	var cambi := 0
	for k in cose.keys(): if not voluto.has(k): _via(cose[k]); cose.erase(k); cambi += 1
	for k in voluto: if not cose.has(k): var n: Node3D = voluto[k][0].callv(voluto[k][1]); add_child(n); cose[k] = n; cambi += 1
	return cambi


## Il fuoco non sparisce di colpo: si abbassa e si spegne.
func _via(n: Node3D) -> void:
	if not n.has_meta("arde") or not n.is_inside_tree(): n.queue_free(); return
	var t := n.create_tween(); t.tween_method(n.get_meta("arde"), 1.0, 0.0, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN); t.tween_callback(n.queue_free)


# --- mattoni

func _solido(c: Color, metallo := 0.0) -> StandardMaterial3D:
	if not _mat.has(c): var m := StandardMaterial3D.new(); m.albedo_color = c; m.metallic = metallo; m.roughness = 0.75; _mat[c] = m
	return _mat[c]


func _pezzo(su: Node3D, mesh: Mesh, mat: Material, pos: Vector3, rot := Vector3.ZERO, ombra := true) -> MeshInstance3D:
	var m := MeshInstance3D.new(); m.mesh = mesh; m.material_override = mat; m.position = pos; m.rotation = rot; su.add_child(m)
	if not ombra: m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m


static func _cubo(x: float, y: float, z: float) -> BoxMesh: var b := BoxMesh.new(); b.size = Vector3(x, y, z); return b


## Anello a terra: azzurro le proprie cose, rosso quelle nemiche.
func _anello(su: Node3D, c: Color, r := 0.40) -> void:
	var t := TorusMesh.new(); t.inner_radius = r - 0.035; t.outer_radius = r; t.rings = 28; t.ring_segments = 4; _pezzo(su, t, Pedina.glow(c, 1.3), Vector3(0, 0.03, 0), Vector3.ZERO, false)


# --- cose

func claymore(c: Vector2i, mia: bool) -> Node3D:
	var n := Node3D.new(); n.position = Mappa.at(c); n.rotation.y = 0.5; _anello(n, AMICO if mia else NEMICO)
	_pezzo(n, _cubo(0.46, 0.26, 0.08), _solido(OLIVA), Vector3(0, 0.26, 0), Vector3(-0.12, 0, 0))
	for s in [-1, 1]: _pezzo(n, _cubo(0.02, 0.2, 0.02), _solido(FERRO, 0.6), Vector3(0.16 * s, 0.08, 0.05), Vector3(0.4, 0, 0)); _pezzo(n, _cubo(0.03, 0.08, 0.03), _solido(FERRO, 0.6), Vector3(0.14 * s, 0.43, 0))
	return n


func filo(celle: Array, mia: bool) -> Node3D:
	var n := Node3D.new(); var a := Mappa.at(celle[0]); var b := a
	for c: Vector2i in celle: a = a.min(Mappa.at(c)); b = b.max(Mappa.at(c))
	var lungo := (b - a).normalized() if celle.size() > 1 else Vector3.RIGHT; a -= lungo * 0.42; b += lungo * 0.42; var c := AMICO if mia else NEMICO
	n.position = (a + b) / 2; n.rotation.y = atan2(-lungo.z, lungo.x); var l := a.distance_to(b)
	_pezzo(n, _cubo(l, 0.018, 0.018), Pedina.glow(c, 1.3), Vector3(0, 0.24, 0), Vector3.ZERO, false)
	for s in [-1, 1]: _pezzo(n, _cubo(0.05, 0.36, 0.05), _solido(LEGNO), Vector3(l / 2 * s, 0.18, 0))
	var g := CylinderMesh.new(); g.top_radius = 0.06; g.bottom_radius = 0.06; g.height = 0.18; g.radial_segments = 12; _pezzo(n, g, _solido(OLIVA), Vector3(-l / 2 + 0.07, 0.2, 0.05))
	return n


## Treppiede, corpo macchina e lente accesa. Sta sul bordo della casella, dal lato opposto a dove guarda: ci si passa accanto.
func telecamera(c: Vector2i, verso: Vector2i, mia: bool) -> Node3D:
	var n := Node3D.new(); var d := Vector3(verso.x, 0, verso.y).normalized(); n.position = Mappa.at(c) - d * 0.2; n.rotation.y = atan2(d.x, d.z); var col := AMICO if mia else NEMICO; _anello(n, col, 0.26)
	var ferro := _solido(FERRO, 0.6); var nero := _solido(Color(0.10, 0.105, 0.12), 0.5)
	for i in 3:
		var g := i * TAU / 3 + PI / 3; var fuori := Vector3(sin(g), 0, cos(g)); var gamba := CylinderMesh.new(); gamba.top_radius = 0.018; gamba.bottom_radius = 0.026; gamba.height = 0.62; gamba.radial_segments = 8
		_pezzo(n, gamba, ferro, fuori * 0.11 + Vector3(0, 0.29, 0), Vector3(-cos(g) * 0.35, 0, sin(g) * 0.35))
	var testa := Node3D.new(); testa.position.y = 0.66; testa.rotation.x = 0.12; n.add_child(testa)
	_pezzo(testa, _cubo(0.18, 0.17, 0.30), nero, Vector3.ZERO); _pezzo(testa, _cubo(0.20, 0.03, 0.34), _solido(OLIVA), Vector3(0, 0.1, 0.02)); _pezzo(testa, _cubo(0.05, 0.07, 0.05), ferro, Vector3(0, -0.11, 0))
	var lente := CylinderMesh.new(); lente.top_radius = 0.075; lente.bottom_radius = 0.065; lente.height = 0.1; lente.radial_segments = 16; _pezzo(testa, lente, ferro, Vector3(0, 0, 0.19), Vector3(PI / 2, 0, 0))
	var vetro := CylinderMesh.new(); vetro.top_radius = 0.055; vetro.bottom_radius = 0.055; vetro.height = 0.01; vetro.radial_segments = 16; _pezzo(testa, vetro, Pedina.glow(col, 1.6), Vector3(0, 0, 0.243), Vector3(PI / 2, 0, 0), false)
	_pezzo(testa, _cubo(0.025, 0.025, 0.02), Pedina.glow(Color(1, 0.15, 0.08), 2.0), Vector3(0.06, 0.05, -0.155), Vector3.ZERO, false); return n


func zaino(c: Vector2i) -> Node3D:
	var n := Node3D.new(); n.position = Mappa.at(c) + Vector3(0.2, 0, 0.2); n.rotation.y = 0.7
	_pezzo(n, _cubo(0.36, 0.42, 0.22), _solido(Color(0.25, 0.27, 0.17)), Vector3(0, 0.21, 0), Vector3(-0.15, 0, 0)); _pezzo(n, _cubo(0.28, 0.2, 0.1), _solido(Color(0.19, 0.21, 0.13)), Vector3(0, 0.15, 0.16), Vector3(-0.15, 0, 0))
	_pezzo(n, _cubo(0.38, 0.07, 0.25), _solido(Color(0.16, 0.17, 0.11)), Vector3(0, 0.43, -0.06), Vector3(-0.15, 0, 0)); _pezzo(n, _cubo(0.06, 0.035, 0.02), Pedina.glow(Color(1, 0.8, 0.35), 1.6), Vector3(0, 0.2, 0.22), Vector3.ZERO, false)
	return n


## Gira su se stessa sotto una colonna di luce: si deve vedere da lontano.
func arma(c: Vector2i) -> Node3D:
	var n := Node3D.new(); n.position = Mappa.at(c); var oro := Color(1, 0.72, 0.2); _anello(n, oro, 0.46)
	var g := Node3D.new(); g.position.y = 0.62; n.add_child(g); var nero := _solido(Color(0.10, 0.105, 0.12), 0.5)
	_pezzo(g, _cubo(0.52, 0.11, 0.08), nero, Vector3.ZERO); _pezzo(g, _cubo(0.44, 0.045, 0.045), _solido(FERRO, 0.6), Vector3(0.45, 0.02, 0)); _pezzo(g, _cubo(0.09, 0.07, 0.07), nero, Vector3(0.7, 0.02, 0))
	_pezzo(g, _cubo(0.26, 0.13, 0.06), nero, Vector3(-0.36, -0.04, 0), Vector3(0, 0, 0.12)); _pezzo(g, _cubo(0.06, 0.17, 0.05), nero, Vector3(-0.12, -0.13, 0), Vector3(0, 0, -0.25)); _pezzo(g, _cubo(0.11, 0.14, 0.06), Pedina.glow(oro, 1.2), Vector3(0.1, -0.11, 0)); _pezzo(g, _cubo(0.24, 0.06, 0.06), nero, Vector3(0, 0.12, 0))
	var col := CylinderMesh.new(); col.top_radius = 0.34; col.bottom_radius = 0.42; col.height = 3.0; col.radial_segments = 24; col.cap_top = false; col.cap_bottom = false
	var luce := StandardMaterial3D.new(); luce.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; luce.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; luce.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; luce.cull_mode = BaseMaterial3D.CULL_DISABLED; luce.albedo_color = Color(oro, 0.10); _pezzo(n, col, luce, Vector3(0, 1.5, 0), Vector3.ZERO, false)
	g.ready.connect(func() -> void: g.create_tween().set_loops().tween_property(g, "rotation:y", TAU, 5.0).from(0.0)); return n


## bordi: coppie di caselle con la barricata in mezzo.
func barricata(bordi: Array) -> Node3D:
	var n := Node3D.new()
	for b in bordi:
		var a := Mappa.at(b[0]); var z := Mappa.at(b[1]); var p := Node3D.new(); p.position = (a + z) / 2; p.rotation.y = PI / 2 if a.z == z.z else 0.0; n.add_child(p)
		for s in [-1, 1]: _pezzo(p, _cubo(0.09, 1.0, 0.09), _solido(FERRO, 0.6), Vector3(0.44 * s, 0.5, 0))
		for i in 4: _pezzo(p, _cubo(1.0, 0.18, 0.05), _solido(LEGNO.lightened(0.07 * (i % 3))), Vector3(0, 0.16 + i * 0.23, 0.05 if i % 2 == 0 else -0.05), Vector3(0, 0, [0.04, -0.06, 0.07, -0.03][i]))
		_pezzo(p, _cubo(1.12, 0.14, 0.05), _solido(LEGNO.darkened(0.2)), Vector3(0, 0.5, 0.1), Vector3(0, 0, 0.66))
	return n


## Lingue di fuoco e, sotto, il pavimento che brucia. alto: quanto e alto l'oggetto avvolto (0 = solo il pavimento).
func fuoco(c: Vector2i, alto := 0.0) -> Node3D:
	var n := Node3D.new(); n.position = Mappa.at(c)
	if not _mat.has("fuoco"):
		for q in [["fuoco", preload("res://effetti/fuoco.gdshader"), 0], ["rogo", preload("res://effetti/fuoco.gdshader"), 2], ["brace", preload("res://effetti/brace.gdshader"), 0]]: var m := ShaderMaterial.new(); m.shader = q[1]; m.render_priority = q[2]; _mat[q[0]] = m
		_mat["rogo"].set_shader_parameter("avanti", 0.45); _mat["rogo"].set_shader_parameter("copre", 0.62)   # davanti al fumo e all'oggetto, senno non si vede
	var r := RandomNumberGenerator.new(); r.seed = c.x * 7919 + c.y * 104729 + 13; var piani := 1 if alto <= 0.0 else 2
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = Effetti._q(); mm.instance_count = FILE_DI_FUOCO.size() * piani
	for i in mm.instance_count:
		var f: Array = FILE_DI_FUOCO[i % FILE_DI_FUOCO.size()]; var su := alto * 0.62 * (i / FILE_DI_FUOCO.size())
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(f[1] * r.randf_range(0.9, 1.1), f[2] * r.randf_range(0.85, 1.2), 1)), Vector3(f[0].x + r.randf_range(-0.06, 0.06), 0.03 + su, f[0].y + r.randf_range(-0.06, 0.06))))
	mm.custom_aabb = AABB(Vector3(-1, 0, -1), Vector3(2, 1.6 + alto, 2)); var fiamme := MultiMeshInstance3D.new(); fiamme.multimesh = mm; fiamme.material_override = _mat["fuoco" if alto <= 0.0 else "rogo"]; fiamme.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.add_child(fiamme)
	var pm := PlaneMesh.new(); pm.size = Vector2(1.6, 1.6); var brace := _pezzo(n, pm, _mat["brace"], Vector3(0, 0.035, 0), Vector3.ZERO, false)
	# una luce ogni 3x3: basta per la zona e non pesa
	var luce: OmniLight3D = null
	if posmod(c.x, 3) == 1 and posmod(c.y, 3) == 1: luce = OmniLight3D.new(); luce.light_color = Color(1, 0.45, 0.12); luce.omni_range = 4.0; luce.position.y = 0.9; n.add_child(luce)
	# prende in un attimo e poi resta: k va da 0 (spento) a 1
	var arde := func(k: float) -> void:
		fiamme.scale = Vector3(lerpf(0.55, 1.0, k), maxf(0.02, k), lerpf(0.55, 1.0, k)); brace.scale = Vector3.ONE * maxf(0.02, sqrt(k))
		if luce != null: luce.light_energy = 3.0 * k
	n.set_meta("arde", arde); arde.call(0.0); n.ready.connect(func() -> void: n.create_tween().tween_method(arde, 0.0, 1.0, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT))
	return n
