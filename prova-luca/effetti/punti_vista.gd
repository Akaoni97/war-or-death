class_name PuntiVista
extends Node3D
## Le cose dei PUNTI STRATEGICI che non sono casse (carte/punti.gd): la cassetta del pronto soccorso sopra il suo mobile, e il luccichio del nascondiglio scoperto.
## Solo modelli. Cosa si vede lo dice partita/partita_punti.gd.

const CASSETTA := "res://mappe/modelli/p_pronto_soccorso_m.res"
const LARGA := Vector2(0.20, 0.13)     # mezza cassetta: tutto l'appoggio deve stare sul mobile
const SCINTILLE := 3
var cose := {}                         # casella -> Node3D
var _mappa: Mappa
var _luci: Array[MeshInstance3D] = []  # le scintille dei nascondigli
static var _anelli := {}               # colore -> materiale: gli anelli a terra, anche delle casse


static func anello(genere: String) -> StandardMaterial3D:
	if not _anelli.has(genere): var c := Punti.colore(genere); _anelli[genere] = Pedina.glow(Color.from_hsv(c.h, 0.96, 1.0), 0.85)   # piu carico che sulle scritte: le luci lo schiariscono
	return _anelli[genere]


func pulisci() -> void:
	for n in cose.values(): n.queue_free()
	cose.clear(); _luci.clear()


## sparsi: casella -> genere. mobile: chi sa dire quale modello sta su una casella.
func posa(m: Mappa, sparsi: Dictionary, mobile: Callable) -> void:
	pulisci(); _mappa = m
	for c: Vector2i in sparsi:
		var su := Node3D.new(); su.position = Mappa.at(c); add_child(su); cose[c] = su; _cerchio(su, sparsi[c])
		var appoggio := _appoggio(c, mobile.call(c))
		if sparsi[c] == Punti.BENDE:
			var q := MeshInstance3D.new(); q.name = "cassetta"; q.mesh = load(CASSETTA); q.material_override = m.mats[0]; q.position = appoggio; q.rotation_degrees.y = (c.x * 7 + c.y * 11) % 31 - 15; su.add_child(q)
		else:
			for i in SCINTILLE:
				var s := MeshInstance3D.new(); var piano := QuadMesh.new(); piano.size = Vector2.ONE * 0.30; s.mesh = piano; s.material_override = _scintilla(); s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				s.position = Vector3([-0.26, 0.24, 0.02][i], appoggio.y * [0.45, 0.70, 1.0][i] + 0.12, [0.30, 0.22, -0.10][i]); s.set_meta("fase", i * 2.1); su.add_child(s); _luci.append(s)


func mostra(c: Vector2i, si: bool) -> void: if cose.has(c): cose[c].visible = si


func _cerchio(su: Node3D, genere: String) -> void:
	var t := TorusMesh.new(); t.inner_radius = 0.66; t.outer_radius = 0.71; t.rings = 4; t.ring_segments = 4
	var s := MeshInstance3D.new(); s.name = "anello"; s.mesh = t; s.rotation.y = PI / 4; s.position.y = 0.03; s.material_override = anello(genere); s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; su.add_child(s)


static func _scintilla() -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED; m.billboard_keep_scale = true
	m.albedo_texture = Effetti.ALONE; m.albedo_color = Punti.colore(Punti.NASCOSTO); m.no_depth_test = true; return m


func _process(_dt: float) -> void:
	if _luci.is_empty(): return
	var t := Time.get_ticks_msec() / 1000.0
	for s in _luci: var k := pow(maxf(0.0, sin(t * 2.2 + s.get_meta("fase"))), 6.0); s.scale = Vector3.ONE * (0.25 + 0.95 * k); (s.material_override as StandardMaterial3D).albedo_color.a = 0.15 + 0.85 * k


## Il punto piu piano sopra il mobile, vicino al centro della casella, nel sistema della casella. Senza mobile: a terra.
func _appoggio(c: Vector2i, mobile: MeshInstance3D) -> Vector3:
	if mobile == null or mobile.mesh == null: return Vector3.ZERO
	var tri := mobile.mesh.generate_triangle_mesh(); var inv := mobile.transform.affine_inverse(); var giu := (inv.basis * Vector3.DOWN).normalized(); var qui := Mappa.at(c); var meglio := Vector3.ZERO; var costo := INF
	for x in range(-3, 4): for z in range(-3, 4):
		var o := Vector2(x, z) * 0.1; var alti: Array[float] = []
		for d: Vector2 in [Vector2.ZERO, LARGA, -LARGA, Vector2(LARGA.x, -LARGA.y), Vector2(-LARGA.x, LARGA.y)]:
			var h := tri.intersect_ray(inv * (qui + Vector3(o.x + d.x, 3.0, o.y + d.y)), giu)
			if h.is_empty(): break
			alti.append((mobile.transform * (h.position as Vector3)).y - qui.y)
		if alti.size() < 5: continue
		var k: float = (alti.max() - alti.min()) * 6.0 + o.length()
		if k < costo: costo = k; meglio = Vector3(o.x, alti.max(), o.y)
	return meglio if costo < INF else Vector3(0, (mobile.transform * mobile.mesh.get_aabb()).end.y - qui.y, 0)


## Il mobile sotto non c'e piu: la cassetta cade a terra.
func cade(dove: Vector3) -> void:
	for c: Vector2i in cose:
		var q := cose[c].get_node_or_null("cassetta") as MeshInstance3D
		if q == null or q.position.y < 0.05 or Vector2(dove.x - c.x - 0.5, dove.z - c.y - 0.5).length() > 1.1 or _mappa.board.is_crate(c): continue
		var t := q.create_tween(); t.tween_property(q, "position:y", 0.0, 0.38).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT); t.parallel().tween_property(q, "rotation_degrees:y", q.rotation_degrees.y + 40, 0.38)
