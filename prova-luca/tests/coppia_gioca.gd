extends SceneTree
## Aiuto per prova_coppia_*.gd: una modalita giocata in due (prova_tre_*.gd e prova_squadre.gd: in tre e in quattro) sullo stesso computer, passando dai comandi veri della scena. Non e una prova: non comincia per prova_.
var bad := 0; var g: Node; var turni := {0: 0, 1: 0, 2: 0, 3: 0, 9: 0}; var storti: Array[String] = []; var mosse := 0
func ok(n: String, v: bool) -> void:
	print("OK      " if v else "ERRORE  ", n)
	if not v: bad += 1


func prepara(scena: String, d: Array, seme: int) -> void:
	Impostazioni.percorso = "user://prova_impostazioni.cfg"; Carriera.file = "user://prova_carriera_coppia.cfg"; await process_frame; seed(seme); Engine.time_scale = 60.0
	var m := root.get_node("Musica"); m.nomi = ["Luca", "Nicholas"] as Array[String]; m.in_due = true; m.divisi = d
	g = load(scena).instantiate()


func attesa(quando: Callable, giri := 40000) -> bool:
	var t := 0
	while not quando.call() and t < giri: t += 1; await process_frame
	return t < giri


## Tocca a uno dei due, il mondo e fermo e nessuno sta gia muovendo.
func pronto() -> bool: return g.battle.is_over or not g.busy and g._my_turn()


## Un turno di un giocatore: sceglie un suo soldato libero, lo usa come farebbe il computer, poi passa.
func un_turno() -> void:
	var chi: int = g.tocca; var suoi: Array[Unit] = g.liberi(chi).filter(g._da_fare); var altri: Array = g.battle.living(g._lato()).filter(func(u: Unit) -> bool: return g._di(u.id) != chi)
	if suoi.is_empty() and g._finito(): await g.end_turn(); return
	if suoi.is_empty(): storti.append("tocca a %d ma non ha nessuno" % chi); g.end_turn(); return
	if not altri.is_empty(): g._select(altri[0].id); if g.selected == altri[0].id: storti.append("%d ha preso il soldato di un altro" % chi)
	turni[chi] += 1; var u := suoi[randi() % suoi.size()]; g._select(u.id)
	if g.selected != u.id: storti.append("non si sceglie %d" % u.id)
	var giro: int = g._giri; var n := 0
	while giro == g._giri and not g.battle.is_over and n < 8:
		var a: Dictionary = g._mossa_bot(u); n += 1; mosse += 1
		if a.is_empty(): break
		await g._act(a)
	if giro == g._giri and not g.battle.is_over: g._posa(u.id); if g._finito(): await g.end_turn()


## In tre, in una squadra sola contro il computer: sei operatori, due a testa, niente computer dalla parte nostra.
func in_tre(scena: String, seme: int, secondi: float, gioca := un_turno) -> void:
	storti.clear(); turni = {0: 0, 1: 0, 2: 0}; mosse = 0; print("--- ", scena); Giocatori.imposta(3); Presa.spenta = true
	await prepara("res://partita/%s.tscn" % scena, [2, 0, 1, 1, 0, 2], seme)
	var m := root.get_node("Musica"); m.nomi = ["Luca", "Nicholas", "Anna"] as Array[String]; m.a_squadre = false; m.pending = 1
	root.add_child(g); await process_frame; if g.battle == null: g.start(true)
	if g.has_method("_letto"): g._letto()
	if g.has_method("_pronti") and g.battle is BattagliaDifendi: await g._pronti()
	await attesa(pronto)
	ok("sei operatori in campo, uno diverso dall'altro", Battle.IN_SQUADRA == 6 and g.battle.living(0).size() == 6 and g.battle.living(0).map(func(u: Unit) -> Vector2i: return u.cell).reduce(func(a: Array, c: Vector2i) -> Array: return a if c in a else a + [c], []).size() == 6)
	var nessuno: Dictionary[Vector2i, bool] = {}
	ok("nessuno dei sei parte incastrato", g.battle.living(0).all(func(u: Unit) -> bool: return g.battle.board.reachable(u.cell, 4, nessuno).size() > 5))
	ok("in tre, coi nomi, comincia il primo e nessuno e del computer", g.in_due and g.nomi == ["Luca", "Nicholas", "Anna"] and g.tocca == 0 and not 9 in g.divisi and g.divisi == [2, 0, 1, 1, 0, 2])
	ok("sei carte in basso", g.cards.size() == 6 or g.vestito != null)
	if g.cards.size() > 5 and g.cards[5].visible: await process_frame; ok("la sesta scheda non finisce sotto i comandi: %d" % g.cards[5].get_rect().end.x, g.cards[5].get_rect().end.x < 694)
	var fine := Time.get_ticks_msec() + secondi * 1000; var round_ := 0; var ultimo := -1; var giri := 0
	while not g.battle.is_over and Time.get_ticks_msec() < fine:
		if not await attesa(pronto): storti.append("fermo al round %d, tocca %d" % [g.battle.round_number, g.tocca]); break
		if g.battle.is_over: break
		if not g._a_ruota(): await g._pronti(); ultimo = -1; continue   # Difendi o Muori, di giorno
		if g.battle.round_number != round_: round_ = g.battle.round_number; giri += 1
		elif ultimo >= 0 and g.tocca != ultimo and not g.liberi(ultimo).is_empty(): storti.append("%d interrotto al round %d" % [ultimo, round_])
		ultimo = g.tocca; await gioca.call()
	print("round %d, turni %s, mosse %d, vince %d, storti %s" % [g.battle.round_number, turni, mosse, g.battle.winner, storti.slice(0, 5)])
	ok("ognuno finisce i suoi prima degli altri e nessuno tocca quelli altrui", storti.is_empty() and turni[0] > 1 and turni[1] > 1 and turni[2] > 1)
	if g.battle.is_over: await attesa(func() -> bool: return g.cover.visible, 3000); ok("alla fine c'e la sfida a tre", g._sfidanti().size() in [0, 3])


func via() -> void: g.queue_free(); await process_frame; await process_frame; Giocatori.imposta()
