extends SceneTree
## Il colpo decisivo e il riepilogo: quando partono, che il tempo e la camera tornino sempre a posto, che i conti siano giusti. Senza schermo.
var bad := 0; var g: Node; var visti := []
func ok(n: String, v: bool) -> void:
	print("OK      " if v else "ERRORE  ", n)
	if not v: bad += 1
func _init() -> void: _run()
func normale() -> bool: return is_equal_approx(Engine.time_scale, 4.0) and not g.decisivo.attivo and g.ui.visible and not g.decisivo.vista.visible and g.rig.cam.current
## Una partita con chi spara e chi cade gia pronti. soli: il bersaglio e l'ultimo della sua squadra.
func campo(chi: int, cade: int, soli: bool, da := Vector2i(16, 6), a := Vector2i(16, 9)) -> void:
	g.start(false); var b = g.battle
	for x in [[chi, da], [cade, a]]: b.units[x[0]].cell = x[1]; g.pieces[x[0]].cell = x[1]; g.pieces[x[0]].position = Mappa.at(x[1])
	b.units[cade].hp = 1; b.units[cade].scudo = 0; g.pieces[cade].hp = 1; g.scudi[cade] = 0
	if soli: for i in b.units.size(): if Battle.lato(i) == Battle.lato(cade) and i != cade: b.units[i].hp = 0; g.pieces[i].hp = 0; g.pieces[i].visible = false
	b._refresh_sight(); g._fog(true); g.pieces[cade].visible = true; g._select(chi); visti.clear()
func filtri() -> int:
	var k := 0
	for b in AudioServer.bus_count:
		if AudioServer.get_bus_name(b).begins_with("BE051 "): continue   # i filtri fissi dei muri (acustica_be.gd): ci sono sempre, non sono l'ovattato del colpo
		for i in AudioServer.get_bus_effect_count(b): k += int(AudioServer.is_bus_effect_enabled(b, i) and AudioServer.get_bus_effect(b, i) is AudioEffectLowPassFilter)
	return k
func colpisci(chi: int, cade: int) -> void:   # con un seme che va a segno
	for s in 60:
		g.battle._rng.seed = s
		if g.battle._rng.randi_range(1, 100) <= 40: g.battle._rng.seed = s; break
	await g._act({type = "shoot", unit = chi, target = cade})
func lista(a: Array) -> Array[Dictionary]:
	var r: Array[Dictionary] = []; r.assign(a); return r
func tiro(chi: int, cade: int) -> Array[Dictionary]: return [{type = "shot", unit = chi, target = cade, hit = true, damage = 1, absorbed = 0, seen_by = [0, 1]}, {type = "eliminated", unit = cade, seen_by = [0, 1]}] as Array[Dictionary]
func _run() -> void:
	Impostazioni.percorso = "user://prova_impostazioni.cfg"; Mappa.file = "user://prova_mappa.cfg"; await process_frame; Engine.time_scale = 4.0
	g = load("res://partita/partita.tscn").instantiate(); g.map = Mappa.new(); root.add_child(g); await process_frame
	g.decisivo.aperto.connect(func(si: bool) -> void: if si: visti.append([g.decisivo.ultimo, g.decisivo._testo.sotto, g.decisivo._lato]))
	# l'ultimo nemico: sempre
	campo(1, 8, true); var piu_lento := [9.0]; process_frame.connect(func() -> void: piu_lento[0] = minf(piu_lento[0], Engine.time_scale)); await colpisci(1, 8)
	ok("ultimo nemico: sempre al rallentatore, una volta sola", g.battle.is_over and visti.size() == 1 and visti[0][0]); ok("il tempo rallenta davvero (%.2f su 4)" % piu_lento[0], piu_lento[0] < 0.5); ok("poi tutto torna come prima", normale())
	ok("si dice chi e come", "PESANTE A TERRA" in visti[0][1] and "ASSALTO" in visti[0][1]); ok("arriva la fine della partita", g.cover.visible and g.cover_box.get_children().any(func(c: Node) -> bool: return c is Riepilogo))
	ok("sotto il riepilogo niente comandi, poi tornano", g.end_btn.visibility_layer == 0); g.start(false); ok("comandi tornati", g.end_btn.visibility_layer == 1 and g.title.visibility_layer == 1)
	# gli altri: ogni tanto, mai due di fila
	campo(1, 8, false); var n := 0; var fila := 0; var prima := 0
	for i in 400:
		var m: int = g._momento(8); n += m; fila += int(m == 1 and prima == 1); prima = m
	ok("cadute normali: ogni tanto (%d su 400), mai due di fila" % n, n > 60 and n < 160 and fila == 0)
	g.pieces[8].visible = false; var nascosti := 0
	for i in 100: nascosti += g._momento(8)
	ok("chi non si vede: mai", nascosti == 0)
	# chi spara dal buio non viene svelato
	campo(8, 1, false); g.pieces[8].visible = false; g._senza = 9; while g._caso.randf() > 0.3: pass
	for s in 99: g._caso.seed = s; if g._caso.randf() < 0.3: g._caso.seed = s; break
	await g._play(tiro(8, 1)); ok("spara dal buio: ne nome ne direzione", visti.size() == 1 and visti[0][1] == "" and visti[0][2] == Vector3.ZERO and normale())
	# le armi grosse buttano il corpo indietro: la camera lo segue e non finisce sotto la scritta
	for arma in ["nibbio", "talpa", "orso", "mastino"]:
		campo(1, 8, true); g.pieces[1].prendi(arma); colpisci(1, 8); var dove := Vector2.ZERO; var lontano := 0.0; var t := 0; var d: ColpoDecisivo = g.decisivo
		while not d.attivo and t < 5000: t += 1; await process_frame
		while d.attivo and d._fine < 0: dove = d.cam.unproject_position(d._posto + d._spostato() + Vector3(0, 0.15, 0)) / d.scritte.get_viewport_rect().size; lontano = d._spostato().length(); await process_frame
		ok("%s: corpo a %.2f dalla casella, sullo schermo a %.2f, %.2f" % [arma, lontano, dove.x, dove.y], dove.x > 0.3 and dove.x < 0.7 and dove.y > 0.3 and dove.y < 0.68)
		while not g.cover.visible: await process_frame
	g.pieces[1].prendi("mastino")
	# saltare
	for quando in ["prima", "dopo"]:
		campo(1, 8, true); colpisci(1, 8); var t := 0
		while not (g.decisivo.attivo and g.decisivo._t > 0.35 and (quando == "prima" or g.decisivo._colpo > 0)) and t < 5000: t += 1; await process_frame
		var c := InputEventMouseButton.new(); c.button_index = MOUSE_BUTTON_LEFT; c.pressed = true; root.push_input(c); ok("clic %s del colpo: si salta" % quando, g.decisivo._fine >= 0)
		t = 0; while not g.cover.visible and t < 9000: t += 1; await process_frame
		ok("e la partita finisce lo stesso", g.cover.visible and normale() and not g.pieces[8].ring.visible)
	# ricominciare o uscire a meta
	campo(1, 8, true); colpisci(1, 8); while not g.decisivo.attivo or g.decisivo._colpo < 0: await process_frame
	g.start(false); ok("ricominciare a meta: tutto normale", normale()); await create_timer(1.0).timeout; ok("e resta normale", normale() and not g.battle.is_over and g.pieces[8].visible == g.battle.visible_enemies(0).has(g.battle.units[8]))
	campo(1, 8, true); colpisci(1, 8); while not g.decisivo.attivo or g.decisivo._colpo < 0: await process_frame
	ok("mentre e lento i suoni sono ovattati", filtri() == 2); g.free(); ok("uscire a meta: tempo e suoni normali", is_equal_approx(Engine.time_scale, 4.0) and filtri() == 0)
	# da ogni posto della mappa la vista su chi cade e libera
	for nome in ["magazzino", "supermercato", "uffici", "ospedale"]:
		Mappa.imposta_scelta(nome); g = load("res://partita/partita.tscn").instantiate(); root.add_child(g); g.start(false); var coperti := 0; var prove := 0; var b: Board = g.map.board; var passo := 3 if g.map.dimensione.x < 30 else 5
		for y in range(0, g.map.dimensione.y, passo): for x in range(0, g.map.dimensione.x, passo):
			if not b.is_walkable(Vector2i(x, y)): continue
			var p: Pedina = g.pieces[8]; p.cell = Vector2i(x, y); p.position = Mappa.at(p.cell); p.visible = true; prove += 1
			g.decisivo.apri(p, null, false, {titolo = "", colore = Color.WHITE, sotto = ""}); var cose: Array[AABB] = g.decisivo._ingombri(null).filter(func(q: AABB) -> bool: return maxf(q.size.x, q.size.z) > 0.2);   # i paletti sottili passano davanti un attimo
			g.decisivo._t = 1.0; g.decisivo._colpo = 1.0; g.decisivo._aggiorna(0.6)
			coperti += int(g.decisivo._coperto(g.decisivo.cam.position, g.decisivo._posto + Vector3(0, 0.55, 0), cose)); g.decisivo.chiudi()
		ok("%s: vista libera, %d posti coperti su %d" % [g.map.nome, coperti, prove], prove > 20 and coperti <= prove * 0.03); g.free()
	Mappa.imposta_scelta("magazzino")
	# i conti
	var cr := Cronaca.new(); var ev := lista
	cr.giocatore = 0; cr.segna({type = "shoot", unit = 1}, ev.call([{type = "shot", unit = 1, target = 6, hit = true, damage = 2, absorbed = 1}, {type = "bleed", unit = 6}, {type = "cover", giu = true}]))
	cr.giocatore = 1; cr.segna({type = "card", unit = 2}, ev.call([{type = "card", unit = 2, id = Carte.Id.CLAYMORE, to = Vector2i(3, 3)}]))
	cr.segna({type = "move", unit = 7}, ev.call([{type = "trap", unit = 7, tipo = Carte.Id.CLAYMORE, celle = [Vector2i(3, 3)], damage = 3, absorbed = 0}, {type = "eliminated", unit = 7}]))
	cr.segna({type = "end_turn"}, ev.call([{type = "hurt", unit = 6, damage = 1, absorbed = 0, causa = "sangue"}, {type = "eliminated", unit = 6}]))
	cr.segna({type = "card", unit = 3}, ev.call([{type = "card", unit = 3, id = Carte.Id.GRANATA, to = Vector2i(5, 5)}, {type = "hurt", unit = 4, damage = 2, absorbed = 0}, {type = "hurt", unit = 8, damage = 2, absorbed = 0}])); cr.segna({type = "revive", unit = 0}, ev.call([{type = "revive", unit = 0, target = 4}])); cr.segna({type = "shoot", unit = 1}, ev.call([]))
	var s := cr.soldati; ok("tiro, scudo, emorragia e riparo a chi ha sparato", s[1].danni == 4 and s[1].giu == 1 and s[1].ripari == 1 and s[1].tiri == 1); ok("trappola a chi l'ha messa", s[2].danni == 3 and s[2].giu == 1 and cr.caduta[7].causa == "claymore")
	ok("fuoco amico: nessun merito", s[3].danni == 2 and s[4].subiti == 2); ok("sfida: a ciascuno il suo", cr.giocatori[0].danni == 4 and cr.giocatori[1].danni == 5 and cr.giocatori[1].rialzati == 1); ok("migliore, premi e premi vuoti", cr.migliore(0) == 1 and cr.primo("danni") == 1 and cr.primo("rialzati") == 0 and cr.primo("mira") == -1)
	print("ERRORI %d" % bad); quit(bad)
