extends SceneTree
## godot --headless --path . -s res://tests/prova_munizioni.gd
## I colpi contati (BattagliaMunizioni, Munizioni): fucile in mano e pochi colpi, pistola senza fine, casse, cambio, ARMA SPECIALE, computer, zombie.
var bad := 0
const CHI := [Unit.Role.ASSAULT, Unit.Role.MEDIC, Unit.Role.HEAVY, Unit.Role.SNIPER, Unit.Role.ENGINEER]
const CASSA := Vector2i(6, 5)
const FERMO := Vector2i(5, 5)
const P := preload("res://partita/partita_carte.gd")


func ok(n: String, v: bool) -> void:
	print("OK      " if v else "ERRORE  ", n)
	if not v: bad += 1


## Campo aperto, chi non serve sta chiuso oltre il muro.
func campo(posti := {0: FERMO, 5: Vector2i(9, 5)}, sd := 7, pool: Array[String] = []) -> BattagliaVetri:
	var tav := TavolaCarte.new(Vector2i(30, 24)); var us: Array[Unit] = []
	for x in 30: tav.add_wall(Vector2i(x, 11), Vector2i(x, 12))
	for y in range(12, 24): tav.add_wall(Vector2i(14, y), Vector2i(15, y))
	tav.add_crate(CASSA)
	for id in Battle.IN_SQUADRA * 2: us.append(UnitaCarte.new(id, id / 5, CHI[id % 5], posti.get(id, Vector2i(2 + id % 5 * 2 + id / 5 * 16, 20))))
	for u: UnitaCarte in us: u.verso = Vector2i.RIGHT if u.team == 0 else Vector2i.LEFT; u.hp = 60; u.max_hp = 60
	var b := BattagliaVetri.new(tav, us, sd, 0, [CASSA]); b.trovabili = pool; b.ferri = 0
	for u: UnitaCarte in b.units: u.mano.clear()
	return b


func un(b: Battle, i: int) -> UnitaCarte: return b.units[i] as UnitaCarte
func uno(ev: Array[Dictionary], t: String) -> Dictionary:
	for e in ev: if e.type == t: return e
	return {}
func giro(b: Battle) -> void: b.apply({type = "end_turn"}); b.apply({type = "end_turn"})
func spara(b: Battle) -> Array[Dictionary]: return b.apply({type = "shoot", unit = 0, target = 5})
func cerca(b: Battle) -> Array[Dictionary]: return b.apply({type = "search", unit = 0, to = CASSA})
func prendi(b: Battle, q := "") -> Array[Dictionary]: return b.apply({type = "scambia", unit = 0} if q == "" else {type = "scambia", unit = 0, quale = q})


func _init() -> void: _inizio(); _consumo(); _tiri(); _casse(); _cambio(); _trovate(); _speciale(); _numeri(); _computer(); _zombie(); print("ERRORI ", bad); quit(bad)


func _inizio() -> void:
	var b := campo(); ok("tutti col fucile in mano e %d colpi" % Munizioni.FUCILE, b.units.all(func(u: UnitaCarte) -> bool: return u is UnitaCane or (u.caricatore == Munizioni.FUCILE and not u.in_pugno and Munizioni.lunga(u.arma_nome()))))
	un(b, 0).armamento = "cinghiale"; un(b, 1).armamento = "falena"; b.in_fondina(); var u := un(b, 0)
	ok("chi ha scelto una pistola comincia lo stesso col fucile, e la sua sta nella fondina", u.arma_nome() == "mastino" and u.pistola == "cinghiale" and un(b, 1).arma_nome() == "falena")
	prendi(b, "fondina"); ok("e quando la tira fuori ha i numeri del roster", u.imbracciata() == Armeria.ARMI.cinghiale and u.gittata() == 5)


func _consumo() -> void:
	var b := campo(); var u := un(b, 0); var ev: Array[Dictionary] = []
	for i in Munizioni.FUCILE: ev = spara(b); ok("tiro %d: ne restano %d" % [i + 1, u.caricatore], not uno(ev, "shot").is_empty() and u.caricatore == Munizioni.FUCILE - 1 - i); if i < Munizioni.FUCILE - 1: giro(b)
	ok("finiti: tira fuori la pistola da solo", u.in_pugno and uno(ev, "a_secco").get("unit") == 0 and u.imbracciata().nome == Munizioni.SERVIZIO.nome and u.gittata() == Munizioni.SERVIZIO.gittata)
	var sparati := 0
	for i in 12: giro(b); sparati += int(not uno(spara(b), "shot").is_empty())
	ok("e quella non finisce mai", sparati == 12 and u.caricatore == 0 and u.in_pugno)
	ok("il fucile vuoto non si riprende", b.prendibili(u).is_empty() and prendi(b).is_empty())


## Ogni modo di sparare ne toglie uno.
func _tiri() -> void:
	var b := campo(); b.apply({type = "suppress", unit = 0, target = 5}); ok("soppressione", un(b, 0).caricatore == Munizioni.FUCILE - 1)
	b = campo(); b.board.barili[Vector2i(8, 4)] = true; b.board.add_crate(Vector2i(8, 4)); var ev := b.apply({type = "barrel", unit = 0, to = Vector2i(8, 4)}); ok("barile", not uno(ev, "barrel").is_empty() and un(b, 0).caricatore == Munizioni.FUCILE - 1)
	b = campo({0: FERMO, 5: Vector2i(16, 5)}); b.apply({type = "guard", unit = 0}); ok("mettersi di guardia non costa colpi", un(b, 0).caricatore == Munizioni.FUCILE); b.apply({type = "end_turn"})
	ev = []
	for x in [13, 10]: ev.append_array(b.apply({type = "move", unit = 5, to = Vector2i(x, 5)}))
	var g := uno(ev, "shot"); ok("il tiro di guardia si", g.get("guardia", false) and g.unit == 0 and un(b, 0).caricatore == Munizioni.FUCILE - 1)
	b = campo(); b.torrette[Vector2i(8, 4)] = {team = 1, colpi = 4}; b.board.add_crate(Vector2i(8, 4)); ev = b.apply({type = "turret_shot", unit = 0, to = Vector2i(8, 4)}); ok("torretta", not uno(ev, "turret_shot").is_empty() and un(b, 0).caricatore == Munizioni.FUCILE - 1)
	b = campo({0: FERMO, 5: Vector2i(6, 6)}); b.apply({type = "knife", unit = 0, target = 5}); ok("il coltello no", un(b, 0).caricatore == Munizioni.FUCILE)
	b = campo(); var prima := un(b, 0).caricatore; b.apply({type = "shoot", unit = 0, target = 7}); ok("un tiro che non si puo fare non costa niente", un(b, 0).caricatore == prima)


func _casse() -> void:
	var b := campo(); var u := un(b, 0); var ev := cerca(b); var e := uno(ev, "colpi")
	ok("una cassa: la carta e %d colpi" % Munizioni.CASSA, u.mano.size() == 1 and e.get("amount") == Munizioni.CASSA and u.caricatore == Munizioni.FUCILE + Munizioni.CASSA and u.ap == 1)
	ok("quanti ne ha trovati lo sa solo la sua squadra", e.seen_by == [0])
	b = campo(); u = un(b, 0); b.rifornimenti[CASSA] = Carte.Id.MIRA; cerca(b); ok("un rifornimento: %d" % Munizioni.RICCA, u.caricatore == mini(Munizioni.MASSIMO, Munizioni.FUCILE + Munizioni.RICCA))
	b = campo(); u = un(b, 0); u.caricatore = Munizioni.MASSIMO - 1; cerca(b); ok("mai piu di %d" % Munizioni.MASSIMO, u.caricatore == Munizioni.MASSIMO)
	b = campo(); u = un(b, 0); u.mano.assign([0, 0, 0]); ev = cerca(b); ok("a mano piena si apre lo stesso, per i colpi", u.mano.size() == 3 and u.caricatore == Munizioni.FUCILE + Munizioni.CASSA and u.ap == 1 and not b.casse[CASSA])
	b = campo(); u = un(b, 0); u.mano.assign([0, 0, 0]); u.caricatore = Munizioni.MASSIMO; ok("a mano piena e colpi pieni no", b.casse_vicine(u).is_empty() and cerca(b).is_empty())
	b = campo(); u = un(b, 0); u.caricatore = 0; u.in_pugno = true; cerca(b); ok("chi era a secco riprende in mano il fucile", not u.in_pugno and u.caricatore == Munizioni.CASSA)
	b = campo(); u = un(b, 0); prendi(b, "fondina"); cerca(b); ok("chi teneva la pistola per scelta la tiene", u.in_pugno and u.caricatore == Munizioni.FUCILE + Munizioni.CASSA)


func _cambio() -> void:
	var b := campo(); var u := un(b, 0); var passi := b.reachable(u).size(); var ev := prendi(b)
	ok("N: dal fucile alla pistola, gratis", ev.size() == 1 and ev[0].type == "scambio" and u.in_pugno and u.ap == Unit.MAX_AP and ev[0].quale == Munizioni.PISTOLA)
	ok("il fucile pesa anche sulla schiena: stessi passi", b.reachable(u).size() == passi and b.addosso(u) == "mastino")
	spara(b); ok("con la pistola in mano i colpi restano", u.caricatore == Munizioni.FUCILE); prendi(b); ok("N ancora: di nuovo il fucile, quante volte si vuole", not u.in_pugno and not prendi(b).is_empty() and b.addosso(u) == "mastino")
	ok("richieste storte", prendi(b, "altra").is_empty() and prendi(b, "boh").is_empty() and b.apply({type = "scambia", unit = 0, quale = 3}).is_empty() and b.apply({type = "scambia"}).is_empty() and b.apply({type = "scambia", unit = 5}).is_empty())
	b = campo(); u = un(b, 0); u.altra = "volpe"; ok("due fucili: N li passa tutti e poi la pistola", b.prendibili(u) == (["altra", "fondina"] as Array[String])); prendi(b)
	ok("stessi colpi per tutti e due", u.arma_nome() == "volpe" and u.altra == "mastino" and u.caricatore == Munizioni.FUCILE and u.scambiato); prendi(b); ok("poi la pistola", u.in_pugno); prendi(b); ok("da un fucile all'altro una volta per turno", u.arma_nome() == "volpe" and b.prendibili(u) == (["fondina"] as Array[String]))


func _trovate() -> void:
	var b := campo(); var u := un(b, 0); u.in_pugno = true; u.caricatore = 0; var ev := b._da_arma(u, "volpe", CASSA)
	ok("un fucile trovato: in mano, coi suoi %d colpi" % Munizioni.FUCILE, u.arma_nome() == "volpe" and u.altra == "mastino" and u.caricatore == Munizioni.FUCILE and not u.in_pugno and uno(ev, "colpi").amount == Munizioni.FUCILE)
	b = campo(); u = un(b, 0); ev = b._da_arma(u, "tasso", CASSA); ok("una pistola trovata: nella fondina", u.pistola == "tasso" and u.arma_nome() == "mastino" and u.altra == "" and ev[0].fondina)
	var tutte: Array[String] = ["grillo", "tasso", "volpe", "mastino"]; b.trovabili = tutte; ok("con una pistola migliore non ne trova altre", b.armi_per(u) == (["volpe"] as Array[String]))
	var n := 0; var tot := 0
	for sd in 120:
		b = campo({0: FERMO}, sd, ["volpe"] as Array[String]); u = un(b, 0); if not uno(cerca(b), "arma_trovata").is_empty(): n += 1; tot += int(u.caricatore == mini(Munizioni.MASSIMO, 2 * Munizioni.FUCILE))
	ok("dalla cassa: i colpi del fucile, non anche quelli della cassa (%d)" % n, n > 20 and tot == n)


func _speciale() -> void:
	var b := campo(); var u := un(b, 0); u.arma = 1; ok("l'ARMA SPECIALE ha i suoi colpi", b.prendibili(u).is_empty() and not uno(spara(b), "shot").is_empty() and u.arma == 0 and u.caricatore == Munizioni.FUCILE); giro(b)
	spara(b); ok("finita quella, contano quelli del fucile", u.caricatore == Munizioni.FUCILE - 1)
	b = campo(); u = un(b, 0); u.caricatore = 0; u.in_pugno = true; u.arma = 2; ok("a secco, ma con lei in mano, spara lei", u.imbracciata().nome == "ARMA SPECIALE")


## La pistola di servizio deve restare un ripiego: sicura a due passi, peggio di ogni fucile di serie da lontano.
func _numeri() -> void:
	var t := TavolaCarte.new(Vector2i(20, 20)); var p := Munizioni.pistola(""); var peggio := true; var da := Vector2i(2, 5)
	for r: int in Armeria.DI_SERIE:
		if r == Unit.Role.DOG: continue
		var a: Dictionary = Armeria.ARMI[Armeria.DI_SERIE[r]]
		for d in [3, 4]: peggio = peggio and Tiro.percento(t, da, da + Vector2i(d, 0), p, p.gittata) < Tiro.percento(t, da, da + Vector2i(d, 0), a, a.gittata)
	ok("a due passi prende al %d%%, da 3 caselle in su peggio dei fucili di serie" % Tiro.percento(t, da, da + Vector2i(2, 0), p, p.gittata), peggio and Tiro.percento(t, da, da + Vector2i(2, 0), p, p.gittata) >= 90)
	ok("il GRILLO del roster non e cambiato", Armeria.ARMI.grillo.mira == 80 and Armeria.ARMI.grillo.gittata == 5)


func _computer() -> void:
	var m := MappaUffici.new(); m.build_rules(); var q := {fucile = 0, pistola = 0, secco = 0, colpi = 0, storte = 0, finite = 0}
	for sd in 4:
		seed(sd); var b := P.crea(TavolaCarte.da(m.board), sd, m.partenze, m.casse_carte); var ai := [P.crea_cpu(0, m.pattuglia), P.crea_cpu(1, m.pattuglia)]; var di_fila := 0
		for k in 2500:
			if b.is_over: break
			var a: Dictionary = ai[b.current_team].choose(b); di_fila = di_fila + 1 if a.type == "scambia" else 0; var pugno: bool = a.type == "shoot" and un(b, a.unit).in_pugno; var ev := b.apply(a)
			if ev.is_empty() or di_fila > Battle.IN_SQUADRA * 2: q.storte += 1; break
			if a.type == "shoot": q["pistola" if pugno else "fucile"] += 1
			q.secco += int(not uno(ev, "a_secco").is_empty()); q.colpi += int(not uno(ev, "colpi").is_empty())
			if b.units.any(func(u: UnitaCarte) -> bool: return u.caricatore < 0 or u.caricatore > Munizioni.MASSIMO): q.storte += 1
		q.finite += int(b.is_over)
	ok("il computer usa tutte e due le armi, resta a secco e trova colpi %s" % q, q.storte == 0 and q.finite == 4 and q.fucile > q.pistola and q.pistola > 0 and q.secco > 0 and q.colpi > 0); m.free()


func _zombie() -> void:
	ok("zombie: 4, 5 o 6 colpi secondo il ruolo", Libreria.ELENCO.all(func(v: Dictionary) -> bool: return Munizioni.ZOMBIE.has(v.ruolo) and Munizioni.ZOMBIE[v.ruolo] in [4, 5, 6]))
	var m := MappaUffici.new(); m.build_rules(); var bene := 0; var viste := 0
	for sd in 12:
		var b := BattagliaMana.crea(m, TavolaCarte.da(m.board), sd, Battle.SQUAD)
		if not b.living(0).all(func(u: UnitaCarte) -> bool: return b.carica(u) == 99 and not Munizioni.lunga(u.arma_nome())): bad += 1; print("ERRORE  zombie: non parte con la pistola")
		var u := un(b, sd % Battle.IN_SQUADRA); var ev: Array[Dictionary] = []; b._arma_da_fuoco(u, 9, u.cell, ev)
		if b.armi[u.id].is_empty(): continue
		viste += 1; bene += int(b.armi[u.id][0].colpi == Munizioni.in_zombie(u.role) and b.carica(u) == 99)
	ok("si parte con la pistola, e l'arma trovata ha i colpi di chi la prende (%d)" % viste, viste > 4 and bene == viste); m.free()
