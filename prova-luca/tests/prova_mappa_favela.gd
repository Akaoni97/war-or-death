extends SceneTree
## godot --headless --path . -s res://tests/prova_mappa_favela.gd
## Favela 24x16 a piani: pianta uguale per tutti e due, ogni tetto si raggiunge, i piani si usano davvero, in partita tutto sta alla sua altezza. Le regole dei piani: prova_quote.gd.
var bad := 0

func ok(n: String, v: bool) -> void:
	print("OK      " if v else "ERRORE  ", n)
	if not v: bad += 1

func _init() -> void: _run()

func _run() -> void:
	await process_frame; Impostazioni.percorso = "user://prova_impostazioni.cfg"; Mappa.file = "user://prova_favela.cfg"
	var m := MappaFavela.new(); m.build_rules(); _pianta(m); _partite(m); m.free(); await _schermo()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Mappa.file)); print("ERRORI ", bad); quit(bad)

func _pianta(m: MappaFavela) -> void:
	var b := m.board; ok("24x16", b.size == Vector2i(24, 16))
	ok("sei partenze a testa, a terra, libere, diverse, specchiate", range(2).all(func(t: int) -> bool: return m.partenze[t].size() == 6 and m.partenze[t].all(func(c: Vector2i) -> bool: return m.partenze[t].count(c) == 1 and b.is_walkable(c) and b.quota(c) == 0 and m._specchio(c) in m.partenze[1 - t])))
	ok("alla partenza nessuno in vista", m.partenze[0].all(func(a: Vector2i) -> bool: return m.partenze[1].all(func(c: Vector2i) -> bool: return not b.has_line_of_sight(a, c))))
	ok("2 casse di carte vere, una per parte, raggiungibili dal loro piano, specchiate", m.casse_carte.size() == 2 and m.casse_carte.all(func(c: Vector2i) -> bool: return b.is_crate(c) and m._specchio(c) in m.casse_carte and Board.DIRS.any(func(d: Vector2i) -> bool: return b.is_walkable(c + d) and not b.has_wall(c, c + d))))
	var passi := Cpu.distances(b, [m.partenze[0][0]] as Array[Vector2i]); var fuori := []; var sim := true; var alti := 0; var mute := []
	for y in b.size.y: for x in b.size.x:
		var c := Vector2i(x, y); var s := m._specchio(c); alti += int(b.quota(c) >= 2 and b.is_walkable(c))
		if b.is_walkable(c) and not passi.has(c): fuori.append(c)
		if b.quota(c) % 2 == 1 and m.sale(c) == Vector2i.ZERO: mute.append(c)
		sim = sim and b.is_crate(c) == b.is_crate(s) and b.rompibili.has(c) == b.rompibili.has(s) and b.quota(c) == b.quota(s) and m._zona(c) == m._zona(s)
		for d in [Vector2i.RIGHT, Vector2i.DOWN]:
			if not b.in_bounds(c + d): continue
			sim = sim and b.has_wall(c, c + d) == b.has_wall(s, s - d)
			if absi(b.quota(c) - b.quota(c + d)) > 1 and not b.has_wall(c, c + d): ok("dislivello chiuso %s" % c, false)
	ok("tutta collegata %s" % [fuori], fuori.is_empty()); ok("pianta uguale per tutti e due", sim); ok("%d caselle in alto" % alti, alti >= 60); ok("ogni scala sa da che parte sale %s" % [mute], mute.is_empty())
	for id in [[Vector2i(6, 2), "il primo tetto"], [Vector2i(12, 7), "la torretta"], [Vector2i(14, 1), "il tetto piu alto"]]: ok("da chi parte a %s in %d passi" % [id[1], passi[id[0]]], passi[id[0]] <= 20)

func _partite(m: MappaFavela) -> void:
	var P: GDScript = load("res://partita/partita_carte.gd"); var b0 := m.board; var vinte := {0: 0, 1: 0, -1: 0}; var inizia := 0; var lento := preload("res://tests/cronometro.gd").new(); var su := 0; var mosse := 0; var tiri := 0; var alto := 0; var primo := 0; var finite := 0; var quante := 40 if OS.get_environment("TANTE") != "" else 12
	for g in quante:
		seed(700 + g)   # senza seme il computer gioca partite diverse a ogni giro e la prova diventa una lotteria
		var b: BattagliaCarte = P.crea(TavolaCarte.da(b0), 700 + g, m.partenze, m.casse_carte); Inizio.applica(b, m.nome, g % 2)
		var ai := [P.crea_cpu(0, m.pattuglia), P.crea_cpu(1, m.pattuglia)]; var k := 0; var visto := false
		for t in 2: ai[t].giro.assign(m.giri[t][(g / 2 + t) % 2])
		while not b.is_over and k < 6000:
			k += 1; var t0 := Time.get_ticks_usec(); var a: Dictionary = ai[b.current_team].choose(b); lento.segna(Time.get_ticks_usec() - t0); var ev := b.apply(a)
			if ev.is_empty(): ok("azione valida %s" % a, false); break
			for e in ev:
				if e.type == "shot": tiri += 1; alto += int(b0.dall_alto(b.units[e.unit].cell, b.units[e.target].cell)); if not visto: visto = true; primo += b.round_number
				if e.type == "step": mosse += 1; su += int(b0.quota(e.to) >= 2)
		finite += int(b.is_over); vinte[b.winner] += 1; inizia += int(b.winner == g % 2)
	print("%d partite: vittorie %s, vince chi comincia %d, primo sparo al round %.1f, passi in alto %d%%, tiri dall'alto %d%%, scelta %d ms" % [quante, vinte, inizia, primo / float(quante), 100 * su / maxi(1, mosse), 100 * alto / maxi(1, tiri), lento.peggiore() / 1000])
	ok("il computer usa i tetti", su * 100 / maxi(1, mosse) >= 12 and alto * 100 / maxi(1, tiri) >= 8); ok("finiscono tutte", finite == quante); ok("ci si incontra presto", primo / float(quante) <= 4.0); ok("la CPU sceglie sotto i 100 ms (di solito %d, una volta %d)" % [lento.solito() / 1000, lento.peggiore() / 1000], lento.svelto(100000))

func _schermo() -> void:
	Mappa.imposta_scelta("favela"); root.size = Vector2i(1600, 900); var g: Node = load("res://partita/partita.tscn").instantiate(); root.add_child(g); g.start(true); await create_timer(0.3).timeout
	ok("la scelta apre la Favela", g.map is MappaFavela); var b: Board = g.map.board; var d: Danni = g.effetti.danni
	var celle := {}; for c in b.rompibili: celle[b.rompibili[c].celle[0]] = true
	ok("ogni riparo rompibile ha il suo modello (%d)" % celle.size(), d.ripari.size() == celle.size())
	ok("ogni oggetto nuovo ha nome, materiale e suono", ["p_bancarella_m", "p_serbatoio_m", "p_mattoni_m", "p_frigo_rotto_m", "p_moto_m"].all(func(x: String) -> bool: return Ripari.PEZZO.has(x) and Ripari.UFFICIO.has(x) and SuoniMateriali.CEDE.has(x) and g.RIPARI.has(x)))
	var a: Array = get_nodes_in_group("atmosfera"); ok("una sola atmosfera, la sua", a.size() == 1 and a[0] is AmbienteFavela)
	ok("le cornici delle casse stanno sul loro piano", g.segni.keys().all(func(c: Vector2i) -> bool: return absf(g.segni[c].position.y - Mappa.at(c).y - 0.03) < 0.001))
	# il mouse trova la casella che si vede, a ogni piano
	g.rig.set_process(false); var sbagliate := []
	for p in g.pieces: p.visible = false
	for c in [Vector2i(2, 7), Vector2i(6, 2), Vector2i(9, 2), Vector2i(12, 7), Vector2i(10, 7), Vector2i(13, 2), Vector2i(17, 13), Vector2i(11, 9)]:
		g.rig.position = Mappa.at(c); g.rig.pitch = 70.0; g.rig.dist = 20.0; g.rig._place(); var preso: Vector2i = g._pick(g.rig.cam.unproject_position(Mappa.at(c))); if preso != c: sbagliate.append([c, preso])
	ok("click giusto su strada, scale, tetti e passerella %s" % [sbagliate], sbagliate.is_empty())
	# un soldato sul tetto sta sul tetto; se cade ci resta
	var tetto := Vector2i(6, 1); var p: Pedina = g.pieces[0]; p.visible = true; p.step(tetto, false); ok("sul tetto sta all'altezza del tetto", is_equal_approx(p.position.y, 2 * Quota.MEZZO))
	var bordi: Array[AABB] = g.sangue.ingombri(p.position); ok("il bordo del tetto trattiene chi cade", bordi.any(func(x: AABB) -> bool: return x.size.y > 1.0 and absf(x.position.y - 1.2) < 0.01))
	p.steso(bordi); var fuori := 0; for q in p.corpo.x: var w: Vector3 = p.position + q; fuori += int(w.y < 1.15 or w.x < 4.9 or w.z < 0.9)
	ok("steso resta sul tetto", fuori == 0)
	ok("il pavimento sotto un punto", is_equal_approx(g.map.suolo(Vector3(6.5, 1.3, 1.5)), 1.2) and g.map.suolo(Vector3(6.5, 0.4, 1.5)) == 0.0 and g.map.suolo(Vector3(2, 1.5, 7)) == 0.0)
	d.rovina([Vector2i(11, 4), Vector2i(12, 4)], 3, Vector3(12, 0, 8)); d.crollo.pulisci(); ok("il banco del mercato crolla", d.ripari.values().any(func(r: Dictionary) -> bool: return r.nome == "p_bancarella_m" and r.stadio == 3 and r.resti.visible)); d.rovina([Vector2i(13, 7)], 3, Vector3(13, 1.2, 11)); ok("anche il serbatoio dell'acqua", d.ripari.values().any(func(r: Dictionary) -> bool: return r.nome == "p_serbatoio_m" and r.stadio == 3))
	g.free()
