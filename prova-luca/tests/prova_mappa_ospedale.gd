extends SceneTree
## godot --headless --path . -s res://tests/prova_mappa_ospedale.gd
## Ospedale 24x16: pianta uguale per tutti e due, si sale solo da scale e macerie, dalle vetrate si vede e non si passa, il computer usa tunnel e primo piano, in partita vetri e mobili si rompono e tutto sta alla sua altezza.
const NUOVI := ["p_letto_m", "p_letto_giu_m", "p_barella_m", "p_operatorio_m", "p_armadio_m", "p_monitor_m", "p_farmaci_m", "p_banco_farmacia_m", "p_accettazione_m", "p_sedie_m"]
var bad := 0

func ok(n: String, v: bool) -> void:
	print("OK      " if v else "ERRORE  ", n)
	if not v: bad += 1

func _init() -> void: _run()

func _run() -> void:
	await process_frame; Impostazioni.percorso = "user://prova_impostazioni.cfg"; Mappa.file = "user://prova_ospedale.cfg"
	var m := MappaOspedale.new(); m.build_rules(); _pianta(m); _partite(m); m.free(); await _schermo()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Mappa.file)); print("ERRORI ", bad); quit(bad)

func _pianta(m: MappaOspedale) -> void:
	var b := m.board; ok("24x16", b.size == Vector2i(24, 16))
	ok("sei partenze a testa, a terra, libere, diverse, specchiate", range(2).all(func(t: int) -> bool: return m.partenze[t].size() == 6 and m.partenze[t].all(func(c: Vector2i) -> bool: return m.partenze[t].count(c) == 1 and b.is_walkable(c) and b.quota(c) == MappaOspedale.TERRA and m._specchio(c) in m.partenze[1 - t])))
	ok("alla partenza nessuno in vista", m.partenze[0].all(func(a: Vector2i) -> bool: return m.partenze[1].all(func(c: Vector2i) -> bool: return not b.has_line_of_sight(a, c))))
	ok("2 casse di carte vere, una per parte, raggiungibili dal loro piano, specchiate", m.casse_carte.size() == 2 and m.casse_carte.all(func(c: Vector2i) -> bool: return b.is_crate(c) and m._specchio(c) in m.casse_carte and Board.DIRS.any(func(d: Vector2i) -> bool: return b.is_walkable(c + d) and not b.has_wall(c, c + d))))
	var occupate := {}; var doppie := []
	for p in m._props(): for c: Vector2i in p[3]: if occupate.has(c): doppie.append(c)
	else: occupate[c] = true
	ok("un oggetto solo per casella %s" % [doppie], doppie.is_empty())
	var passi := Cpu.distances(b, [m.partenze[0][0]] as Array[Vector2i]); var fuori := []; var sim := true; var livelli := {}; var salti := []
	for y in b.size.y: for x in b.size.x:
		var c := Vector2i(x, y); var s := m._specchio(c); if b.is_walkable(c): livelli[b.quota(c)] = livelli.get(b.quota(c), 0) + 1
		if b.is_walkable(c) and not passi.has(c): fuori.append(c)
		sim = sim and b.is_crate(c) == b.is_crate(s) and b.rompibili.has(c) == b.rompibili.has(s) and b.quota(c) == b.quota(s)
		for d in Board.DIRS:
			if not b.in_bounds(c + d): continue
			sim = sim and b.has_wall(c, c + d) == b.has_wall(s, s - d) and b.feritoie.has(b._edge(c, c + d)) == b.feritoie.has(b._edge(s, s - d)) and b.muri_su.has(b._edge(c, c + d)) == b.muri_su.has(b._edge(s, s - d))
			if absi(b.quota(c) - b.quota(c + d)) > 1 and not b.has_wall(c, c + d): salti.append(c)
			if m._zona(c) == MappaOspedale.Z.TUNNEL and b.quota(c + d) == MappaOspedale.TERRA and not b.has_wall(c, c + d) and absi(d.y) == 1: salti.append(c)
	ok("tutta collegata %s" % [fuori], fuori.is_empty()); ok("pianta uguale per tutti e due", sim); ok("tra un piano e l'altro solo scale, macerie e cratere %s" % [salti], salti.is_empty())
	ok("tre piani veri %s" % [livelli], livelli[1] >= 12 and livelli[2] >= 100 and livelli[3] >= 4 and livelli[4] >= 24)
	var t := TavolaCarte.da(b); var vetri := m.fessure.filter(func(w: Array) -> bool: return b.feritoie.has(b._edge(w[0], w[1])) and b.has_line_of_sight(w[0], w[1]) and b.has_wall(w[0], w[1]) and not t.muri_liberi(w[0], w[1]))
	ok("vetrate: si vede e non si passa (%d)" % vetri.size(), vetri.size() == m.fessure.size() and vetri.size() >= 20)
	for id in [[Vector2i(8, 3), "sul ballatoio"], [Vector2i(12, 7), "nel cratere"], [Vector2i(21, 13), "in farmacia"]]: ok("da chi parte %s in %d passi" % [id[1], passi[id[0]]], passi[id[0]] <= 26)

func _partite(m: MappaOspedale) -> void:
	var P: GDScript = load("res://partita/partita_carte.gd"); var b0 := m.board; var vinte := {0: 0, 1: 0, -1: 0}; var inizia := 0; var lento := preload("res://tests/cronometro.gd").new(); var dove := {0: 0, 1: 0, 2: 0, 3: 0, 4: 0}; var mosse := 0; var tiri := 0; var alto := 0; var primo := 0; var finite := 0; var quante := 40 if OS.get_environment("TANTE") != "" else 12
	for g in quante:
		seed(900 + g)   # senza seme il computer gioca partite diverse a ogni giro e la prova diventa una lotteria
		var b: BattagliaCarte = P.crea(TavolaCarte.da(b0), 900 + g, m.partenze, m.casse_carte); Inizio.applica(b, m.nome, g % 2)
		var ai := [P.crea_cpu(0, m.pattuglia), P.crea_cpu(1, m.pattuglia)]; var k := 0; var visto := false
		for t in 2: ai[t].giro.assign(m.giri[t][(g / 2 + t) % m.giri[t].size()])
		while not b.is_over and k < 6000:
			k += 1; var t0 := Time.get_ticks_usec(); var a: Dictionary = ai[b.current_team].choose(b); lento.segna(Time.get_ticks_usec() - t0); var ev := b.apply(a)
			if ev.is_empty(): ok("azione valida %s" % a, false); break
			for e in ev:
				if e.type == "shot": tiri += 1; alto += int(b0.dall_alto(b.units[e.unit].cell, b.units[e.target].cell)); if not visto: visto = true; primo += b.round_number
				if e.type == "step": mosse += 1; dove[b0.quota(e.to)] += 1
		finite += int(b.is_over); vinte[b.winner] += 1; inizia += int(b.winner == g % 2)
	print("%d partite: vittorie %s, vince chi comincia %d, primo sparo al round %.1f, passi per livello %s su %d, tiri dall'alto %d%%, scelta %d ms" % [quante, vinte, inizia, primo / float(quante), dove, mosse, 100 * alto / maxi(1, tiri), lento.peggiore() / 1000])
	ok("il computer usa il tunnel e il primo piano", [1, 4].all(func(q: int) -> bool: return dove[q] * 100 / maxi(1, mosse) >= 4)); ok("finiscono tutte", finite == quante); ok("ci si incontra presto", primo / float(quante) <= 4.5); ok("la CPU sceglie sotto i 100 ms (di solito %d, una volta %d)" % [lento.solito() / 1000, lento.peggiore() / 1000], lento.svelto(100000))

func _schermo() -> void:
	Mappa.imposta_scelta("ospedale"); root.size = Vector2i(1600, 900); var g: Node = load("res://partita/partita.tscn").instantiate(); root.add_child(g); g.start(true); await create_timer(0.3).timeout
	ok("la scelta apre l'Ospedale", g.map is MappaOspedale); var m: MappaOspedale = g.map; var b: Board = m.board; var d: Danni = g.effetti.danni
	var celle := {}; for c in b.rompibili: celle[b.rompibili[c].celle[0]] = b.rompibili[c]
	ok("ogni riparo rompibile ha il suo modello (%d)" % celle.size(), d.ripari.size() == celle.size())
	ok("ogni oggetto nuovo ha nome, materiale e suono", NUOVI.all(func(x: String) -> bool: return Ripari.PEZZO.has(x) and Ripari.UFFICIO.has(x) and SuoniMateriali.CEDE.has(x) and g.RIPARI.has(x)))
	ok("le cornici delle casse stanno sul loro piano", g.segni.keys().all(func(c: Vector2i) -> bool: return absf(g.segni[c].position.y - Mappa.at(c).y - 0.03) < 0.001))
	var storte := []
	for y in b.size.y: for x in b.size.x: var c := Vector2i(x, y); if b.is_walkable(c) and m._zona(c) == MappaOspedale.Z.CORTILE and absf(m.muratura.altezza(Vector2(x + 0.5, y + 0.5)) - Mappa.at(c).y) > 0.09: storte.append(c)
	ok("sotto i piedi c'e sempre il cortile %s" % [storte], storte.is_empty())
	ok("un nome per ogni posto", m.dove(Vector2i(3, 2)) == "IN CORSIA" and m.dove(Vector2i(9, 2)) == "IN SALA OPERATORIA" and m.dove(Vector2i(7, 2)) == "SULLE SCALE" and m.dove(Vector2i(12, 7)) == "NEL CRATERE" and m.dove(Vector2i(14, 6)) == "NEL TUNNEL" and m.dove(Vector2i(20, 12)) == "IN FARMACIA" and m.dove(Vector2i(11, 5)) == "IN CORTILE")
	# il cerchio sotto i piedi (raggio 0.41, alto 3 cm) non finisce mai sotto terra, nemmeno sul bordo del cratere
	var sepolti := []
	for y in b.size.y: for x in b.size.x:
		var c := Vector2i(x, y); if not b.is_walkable(c) or m._zona(c) != MappaOspedale.Z.CORTILE: continue
		for k in 24: if absf(m.muratura.altezza(Vector2(x + 0.5, y + 0.5) + Vector2(0.41, 0).rotated(TAU * k / 24.0)) - Mappa.at(c).y) > 0.035: sepolti.append(c); break
	ok("il cerchio dei soldati si vede tutto, anche nel cratere %s" % [sepolti], sepolti.is_empty())
	# il mouse trova la casella che si vede, a ogni piano
	g.rig.set_process(false); var sbagliate := []; var gente := []
	for p in g.pieces: gente.append(p.visible); p.visible = false
	for c in [Vector2i(3, 2), Vector2i(3, 7), Vector2i(9, 2), Vector2i(12, 3), Vector2i(7, 2), Vector2i(12, 7), Vector2i(14, 6), Vector2i(9, 9), Vector2i(11, 5), Vector2i(21, 13), Vector2i(12, 13), Vector2i(18, 6)]:
		if not b.is_walkable(c): sbagliate.append([c, "occupata"]); continue
		g.rig.position = Mappa.at(c); g.rig.pitch = 70.0; g.rig.dist = 20.0; g.rig._place(); var preso: Vector2i = g._pick(g.rig.cam.unproject_position(Mappa.at(c))); if preso != c: sbagliate.append([c, preso])
	ok("click giusto in corsia, sale operatorie, scale, cratere e tunnel %s" % [sbagliate], sbagliate.is_empty())
	ok("il pavimento sotto un punto", is_equal_approx(m.suolo(Vector3(9.5, 2.0, 2.5)), 2.4) and is_equal_approx(m.suolo(Vector3(3.5, 1.0, 7.5)), 1.2) and is_equal_approx(m.suolo(Vector3(12.5, 0.4, 7.5)), 0.6))
	# chi cade sul ballatoio ci resta: il bacino non passa il bordo e niente va sotto. Una mano puo posarsi sulla pensilina accanto, che e piena e alta uguale
	var p: Pedina = g.pieces[0]; p.visible = true; p.step(Vector2i(9, 3), false); ok("al primo piano sta all'altezza del primo piano", is_equal_approx(p.position.y, 2.4))
	p.steso(g.sangue.ingombri(p.position)); var fuori := 0; for i in p.corpo.x.size(): var w: Vector3 = p.position + p.corpo.x[i]; fuori += int(w.y < (2.5 if w.z > 4.12 else 2.3) or i <= Corpo.PANCIA and w.z > 4.12)
	ok("steso resta sul ballatoio", fuori == 0)
	# una vetrata: sopra il muretto i colpi passano, piu bassi si piantano
	var muri := Danni.muri_di(m); var libero := func(y: float) -> bool: var da := Vector3(6.5, 1.2 + y, 7.5); return not muri.any(func(x: AABB) -> bool: return x.intersects_segment(da, da + Vector3(1, 0, 0)) != null)
	ok("dalla vetrata i colpi passano, dal muretto no", libero.call(0.60) and not libero.call(0.20))
	await _vetri(g, m, d); await _atmosfera(g, m, d); _passi(); g.free()

func _vetri(g: Node, m: MappaOspedale, d: Danni) -> void:
	var a: AmbienteOspedale = get_nodes_in_group("atmosfera")[0]; var v := a.vetrate; var conta := func() -> int: return v.lastre.filter(func(l: Array) -> bool: return not l[3]).size()
	var intere: int = conta.call()
	ok("vetri interi e vetri gia rotti (%d su %d)" % [intere, v.lastre.size()], intere >= 30 and intere < v.lastre.size() - 10)
	var i := range(v.lastre.size()).filter(func(k: int) -> bool: return not v.lastre[k][3])[0] as int
	var t: Transform3D = v.lastre[i][0]; var n := t.basis.z.normalized(); var chiama := []
	v.rotta.connect(func(x: Vector3) -> void: chiama.append(x))
	v.passa(t.origin + n * 0.2 + Vector3.UP * 2, t.origin - n * 0.2 + Vector3.UP * 2); ok("un colpo sopra non tocca i vetri", v.rotte == 0)
	m._fog_goal.fill(0.0); v.passa(t.origin + n * 0.2, t.origin - n * 0.2); ok("un colpo attraverso ne rompe uno, con il suo rumore", v.rotte == 1 and v.lastre[i][3] and chiama == [t.origin] and g.suoni.suonati.get("mat_vetro", 0) == 1)
	ok("al buio niente briciole che luccicano", not v._briciole.any(func(x: CPUParticles3D) -> bool: return x.emitting)); v.passa(t.origin + n * 0.2, t.origin - n * 0.2); ok("quello rotto non si rompe due volte", v.rotte == 1)
	v.intere(); var coppia := []
	for x: Array in v.lastre: for y: Array in v.lastre: if coppia.is_empty() and not x[3] and not y[3] and x[0].origin != y[0].origin and x[0].origin.y == y[0].origin.y and x[0].origin.distance_to(y[0].origin) < 0.52: coppia = [x, y]
	var montante: Vector3 = (coppia[0][0].origin + coppia[1][0].origin) / 2; var fuori: Vector3 = (coppia[0][0] as Transform3D).basis.z.normalized() * 0.2; v.passa(montante + fuori, montante - fuori); ok("un colpo sul montante butta giu le due lastre accanto", v.rotte == 2 and coppia[0][3] and coppia[1][3]); v.intere()
	m._fog_goal.fill(1.0); d.scoppio(t.origin); ok("uno scoppio li butta giu tutti intorno (%d)" % v.rotte, v.rotte > 1 and v.lastre.all(func(l: Array) -> bool: return l[3] or l[0].origin.distance_to(t.origin) >= Vetrate.SCOPPIO) and v._briciole.any(func(x: CPUParticles3D) -> bool: return x.emitting))
	g.start(false); await process_frame; ok("partita nuova: tornano come prima", conta.call() == intere and v.rotte == 0)

func _atmosfera(g: Node, m: MappaOspedale, d: Danni) -> void:
	var a: Array = get_nodes_in_group("atmosfera"); ok("una sola atmosfera, la sua", a.size() == 1 and a[0] is AmbienteOspedale); var o: AmbienteOspedale = a[0]
	var piano: float = o._luci.luna[1]; o.set_process(false); o.lampo(); var attesa := o._tuono; var forte := 0.0; var prima := piano; var scatto := 0.0
	for k in 200: o._process(0.02); var f: float = o._luna.light_energy; scatto = maxf(scatto, absf(f - prima) / 0.02); prima = f; forte = maxf(forte, f)
	o.set_process(true); ok("il lampo schiarisce piano, senza scatti (%.1f volte, %.0f al secondo)" % [forte / piano, scatto / piano], o.lampi == 1 and forte > piano * 1.6 and scatto < piano * 14.0); ok("il tuono arriva dopo (%.1f s)" % attesa, attesa > 1.0 and o._tuono < 0.0)
	o._tra = 0.01; await create_timer(0.3).timeout; ok("il neon cede", o.guasti == 1)
	var monitor: Array = m.board.rompibili.values().filter(func(r: Dictionary) -> bool: return r.nome == "p_monitor_m")
	ok("tre monitor accesi", o._posti.size() == 3 and o._spenti.is_empty())
	d.rovina(monitor[0].celle, 1, Vector3.ZERO); ok("colpito, un monitor si spegne %s" % [o._spenti], o._spenti.size() == 1)
	var viste := {}
	for c in m.board.rompibili: var r: Dictionary = m.board.rompibili[c]; if r.nome in NUOVI and not viste.has(r.nome): viste[r.nome] = true; d.rovina(r.celle, 3, Mappa.at(c) + Vector3(1, 0, 0))
	d.crollo.pulisci()   # i resti si vedono a crollo finito
	for n in NUOVI: ok("si distrugge: " + n, viste.has(n) and d.ripari.values().any(func(r: Dictionary) -> bool: return r.nome == n and r.stadio == 3 and r.resti.visible))
	Ambiente.attiva = false; o.aggiorna(); ok("si spegne dalle impostazioni, luci e vetri restano", not o.visible and not o.is_processing() and is_equal_approx(o._luna.light_energy, piano) and o.vetrate.is_visible_in_tree()); Ambiente.attiva = true; o.aggiorna()
	g.start(false); await process_frame; ok("partita nuova: monitor accesi", o._spenti.is_empty())

func _passi() -> void:
	var sotto := {}; var s := func(x: float, z: float) -> String: return MappaOspedale.superficie(Vector3(x, 0, z))
	for z in range(5, 11): for x in [5, 6, 17, 18]: sotto[s.call(x + 0.5, z + 0.5)] = true
	ok("passi giusti per pavimento", s.call(3.5, 2.5) == "cemento" and s.call(7.5, 2.5) == "cemento" and s.call(14.5, 6.5) == "cemento" and s.call(11.5, 4.5) == "detriti" and s.call(12.5, 7.5) in ["terra", "detriti"] and s.call(11.5, 5.5) in ["asfalto", "ghiaia"] and sotto.has("vetro") and sotto.has("cemento"))
	ok("fuori e dentro", MappaOspedale.all_aperto(Vector3(11.5, 0, 5.5)) and MappaOspedale.all_aperto(Vector3(12.5, 0, 7.5)) and not MappaOspedale.all_aperto(Vector3(14.5, 0, 6.5)) and not MappaOspedale.all_aperto(Vector3(3.5, 0, 2.5)))
	ok("campioni nuovi", ["mat_coccio_1", "mat_coccio_2", "mat_coccio_3", "mat_bip", "mat_monitor_piatto", "amb_ospedale", "amb_interfono", "amb_carrello"].all(func(n: String) -> bool: return ResourceLoader.exists("res://audio/effetti/" + n + ".ogg")))
