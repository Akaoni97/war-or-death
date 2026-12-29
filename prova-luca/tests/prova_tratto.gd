extends SceneTree
## Le linee tratteggiate della mappa non possono crescere senza fine (crash del 29/12/2026 sul Colosso: memoria video finita).
## Uso: godot --headless --path . -s tests/prova_tratto.gd
var bad := 0
func ok(n: String, v: bool) -> void: print("OK      " if v else "ERRORE  ", n); bad += int(not v)
func _init() -> void: _run()


func _file(dir: String, out: Array) -> Array:
	for f in DirAccess.get_files_at(dir): if f.ends_with(".gd"): out.append(dir.path_join(f))
	for d in DirAccess.get_directories_at(dir): if d not in ["tests", "strumenti", ".godot"]: _file(dir.path_join(d), out)
	return out


func _run() -> void:
	await process_frame; var s := Rect2(0, 0, 1920, 1080)
	var fuori := _file("res://", []).filter(func(f: String) -> bool: return f != "res://interfaccia/tratto.gd" and "draw_dashed_line(" in FileAccess.get_file_as_string(f)); ok("i tratteggi passano tutti da Tratto.linea: %s" % [fuori], fuori.is_empty())
	ok("una linea normale resta com'e", Tratto.taglia(Vector2(10, 20), Vector2(900, 700), s) == PackedVector2Array([Vector2(10, 20), Vector2(900, 700)]))
	var t := Tratto.taglia(Vector2(960, 540), Vector2(5e7, 540), s); ok("una lunghissima si ferma al bordo", t.size() == 2 and t[0] == Vector2(960, 540) and is_equal_approx(t[1].x, 1980.0) and is_equal_approx(t[1].y, 540.0))
	ok("fuori dallo schermo niente", Tratto.taglia(Vector2(-9e6, -500), Vector2(9e6, -500), s).is_empty()); ok("numeri rotti niente", Tratto.taglia(Vector2(INF, 0), Vector2.ZERO, s).is_empty() and Tratto.taglia(Vector2.ZERO, Vector2(NAN, 0), s).is_empty())
	# la telecamera vera, a tutti gli zoom, coi segnaposto sparsi per la mappa
	root.size = Vector2i(1920, 1080); var rig := CameraTavolo.new(); root.add_child(rig); await process_frame; rig.set_process(false); var r := RandomNumberGenerator.new(); r.seed = 7; var angoli := [Vector3(-0.42, 0.02, -0.42), Vector3(0.42, 0.02, -0.42), Vector3(0.42, 0.02, 0.42), Vector3(-0.42, 0.02, 0.42)]
	var prima := 0.0; var dopo := 0.0; var storte := 0; var perse := 0
	for dist: float in [26.0, 11.0, 8.0, 5.0, 3.5]:
		rig.dist = dist; rig.position = Vector3(12, 0, 8); var goal := rig.position; var segni: Array = []
		for k in 6000:
			if k % 90 == 0: goal = Vector3(r.randf_range(0, 24), 0, r.randf_range(0, 16)); segni = range(4).map(func(_i: int) -> Vector3: return Vector3(r.randi_range(0, 23) + 0.5, 0, r.randi_range(0, 15) + 0.5))
			rig.position = rig.position.lerp(goal, 1.0 - exp(-8.0 / 60.0)); rig._place()
			for d: Vector3 in segni:
				if rig.cam.is_position_behind(d): continue
				var a := PackedVector2Array(angoli.map(func(v: Vector3) -> Vector2: return rig.cam.unproject_position(d + v))); for i in 4: prima = maxf(prima, a[i].distance_to(a[(i + 1) % 4]))
				var q := Tratto.sullo_schermo(rig.cam, angoli.map(func(v: Vector3) -> Vector3: return d + v))
				if q.is_empty(): perse += int(Array(a).any(func(p: Vector2) -> bool: return s.has_point(p))); continue
				if Geometry2D.triangulate_polygon(q).is_empty(): storte += 1
				for i in 4: var l := Tratto.taglia(q[i], q[(i + 1) % 4], s); if l.size() == 2: dopo = maxf(dopo, l[0].distance_to(l[1]))
	ok("senza taglio si arrivava a milioni di pixel (%d)" % int(prima), prima > 1e6); ok("adesso mai oltre uno schermo e mezzo (%d)" % int(dopo), dopo > 0 and dopo < 6000); ok("nessuna figura storta (%d)" % storte, storte == 0); ok("niente di visibile e sparito (%d)" % perse, perse == 0)
	rig.queue_free(); print("PROVA TRATTO: ", "OK" if bad == 0 else "ERRORI %d" % bad); quit(bad)
