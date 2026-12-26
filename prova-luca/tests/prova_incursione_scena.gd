extends SceneTree
## godot --headless --path . -s res://tests/prova_incursione_scena.gd
## L'Incursione in partita: la porta nei tre modi, le manche fino a chi ne vince due, tabellone, riquadri, squadra da quattro che si ricorda a parte.
const QUA := Vector2i(8, 4)
const LA := Vector2i(9, 4)
var bad := 0
var g: Node
func ok(n: String, v: bool) -> void: bad += int(not v); print("OK      " if v else "ERRORE  ", n)
func fermo() -> void: while g.busy and not g.cartello.visible: await process_frame
func un(i: int) -> UnitaCarte: return g.battle.units[i] as UnitaCarte
func metti(i: int, c: Vector2i) -> void: un(i).cell = c; g.pieces[i].cell = c; g.pieces[i].position = Mappa.at(c)
func turno() -> void: un(0).ap = 2; g.battle._refresh_sight(); g._show_side(true); g._select(0); g._refresh()
func tasto(k: Key) -> void: var e := InputEventKey.new(); e.keycode = k; e.pressed = true; g._unhandled_input(e); await process_frame; await fermo()
func pari() -> bool: return g.battle.units.all(func(u: UnitaCarte) -> bool: return not u.is_alive() or (g.pieces[u.id].hp == u.hp and g.scudi[u.id] == u.scudo and g.pieces[u.id].cell == u.cell))
func dritta() -> bool: return g.porta._cardine.rotation.is_zero_approx() and g.porta._pezzi[0].transform == g.porta._posti[0]
## Il computer resta fuori: comincia sempre chi gioca.
func manche(lato: int) -> void:
	for k in range((1 - lato) * 5, (1 - lato) * 5 + 4): un(k).hp = 0
	var ev: Array[Dictionary] = [g.battle._finish(lato)]; await g._play(ev); if g.battle.is_over: await g._finish()
func avanti() -> void: g.comincia_lui = 1; g.cartello.tasto.pressed.emit(); await process_frame; await fermo()
func _init() -> void: _run()


func _run() -> void:
	Impostazioni.percorso = "user://prova_inc_imp.cfg"; Mappa.file = "user://prova_inc_mappa.cfg"; Libreria.file = "user://prova_inc_lib.cfg"; Carriera.file = "user://prova_inc_car.cfg"; Sorteggio.attivo = false; Engine.time_scale = 4.0; await process_frame; seed(5)
	var cinque := Libreria.blu.duplicate(); var mia := [Unit.Role.SNIPER, Unit.Role.MEDIC, Unit.Role.HEAVY, Unit.Role.SCOUT]; Libreria.scegli(mia); Libreria.sorteggio = false
	ok("la squadra da quattro si ricorda a parte", Libreria.quattro == mia and Libreria.blu == cinque and Libreria.ricorda(4) == mia and Libreria.ricorda() != mia)
	g = load("res://partita/partita_incursione.tscn").instantiate(); root.add_child(g); await process_frame; g.start(true); await fermo()
	ok("si gioca con quelli: " + g.map.nome, g.battle is BattagliaIncursione and range(4).all(func(i: int) -> bool: return un(i).role == mia[i]) and g.battle.living(0).size() == 4)
	ok("si vedono quattro riquadri, e chi sta in panchina non c'e", g.cards.filter(func(c: Control) -> bool: return c.visible).size() == 4 and not g.pieces[4].visible and not g.pieces[9].visible and g._dati_turno().coda.size() == 4)
	ok("tabellone in cima e allarme via", g.punteggio.visible and not g.barra.visible and g.vinte == [0, 0] and g.round_max == Incursione.ROUND); ok("porta chiusa e disegnata", dritta() and g._in().porta_chiusa())
	var stanza: int = un(0).cell.x; await _porta()
	# le manche
	await g._manche(); await fermo(); ok("manche nuova: porta di nuovo chiusa", dritta() and g._in().porta_chiusa() and g.vinte == [0, 0])
	un(0).hp = 2; await manche(0); ok("prima manche: 1 a 0 e cartello: " + g.cartello.titolo + ", " + g.cartello.perche, g.vinte == [1, 0] and g.cartello.visible and "BLU" in g.cartello.titolo and not g.cover.visible)
	await g._finish(); ok("non si conta due volte", g.vinte == [1, 0])
	await avanti(); ok("si cambia stanza", not g.cartello.visible and (un(0).cell.x < 9) != (stanza < 9) and un(0).cell.x == 17 - stanza and g._quale() == 2); ok("vite e carte tornano intere", un(0).hp == g.pieces[0].hp and un(0).hp > 2 and un(0).mano == Incursione.MANO and pari())
	ok("nella seconda comincia l'altro", g.comincia_lui == 0); ok("il computer attacca dall'altra parte", g.cpu != null and g.map.pattuglia[1][0].x > 9)
	for k in 10: un(k).hp = 3 if k % 5 < 4 else 0
	var ev: Array[Dictionary] = [g.battle._finish(-1)]; await g._play(ev); if g._finita != g.game: await g._finish()
	ok("manche nulla: nessun punto, e si dice", g.vinte == [1, 0] and g.nulle == 1 and g.cartello.visible and "NULLA" in g.cartello.titolo); await avanti()
	await manche(1); ok("1 a 1", g.vinte == [1, 1] and g.cartello.visible and "ROSSO" in g.cartello.titolo); await avanti()
	await manche(1); while not g.cover.visible: await process_frame
	ok("due manche vinte: la partita finisce col riepilogo", g.vinte == [1, 2] and not g.cartello.visible)
	var testi: Array = g.cover.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text); ok("con il risultato in manche", testi.any(func(t: String) -> bool: return "blu 1, rosso 2" in t))
	var tasti: Array = g.cover.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return not b.is_queued_for_deletion()).map(func(b: Button) -> String: return b.text); ok("niente cambio mappa: %s" % str(tasti), not tasti.any(func(t: String) -> bool: return "appa" in t))
	g.start(true); await fermo(); ok("partita nuova: da zero a zero, nella prima stanza", g.vinte == [0, 0] and un(0).cell.x == stanza and not g.cover.visible)
	# una partita del computer contro se stesso, dentro la scena
	seed(9); var lui := CpuIncursione.new(0, Array(g.map.pattuglia[0], TYPE_VECTOR2I, "", null), "spetsnaz"); Engine.time_scale = 20.0; var k := 0; var fine := Time.get_ticks_msec() + 25000; g.busy = false; g._show_side(true); g._refresh()
	while not g.battle.is_over and k < 60 and Time.get_ticks_msec() < fine:
		while g.busy and not g.cartello.visible: await process_frame
		if g.battle.is_over or g.battle.current_team != 0: await process_frame; continue
		k += 1; var a := lui.choose(g.battle); if a.type == "end_turn": await g.end_turn()
		else: await g._act(a)
		if not g.battle.is_over and not pari(): ok("vite e caselle pari dopo %d mosse" % k, false); break
	ok("giocata per %d mosse fino al round %d, vite e caselle sempre pari" % [k, g.battle.round_number], k > 15)
	for f in [Impostazioni.percorso, Mappa.file, Libreria.file, Carriera.file]: DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	g.queue_free(); await process_frame; print("PROVA INCURSIONE SCENA: ", "OK" if bad == 0 else "ERRORI %d" % bad); quit(bad)


func _porta() -> void:
	for i in range(5, 9): un(i).verso = Vector2i(1, 0)
	turno(); ok("lontano dalla porta niente tasti", not g.piano_btn.visible and not g.calcio_btn.visible)
	metti(0, QUA); turno(); g.hover = LA; g._refresh(); ok("davanti: PIANO e CALCIO, e si legge: " + g.info.text, g.piano_btn.visible and g.calcio_btn.visible and "PIANO (Z)" in g.info.text)
	ok("ogni tasto si spiega", "silenzio" in g._dice_porta("piano") and "dietro" in g._dice_porta("calcio"))
	await tasto(KEY_Z); ok("Z apre piano", not g._in().porta_chiusa() and un(0).ap == 1 and not g.piano_btn.visible and not dritta() and g._in().porta_nota[1])
	# a calci
	await g._manche(); await fermo(); metti(0, QUA); metti(5, LA); turno(); await tasto(KEY_X); ok("X la butta giu, chi sta dietro e stordito", not g._in().porta_chiusa() and un(5).soppresso and un(0).ap == 1 and not dritta() and pari())
	# con la granata
	await g._manche(); await fermo(); metti(0, Vector2i(5, 4)); metti(5, LA); turno(); await g._scegli_carta(0); g.hover = Vector2i(7, 4); g._refresh(); ok("mirando accanto alla porta avvisa: " + g.info.text, "LA PORTA SALTA" in g.info.text)
	var v := un(5).hp + un(5).scudo; await g._click(Vector2i(7, 4)); await fermo(); ok("salta, e ferisce chi c'e dietro", not g._in().porta_chiusa() and v - un(5).hp - un(5).scudo == Incursione.SCOPPIO and pari() and not dritta())
	# aperta di nascosto dal nemico: la porta resta disegnata chiusa finche non la si vede
	await g._manche(); await fermo(); for i in 4: un(i).verso = Vector2i(-1, 0)
	metti(5, LA); g.battle.current_team = 1; un(5).ap = 2; g.battle._refresh_sight(); await g._act({type = "porta", unit = 5, to = QUA, modo = "piano"}); ok("aperta alle nostre spalle: non si vede e non si dice", not g._in().porta_chiusa() and dritta() and g._in().porta_nota[0])
	g.battle.current_team = 0; for i in 4: un(i).verso = Vector2i(1, 0)
	var ev: Array[Dictionary] = g.battle._refresh_sight(); await g._play(ev); ok("appena la guardiamo, si scopre", not dritta() and not g._in().porta_nota[0])
