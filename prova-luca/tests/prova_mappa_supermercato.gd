extends SceneTree
## godot --headless --path . -s res://tests/prova_mappa_supermercato.gd
## Supermercato 24x18: pianta uguale per tutti e due, corsie che coprono, incontro al centro, atmosfera e danni.
var bad := 0

func ok(n: String, v: bool) -> void:
	print("OK      " if v else "ERRORE  ", n)
	if not v: bad += 1

func _init() -> void: _run()

func _run() -> void:
	await process_frame; Impostazioni.percorso = "user://prova_impostazioni.cfg"; Mappa.file = "user://prova_supermercato.cfg"
	var m := MappaSupermercato.new(); m.build_rules(); _pianta(m); _partite(m); m.free(); await _schermo()
	print("ERRORI ", bad); quit(bad)

func _pianta(m: MappaSupermercato) -> void:
	var b := m.board
	ok("grande come il Magazzino", b.size == Mappa.SIZE)
	ok("sei partenze a testa, libere e specchiate", range(2).all(func(t: int) -> bool: return m.partenze[t].size() == 6 and m.partenze[t].all(func(c: Vector2i) -> bool: return b.is_walkable(c) and m._specchio(c) in m.partenze[1 - t])))
	ok("alla partenza nessuno in vista", m.partenze[0].all(func(a: Vector2i) -> bool: return m.partenze[1].all(func(c: Vector2i) -> bool: return not b.has_line_of_sight(a, c))))
	ok("2 casse di carte vere, una per parte, raggiungibili, specchiate", m.casse_carte.size() == 2 and m.casse_carte.all(func(c: Vector2i) -> bool: return b.is_crate(c) and m._specchio(c) in m.casse_carte and Board.DIRS.any(func(d: Vector2i) -> bool: return b.is_walkable(c + d) and not b.has_wall(c, c + d))))
	var passi := Cpu.distances(b, [m.partenze[0][0]] as Array[Vector2i]); var fuori := 0; var sim := true; var rompe := true
	for y in b.size.y: for x in b.size.x:
		var c := Vector2i(x, y); var s := m._specchio(c); fuori += int(b.is_walkable(c) and not passi.has(c)); sim = sim and b.is_crate(c) == b.is_crate(s) and b.barili.has(c) == b.barili.has(s); rompe = rompe and b.rompibili.has(c) == b.rompibili.has(s)
		for d in [Vector2i.RIGHT, Vector2i.DOWN]: if b.in_bounds(c + d): sim = sim and b.has_wall(c, c + d) == b.has_wall(s, s - d)
	ok("tutta collegata", fuori == 0); ok("pianta uguale per tutti e due", sim); ok("si rompono le stesse caselle da tutte e due le parti", rompe)
	var chiuse := 0; for g in m.corsie(): for k in g: chiuse += int(b.has_wall(k[0], k[1]) and not b.has_line_of_sight(k[0], k[1]) and b.is_walkable(k[0] if b.is_walkable(k[0]) else k[1]))
	ok("le corsie tolgono la vista e non occupano caselle (%d)" % chiuse, chiuse == 36)

func _partite(m: MappaSupermercato) -> void:
	var P: GDScript = load("res://partita/partita_carte.gd"); var vinte := {0: 0, 1: 0, -1: 0}; var lento := preload("res://tests/cronometro.gd").new(); var round_tot := 0; var tiri := 0; var centro := 0; var primo := 0; var finite := 0
	for g in 16:
		seed(300 + g)   # senza seme il computer gioca partite diverse a ogni giro e la prova diventa una lotteria
		var b: BattagliaCarte = P.crea(TavolaCarte.da(m.board), 300 + g, m.partenze, m.casse_carte); var ai := [P.crea_cpu(0, m.pattuglia), P.crea_cpu(1, m.pattuglia)]; var k := 0; var visto := false
		while not b.is_over and k < 6000:
			k += 1; var t0 := Time.get_ticks_usec(); var a: Dictionary = ai[b.current_team].choose(b); lento.segna(Time.get_ticks_usec() - t0); var ev := b.apply(a)
			if ev.is_empty(): ok("azione valida %s" % a, false); break
			for e in ev: if e.type == "shot":
				tiri += 1; centro += int(b.units[e.unit].cell.x in range(8, 16))
				if not visto: visto = true; primo += b.round_number
		finite += int(b.is_over); vinte[b.winner] += 1; round_tot += b.round_number
	print("16 partite: vittorie %s, %.1f round, primo sparo al round %.1f, %d%% degli spari dal centro, scelta %d ms" % [vinte, round_tot / 16.0, primo / 16.0, 100 * centro / tiri, lento.peggiore() / 1000])
	ok("finiscono tutte", finite == 16); ok("ci si incontra presto", primo / 16.0 <= 4.0); ok("e al centro", centro > tiri * 0.6); ok("la CPU sceglie sotto i 100 ms (di solito %d, una volta %d)" % [lento.solito() / 1000, lento.peggiore() / 1000], lento.svelto(100000))

func _schermo() -> void:
	Mappa.imposta_scelta("supermercato"); var g: Node = load("res://partita/partita.tscn").instantiate(); root.add_child(g); g.start(true); await create_timer(0.3).timeout
	ok("la scelta apre il Supermercato", g.map is MappaSupermercato); var b: Board = g.map.board; var modelli := {}; var corsie := 0
	for n in g.map.get_children(): if n is MeshInstance3D and n.mesh != null and n.mesh.resource_path.begins_with("res://mappe/modelli/"): modelli[n.mesh.resource_path.get_file()] = true; corsie += int("corsia" in n.mesh.resource_path)
	ok("18 corsie disegnate", corsie == 18); ok("casse, frigoriferi, frutta e carrelli ci sono", ["p_banco_m.res", "p_frigo_m.res", "p_frutta_m.res", "p_carrelli_m.res"].all(func(x: String) -> bool: return modelli.has(x)))
	var a: AmbienteSupermercato = get_first_node_in_group("atmosfera"); ok("una sola atmosfera, la sua", a != null and get_nodes_in_group("atmosfera").size() == 1)
	var det: DettagliSupermercato = g.map.find_children("*", "DettagliSupermercato", true, false)[0]; var vissuti: MeshInstance3D = det.get_node("DettagliVissuti")
	ok("standard Magazzino: insegne, neon, listelli e stanze in un solo mesh (%d pezzi)" % det.pezzi_vissuti, det.pezzi_vissuti > 350 and vissuti.mesh.get_faces().size() > 4000 and vissuti.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	var d: Danni = g.effetti.danni; var celle := {}; for c in b.rompibili: celle[b.rompibili[c].celle[0]] = true
	ok("ogni riparo rompibile ha il suo modello, corsie comprese (%d)" % d.ripari.size(), d.ripari.size() == celle.size() + 18)
	ok("ognuno ha il suo nome e il suo suono", b.rompibili.values().all(func(x: Dictionary) -> bool: return g.RIPARI.has(x.nome) and SuoniMateriali.CEDE.has(x.nome)))
	var o := d.ostacolo(Vector3(9.5, 0.6, 7.5), Vector3(9.5, 0.6, 9.8)); ok("i colpi si fermano sulla corsia", not o.is_empty() and o.nome.begins_with("p_corsia") and absf(o.pos.z - 9.0) < 0.3)
	var frutta: MeshInstance3D; for n in d.ripari: if d.ripari[n].nome == "p_frutta_m": frutta = n
	var intera: AABB = frutta.mesh.get_aabb(); d.rovina([Vector2i(floori(frutta.position.x), floori(frutta.position.z))], 3, frutta.position + Vector3(2, 0, 0)); d.crollo.pulisci(); ok("il banco della frutta crolla", d.ripari[frutta].stadio == 3 and d.ripari[frutta].resti.visible and d.ripari[frutta].resti.mesh.get_aabb().size.y < intera.size.y * 0.35)
	a._tra = 0.01; await create_timer(1.0).timeout; ok("il neon cede", a.guasti == 1); Ambiente.attiva = false; a.aggiorna(); ok("si spegne dalle impostazioni e il neon resta acceso", not a.visible and is_equal_approx(a._neon.light_energy, a._forza)); Ambiente.attiva = true; a.aggiorna()
	g.start(true); await create_timer(0.2).timeout; ok("ricominciando torna intero", d.ripari[frutta].stadio == 0 and frutta.visible); g.free(); DirAccess.remove_absolute(ProjectSettings.globalize_path(Mappa.file))
