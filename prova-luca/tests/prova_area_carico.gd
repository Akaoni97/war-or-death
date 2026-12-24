extends SceneTree
## L'area di carico del Magazzino: regole del cassone, strade, cassa premio, luci che si rompono, computer che ci passa.
## Uso: godot --headless --path . -s res://tests/prova_area_carico.gd
var bad := 0
func ok(n: String, v: bool) -> void:
	print("OK      " if v else "ERRORE  ", n)
	if not v: bad += 1

func passi(b: Board, da: Vector2i, a: Vector2i) -> int: return Cpu.distances(b, [a] as Array[Vector2i]).get(da, 999)

func _init() -> void: _run()
func _run() -> void:
	await process_frame; var m := Mappa.new(); m.build_rules(); var b := m.board; var r := Mappa.RIMORCHIO
	ok("nel cassone si cammina, da una testa all'altra", r.all(func(c: Vector2i) -> bool: return b.is_walkable(c)) and passi(b, Vector2i(10, 16), Vector2i(16, 16)) == 6)
	ok("dalle sponde non si passa e non si vede", r.all(func(c: Vector2i) -> bool: return b.has_wall(c, c + Vector2i.UP) and b.has_wall(c, c + Vector2i.DOWN) and not b.has_line_of_sight(c, c + Vector2i(0, -2))))
	ok("dalle teste si vede fino in fondo, e senza riparo", b.has_line_of_sight(Vector2i(10, 16), Vector2i(15, 16)) and not b.is_covered(Vector2i(15, 16), Vector2i(10, 16)) and not b.is_covered(Vector2i(11, 16), Vector2i(16, 16)))
	ok("le sponde non diventano muri di mattoni", not m.walls.any(func(w: Array) -> bool: return w[0] in r or w[1] in r))
	var libere := 0; var isolate := []; var vie := Cpu.distances(b, [Vector2i(3, 8)] as Array[Vector2i])
	for x in range(6, 24): for y in range(14, 18): if b.is_walkable(Vector2i(x, y)): libere += 1; if not vie.has(Vector2i(x, y)): isolate.append(Vector2i(x, y))
	ok("nessuna casella isolata (%d libere) %s" % [libere, isolate], isolate.is_empty() and libere > 35)
	ok("le due porte del capannone restano aperte", passi(b, Vector2i(10, 13), Vector2i(10, 14)) == 1 and passi(b, Vector2i(17, 13), Vector2i(17, 14)) == 1)
	for c in Carte.CASSE: if not (b.is_crate(c) and Board.DIRS.any(func(d: Vector2i) -> bool: return vie.has(c + d) and not b.has_wall(c, c + d))): ok("cassa con carta raggiungibile %s" % c, false)
	var premio := Vector2i(12, 17); var quanto := []
	for s in 2:
		var corta := 999
		for u: Vector2i in m.partenze[s]: for d in Board.DIRS: if b.in_bounds(premio + d) and b.is_walkable(premio + d) and not b.has_wall(premio, premio + d): corta = mini(corta, passi(b, u, premio + d))
		quanto.append(corta)
	ok("la cassa premio e alla stessa distanza, passo piu passo meno: blu %d, rossi %d passi" % quanto, premio in Carte.CASSE and absi(quanto[0] - quanto[1]) <= 1)
	for t in 2: for i in Mappa.GIRO[t].size(): if not vie.has(Mappa.GIRO[t][i]): ok("tappa del computer raggiungibile", false)
	# il computer ci passa davvero, e con tutta la squadra
	var P: GDScript = load("res://partita/partita_carte.gd"); var passate := 0; var insieme := 0; var partite := 0
	for g in 48:   # con le gittate della v0.65 ci passa in quasi una partita su due, in 2 o piu circa una su 9: si gioca finche succede
		if g >= 12 and insieme >= 2: break
		partite += 1; seed(g); var bt = P.crea(TavolaCarte.da(b), 50 + g); var ai := [P.crea_cpu(0), P.crea_cpu(1)]; ai[1].giro.assign(Mappa.GIRO[1]); var k := 0; var visti := {}
		while not bt.is_over and k < 6000: k += 1; bt.apply(ai[bt.current_team].choose(bt)); for u in bt.living(1): if u.cell.y >= 14: visti[u.id] = true
		passate += int(not visti.is_empty()); insieme = maxi(insieme, visti.size())
	ok("il computer a volte passa di qui (%d partite su %d, fino a %d soldati)" % [passate, partite, insieme], passate >= 1 and passate < partite and insieme >= 2)
	# a schermo
	var g: Node = load("res://partita/partita.tscn").instantiate(); g.map = Mappa.new(); root.add_child(g); g.start(false); await create_timer(0.2).timeout; var d: Danni = g.effetti.danni
	var luce := func(p: Vector3) -> Light3D: return g.map.find_children("*", "SpotLight3D", true, false).filter(func(l: Node3D) -> bool: return l.position.distance_to(p) < 0.1)[0]
	var lamp: Light3D = luce.call(Mappa.LAMPIONE); var fari: Light3D = luce.call(Mappa.FARI_CAMION); ok("lampione e fari accesi", lamp.visible and fari.visible)
	d.colpito.emit("metallo", Vector3(12, 0.5, 15.5)); ok("un colpo lontano non spegne i fari", fari.visible)
	var colpo: Dictionary = d.ostacolo(Vector3(5, 0.5, 16.3), Vector3(9, 0.5, 16.3)); ok("un colpo sul muso arriva alla motrice", colpo.get("nome", "") == "p_motrice_m")
	d.colpito.emit(colpo.cosa, colpo.pos); ok("e spegne i fari", not fari.visible)
	d.rovina([Vector2i(13, 14)], 2, Vector3(13, 0, 17)); ok("lampione rotto: fa ancora luce", lamp.visible); d.rovina([Vector2i(13, 14)], 3, Vector3(13, 0, 17)); ok("lampione distrutto: buio", not lamp.visible)
	g.start(false); await create_timer(0.2).timeout; ok("partita nuova: tutto riacceso", lamp.visible and fari.visible)
	# ogni faro guarda dove va la sua luce, e il camion ha un fascio per lampada
	var amb: Ambiente = get_first_node_in_group("atmosfera"); var giusti := 0
	for f in Ambiente.FARI:
		for n in g.map.find_children("*", "MeshInstance3D", true, false):
			if n.mesh and n.mesh.resource_path.get_file() == "p_faro_m.res" and n.position.distance_to(Vector3(f[0].x, n.position.y, f[0].z)) < 0.3:
				var va: Vector3 = f[1] - f[0]; va.y = 0; giusti += int(n.global_basis.z.normalized().dot(va.normalized()) > 0.98)
	ok("i due fari del piazzale guardano dove fanno luce", giusti == 2)
	ok("il camion ha due fasci, dritti davanti al muso", amb._coni.size() == 5 and [-3, -2].all(func(i: int) -> bool: return amb._coni[i].position.x < 7.0 and absf(absf(amb._coni[i].position.z - 16.5) - 0.37) < 0.05))
	d.colpito.emit(colpo.cosa, colpo.pos); ok("un colpo li spegne tutti e due", not amb._coni[-3].visible and not amb._coni[-2].visible)
	ok("suono della claymore al suo posto", ResourceLoader.exists("res://audio/effetti/mat_claymore.ogg"))
	print("ERRORI %d" % bad); quit(1 if bad else 0)
