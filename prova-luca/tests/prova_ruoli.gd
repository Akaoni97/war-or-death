extends SceneTree
## Ogni ruolo ha il suo modello nelle tre pose, diverso dagli altri e con le versioni leggere per quando e lontano.
func _init() -> void:
	var bad := 0; var seen := {}; var board := Board.new(Vector2i(6, 6)); board.add_crate(Vector2i(2, 3))
	for role in Unit.Role.values():
		var p := Pedina.new(); root.add_child(p); p.setup(Unit.new(0, 0, role, Vector2i(2, 2)), StandardMaterial3D.new(), Color.BLUE)
		for k in ["ready", "aim", "kneel"]:
			p.pose(k + "_m"); var m: Mesh = p.fig.mesh
			if m == null: bad += 1; print("ERRORE manca ", role, " ", k); continue
			if seen.has(m.resource_path): bad += 1; print("ERRORE modello ripetuto ", m.resource_path)
			seen[m.resource_path] = true
			if RenderingServer.mesh_get_surface(m.get_rid(), 0).get("lods", []).size() < 3: bad += 1; print("ERRORE senza versioni leggere ", m.resource_path)
		p.rest(board); if not "kneel" in p.fig.mesh.resource_path: bad += 1; print("ERRORE accanto a un riparo non si inginocchia ", role)
		p.cell = Vector2i(5, 0); p.rest(board); if not "ready" in p.fig.mesh.resource_path: bad += 1; print("ERRORE allo scoperto non sta in piedi ", role)
	print("modelli ", seen.size(), " | ERRORI ", bad); quit(mini(bad, 1))
