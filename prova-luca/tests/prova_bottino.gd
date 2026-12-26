extends SceneTree
## Il bottino con un senso (Luca, 25/12/2026), le regole: scaffale dei farmaci, casse militari, armi nell'equipaggiamento, cambio che costa. Numeri in Bottino.
var m := MappaSupermercatoZombie.new(); var bad := 0
func ok(n: String, v: bool) -> void:
	print("OK      " if v else "ERRORE  ", n)
	if not v: bad += 1
func nuova(s := 1) -> BattagliaBottino: return BattagliaBottino.crea(m, m.tavola(m.board), s, Battle.SQUAD)
func di(ev: Array, tipo: String) -> Array: return ev.filter(func(e: Dictionary) -> bool: return e.type == tipo)
func dove(b: BattagliaBottino, tipo: String) -> Array: return b.posti.keys().filter(func(c: Vector2i) -> bool: return b.posti[c] == tipo)
## Il primo soldato fruga li, con due azioni.
func fruga(b: BattagliaBottino, c: Vector2i, chi := 0) -> Array[Dictionary]:
	var u := b.units[chi] as UnitaCarte; u.cell = c
	if not b.board.is_walkable(c): for d in Board.DIRS: if b.board.is_walkable(c + d) and not b.board.has_wall(c, c + d) and not b._is_occupied(c + d): u.cell = c + d; break
	b.casse[c] = true; u.ap = 2; return b.apply({type = "search", unit = chi, to = c})


func _init() -> void:
	m.build_rules(); _farmaci(); _casse(); _ferri(); _equipaggiamento(); _cambio(); _morto_lontano()
	print("ERRORI: ", bad); quit(1 if bad else 0)


func _farmaci() -> void:
	var b := nuova(); var posti := dove(b, Bottino.FARMACIA); ok("i farmaci stanno in due scaffali, uno per meta mappa, dai due lati", posti.size() == 4 and posti.all(func(c: Vector2i) -> bool: return m._specchio(c) in posti and b.board.is_walkable(c)))
	var modelli := m.pezzi().filter(func(p: Array) -> bool: return p[1] == MappaSupermercatoZombie.FARMACI); ok("e il modello e proprio li", modelli.size() == 2 and posti.all(func(c: Vector2i) -> bool: return modelli.any(func(p: Array) -> bool: return p[0].any(func(q: Array) -> bool: return c in q))))
	var u := b.units[0] as UnitaCarte; u.cell = posti[0] + Vector2i(0, -2); ok("ci si mette davanti", posti[0] not in b.casse_vicine(u)); u.cell = posti[0]; ok("e si fruga", posti[0] in b.casse_vicine(u))
	var visti := {}
	for i in 200:
		u.mano.clear(); for x in b.living(0): b.bende[x.id] = 0; b.disinfettanti[x.id] = 0; b.stecche[x.id] = 0   # a tasche piene uscirebbero colpi
		var ev := fruga(b, posti[0]); if not di(ev, "drew").is_empty(): visti[di(ev, "drew")[0].id] = true
		for e in di(ev, "found_item"): visti[e.cosa] = true
	ok("solo roba medica, e mai vuoto: %s" % [visti.keys()], visti.size() == 6 and visti.has(Carte.Id.KIT) and visti.has(Carte.Id.PASTIGLIE) and visti.has(Carte.Id.CHIRURGICO) and visti.has("benda") and visti.has("disinfettante") and visti.has("stecca"))
	u.mano.assign([0, 1, 2]); var piene := true
	for i in 40: piene = piene and di(fruga(b, posti[0]), "drew").is_empty() and u.mano.size() == 3
	ok("con le mani piene niente kit", piene); ok("le probabilita fanno 100", [Bottino.FARMACI, Bottino.CIBO, Bottino.ATTREZZI].all(func(t: Dictionary) -> bool: return t.values().reduce(func(x: int, y: int) -> int: return x + y) == 100)); _posti(b, u)
	# il posto dice cosa c'e: la mappa deve dirlo anche a vedersi (se cambiano gli oggetti del Supermercato, qui va rimesso il legno e la frutta)
	var cosa := {}; for p in m._props(): cosa[Vector2i(floori(p[1].x), floori(p[1].z))] = p[0]
	ok("dove c'e scritto CASSA DI LEGNO c'e una cassa di legno", dove(b, "cassa").all(func(c: Vector2i) -> bool: return cosa.get(c, "") == "p_cassa_m"))
	ok("e il cibo sta nella frutta o nei frigoriferi", dove(b, "cibo").all(func(c: Vector2i) -> bool: return cosa.get(c, "p_frutta_m") in ["p_frutta_m", "p_frigo_m", "p_pallet_m"]))



## Ogni simbolo mantiene quello che promette.
func _posti(b: BattagliaBottino, u: UnitaCarte) -> void:
	var cose := {}; var carte := {}
	for tipo in ["cibo", "veicolo", Bottino.MILITARE, Bottino.VESTIARIO]:
		cose[tipo] = {}; carte[tipo] = {}
		for i in 300:
			var ev: Array[Dictionary] = []; u.mano.clear(); u.hp = u.max_hp; u.scarponi = false; b.lame[0] = {}; b._trova(u, tipo, u.cell, ev)
			for e in di(ev, "found_item"): cose[tipo][e.cosa] = cose[tipo].get(e.cosa, 0) + 1
			for e in di(ev, "drew"): carte[tipo][e.id] = carte[tipo].get(e.id, 0) + 1
	ok("cibo: solo da mangiare e da bere %s %s" % [cose.cibo, carte.cibo], cose.cibo.keys() == ["niente"] and carte.cibo.size() == 2 and carte.cibo.has(Carte.Id.RAZIONE) and carte.cibo.has(Carte.Id.BIBITA))
	ok("attrezzi: ferri, nastro, stecche, colpi, silenziatore", carte.veicolo.keys().all(func(k: int) -> bool: return k in [Carte.Id.NASTRO, Carte.Id.SILENZIATORE]) and carte.veicolo.size() == 2 and cose.veicolo.has("arma"))
	ok("cassa militare: armi o colpi, e carte da tiro %s %s" % [cose[Bottino.MILITARE], carte[Bottino.MILITARE]], cose[Bottino.MILITARE].size() >= 1 and carte[Bottino.MILITARE].keys().all(func(k: int) -> bool: return k in Bottino.DA_TIRO))
	ok("armadietti: sempre un giubbotto, a volte altro %s %s" % [cose[Bottino.VESTIARIO], carte[Bottino.VESTIARIO]], carte[Bottino.VESTIARIO].keys().all(func(k: int) -> bool: return k in [Carte.Id.ELMETTO, Carte.Id.SCARPONI]) and carte[Bottino.VESTIARIO].size() == 2)
	u.hp = 1; var ev: Array[Dictionary] = []; u.mano.assign([0, 1, 2]); for i in 30: b._trova(u, "cibo", u.cell, ev); u.hp = 1
	ok("un ferito mangia anche a mani piene", not di(ev, "sollievo").is_empty() and u.mano.size() == 3); u.hp = u.max_hp
	b.armi[0] = []; b.fianco[0] = {}; b.seconda[0] = false; u.scarponi = false; u.mano.clear(); b._impugna(u)


func _casse() -> void:
	var quante := true; var buone := true; var viste := {}
	for s in 40:
		var b := nuova(s); var c := dove(b, Bottino.MILITARE); quante = quante and c.size() == Bottino.CASSE; var miei: Array[Vector2i] = []; for u in b.living(0): miei.append(u.cell)
		var passi := Cpu.distances(b.board, miei)
		for x: Vector2i in c:
			viste[x] = true; var accanto := Board.DIRS.filter(func(d: Vector2i) -> bool: return passi.has(x + d) and not b.board.has_wall(x, x + d))
			buone = buone and b.casse[x] and not b.board.is_walkable(x) and not accanto.is_empty() and accanto.all(func(d: Vector2i) -> bool: return passi[x + d] >= Bottino.CASSE_DISTA - 1) and c.all(func(y: Vector2i) -> bool: return x == y or (x - y).length() >= Bottino.CASSE_TRA)
		# nessun posto della mappa resta chiuso
		var prima := Cpu.distances(m.tavola(m.board), miei).keys().filter(func(q: Vector2i) -> bool: return b.board.is_walkable(q)); buone = buone and prima.all(func(q: Vector2i) -> bool: return passi.has(q))
	ok("%d casse militari a partita, lontane tra loro e da chi parte, e non chiudono niente" % Bottino.CASSE, quante and buone); ok("ogni notte in posti diversi (%d in 40 notti)" % viste.size(), viste.size() > 40)
	var b := nuova(3); var giuste := true; var armati := 0
	for i in 5:
		var ev := fruga(b, dove(b, Bottino.MILITARE)[0], i); var e: Dictionary = di(ev, "found_item")[0]; var n := Arsenale.nome_roster(e.quale); giuste = giuste and e.cosa == "arma" and not e.vecchia and Armeria.puo(b.units[i].role, n); armati += int(b.armi[i].size() == 1)
		(b.units[i] as UnitaCarte).cell = Vector2i(4 + i, 9)
	ok("dentro c'e sempre un'arma, giusta per chi apre, gia alla prima orda", giuste and armati == 5)
	giuste = true
	for ruolo: int in Unit.Role.values().filter(func(r: int) -> bool: return r != Unit.Role.DOG): giuste = giuste and not Ondate.trovabili(ruolo, 1 + Bottino.GRADO, "", false).is_empty()
	ok("e vale per tutti i ruoli", giuste)


func _ferri() -> void:
	var b := nuova(4); var u := b.units[0] as UnitaCarte; var fuoco := 0; var ferri := 0
	for tipo in Zombie.POSTI:
		if tipo in [Bottino.MILITARE, Ondate.CASSA]: continue
		for i in 60:
			var ev: Array[Dictionary] = []; b.lame[0] = {}; u.mano.clear(); b._trova(u, tipo, u.cell, ev)
			for e in di(ev, "found_item"): if e.cosa == "arma": fuoco += int(e.quale >= Arsenale.ROSTER); ferri += int(e.quale < Arsenale.ROSTER)
	ok("fuori dalle casse solo ferri, mai armi da fuoco", fuoco == 0 and ferri > 20 and b.armi[0].is_empty()); var ev: Array[Dictionary] = []
	b.lame[0] = {quale = Arsenale.Arma.ASCIA, dura = 1}; b._posto = "veicolo"; b._ferro(u, u.cell, ev); ok("un ferro consumato si cambia", b.lame[0].dura != 1); ev.clear()
	b.lame[0] = {quale = Arsenale.Arma.PIEDE, dura = 0}; b._ferro(u, u.cell, ev); ok("il piede di porco non si butta: colpi", b.lame[0].quale == Arsenale.Arma.PIEDE and ev[0].cosa == "colpi")


func _equipaggiamento() -> void:
	var b := nuova(5); var u := b.units[1] as UnitaCarte; var ev: Array[Dictionary] = []; b._arma_da_fuoco(u, 3, u.cell, ev)
	ok("trovata: nell'equipaggiamento, non in mano", b.armi[1].size() == 1 and b.posto_in_mano(u) == -1 and u.arma_nome() == Ondate.PISTOLA and is_same(b.fianco[1], b.armi[1][0]))
	b._arma_da_fuoco(u, 6, u.cell, ev); ok("la seconda sta accanto alla prima, ed e un'altra", b.armi[1].size() == 2 and b.armi[1][0].quale != b.armi[1][1].quale)
	b.armi[1] = [{quale = Arsenale.dal_roster("furetto"), colpi = 3}, {quale = Arsenale.dal_roster("falena"), colpi = 5}]; b.fianco[1] = b.armi[1][0]; b.seconda[1] = false; ev.clear()
	var peggio: int = 0 if b.grado(b.armi[1][0]) <= b.grado(b.armi[1][1]) else 1; var c: int = b.armi[1][peggio].colpi; b._arma_da_fuoco(u, 10, u.cell, ev)
	ok("a posti pieni caccia la piu vecchia e ne tiene i colpi", b.armi[1].size() == 2 and b.armi[1][peggio].quale == ev[0].quale and b.armi[1][peggio].colpi == Munizioni.in_zombie(b.units[1].role) + c)
	u.ap = 2; b.apply({type = "swap", unit = 1, posto = peggio}); var sua: int = b.armi[1][peggio].quale; var bene := true
	for i in 12: b._arma_da_fuoco(u, 10, u.cell, ev); bene = bene and b.armi[1][peggio].quale == sua and u.arma_nome() == Arsenale.nome_roster(sua) and b.armi[1].size() == 2
	ok("quella in mano non si tocca mai", bene); var prima: int = b.armi[1][peggio].colpi; b._prende(u, "colpi", 2, u.cell, ev); ok("i colpi trovati vanno a quella in mano", b.armi[1][peggio].colpi == prima + 2)
	ev.clear(); b.pistole[1] = "cinghiale"; b.armi[1] = [{quale = Arsenale.dal_roster("muflone"), colpi = 1}, {quale = Arsenale.dal_roster("muflone"), colpi = 1}]; b.fianco[1] = b.armi[1][0]
	u = b.units[2]; b.colpi[2] = 4; b._arma_da_fuoco(u, 3, u.cell, ev); ok("i colpi tenuti da parte entrano nella prima arma", b.colpi[2] == 0 and b.armi[2][0].colpi == Munizioni.in_zombie(b.units[2].role) + 4)


func _cambio() -> void:
	var b := nuova(6); var u := b.units[1] as UnitaCarte; var fal := Arsenale.dal_roster("falena"); var fur := Arsenale.dal_roster("furetto"); b.armi[1] = [{quale = fur, colpi = 2}, {quale = fal, colpi = 1}]; b.fianco[1] = b.armi[1][0]
	u.ap = 2; ok("si puo passare alle due armi, non alla pistola che ha gia", b.impugnabili(u) == ([0, 1] as Array[int])); var ev := b.apply({type = "swap", unit = 1, posto = 1})
	ok("cambiare costa %d azione" % Bottino.CAMBIO, u.ap == 2 - Bottino.CAMBIO and ev[0].quale == fal and ev[0].posto == 1 and u.arma_nome() == "falena" and b.carica(u) == 1 and b.gittata(u) == Armeria.ARMI.falena.gittata)
	ok("quella che ha gia in mano, o un posto vuoto, no", b.apply({type = "swap", unit = 1, posto = 1}).is_empty() and b.apply({type = "swap", unit = 1, posto = 5}).is_empty() and u.ap == 1)
	b.apply({type = "swap", unit = 1, posto = 0}); ok("da una all'altra, direttamente", u.arma_nome() == "furetto" and u.ap == 0); ok("senza azioni non si cambia", b.apply({type = "swap", unit = 1, posto = -1}).is_empty() and not b.puo_cambiare(u))
	u.ap = 2; b.apply({type = "swap", unit = 1}); ok("N: dall'arma alla pistola", b.posto_in_mano(u) == -1 and u.arma_nome() == b.pistole[1]); b.apply({type = "swap", unit = 1}); ok("e dalla pistola alla migliore", b.posto_in_mano(u) >= 0)
	u.ap = 0; var e2: Array[Dictionary] = []; var i := b.posto_in_mano(u); b.armi[1][i].colpi = 1; b._consuma(u, e2); ok("scarica: la pistola torna da sola, gratis", di(e2, "spenta").size() == 1 and u.arma_nome() == b.pistole[1] and b.armi[1][i].colpi == 0)
	u.ap = 2; ok("una scarica non si imbraccia", i not in b.impugnabili(u) and b.apply({type = "swap", unit = 1, posto = i}).is_empty())
	ok("i morti non cambiano arma, e nemmeno chi non esiste", b.apply({type = "swap", unit = 99}).is_empty())


## Un morto in capo alla mappa, con un solo passo utile: si muove lo stesso. Restava fermo, e l'orda non finiva mai.
func _morto_lontano() -> void:
	var b := nuova(7); b.apply({type = "end_turn"}); b.in_arrivo.clear(); for z in b.living(1): z.hp = 0
	for i in 5: b.units[i].cell = Vector2i(0, 7 + i)
	var z := b._nuovo(Zombie.Tipo.VAGANTE, Vector2i(20, 4)); z.meta = Vector2i(0, 10); b.current_team = 1; b._refresh_sight(); var cpu := CpuOndate.new(1); var fermo := 0
	for giro in 40:
		z.start_turn(); z.meta = Vector2i(0, 10); var da := z.cell; var ora := 0; var rotti := 0
		while z.ap > 0 and ora < 6:
			ora += 1; b.current_team = 1; var a := cpu._verso(b, z)
			if a.is_empty() or b.apply(a).is_empty(): break
			rotti += 1
		if z.cell == da and rotti == 0: fermo += 1
		if (z.cell - z.meta).length() <= 1.5: break
	ok("un morto lontanissimo arriva, senza piantarsi", fermo == 0 and z.cell.x < 4)
