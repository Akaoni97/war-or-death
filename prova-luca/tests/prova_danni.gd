extends SceneTree
## Danni che restano: il segno sta dove arriva il colpo, le coperture non cambiano, a partita nuova tutto e intero. Senza schermo.
var bad := 0
func ok(n: String, v: bool) -> void:
	print("OK      " if v else "ERRORE  ", n)
	if not v: bad += 1
func _init() -> void: _run()
func _regole(b: Board) -> Array:
	var r := []
	for x in 24: for y in 18:
		var c := Vector2i(x, y); r.append(b.is_walkable(c)); r.append(c != Vector2i(12, 7) and b.is_covered(c, Vector2i(12, 7))); r.append(b.has_line_of_sight(Vector2i(8, 8), c))
	return r
func _run() -> void:
	await process_frame; Impostazioni.percorso = "user://prova_impostazioni.cfg"; Engine.time_scale = 4.0
	var g: Node = load("res://partita/partita.tscn").instantiate(); g.map = Mappa.new(); root.add_child(g); g.start(false); await create_timer(0.5).timeout
	var ef: Effetti = g.effetti; var d: Danni = ef.danni; ok("il magazzino ha i danni", d != null and d.casse.size() == 4 and g.map.board.cose.values().count("p_cassa_m") == 4 and d._muri.size() == g.map.walls.size())
	var sh: String = (d.casse.keys()[0].material_override as ShaderMaterial).shader.code; ok("il materiale delle casse ha i buchi", "scavo5" in sh and "discard" in sh and sh.count("\tALBEDO = c * mix(") == 1)
	var regole := _regole(g.map.board)
	# un colpo a vuoto con il muro dietro finisce sul muro, non a terra
	var a := Vector3(10.5, 1.0, 7.5); var r := d.colpo(a, Vector3(10.6, 0.05, 2.7), Vector3(0, 0, -1), false, 1.0); ok("il colpo si ferma sul muro", r.cosa == "muro" and absf(r.pos.z - 3.06) < 0.01 and r.normale == Vector3(0, 0, 1) and d.fori == 1)
	var fuori := 0; var terra := 0
	for i in 200:
		var g2 := randf() * TAU; var dir := Vector3(cos(g2), 0, sin(g2)); var t := a + dir * randf_range(2, 6); t.y = 0.05; r = d.colpo(a, t, dir, false, 1.0)
		if r.cosa == "terra": terra += 1
		if r.cosa == "muro" and r.nodo == null and not d._muri.any(func(b: AABB) -> bool: return b.grow(0.001).has_point(r.pos)): fuori += 1
	ok("200 colpi: segni sempre su una superficie, %d a terra" % terra, fuori == 0 and terra > 5 and terra < 120)
	# una cassa colpita a lungo si sfonda
	var cassa: MeshInstance3D; for n in d.casse: if n.position.distance_to(Vector3(13.5, 0, 9.5)) < 0.3: cassa = n
	d.pulisci(); r = d.colpo(Vector3(13.5, 1, 12), Vector3(13.5, -0.2, 9.6), Vector3(0, 0, -1), false, 1.0); var info: Dictionary = d.casse[cassa]
	ok("la cassa si scava nel punto colpito", r.nodo == cassa and info.scavi.size() == 1 and (cassa.transform * Vector3(info.scavi[0].x, info.scavi[0].y, info.scavi[0].z)).distance_to(r.pos) < 0.001 and not info.sfondata)
	for i in 40: d.colpo(Vector3(13.5 + randf_range(-0.2, 0.2), 1, 12), Vector3(13.5, -0.2, 9.6), Vector3(0, 0, -1), false, 1.0)
	ok("i colpi vaganti non la fanno sembrare rotta", d.ripari[cassa].stadio == 0 and info.scavi.size() <= Danni.SCAVI and info.scavi.all(func(s: Vector4) -> bool: return s.w <= Danni.GRAFFIO + 0.001))
	d.rovina([Vector2i(13, 9)], 1, Vector3(13.5, 0, 12)); ok("rotta quando lo dicono le regole", d.ripari[cassa].stadio == 1 and cassa.visible and cassa.transform != info.base)
	ef.esplosione(Vector3(14.5, 0, 7.5)); await create_timer(12.0).timeout; ok("i pezzi si fermano a terra e non pesano piu", d.rottami._svegli.is_empty() and d._dondola.is_empty() and not d.is_processing())
	ok("caselle, coperture e vista uguali", _regole(g.map.board) == regole)
	# il barile puo sparire: niente fori in aria
	d.pulisci(); var b: Node3D = g.map.barili_vista[Vector2i(16, 13)]; var p := b.position; r = d.ostacolo(p + Vector3(-1.2, 0.4, 0.05), p + Vector3(0.3, 0.4, 0.05)); ok("il barile ferma i colpi", r.get("nome") == "p_barile_m"); d._segna(r, 1.0); ok("ma non tiene i fori", d.fori == 0); b.visible = false; ok("esploso, non ferma piu niente", d.ostacolo(p + Vector3(-0.8, 0.4, 0.05), p + Vector3(0.3, 0.4, 0.05)).is_empty()); b.visible = true
	for i in Danni.FORI + 40: d.colpo(a, Vector3(10.6, 0.05, 2.7), Vector3(0, 0, -1), false, 1.0)
	ok("oltre il massimo i vecchi lasciano il posto", d._fori.visible_instance_count == Danni.FORI and d.rottami._mm.sasso.visible_instance_count <= Rottami.FORME.sasso.max)
	# lo sparo vero della partita
	d.pulisci(); var u: Unit = g.battle.units[1]; var v: Unit = g.battle.units[6]; u.cell = Vector2i(10, 6); v.cell = Vector2i(10, 3); for x in [u, v]: g.pieces[x.id].cell = x.cell; g.pieces[x.id].position = Mappa.at(x.cell); g.pieces[x.id].visible = true
	await g._shot({unit = 1, target = 6, hit = false, damage = 0, absorbed = 0}); ok("in partita un tiro a vuoto lascia i fori (%d)" % d.fori, d.fori == g.pieces[1].raffica[0])
	g.start(false); ok("partita nuova: tutto intero", d.fori == 0 and d.pezzi == 0 and d.ripari[cassa].stadio == 0 and info.scavi.is_empty() and cassa.transform == info.base)
	var t := Time.get_ticks_usec(); for i in 100: d.ostacolo(a, a + Vector3(randf_range(-8, 8), -0.5, randf_range(-8, 8)))
	print("costo: %.0f microsecondi a proiettile" % ((Time.get_ticks_usec() - t) / 100.0)); print("ERRORI %d" % bad); quit(bad)
