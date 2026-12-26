extends SceneTree
## godot --headless --path . -s res://tests/prova_estrazione_scena.gd
## L'Estrazione a schermo: dall'armadio alla partita, porte, bottino, chiave, uscita, riepilogo, e di nuovo l'armadio. Regole: prova_estrazione.gd.
var bad := 0
var g: Node
func ok(n: String, v: bool) -> void: bad += int(not v); print("OK      " if v else "ERRORE  ", n)
func _init() -> void: _run()
func fermo() -> void:
	for i in 3: await process_frame
	while g.busy and not g.battle.is_over: await process_frame
func metti(i: int, c: Vector2i) -> UnitaEstrazione:
	var u: UnitaEstrazione = g.battle.units[i]; u.cell = c; u.ap = 2; u.has_shot = false; g.pieces[i].cell = c; g.pieces[i].position = Mappa.at(c); g.battle._refresh_sight(); g._show_side(true); g._select(i); return u
func accanto(c: Vector2i) -> Vector2i:
	for d in Board.DIRS: if g.battle.board.is_walkable(c + d) and not g.battle.board.has_wall(c, c + d) and not g.battle._is_occupied(c + d): return c + d
	return c
func guarda(c: Vector2i) -> String: g.hover = c; g._refresh(); return g.info.text
func testi(n: Node) -> Array: return n.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return not b.is_queued_for_deletion() and b.text != "").map(func(b: Button) -> String: return b.text)

func _run() -> void:
	Impostazioni.percorso = "user://prova_estr_imp.cfg"; Mappa.file = "user://prova_estr_mappa.cfg"; Armadio.cartella = "user://prova_estr_armadio/"; DirAccess.make_dir_recursive_absolute(Armadio.cartella); Engine.time_scale = 4.0; await process_frame
	for f in DirAccess.get_files_at(Armadio.cartella): DirAccess.remove_absolute(Armadio.cartella + f)
	Mappa.imposta_scelta("favela")
	# l'armadio
	var a := Armadio.apri(); a.armi = {"mulo": 1, "tasso": 1}; a.roba = {Carte.Id.KIT: 2}; a.salva()
	var p := PreparazioneEstrazione.new(); root.add_child(p); await process_frame; p.apri(Armadio.apri()); await process_frame
	var cose := func() -> Array: return p.ripiani.get_children().filter(func(b: Node) -> bool: return b is Button).map(func(b: Node) -> Variant: return b.get_meta("cosa"))
	ok("l'armadio mostra armi e roba, e la storia di stavolta", cose.call().size() == 3 and p._titolo.text == p.storia.titolo and p._testo.text == p.storia.testo)
	for b in p.ripiani.get_children(): if b.get_meta("cosa") is String and b.get_meta("cosa") == "mulo": b.pressed.emit(); break
	ok("un click e il fucile e suo", p.armadio.posti[0].arma == "mulo" and "mulo" not in cose.call()); p._bottone_disegnato(0, 0).pressed.emit(); ok("un altro e torna a posto", p.armadio.posti[0].arma == "" and "mulo" in cose.call())
	p.operatori[2].pressed.emit(); p._prendi_arma("mulo"); p._prendi_roba(Carte.Id.KIT); ok("si veste chi si e scelto", p.armadio.posti[2].arma == "mulo" and Array(p.armadio.posti[2].roba) == [Carte.Id.KIT]); ok("ed e gia salvato", Armadio.apri().posti[2].arma == "mulo")
	var via := [false]; p.pronta.connect(func() -> void: via[0] = true); p._via(); ok("si parte", via[0] and not p.visible and Armadio.apri().fuori.size() == 5); p.queue_free()
	# la partita
	var musica := root.get_node("Musica"); musica.pending = 1; Libreria.ascia = Unit.Role.MEDIC; g = load("res://partita/partita_estrazione.tscn").instantiate(); root.add_child(g); await fermo()
	ok("l'ascia scelta per le altre modalita qui non entra", (g.battle.get("lame") as Dictionary).is_empty()); Libreria.ascia = -1
	var b: BattagliaEstrazione = g.battle
	ok("si gioca negli Uffici anche se nel menu c'e un'altra mappa, con la sua canzone", g.map is MappaEstrazione and musica.mappa_corrente == "uffici")
	ok("in campo tutti i pezzi, e i nemici non si vedono", g.pieces.size() == b.units.size() and g.pieces.slice(5).all(func(x: Pedina) -> bool: return not x.visible))
	ok("Como ha il fucile in mano, gli altri la pistola di servizio", b.units[2].armamento == "mulo" and g.pieces[2].arma.nome == "mulo" and g.pieces[0].arma.nome == Estrazione.SERVIZIO and b.units[2].mano.size() == 1)
	ok("ognuno col suo nome, senza note da specialista", range(5).all(func(i: int) -> bool: var d: Dictionary = g._scheda(b.units[i]); return d.nome == Estrazione.NOMI[Estrazione.ASPETTI[i]] and d.nota == ""))
	ok("niente tasti di mosse che qui non ci sono", not g.speciale.visible and not g.tasti[4].visible and not g.barra.visible and g.round_max == 0)
	ok("otto porte chiuse, si vedono", g.terreno.cose.keys().filter(func(k: Array) -> bool: return k[0] == "barricata").size() == Estrazione.PORTE.size())
	ok("uscite rosse, chiave in vista", g.vista_e._chiave.visible and g.vista_e._uscite[0].visible and not g.vista_e._uscite[1].visible and not g.esci.visible)
	for u: UnitaCarte in b.living(1): if u.gruppo != "archivio": u.hp = 0; g.pieces[u.id].hp = 0
	# una porta
	var porta: Array = Estrazione.PORTE[0]; metti(0, porta[0]); ok("si legge: " + guarda(porta[1]), "SFONDA LA PORTA: 1 azione" in g.info.text)
	await g._click(porta[1]); await fermo(); ok("porta giu, e chi aspettava si vede", not b.board.has_wall(porta[0], porta[1]) and g.terreno.cose.keys().filter(func(k: Array) -> bool: return k[0] == "barricata").size() == Estrazione.PORTE.size() - 1 and g.pieces.slice(5).any(func(x: Pedina) -> bool: return x.visible))
	for u: UnitaCarte in b.living(1): u.hp = 0; g.pieces[u.id].hp = 0; g.pieces[u.id].visible = false
	# il bottino
	var c := Vector2i(16, 3); metti(1, accanto(c)); ok("si legge: " + guarda(c), "FRUGA" in g.info.text and "pistola" in g.info.text); await g._click(c); await fermo(); ok("dal cassetto una pistola, in mano a lui", b.units[1].armamento in Estrazione.GENERI[Estrazione.Genere.PISTOLA].armi and g.pieces[1].arma.nome == b.units[1].armamento)
	ok("poi e vuoto: " + guarda(c), "vuoto" in g.info.text)
	c = Vector2i(10, 11); metti(3, accanto(c)); ok("sul divano c'e la cassetta", g.punti_vista.cose[c].visible and g.punti_vista.cose[c].get_node("cassetta").position.y > 0.2); await g._click(c); await fermo(); ok("dal pronto soccorso un kit, in tasca, e la cassetta non c'e piu", not g.punti_vista.cose[c].visible and Array(b.units[3].mano) == [Carte.Id.KIT] and "TASCHE DI DOMODOSSOLA  1/3" in g.stato_mano.text)
	c = Vector2i(0, 11); b.units[4].hp = 2; g.pieces[4].hp = 2; metti(4, accanto(c)); await g._click(c); await fermo(); ok("dal distributore vita", b.units[4].hp == 4 and g.pieces[4].hp == 4)
	# chiave e uscita
	var u0: Vector2i = Estrazione.USCITE[0].celle[0]; metti(2, u0); ok("si legge: " + guarda(u0), "chiusa" in g.info.text)
	c = b.storia.cella; metti(0, accanto(c)); ok("si legge: " + guarda(c), b.storia.cosa in g.info.text); await g._click(c); await fermo(); ok("chiave presa: uscite verdi", b.chiave and not g.vista_e._chiave.visible and g.vista_e._uscite[1].visible and g.esci.visible and g.esci.disabled)
	metti(2, u0); ok("sull'uscita ESCI si accende", not g.esci.disabled); await g._esce(); await fermo(); ok("Como e fuori: sparisce, ma non e morto", b.units[2].uscito and not g.pieces[2].visible and g._scheda(b.units[2]).nota == "FUORI" and not b.is_over)
	g._menu("PAUSA", "", true); await process_frame; var t := testi(g.cover_box); ok("in pausa si avvisa e niente cambio mappa %s" % [t], "Abbandona e torna all'armadio" in t and not t.any(func(x: String) -> bool: return x.begins_with("Mappa") or x.begins_with("Ricomincia"))); g.cover.visible = false
	for i in [0, 1, 3]: b.units[i].hp = 0; b._cade(b.units[i])
	metti(4, u0); await g._esce(); for i in 20: await process_frame
	ok("finita: fuori in due", b.is_over and b.winner == 0 and g.cover.visible); t = testi(g.cover_box); ok("si torna all'armadio, non a un'altra mappa %s" % [t], "Armadio" in t and not t.any(func(x: String) -> bool: return x.begins_with("Cambia") or x == "Rigioca"))
	a = Armadio.apri(); ok("Como tiene fucile e kit, la pistola di Bologna e persa", a.fuori.is_empty() and a.posti[2].arma == "mulo" and Array(a.posti[2].roba) == [Carte.Id.KIT] and a.posti[1] == Armadio.VUOTO and a.armi == {"tasso": 1} and a.conti == {spedizioni = 1, usciti = 2, caduti = 3})
	g._torna_armadio(); await process_frame; ok("l'armadio si riapre da li", g.preparazione.visible and g.preparazione.armadio.posti[2].arma == "mulo"); g.preparazione._via(); await fermo()
	ok("e si riparte, porte di nuovo chiuse", not g.cover.visible and g.battle != b and g.battle.units[2].armamento == "mulo" and g.battle._tav().barricate.size() == Estrazione.PORTE.size() and g.vista_e._chiave.visible)
	# turni veri, col computer
	for k in 3: await g.end_turn(); await fermo()
	ok("tre turni di fila senza intoppi", g.battle.round_number == 4 and g._my_turn())
	g._abbandona(); ok("chi lascia a meta perde quello che era fuori", Armadio.apri().fuori.is_empty() and Armadio.apri().posti[2] == Armadio.VUOTO)
	print("ESTRAZIONE A SCHERMO: %s" % ("TUTTO OK" if bad == 0 else "%d ERRORI" % bad)); g.queue_free(); await process_frame; quit(mini(bad, 1))
