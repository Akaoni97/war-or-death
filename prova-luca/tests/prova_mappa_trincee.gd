extends SceneTree
## godot --headless --path . -s res://tests/prova_mappa_trincee.gd
## Trincee 24x16: pianta uguale per tutti e due, si esce solo dalle scalette, la trincea copre, il computer usa colline, trincee e burrone, in partita tutto sta alla sua altezza.
var bad := 0

func ok(n: String, v: bool) -> void:
	print("OK      " if v else "ERRORE  ", n)
	if not v: bad += 1

func _init() -> void: _run()

func _run() -> void:
	await process_frame; Impostazioni.percorso = "user://prova_impostazioni.cfg"; Mappa.file = "user://prova_trincee.cfg"
	var m := MappaTrincee.new(); m.build_rules(); _pianta(m); _partite(m); m.free(); await _schermo()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Mappa.file)); print("ERRORI ", bad); quit(bad)

func _pianta(m: MappaTrincee) -> void:
	var b := m.board; ok("24x16", b.size == Vector2i(24, 16))
	ok("sei partenze a testa, sul terreno, libere, diverse, specchiate", range(2).all(func(t: int) -> bool: return m.partenze[t].size() == 6 and m.partenze[t].all(func(c: Vector2i) -> bool: return m.partenze[t].count(c) == 1 and b.is_walkable(c) and b.quota(c) == MappaTrincee.TERRA and m._specchio(c) in m.partenze[1 - t])))
	ok("alla partenza nessuno in vista", m.partenze[0].all(func(a: Vector2i) -> bool: return m.partenze[1].all(func(c: Vector2i) -> bool: return not b.has_line_of_sight(a, c))))
	ok("2 casse di carte vere, una per parte, raggiungibili dal loro piano, specchiate", m.casse_carte.size() == 2 and m.casse_carte.all(func(c: Vector2i) -> bool: return b.is_crate(c) and m._specchio(c) in m.casse_carte and Board.DIRS.any(func(d: Vector2i) -> bool: return b.is_walkable(c + d) and not b.has_wall(c, c + d))))
	var occupate := {}; var doppie := []
	for p in m._props(): for c: Vector2i in p[3]: if occupate.has(c): doppie.append(c)
	else: occupate[c] = true
	ok("un oggetto solo per casella %s" % [doppie], doppie.is_empty())
	var passi := Cpu.distances(b, [m.partenze[0][0]] as Array[Vector2i]); var fuori := []; var sim := true; var livelli := {}; var uscite := []; var coperta := true
	for y in b.size.y: for x in b.size.x:
		var c := Vector2i(x, y); var s := m._specchio(c); if b.is_walkable(c): livelli[b.quota(c)] = livelli.get(b.quota(c), 0) + 1
		if b.is_walkable(c) and not passi.has(c): fuori.append(c)
		sim = sim and b.is_crate(c) == b.is_crate(s) and b.rompibili.has(c) == b.rompibili.has(s) and b.quota(c) == b.quota(s) and m._zona(c) == m._zona(s)
		for d in Board.DIRS:
			if not b.in_bounds(c + d): continue
			sim = sim and b.has_wall(c, c + d) == b.has_wall(s, s - d) and b.feritoie.has(b._edge(c, c + d)) == b.feritoie.has(b._edge(s, s - d))
			if absi(b.quota(c) - b.quota(c + d)) > 1 and not b.has_wall(c, c + d): ok("dislivello chiuso %s" % c, false)
			if m.in_trincea(c) and b.quota(c + d) == MappaTrincee.TERRA:
				if not b.has_wall(c, c + d) and not m.scaletta(c, c + d): uscite.append(c)
				if m.scaletta(c, c + d) and b.has_wall(c, c + d): uscite.append(c)
				if not b.ponti.has(c + d) and b.is_walkable(c + d) and b.is_walkable(c) and not m.scaletta(c, c + d) and b.in_bounds(c + d * 2) and b.quota(c + d * 2) == MappaTrincee.TERRA and b.has_line_of_sight(c, c + d * 2): coperta = coperta and b.is_covered(c, c + d * 2)
	ok("tutta collegata %s" % [fuori], fuori.is_empty()); ok("pianta uguale per tutti e due", sim); ok("dalla trincea si esce solo per le scalette %s" % [uscite], uscite.is_empty()); ok("il bordo della trincea ripara", coperta)
	ok("cinque livelli veri %s" % [livelli], range(5).all(func(q: int) -> bool: return livelli.get(q, 0) >= 4) and livelli[4] >= 24 and livelli[1] >= 30 and livelli[0] >= 20)
	var t := TavolaCarte.da(b)
	for w in m.fessure: if not (b.feritoie.has(b._edge(w[0], w[1])) and b.has_line_of_sight(w[0], w[1]) and not t.muri_liberi(w[0], w[1])): ok("feritoia %s: si vede e non si passa" % [w], false)
	for f in m.fili: if not (b.has_line_of_sight(f[0], f[1]) and b.has_wall(f[0], f[1])): ok("filo %s: si vede e non si passa" % [f], false)
	ok("un nome per ogni posto", m.dove(Vector2i(7, 1)) == "NEL BUNKER" and m.dove(Vector2i(11, 7)) == "SUL PONTE" and m.dove(Vector2i(8, 6)) == "IN TRINCEA" and m.dove(Vector2i(12, 3)) == "NEL BURRONE" and m.dove(Vector2i(1, 7)) == "")
	for id in [[Vector2i(7, 1), "nel bunker"], [Vector2i(8, 7), "in trincea"], [Vector2i(11, 7), "sul ponte"], [Vector2i(12, 3), "nel burrone"]]: ok("da chi parte %s in %d passi" % [id[1], passi[id[0]]], passi[id[0]] <= 22)

func _partite(m: MappaTrincee) -> void:
	var P: GDScript = load("res://partita/partita_carte.gd"); var b0 := m.board; var vinte := {0: 0, 1: 0, -1: 0}; var inizia := 0; var lento := preload("res://tests/cronometro.gd").new(); var dove := {0: 0, 1: 0, 2: 0, 3: 0, 4: 0}; var mosse := 0; var tiri := 0; var alto := 0; var primo := 0; var finite := 0; var quante := 40 if OS.get_environment("TANTE") != "" else 12
	for g in quante:
		seed(900 + g)   # senza seme il computer gioca partite diverse a ogni giro e la prova diventa una lotteria
		var b: BattagliaCarte = P.crea(TavolaCarte.da(b0), 900 + g, m.partenze, m.casse_carte); Inizio.applica(b, m.nome, g % 2)
		var ai := [P.crea_cpu(0, m.pattuglia), P.crea_cpu(1, m.pattuglia)]; var k := 0; var visto := false
		for t in 2: ai[t].giro.assign(m.giri[t][(g / 2 + t) % 2])
		while not b.is_over and k < 6000:
			k += 1; var t0 := Time.get_ticks_usec(); var a: Dictionary = ai[b.current_team].choose(b); lento.segna(Time.get_ticks_usec() - t0); var ev := b.apply(a)
			if ev.is_empty(): ok("azione valida %s" % a, false); break
			for e in ev:
				if e.type == "shot": tiri += 1; alto += int(b0.dall_alto(b.units[e.unit].cell, b.units[e.target].cell)); if not visto: visto = true; primo += b.round_number
				if e.type == "step": mosse += 1; dove[b0.quota(e.to)] += 1
		finite += int(b.is_over); vinte[b.winner] += 1; inizia += int(b.winner == g % 2)
	print("%d partite: vittorie %s, vince chi comincia %d, primo sparo al round %.1f, passi per livello %s su %d, tiri dall'alto %d%%, scelta %d ms" % [quante, vinte, inizia, primo / float(quante), dove, mosse, 100 * alto / maxi(1, tiri), lento.peggiore() / 1000])
	ok("il computer usa trincee, colline e burrone", [0, 1, 4].all(func(q: int) -> bool: return dove[q] * 100 / maxi(1, mosse) >= 3) and alto * 100 / maxi(1, tiri) >= 8); ok("finiscono tutte", finite == quante); ok("ci si incontra presto", primo / float(quante) <= 4.5); ok("la CPU sceglie sotto i 100 ms (di solito %d, una volta %d)" % [lento.solito() / 1000, lento.peggiore() / 1000], lento.svelto(100000))

func _schermo() -> void:
	Mappa.imposta_scelta("trincee"); root.size = Vector2i(1600, 900); var g: Node = load("res://partita/partita.tscn").instantiate(); root.add_child(g); g.start(true); await create_timer(0.3).timeout
	ok("la scelta apre le Trincee", g.map is MappaTrincee); var m: MappaTrincee = g.map; var b: Board = m.board; var d: Danni = g.effetti.danni
	var celle := {}; for c in b.rompibili: celle[b.rompibili[c].celle[0]] = true
	ok("ogni riparo rompibile ha il suo modello (%d)" % celle.size(), d.ripari.size() == celle.size())
	ok("ogni oggetto nuovo ha nome, materiale e suono", ["p_munizioni_m", "p_carretto_m"].all(func(x: String) -> bool: return Ripari.PEZZO.has(x) and Ripari.UFFICIO.has(x) and SuoniMateriali.CEDE.has(x) and g.RIPARI.has(x)))
	var a: Array = get_nodes_in_group("atmosfera"); ok("una sola atmosfera, la sua", a.size() == 1 and a[0] is AmbienteTrincee); a[0].colpo_lontano(); await create_timer(0.7).timeout; ok("il colpo lontano fa cadere la terra", a[0].tremori == 1 and a[0]._terra.emitting)
	ok("le cornici delle casse stanno sul loro piano", g.segni.keys().all(func(c: Vector2i) -> bool: return absf(g.segni[c].position.y - Mappa.at(c).y - 0.03) < 0.001))
	# il terreno disegnato passa per l'altezza delle regole, dove si cammina
	var storte := []
	for y in b.size.y: for x in b.size.x: var c := Vector2i(x, y); if b.is_walkable(c) and not b.ponti.has(c) and absf(m.in_superficie(Vector2(x + 0.5, y + 0.5)) - Mappa.at(c).y) > 0.09: storte.append(c)
	ok("sotto i piedi c'e sempre il terreno %s" % [storte], storte.is_empty())
	# il mouse trova la casella che si vede, a ogni livello
	g.rig.set_process(false); var sbagliate := []
	for p in g.pieces: p.visible = false
	for c in [Vector2i(2, 7), Vector2i(7, 1), Vector2i(8, 6), Vector2i(12, 4), Vector2i(11, 7), Vector2i(5, 11), Vector2i(4, 2), Vector2i(16, 14), Vector2i(10, 5)]:
		g.rig.position = Mappa.at(c); g.rig.pitch = 70.0; g.rig.dist = 20.0; g.rig._place(); var preso: Vector2i = g._pick(g.rig.cam.unproject_position(Mappa.at(c))); if preso != c: sbagliate.append([c, preso])
	ok("click giusto su strada, bunker, trincea, burrone e ponte %s" % [sbagliate], sbagliate.is_empty())
	# chi cade in trincea ci resta
	var buca := Vector2i(6, 11); var p: Pedina = g.pieces[0]; p.visible = true; p.step(buca, false); ok("in trincea sta all'altezza della trincea", is_equal_approx(p.position.y, Quota.MEZZO))
	p.steso(g.sangue.ingombri(p.position)); var fuori := 0; for q in p.corpo.x: var w: Vector3 = p.position + q; fuori += int(w.z < 10.9 or w.z > 12.1 or w.y < 0.5)
	ok("steso resta in trincea", fuori == 0)
	ok("il pavimento sotto un punto", is_equal_approx(m.suolo(Vector3(2.5, 1.0, 7.5)), 1.2) and is_equal_approx(m.suolo(Vector3(6.5, 0.9, 11.5)), 0.6) and m.suolo(Vector3(11.5, 0.4, 7.5)) == 0.0 and is_equal_approx(m.suolo(Vector3(11.5, 1.3, 7.5)), 1.2))
	# un colpo attraverso la feritoia del bunker passa, uno piu basso si pianta nel muro
	var muri := Danni.muri_di(m); var libero := func(y: float) -> bool: var da := Vector3(7.5, 2.4 + y, 2.5); return not muri.any(func(x: AABB) -> bool: return x.intersects_segment(da, da + Vector3(0, 0, 1.0)) != null)
	ok("dalla feritoia i colpi passano, dal muro no", libero.call(0.56) and not libero.call(0.30) and not libero.call(0.80))
	d.rovina([Vector2i(3, 4)], 3, Vector3(4, 1.2, 6)); d.rovina([Vector2i(4, 9), Vector2i(5, 9)], 3, Vector3(4, 1.2, 11)); d.crollo.pulisci(); for n in ["p_munizioni_m", "p_carretto_m"]: ok("si distrugge: " + n, d.ripari.values().any(func(r: Dictionary) -> bool: return r.nome == n and r.stadio == 3 and r.resti.visible))
	ok("passi giusti per terreno", MappaTrincee.superficie(Vector3(7.5, 2, 1.5)) == "cemento" and MappaTrincee.superficie(Vector3(12.5, 0, 3.5)) == "ghiaia" and MappaTrincee.superficie(Vector3(19.5, 1, 1.5)) == "legno" and MappaTrincee.superficie(Vector3(2.5, 1, 7.5)) == "ghiaia"); ok("campioni nuovi", ["passo_neve_1", "passo_neve_2", "passo_neve_3", "amb_vento_monte"].all(func(n: String) -> bool: return ResourceLoader.exists("res://audio/effetti/" + n + ".ogg")))
	g.free()
