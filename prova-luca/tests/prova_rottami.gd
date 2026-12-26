extends SceneTree
## La fisica dei pezzi rotti: niente attraversa muri e pavimento, tutto si ferma, le esplosioni rimettono in moto, i soldati nascosti non si tradiscono. Senza schermo.
var bad := 0
func ok(n: String, v: bool) -> void:
	print("OK      " if v else "ERRORE  ", n)
	if not v: bad += 1
func _init() -> void: _run()
func _tutti(r: Rottami) -> Array:
	var t := []
	for f in r._corpi: t.append_array(r._corpi[f])
	return t
## Si aspetta che i pezzi si fermino contando i passi della fisica, non i secondi: a macchina carica l'orologio corre avanti da solo. Dopo 6 s (STANCO) si fermano per forza: 7 bastano sempre.
func _fermi(r: Rottami) -> void:
	for i in 7 * Engine.physics_ticks_per_second:
		await physics_frame
		if r._svegli.is_empty(): return
func _passi(secondi: float) -> void:
	for i in int(secondi * Engine.physics_ticks_per_second): await physics_frame
func _run() -> void:
	await process_frame; Impostazioni.percorso = "user://prova_impostazioni.cfg"
	var g: Node = load("res://partita/partita.tscn").instantiate(); g.map = Mappa.new(); root.add_child(g); var t0 := Time.get_ticks_msec(); g.start(false); await process_frame
	var d: Danni = g.effetti.danni; var r: Rottami = d.rottami; ok("motore fisico Jolt", ProjectSettings.get_setting("physics/3d/physics_engine") == "Jolt Physics"); ok("senza danni non lavora", not r.is_physics_processing() and r._fissi.size() == 1 + d._muri.size() + d._cose.size())
	# assi lanciate forte contro un muro: restano dalla loro parte. Seme fisso: la fisica ripete sempre lo stesso lancio.
	# Il 123 e scelto apposta: con la tolleranza di serie di Jolt (penetration_slop, 2 cm) un'asse resta affondata nel pavimento
	seed(123)
	for i in 24: r.lancia("asse", Vector3(0.45, 0.024, 0.11), Color.WHITE, Transform3D(Basis(Vector3.UP, i), Vector3(10.2 + 0.03 * i, 0.5, 4.2)), Vector3(randf_range(-0.6, 0.6), 1.0, -9.0), Vector3(3, i, 2))
	await _fermi(r); var a := _tutti(r); ok("24 assi contro il muro: nessuna passa", a.all(func(c: Dictionary) -> bool: return c.dove.origin.z > 3.0))
	ok("nessuna sotto il pavimento o in aria", a.all(func(c: Dictionary) -> bool: return c.dove.origin.y > 0.0 and c.dove.origin.y < 1.3)); ok("tutte ferme, nessun costo", r._svegli.is_empty())
	var mucchio := a.filter(func(c: Dictionary) -> bool: return c.dove.origin.y > 0.03).size(); ok("si accatastano o si appoggiano (%d su 24)" % mucchio, mucchio >= 3)
	# un'esplosione vicina le rimette in moto, dietro il muro no
	var z: float = a[0].dove.origin.z; r.lancia("asse", Vector3(0.4, 0.024, 0.1), Color.WHITE, Transform3D(Basis.IDENTITY, Vector3(10.5, 0.1, 2.4)), Vector3.ZERO, Vector3.ZERO); var dietro: Dictionary = r._corpi.asse[-1]; await _fermi(r); var fermo: Vector3 = dietro.dove.origin
	r.spinta(Vector3(10.5, 0, 4.0), 2.6, 5.5); ok("l'esplosione rilancia le assi", r._svegli.size() >= 12); await _passi(1.0); ok("il muro ripara quelle dietro", dietro.dove.origin.distance_to(fermo) < 0.02)
	# i soldati: chi si vede scansa i pezzi, chi e nascosto no
	r.pulisci(); ok("pulisci toglie tutto", _tutti(r).is_empty() and r.lanciati == 0)
	for vede in [false, true]:
		r.pulisci(); var p: Node3D = g.pieces[1]; p.visible = vede; p.position = Vector3(10.5, 0, 7.6); r.lancia("asse", Vector3(0.45, 0.024, 0.11), Color.WHITE, Transform3D(Basis.IDENTITY, Vector3(10.5, 0.1, 6.6)), Vector3.ZERO, Vector3.ZERO); await _fermi(r)
		var asse: Dictionary = r._corpi.asse[0]; var era: Vector3 = asse.dove.origin; asse.t = 0.0; r.set_physics_process(true)
		for i in 60: p.position.z -= 0.03; await physics_frame
		var mossa: float = asse.dove.origin.distance_to(era); ok(("chi si vede sposta l'asse (%.2f m)" if vede else "chi e nascosto non la muove (%.2f m)") % mossa, mossa > 0.05 if vede else mossa < 0.01)
	# il barile: coperchi e lamiere, una volta sola
	d.pulisci(); var b: Node3D = g.map.barili_vista[Vector2i(16, 13)]; b.visible = false; d.scoppio(b.position); ok("il barile lascia 3 coperchi e 9 lamiere", r._corpi.coperchio.size() == 3 and r._corpi.lamiera.size() == 9); d.scoppio(b.position); ok("ma una volta sola", r._corpi.coperchio.size() == 3); b.visible = true
	# il massimo di tutto insieme
	d.pulisci()
	for i in 500: var f: String = Rottami.FORME.keys()[i % 6]; r.lancia(f, Vector3(0.1, 0.03, 0.06), Color.WHITE, Transform3D(Basis.IDENTITY, Vector3(8.0 + randf() * 5.0, 0.4 + randf(), 5.5 + randf() * 3.0)), Vector3(randf_range(-2, 2), 2, randf_range(-2, 2)), Vector3(3, 3, 3))
	var n := _tutti(r).size(); ok("mai oltre il massimo (%d corpi)" % n, n <= 382)
	for i in 5:   # il contatore del motore si aggiorna ogni secondo: si tiene tutto in volo per due e mezzo
		for c in _tutti(r): r._moto(c, Vector3(randf_range(-2, 2), 3, randf_range(-2, 2)), Vector3(3, 3, 3))
		await create_timer(0.5).timeout
	print("costo con %d pezzi tutti in volo: %.2f ms per passo" % [n, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0])
	await _fermi(r); ok("alla fine si ferma tutto", r._svegli.is_empty()); ok("nessuno fuori dal pavimento", _tutti(r).all(func(c: Dictionary) -> bool: return c.dove.origin.y > -0.05))
	print("ERRORI %d" % bad); quit(bad)
