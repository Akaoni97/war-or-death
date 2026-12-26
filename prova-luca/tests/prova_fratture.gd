extends SceneTree

var errori := 0

func verifica(ok: bool, testo: String) -> void:
	print("OK " if ok else "ERRORE ", testo)
	if not ok: errori += 1

func _init() -> void:
	await process_frame
	var f := preload("res://effetti/fratture.gd").new()
	var mondo := Node3D.new()
	root.add_child(mondo)
	f.prepara(mondo, null, Vector2(24,18))
	var r := {pos=Vector3.ZERO, normale=Vector3.BACK, cosa="muro", nodo=null, limiti=AABB(Vector3(-0.5,-0.5,-0.1), Vector3(1,1,0.1))}
	f.incidi(r, 1)
	await process_frame
	var prima: float = f.strati[mondo].mesh.get_aabb().size.length()
	r.pos.x = 0.05
	f.incidi(r, 1)
	await process_frame
	verifica(f.zone.size() == 1 and f.strati[mondo].mesh.get_aabb().size.length() > prima, "colpi vicini allargano il danno")
	f.incidi(r, 1, true)
	verifica(f.zone[0].bruciato and f.zone[0].energia == 5, "scoppio e annerimento")
	r.pos.x = 0.46
	f.incidi(r, 1, true)
	await process_frame
	verifica(f.zone.size() == 2 and f.strati[mondo].mesh.get_aabb().end.x < 0.52, "danni distinti e limitati dalla parete")
	r.normale = Vector3.FORWARD
	f.incidi(r, 1)
	verifica(f.zone.size() == 3, "facce opposte separate")
	f.pulisci()
	var n := MeshInstance3D.new()
	n.mesh = BoxMesh.new()
	n.rotation.y = 0.42
	n.scale = Vector3(1.2,0.8,1)
	mondo.add_child(n)
	r = {nodo=n, pos=n.transform * Vector3(0,0,0.5), normale=n.basis.z, triangoli=n.mesh.generate_triangle_mesh(), cosa="metallo"}
	for nome in ["p_cassa_m", "p_barile_m"]:
		r.nome = nome
		f.incidi(r, 1)
	verifica(f.zone.is_empty(), "nessun doppione su casse e barili")
	for tipo in ["legno", "metallo", "sacco", "muro", "vetro", "terra"]:
		r.nome = "p_monitor_m" if tipo == "vetro" else "p_prova_m"
		r.cosa = "metallo" if tipo == "vetro" else tipo
		f.incidi(r, 1)
		await process_frame
		verifica(f.zone[0].tipo == tipo and f.strati[n].get_parent() == n and f.strati[n].mesh.get_aabb().size.z > 0, "rilievo locale " + tipo)
		f.stacca(n)
	verifica(f.zone.is_empty() and f.strati.is_empty(), "sgancio al cambio di forma")
	var inizio := Time.get_ticks_usec()
	for i in 100:
		f.incidi({pos=Vector3(i,0,0), normale=Vector3.UP, cosa="terra", nodo=null}, 1)
	f._pubblica()
	print("100 impatti in microsecondi ", Time.get_ticks_usec() - inizio)
	verifica(f.zone.size() == f.LIMITE and f.strati.size() == 1, "memoria limitata e superfici raggruppate")
	f.pulisci()
	await process_frame
	verifica(mondo.get_child_count() == 1 and n.get_child_count() == 0, "nessun residuo a partita nuova")
	mondo.free()
	quit(errori)
