extends SceneTree
## La SOPRAVVIVENZA A ORDE nella scena vera: conto, pausa, cassa, tasca, gadget, torretta, uscita. Alla fine di ogni azione pezzi e regole devono coincidere.
var g: Node; var b: BattagliaOndate; var bad := 0; var scritte: Array[String] = []
const T := Zombie.Tipo
const Q := Ondate.Gadget
func _init() -> void: _run()
func ok(n: String, v: bool) -> void:
	print("OK      " if v else "ERRORE  ", n)
	if not v: bad += 1
func uguali() -> bool:
	return g.pieces.size() == b.units.size() and g.pieces.all(func(p: Pedina) -> bool:
		var u := b.get_unit(p.unit_id); return maxi(p.hp, 0) == u.hp and (not u.is_alive() or p.cell == u.cell) and g.scudi[p.unit_id] == (u as UnitaCarte).scudo)
func di(ev: Array, t: String) -> Array: return ev.filter(func(e: Dictionary) -> bool: return e.type == t)
func fai(a: Dictionary) -> Array[Dictionary]:
	scritte.clear(); var ev: Array[Dictionary] = g._applica(a); g.busy = true; g._gesto(a); await g._play(ev); g.busy = false; g._refresh(); return ev
func morto(t: T, c: Vector2i) -> UnitaZombie: var z := b._nuovo(t, c); z.verso = Vector2i(-1, 0); g._nuovi(); b._refresh_sight(); g._allinea(); return z
func mostra(ev: Array[Dictionary]) -> void: scritte.clear(); g._nuovi(); g.busy = true; await g._play(ev); g.busy = false; g._refresh()


func campo() -> void:
	seed(4); g.start(true); g._letto(); b = g.battle; var posti := [Vector2i(5, 5), Vector2i(4, 5), Vector2i(4, 7), Vector2i(5, 8), Vector2i(5, 7)]
	for i in 5: b.units[i].cell = posti[i]; b.units[i].verso = Vector2i(1, 0); g.pieces[i].cell = posti[i]; g.pieces[i].position = Mappa.at(posti[i])
	b._refresh_sight(); g._allinea(); g._select(0)


func _run() -> void:
	await process_frame; Mappa.file = "user://prova_mappa_orde.cfg"; Impostazioni.percorso = "user://prova_impostazioni_orde.cfg"
	g = load("res://partita/partita_zombie.tscn").instantiate(); g.file = "user://prova_ondate_scena.cfg"; DirAccess.remove_absolute(ProjectSettings.globalize_path(g.file)); root.add_child(g)
	for i in 3: await process_frame
	g.child_entered_tree.connect(func(n: Node) -> void: if n is Label3D: scritte.append(n.text))
	seed(4); g.start(true); ok("la partita usa le regole delle orde", g.battle is BattagliaOndate and g.cpu is CpuOndate); ok("la prima volta si leggono le regole", g.regole.visible); g._letto(); g.start(true); ok("la seconda no", not g.regole.visible)
	campo(); Engine.time_scale = 12.0; ok("si comincia in pausa, e la barra lo dice", g._testo_turno()[1] == "l'orda entra a fine turno" and g.orde.fase == b.Fase.PAUSA and not g.pronti_btn.visible)
	ok("la pistola: sopra la scheda e nella nota", b.carica(b.units[0]) == g.SENZA_FINE); g.hover = Vector2i(-1, -1); g._refresh(); ok("la gittata scritta e quella della pistola", g.vestito.plancia._posto(0)[2] and b.gittata(b.units[0]) == Armeria.ARMI[Ondate.PISTOLA].gittata and not "gittata" in g.info.text)
	for i in 10: await process_frame
	# entra la prima orda: turno vero, col computer
	await g.end_turn(); ok("fine turno: entra l'orda, contata", b.ondata == 1 and g.orde.restano == b.rimasti() and g.orde._titolo == "ORDA 1" and uguali() and g._testo_turno()[1].begins_with("ne rest"))
	# l'ultimo cade
	for z in b.living(1): z.hp = 0; g.pieces[z.id].hp = 0; g.pieces[z.id].visible = false
	b.in_arrivo.clear(); b.units[1].hp = 2; g.pieces[1].hp = 2; var ev: Array[Dictionary] = []; b._refresh_sight(); b._respinta(ev); await mostra(ev)
	ok("orda respinta: la vita torna anche sui pezzi", b.units[1].hp == 2 + Ondate.RESPIRO and uguali() and g.orde._titolo == "ORDA RESPINTA" and g.orde.pulite == 1)
	var c: Vector2i = di(ev, "crate")[0].cell; ok("la cassa e caduta dove dicono le regole", g.rifornite.has(c) and absf(g.rifornite[c].position.y) < 0.1 and g._modello(c) == g.rifornite[c]); ok("col bengala, che si vede anche al buio", g.oggetti._fari.has(c)); ok("si puo chiudere la pausa", g.pronti_btn.visible)
	# aprirla
	var u := b.units[0] as UnitaCarte; for d in Board.DIRS: if b.board.is_walkable(c + d) and not b.board.has_wall(c, c + d) and not b._is_occupied(c + d): u.cell = c + d; break
	g.pieces[0].cell = u.cell; g.pieces[0].position = Mappa.at(u.cell); u.ap = 2; b._refresh_sight(); g._select(0); g.hover = c; g._refresh(); ok("sopra la cassa si legge cos'e", g.info.text.begins_with("APRI I RIFORNIMENTI") and g.info.text.contains("×5"))
	scritte.clear(); var da := Time.get_ticks_msec()
	ev = await fai({type = "search", unit = 0, to = c}); ok("aperta: colpi e il resto", di(ev, "found_item").size() >= 2 and uguali() and not b.casse[c] and not g.oggetti._fari.has(c))
	ok("la parte di ognuno si legge", scritte.count("+%d COLPI" % Ondate.CASSA_COLPI) >= 5 and scritte.count("+1 BENDA") >= 5); print("aperta in %.1f secondi" % ((Time.get_ticks_msec() - da) * Engine.time_scale / 1000.0))
	g._pronti(); for i in 4: await process_frame
	while g.busy and not b.is_over: await process_frame
	ok("PRONTI: l'orda dopo entra subito", b.ondata == 2 and uguali())
	# giubbotto
	campo(); u = b.units[0]; b.pulite = 0; ev = []; b._corazza(u, u.cell, ev); await mostra(ev); ok("giubbotto: scritto, contato e sul pezzo", "GIUBBOTTO LEGGERO" in scritte and uguali() and g.scudi[0] == 2 and g.tasca.visible)
	ev = []; b._para(u, Ferite.Parte.BUSTO, ev); await mostra(ev); ok("quando regge si legge", "IL GIUBBOTTO REGGE" in scritte)
	# armi del roster: il pezzo ha in mano quella delle regole, sempre
	var in_mano := func() -> bool: return b.living(0).all(func(x: Unit) -> bool: return g.pieces[x.id].arma.nome == x.arma_nome())
	ok("tutti con la pistola in mano", in_mano.call() and g.pieces[2].arma.nome == Ondate.PISTOLA); b.pulite = 4; b.lame[0] = {quale = 0, dura = 0}; ev = []; b._arma(u, u.cell, ev); await mostra(ev)
	ok("arma trovata: nella scheda e nell'equipaggiamento, in mano resta la pistola", in_mano.call() and g.orde._arma == Arsenale.nome_roster(ev[0].quale) and u.arma_nome() == b.pistole[0]); (b as BattagliaBottino).armi[0] = [{quale = Arsenale.dal_roster("furetto"), colpi = 1}]; b.fianco[0] = (b as BattagliaBottino).armi[0][0]; b.seconda[0] = true; b._impugna(u); u.ap = 2; await fai({type = "swap", unit = 0}); ok("N torna alla pistola", in_mano.call() and u.arma_nome() == b.pistole[0])
	await fai({type = "swap", unit = 0}); ok("e di nuovo all'altra, un'azione per volta", in_mano.call() and u.arma_nome() == "furetto" and u.ap == 2 - 2 * Bottino.CAMBIO); var bers := morto(T.BESTIONE, Vector2i(8, 5)); bers.hp = 9; g.pieces[bers.id].hp = 9; u.has_shot = false; u.ap = 2; g._select(0); ev = await fai({type = "shoot", unit = 0, target = bers.id})
	ok("ultimo colpo: scarica, e torna la pistola", di(ev, "spenta").size() == 1 and "FURETTO SCARICA" in scritte and in_mano.call() and u.arma_nome() == b.pistole[0] and uguali()); bers.hp = 0; g.pieces[bers.id].hp = 0; b._refresh_sight(); g._allinea()
	# tasca e gadget
	b.gadget[0] = [Q.TORRETTA, Q.SVEGLIA]; u.ap = 2; g._select(0); g._premi_gadget(0); ok("H aspetta una casella, e la mappa le mostra", g.posa == 0 and g.info.text.begins_with("TORRETTA")); g._premi_gadget(0); ok("premuto di nuovo annulla", g.posa == -1)
	g._premi_gadget(0); var dove: Vector2i = g._dove()[0]; await g._click(dove); ok("il clic la mette", b.torrette.has(dove) and g.oggetti._torrette.has(dove) and b.gadget[0] == [Q.SVEGLIA] and g.posa == -1)
	var z := morto(T.BESTIONE, Vector2i(8, 5)); b._rng.seed = 3; ev = []; b._sparano_le_torrette(ev); var n := di(ev, "turret").size(); await mostra(ev); ok("spara, e la vita sul pezzo e quella delle regole", n == Ondate.TORRETTA_RAFFICA and uguali()); ok("la canna guarda il bersaglio", absf(wrapf(g.oggetti._torrette[dove].testa.rotation.y - atan2((Mappa.at(z.cell) - Mappa.at(dove)).x, (Mappa.at(z.cell) - Mappa.at(dove)).z), -PI, PI)) < 0.1)
	z.hp = 9; g.pieces[z.id].hp = 9; b.torrette[dove] = 1; ev = []; b._sparano_le_torrette(ev); await mostra(ev); print(ev.map(func(e: Dictionary) -> String: return e.type), g.pieces.filter(func(p: Pedina) -> bool: return maxi(p.hp, 0) != b.units[p.unit_id].hp).map(func(p: Pedina) -> Array: return [p.unit_id, p.hp, b.units[p.unit_id].hp]), g.oggetti._torrette); ok("a secco sparisce", di(ev, "turret_out").size() == 1 and g.oggetti._torrette.is_empty() and uguali())
	z.hp = 1; g.pieces[z.id].hp = 1; b.torrette[dove] = 8; b.board.add_crate(dove); g._allinea(); ev = []
	for i in 6: if z.is_alive(): b._sparano_le_torrette(ev)
	await mostra(ev); ok("e puo abbattere", not z.is_alive() and di(ev, "eliminated").size() == 1 and uguali())
	u.ap = 1; g._select(0); g._premi_gadget(0); dove = g._dove()[-1]; await g._click(dove); ok("la sveglia vola e suona", b.sveglie.has(dove) and g.oggetti._sveglie.has(dove) and g.oggetti._sveglie[dove].position.distance_to(Mappa.at(dove)) < 0.05)
	b.gadget[0] = [Q.ADRENALINA]; b.units[0].ap = 0; g._select(0); await g._premi_gadget(0); ok("adrenalina: subito, anche senza azioni", b.units[0].ap == 1 and "+1 AZIONE" in scritte and b.gadget[0].is_empty())
	g.tasca.mostra(b, 0, -1); for i in 10: await process_frame
	# fine
	b.ondata = Ondate.QUANTE; b.fase = b.Fase.ORDA; b.in_arrivo.clear(); for x in b.living(1): x.hp = 0; g.pieces[x.id].hp = 0
	ev = []; b._respinta(ev); await mostra(ev); ok("respinta l'ultima si apre l'uscita", g._porta != null and g._testo_turno()[1] == "l'uscita è aperta" and g.orde.fase == b.Fase.FUGA)
	for x: UnitaCarte in b.living(0): if x.id > 0: x.hp = 0; g.pieces[x.id].hp = 0
	b._esce(b.units[0], ev) if b.has_method("_esce") else null; b.salvi.assign([0]); b.is_over = true; b.winner = 0; g._finish(); for i in 5: await process_frame
	ok("il riepilogo conta le orde", g._numeri()[0] == ["ORDE RESPINTE", Ondate.QUANTE] and g._numeri().all(func(x: Array) -> bool: return x[0] != "ORDE"))
	print("ERRORI: ", bad); quit(1 if bad else 0)
