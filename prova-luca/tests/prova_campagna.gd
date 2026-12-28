extends SceneTree
## La campagna zombie: blocchi scritti bene, mercato, roba che passa da una mappa all'altra, ondate e boss, e una tappa giocata dal computer.

var no := 0
func ok(si: bool, cosa: String) -> void:
	if not si: no += 1; print("FALLITA: ", cosa)


func _init() -> void:
	var t0 := Time.get_ticks_msec()
	for b in Campagna.BLOCCHI:
		ok(b.tappe.size() == 3, "tre mappe nel blocco")
		for t: Dictionary in b.tappe:
			ok(t.ondate.size() == Campagna.PER_MAPPA, "cinque ondate in " + t.nome)
			for o: Dictionary in t.ondate: ok(o.has("boss") == (o.get("grado", 0) > 0), "chi ha un boss ha un grado, " + t.nome); ok(o.lati in [1, 2, 3, 4] and o.mandate > 0, "ondata scritta bene")
	ok(Campagna.blocco("via_di_casa").tappe[2].ondate[4].grado == 4, "alla quindicesima c'e l'ultimo boss")

	# --- il mercato
	var v := Campagna.nuovo("via_di_casa", Battle.SQUAD, 7); for s: Dictionary in v.squadra: s.soldi = 100; s.morti = 6
	ok(Campagna.podio(v).size() == 5, "a pari merito sono tutti sul podio"); ok(Campagna.compra(v, 0, "mira") and v.squadra[0].soldi == 100 - Campagna.DOTI.mira.costo and v.squadra[1].soldi == 100, "il mirino si compra, coi soldi suoi")
	ok(not Campagna.compra(v, 0, "mira") and not Campagna.compra(v, 0, "azione"), "una carta forte a testa a ogni mercato")
	ok(Campagna.compra(v, 1, "mira") and Campagna.compra(v, 4, "azione") and Campagna.forti_rimaste(v) == 0 and not Campagna.compra(v, 2, "danno"), "tre carte forti in tutto, anche a pari merito")
	ok(Campagna.compra(v, 2, "scudo") and Campagna.compra(v, 2, "vita") and v.squadra[2].scudo == 2 and Campagna.perche_no(v, 2, "scudo") != "", "gli altri due comprano la roba base")
	v.squadra[3].soldi = 0; ok(not Campagna.compra(v, 3, "vita"), "senza soldi non si compra"); v.squadra[3].soldi = 100
	var w := Campagna.nuovo("via_di_casa", Battle.SQUAD, 7); for i in 5: w.squadra[i].soldi = 100; w.squadra[i].morti = [9, 2, 7, 3, 5][i]
	ok(Campagna.podio(w) == ([0, 2, 4] as Array[int]) and not Campagna.compra(w, 1, "mira") and Campagna.compra(w, 4, "mira") and Campagna.compra(w, 1, "scudo"), "chi ha ucciso poco niente carta forte")
	w.squadra[3].morti = 5; ok(Campagna.podio(w).size() == 4, "chi pareggia col terzo sta sul podio"); Campagna.avanti(w); ok(Campagna.forti_rimaste(w) == 3, "al mercato dopo ce ne sono altre tre")
	var banco := Campagna.in_vendita(v); ok(banco.size() == Campagna.CARTE_IN_VENDITA and banco == Campagna.in_vendita(v), "il banco non cambia da solo")
	ok(Campagna.compra(v, 1, "carta_%d" % banco[0]) and banco[0] not in Campagna.in_vendita(v), "una carta venduta sparisce dal banco")
	ok(not Campagna.compra(v, 1, "carta_999") and not Campagna.compra(v, 9, "benda") and not Campagna.compra(v, 0, "boh"), "le cose che non ci sono non si vendono")
	ok(Campagna.perche_no(v, 2, "colpi") != "", "niente colpi a chi non ha armi")

	# --- entra: i potenziamenti contano
	var m := MappaSupermercatoZombie.new(); m.build_rules(); v = Campagna.nuovo("via_di_casa", Battle.SQUAD, 7); for d in Campagna.DOTI: v.squadra[0].doti[d] = Campagna.DOTI[d].valore
	var b := BattagliaCampagna.parti(m, m.tavola(m.board), v); var a := b.units[0] as UnitaCarte
	ok(a.max_hp == UnitaCarte.VITA[a.role] + 2 and a.hp == a.max_hp, "piu vita"); ok(a.ap == Unit.MAX_AP + 1, "un'azione in piu, dal primo turno")
	var senza := UnitaCarte.new(9, 0, a.role, a.cell); senza.armamento = a.armamento; ok(a.passo() == senza.passo() + 1, "un passo in piu")
	var doti := a.doti; var con := {}; var prima := {}; var z: UnitaZombie = null
	for c: Vector2i in Carte.area(a.cell, a.gittata(), b.board):   # abbastanza lontano da non essere gia al massimo
		if not b.board.is_walkable(c) or b._is_occupied(c): continue
		z = b._nuovo(Zombie.Tipo.VAGANTE, c); b._refresh_sight(); a.doti = {}; prima = b.preview_shot(a, z); a.doti = doti; con = b.preview_shot(a, z)
		if not prima.is_empty() and prima.chance <= 75: break
		z.hp = 0; prima = {}
	ok(not prima.is_empty() and con.chance == prima.chance + 20 and con.damage == prima.damage + 1, "mira e danno"); z.hp = 0

	# --- esce: chi e salvo tiene, chi e caduto no
	b.bende[1] = 3; b.units[1].mano.append(Carte.Id.GRANATA); b.salvi.append(1); b._vita_fuori[1] = 2; b.soldi[1] = 33; b.morti[1] = 4
	var dopo := b.esce(); ok(dopo.squadra[1].soldi == 33 and dopo.squadra[1].morti == 4 and dopo.squadra[1].bende == 3 and Carte.Id.GRANATA in dopo.squadra[1].mano and dopo.squadra[1].vita == 2, "chi esce si porta dietro tutto")
	ok(dopo.squadra[0].get("caduto", false) and dopo.squadra[0].doti.size() == Campagna.DOTI.size() and not dopo.squadra[0].has("armi"), "chi cade tiene solo i potenziamenti")
	Campagna.avanti(dopo); var copia: Dictionary = str_to_var(var_to_str(dopo)); ok(copia == dopo, "il viaggio si salva"); var c := BattagliaCampagna.parti(m, m.tavola(m.board), copia)
	ok(c.bende[1] == 3 and c.units[1].hp == 2 and Carte.Id.GRANATA in c.units[1].mano and c.soldi[1] == 33 and c.morti[1] == 0, "nella mappa dopo ha la sua roba")
	ok(c.units[0].hp == ceili(c.units[0].max_hp / 2.0), "chi era caduto riparte a meta vita")

	# --- una tappa intera, giocata dal computer
	for tappa in 3:
		if Time.get_ticks_msec() - t0 > 60000: break
		var q := Campagna.nuovo("via_di_casa", Battle.SQUAD, 3 + tappa); q.tappa = tappa; var sua := Campagna.mappa(q); sua.build_rules(); var g := BattagliaCampagna.parti(sua, sua.call("tavola", sua.board), q); var ai := [CpuSuperstite.new(), CpuColosso.new(3)]; var k := 0; var vista := 0; var incassi := 0
		while not g.is_over and k < 4000:
			k += 1; var ev := g.apply(ai[g.current_team].choose(g)); if ev.is_empty(): ok(false, "mossa rifiutata"); break
			for e in ev:
				if e.type == "wave": vista = e.contata; ok(e.contata == tappa * 5 + e.numero, "le ondate si contano su tutto il blocco")
				if e.type == "soldi": incassi += e.piu
				if e.type == "boss": var capo := g.units[e.unit] as UnitaZombie; ok(capo.max_hp in Campagna.tappa(q).ondate[g.ondata - 1].boss.map(func(x: Array) -> int: return x[1]), "il boss ha la vita sua")
		ok(g.is_over and incassi == g.soldi.values().reduce(func(x: int, y: int) -> int: return x + y, 0), "la tappa finisce e i conti tornano"); print("tappa %d: ondata %d, pulite %d, soldi %s, morti %s, salvi %d, round %d, vinta %s" % [tappa, vista, g.pulite, g.soldi.values(), g.morti.values(), g.salvi.size(), g.round_number, g.winner == 0]); sua.free()
	m.free(); print("PROVA CAMPAGNA: ", "OK" if no == 0 else "%d ERRORI" % no); quit(no)
