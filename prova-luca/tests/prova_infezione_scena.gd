extends SceneTree
## Ospite, Cieco e Sporoso nella scena vera: il collo che si apre, la frustata, la nube, la tosse. Alla fine di ogni azione pezzi e regole devono coincidere.
var g: Node; var b: BattagliaInfezione; var bad := 0; var scritte: Array[String] = []; var avvisi := ""
const T := Zombie.Tipo
func _init() -> void: _run()
func ok(n: String, v: bool) -> void:
	print("OK      " if v else "ERRORE  ", n)
	if not v: bad += 1
func uguali() -> bool:
	return g.pieces.size() == b.units.size() and g.pieces.all(func(p: Pedina) -> bool:
		var u := b.get_unit(p.unit_id); return maxi(p.hp, 0) == u.hp and g.scudi[p.unit_id] == (u as UnitaCarte).scudo and (not u.is_alive() or (p.cell == u.cell and p.position.distance_to(Mappa.at(u.cell)) < 0.06 and p.visible == (u.team == 0 or u in b.visible_enemies(0)) and p.posa != "morto")))
func di(ev: Array, t: String) -> Array: return ev.filter(func(e: Dictionary) -> bool: return e.type == t)
func morto(t: T, c: Vector2i, verso := Vector2i(-1, 0)) -> UnitaZombie: var z := b._nuovo(t, c); z.verso = verso; g._nuovi(); return z
func pronti(z: UnitaZombie) -> void: b._refresh_sight(); g._allinea(); b.current_team = 1; z.start_turn()
func aspetta(n: int) -> void: for i in n: await process_frame


func fai(a: Dictionary) -> Array[Dictionary]:
	scritte.clear(); var ev: Array[Dictionary] = g._applica(a); g.busy = true; g._gesto(a); await g._play(ev); g.busy = false; g._refresh(); return ev


## Cinque soldati nella corsia della frutta, nessun morto. x: dove stanno; il resto della riga 9 e libero.
func campo(posti := [Vector2i(2, 9), Vector2i(1, 7), Vector2i(1, 11), Vector2i(3, 12), Vector2i(1, 13)]) -> void:
	seed(4); g.start(true); g._letto(); b = g.battle; b.acido.clear(); (b.board as TavolaCarte).fuoco.clear()
	for z in b.living(1): b.units[z.id].hp = 0; g.pieces[z.id].hp = 0; g.pieces[z.id].visible = false
	b.corpi.clear(); g._visti.clear()
	for i in 5: b.units[i].cell = posti[i]; b.units[i].verso = Vector2i(1, 0); g.pieces[i].cell = posti[i]; g.pieces[i].position = Mappa.at(posti[i])
	b._refresh_sight(); g._allinea(); g._select(0)


## Cade davvero, coi suoi eventi.
func abbatti(z: UnitaZombie) -> void:
	var ev: Array[Dictionary] = []; z.hp = 0; g.pieces[z.id].hp = 0; b._muoiono([z], ev); b._conseguenze(ev); g._nuovi(ev); g.busy = true; await g._play(ev); g.busy = false; await aspetta(40)


func colpo_di_coltello(i: int, z: UnitaZombie) -> Array[Dictionary]: z.hp = 1; g.pieces[z.id].hp = 1; b.current_team = 0; (b.units[i] as UnitaCarte).start_turn(); return await fai({type = "knife", unit = i, target = z.id})


func _run() -> void:
	Presa.spenta = true   # qui si guardano gli effetti di un colpo a segno: i dadi della presa sono in prova_presa.gd
	await process_frame; Mappa.file = "user://prova_mappa_infezione.cfg"; Impostazioni.percorso = "user://prova_impostazioni_infezione.cfg"
	g = load("res://partita/partita_zombie.tscn").instantiate(); g.file = "user://prova_infezione_scena.cfg"; DirAccess.remove_absolute(ProjectSettings.globalize_path(g.file)); root.add_child(g)
	await aspetta(3); g.child_entered_tree.connect(func(n: Node) -> void: if n is Label3D: scritte.append(n.text))
	campo(); Engine.time_scale = 12.0; ok("la partita usa le regole dell'infezione", g.battle is BattagliaInfezione and g.cpu is CpuInfezione)
	for f in ["morti_schiude", "morti_frusta", "morti_spore", "morti_cieco", "morti_ospite", "morti_spina", "tosse_1", "tosse_2", "tosse_3"]: ok("suono %s" % f, ResourceLoader.exists("res://audio/effetti/%s.ogg" % f))
	# l'ospite: il gozzo batte, si apre, frusta
	var z := morto(T.OSPITE, Vector2i(3, 9)); pronti(z); var p := g.pieces[z.id] as PedinaInfetta; var misure := []
	for i in 40: p._vive(0.05); misure.append(p.gozzo.transform.basis.x.x)
	ok("il gozzo pulsa, attaccato al collo", p.gozzo != null and p.spina == null and misure.max() > 1.06 and misure.min() < 1.01 and (p.gozzo.transform * (p._collo + p._origine)).distance_to(p._collo) < 0.01)
	var ev := await colpo_di_coltello(0, z); var n: UnitaZombie = b.units[-1]; var q := g.pieces[n.id] as PedinaInfetta
	ok("ucciso, si riapre subito", di(ev, "hatch").size() == 1 and not z.is_alive() and n.aperto and n.hp == Bestiario.OSPITE_VITA and "NON È FINITA" in scritte and uguali())
	ok("al posto del corpo c'e lui, senza testa e con la spina fuori", not p.visible and q.visible and q.aperto and q.gozzo == null and q.spina != null and q.fig.mesh != p.fig.mesh); await aspetta(30)
	for i in 40: q._vive(0.05)
	ok("la spina sta sopra le spalle", q.spina.lunga > 0.98 and q.spina.punta().y > 1.5 and q.spina.punta().y < 2.9 and q.spina.multimesh.instance_count == Spina.N); ok("stemma e lamento sono suoi", IconeMorti.di(n) != IconeMorti.di(morto(T.OSPITE, Vector2i(12, 9))) and g._lamento_di(q) == "morti_spina")
	n.cell = Vector2i(4, 9); q.cell = n.cell; q.position = Mappa.at(n.cell); (b.units[0] as UnitaCarte).scudo = 0; g.scudi[0] = 0; pronti(n); var vicino := {d = 99.0}; var spia := func() -> void: vicino.d = minf(vicino.d, q.uncino().distance_to(g.pieces[0].position + Vector3(0, 0.8, 0)))
	Engine.time_scale = 1.0; process_frame.connect(spia); ev = await fai({type = "lash", unit = n.id, target = 0}); process_frame.disconnect(spia); Engine.time_scale = 12.0
	ok("frusta a due caselle, e l'uncino arriva davvero addosso (%.2f m)" % vicino.d, di(ev, "lash").size() == 1 and vicino.d < 0.35 and uguali()); await aspetta(30); ok("poi la spina torna su", q.spina.colpo < 0.02)
	(b.units[1] as UnitaCarte).cell = Vector2i(5, 9); g.pieces[1].cell = Vector2i(5, 9); g.pieces[1].position = Mappa.at(Vector2i(5, 9)); ev = await colpo_di_coltello(1, n); await aspetta(80); ok("la seconda volta resta giu, con la spina sul pavimento", di(ev, "hatch").is_empty() and q.posa == "morto" and q.spina.molle > 0.98 and (q.position + q.fig.position + q.fig.basis * q.spina.punta()).y < 0.25 and uguali())
	campo(); z = morto(T.OSPITE, Vector2i(3, 9)); pronti(z); b._tav().fuoco[z.cell] = 3; ev = await colpo_di_coltello(0, z); ok("sul fuoco non esce niente", di(ev, "hatch").is_empty() and g.pieces[z.id].posa == "morto" and uguali())
	campo(); z = morto(T.OSPITE, Vector2i(9, 9)); for u: UnitaCarte in b.living(0): u.verso = Vector2i(-1, 0); u.attorno = false
	pronti(z); scritte.clear(); await abbatti(z); ok("se nessuno guarda non si vede", b.units.size() == 7 and not g.pieces[-1].visible and "NON È FINITA" not in scritte)
	# il cieco
	campo(); z = morto(T.CIECO, Vector2i(6, 9)); pronti(z); p = g.pieces[z.id]; ok("la targhetta dice che non vede", "NON VI VEDE" in g._effetti(z)); b.sentiti.clear(); ok("accanto a chi sta zitto non morde", b.mordibili(z).is_empty())
	b.current_team = 0; (b.units[0] as UnitaCarte).start_turn(); ev = await fai({type = "move", unit = 0, to = Vector2i(3, 9)}); ok("chi cammina lo fa girare a sentire", z.meta == Vector2i(3, 9) and (p._teso > 0.0 or p._anima != null) and uguali())
	(b.units[0] as UnitaCarte).start_turn(); z.cell = Vector2i(4, 9); p.cell = z.cell; p.position = Mappa.at(z.cell); pronti(z); (b.units[0] as UnitaCarte).scudo = 0; g.scudi[0] = 0; ev = await fai({type = "bite", unit = z.id, target = 0}); ok("e se lo trova morde", di(ev, "bite").size() == 1 and uguali())
	# lo sporoso
	campo(); z = morto(T.SPOROSO, Vector2i(3, 9)); pronti(z); p = g.pieces[z.id]; ok("perde polvere dalle sacche", p._polvere != null and p._polvere.emitting); ev = await colpo_di_coltello(0, z); var celle: Array = di(ev, "spores")[0].cells
	ok("cade e lascia la nube dove dicono le regole", "SPORE" in scritte and g.spore._celle.size() == b.spore.size() and celle.all(func(c: Vector2i) -> bool: return g.spore._celle.has(c)) and not p._polvere.emitting and uguali())
	g._select(1); g.hover = celle[0]; for c: Vector2i in celle: if b._chi_sta(c) == null: g.hover = c
	g.busy = false; g._refresh(); ok("col mouse sopra si legge cosa fa", g.info.visible and g.info.text.begins_with("SPORE")); g.hover = Vector2i(-1, -1)
	ev = await fai({type = "end_turn"}); ok("chi ci resta tossisce, e si legge", di(ev, "cough").size() == 1 and "TOSSISCE" in scritte and g.pieces[0].posa != "morto"); b.current_team = 1; await fai({type = "end_turn"}); await fai({type = "end_turn"}); await fai({type = "end_turn"}); ok("poi la nube va via, anche alla vista", b.spore.is_empty() and g.spore._celle.is_empty())
	campo(); z = morto(T.SPOROSO, Vector2i(9, 9)); for u: UnitaCarte in b.living(0): u.verso = Vector2i(-1, 0); u.attorno = false
	pronti(z); scritte.clear(); await abbatti(z); ok("al buio la nube non si annuncia", "SPORE" not in scritte and g.spore._celle.is_empty() and not b.spore.is_empty())
	# notti intere
	for sd in [7, 21]:
		seed(sd); g.start(true); g._letto(); b = g.battle; var bot := CpuSuperstite.new(); var mosse := 0; var diversi := 0; var t0 := Time.get_ticks_msec(); Engine.time_scale = 30.0; var visti := {}
		while not b.is_over and mosse < 420 and Time.get_ticks_msec() - t0 < 80000:
			if g.busy: await process_frame; continue
			var a := bot.choose(b); mosse += 1
			if a.type == "end_turn": await g.end_turn()
			else: g.selected = a.unit; await g._act(a)
			for u in b.units.slice(5): visti[u.tipo] = true
			for i in 3: await process_frame
			if not g.pieces.all(func(x: Pedina) -> bool: var u := b.get_unit(x.unit_id); return maxi(x.hp, 0) == u.hp and (not u.is_alive() or x.cell == u.cell)): diversi += 1; print("diversi dopo ", a)
		ok("notte intera (%d azioni, orda %d, nuovi: %s): pezzi e regole coincidono sempre" % [mosse, (b as BattagliaOndate).ondata, PedinaInfetta.SUE.filter(func(t: T) -> bool: return visti.has(t)).size()], diversi == 0 and mosse > 60)
		await aspetta(10)
	print("ERRORI: ", bad); quit(1 if bad else 0)
