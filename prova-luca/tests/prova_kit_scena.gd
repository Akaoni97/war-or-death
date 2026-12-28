extends SceneTree
## Il kit del Medico tattico sulla pedina: la cassetta lascia la schiena, si apre a terra sotto le mani, si richiude quando si alza, sparisce se cade.
var bad := 0
func _init() -> void: _run()
func ok(n: String, v: bool) -> void:
	print("OK      " if v else "ERRORE  ", n)
	if not v: bad += 1
func nuova(r: Unit.Role) -> Pedina:
	var p := Pedina.new(); root.add_child(p); p.setup(Unit.new(0, 0, r, Vector2i(3, 3)), StandardMaterial3D.new(), Color.BLUE); p.show(); return p
func palmo_dal_kit(p: Pedina) -> float:
	var d := 0.0; var c := p.kit.global_transform * Vector3(0, 0.10, 0.04)
	for v in p.ossa.palmi(): d = maxf(d, v.distance_to(c))
	return d
func aspetta(s: float) -> void: await create_timer(s).timeout


func _run() -> void:
	await process_frame
	var b := TavolaCarte.new(Vector2i(8, 8)); b.add_wall(Vector2i(3, 3), Vector2i(3, 4))
	var p := nuova(Unit.Role.FIELD_MEDIC); p.face(Vector2i(0, 1)); p.rest(b); await aspetta(0.5)
	ok("in piedi: cassetta sulla schiena, niente a terra", p._dorso.visible and not p.kit.aperto() and p.posa != "kit")
	p.in_ginocchio = true; p.apre_kit(b); ok("davanti a un muro si gira dove c'e posto", p.verso != Vector2i(0, 1) and p.verso == p.kit.verso); await aspetta(KitCampo.PRONTO + 0.5)
	p.rest(b); await aspetta(0.6)
	ok("kit aperto: a terra si, sulla schiena no", p.kit.aperto() and not p._dorso.visible and p.posa == "kit")
	ok("le mani ci arrivano (%.2f m)" % palmo_dal_kit(p), palmo_dal_kit(p) < 0.24)
	ok("resta davanti a lui (%.2f m)" % Vector2(p.kit.position.x, p.kit.position.z).length(), Vector2(p.kit.position.x, p.kit.position.z).length() < 0.5)
	var prima := p.ossa.palmi()[0]; for i in 12: p.respira(0.08)
	ok("le mani non stanno ferme", prima.distance_to(p.ossa.palmi()[0]) > 0.005)
	p.soccorre(); await aspetta(1.2); ok("cura, e torna sul kit", p.posa == "kit" and p.kit.aperto())
	p.in_ginocchio = false; p.rest(b); await aspetta(0.9); ok("si rialza: kit chiuso e di nuovo sulla schiena", not p.kit.aperto() and p._dorso.visible and p.posa == "ready")
	p.in_ginocchio = true; p.rest(b); ok("chi rientra lo trova gia aperto", p.kit.aperto() and not p._dorso.visible)
	p.visible = false; ok("se lui non si vede, non si vede il kit", not p.kit.is_visible_in_tree()); p.visible = true
	p.hp = 0; p.die(0.1); ok("se cade, il kit sparisce subito", not p.kit.aperto() and p._dorso.visible)
	var m := nuova(Unit.Role.MEDIC); m.in_ginocchio = true; m.rest(b); ok("il Medico non ha il kit", m.kit == null and m.posa == "kneel")
	ok("tre medici, tre figure", p.fig.mesh != m.fig.mesh and nuova(Unit.Role.RESCUER).fig.mesh not in [p.fig.mesh, m.fig.mesh])
	print("--- ", "TUTTO OK" if bad == 0 else "%d ERRORI" % bad); quit(bad)
