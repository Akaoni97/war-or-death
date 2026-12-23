extends SceneTree
## Le cadute: ogni arma fa cadere e accusare a modo suo, il corpo resta intero, fuori dai muri e vicino alla sua casella, e poi si rialza.
var bad := 0; var niente: Array[AABB] = []
func ok(n: String, v: bool, x: Variant = "") -> void:
	print("OK      " if v else "ERRORE  ", n, "  ", x)
	if not v: bad += 1
func soldato(ruolo := Unit.Role.ASSAULT, posa := "aim") -> Pedina:
	var p := Pedina.new(); root.add_child(p); p.setup(Unit.new(0, 0, ruolo, Vector2i(4, 4)), StandardMaterial3D.new(), Color.WHITE); p.pose(posa); p._passo(1.0); p._passo(1.0); return p
func testa(p: Pedina) -> Vector3: return p.fig.transform * p.ossa.get_bone_global_pose(Scheletro.HEAD).origin
func avanti(p: Pedina, t: float) -> void:
	var k := 0.0
	while k < t: p._passo(1.0 / 60); k += 1.0 / 60
func osso_storto(c: Corpo) -> float:
	var m := 0.0
	for i in Corpo.OSSA.size(): m = maxf(m, absf(c.x[Corpo.OSSA[i][0]].distance_to(c.x[Corpo.OSSA[i][1]]) / c._l[i] - 1.0))
	return m
## Le gambe: non si attraversano, non girano di scatto, non entrano nel pavimento e alla fine stanno ferme.
func gambe() -> void:
	for arma: String in Corpo.MODI:
		var vicine := 9.0; var giro := 0.0; var fondo := 9.0; var fine := 0.0; var tremito := 0.0
		for s in 8:
			var p := soldato([Unit.Role.HEAVY, Unit.Role.ASSAULT, Unit.Role.SNIPER, Unit.Role.MEDIC, Unit.Role.ENGINEER][s % 5], "kneel" if s % 4 == 3 else "aim"); p._nasce(niente); p.corpo._c.seed = 50 + s; p._muore(arma, Vector3(-1, 0, 0).rotated(Vector3.UP, s * 0.8), niente)
			var g := p.ossa.g; var prima: Array[Quaternion] = []; var punti := []
			for b in range(8, 14): for v in Scheletro.sagoma(p.fig.mesh, b): punti.append([b, v - p.ossa.get_bone_rest(b).origin])
			while not p.corpo.fermo and p.corpo.tempo < 5.0:
				p._passo(1.0 / 60); var ora: Array[Quaternion] = []; var t := {}
				for b in range(8, 14): t[b] = p.fig.transform * p.ossa.get_bone_global_pose(b); ora.append(t[b].basis.orthonormalized().get_rotation_quaternion())
				for i in prima.size(): giro = maxf(giro, rad_to_deg(prima[i].angle_to(ora[i])))
				prima = ora
				var q := Geometry3D.get_closest_points_between_segments(t[9].origin, t[10].origin, t[12].origin, t[13].origin); vicine = minf(vicine, q[0].distance_to(q[1]))
				if p.corpo.tempo > 0.35: for v in punti: fondo = minf(fondo, (t[v[0]] * v[1]).y)
				if p.corpo.tempo > p.corpo._da_terra + 0.1 and p.corpo._da_terra > 1.7: for i in p.corpo.x.size(): tremito = maxf(tremito, p.corpo.x[i].distance_to(p.corpo.o[i]))
			fine = maxf(fine, p.corpo.tempo); p.free()
		ok(arma + ": gambe a posto", vicine > 0.08 and giro < 50.0 and fondo > -0.04 and tremito < 0.004 and fine < 3.5, "distanza %.2f, giro %d gradi a fotogramma, fondo %.3f, tremito %.4f, ferme dopo %.1f s" % [vicine, giro, fondo, tremito, fine])

func _init() -> void: _run()
func _run() -> void:
	await process_frame; var dir := Vector3(-1, 0, 0)   # il soldato guarda +X, il colpo arriva da davanti
	var dati := {}
	for arma: String in Corpo.MODI:
		var giu := 0.0; var dove := 0.0; var alto := 0.0; var storto := 0.0; var lontano := 0.0; var resta := 0.0; var fermi := 0; var basso := 9.0; const N := 10
		for s in N:
			var p := soldato([Unit.Role.HEAVY, Unit.Role.ASSAULT, Unit.Role.SNIPER][s % 3], "kneel" if s % 4 == 3 else "aim"); p._nasce(niente); p.corpo._c.seed = s; var su := testa(p).y; p._muore(arma, dir, niente); var t := 0.0
			while not p.corpo.fermo and t < 5.0:
				p._passo(1.0 / 60); t += 1.0 / 60; alto = maxf(alto, testa(p).y - su)
				if not p.corpo.caduto: giu += 1.0 / 60 / N
				for q in p.corpo.x: basso = minf(basso, q.y)
			fermi += int(p.corpo.fermo); dove += p.corpo.busto().x / N; storto = maxf(storto, osso_storto(p.corpo)); lontano = maxf(lontano, (p.corpo.busto() * Vector3(1, 0, 1)).length()); resta = maxf(resta, testa(p).y); p.free()
		dati[arma] = {giu = giu, dove = dove, alto = alto}
		ok(arma + ": a terra, intero, vicino", fermi == N and storto < 0.12 and lontano < 1.35 and resta < 0.45 and basso > 0.0, "tocca dopo %.2f s, finisce a %.2f, sale %.2f | ossa %.0f%%, lontano %.2f, testa %.2f" % [giu, dove, alto, storto * 100, lontano, resta])
	ok("il cecchino abbatte di netto, la ferita piega piano", dati.precisa.giu < dati.pesante.giu and dati.precisa.giu < dati.leggera.giu and dati.sfinito.giu > dati.precisa.giu * 1.5)
	ok("colpito va indietro, ferito o carabina cade in avanti", dati.precisa.dove < -0.3 and dati.pesante.dove < -0.2 and dati.leggera.dove < -0.2 and dati.carabina.dove > 0.0 and dati.sfinito.dove > 0.0)
	ok("solo lo scoppio solleva", dati.scoppio.alto > 0.12 and dati.leggera.alto < 0.05 and dati.sfinito.alto < 0.05)
	gambe()
	# contro un muro e contro una cassa: mai dentro
	var ost: Array[AABB] = [AABB(Vector3(-0.56, 0, -0.5), Vector3(0.12, 0.92, 1)), AABB(Vector3(0.1, 0, 0.61), Vector3(0.78, 0.8, 0.78))]; var dentro := 0
	for arma: String in Corpo.MODI: for s in 4:
		var p := soldato(); var qui: Array[AABB] = []; for b in ost: qui.append(AABB(b.position + p.position, b.size))
		p._nasce(qui); p.corpo._c.seed = s; p._muore(arma, dir, qui); p.corpo.fino_in_fondo()
		for q in p.corpo.x: for b in ost: dentro += int(b.grow(-0.01).has_point(q))
		p.free()
	ok("mai dentro muri e casse", dentro == 0, dentro)
	# chi resta vivo lo sente e torna in posa
	var mosso := {}
	for arma: String in Corpo.ACCUSA:
		var m := 0.0; var torna := 0.0
		for s in 6:
			var p := soldato(); var prima := testa(p); p._nasce(niente); p.corpo._c.seed = s; p.accusa(dir, arma, niente)
			for k in 30: p._passo(1.0 / 60); m = maxf(m, testa(p).distance_to(prima))
			avanti(p, 1.2); torna = maxf(torna, testa(p).distance_to(prima)); ok("si riprende", p.corpo == null) if p.corpo != null else null; p.free()
		mosso[arma] = m; ok(arma + ": lo sente e si riprende", m > 0.012 and m < 0.75 and torna < 0.01, "testa spostata di %.2f, poi %.3f" % [m, torna])
	ok("il cecchino si sente di piu", mosso.precisa > mosso.leggera and mosso.precisa > mosso.carabina)
	# il corpo resta com'e e poi si rialza dal posto in cui sta
	var r := soldato(); r.die(0.1, "precisa", dir, niente, false); avanti(r, 3.0); await create_timer(1.6).timeout; ok("da rianimare: resta a terra", r.visible and r.position.y == 0.0 and testa(r).y < 0.45)
	var steso := testa(r); r.steso(niente); r.face(Vector2i(0, 1)); ok("chi e gia steso non si muove", testa(r).is_equal_approx(steso)); r.hp = 2; r.pose("ready"); r._passo(0.02); ok("si rialza da li, senza scatti", testa(r).distance_to(steso) < 0.12, testa(r).distance_to(steso)); await create_timer(1.3).timeout; ok("in piedi", testa(r).y > 1.0 and r.corpo == null and r._base.visible); r.free()
	# al rallentatore stesso risultato, a scatti piccoli
	var l := soldato(); l._nasce(niente); l._muore("precisa", dir, niente); var salto := 0.0; var pr := testa(l)
	for k in 200: l._passo(0.002); salto = maxf(salto, testa(l).distance_to(pr)); pr = testa(l)
	ok("al rallentatore e fluido", salto < 0.03, salto); l.free()
	var c := soldato(); c._nasce(ost); c._muore("pesante", dir, ost); var t0 := Time.get_ticks_usec(); for k in 60: c._passo(1.0 / 60)
	var ms := (Time.get_ticks_usec() - t0) / 60000.0; ok("costa poco", ms < 4.0, "%.2f ms a fotogramma" % ms); c.free()
	# in partita: cade nel momento in cui arriva il colpo, e chi spara dal buio non lascia un verso
	Impostazioni.percorso = "user://prova_cadute.cfg"; Mappa.file = "user://prova_mappa.cfg"; Engine.time_scale = 4.0
	var g: Node = load("res://partita/partita.tscn").instantiate(); g.map = Mappa.new(); root.add_child(g); g.start(false); g._senza = -99
	for x in [[1, Vector2i(16, 6)], [8, Vector2i(16, 9)]]: g.battle.units[x[0]].cell = x[1]; g.pieces[x[0]].cell = x[1]; g.pieces[x[0]].position = Mappa.at(x[1]); g.pieces[x[0]].visible = true
	var e := {type = "shot", unit = 1, target = 8, hit = true, damage = 1, absorbed = 0, seen_by = [0, 1]}; var v: Pedina = g.pieces[8]
	g._ferito(e, 0, 3); ok("ogni proiettile si sente", v.corpo != null and not v.corpo.morto and v.corpo._dir.z > 0.9)
	v.hp = 2; g._arrivato(2, 3, e); ok("se il proiettile arriva tardi, chi ha ancora vita resta in piedi", v.posa != "morto"); e.mortale = true; g.battle.units[8].hp = 0; v.hp = 1; g._arrivato(2, 3, e); ok("cade quando arriva l'ultimo", v.posa == "morto" and v.corpo.morto and v.corpo.modo.spinta == Corpo.MODI.leggera.spinta); await g._cade(8); ok("una volta sola, poi si va avanti", not g._in_caduta.has(8) and g._botta.is_empty())
	g.pieces[1].visible = false; g.pieces[7].visible = true; g.pieces[7].corpo = null; e.target = 7; g._ferito(e, 0, 3); var suo: Pedina = g.pieces[7]; ok("dal buio: cade all'indietro rispetto a se", suo.corpo._dir.is_equal_approx(Vector3(-sin(suo._yaw), 0, -cos(suo._yaw))))
	g.free(); print("ERRORI ", bad); quit(bad)
