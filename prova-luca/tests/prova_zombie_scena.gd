extends SceneTree
## SOPRAVVIVENZA ZOMBIE nella scena vera: tasti, clic, e una partita intera col superstite finto. Alla fine di ogni azione pezzi e regole devono coincidere.
var g: Node; var b: BattagliaZombie; var bad := 0
func _init() -> void: _run()
func ok(n: String, v: bool) -> void:
	print("OK      " if v else "ERRORE  ", n)
	if not v: bad += 1
func calma() -> void: while g.busy: await process_frame
func tasto(k: Key) -> void:
	for giu in [true, false]: var e := InputEventKey.new(); e.keycode = k; e.pressed = giu; root.push_input(e, true); await process_frame
	await calma()
func bottoni() -> Array: return g.cover_box.find_children("*", "Button", true, false).filter(func(x: Node) -> bool: return not x.is_queued_for_deletion()).map(func(x: Button) -> String: return x.text)
func uguali() -> bool:
	return g.pieces.size() == b.units.size() and g.pieces.all(func(p: Pedina) -> bool:
		var u := b.get_unit(p.unit_id); return maxi(p.hp, 0) == u.hp and (not u.is_alive() or (p.cell == u.cell and p.visible == (u.team == 0 or u in b.visible_enemies(0)))))


func _run() -> void:
	Presa.spenta = true   # qui si guardano gli effetti di un colpo a segno: i dadi della presa sono in prova_presa.gd
	await process_frame; seed(5); Mappa.file = "user://prova_mappa.cfg"; Impostazioni.percorso = "user://prova_impostazioni.cfg"
	var prima := Mappa.scelta(); var sorteggio := Sorteggio.attivo
	g = Node3D.new(); g.set_script(load("res://partita/partita_orda.gd")); g.file = "user://prova_zombie_scena.cfg"; DirAccess.remove_absolute(ProjectSettings.globalize_path(g.file)); root.add_child(g)
	for i in 3: await process_frame
	ok("si apre sul suo menu, senza scelta della mappa o dell'avversario", not bottoni().is_empty() and bottoni().all(func(t: String) -> bool: return not "mappa" in t.to_lower() and not "avversario" in t.to_lower()))
	seed(5); g.start(true); b = g.battle; Engine.time_scale = 12.0
	ok("si gioca al Supermercato, senza sorteggio, e le scelte del DeathMatch restano com'erano", g.map is MappaSupermercato and Mappa.scelta() == prima and Sorteggio.attivo == sorteggio and b.current_team == 0)
	ok("le regole si leggono la prima volta", g.regole.visible); g._letto(); g.start(true); b = g.battle; ok("e non la seconda", not g.regole.visible)
	b.primo_turno = 0; for u in b.living(0): u.ap = 2   # il primo round corto si prova in prova_primo_turno
	ok("cinque soldati, i morti nascosti finche nessuno li vede", b.living(0).size() == 5 and uguali())
	for z in b.living(1): b.units[z.id].hp = 0; g.pieces[z.id].hp = 0; g.pieces[z.id].visible = false   # campo libero: si provano i comandi
	var u := b.units[1] as UnitaCarte; var m := b.units[0] as UnitaCarte; var libere: Array = b.board.neighbors(u.cell).filter(func(c: Vector2i) -> bool: return not b._is_occupied(c)) if b.board.has_method("neighbors") else Cpu.distances(b.board, [u.cell] as Array[Vector2i]).keys().filter(func(c: Vector2i) -> bool: return not b._is_occupied(c) and (c - u.cell).length() == 1.0)
	m.cell = libere[0]; g.pieces[0].cell = m.cell; g.pieces[0].position = Mappa.at(m.cell); b._refresh_sight(); g._show_side(true); g._select(1)
	# frugare con C
	b.posti[u.cell] = "scaffale"; b.casse[u.cell] = true; g._refresh(); ok("c'e il tasto FRUGA", g.fruga_btn.visible); await tasto(KEY_C); ok("C fruga: un'azione, e il posto resta vuoto", u.ap == 1 and not b.casse[u.cell] and g.conti.frugati == 1 and uguali())
	# passare i colpi con F
	for x: UnitaCarte in b.living(0): if x.id > 1: x.cell = Vector2i(x.id, 0); g.pieces[x.id].cell = x.cell
	b.bende[1] = 0; b.antidoti[1] = 0; b.stecche[1] = 0   # con altro in tasca F fa scegliere
	b._refresh_sight(); g._refresh(); var miei: int = b.colpi[1]; var suoi: int = b.colpi[0]; u.ap = 2; g._refresh(); await tasto(KEY_F)
	ok("F passa due colpi al compagno accanto", b.colpi[1] == miei - Zombie.COLPI_PASSATI and b.colpi[0] == suoi + Zombie.COLPI_PASSATI and u.ap == 1)
	# bende: si trovano, si mettono con B a se stessi e col clic al compagno
	u.sangue = Zombie.SANGUE; u.ap = 2; b.bende[1] = 2; g._refresh(); ok("chi sanguina lo legge nel riquadro, senza numeri a caso", g._scheda(u).nota == "SANGUINA"); await tasto(KEY_B); ok("B fascia se stesso", u.sangue == 0 and b.bende[1] == 1)
	m.sangue = Zombie.SANGUE; g._refresh(); ok("sul compagno ferito il clic e una fasciatura", g._azione(m.cell).get("type", "") == "bandage"); await g._click(m.cell); ok("e lo fascia", m.sangue == 0 and b.bende[1] == 0)
	b.colpi[1] = 0; g._refresh(); ok("a secco non si spara", not b.ha_colpi(u))
	# finestre: X spacca, X toglie le schegge, Z passa. Il vetro che si vede e quello delle regole
	var t: TavolaZombie = b.board; var dentro := Vector2i(4, 5); var fuori := Vector2i(3, 5); u.cell = dentro; g.pieces[1].cell = dentro; g.pieces[1].position = Mappa.at(dentro); b._refresh_sight(); u.ap = 2; g._select(1); g._refresh()
	ok("davanti al vetro c'e il tasto ROMPI, e SCAVALCA no", g.vetro_btn.visible and not g.scavalca_btn.visible and g._vetro().type == "smash" and t.finestra(dentro, fuori) == Finestre.Stato.INTERA)
	await tasto(KEY_X); ok("X rompe: restano le schegge, nelle regole e in scena", t.finestra(dentro, fuori) == Finestre.Stato.SCHEGGE and g.vista.stato(dentro, fuori) == Finestre.Stato.SCHEGGE and u.ap == 1 and g.conti.vetri == 1)
	ok("con le schegge si puo pulire o passare lo stesso, e il gioco dice cosa si rischia", g.vetro_btn.visible and g.scavalca_btn.visible and g._vetro().type == "clear" and "TAGLIARSI" in g._dice_vetro("climb", fuori).to_upper())
	await tasto(KEY_X); ok("X le toglie col fucile", t.finestra(dentro, fuori) == Finestre.Stato.PULITA and g.vista.stato(dentro, fuori) == Finestre.Stato.PULITA and u.ap == 0)
	u.ap = 2; g._select(1); g._refresh(); ok("il clic oltre la finestra pulita fa scavalcare", g._azione(fuori).get("type", "") == "climb"); await tasto(KEY_Z); ok("Z passa di la senza un graffio", u.cell == fuori and g.pieces[1].cell == fuori and g.pieces[1].position.distance_to(Mappa.at(fuori)) < 0.05 and b.ferite[1].is_empty() and u.ap == 1)
	# armi trovate, zaino, ferite
	b.fianco[1] = {quale = Arsenale.Arma.POMPA, colpi = 4}; b.lame[1] = {quale = Arsenale.Arma.ASCIA, dura = 2}; g._refresh(); ok("c'e il tasto ARMA", g.cambia_btn.visible); await tasto(KEY_N); ok("N impugna il fucile trovato, gratis, e si vede in mano", not b.in_uso(u).is_empty() and g.pieces[1].quale == Arsenale.Arma.POMPA and u.ap == 1)
	await tasto(KEY_N); ok("e N rimette la sua", b.in_uso(u).is_empty() and g.pieces[1].quale < 0)
	ok("lo zaino si vede", g.zaino.visible); await tasto(KEY_I); ok("I lo chiude", not g.zaino.visible); await tasto(KEY_I); ok("e lo riapre", g.zaino.visible)
	var fe: Array[Dictionary] = []; b._apre(u, Ferite.Parte.BRACCIA, Ferite.Tipo.MORSO, fe); g.busy = true; await g._play(fe); g.busy = false; u.ap = 2; b.bende[1] = 1; b.antidoti[1] = 1; g._refresh(); ok("la ferita alle braccia si legge sulla scheda e nella riga in basso", g._scheda(u).nota != "" and "MIRA -" in g._acciacchi(u))
	await tasto(KEY_B); ok("B fascia il morso, che resta sporco", b.ferite[1][Ferite.Parte.BRACCIA].chiusa and b.bende[1] == 0 and u.sangue == 0); await tasto(KEY_B); ok("B con l'antidoto lo guarisce", b.ferite[1].is_empty() and b.antidoti[1] == 0)
	# la presa: ci prova e manca, poi stringe, e con C ci si libera (non si vede solo nelle regole: ha un pulsante e una scritta)
	var pr := b._nuovo(Zombie.Tipo.VAGANTE, Cpu.distances(b.board, [u.cell] as Array[Vector2i]).keys().filter(func(c: Vector2i) -> bool: return not b._is_occupied(c) and (c - u.cell).length() == 1.0)[0]); g._nuovi(); b._refresh_sight(); g._allinea()
	g.busy = true; await g._play([{type = "lunge", unit = pr.id, target = u.id, seen_by = [0, 1]}] as Array[Dictionary]); g.busy = false; ok("chi manca non toglie vita", g.pieces[u.id].hp == u.hp)
	Presa.spenta = false; b.presa[u.id] = 2; g.selected = u.id; u.ap = 2; g._refresh(); ok("afferrato: c'e il pulsante, e sta scritto sulla testa", g.fruga_btn.visible and g._tenuto() and "AFFERRATO 2/3" in g._effetti(u)); var con: int = g._online_hash()
	await tasto(KEY_C); ok("C libera, con 1 azione", not b.presa.has(u.id) and u.ap == 1 and not g._tenuto() and g._online_hash() != con); Presa.spenta = true; pr.hp = 0; g.pieces[pr.id].visible = false; u.ap = 2; g._refresh()
	# un morso mortale, e chi e morso si rialza
	var ev: Array[Dictionary] = []; m.hp = 1; g.pieces[0].hp = 1; m.scudo = 0; g.scudi[0] = 0
	var z := b._nuovo(Zombie.Tipo.VAGANTE, Cpu.distances(b.board, [m.cell] as Array[Vector2i]).keys().filter(func(c: Vector2i) -> bool: return not b._is_occupied(c) and (c - m.cell).length() == 1.0)[0]); g._nuovi(); b._refresh_sight(); g._allinea(); b.current_team = 1; z.ap = 2
	g.busy = true; await g._play(g._applica({type = "bite", unit = z.id, target = 0})); ok("il morso abbatte e infetta", not m.is_alive() and b.infetti.has(0) and g._scheda(m).nota.begins_with("SI RIALZA"))
	m.a_terra = 0; b._rialza(m, ev); g._nuovi(); await g._play(ev); ok("si rialza dall'altra parte, con il pezzo nuovo", b.units[-1].era == m.role and g.pieces[-1] is PedinaZombie and g.pieces[-1].infetto and not g.pieces[0].visible)
	# una partita intera
	seed(9); g.start(true); b = g.battle; var bot := CpuSuperstite.new(); var mosse := 0; var diversi := 0; var t0 := Time.get_ticks_msec(); Engine.time_scale = 30.0
	while not b.is_over and Time.get_ticks_msec() - t0 < 70000:
		if g.busy: await process_frame; continue
		var a := bot.choose(b); mosse += 1
		if a.type == "end_turn": await g.end_turn()
		else: g.selected = a.unit; await g._act(a)
		if not uguali(): diversi += 1; print("diversi dopo ", a)
	ok("partita intera (%d azioni, round %d): finisce, e pezzi e regole coincidono sempre" % [mosse, b.round_number], b.is_over and diversi == 0)
	for i in 10: await process_frame
	ok("riepilogo a fine partita", g.cover.visible and g.cover_box.get_children().any(func(x: Node) -> bool: return x is RiepilogoZombie)); ok("si puo rigiocare", "Rigioca" in bottoni())
	print("ERRORI: ", bad); quit(1 if bad else 0)
