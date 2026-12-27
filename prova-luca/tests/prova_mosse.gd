extends SceneTree
## Allarme, reazione, chi comincia, mosse da sbloccare: prima le regole, poi la scena coi tasti veri. Argomento facoltativo: cartella per le immagini.
var g: Node; var out := ""; var bad := 0
const SX := Vector2i(-1, 0)


func _init() -> void: _run.call_deferred()
func ok(n: String, v: bool) -> void:
	print("OK      " if v else "ERRORE  ", n)
	if not v: bad += 1
func un(b: BattagliaTattica, i: int) -> UnitaCarte: return b.units[i]
func di(ev: Array[Dictionary], t: String) -> Array: return ev.filter(func(e: Dictionary) -> bool: return e.type == t)


## Due soldati in campo aperto, uno di fronte all'altro. sd: il caso.
func campo(sd: int, casse := {}) -> BattagliaTattica:
	var t := TavolaCarte.new(Vector2i(24, 18))
	for c in casse: t.add_crate(c)
	var us: Array[Unit] = []
	for id in 10: us.append(UnitaCarte.new(id, id / 5, Unit.Role.ASSAULT, Vector2i(0 if id < 5 else 23, id % 5 * 2)))
	var b := BattagliaTelecamera.new(t, us, sd, 1, [])
	un(b, 0).cell = Vector2i(10, 9); un(b, 5).cell = Vector2i(12, 9)
	for u: UnitaCarte in b.units: u.verso = Vector2i.ZERO; u.mano.clear()
	b._refresh_sight(); return b


## Il blu si prepara, poi tocca al rosso.
func pronto(sd: int, modo: int, casse := {}) -> BattagliaTattica:
	var b := campo(sd, casse); b.apply({type = "end_turn"}); b.apply({type = "react", unit = 0, modo = modo}); b.apply({type = "end_turn"}); return b


func _regole() -> void:
	# reazione: rispondere
	var b := campo(1); b.apply({type = "end_turn"}); var ev := b.apply({type = "react", unit = 0, modo = Reazione.RISPONDI})
	ok("reazione: 1 azione, il tiro resta, il nemico non lo sa", un(b, 0).ap == 1 and not un(b, 0).has_shot and ev[0].seen_by == [0])
	ok("uno solo per squadra", b.apply({type = "react", unit = 1, modo = Reazione.RISPONDI}).is_empty())
	ok("non insieme alla guardia", b.apply({type = "guard", unit = 0}).is_empty())
	ok("modo inventato rifiutato", campo(1).apply({type = "react", unit = 5, modo = 7}).is_empty())
	var risposte := 0; var segno := 0; var N := 600; var bene := true
	for sd in N:
		b = pronto(sd, Reazione.RISPONDI); un(b, 0).hp = 9; ev = b.apply({type = "shoot", unit = 5, target = 0}); var t := di(ev, "shot")
		bene = bene and t.size() == 2 and t[1].unit == 0 and t[1].reazione and un(b, 0).reazione == 0
		risposte += t.size() - 1; segno += int(t.size() == 2 and t[1].hit)
	ok("chi e preso di mira risponde sempre, una volta", bene and risposte == N)
	var attesi := Reazione.PERCENTO + Tiro.AL_VOLO_VICINO   # i due stanno a 2 caselle (carte/tiro.gd)
	ok("a segno circa %d%% (%d%%)" % [attesi, 100 * segno / N], absf(100.0 * segno / N - attesi) < 6)
	bene = true
	for sd in 30: b = pronto(sd, Reazione.RISPONDI); un(b, 0).hp = 1; ev = b.apply({type = "shoot", unit = 5, target = 0}); bene = bene and (un(b, 0).is_alive() or di(ev, "shot").size() == 1)
	ok("a terra non risponde", bene)
	b = pronto(3, Reazione.RISPONDI); b.apply({type = "end_turn"}); ok("al proprio turno scade", un(b, 0).reazione == 0)
	# reazione: riparo. La cassa e sotto e davanti: basta scendere di una casella
	b = pronto(4, Reazione.RIPARO, {Vector2i(11, 10): 1}); un(b, 0).hp = 9; ev = b.apply({type = "shoot", unit = 5, target = 0})
	ok("si butta al coperto prima del colpo", un(b, 0).cell == Vector2i(10, 10) and ev[0].type == "reacted" and ev[1].type == "step" and di(ev, "shot").size() == 1 and b.board.is_covered(un(b, 0).cell, un(b, 5).cell))
	var dopo := true
	for sd in 40: b = pronto(sd, Reazione.RIPARO, {Vector2i(11, 10): 1}); un(b, 0).hp = 9; ev = b.apply({type = "shoot", unit = 5, target = 0}); dopo = dopo and di(ev, "shot")[0].damage <= Battle.DAMAGE_COVERED
	ok("il colpo prende la copertura", dopo)
	b = pronto(5, Reazione.RIPARO); un(b, 0).hp = 9; ev = b.apply({type = "shoot", unit = 5, target = 0})
	ok("senza ripari resta li, ancora pronto", un(b, 0).cell == Vector2i(10, 9) and di(ev, "reacted").is_empty() and un(b, 0).reazione == Reazione.RIPARO)
	# mosse chiuse
	b = campo(6); var chi := b.current_team * 5; ok("la Soppressione si usa solo se e aperta", not b.sopprimibili(un(b, chi)).is_empty()); b.sbloccate[b.current_team].erase("soppressione"); ok("chiusa: niente, azioni intatte", b.sopprimibili(un(b, chi)).is_empty() and b.apply({type = "suppress", unit = chi, target = 5 - chi}).is_empty() and un(b, chi).ap == 2)
	b = campo(6); b.sbloccate[1] = {}
	ok("mosse chiuse rifiutate, azioni intatte", b.apply({type = "guard", unit = 5}).is_empty() and b.apply({type = "react", unit = 5, modo = Reazione.RISPONDI}).is_empty() and un(b, 5).ap == 2)
	# allarme
	b = campo(7); b.allarme = Allarme.SOGLIA - 1; un(b, 0).hp = 9; ev = b.apply({type = "shoot", unit = 5, target = 0})
	ok("lo sparo riempie la barra", b.allarme == Allarme.SOGLIA and di(ev, "alarm").size() == 1)
	ok("non lo dice due volte", di(b.apply({type = "suppress", unit = 6, target = 0}), "alarm").is_empty())
	ev = b.apply({type = "end_turn"}); ok("a fine turno arrivano due casse e riparte da zero", di(ev, "supply").size() == 1 and di(ev, "supply")[0].cells.size() == 2 and b.allarme == 0)
	b = campo(8); b.apply({type = "end_turn"}); ok("senza rumore niente casse", b.allarme == 0 and b.rifornimenti.is_empty())
	ok("uno scoppio pesa di piu di uno sparo", Allarme.rumore({type = "boom"}) > Allarme.rumore({type = "shot"}) and Allarme.rumore({type = "move"}) == 0)
	# chi comincia: in certe mappe il primo turno e corto per tutte e due le squadre, e qualcuno ha carte in piu
	var con := func(x: BattagliaTattica, t: int, n: int) -> bool: return x.living(t).all(func(u: Unit) -> bool: return u.ap == n)
	for primo in 2:
		for nome in ["Magazzino", "Supermercato", "Ospedale", "Citta distrutta", "Cittadina (tavola tecnica)"]:
			var m := Mappa.new(); m.build_rules(); b = load("res://partita/partita_carte.gd").crea(TavolaCarte.da(m.board), 9, m.partenze, Carte.CASSE, [Libreria.a_caso(), Libreria.a_caso()])
			var r: Dictionary = Inizio.MAPPE.get(nome, {}); var quante: int = r.get("azioni", 2); Inizio.applica(b, nome, primo)
			var carte := [0, 0]; for u: UnitaCarte in b.units: carte[u.team] += u.mano.size() - int(Scorte.IN_DOTE.has(u.role))   # quella del Cecchino non viene dalla mappa
			ok("%s, comincia %d" % [nome, primo], b.current_team == primo and con.call(b, primo, quante) and con.call(b, 1 - primo, 0) and carte[primo] - carte[1 - primo] == r.get("carte_primo", 0) - r.get("carte_secondo", 0))
			b.apply({type = "end_turn"}); ok("poi l'altro, stesso round, con le stesse azioni", b.current_team == 1 - primo and b.round_number == 1 and con.call(b, 1 - primo, quante))
			b.apply({type = "end_turn"}); ok("poi round 2, azioni piene", b.round_number == 2 and con.call(b, primo, 2)); b.apply({type = "end_turn"}); ok("anche per l'altro", con.call(b, 1 - primo, 2))
			m.free()
	b = campo(9); b.primo_turno = 1; b.accorcia(); ok("turno corto: si muove una volta sola", con.call(b, 1, 1) and not b.apply({type = "suppress", unit = 5, target = 0}).is_empty() and un(b, 5).ap == 0)
	b.apply({type = "end_turn"}); ok("chi e soppresso perde anche quella, gli altri no", un(b, 0).ap == 0 and un(b, 1).ap == 1)
	ok("si legge prima di scegliere", Inizio.nota("Ospedale") != "" and Inizio.nota("Magazzino") == "" and Inizio.spiega("Supermercato")[0].contains("carta in più") and Inizio.spiega("Citta distrutta")[1].contains("carta in più") and Inizio.spiega("Cittadina (tavola tecnica)")[1].contains("4 carte") and not Inizio.spiega("Magazzino")[0].contains("cart"))
	for m in [MappaSupermercato.new(), MappaOspedale.new(), MappaCitta.new(), MappaTavola.new()]: ok("mappa in regola: " + m.nome, Inizio.MAPPE.has(m.nome)); m.free()


func tasto(k: Key) -> void:
	for giu in [true, false]: var e := InputEventKey.new(); e.keycode = k; e.pressed = giu; root.push_input(e, true); await process_frame
## Un click vero in mezzo al pulsante con quella scritta: se qualcosa gli sta davanti non si preme, come a chi gioca.
func click(t: String) -> void:
	for b: Button in g.sblocco.find_children("*", "Button", true, false):
		if b.text != t or not b.is_visible_in_tree(): continue
		var m := InputEventMouseMotion.new(); m.position = b.get_global_rect().get_center(); m.global_position = m.position; root.push_input(m, true); await process_frame
		for giu in [true, false]: var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_LEFT; e.pressed = giu; e.position = m.position; e.global_position = m.position; root.push_input(e, true); await process_frame
		return
func snap(n: String) -> void:
	if out == "": return
	for i in 25: await process_frame
	RenderingServer.render_loop_enabled = true; for i in 3: await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [out, n]); RenderingServer.render_loop_enabled = false
func fino(f: Callable, s := 40.0) -> bool:
	var t := Time.get_ticks_msec()
	while not f.call(): 
		if Time.get_ticks_msec() - t > s * 1000: return false
		await process_frame
	return true
## La partita finisce adesso, con questo vincitore.
func fine(chi: int) -> void: g.start(true); await tasto(KEY_ESCAPE); g.game += 1; g.battle.is_over = true; g.battle.winner = chi; g._finish()
## Ferma la lancetta a distanza d dalla frequenza giusta.
func tira(d: float) -> void: g.sorteggio._t = clampf(g.sorteggio.bersaglio + d, 0, 1); await tasto(KEY_SPACE)


func _scena() -> void:
	Carriera.attiva = true; Sorteggio.attivo = true; Carriera.file = "user://prova_carriera.cfg"; DirAccess.remove_absolute(ProjectSettings.globalize_path(Carriera.file))
	load("res://partita/partita_tattica.gd").file = "user://prova_mosse.cfg"
	g = load("res://partita/partita.tscn").instantiate(); root.add_child(g); Engine.time_scale = 4.0; await process_frame
	var S: Sorteggio = g.sorteggio
	g.start(true); ok("si apre l'intercettazione, la partita aspetta", S.visible and g.busy); ok("copre tutto lo schermo", S.size == root.get_visible_rect().size and g.sblocco.size == S.size); await snap("1_radio")
	await tira(0.0); ok("preso in pieno, tocca al computer", S.tiri[0] >= 0 and S.fase == Sorteggio.Fase.NEMICO)
	await fino(func() -> bool: return S.fase == Sorteggio.Fase.SCEGLI); ok("vince il piu vicino e sceglie", S.vince == 0); await snap("2_scelta")
	S._scegli(0); await process_frame; ok("comincia chi ha scelto", g.battle.current_team == 0 and g._my_turn() and not S.visible)
	ok("mosse chiuse all'inizio", g.tasti[0].disabled and g.reagisci.disabled and g._chiusa("guardia") and g._chiusa("reazione") and g._chiusa("soppressione"))
	g._spiega_reagisci(); await snap("3_chiuse")
	# scelta: prima loro
	g.start(true); await tira(0.0); await fino(func() -> bool: return S.fase == Sorteggio.Fase.SCEGLI); S._scegli(1)
	ok("prima loro: tocca al computer", g.battle.current_team == 1 and g.busy); ok("poi il turno torna a me, round 1", await fino(func() -> bool: return g._my_turn() or g.battle.is_over) and g.battle.current_team == 0 and g.battle.round_number == 1)
	# mancato di brutto: decide il computer, da solo
	g.start(true); await tira(0.5 if S.bersaglio < 0.5 else -0.5); await fino(func() -> bool: return not S.visible); ok("se vince il computer comincia lui", S.vince == 1 and g.battle.current_team == 1)
	g.start(true); await tasto(KEY_ESCAPE); ok("Esc salta", not S.visible)
	# si finisce una partita: la barra degli XP sotto il riepilogo, poi una finestra per livello
	await fine(0); await process_frame; var barra: Array = g.cover_box.get_children().filter(func(c: Node) -> bool: return c is BarraXp)
	ok("la barra degli XP sta fra il riepilogo e i pulsanti", barra.size() == 1 and g._fila.get_index() == barra[0].get_index() + 1 and barra[0]._d.xp >= Carriera.PARTITA + Carriera.VITTORIA)
	await fino(func() -> bool: return g.sblocco.visible, 10); ok("la prima vittoria porta al livello 3", g.sblocco.visible and Carriera.livello() == 3); await snap("4_sblocco_0")
	ok("prima il riepilogo intero, poi la mossa", g.sblocco.arma == "" and g.cover_box.get_children().all(func(c: Node) -> bool: return not (c is Riepilogo or c is BarraXp) or c.finito())); await tasto(KEY_ENTER); await snap("4_sblocco_1"); ok("poi la seconda", g.sblocco.visible)
	await tasto(KEY_ENTER); ok("si chiude", not g.sblocco.visible and g.sblocco.visibility_layer == 1); ok("aperte GUARDIA e SOPPRESSIONE, non la REAZIONE", Carriera.sbloccate().keys() == ["guardia", "soppressione"])
	var avuti := Carriera.xp(); await fine(1); ok("anche la sconfitta da XP, meno", Carriera.xp() - avuti == Carriera.PARTITA and Carriera.conti("deathmatch") == {giocate = 2, vinte = 1, perse = 1, pari = 0, uccisioni = 0}); g._mostra_sblocco(); while g.sblocco.visible: await tasto(KEY_ENTER)
	g.start(false); avuti = Carriera.xp(); g.battle.is_over = true; g.battle.winner = 0; g._finish(); ok("in due sullo stesso PC, uno contro l'altro: non conta", Carriera.xp() == avuti and g._xp.is_empty())
	# chi apre un'altra schermata prima della finestra non se la trova coperta: arriva quando la chiude
	Carriera.metti_xp(Carriera.soglia(7) - 5); g.start(true); await tasto(KEY_ESCAPE); g.cronaca.soldati[0].giu = 5; g.game += 1; g.battle.is_over = true; g.battle.winner = 0; g._finish(); ok("le uccisioni danno XP e restano nel conto", Carriera.xp() == Carriera.soglia(7) - 5 + 250 and Carriera.conti("deathmatch").uccisioni == 5); g.scelta_squadra.apri("DEATHMATCH"); await fino(func() -> bool: return g.sblocco.visible, 4)
	ok("con la scelta squadra aperta la finestra aspetta", not g.sblocco.visible and g.scelta_squadra._nuove.has("istrice")); g.scelta_squadra._indietro(); ok("poi si apre", await fino(func() -> bool: return g.sblocco.visible, 4) and g.sblocco.arma == "istrice")
	for i in 30: await process_frame   # la finestra finisce di comparire
	await click("PROVALA"); ok("col mouse: PROVALA spara", g.sblocco.vetrina.occupata()); await click("RICEVUTO"); ok("col mouse: RICEVUTO passa alla seconda", g.sblocco.visible and g.sblocco.arma == "gheppio"); await click("RICEVUTO"); ok("col mouse: RICEVUTO chiude", not g.sblocco.visible)
	while g.sblocco.visible: await tasto(KEY_ENTER)
	# chi ha fretta: preme Rigioca prima della finestra, la vede subito e poi comincia davvero
	Carriera.metti_xp(Carriera.soglia(9) - 50); g.start(true); await tasto(KEY_ESCAPE); g.game += 1; g.battle.is_over = true; g.battle.winner = 0; g._finish(); await process_frame; var partita: int = g.game
	g._fila.get_children().filter(func(b: Button) -> bool: return b.text == "Rigioca")[0].pressed.emit(); await process_frame
	ok("Rigioca subito: prima la finestra", g.sblocco.visible and g.sblocco.arma == "raganella" and g.game == partita); await tasto(KEY_ENTER)
	ok("poi la partita nuova", not g.sblocco.visible and g.game == partita + 1 and not g.battle.is_over); await tasto(KEY_ESCAPE); await create_timer(5.0).timeout; ok("e la finestra non torna", not g.sblocco.visible)
	# si usano
	Sorteggio.attivo = false; g.start(true); g._select(0); await process_frame
	ok("adesso sono aperte", not g.tasti[0].disabled and not g.reagisci.disabled)
	await tasto(KEY_F); ok("F apre la scelta", g.modi[Reazione.RISPONDI].visible); g._b().allarme = 9; g._rumore = 9; g.barra.queue_redraw(); await snap("5_reazione")
	await tasto(KEY_C); await fino(func() -> bool: return not g.busy); ok("C prepara il riparo", (g.battle.units[0] as UnitaCarte).reazione == Reazione.RIPARO and not g.modi[Reazione.RISPONDI].visible)
	# la reazione vista in partita
	var b: BattagliaTattica = g.battle
	for modo in [Reazione.RISPONDI, Reazione.RIPARO]:
		g.start(true); b = g.battle; for u: UnitaCarte in b.units: u.verso = Vector2i.ZERO
		un(b, 0).role = Unit.Role.ASSAULT; un(b, 5).role = Unit.Role.ASSAULT; b.current_team = 1; un(b, 5).start_turn()
		var c := Vector2i.ZERO; var f := Vector2i.ZERO
		for y in range(2, 16):
			for x in range(3, 20):
				if c != Vector2i.ZERO: break
				var p := Vector2i(x, y); var q := p + Vector2i(2, 0)
				if b.board.is_walkable(p) and b.board.is_walkable(q) and not b.casse.has(p) and b.board.has_line_of_sight(p, q) and not b.board.is_covered(p, q):
					un(b, 0).cell = p; un(b, 5).cell = q; b._refresh_sight()
					if modo == Reazione.RISPONDI or Reazione.casella(b, un(b, 5), un(b, 0)) != p: c = p; f = q
		un(b, 0).reazione = modo; un(b, 0).hp = 9; un(b, 0).max_hp = 9; b._refresh_sight()
		for i in [0, 5]: g.pieces[i].cell = un(b, i).cell; g.pieces[i].position = Mappa.at(un(b, i).cell); g.pieces[i].hp = un(b, i).hp; g.pieces[i].visible = true
		g.busy = true; var ev: Array[Dictionary] = g._applica({type = "shoot", unit = 5, target = 0}); await g._play(ev)
		ok("in scena: " + str(ev.map(func(e: Dictionary) -> String: return e.type)), not di(ev, "reacted").is_empty() and g.pieces[0].cell == un(b, 0).cell and g.pieces[0].hp == un(b, 0).hp and g.pieces[5].hp == maxi(un(b, 5).hp, 0))
	g.queue_free(); await process_frame
	# due giocatori: tirano tutti e due, e puo cominciare il rosso
	Sorteggio.attivo = true; g = load("res://partita/partita.tscn").instantiate(); root.add_child(g); await process_frame; S = g.sorteggio
	g.start(false); await tira(0.2 if S.bersaglio < 0.5 else -0.2); ok("in due: ora tocca al rosso", S.fase == Sorteggio.Fase.CORRE and S.tocca == 1); await tira(0.0)
	await fino(func() -> bool: return S.fase == Sorteggio.Fase.SCEGLI); await snap("6_in_due"); S._scegli(0); await process_frame
	ok("comincia il rosso, schermo coperto", g.battle.current_team == 1 and g.cover.visible and is_equal_approx(g.cover.color.a, 1.0))
	g.cover_box.get_children().filter(func(c: Node) -> bool: return c is Button)[0].pressed.emit(); await process_frame; ok("poi gioca il rosso", g.viewer == 1 and g._my_turn())
	g.queue_free(); await process_frame
	# cooperativa
	g = load("res://partita/partita_coop.tscn").instantiate(); root.add_child(g); await process_frame; S = g.sorteggio
	g.start(true); await tira(0.0); await fino(func() -> bool: return S.fase == Sorteggio.Fase.SCEGLI); S._scegli(1)
	ok("cooperativa: dopo il nemico tocca al primo giocatore", await fino(func() -> bool: return g._my_turn() or g.battle.is_over) and g.tocca == 0 and g.battle.round_number == 1)
	Carriera.metti_xp(Carriera.soglia(10) - 50); g.game += 1; g.battle.is_over = true; g.battle.winner = 0; g._finish(); ok("cooperativa: la vittoria apre le armi", await fino(func() -> bool: return g.sblocco.visible, 10) and g.sblocco.arma == "molosso" and Carriera.conti("coop").vinte == 1)
	for i in 30: await process_frame
	await click("RICEVUTO"); await click("RICEVUTO"); ok("cooperativa: si chiude col mouse", not g.sblocco.visible)
	g.queue_free(); await process_frame; DirAccess.remove_absolute(ProjectSettings.globalize_path(Carriera.file))


func _run() -> void:
	var a := OS.get_cmdline_user_args(); out = a[0] if a.size() > 0 else ""; if out != "": RenderingServer.render_loop_enabled = false
	_regole(); await _scena(); print("Errori: %d" % bad); quit(1 if bad > 0 else 0)
