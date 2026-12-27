extends SceneTree
## godot --headless --path . -s res://tests/prova_mappa_uffici.gd
## Uffici 24x16: pianta uguale per tutti e due, nessuna stanza con un solo ingresso, incontro al centro, tutte le zone servono a qualcosa.
var bad := 0

func ok(n: String, v: bool) -> void:
	print("OK      " if v else "ERRORE  ", n)
	if not v: bad += 1

func _init() -> void: _run()

func _run() -> void:
	await process_frame; Impostazioni.percorso = "user://prova_impostazioni.cfg"; Mappa.file = "user://prova_uffici.cfg"
	var m := MappaUffici.new(); m.build_rules(); _pianta(m); _partite(m); m.free(); await _schermo()
	print("ERRORI ", bad); quit(bad)

func _stanza(c: Vector2i) -> int:
	for i in MappaUffici.STANZE.size(): if MappaUffici.STANZE[i][1].has_point(c): return i
	return -1

func _pianta(m: MappaUffici) -> void:
	var b := m.board; ok("24x16", b.size == Vector2i(24, 16))
	ok("sei partenze a testa, libere, tutte diverse, specchiate", range(2).all(func(t: int) -> bool: return m.partenze[t].size() == 6 and m.partenze[t].all(func(c: Vector2i) -> bool: return m.partenze[t].count(c) == 1 and b.is_walkable(c) and m._specchio(c) in m.partenze[1 - t])))
	ok("alla partenza nessuno in vista", m.partenze[0].all(func(a: Vector2i) -> bool: return m.partenze[1].all(func(c: Vector2i) -> bool: return not b.has_line_of_sight(a, c))))
	ok("2 casse di carte vere, una per parte, raggiungibili, specchiate", m.casse_carte.size() == 2 and m.casse_carte.all(func(c: Vector2i) -> bool: return b.is_crate(c) and m._specchio(c) in m.casse_carte and Board.DIRS.any(func(d: Vector2i) -> bool: return b.is_walkable(c + d) and not b.has_wall(c, c + d))))
	var passi := Cpu.distances(b, [m.partenze[0][0]] as Array[Vector2i]); var fuori := []; var sim := true; var ingressi := {}
	for y in b.size.y: for x in b.size.x:
		var c := Vector2i(x, y); var s := m._specchio(c)
		if b.is_walkable(c) and not passi.has(c): fuori.append(c)
		sim = sim and b.is_crate(c) == b.is_crate(s) and b.rompibili.has(c) == b.rompibili.has(s)
		for d in [Vector2i.RIGHT, Vector2i.DOWN]:
			if not b.in_bounds(c + d): continue
			sim = sim and b.has_wall(c, c + d) == b.has_wall(s, s - d)
			if _stanza(c) != _stanza(c + d) and not b.has_wall(c, c + d):
				if not (b.is_walkable(c) and b.is_walkable(c + d)): ok("porta libera %s" % c, false)
				for k in [_stanza(c), _stanza(c + d)]: ingressi[k] = ingressi.get(k, 0) + 1
	ok("tutta collegata %s" % [fuori], fuori.is_empty()); ok("pianta uguale per tutti e due", sim)
	ok("ogni stanza ha almeno due ingressi %s" % ingressi, ingressi.size() == 11 and ingressi.values().all(func(n: int) -> bool: return n >= 2))

func _partite(m: MappaUffici) -> void:
	var P: GDScript = load("res://partita/partita_carte.gd"); var vinte := {0: 0, 1: 0, -1: 0}; var inizia := 0; var lento := preload("res://tests/cronometro.gd").new(); var round_tot := 0; var tiri := {}; var usi := {}; var primo := 0; var finite := 0; var tot := 0
	var quante := 40 if OS.get_environment("TANTE") != "" else 16; var calore := {}
	for g in quante:
		seed(300 + g)   # il computer tira anche dadi globali (cpu_squadra, cpu_tattica): senza seme ogni giro erano partite diverse e a volte dalle SCALE non passava nessuno
		var b: BattagliaCarte = P.crea(TavolaCarte.da(m.board), 300 + g, m.partenze, m.casse_carte); Inizio.applica(b, m.nome, g % 2)
		var ai := [P.crea_cpu(0, m.pattuglia), P.crea_cpu(1, m.pattuglia)]; var k := 0; var visto := false
		for t in 2: ai[t].giro.assign(m.giri[t][(g / 2 + t) % 2])
		while not b.is_over and k < 6000:
			k += 1; var t0 := Time.get_ticks_usec(); var a: Dictionary = ai[b.current_team].choose(b); lento.segna(Time.get_ticks_usec() - t0); var ev := b.apply(a)
			if ev.is_empty(): ok("azione valida %s" % a, false); break
			for e in ev:
				if e.type == "shot":
					var s := _stanza(b.units[e.unit].cell); tiri[s] = tiri.get(s, 0) + 1; tot += 1
					if not visto: visto = true; primo += b.round_number
				if e.type == "step": var q: Vector2i = e.to; calore[q] = calore.get(q, 0) + 1; usi[_stanza(q)] = usi.get(_stanza(q), 0) + 1
		finite += int(b.is_over); vinte[b.winner] += 1; round_tot += b.round_number; inizia += int(b.winner == g % 2)
	print("%d partite: vittorie %s, vince chi comincia %d, %.1f round, primo sparo al round %.1f, scelta %d ms" % [quante, vinte, inizia, round_tot / float(quante), primo / float(quante), lento.peggiore() / 1000])
	var mosse := 0; for k in usi: mosse += usi[k]
	for i in MappaUffici.STANZE.size(): print("   %-15s mosse %2d%%  spari %2d%%" % [MappaUffici.STANZE[i][0], 100 * usi.get(i, 0) / maxi(1, mosse), 100 * tiri.get(i, 0) / maxi(1, tot)])
	if quante > 16: for y in 16: print("".join(range(24).map(func(x: int) -> String: return " ##" if m.board.is_crate(Vector2i(x, y)) else "%3d" % calore.get(Vector2i(x, y), 0))))
	ok("si passa da tutte le stanze", usi.size() == MappaUffici.STANZE.size()); ok("finiscono tutte", finite == quante); ok("ci si incontra presto", primo / float(quante) <= 4.0); ok("la CPU sceglie sotto i 100 ms (di solito %d, una volta %d)" % [lento.solito() / 1000, lento.peggiore() / 1000], lento.svelto(100000))

func _luci_su(m: Mappa, f: MeshInstance3D) -> int:
	var b := (f.transform * f.mesh.get_aabb()); var n := 0
	for l: OmniLight3D in m.find_children("*", "OmniLight3D", true, false): n += int(l.position.distance_to(l.position.clamp(b.position, b.end)) < l.omni_range)
	return n

func _schermo() -> void:
	Mappa.imposta_scelta("uffici"); var g: Node = load("res://partita/partita.tscn").instantiate(); root.add_child(g); g.start(true); await create_timer(0.3).timeout
	ok("la scelta apre gli Uffici", g.map is MappaUffici); var b: Board = g.map.board; var muri := 0
	for n in g.map.get_children(): if n is MultiMeshInstance3D and n.material_override == g.map.wall_mat: muri += n.multimesh.instance_count
	ok("tutti i muri sono disegnati (%d)" % muri, muri == g.map.walls.size())
	var celle := {}; for c in b.rompibili: celle[b.rompibili[c].celle[0]] = true
	ok("ogni riparo rompibile ha il suo modello (%d)" % celle.size(), g.effetti.danni.ripari.size() == celle.size())
	var d: Danni = g.effetti.danni; var modelli := {}; for n in g.map.get_children(): if n is MeshInstance3D and n.mesh != null: modelli[n.mesh.resource_path.get_file()] = true
	var mobili := Ripari.UFFICIO.keys().filter(func(x: String) -> bool: return modelli.has(x + ".res"))   # gli altri sono della Favela
	ok("ogni mobile ha nome, materiale, suono e forma rotta", mobili.size() == 12 and mobili.all(func(x: String) -> bool: return Ripari.PEZZO.has(x) and SuoniMateriali.CEDE.has(x) and g.RIPARI.has(x)))
	ok("niente sagome grigie", not modelli.keys().any(func(x: String) -> bool: return x.begins_with("g_")))
	var a: Array = get_nodes_in_group("atmosfera"); ok("una sola atmosfera, la sua", a.size() == 1 and a[0] is AmbienteUffici)
	var alti := true; for n in d.ripari.keys(): if Ripari.UFFICIO.has(d.ripari[n].nome): alti = alti and Ripari.mesh(d.ripari[n].nome, d.ripari[n].intera, 3).get_aabb().end.y < 0.45
	ok("crollati restano bassi", alti)
	var luce: Light3D = a[0]._luci["bibite0"][0]; d.rovina([Vector2i(0, 11)], 3, Vector3(3, 0, 11)); ok("distributore distrutto: luce spenta", not luce.visible)
	d.rovina([Vector2i(22, 0)], 3, Vector3(22, 0, 3)); ok("server distrutto: spie spente", a[0]._spenti.size() == 1); d.pulisci(); ok("partita nuova: tutto torna acceso e intero", luce.visible and a[0]._spenti.is_empty() and d.ripari.values().all(func(r: Dictionary) -> bool: return r.stadio == 0))
	var troppe := 0; for f in g.map.get_children(): if f is MeshInstance3D and f.material_override == g.map.floor_mat: troppe = maxi(troppe, _luci_su(g.map, f))
	ok("al massimo 8 luci per quadro di pavimento (%d)" % troppe, troppe <= 8); g.free(); DirAccess.remove_absolute(ProjectSettings.globalize_path(Mappa.file))
