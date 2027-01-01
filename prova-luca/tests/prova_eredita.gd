extends SceneTree
## Il quinto operatore passa al primo giocatore che perde un uomo (partita/eredita.gd). Prima la regola, poi una notte zombie in due.
var bad := 0; var g: Node
func ok(n: String, v: bool) -> void:
	print("OK      " if v else "ERRORE  ", n)
	if not v: bad += 1
func _init() -> void: _run()
func cade(id: int, terra := 0) -> void: var u := g.battle.get_unit(id) as UnitaCarte; u.hp = 0; u.a_terra = terra
func calmo() -> void:
	var t := 0
	while (g.busy or g.battle.current_team != 0) and not g.battle.is_over and t < 20000: t += 1; await process_frame
func nuova() -> void:
	g.start(true); await calmo()
func _run() -> void:
	Impostazioni.percorso = "user://prova_eredita.cfg"; await process_frame; seed(11)
	var m := root.get_node("Musica"); m.nomi = ["Luca", "Nicholas"] as Array[String]; m.in_due = true; m.divisi = [0, 1, 0, 1, 9]; m.pending = 1; Engine.time_scale = 30.0
	g = load("res://partita/partita_zombie.tscn").instantiate(); root.add_child(g); await process_frame; await calmo()
	var b: Battle = g.battle; var d := [0, 1, 0, 1, 9]; var P := func() -> Dictionary: return Eredita.passa(b, d, 9)
	ok("nessuno caduto: resta al computer", P.call().is_empty())
	cade(1, 2); ok("a terra ma ancora da rianimare: non e perso", P.call().is_empty())
	cade(1); ok("perso davvero: passa a chi lo comandava", P.call() == {a = 1, chi = 4, posto = 4})
	b.salvi.append(1); ok("in salvo non e perso", P.call().is_empty()); b.salvi.clear()
	cade(0); ok("uno a testa insieme: al primo", P.call().a == 0); cade(3); ok("insieme: a chi e rimasto con meno uomini", P.call().a == 1)
	cade(4); ok("se il quinto e gia caduto non passa niente", P.call().is_empty())
	# in partita
	await nuova(); cade(3); g._applica({type = "end_turn"}); ok("in partita: il quinto e di Nicholas", g.divisi == [0, 1, 0, 1, 1] and g._di(4) == 1)
	ok("la scelta del menu non cambia", m.divisi == [0, 1, 0, 1, 9])
	var t := 0; while g.battle.current_team == 0 and t < 5: t += 1; g._applica({type = "end_turn"})
	await nuova(); ok("partita nuova: il quinto torna al computer", g.divisi == [0, 1, 0, 1, 9])
	for u in g.battle.living(0): u.hp = u.max_hp
	cade(1); g._eredita(); g._tocca_a(); ok("lo dice: " + g._annuncio.text.replace("\n", " / "), "PASSA A NICHOLAS" in g._annuncio.text and "TOCCA A LUCA" in g._annuncio.text)
	Lingua.codice = "en"; var en: String = Lingua.t(g._annuncio.text); Lingua.codice = "it"; ok("in inglese: " + en.replace("\n", " / "), "GOES TO NICHOLAS" in en and not "TOCCA" in en)
	cade(0); g._eredita(); ok("una volta sola: chi perde dopo non prende niente", g.divisi == [0, 1, 0, 1, 1])
	g._select(2); g.end_turn(); ok("finito Luca tocca a Nicholas", g.tocca == 1)
	g._select(4); ok("e comanda lui il quinto", g.selected == 4)
	g._select(3); g._tregua = 0; g.premo_fine(); ok("dopo il suo gli resta il quinto, e il computer non lo muove", g.tocca == 1 and g.selected == 4 and g._my_turn())
	# mentre il computer lo sta muovendo si aspetta
	await nuova(); g.in_campo = 4; cade(0); g._eredita(); ok("a meta del turno del computer non passa", g._di(4) == 9); g.in_campo = -1; g._eredita(); ok("finito il turno si", g._di(4) == 0)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Impostazioni.percorso)); print("ERRORI %d" % bad); quit(bad)
