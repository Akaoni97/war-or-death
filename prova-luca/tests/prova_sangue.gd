extends SceneTree
## Il sangue: va dove deve andare, resta fuori dai muri, non svela chi e nascosto, si spegne dalle impostazioni.
const F := "user://prova_sangue.cfg"
var g: Node; var s: Sangue; var bad := 0
func ok(n: String, v: bool, x: Variant = "") -> void:
	print("OK      " if v else "ERRORE  ", n, "  ", x)
	if not v: bad += 1
func punti(solo := -1) -> Array:
	var out := []
	for k in s.segni.values(): if solo < 0 or k.quale == solo: out.append(k.p)
	return out
func metti(id: int, c: Vector2i, visto := true) -> void: g.battle.units[id].cell = c; g.pieces[id].cell = c; g.pieces[id].position = Mappa.at(c); g.pieces[id].visible = visto
func spara(u: int, danno := 3) -> void:
	for i in 3: g._ferito({unit = u, target = 7, hit = true, damage = danno}, i, 3)
func misura(p: Array, da: Vector3) -> Vector2:   # quanto va avanti lungo x, quanto si apre
	var a := 0.0; var l := 0.0
	for q: Vector3 in p: a += (q.x - da.x) / p.size(); l += absf(q.z - da.z) / p.size()
	return Vector2(a, l)
## Dodici colpi: uno solo e in mano al caso.
func media(u: int, da: Vector3) -> Vector2:
	var m := Vector2.ZERO
	for i in 12: s.pulisci(); spara(u); m += misura(punti(), da) / 12.0
	return m
func passi(id: int, celle: Array, visto := true) -> void:
	for i in celle.size() - 1: s.passo(id, Mappa.at(celle[i]), Mappa.at(celle[i + 1]), false, visto, 3); s._ora += 1.0
func _init() -> void: _run()
func _run() -> void:
	await process_frame; DirAccess.remove_absolute(ProjectSettings.globalize_path(F)); Impostazioni.percorso = F
	g = load("res://partita/partita.tscn").instantiate(); g.map = Mappa.new(); root.add_child(g); g.start(true); g.set_process(false); s = g.sangue; s.set_process(false)
	for p in g.pieces: p.visible = false
	ok("partita nuova senza sangue", s.macchie == 0 and punti().is_empty())
	metti(1, Vector2i(9, 7)); metti(4, Vector2i(9, 7)); metti(0, Vector2i(9, 7)); metti(7, Vector2i(12, 7)); var qui := Mappa.at(Vector2i(12, 7))
	spara(1); var a := misura(punti(), qui); ok("schizza dalla parte opposta a chi spara", punti().size() > 30 and a.x > 0.4, a)
	var c := media(4, qui); var p := media(0, qui); ok("cecchino lungo e stretto, pesante largo", c.x > p.x and c.y / c.x < 0.6 * p.y / p.x, [c, p])
	g.pieces[1].visible = false; var n := media(1, qui); s.pulisci(); spara(1); ok("chi spara dal buio non lascia una direzione", punti().size() > 20 and absf(n.x) < 0.3, n)
	s.pulisci(); spara(1, 0); ok("colpo parato: niente sangue", s.macchie == 0)
	g.pieces[7].visible = false; spara(1); passi(7, [Vector2i(12, 7), Vector2i(13, 7), Vector2i(14, 7)], false); ok("nemico nascosto: ne schizzi ne scia", s.macchie == 0); g.pieces[7].visible = true
	# dentro i muri non deve finire niente
	s.pulisci(); g.pieces[1].visible = true; var muri := Danni.muri_di(g.map); var dentro := 0; var sul_muro := 0
	for x in [Vector2i(15, 10), Vector2i(12, 13), Vector2i(17, 5), Vector2i(7, 5), Vector2i(21, 7), Vector2i(10, 3)]:
		for d in [Vector2i(-2, 0), Vector2i(2, 0), Vector2i(0, 2), Vector2i(0, -2)]: metti(7, x); metti(1, x + d); spara(1); s.cade(Mappa.at(x), Vector3(-d.x, 0, -d.y) / 2, 0.0, 3)
	for k in s.segni.values():
		for m in muri: if m.grow(-0.005).has_point(k.p): dentro += 1
		if absf(k.n.y) < 0.3: sul_muro += 1
	ok("nessuna macchia dentro i muri, molte sopra", dentro == 0 and sul_muro > 30, [dentro, sul_muro])
	ok("mai piu del massimo", s._mm.visible_instance_count <= Sangue.GRANDI + Sangue.PICCOLE and s._volo.size() <= Sangue.VOLO)
	# pozze: forme e misure diverse, mai due uguali di fila; la ferita butta finche il corpo e a terra
	var forme := {}; var mi := 9.0; var ma := 0.0; s.pulisci()
	for i in 30: s.cade(Mappa.at(Vector2i(12, 10)), Vector3.ZERO, 0.0, 3, ["precisa", "pesante", "carabina"][i % 3])
	for k in s.segni.values(): if k.quale in Sangue.T.pozze: forme[k.quale] = true; mi = minf(mi, k.mis.x); ma = maxf(ma, k.mis.x)
	ok("pozze di tante forme e misure", forme.size() == 6 and ma > mi * 2.5, [forme.size(), mi, ma])
	for visto in [true, false]:
		s.pulisci(); var v: Pedina = g.pieces[8]; metti(8, Vector2i(12, 7), visto); v.corpo = null; v.posa = "ready"; v._muore("precisa", Vector3.RIGHT, [] as Array[AABB]); s.sgorga(v, "precisa", 3)
		for i in 60: v._passo(1.0 / 30); s._process(1.0 / 30)
		var gia := s.macchie; for i in 60: v._passo(1.0 / 30); s._process(1.0 / 30)
		var dopo := s.macchie; for i in 200: s._process(1.0 / 30)
		var alla_fine := s.macchie; for i in 60: s._process(1.0 / 30)
		if visto: ok("sgorga mentre cade, poi a fiotti, poi smette", gia > 20 and dopo > gia and s.macchie == alla_fine, [gia, dopo, alla_fine])
		else: ok("chi non si vede non sgorga", s.macchie == 0)
	metti(8, Vector2i(1, 1), false); s.pulisci()
	# impronte: solo dopo la pozza, poi finiscono
	s.pulisci(); passi(1, [Vector2i(9, 7), Vector2i(10, 7), Vector2i(11, 7)]); ok("senza pozza niente impronte", s.macchie == 0)
	# una pozza sola: con le chiazze staccate che cade() a volte aggiunge si risporca le suole, e le impronte sono giustamente di piu
	s.cade(Mappa.at(Vector2i(11, 7)), Vector3.ZERO, 0.0, 3); s._pozze.resize(1); s._ora = 8.0; passi(1, [Vector2i(9, 7), Vector2i(10, 7), Vector2i(11, 7), Vector2i(12, 7), Vector2i(13, 7), Vector2i(14, 7), Vector2i(15, 7), Vector2i(16, 7), Vector2i(17, 7), Vector2i(18, 7), Vector2i(19, 7)])
	var orme := punti(Sangue.T.suole[0]).size() + punti(Sangue.T.suole[1]).size(); ok("impronte dopo la pozza, poi si puliscono", orme >= 6 and orme <= Sangue.PASSI_SPORCHI, orme)
	s.pulisci(); s.ferite[1] = 1.0; passi(1, [Vector2i(9, 7), Vector2i(10, 7), Vector2i(11, 7)]); ok("il ferito lascia gocce", s.macchie > 4, s.macchie)
	for i in 6: passi(1, [Vector2i(9, 7), Vector2i(10, 7)])
	var prima := s.macchie; passi(1, [Vector2i(9, 7), Vector2i(10, 7)]); ok("poi smette", s.macchie == prima)
	# due giocatori: ognuno vede il suo
	ok("vede chi guarda e chi perde sangue", g._chi_vede(7) == 3 and g._chi_vede(1) == 1); s.guarda(1); ok("cambia chi guarda", s._mat.get_shader_parameter("chi") == 2); s.guarda(0)
	# un riparo che cede si porta via il sangue che aveva addosso
	s.pulisci(); var cassa: Node3D = g.effetti.danni.casse.keys()[0]; s._piccola(cassa.position + Vector3(0, 0.4, 0.5), Vector3.BACK, Vector3.RIGHT, 4, Vector2.ONE * 0.1, 0.1, 1.0, 3, 0.0, cassa); var pr := punti().size(); g.effetti.danni.ceduto.emit("p_cassa_m", cassa.position, true); ok("riparo rotto: niente sangue in aria", pr == 1 and punti().is_empty())
	metti(7, Vector2i(12, 7)); metti(0, Vector2i(9, 7)); var t0 := Time.get_ticks_usec(); for i in 10: spara(0)
	var ms := (Time.get_ticks_usec() - t0) / 30000.0; ok("un proiettile costa poco", ms < 6.0, "%.2f ms" % ms)
	g.impostazioni.cambia("sangue", false); ok("si spegne", not s.visible and not Sangue.attivo); var altra := Impostazioni.new(); root.add_child(altra); ok("la scelta resta", altra.valori.sangue == false); altra.cambia("sangue", true); ok("si riaccende", s.visible)
	g.start(true); ok("ricominciando sparisce", punti().is_empty() and s.ferite.is_empty()); g.free()
	for m: Mappa in [MappaCitta.new(), MappaTavola.new(), MappaSupermercato.new()]:
		g = load("res://partita/partita.tscn").instantiate(); g.map = m; root.add_child(g); g.start(true); s = g.sangue; var q: Vector2i = m.partenze[1][0]; metti(7, q); metti(1, q + Vector2i(-3, 0)); spara(1); g.sangue.cade(Mappa.at(q), Vector3.RIGHT, 0.0, 3); ok("anche su " + m.nome, s.macchie > 30, s.macchie); g.free()
	print("errori: ", bad); quit(bad)
