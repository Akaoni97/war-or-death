extends SceneTree
## Ripari che si distruggono: regole, grafica che le segue, partita nuova, computer. Senza schermo.
var bad := 0
var P: GDScript
var m: Mappa
func ok(n: String, v: bool) -> void:
	print("OK      " if v else "ERRORE  ", n)
	if not v: bad += 1
func _init() -> void: _run()
func campo(posti: Dictionary, sd := 7) -> BattagliaTattica:
	var b: BattagliaTattica = P.crea(TavolaCarte.da(m.board), sd)
	for u: UnitaCarte in b.units: u.mano.clear(); u.verso = Vector2i.ZERO; u.hp = 40; u.max_hp = 40; if posti.has(u.id): u.cell = posti[u.id]
	b._refresh_sight(); return b
func spara(b: BattagliaTattica, u: int, t: int) -> Array[Dictionary]: b.units[u].ap = 2; b.units[u].has_shot = false; return b.apply({type = "shoot", unit = u, target = t})
func di(ev: Array[Dictionary], tipo: String) -> Array: return ev.filter(func(e: Dictionary) -> bool: return e.type == tipo)
func _run() -> void:
	await process_frame; Impostazioni.percorso = "user://prova_impostazioni.cfg"; P = load("res://partita/partita_carte.gd"); m = Mappa.new(); m.build_rules(); _regole(); _computer()
	for f in ["mappa_citta", "mappa_tavola"]: var q: Mappa = load("res://mappe/%s.gd" % f).new(); q.build_rules(); ok(f + ": per ora niente si distrugge", q.board.rompibili.is_empty()); q.free()
	await _schermo(); m.free(); print("ERRORI %d" % bad); quit(bad)
func _regole() -> void:
	var nomi := {}; for c in m.board.rompibili: nomi[m.board.rompibili[c].nome] = true
	ok("si rompono: %s" % [nomi.keys()], nomi.size() == 9 and not nomi.has("p_jersey_m") and not nomi.has("p_militare_m") and not nomi.has(CassaArmi.NOME))
	var c := Vector2i(10, 7); var b := campo({1: Vector2i(10, 5), 6: Vector2i(10, 8)}); var a := b.units[1]; var n := b.units[6]
	ok("dietro la cassa: 1 danno", b.preview_shot(a, n).get("damage") == 1)
	var danni := []; var giu := []
	for i in 4:
		var ev := spara(b, 1, 6); var q := di(ev, "cover"); giu.append(null if q.is_empty() else q[0].giu); a.has_shot = false; a.ap = 2; danni.append(b.preview_shot(a, n).damage)
		if i == 2: ok("il terzo colpo trova ancora la copertura", ev[0].damage + ev[0].absorbed <= 1)
	ok("1 e 2 colpi copre, al terzo no: %s %s" % [danni, giu], danni == [1, 1, 2, 2] and giu == [false, false, true, null]); ok("e ci si passa", b.board.is_walkable(c) and not b.board.rompibili.has(c)); ok("la tavola pulita resta intera", m.board.is_crate(c) and m.board.rompibili[c].colpi == 0 and TavolaCarte.da(m.board).rompibili[c].colpi == 0)
	n.cell = Vector2i(20, 8); a.cell = Vector2i(10, 6); a.ap = 2; a.has_shot = false; b._refresh_sight(); b.apply({type = "move", unit = 1, to = c}); ok("ci cammina sopra", a.cell == c)
	# mancato, soppressione, guardia
	b = campo({1: Vector2i(10, 5), 6: Vector2i(10, 8)}); var mancati := 0
	for sd in 30: var z := campo({1: Vector2i(10, 5), 6: Vector2i(10, 8)}, sd); var ev := spara(z, 1, 6); if not ev[0].hit: mancati += 1; if di(ev, "cover").size() != 1: mancati = -99
	ok("contano anche i colpi mancati (%d)" % mancati, mancati > 0)
	b.apply({type = "suppress", unit = 1, target = 6}); ok("la soppressione conta", b.board.rompibili[c].colpi == 1)
	var ev2: Array[Dictionary] = []; b._colpo_di_guardia(b.units[1], b.units[6], ev2); ok("la guardia conta", b.board.rompibili[c].colpi == 2 and di(ev2, "cover").size() == 1)
	# da un altro lato non c'entra
	b = campo({1: Vector2i(8, 9), 6: Vector2i(10, 8)}); ok("tiro di lato possibile", not spara(b, 1, 6).is_empty())
	ok("di lato la cassa non si rovina", b.board.rompibili[c].colpi == 0)
	# scaffale: due caselle, un oggetto solo
	b = campo({}); var o := b.board.rompibili[Vector2i(13, 5)]; ok("lo scaffale e uno solo", o == b.board.rompibili[Vector2i(14, 5)]); o.colpi = 2; ok("e cede tutto insieme", b._cede(o, Vector2i(13, 8), true).celle.size() == 2 and b.board.is_walkable(Vector2i(13, 5)) and b.board.is_walkable(Vector2i(14, 5)))
	# esplosioni
	b = campo({}); var ev3 := b._esplode(Vector2i(13, 11)); ok("la granata: il bancale e gli scatoloni giu, la cassa armi e il muro no", di(ev3, "cover").size() == 2 and b.board.is_walkable(Vector2i(13, 12)) and b.board.is_walkable(Vector2i(14, 12)) and b.board.is_crate(Vector2i(12, 12)) and b.board.rompibili.has(Vector2i(13, 9)))
	b = campo({}); b._scoppia(Vector2i(7, 5), ev3); ok("il barile butta giu lo scaffale accanto, non la cassa armi", b.board.is_walkable(Vector2i(8, 4)) and b.board.is_crate(Vector2i(9, 4)))
	for e in ev3: if e.type == "cover": ok("lo sanno tutti", e.seen_by == [0, 1]); break
func _computer() -> void:
	var giu := 0; var tempo := 0; var finite := 0; var rossi := 0
	for g in 24:
		var b: BattagliaTattica = P.crea(TavolaCarte.da(m.board), 900 + g); var ai := [P.crea_cpu(0), P.crea_cpu(1)]; var k := 0
		while not b.is_over and k < 6000:
			k += 1; var t := Time.get_ticks_usec(); var az: Dictionary = ai[b.current_team].choose(b); tempo = maxi(tempo, Time.get_ticks_usec() - t); var ev := b.apply(az)
			if ev.is_empty(): print("azione rifiutata ", az); bad += 1; break
			for e in ev: if e.type == "cover" and e.giu: giu += 1
		finite += int(b.is_over); rossi += int(b.winner == 1)
	ok("24 partite tra computer finite, %.1f ripari distrutti a partita, rosso vince %d, scelta %d ms" % [giu / 24.0, rossi, tempo / 1000], finite == 24 and giu > 0)
func _schermo() -> void:
	Engine.time_scale = 4.0; var g: Node = load("res://partita/partita.tscn").instantiate(); g.map = Mappa.new(); root.add_child(g); g.start(false); await create_timer(0.5).timeout
	var quanti := {}; for q in g.map.board.rompibili: quanti[g.map.board.rompibili[q].celle[0]] = true
	var d: Danni = g.effetti.danni; ok("ogni riparo rompibile ha il suo modello: %d" % d.ripari.size(), d.ripari.size() == quanti.size() and quanti.size() > 20)
	var trovati := 0
	for c in g.map.board.rompibili: var o: Dictionary = g.map.board.rompibili[c]; if o.celle[0] == c: var q := Vector3.ZERO; for x in o.celle: q += Mappa.at(x) / o.celle.size(); trovati += int(d.ripari.keys().any(func(n: Node3D) -> bool: return n.position.distance_to(q) < 0.2 and d.ripari[n].nome == o.nome))
	ok("e al posto giusto", trovati == quanti.size())
	var c := Vector2i(10, 7); var nodo: MeshInstance3D; for n in d.ripari: if n.position.distance_to(Mappa.at(c)) < 0.2: nodo = n
	for i in 3:
		var ev: Array[Dictionary] = [{type = "cover", to = c, celle = [c], nome = "p_cassa_m", colpi = i + 1, giu = i == 2, da = Vector2i(10, 5), seen_by = [0, 1]}]; g._crolli = ev.duplicate(); await g._play(ev); d.crollo.pulisci(); ok("a schermo, stadio %d" % (i + 1), d.ripari[nodo].stadio == i + 1 and nodo.visible == (i < 2) and d.ripari[nodo].resti.visible == (i == 2))
	# in diretta: cede mentre arrivano i colpi, prima che si veda il danno
	g.start(false); await create_timer(0.2).timeout; Engine.time_scale = 1.0; var dove := {1: Vector2i(10, 5), 6: Vector2i(10, 8)}
	for id in dove: g.battle.units[id].cell = dove[id]; g.pieces[id].cell = dove[id]; g.pieces[id].position = Mappa.at(dove[id]); g.battle.units[id].hp = 20; g.pieces[id].hp = 20
	g.battle.units[6].verso = Vector2i(0, -1)   # si guardano: niente colpo alle spalle, che ha una scritta in piu
	g.battle._refresh_sight(); var ev4: Array[Dictionary] = g.battle.apply({type = "shoot", unit = 1, target = 6}); var inizio := Time.get_ticks_msec(); var quando := [-1]; d.ceduto.connect(func(_n: String, _d: Vector3, _g: bool) -> void: if quando[0] < 0: quando[0] = Time.get_ticks_msec() - inizio)
	await g._play(ev4); var fine := Time.get_ticks_msec() - inizio; ok("il riparo cede %d ms dopo l'inizio (mira 350 ms), tutto finisce a %d" % [quando[0], fine], quando[0] >= 350 and quando[0] < 750 and g._crolli.is_empty() and d.ripari[nodo].stadio == 1)
	var vuota: Mesh = nodo.mesh; ok("la cassa rotta e un altro modello, vuoto", vuota != d.ripari[nodo].intera and vuota.get_aabb().size.x < 0.9 and d.casse[nodo].scavi.is_empty())
	Engine.time_scale = 4.0; d.rovina([c], 3, Vector3(10, 0, 3))
	ok("un colpo passa dove non c'e piu", d.ostacolo(Vector3(10.5, 0.4, 6.3), Vector3(10.5, 0.4, 8.3)).is_empty())
	var amb: Ambiente = get_first_node_in_group("atmosfera"); var faro: Vector2i = Vector2i(6, 4); d.rovina([faro], 3, Vector3(3, 0, 4)); ok("il faro crollato si spegne", amb._coni.filter(func(x: Node3D) -> bool: return not x.visible).size() == 1 and amb._fari_luce.size() == 2 and amb._fari_luce.filter(func(x: Node3D) -> bool: return not x.visible).size() == 1)
	for z in [7, 8, 9]: d.rovina([Vector2i(22, z)], 3, Vector3(20, 0, 8)); 
	await create_timer(0.3).timeout; ok("senza server la luce verde sparisce", amb._luci.server[0].light_energy < 0.01)
	for n in d.ripari: for k in [1, 2, 3]: d.rovina([Vector2i(floori(n.position.x), floori(n.position.z))] if d.ripari[n].nome != "p_scaffale_m" else [Vector2i(floori(n.position.x) - 1, floori(n.position.z)), Vector2i(floori(n.position.x), floori(n.position.z))], k, Vector3(12, 0, 8))
	ok("si puo distruggere tutto", d.ripari.values().all(func(r: Dictionary) -> bool: return r.stadio == 3)); var alti := 0; for r in d.ripari.values(): if r.resti.mesh.get_aabb().end.y > 0.16: alti += 1; print(r.nome, r.resti.mesh.get_aabb())
	ok("i resti sono bassi: ci si cammina", alti == 0)
	var peggio := 0.0; for i in 40: await physics_frame; peggio = maxf(peggio, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS))
	print("fisica con tutto distrutto insieme: %.1f ms, %d pezzi" % [peggio * 1000, d.pezzi]); await create_timer(14.0).timeout; ok("poi tutto si ferma", d.rottami._svegli.is_empty())
	g.start(false); await process_frame; ok("partita nuova: tutto intero", d.ripari.keys().all(func(n: MeshInstance3D) -> bool: return n.visible and d.ripari[n].stadio == 0 and n.mesh == d.ripari[n].intera and n.transform == d.ripari[n].base and not d.ripari[n].resti.visible) and g.map.board.is_crate(c) and amb._coni.all(func(x: Node3D) -> bool: return x.visible))
	g.queue_free(); await process_frame
