extends SceneTree
## godot --headless --path . -s res://tests/prova_scorte.gd
## Quanta roba porta ognuno (Scorte): si comincia con quella giusta, nessuno passa il suo massimo, e casse e rifornimenti la danno a chi serve.
const P := preload("res://partita/partita_carte.gd")
const R := Unit.Role
const I := Carte.Id
const CASSA := Vector2i(6, 5)
const CASA := [R.SNIPER, R.GRENADIER, R.MEDIC, R.BREACHER, R.ASSAULT]
var bad := 0


func ok(n: String, v: bool) -> void: bad += int(not v); print("OK      " if v else "ERRORE  ", n)
func di(ev: Array, t: String) -> Array: return ev.filter(func(e: Dictionary) -> bool: return e.type == t)
func un(b: Battle, i: int) -> UnitaCarte: return b.units[i] as UnitaCarte


## Una cassa sola in campo aperto, e `chi` accanto. Gli altri oltre il muro.
func campo(chi: int, genere := "", sd := 7) -> BattagliaVetri:
	var tav := TavolaCarte.new(Vector2i(30, 24)); var us: Array[Unit] = []; for x in 30: tav.add_wall(Vector2i(x, 11), Vector2i(x, 12))
	tav.add_crate(CASSA); for id in 10: us.append(UnitaCarte.new(id, id / 5, CASA[id % 5], Vector2i(5, 5) if id == chi else Vector2i(2 + id % 5 * 2 + id / 5 * 16, 20)))
	return BattagliaVetri.new(tav, us, sd, 0, [CASSA], {casse = {CASSA: genere} if genere != "" else {}, bende = [], nascosti = [], motivi = {}})


func _init() -> void: await process_frame; _inizio(); _mani(); _casse(); _tasche(); _partite(); print("PROVA SCORTE: ", "OK" if bad == 0 else "ERRORI %d" % bad); quit(bad)


func _inizio() -> void:
	var dote := true; var conta := true
	for sd in 40:
		var b := campo(0, "", sd); dote = dote and un(b, 0).mano.has(I.PERFORANTE) and un(b, 5).mano.has(I.PERFORANTE)
		for t in 2: conta = conta and b.mazzi[t].count(I.PERFORANTE) + b.living(t).reduce(func(n: int, u: UnitaCarte) -> int: return n + u.mano.count(I.PERFORANTE), 0) == Carte.COPIE
	ok("DeathMatch: ogni Cecchino comincia con un Perforante", dote); ok("che viene dal mazzo, non dal nulla", conta)
	var b := campo(0); ok("il Granatiere con 3 granate, su %d" % Lanciagranate.MASSIMO, un(b, 1).colpi == ([1, 1, 1] as Array[int]) and Lanciagranate.MASSIMO == 5)
	var m := MappaSupermercatoZombie.new(); m.build_rules(); var z := BattagliaMana.crea(m, m.tavola(m.board), 3, CASA); m.free()
	ok("zombie: 5 perforanti al Cecchino, al massimo 7", z.cariche[0] == 5 and z.massime(un(z, 0)) == 7); ok("3 granate al Granatiere, al massimo 5", z.cariche[1] == 3 and z.massime(un(z, 1)) == 5)
	ok("1 benda a testa, 3 al Medico", z.living(0).all(func(u: Unit) -> bool: return z.bende[u.id] == (3 if u.role == R.MEDIC else 1)))


func _mani() -> void:
	var b := campo(4); var u := un(b, 4); u.mano.assign([I.PERFORANTE]); b.mazzi[0] = [I.SCATTO, I.PERFORANTE, I.PERFORANTE]
	ok("chi ha gia il suo Perforante pesca la carta dopo", b._pesca(u)[0].id == I.SCATTO and b.mazzi[0].size() == 2); ok("e se nel mazzo c'e solo quello, niente", b._pesca(u).is_empty() and b.mazzi[0].size() == 2)
	un(b, 0).mano.assign([I.PERFORANTE]); b._pesca(un(b, 0)); b._pesca(un(b, 0)); ok("il Cecchino ne tiene 3", un(b, 0).mano.count(I.PERFORANTE) == 3)
	ok("due granate solo ad Assalto e Granatiere", Scorte.carte(I.GRANATA, R.ASSAULT) == 2 and Scorte.carte(I.GRANATA, R.GRENADIER) == 2 and Scorte.carte(I.GRANATA, R.MEDIC) == 1 and Scorte.carte(I.KIT, R.MEDIC) == Carte.MANO_MASSIMA)
	b = campo(4); u = un(b, 4); u.mano.assign([I.PERFORANTE]); b.rifornimenti[CASSA] = I.PERFORANTE; b.casse[CASSA] = true; b.apply({type = "search", unit = 4, to = CASSA}); ok("nel rifornimento, al posto del doppione, una piastra", u.mano == ([I.PERFORANTE, I.PIASTRA] as Array[int]))


## Quante volte su 200 quella cassa da la roba del mestiere.
func volte(chi: int, genere: String, prova: Callable) -> int:
	var n := 0
	for sd in 200: var b := campo(chi, genere, sd); un(b, chi).mano.clear(); n += int(prova.call(b.apply({type = "search", unit = chi, to = CASSA})))
	return n


func _casse() -> void:
	var granata := func(ev: Array) -> bool: return di(ev, "colpo").size() == 1
	var scorta := func(ev: Array) -> bool: return di(ev, "scorta").size() == 1
	var a := volte(1, "", granata); var c := volte(2, "", scorta); var d := volte(3, "", scorta); ok("cassa qualunque: granata %d, dardo %d, C4 %d volte su 200" % [a, c, d], [a, c, d].all(func(n: int) -> bool: return n > 35 and n < 85))
	ok("nell'armeria sempre", volte(1, Punti.ARMERIA, granata) == 200 and volte(3, Punti.ARMERIA, scorta) == 200); ok("all'Assalto niente", volte(4, Punti.ARMERIA, scorta) + volte(4, Punti.ARMERIA, granata) == 0)
	var b := campo(1, Punti.ARMERIA); un(b, 1).colpi.assign([2, 2, 1]); ok("a tasche piene niente", di(b.apply({type = "search", unit = 1, to = CASSA}), "colpo").is_empty() and un(b, 1).colpi == ([2, 2, 1] as Array[int]))
	b = campo(3, Punti.ARMERIA); b.apply({type = "search", unit = 3, to = CASSA}); ok("la C4 trovata si puo usare", b.cariche_di(un(b, 3)) == Cariche.QUANTE + 1 and Cariche.QUANTE + 1 == Cariche.MASSIMO)
	b = campo(3); b.speciale = CASSA; var ev := b.apply({type = "ricarica", unit = 3, to = CASSA}); ok("la cassa speciale serve anche al Guastatore", [3, "C4"] in ev[0].chi and b.cariche_di(un(b, 3)) == 3)


func _tasche() -> void:
	var m := MappaSupermercatoZombie.new(); m.build_rules(); var b := BattagliaMana.crea(m, m.tavola(m.board), 3, CASA); m.free(); var u := un(b, 0); var ev: Array[Dictionary] = []
	for x in b.living(0): b.bende[x.id] = 0
	b._prende(u, "benda", 4, u.cell, ev); ok("la quarta benda va a un compagno", b.bende[0] == 3 and b.bende.values().reduce(func(a: int, n: int) -> int: return a + n) == 4 and di(ev, "found_item").size() == 2)
	for x in b.living(0): b.bende[x.id] = Scorte.medicine(x.role)
	var prima := b.colpi[0]; ev = []; b._prende(u, "benda", 1, u.cell, ev); ok("tutti pieni: un colpo, non il vuoto", b.bende[0] == 3 and b.bende[2] == 5 and ev.size() == 1 and ev[0].cosa == "colpi" and b.colpi[0] == prima + 1)
	u.cell = Vector2i(5, 5); un(b, 2).cell = Vector2i(5, 6); u.ap = 2; ok("a chi e pieno non se ne passano", un(b, 2) not in b.passabili(u, "benda")); b.bende[2] = 4; ok("al Medico la quinta si", un(b, 2) in b.passabili(u, "benda") or not b._accanto(u.cell, un(b, 2).cell))
	for x in b.living(0): b.cariche[x.id] = 0
	ev = []; b._trova(u, Bottino.MILITARE, u.cell, ev); ok("cassa militare: oltre all'arma una carica", b.cariche[0] == Mana.NELLE_MILITARI and di(ev, "found_item").size() >= 2)


## Partite intere: nessuno passa mai il suo massimo, e nessuna mossa e rifiutata.
func _partite() -> void:
	var m := Mappa.new(); m.build_rules(); var bene := true; var finite := 0; var granate := 0
	for sd in 6:
		var b := P.crea(TavolaCarte.da(m.board), sd, m.partenze, m.casse_carte if not m.casse_carte.is_empty() else Carte.CASSE, [CASA, CASA], Punti.di(m)); var c := [P.crea_cpu(sd), P.crea_cpu(sd + 1)]; c[0].team = 0; var k := 0
		while not b.is_over and k < 3000:
			k += 1; var a: Dictionary = c[b.current_team].choose(b)
			if b.apply(a).is_empty(): bene = false; print("rifiutata ", a); break
			granate += int(a.type == "lancia")
			for u: UnitaCarte in b.units: bene = bene and u.colpi[0] + u.colpi[1] + u.colpi[2] <= Lanciagranate.MASSIMO and u.dardi <= Scorte.DARDI_MASSIMI and (b as BattagliaVarchi).cariche_di(u) <= Cariche.MASSIMO and Scorte.CARTE.keys().all(func(id: int) -> bool: return u.mano.count(id) <= Scorte.carte(id, u.role))
		finite += int(b.is_over)
	m.free(); ok("sei partite del computer, sempre entro i massimi (%d granate sparate)" % granate, bene and finite == 6 and granate > 0)
