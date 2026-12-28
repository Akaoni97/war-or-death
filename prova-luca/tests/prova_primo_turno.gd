extends SceneTree
## Il primo turno corto in scena (carte/inizio.gd): si legge prima di scegliere e quando tocca, e azioni e carte sono quelle giuste.
var g: Node; var bad := 0
const CORTO := "Primo turno corto: una sola azione a soldato"


func _init() -> void: _run.call_deferred()
func ok(n: String, v: bool) -> void:
	print("OK      " if v else "ERRORE  ", n)
	if not v: bad += 1
func fino(f: Callable, s := 40.0) -> bool:
	var t := Time.get_ticks_msec()
	while not f.call() and Time.get_ticks_msec() - t < s * 1000: await process_frame
	return f.call()


## Partita nuova: la radio la vince il blu, che decide se cominciare (0) o no (1).
func parte(chi: int) -> void:
	var s: Sorteggio = g.sorteggio; g.start(true); s._t = s.bersaglio; s.ferma(); await fino(func() -> bool: return s.fase == Sorteggio.Fase.SCEGLI); s._scegli(chi); await process_frame


func mani(t: int) -> Array: return g.battle.living(t).map(func(u: UnitaCarte) -> int: return u.mano.size())
func azioni(t: int) -> Array: return g.battle.living(t).map(func(u: Unit) -> int: return u.ap)


func targa() -> Label: return g.find_children("*", "PrimoRound", true, false)[0]


## Le modalita senza radio: uno a testa a noi e, finito il turno, anche a loro. Al secondo round due.
func _altre() -> void:
	Campagna.corrente = {}; Campagna.FILE = "user://prova_primo_turno_viaggio.cfg"; Impostazioni.percorso = "user://prova_primo_turno_imp.cfg"
	for scena: String in ["partita_incursione", "partita_zombie", "partita_campagna", "partita_difendi", "partita_estrazione", "partita_banca"]:
		root.get_node("Musica").pending = 1; Sorteggio.attivo = false; g = load("res://partita/%s.tscn" % scena).instantiate(); root.add_child(g); await process_frame
		if g.battle == null: g.start(true)
		for i in 4: await process_frame
		var b: BattagliaTattica = g.battle; var chi := b.current_team; ok(scena + ": una azione a testa", b.round_number == 1 and azioni(chi).max() == 1 and azioni(chi).min() == 1 and Inizio.in_corso(b))
		ok(scena + ": c'e la targhetta", targa().visible)
		g._applica({type = "end_turn"}); if b.current_team == chi: g._applica({type = "end_turn"})
		if b.current_team != chi: ok(scena + ": agli altri uguale", b.round_number == 1 and azioni(1 - chi).all(func(n: int) -> bool: return n <= 1)); g._applica({type = "end_turn"})
		ok(scena + ": al secondo round due", b.round_number == 2 and azioni(chi).max() == 2)
		g.queue_free(); await process_frame


func _run() -> void:
	RenderingServer.render_loop_enabled = false; Carriera.attiva = false; Sorteggio.attivo = true; Engine.time_scale = 4.0
	load("res://partita/partita_tattica.gd").file = "user://prova_primo_turno.cfg"
	g = load("res://partita/partita.tscn").instantiate(); g.map = MappaOspedale.new(); root.add_child(g); await process_frame
	await parte(0); ok("prima di scegliere si legge", g.sorteggio.nota == CORTO and g.sorteggio._bottoni[0].text.contains("Muovi per primo, una carta in più a testa") and not g.sorteggio._bottoni[1].text.contains("carta"))
	ok("comincio io: una azione a testa, e lo dice", g._my_turn() and azioni(0) == [1, 1, 1, 1, 1] and g._avviso.text == "Cominci tu. " + CORTO)
	ok("una carta in più a soldato, al nemico no", mani(0) == [2, 2, 2, 2, 3] and mani(1) == [1, 1, 1, 1, 2])   # il quinto e il Cecchino, col suo Perforante
	await parte(1); ok("comincia il nemico, con le sue carte", g.battle.current_team == 1 and azioni(1) == [1, 1, 1, 1, 1] and mani(1) == [2, 2, 2, 2, 3] and g._avviso.text == "Comincia il nemico, una carta in più a testa")
	ok("poi tocca a me, corto anche il mio", await fino(func() -> bool: return g._my_turn() or g.battle.is_over) and g.battle.round_number == 1 and azioni(0).max() == 1 and g._avviso.text == "Tocca a te. " + CORTO)
	g._avviso.text = ""; await g._play([{type = "turn", team = 0, round = 2, seen_by = [0, 1]}] as Array[Dictionary]); ok("dal secondo turno non lo dice più", g._avviso.text == "")
	g.queue_free(); await process_frame
	g = load("res://partita/partita.tscn").instantiate(); g.map = Mappa.new(); root.add_child(g); await process_frame
	await parte(0); ok("anche al Magazzino, senza carte in piu", g.sorteggio.nota == CORTO and azioni(0) == [1, 1, 1, 1, 1] and mani(0) == mani(1) and g._avviso.text == "Cominci tu. " + CORTO)
	await process_frame; ok("la targhetta resta scritta", targa().visible and targa().text == CORTO); g.battle.round_number = 2; await process_frame; ok("e al secondo round se ne va", not targa().visible)
	g.queue_free(); await process_frame; Engine.time_scale = 1.0; await _altre()
	print("Errori: ", bad); quit(bad)
