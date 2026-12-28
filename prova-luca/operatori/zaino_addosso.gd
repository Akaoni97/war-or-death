class_name ZainoAddosso
extends BoneAttachment3D
## Lo zaino da raccogliere (carte/zaino.gd) in spalla: color sabbia, piu grande di quelli che i soldati hanno gia, cosi da lontano si vede chi ce l'ha.

const GROSSO := 0.20           # quanto sporge in fuori


static func metti(p: Pedina, si: bool, mat: Material) -> void:
	var c: Node3D = p.ossa.get_node_or_null("zaino_trovato"); var sacco: Node3D = p.ossa.get_node_or_null("sacco")
	if si == (c != null): return
	if sacco != null: for n: Node3D in sacco.get_children(): n.position.z += GROSSO * (-1.0 if si else 1.0)   # il sacco della Banca ci sta sopra
	if not si: c.name = "via"; c.queue_free(); return
	var a := ZainoAddosso.new(); a.name = "zaino_trovato"; p.ossa.add_child(a); a.bone_idx = Scheletro.CHS
	var n := modello(); n.material_override = mat; n.position = Vector3(0, 0.93, -ArmaAddosso.SCHIENA.get(p.ruolo, 0.285) - 0.055) - p.ossa.g[Scheletro.J_VITA]; n.rotation = Vector3(0, PI, 0); n.scale = Vector3.ONE * 0.92; a.add_child(n)


static func modello() -> MeshInstance3D:
	var n := MeshInstance3D.new(); n.mesh = load("res://mappe/modelli/p_zaino_m.res"); return n
