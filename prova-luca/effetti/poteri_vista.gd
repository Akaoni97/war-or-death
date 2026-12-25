class_name PoteriVista
extends Node3D
## I poteri a mana sulla mappa: il cane robot, il colpo che trapassa, la spallata. Regole in BattagliaMana.

const CELESTE := Color(0.47, 0.80, 1.0)
var cane: PedinaCane
var _unita: UnitaCane


func pulisci() -> void: if cane != null: cane.queue_free(); cane = null


## Nasce ripiegato e si apre. Non sta tra i pezzi: per le regole e un oggetto, come la torretta.
func metti_cane(c: Vector2i, mat: Material, apre: bool) -> void:
	pulisci(); _unita = UnitaCane.new(0, 0, c); cane = PedinaCane.new(); add_child(cane); cane.setup(_unita, mat, CELESTE); cane.position = Mappa.at(c); cane.cell = c
	if apre: cane.accendi()
	else: cane.rest(null)


func cane_via(rotto: bool, effetti: Effetti) -> void:
	if cane == null: return
	var p := cane; cane = null
	if rotto: p._muore("sfinito", Vector3.ZERO, [] as Array[AABB]); effetti.polvere(p.position, 1.0); effetti.onda(p.position, Color(1.0, 0.72, 0.25, 0.8), 0.9, 0.35)
	var tw := create_tween(); tw.tween_interval(1.6 if rotto else 0.1); tw.tween_property(p, "scale", Vector3.ONE * 0.02, 0.35).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BACK); tw.tween_callback(p.queue_free)


## Una riga di luce sottile che resta un attimo dove e passato il colpo.
func scia(da: Vector3, a: Vector3, c: Color) -> void:
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; m.albedo_color = Color(c, 0.9)
	var b := BoxMesh.new(); b.size = Vector3(0.045, 0.045, da.distance_to(a)); var n := MeshInstance3D.new(); n.mesh = b; n.material_override = m; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(n); n.look_at_from_position((da + a) / 2, a)
	var tw := n.create_tween().set_parallel(); tw.tween_property(m, "albedo_color:a", 0.0, 0.45).set_ease(Tween.EASE_OUT); tw.tween_property(n, "scale", Vector3(0.2, 0.2, 1.0), 0.45); tw.chain().tween_callback(n.queue_free)


## Vola a parabola bassa. Se sbatte torna indietro di poco.
func vola(p: Node3D, da: Vector3, a: Vector3, dir: Vector3, urto: bool) -> void:
	p.position = da; var fine := a + (dir * 0.28 if urto else Vector3.ZERO); var alto := 0.35 + da.distance_to(a) * 0.16
	var tw := create_tween(); tw.tween_method(func(t: float) -> void: if is_instance_valid(p): p.position = da.lerp(fine, t) + Vector3(0, 4 * alto * t * (1 - t), 0), 0.0, 1.0, 0.30)
	if urto: tw.tween_property(p, "position", a, 0.12)
