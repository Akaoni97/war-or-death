extends SceneTree
## Il Colosso (Luca, 28/12/2026): nove caselle, muri che cadono, tre mutanti che crescono e volano. Regole: BattagliaColosso.

const T := Zombie.Tipo
var fatte := 0
func ok(cosa: String, si: bool) -> void:
	fatte += 1
	if not si: printerr("ERRORE: ", cosa)


func nuova(seme: int) -> BattagliaCampagna:
	var v := Campagna.nuovo("via_di_casa", Battle.SQUAD, seme); v.tappa = 2; var m := MappaSupermercatoZombie.new(); m.build_rules(); var b := BattagliaCampagna.parti(m, m.call("tavola", m.board), v); m.free(); return b


## Il Colosso in campo, da solo, con la squadra dove dico io.
func col_boss(seme: int, dove: Vector2i, soldati: Array) -> BattagliaCampagna:
	var b := nuova(seme); Presa.spenta = true
	for u in b.units.slice(5): u.hp = 0
	b.units.resize(5); b.corpi.clear(); b.dormono.clear(); b.fase = BattagliaOndate.Fase.ORDA; b.ondata = 5; b.in_arrivo.clear(); b._capi_ora = 0; b._capi.assign([])
	for i in 5: b.units[i].cell = soldati[i]
	var z := b._nuovo(T.COLOSSO, dove); z.tasche = {}; var ev: Array[Dictionary] = []; b._abbatte_tutto(z, Colosso.corpo(dove), ev); b._svetta(z); z.verso = Vector2i.RIGHT; b._rimpiazza(z, ev); b._refresh_sight(); return b


func dei_morti(b: BattagliaCampagna, testa: Cpu) -> Array[Dictionary]:
	var tutto: Array[Dictionary] = []
	if b.current_team == 0: tutto.append_array(b.apply({type = "end_turn"}))
	var k := 0
	while b.current_team == 1 and not b.is_over and k < 300: k += 1; tutto.append_array(b.apply(testa.choose(b)))
	return tutto


func _init() -> void:
	var lontani := [Vector2i(18, 8), Vector2i(18, 9), Vector2i(17, 8), Vector2i(17, 9), Vector2i(18, 10)]
	# il corpo
	var b := col_boss(3, Vector2i(6, 9), lontani); var z := b.colosso()
	ok("c'e, coi tre bozzi", z != null and b.attaccati().size() == 3 and b.attaccati().all(func(x: UnitaZombie) -> bool: return x.hp == Colosso.BOZZO_VITA and not x.maturo))
	ok("occupa nove caselle", Colosso.corpo(Vector2i(6, 9)).all(func(c: Vector2i) -> bool: return b._is_occupied(c)) and not b._is_occupied(Vector2i(8, 9)))
	ok("ognuno al suo posto, uno davanti e due dietro", b.attaccati().map(func(x: Unit) -> Vector2i: return x.cell) == [Vector2i(7, 9), Vector2i(5, 8), Vector2i(5, 10)])
	ok("i bozzi non contano fra i rimasti", b.rimasti() == 1)
	ok("niente lo ripara", not b.board.is_covered(Vector2i(6, 8), Vector2i(12, 8)))
	# il ciclo di Luca: bozzo, mutante, lancio
	var testa := CpuColosso.new(1); var ev := dei_morti(b, testa)
	ok("un turno: i bozzi sono mutanti, con due di vita", b.attaccati().size() == 3 and b.attaccati().all(func(x: UnitaZombie) -> bool: return x.maturo and x.hp == Colosso.MUTANTE_VITA) and ev.any(func(e: Dictionary) -> bool: return e.type == "colosso_nasce"))
	ok("e ancora nessun lancio", not ev.any(func(e: Dictionary) -> bool: return e.type == "colosso_lancia"))
	ok("ha fatto un passo, uno solo", ev.filter(func(e: Dictionary) -> bool: return e.type == "step" and e.unit == z.id).size() == 1 and (z.cell - Vector2i(6, 9)).length_squared() == 1)
	ok("gli attaccati si muovono con lui", b.attaccati().all(func(x: UnitaZombie) -> bool: return x.cell == Colosso.posto(z.cell, z.verso, x.attacco)))
	z.cell = Vector2i(9, 9); b._svetta(z); for x in b.attaccati(): x.cell = Colosso.posto(z.cell, z.verso, x.attacco)
	ev = dei_morti(b, testa); var lanci := ev.filter(func(e: Dictionary) -> bool: return e.type == "colosso_lancia")
	ok("due turni: ne tira due, uno resta", lanci.size() == 2 and b.a_terra_mutanti() == 2 and b.attaccati().filter(func(x: UnitaZombie) -> bool: return x.maturo).size() == 1)
	ok("al posto dei due spuntano bozzi nuovi", b.attaccati().size() == 3)
	ok("cadono accanto a chi mirava, su una casella buona", lanci.all(func(e: Dictionary) -> bool: return b.board.is_walkable(e.to)))
	# chi resta cambia
	var restano := {}
	for s in 24:
		var q := col_boss(s, Vector2i(9, 9), lontani); var r: Array[Dictionary] = []; for x in q.attaccati(): x.maturo = true
		q._giro = 1; q._rng.seed = s * 77 + 1; q._ciclo(q.colosso(), r); for x in q.attaccati(): if x.maturo: restano[x.attacco] = true
	ok("quello che resta attaccato e a caso", restano.size() == 3)
	# si spara ai bozzi
	b = col_boss(5, Vector2i(9, 9), [Vector2i(11, 9), Vector2i(18, 9), Vector2i(17, 8), Vector2i(17, 9), Vector2i(18, 10)]); z = b.colosso(); var u := b.units[0] as UnitaCarte; u.verso = Vector2i.LEFT; u.attorno = true; b._refresh_sight()
	var davanti: UnitaZombie = b.attaccati()[0]; ok("il bozzo davanti si vede e si mira", not b.preview_shot(u, davanti).is_empty()); ok("lui pure", not b.preview_shot(u, z).is_empty() and b.preview_shot(u, z).damage >= 2)
	var prima := b.abbattuti; davanti.hp = 0; var e2: Array[Dictionary] = []; b._muoiono([davanti], e2)
	ok("un bozzo scoppiato non si conta e non si fruga", b.abbattuti == prima and b.corpi.is_empty() and z.is_alive())
	for x in b.attaccati(): x.maturo = true
	b._giro = 1; var e3: Array[Dictionary] = []; b._ciclo(z, e3); ok("uno in meno, un lancio in meno", e3.filter(func(e: Dictionary) -> bool: return e.type == "colosso_lancia").size() == 1 and b.attaccati().size() == 3)
	# troppi a terra
	b = col_boss(6, Vector2i(9, 9), lontani); z = b.colosso()
	for c in [Vector2i(14, 1), Vector2i(15, 1), Vector2i(16, 1), Vector2i(17, 1)]: b._nuovo(T.MOZZATO, c)
	for x in b.attaccati(): x.maturo = true
	b._giro = 1; e3 = []; b._ciclo(z, e3); ok("quattro a terra bastano: se li tiene", not e3.any(func(e: Dictionary) -> bool: return e.type == "colosso_lancia") and b.attaccati().all(func(x: UnitaZombie) -> bool: return x.maturo))
	# sfonda
	b = col_boss(7, Vector2i(2, 5), lontani); z = b.colosso(); b.current_team = 1; z.start_turn(); ok("fuori, davanti alla vetrina", b.board.has_wall(Vector2i(3, 5), Vector2i(4, 5)))
	ev = b.apply({type = "incede", unit = z.id, to = Vector2i(3, 5)}); ok("butta giu il muro e passa", not ev.is_empty() and z.cell == Vector2i(3, 5) and not b.board.has_wall(Vector2i(3, 5), Vector2i(4, 5)) and ev.any(func(e: Dictionary) -> bool: return e.type == "colosso_sfonda") and z.ap == 0)
	ok("le sue caselle sono libere", Colosso.corpo(z.cell).all(func(c: Vector2i) -> bool: return b.board.is_walkable(c)))
	# la manata
	b = col_boss(8, Vector2i(9, 9), [Vector2i(7, 9), Vector2i(18, 9), Vector2i(17, 8), Vector2i(17, 9), Vector2i(18, 10)]); z = b.colosso(); b.current_team = 1; z.start_turn(); u = b.units[0]; u.max_hp = 9; u.hp = 9
	ok("chi gli e accanto e a portata, gli altri no", b.a_portata(z).size() == 1); ev = b.apply({type = "schianto", unit = z.id, target = 0})
	ok("tre danni, e lo sposta", u.hp + u.scudo == 6 and u.cell == Vector2i(6, 9)); ok("una volta a turno", b.apply({type = "schianto", unit = z.id, target = 0}).is_empty())
	# coltello
	b = col_boss(9, Vector2i(9, 9), [Vector2i(11, 9), Vector2i(18, 9), Vector2i(17, 8), Vector2i(17, 9), Vector2i(18, 10)]); z = b.colosso(); u = b.units[0]; u.verso = Vector2i.LEFT; u.attorno = true; b.current_team = 0; u.start_turn(); b._refresh_sight()
	ok("lo si accoltella dal bordo", z in b.accoltellabili(u)); ok("nessuno gli cammina dentro", not b.reachable(u).keys().any(func(c: Vector2i) -> bool: return c in Colosso.corpo(z.cell)))
	# una granata sul fianco
	var vita := z.hp; b._esplode(Vector2i(11, 10)); ok("la granata di striscio lo prende una volta", z.hp == vita - Carte.GRANATA_DANNO)
	# muore, e con lui quelli che ha addosso
	z.hp = 0; e2 = []; b._muoiono([z], e2); ok("muore, coi suoi", b.attaccati().is_empty() and b.colosso() == null and b.rimasti() == 0 and not b._is_occupied(Vector2i(9, 9)))
	# arriva da solo, nell'ondata sua
	for s in 6:
		b = nuova(20 + s); for x in b.living(1): x.hp = 0
		b.ondata = 4; b._capi.clear(); e2 = []; b._comincia(e2); b._fanne_entrare(99, e2); z = b.colosso()
		ok("arriva con 16 di vita e tre bozzi (seme %d)" % s, z != null and z.hp == 16 and b.attaccati().size() == 3 and b.attaccati().all(func(x: UnitaZombie) -> bool: return x.hp == 1) and Colosso.corpo(z.cell).all(func(c: Vector2i) -> bool: return b.board.is_walkable(c)))
		ok("un boss solo", b.living(1).filter(func(x: UnitaZombie) -> bool: return x.boss()).size() == 1)
		var k := 0
		while k < 8 and not b.is_over: k += 1; for x in b.living(0): x.hp = x.max_hp
		k = 0
		while k < 10 and not b.is_over: k += 1; var qui := z.cell; ev = dei_morti(b, CpuColosso.new(s)); if z.is_alive() and z.cell == qui and b.living(0).size() > 0 and not ev.any(func(e: Dictionary) -> bool: return e.type == "colosso_schianto"): ok("non si pianta mai (seme %d)" % s, b.a_portata(z).size() > 0 or b.living(0).any(func(x: Unit) -> bool: return b.tocca(z, x.cell)) or ev.is_empty())
	print("prove del Colosso: ", fatte); Presa.spenta = false; quit()
