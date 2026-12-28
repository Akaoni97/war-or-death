class_name SaccoAddosso
extends BoneAttachment3D
## Il sacco di soldi in spalla, sopra a zaino e seconda arma. Si vede da lontano chi ce l'ha.

static func metti(p: Pedina, si: bool) -> void:
	var c: SaccoAddosso = p.ossa.get_node_or_null("sacco")
	if si == (c != null): return
	if not si: c.name = "via"; c.queue_free(); return
	c = SaccoAddosso.new(); c.name = "sacco"; p.ossa.add_child(c); c.bone_idx = Scheletro.CHS
	var n := SaccoSoldi.nuovo(1.12); n.basis = Basis(Vector3.UP, PI) * Basis(Vector3.BACK, 0.30) * n.basis; n.position = Vector3(-0.09, 0.98, -ArmaAddosso.SCHIENA.get(p.ruolo, 0.285) - 0.17) - p.ossa.g[Scheletro.J_VITA]; c.add_child(n)
