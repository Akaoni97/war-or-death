extends SceneTree
## Modelli dei ruoli e animazioni: ognuno ha il suo, le mani restano sull'arma, i movimenti finiscono dove devono e poi si fermano.
var bad := 0
func ok(n: String, v: bool) -> void:
	if not v: bad += 1; print("ERRORE ", n)
func testa(p: Pedina) -> float: return (p.fig.transform * p.ossa.get_bone_global_pose(Scheletro.HEAD).origin).y
func _init() -> void: _run()
func _run() -> void:
	await process_frame
	var seen := {}; var board := Board.new(Vector2i(8, 6)); board.add_crate(Vector2i(2, 3)); var ps: Array[Pedina] = []
	for role: Unit.Role in Unit.Role.values().filter(func(r: int) -> bool: return r != Unit.Role.DOG):   # il cane robot ha il suo scheletro: prova_operatori_scena.gd
		var p := Pedina.new(); root.add_child(p); p.setup(Unit.new(0, 0, role, Vector2i(2, 2)), StandardMaterial3D.new(), Color.BLUE); ps.append(p)
		# Medico tattico e Soccorritore aspettano il modello di Nicholas (AVVISI.md) e fino ad allora hanno quello del Medico: quando c'e, togliere l'eccezione
		var m := p.fig.mesh; ok("modello ripetuto " + m.resource_path, not seen.has(m.resource_path) or role in [Unit.Role.FIELD_MEDIC, Unit.Role.RESCUER] and m == ps[Unit.Role.MEDIC].fig.mesh); seen[m.resource_path] = true
		ok("versioni leggere " + m.resource_path, RenderingServer.mesh_get_surface(m.get_rid(), 0).get("lods", []).size() >= 3)
		# a riposo lo scheletro non deve deformare niente: solo il braccio sinistro si aggiusta un po' sull'arma che tiene
		var storto := 0.0
		for i in p.ossa.get_bone_count():
			var d := p.ossa.get_bone_global_pose(i) * p.ossa.get_bone_global_rest(i).affine_inverse(); var gira := d.basis.get_rotation_quaternion().get_angle()
			if i in [Scheletro.FL - 1, Scheletro.FL]: ok("braccio sinistro girato di %.1f gradi, ruolo %d" % [rad_to_deg(gira), role], gira < deg_to_rad(12)); continue
			storto = maxf(storto, d.origin.length() + gira)
		ok("riposo deformato di %.3f, ruolo %d" % [storto, role], storto < 0.02)
		for k in ["ready", "aim", "kneel"]: _mani(p, p._pose[k], k)
		for i in 20: _mani(p, Scheletro.corsa(i / 20.0), "corsa %d" % i)
		p.ossa.applica(p._ora)
		p.rest(board); ok("accanto a un riparo si inginocchia", p.posa == "kneel")
	await create_timer(0.8).timeout
	for p in ps: ok("fermo in ginocchio", not p.is_processing() and p.ossa.get_bone_global_pose(Scheletro.PEL).origin.y < 0.6)
	var a := ps[0]; await a.step(Vector2i(3, 2), true); await a.step(Vector2i(4, 2), true); a.rest(board)
	ok("arriva nella casella", a.position.is_equal_approx(Mappa.at(Vector2i(4, 2))) and a.cell == Vector2i(4, 2) and a.posa == "ready")
	await create_timer(0.8).timeout; ok("dopo la corsa si ferma", not a.is_processing() and a._corsa == 0.0)
	a.pose("aim_m"); await create_timer(0.4).timeout; ok("rinculo", a._rinculo > 0 or a._spari > 0); a.rest(board); a.hp -= 1; ok("accusa il colpo", a._colpito > 0)
	await create_timer(0.8).timeout; ok("dopo il colpo si ferma", not a.is_processing())
	a.hp = 0; await a.die(); ok("caduto: sparisce sdraiato", not a.visible and a.corpo.caduto and testa(a) < 0.35)
	# rianimato (bozza carte): torna in piedi
	a.visible = true; a.position = Mappa.at(a.cell); a.face(Vector2i(1, 0)); a.rest(board); await create_timer(0.8).timeout
	ok("si rialza", absf(a.fig.rotation.x) < 0.01 and a.ossa.get_bone_global_pose(Scheletro.HEAD).origin.y > 1.4 and a.corpo == null and a._base.visible)
	print("modelli ", seen.size(), " | ERRORI ", bad); quit(mini(bad, 1))
func _mani(p: Pedina, posa: Scheletro.Posa, n: String) -> void:
	p.ossa.applica(posa); var g := p.ossa.g
	for i in 2:   # il polso in fondo all'avambraccio e quello del guanto che stringe l'arma sono lo stesso punto
		var pol: int = [Scheletro.J_POL, Scheletro.J_POR][i]; var fa := p.ossa.get_bone_global_pose(Scheletro.FL + i * 2)
		var d := (fa * (g[pol] - g[pol - 1])).distance_to(p.ossa.dell_arma(p.arma.punti[ArmaInMano.SINISTRA + i])); ok("%s: polso staccato di %.3f in %s" % [p.arma.nome, d, n], d < 0.03)
