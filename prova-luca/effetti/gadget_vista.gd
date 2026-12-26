class_name GadgetVista
extends Node3D
## Torrette e radiosveglie sulla mappa. Modelli di strumenti/gadget.py, regole in BattagliaOndate e BattagliaVetri.

const ALTA := 0.545              # dove sta il perno della testa
const GRANDE := 1.08
const BOCCA := Vector3(0, 0.115, 0.48)
const OTTONE := Color(1.0, 0.72, 0.26)
const ROSSA := Color(1.0, 0.22, 0.12)
var materiale: Material
var _torrette := {}              # casella -> {nodo, testa}
var _sveglie := {}               # casella -> nodo
var _fari := {}                  # casella -> nodo
var _tempo := 0.0


func pulisci() -> void:
	for c in _torrette: _torrette[c].nodo.queue_free()
	for c in _sveglie: _sveglie[c].queue_free()
	for c in _fari: _fari[c].queue_free()
	_torrette.clear(); _sveglie.clear(); _fari.clear()


func _pezzo(nome: String, su: Node3D) -> MeshInstance3D: var x := MeshInstance3D.new(); x.mesh = load("res://mappe/modelli/p_%s_m.res" % nome); x.material_override = materiale; su.add_child(x); return x


func _nodo(c: Vector2i) -> Node3D: var n := Node3D.new(); add_child(n); n.position = Mappa.at(c); return n


## Il cerchio di luce a terra: dice di chi e quella cosa.
func _cerchio(su: Node3D, col: Color, raggio: float) -> void:
	var t := TorusMesh.new(); t.inner_radius = raggio - 0.035; t.outer_radius = raggio; t.rings = 40; t.ring_segments = 4
	var s := MeshInstance3D.new(); s.mesh = t; s.position.y = 0.03; s.material_override = Pedina.glow(col, 0.9); s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; su.add_child(s)


func torretta(c: Vector2i, verso := Vector2i(0, 1), subito := false, colore := Color(0.40, 0.70, 1.0)) -> void:
	if _torrette.has(c): return
	var n := _nodo(c); _pezzo("torretta_base", n); var testa := _pezzo("torretta_testa", n); testa.position.y = ALTA; testa.rotation.y = atan2(verso.x, verso.y); _cerchio(n, colore, 0.60)
	n.scale = Vector3.ONE * GRANDE; _torrette[c] = {nodo = n, testa = testa}
	if subito: return
	testa.position.y = ALTA - 0.28; n.scale = Vector3(GRANDE, 0.2, GRANDE)
	var tw := n.create_tween(); tw.tween_property(n, "scale:y", GRANDE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); tw.tween_property(testa, "position:y", ALTA, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(testa, "rotation:y", testa.rotation.y + 0.7, 0.25); tw.tween_property(testa, "rotation:y", testa.rotation.y - 0.5, 0.35); tw.tween_property(testa, "rotation:y", testa.rotation.y, 0.25)


## Gira la testa verso il bersaglio. Torna dove sta la bocca e dove punta.
func punta(c: Vector2i, a: Vector3) -> void:
	if not _torrette.has(c): return
	var testa: Node3D = _torrette[c].testa; var d := a - Mappa.at(c); var y := testa.rotation.y + wrapf(atan2(d.x, d.z) - testa.rotation.y, -PI, PI); testa.create_tween().tween_property(testa, "rotation:y", y, 0.16).set_trans(Tween.TRANS_QUAD)


func bocca(c: Vector2i) -> Vector3: var t: Node3D = _torrette[c].testa; return t.to_global(BOCCA)


func rinculo(c: Vector2i) -> void:
	var t: Node3D = _torrette[c].testa; var dietro := Vector3(0, ALTA, 0) - t.basis.z * 0.07; var tw := t.create_tween(); tw.tween_property(t, "position", dietro, 0.04); tw.tween_property(t, "position", Vector3(0, ALTA, 0), 0.14)


## A secco: la testa cade in avanti, poi si toglie.
func via_torretta(c: Vector2i) -> void:
	if not _torrette.has(c): return
	var n: Node3D = _torrette[c].nodo; var t: Node3D = _torrette[c].testa; _torrette.erase(c)
	var tw := n.create_tween(); tw.tween_property(t, "rotation:x", 0.5, 0.35).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT); tw.tween_interval(0.35); tw.tween_property(n, "position:y", n.position.y - 1.2, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN); tw.tween_callback(n.queue_free)


## I numeri della sveglia si devono leggere.
func _verso_chi_guarda(p: Vector3) -> float: var cam := get_viewport().get_camera_3d() if is_inside_tree() else null; return 0.0 if cam == null else atan2(cam.global_position.x - p.x, cam.global_position.z - p.z)


## Vola dalla mano di chi la lancia e rimbalza una volta.
func sveglia(c: Vector2i, da := Vector3.INF) -> void:
	if _sveglie.has(c): return
	var n := _nodo(c); var x := _pezzo("sveglia", n); x.scale = Vector3.ONE * 1.35; x.rotation.y = _verso_chi_guarda(n.position) + (hash(c) % 5) * 0.12 - 0.24; _sveglie[c] = n; _cerchio(n, ROSSA, 0.42)
	var l := OmniLight3D.new(); l.name = "luce"; l.light_color = ROSSA; l.light_energy = 1.2; l.omni_range = 2.6; l.position.y = 0.6; n.add_child(l)
	if da == Vector3.INF: return
	var a := Mappa.at(c); var volo := func(k: float) -> void: n.position = da.lerp(a, k) + Vector3(0, 1.5 * sin(k * PI) + (1.0 - k) * 1.1, 0); x.rotation.x = (1.0 - k) * 9.0
	var tw := n.create_tween(); tw.tween_method(volo, 0.0, 1.0, 0.45); tw.tween_property(x, "position:y", 0.22, 0.09).set_ease(Tween.EASE_OUT); tw.tween_property(x, "position:y", 0.0, 0.10).set_ease(Tween.EASE_IN)


func via_sveglia(c: Vector2i) -> void:
	if not _sveglie.has(c): return
	var n: Node3D = _sveglie[c]; _sveglie.erase(c); var tw := n.create_tween(); tw.tween_interval(0.2); tw.tween_property(n, "scale", Vector3.ONE * 0.01, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN); tw.tween_callback(n.queue_free)


## Il bengala sulla cassa della pausa: si vede anche dove la squadra non guarda. Resta finche non la aprono.
func faro(c: Vector2i) -> void:
	if _fari.has(c): return
	var n := _nodo(c); _fari[c] = n; _cerchio(n, OTTONE, 0.72); var g := Gradient.new(); g.colors = PackedColorArray([Color(OTTONE, 0.0), Color(OTTONE, 0.34)])
	var t := GradientTexture2D.new(); t.gradient = g; t.fill_from = Vector2(0, 0); t.fill_to = Vector2(0, 1); t.width = 4; t.height = 64
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.albedo_texture = t
	var f := CylinderMesh.new(); f.top_radius = 0.30; f.bottom_radius = 0.16; f.height = 2.6; f.cap_top = false; f.cap_bottom = false; f.radial_segments = 24; m.uv1_scale = Vector3(1, 2, 1)   # il fianco del cilindro usa mezza immagine
	var x := MeshInstance3D.new(); x.mesh = f; x.material_override = m; x.position.y = 2.1; x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.add_child(x)
	var l := OmniLight3D.new(); l.light_color = OTTONE; l.light_energy = 1.6; l.omni_range = 3.0; l.position.y = 1.4; n.add_child(l)


## Quello che c'e adesso secondo le regole, senza animazioni.
func allinea(torrette: Array, sveglie: Array, casse: Array) -> void:
	for c in _fari.keys(): if c not in casse: _fari[c].queue_free(); _fari.erase(c)
	for c: Vector2i in casse: faro(c)
	for c in _torrette.keys(): if c not in torrette: via_torretta(c)
	for c in _sveglie.keys(): if c not in sveglie: via_sveglia(c)
	for c: Vector2i in torrette: torretta(c, Vector2i(0, 1), true)
	for c: Vector2i in sveglie: sveglia(c)


## Le sveglie lampeggiano a tempo con i bip.
func _process(dt: float) -> void:
	_tempo += dt
	for c in _sveglie: (_sveglie[c].get_node("luce") as OmniLight3D).light_energy = 2.6 if fmod(_tempo, 1.0) < 0.55 and fmod(_tempo, 0.125) < 0.08 else 0.7
