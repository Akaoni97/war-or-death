extends SceneTree
## godot --headless --path . -s res://tests/prova_carte.gd
## BOZZA carte: ogni carta fa quello che dice, poi 40 partite CPU contro CPU.
var bad := 0
var NUOVE: int = Carte.pescabili().reduce(func(n: int, id: int) -> int: return n + Carte.ELENCO[id].copie, 0)   # quelle di BattagliaPotenziata
var P: GDScript
var m: Mappa

func ok(n: String, v: bool) -> void:
	print("OK      " if v else "ERRORE  ", n)
	if not v: bad += 1

## Blu 1 (assalto) in (9, 8), rosso 6 (assalto) in (11, 7); gli altri restano alle partenze.
func scontro() -> BattagliaCarte:
	var b: BattagliaCarte = P.crea(TavolaCarte.da(m.board), 7); b.units[1].cell = Vector2i(9, 8); b.units[6].cell = Vector2i(11, 7); b._refresh_sight(); return b

func gioca(b: BattagliaCarte, u: int, id: int, to: Vector2i) -> Array[Dictionary]:
	(b.units[u] as UnitaCarte).mano = [id] as Array[int]; return b.apply({type = "card", unit = u, card = 0, to = to})

func passa(b: BattagliaCarte, n: int) -> void: for i in n: b.apply({type = "end_turn"})

func _init() -> void:
	P = load("res://partita/partita_carte.gd"); m = Mappa.new(); m.build_rules(); _regole(); _partite(); print("ERRORI ", bad); m.free(); quit(bad)

func _regole() -> void:
	var b := scontro(); var a := b.units[1] as UnitaCarte; var n := b.units[6] as UnitaCarte; var I := Carte.Id
	ok("1 carta per operatore e 2 al Cecchino, mazzo da %d" % (30 + NUOVE), b.units.all(func(u): return u.mano.size() == (2 if u.role == Unit.Role.SNIPER else 1)) and b.mazzi[0].size() == 30 + NUOVE - Battle.IN_SQUADRA - 1)
	ok("vita per ruolo e 3 di scudo al pesante", (b.units.slice(0, 5) + [UnitaCarte.new(0, 0, Unit.Role.SCOUT, Vector2i.ZERO)]).map(func(u): return [u.role, u.hp, u.scudo]) == [[1, 7, 0], [0, 6, 0], [4, 6, 0], [2, 7, 3], [3, 5, 0], [5, 5, 0]])
	passa(b, 10); ok("a turno non si pesca", b.in_mano(0) == Battle.IN_SQUADRA + 1 and b.in_mano(1) == Battle.IN_SQUADRA + 1)
	var diario_versioni := FileAccess.get_file_as_string("res://VERSIONI.md")
	var prima_versione := diario_versioni.find("## v")
	ok("versione uguale a VERSIONI.md", prima_versione >= 0 and diario_versioni.substr(prima_versione).begins_with("## " + Carte.VERSIONE + " "))
	_casse(); _rifornimenti(); _medico()
	b = scontro(); a = b.units[1]; n = b.units[6]; var base := b.preview_shot(a, n)
	gioca(b, 1, I.MIRA, a.cell); ok("mira: %d%% -> +15, non costa azioni, carta tolta" % base.chance, b.preview_shot(a, n).chance == base.chance + Carte.MIRA_PIU and a.ap == 2 and a.mano.is_empty())
	b.apply({type = "shoot", unit = 1, target = 6}); ok("la mira vale un tiro solo", not a.mira)
	b = scontro(); a = b.units[1]; n = b.units[6]; n.giubbotto = 12; ok("giubbotto: danno 1", b.preview_shot(a, n).damage == 1); gioca(b, 1, I.PERFORANTE, a.cell); ok("perforante: danno 2, gratis", b.preview_shot(a, n).damage == 2 and a.ap == 2)
	b = scontro(); a = b.units[1]; n = b.units[6]; var prima := b.reachable(a).size(); gioca(b, 1, I.SCATTO, a.cell); ok("scatto gratis e piu caselle", a.ap == 2 and b.reachable(a).size() > prima)
	b.apply({type = "move", unit = 1, to = b.reachable(a).keys()[-1]}); ok("lo scatto finisce col movimento", a.scatto == 0 and a.ap == 1)
	b = scontro(); a = b.units[1]; gioca(b, 1, I.PIASTRA, a.cell); var d := a.subisci(3); ok("piastra: assorbe 2, il resto va alla vita", d == {vita = 1, scudo = 2} and a.hp == 5)
	b = scontro(); a = b.units[1]; ok("kit rifiutato a vita piena", gioca(b, 1, I.KIT, a.cell).is_empty()); a.hp = 5; gioca(b, 1, I.KIT, a.cell); ok("kit non supera il massimo", a.hp == 6)
	b = scontro(); a = b.units[1]; n = b.units[6]; var noto := b.tiro_noto(a, n); n.giubbotto = 12; ok("giubbotto nemico: il tiro previsto non lo rivela", b.tiro_noto(a, n) == noto and b.preview_shot(a, n).damage == 1)
	b = scontro(); b.units[7].cell = Vector2i(11, 8); b._refresh_sight(); for x: UnitaCarte in b.units: x.mano.clear()
	var senza: Dictionary = P.crea_cpu(0).choose(b)
	for k in 9: if senza.type == "scambia": b.apply(senza); senza = P.crea_cpu(0).choose(b)   # prima, se vuole, tira fuori la pistola
	ok("la prova ha un bersaglio e un'alternativa", senza.type == "shoot" and b.visible_enemies(0).size() >= 2)
	b.get_unit(senza.get("target", 6)).giubbotto = 12; ok("il computer non sa chi ha il giubbotto: sceglie uguale", P.crea_cpu(0).choose(b) == senza)
	b = scontro(); a = b.units[1]; a.mano = [I.GIUBBOTTO] as Array[int]; ok("indossarlo lo vede solo la propria squadra", b.apply({type = "card", unit = 1, card = 0, to = a.cell})[0].seen_by == [0])
	b = scontro(); a = b.units[1]; gioca(b, 1, I.GIUBBOTTO, a.cell); passa(b, 11); ok("giubbotto attivo per 6 round", a.giubbotto == 1); passa(b, 1); ok("poi finisce", a.giubbotto == 0)
	b = scontro(); a = b.units[1]; n = b.units[6]; n.hp = 2; gioca(b, 1, I.GRANATA, n.cell); ok("granata uccide, nessuna carta in regalo", not n.is_alive() and a.mano.is_empty() and a.hp == 6); ok("chi cade lascia le sue carte a terra", n.mano.is_empty() and b.scarti[1].is_empty() and b.zaini[n.cell].size() == 1)
	b = scontro(); a = b.units[1]; gioca(b, 1, I.GRANATA, a.cell); ok("granata colpisce anche gli amici", a.hp == 4)
	b = scontro(); a = b.units[1]; ok("granata oltre 5 caselle rifiutata", gioca(b, 1, I.GRANATA, a.cell + Vector2i(6, 0)).is_empty() and a.ap == 2 and a.mano.size() == 1)
	b = scontro(); a = b.units[1]; n = b.units[6]; gioca(b, 1, I.FUMOGENO, n.cell); ok("fumo: non ci si vede piu, nei due sensi", b.visible_enemies(0).is_empty() and not b.board.has_line_of_sight(a.cell, n.cell) and not b.board.has_line_of_sight(n.cell, a.cell))
	passa(b, 3); ok("fumo ancora li", not b.visible_enemies(0).has(n)); passa(b, 1); ok("dopo 2 round sparisce", b.visible_enemies(0).has(n))
	b = scontro(); var g := b.units[2] as UnitaCarte; g.cell = Vector2i(9, 7); b._refresh_sight(); gioca(b, 2, I.FUMOGENO, Vector2i(11, 7)); passa(b, 7); ok("fumo del Genio ancora li dopo 3 round", (b.board as TavolaCarte).fumo.size() == 9); passa(b, 1); ok("e dopo 4 sparisce", (b.board as TavolaCarte).fumo.is_empty())
	b = P.crea(TavolaCarte.da(m.board), 7); ok("alla partenza nessuno in vista", b.visible_enemies(0).is_empty()); gioca(b, 1, I.DRONE, Vector2i(21, 8)); ok("drone scopre i nemici", b.visible_enemies(0).size() >= 3); passa(b, 1); ok("solo per quel turno", b.visible_enemies(0).is_empty())
	ok("carta altrui o inesistente rifiutata", b.apply({type = "card", unit = 1, card = 0, to = Vector2i(1, 7)}).is_empty() and b.apply({type = "card", unit = 6, card = 9, to = Vector2i(1, 7)}).is_empty())
	b = scontro(); b.units[6].hp = 1; b.units[1].hp = 1; for u in b.units: if u.id != 1 and u.id != 6: u.hp = 0
	b.units[6].cell = Vector2i(10, 8); b._refresh_sight(); gioca(b, 1, I.GRANATA, Vector2i(10, 8)); ok("granata che ammazza tutti: pareggio", b.is_over and b.winner == Battle.NONE)

func _casse() -> void:
	for c in Carte.CASSE: ok("cassa %s: e un oggetto e ci si arriva" % c, m.board.is_crate(c) and Board.DIRS.any(func(d): return m.board.is_walkable(c + d) and not m.board.has_wall(c, c + d)))
	var b: BattagliaCarte = P.crea(TavolaCarte.da(m.board), 7); var c := Vector2i(12, 9); var a := b.units[1] as UnitaCarte
	ok("da lontano non si cerca", b.apply({type = "search", unit = 1, to = c}).is_empty() and a.ap == 2)
	a.cell = Vector2i(11, 9); b.apply({type = "search", unit = 1, to = c}); ok("cassa: 1 azione, 1 carta a chi la apre", a.ap == 1 and a.mano.size() == 2 and b.in_mano(0) == Battle.IN_SQUADRA + 2)
	ok("la seconda volta e vuota", b.apply({type = "search", unit = 1, to = c}).is_empty() and b.vuote_note[0].has(c)); ok("il nemico non lo sa finche non la vede", not b.vuote_note[1].has(c))
	a.cell = Vector2i(12, 11); a.mano = [0, 0, 0] as Array[int]; a.caricatore = Munizioni.MASSIMO; ok("mano e colpi pieni: non si cerca", b.apply({type = "search", unit = 1, to = Vector2i(12, 12)}).is_empty())

## Le regole senza il bottino contato del DeathMatch (BattagliaDeathmatch): li i rifornimenti a tempo ci sono ancora.
func _di_base(sd: int) -> BattagliaCarte:
	var us: Array[Unit] = []
	for id in Battle.IN_SQUADRA * 2: us.append(UnitaCarte.new(id, Battle.lato(id), Battle.SQUAD[Battle.posto(id)], P.START[Battle.lato(id)][Battle.posto(id)]))
	Vista.schiera(us); return BattagliaVetri.new(TavolaCarte.da(m.board), us, sd)

func _rifornimenti() -> void:
	var dm: BattagliaCarte = P.crea(TavolaCarte.da(m.board), 3); passa(dm, 22); ok("nel DeathMatch non arrivano piu", dm.rifornimenti.is_empty() and dm.round_number == 12)
	var luoghi := {}
	for sd in 60:
		var b := _di_base(sd); passa(b, 9); if not b.rifornimenti.is_empty(): ok("niente rifornimenti prima del round 6", false)
		var ev := b.apply({type = "end_turn"}); var c: Array = b.rifornimenti.keys(); var via := [[], []]
		for u in b.units: via[u.team].append(u.cell)
		if not (b.round_number == 6 and c.size() == 2 and ev.any(func(e): return e.type == "supply" and e.seen_by == [0, 1])): ok("2 casse al round 6 (seme %d)" % sd, false); continue
		for x: Vector2i in c:
			luoghi[x] = true
			var d := via.map(func(v): return Cpu.distances(b.board, Array(v, TYPE_VECTOR2I, "", null)).keys().size())
			if d[0] != d[1]: ok("la mappa resta tutta collegata", false)
			if not b.board.is_crate(x) or b.rifornimenti[x] not in Carte.RIFORNIMENTO_CARTE: ok("cassa solida con equipaggiamento", false)
		if sd == 0:
			var a := b.units[1] as UnitaCarte; a.cell = c[0] + Vector2i.LEFT; b._refresh_sight(); b.apply({type = "search", unit = 1, to = c[0]}); ok("dentro c'e il suo equipaggiamento", a.mano.size() == 2 and a.mano[1] == b.rifornimenti[c[0]] and a.ap == 1)
			ok("vuota resta sulla mappa e non si riapre", b.board.is_crate(c[0]) and b.apply({type = "search", unit = 1, to = c[0]}).is_empty())
			passa(b, 10); ok("altre 2 al round 11", b.round_number == 11 and b.rifornimenti.size() == 4)
	ok("rifornimenti: 60 partite, %d posti diversi" % luoghi.size(), luoghi.size() >= 6)

func _medico() -> void:
	var b := scontro(); var med := b.units[0] as UnitaCarte; var a := b.units[1] as UnitaCarte; med.cell = Vector2i(8, 6)
	ok("niente dardo a chi e sano", b.apply({type = "dart", unit = 0, target = 1}).is_empty()); a.hp = 1
	b.apply({type = "dart", unit = 0, target = 1}); ok("dardo da lontano: +2, ne restano 2", a.hp == 3 and med.dardi == 2 and med.ap == 1)
	ok("solo il medico ha i dardi", b.apply({type = "dart", unit = 2, target = 1}).is_empty())
	b.apply({type = "dart", unit = 0, target = 1}); passa(b, 2); a.hp = 1; b.apply({type = "dart", unit = 0, target = 1}); ok("dopo 3 dardi basta", med.dardi == 0 and b.apply({type = "dart", unit = 0, target = 1}).is_empty())
	# ucciso nel turno nemico: restano 2 turni della sua squadra
	for turni in [0, 1, 2]:
		b = scontro(); med = b.units[0]; a = b.units[1]; passa(b, 1); a.hp = 1
		for k in 40: b.units[6].ap = 2; b.units[6].has_shot = false; b.apply({type = "shoot", unit = 6, target = 1}); if not a.is_alive(): break
		passa(b, 1 + turni * 2); med.cell = Vector2i(8, 8); b._refresh_sight(); var fatto := not b.apply({type = "revive", unit = 0, target = 1}).is_empty()
		if turni < 2: ok("rianimato al turno %d con 3 vita, fermo fino al prossimo" % (turni + 1), fatto and a.hp == 3 and a.ap == 0)
		else: ok("al terzo turno e tardi", not fatto and not a.is_alive())
	b = scontro(); med = b.units[0]; a = b.units[1]; a.hp = 0; b._cade(a); med.cell = Vector2i(8, 8); b.units[2].cell = a.cell; ok("corpo coperto da un altro: non si rianima", b.apply({type = "revive", unit = 0, target = 1}).is_empty())
	b.units[2].cell = Vector2i(3, 10); ok("il medico non ci cammina sopra", not b.reachable(med).has(a.cell)); med.hp = 0; b._cade(med); ok("morto il medico non si salva piu nessuno", b.a_terra(0).is_empty())

func _partite() -> void:
	var wins := {-1: 0, 0: 0, 1: 0}; var rounds: Array[int] = []; var usate := {}; var lenta := 0; var extra := {speciali = 0, search = 0, dart = 0, revive = 0, guard = 0, suppress = 0, barrel = 0, disarm = 0, force = 0, bandage = 0, loot = 0}
	for id in Carte.ELENCO: usate[Carte.ELENCO[id].nome] = 0
	for g in 40:
		var b: BattagliaPotenziata = P.crea(TavolaCarte.da(m.board), g); var ai := [P.crea_cpu(0), P.crea_cpu(1)]; var n := 0; var aperti := 0
		b.sparsa = 0; var inizio := b.in_mano(0) + b.in_mano(1) + b.mazzi[0].size() + b.mazzi[1].size()   # la roba sparsa delle casse non viene dai mazzi
		while not b.is_over and n < 6000:
			n += 1; var t0 := Time.get_ticks_usec(); var a: Dictionary = ai[b.current_team].choose(b); lenta = maxi(lenta, Time.get_ticks_usec() - t0)
			if a.type == "card": usate[Carte.ELENCO[b.units[a.unit].mano[a.card]].nome] += 1
			if extra.has(a.type): extra[a.type] += 1
			if a.type == "ricarica": extra.speciali += 1
			var ev := b.apply(a); if ev.is_empty(): ok("azione CPU valida %s" % a, false); break
			if a.type in ["search", "ricarica"]: aperti += ev.filter(func(e: Dictionary) -> bool: return e.type == "drew" and not e.get("mangiata", false)).size()   # le carte di queste casse sono in piu, non vengono dai mazzi (CasseDM)
			var a_terra := 0
			for z: Array in b.zaini.values(): a_terra += z.size()
			if b.in_mano(0) + b.in_mano(1) + b.mazzi[0].size() + b.mazzi[1].size() + b.scarti[0].size() + b.scarti[1].size() + a_terra != inizio + aperti: ok("nessuna carta persa: partita %d, mossa %d, %s, da %d a %d" % [g, n, a, inizio + aperti, b.in_mano(0) + b.in_mano(1) + b.mazzi[0].size() + b.mazzi[1].size() + b.scarti[0].size() + b.scarti[1].size() + a_terra], false); break
		if not b.is_over: ok("partita %d finisce" % g, false)
		wins[b.winner] += 1; rounds.append(b.round_number)
	rounds.sort(); print("40 partite | vittorie %s | round: min %d, medio %.1f, max %d | scelta CPU piu lenta %.0f ms\ncarte giocate %s\naltre azioni %s" % [wins, rounds[0], rounds.reduce(func(x, y): return x + y) / 40.0, rounds[-1], lenta / 1000.0, usate, extra])
