extends SceneTree
## Il bottino con un senso nella scena vera: la cassa militare che si apre, l'equipaggiamento a sinistra, il cambio col clic e con N, lo scaffale dei farmaci. Pezzi e regole devono coincidere.
var g: Node; var b: BattagliaBottino; var bad := 0; var scritte: Array[String] = []
func _init() -> void: _run()
func ok(n: String, v: bool) -> void:
	print("OK      " if v else "ERRORE  ", n)
	if not v: bad += 1
func uguali() -> bool: return b.living(0).all(func(u: Unit) -> bool: var p: Pedina = g.pieces[u.id]; return p.cell == u.cell and p.hp == u.hp and p.arma.nome == (u as UnitaCarte).arma_nome())
func fermo() -> void: while g.busy: await process_frame
func metti(id: int, c: Vector2i) -> void: b.units[id].cell = c; g.pieces[id].cell = c; g.pieces[id].position = Mappa.at(c); b._refresh_sight(); g._allinea()
func accanto(c: Vector2i) -> Vector2i:
	for d in Board.DIRS: if b.board.is_walkable(c + d) and not b.board.has_wall(c, c + d) and not b._is_occupied(c + d): return c + d
	return c


func _run() -> void:
	await process_frame; seed(3); Mappa.file = "user://prova_mappa_bottino.cfg"; Impostazioni.percorso = "user://prova_impostazioni_bottino.cfg"
	g = load("res://partita/partita_zombie.tscn").instantiate(); g.file = "user://prova_bottino_scena.cfg"; DirAccess.remove_absolute(ProjectSettings.globalize_path(g.file)); root.add_child(g)
	for i in 3: await process_frame
	g.child_entered_tree.connect(func(n: Node) -> void: if n is Label3D: scritte.append(n.text))
	g.start(true); ok("le regole nuove si leggono", g._regole().voci.any(func(r: Array) -> bool: return "casse militari" in r[3]) and g._regole().voci.any(func(r: Array) -> bool: return "Il simbolo dice" in r[3])); g._letto(); b = g.battle as BattagliaBottino; Engine.time_scale = 12.0
	var casse: Array = b.posti.keys().filter(func(c: Vector2i) -> bool: return b.posti[c] == Bottino.MILITARE)
	ok("ogni cassa militare delle regole sta sulla mappa, chiusa e al suo posto", casse.size() == Bottino.CASSE and casse.all(func(c: Vector2i) -> bool: return g.rifornite.get(c) is CassaMilitare and not g.rifornite[c].aperta and (g.rifornite[c].position - Mappa.at(c)).length() < 0.3))
	ok("e bassa: si vede oltre", casse.all(func(c: Vector2i) -> bool: return g.rifornite[c].mesh.get_aabb().size.y < 0.6 and g.rifornite[c].mesh.get_aabb().size.x > g.rifornite[c].mesh.get_aabb().size.z * 1.4))
	# l'equipaggiamento
	g._select(0); var r: ArmiZombie = g.rastrelliera; g.zaino.chiudi(); g._refresh(); for i in 3: await process_frame
	var a := Rect2(r.position, r.size); var z := Rect2(g.zaino.position, g.zaino.size); ok("le armi stanno sopra i comandi, e le ferite aperte non le coprono", r.visible and not a.intersects(z) and g.zaino.visible and a.end.y <= g.tasti[0].position.y and not z.intersects(Rect2(g.cards[0].position, g.cards[0].size)))
	await g._cambia_con(0); ok("un posto vuoto dice dove cercare", "casse militari" in g.info.text and b.units[0].ap == 2)
	# si apre
	var c: Vector2i = casse[0]; var u := b.units[0] as UnitaCarte; metti(0, accanto(c)); g._select(0); g.hover = c; g._refresh(); ok("sopra la cassa si legge cosa c'e", "CASSA MILITARE" in g.info.text.to_upper() and "arma" in g.info.text)
	scritte.clear(); await g._agisci({type = "search", unit = 0, to = c}); await fermo(); var q: CassaMilitare = g.rifornite[c]
	ok("cercata: coperchio su, arma nell'equipaggiamento, in mano la pistola di prima", q.aperta and b.armi[0].size() == 1 and u.arma_nome() == Ondate.PISTOLA and uguali() and u.ap == 1); ok("e l'arma sparisce dalla cassa quando la prende", not is_instance_valid(q.arma))
	# si cambia: col clic, con N, e senza azioni no
	var sua := Arsenale.nome_roster(b.armi[0][0].quale); await g._cambia_con(0); await fermo(); ok("clic sull'arma: un'azione, e il pezzo la impugna", u.ap == 1 - Bottino.CAMBIO and u.arma_nome() == sua and uguali())
	g._select(0); await g._cambia_con(-1); await fermo(); ok("senza azioni resta com'e, e lo dice", u.arma_nome() == sua and "non ne ha" in g.info.text)
	u.ap = 2; g._select(0); await g._cambia_arma(); await fermo(); ok("N torna alla pistola", u.arma_nome() == Ondate.PISTOLA and u.ap == 1 and uguali())
	# il ferro sta nel suo posto e non si impugna: si usa con K
	b.lame[0] = {quale = Arsenale.Arma.ASCIA, dura = 4}; g._select(0); g._spiega_arma(2); ok("il ferro si legge nel suo posto", "ASCIA" in g.info.text.to_upper())
	# farmaci
	var f: Vector2i = b.posti.keys().filter(func(x: Vector2i) -> bool: return b.posti[x] == Bottino.FARMACIA)[0]; metti(0, f); u.ap = 2; u.mano.clear(); var prima: int = b.bende[0] + b.disinfettanti[0] + b.stecche[0]; g._select(0); g.hover = f; g._refresh()
	ok("allo scaffale dei farmaci si legge bende e kit", "bende" in g.info.text); await g._agisci({type = "search", unit = 0, to = f}); await fermo(); ok("e si trova roba medica", b.bende[0] + b.disinfettanti[0] + b.stecche[0] > prima or (not u.mano.is_empty() and u.mano[0] in [Carte.Id.KIT, Carte.Id.PASTIGLIE, Carte.Id.CHIRURGICO]))
	# una partita nuova richiude tutto
	seed(8); g.start(true); b = g.battle; for i in 3: await process_frame
	ok("partita nuova: casse nuove, chiuse, e quelle di prima non ci sono piu", g.rifornite.size() == Bottino.CASSE and g.rifornite.values().all(func(x: Node) -> bool: return not x.aperta) and not is_instance_valid(q)); ok("equipaggiamento vuoto", b.armi[0].is_empty() and b.posto_in_mano(b.units[0]) == -1)
	# un'orda intera giocata dal superstite finto
	var bot := CpuSuperstite.new(); var t0 := Time.get_ticks_msec(); var diversi := 0; Engine.time_scale = 30.0
	while not b.is_over and b.ondata < 3 and Time.get_ticks_msec() - t0 < 45000:
		if g.busy: await process_frame; continue
		var m := bot.choose(b)
		if m.type == "end_turn": await g.end_turn()
		else: g.selected = m.unit; await g._act(m)
		if not uguali(): diversi += 1; print("diversi dopo ", m)
	ok("due orde giocate (ora la %d): pezzi e regole coincidono sempre" % b.ondata, (b.ondata >= 3 or b.is_over) and diversi == 0)
	print("ERRORI: ", bad); quit(1 if bad else 0)
