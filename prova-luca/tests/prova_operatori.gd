extends SceneTree
## godot --headless --path . -s res://tests/prova_operatori.gd
## Operatori nuovi: Cinofilo col cane robot, Granatiere, Ombra, Comandante, carta COLPO SPECIALE, cassa speciale, computer.
var bad := 0
const DX := Vector2i.RIGHT
const SX := Vector2i.LEFT
const K := 0      # Cinofilo blu
const G := 1      # Granatiere blu
const CK := 10    # cane blu
const CR := 11    # cane rosso
const CON := [Unit.Role.HANDLER, Unit.Role.GRENADIER, Unit.Role.MEDIC, Unit.Role.ASSAULT, Unit.Role.SCOUT]
const ALTRI := [Unit.Role.SHADOW, Unit.Role.COMMANDER, Unit.Role.MEDIC, Unit.Role.ASSAULT, Unit.Role.SCOUT]
const VECCHI := [Unit.Role.ASSAULT, Unit.Role.MEDIC, Unit.Role.HEAVY, Unit.Role.SNIPER, Unit.Role.ENGINEER]
const P := preload("res://partita/partita_carte.gd")

func ok(n: String, v: bool) -> void:
	print("OK      " if v else "ERRORE  ", n)
	if not v: bad += 1

## Campo aperto; chi non serve sta chiuso oltre il muro, ognuno dalla sua parte.
func campo(posti: Dictionary, sd := 7, versi := {}, chi := CON) -> BattagliaOperatori:
	var tav := TavolaCarte.new(Vector2i(30, 24)); var us: Array[Unit] = []
	for x in 30: tav.add_wall(Vector2i(x, 11), Vector2i(x, 12))
	for y in range(12, 24): tav.add_wall(Vector2i(14, y), Vector2i(15, y))
	for id in Battle.IN_SQUADRA * 2: us.append(UnitaCarte.new(id, id / 5, chi[id % 5], posti.get(id, Vector2i(2 + id % 5 * 2 + id / 5 * 16, 20))))
	for u: UnitaCarte in us: u.verso = versi.get(u.id, DX if u.team == 0 else SX)
	var b := BattagliaOperatori.new(tav, us, sd, 0, [])
	for u: UnitaCarte in b.units: u.mano.clear()
	return b

func un(b: Battle, i: int) -> UnitaCarte: return b.units[i] as UnitaCarte
func tipi(ev: Array[Dictionary]) -> Array: return ev.map(func(e: Dictionary) -> String: return e.type)
func uno(ev: Array[Dictionary], t: String) -> Dictionary:
	for e in ev: if e.type == t: return e
	return {}
func passa(b: Battle) -> Array[Dictionary]: return b.apply({type = "end_turn"})
func cane(b: Battle, to: Vector2i, chi := K) -> Array[Dictionary]: return b.apply({type = "cane", unit = chi, to = to})
func spara(b: Battle, to: Vector2i, tipo: int, chi := G) -> Array[Dictionary]: return b.apply({type = "lancia", unit = chi, to = to, tipo = tipo})

func _init() -> void: _numeri(); _mette(); _morde(); _fine(); _lancia(); _carta(); _cassa(); _ombra(); _comando(); _computer(CON); _computer(ALTRI); print("ERRORI ", bad); quit(bad)

func _numeri() -> void:
	var b := campo({}); var c := b.cane(0)
	ok("i cani ci sono, spenti", b.units.size() == 12 and c.id == CK and c.team == 0 and b.cane(1).id == CR and not c.is_alive() and not b.cane(1).is_alive())
	ok("numeri: 10 blu, 11 rosso", Battle.lato(10) == 0 and Battle.lato(11) == 1)
	ok("vita 6, 6 e 4; passo 3, 3 e 5", un(b, K).max_hp == 6 and un(b, G).max_hp == 6 and c.max_hp == 4 and Unit.MOVE[c.role] == 5)
	var us: Array[Unit] = []; for id in 10: us.append(UnitaCarte.new(id, id / 5, VECCHI[id % 5], Vector2i(2 + id % 5 * 2 + id / 5 * 16, 20)))
	var v := BattagliaOperatori.new(TavolaCarte.new(Vector2i(30, 24)), us, 7, 0, [])
	ok("senza Cinofilo non ci sono cani e i numeri sono quelli di prima", v.units.size() == 10 and v.cane(0) == null and Battle.lato(10) == 1 and not Carte.Id.COLPO in v.mazzi[0])
	ok("la squadra sola col cane ha perso, non vince lui", b.living(0).size() == 5 and b.total_hp(0) == 6 + 6 + 7 + 6 + 5)

func _mette() -> void:
	var b := campo({K: Vector2i(5, 5)}); var u := un(b, K)
	ok("solo accanto e solo il Cinofilo", cane(b, Vector2i(8, 5)).is_empty() and cane(b, Vector2i(6, 5), G).is_empty() and u.ap == 2)
	var ev := cane(b, Vector2i(6, 5)); var c := b.cane(0)
	ok("acceso: 1 azione, 4 di vita, li", ev[0].type == "cane" and ev[0].chi == CK and u.ap == 1 and c.hp == 4 and c.cell == Vector2i(6, 5) and c.ap == 0)
	ok("uno alla volta", cane(b, Vector2i(5, 6)).is_empty())
	ok("non si comanda", b.apply({type = "move", unit = CK, to = Vector2i(7, 5)}).is_empty())
	ok("non pesca carte", c.mano.is_empty()); passa(b); passa(b); ok("e non ne pesca dopo", c.mano.is_empty() and c.ap == 0)
	un(b, K).cell = Vector2i(15, 5); passa(b); ok("senza prede torna dal padrone", c.cell.x > 9)
	b._cade(c); c.hp = 0; ok("distrutto: non subito", c.a_terra == 0 and b.cane_dal[0] == b.round_number + Cane.TORNA)
	passa(b); ok("distrutto: aspetta", b.posti_cane(un(b, K)).is_empty())
	while b.round_number < b.cane_dal[0]: passa(b)
	if b.current_team == 1: passa(b)
	ok("poi si rimette a terra", not b.posti_cane(un(b, K)).is_empty())

func _morde() -> void:
	var presi := 0; var tolti := {}; var fermi := 0
	for sd in 60:
		var b := campo({K: Vector2i(5, 5), 8: Vector2i(10, 5)}, sd); cane(b, Vector2i(6, 5)); var ev := passa(b); var m := uno(ev, "morso")
		if m.is_empty(): fermi += 1; continue
		if m.hit: presi += 1; tolti[m.damage] = true
	ok("va dalla preda e morde nello stesso turno (%d no)" % fermi, fermi == 0)
	ok("75 su cento (%d su 60), 2 danni" % presi, presi > 34 and presi < 56 and tolti.keys() == [2])
	var b := campo({K: Vector2i(5, 5), 8: Vector2i(9, 5), 7: Vector2i(10, 8)}); cane(b, Vector2i(6, 5)); b.apply({type = "shoot", unit = K, target = 7}); var m := uno(passa(b), "morso")
	ok("morde quello a cui ha sparato il Cinofilo", m.get("target") == 7)
	b = campo({K: Vector2i(5, 5), 8: Vector2i(8, 5)}); cane(b, Vector2i(6, 5)); un(b, CK).soppresso = true; b.cane(0).stordito = true
	ok("stordito non si muove", uno(passa(b), "morso").is_empty())
	b = campo({K: Vector2i(5, 5), 8: Vector2i(9, 5)}); cane(b, Vector2i(6, 5)); passa(b); var hp := un(b, CK).hp; var ev: Array[Dictionary] = b.apply({type = "shoot", unit = 8, target = CK})
	ok("gli si spara come a un altro", not ev.is_empty() and ev[0].target == CK and (un(b, CK).hp < hp or not ev[0].hit))
	b = campo({K: Vector2i(5, 5), 2: Vector2i(6, 6)}); cane(b, Vector2i(6, 5)); un(b, CK).hp = 1
	ok("il Medico non lo cura", not un(b, CK) in b.medicabili(un(b, 2)) and not un(b, CK) in b.curabili(un(b, 2)))

func _fine() -> void:
	var b := campo({K: Vector2i(5, 5), 8: Vector2i(8, 5)}); cane(b, Vector2i(6, 5))
	for i in [1, 2, 3, 4]: un(b, i).hp = 0
	passa(b); un(b, K).hp = 1; un(b, 8).ap = 2; var ev: Array[Dictionary] = []; var x := un(b, K); x.hp = 0; b._muoiono([x], ev)
	ok("resta solo il cane: finita, vincono gli altri", b.is_over and b.winner == 1 and not b.cane(0).is_alive())

func _lancia() -> void:
	var b := campo({G: Vector2i(5, 5), 5: Vector2i(10, 5), 6: Vector2i(11, 5)}); var g := un(b, G)
	ok("un colpo per tipo", Array(g.colpi) == [1, 1, 1])
	ok("fino a 7, solo lui, solo tipi veri", spara(b, Vector2i(13, 5), 0).is_empty() and spara(b, Vector2i(10, 5), 0, K).is_empty() and spara(b, Vector2i(10, 5), 3).is_empty() and spara(b, Vector2i(5, 5), 0).is_empty() and g.ap == 2)
	var ev := spara(b, Vector2i(10, 5), Lanciagranate.Colpo.ESPLOSIVO)
	ok("esplosivo: 2 danni a tutti e due", ev[0].type == "lancia" and "boom" in tipi(ev) and un(b, 5).hp == 4 and un(b, 6).hp == 4 and g.colpi[0] == 0 and g.ap == 1 and g.has_shot)
	ok("al posto del tiro", b.apply({type = "shoot", unit = G, target = 5}).is_empty() and spara(b, Vector2i(10, 5), 1).is_empty())
	b = campo({G: Vector2i(5, 5), 5: Vector2i(10, 5)}); spara(b, Vector2i(10, 5), Lanciagranate.Colpo.INCENDIARIO)
	ok("incendiario: fuoco in 3x3", (b.board as TavolaCarte).fuoco.size() == 9); passa(b); ok("e brucia chi ci sta", un(b, 5).hp < 6)
	b = campo({G: Vector2i(5, 5), 5: Vector2i(10, 5), 6: Vector2i(11, 6)}); ev = spara(b, Vector2i(10, 5), Lanciagranate.Colpo.STORDENTE)
	ok("stordente: nessun danno", un(b, 5).hp == 6 and uno(ev, "stordito").chi == [5, 6]); passa(b); ok("un'azione in meno", un(b, 5).ap == 1 and un(b, 6).ap == 1 and un(b, 7).ap == 2)
	b = campo({G: Vector2i(5, 9)}); ok("oltre il muro no", spara(b, Vector2i(5, 13), 0).is_empty())

func _carta() -> void:
	var b := campo({}); var n := b.mazzi[0].count(Carte.Id.COLPO)
	ok("%d carte nel mazzo di chi ha il Granatiere" % Lanciagranate.CARTE_NEL_MAZZO, n <= Lanciagranate.CARTE_NEL_MAZZO and n > 0)
	var u := un(b, 2); u.mano.append(Carte.Id.COLPO); var ev := b.apply({type = "card", unit = 2, card = 0, to = u.cell})
	ok("la gioca chiunque, gratis, e il colpo va a lui", u.ap == 2 and u.mano.is_empty() and uno(ev, "colpo").unit == G and un(b, G).colpi.reduce(func(a: int, c: int) -> int: return a + c) == 4)
	un(b, G).colpi.fill(Lanciagranate.MASSIMO); u.mano.append(Carte.Id.COLPO); ok("pieno: non si gioca", b.apply({type = "card", unit = 2, card = 0, to = u.cell}).is_empty() and u.mano.size() == 1)
	un(b, G).colpi.fill(0); un(b, G).hp = 0; ok("senza Granatiere: non si gioca", b.apply({type = "card", unit = 2, card = 0, to = u.cell}).is_empty())

func _cassa() -> void:
	var m := Mappa.new(); m.build_rules(); var b := P.crea(TavolaCarte.da(m.board), 5, m.partenze, m.casse_carte if not m.casse_carte.is_empty() else Carte.CASSE, [CON, CON]) as BattagliaOperatori; m.free(); var ev: Array[Dictionary] = []
	while uno(ev, "cassa_speciale").is_empty() and b.round_number < 9: ev = passa(b)
	ok("arriva al round %d, alla pari" % CasseDM.ROUND, b.round_number == CasseDM.ROUND and b.speciale != b.NESSUNA and absi(b._posti[b.speciale]) <= 1)
	if b.current_team == 1: passa(b)   # cade nel turno di chi va secondo
	var u := un(b, 3); u.ap = 2
	for d: Vector2i in [DX, SX, Vector2i.UP, Vector2i.DOWN]:
		if b.board.is_walkable(b.speciale + d) and b._accanto(b.speciale + d, b.speciale): u.cell = b.speciale + d
	un(b, 2).dardi = 0; b.perse[0] = true; b.cane_dal[0] = 99; var dove := b.speciale
	ev = b.apply({type = "ricarica", unit = 3, to = dove}); var x := b.speciale
	ok("chi la apre ricarica tutti", uno(ev, "ricarica").get("chi", []).filter(func(q: Array) -> bool: return not q[1].ends_with(" COLPI")).size() == 4 and Array(un(b, G).colpi) == [2, 2, 1] and un(b, 2).dardi == Scorte.DARDI_CASSA and not b.perse[0] and b.cane_dal[0] == b.round_number)
	ok("vuota, e agli altri niente", x == b.NESSUNA and dove in b.speciali_vuote and Array(un(b, 6).colpi) == [1, 1, 1])   # quando arriva la prossima: prova_bottino_dm.gd

func via(b: Battle) -> Array[Dictionary]: return b.apply({type = "sparisce", unit = 0})
func ordine(b: Battle, a: int, chi := 1) -> Array[Dictionary]: return b.apply({type = "ordine", unit = chi, target = a})
func vista(b: Battle, id := 0) -> bool: return b.visible_enemies(1 - Battle.lato(id)).any(func(x: Unit) -> bool: return x.id == id)

## 0 e l'Ombra, 1 il Comandante. 8 l'Assalto rosso.
func _ombra() -> void:
	var b := campo({0: Vector2i(5, 5), 8: Vector2i(9, 5)}, 7, {}, ALTRI); var u := un(b, 0)
	ok("in vista, e solo lei sparisce", vista(b) and b.apply({type = "sparisce", unit = 1}).is_empty()); var ev := via(b)
	ok("sparisce: 1 azione, il nemico la perde", ev[0].type == "sparisce" and ev[0].seen_by == [0, 1] and u.ap == 1 and u.nascosto and not vista(b) and uno(ev, "lost").get("unit") == 0)
	ok("non due volte", via(b).is_empty()); passa(b); ok("nel turno del nemico non si vede e non le si spara", not vista(b) and b.apply({type = "shoot", unit = 8, target = 0}).is_empty())
	b.apply({type = "look", unit = 8}); ok("nemmeno guardandosi attorno", not vista(b)); ev = passa(b)
	ok("al suo turno si rivede", not u.nascosto and vista(b) and uno(ev, "riappare").perche == "turno" and tipi(ev).count("riappare") == 1)
	b = campo({0: Vector2i(5, 5), 8: Vector2i(9, 5)}, 7, {}, ALTRI); via(b); ok("si muove senza farsi vedere", not b.apply({type = "move", unit = 0, to = Vector2i(6, 6)}).is_empty() and not vista(b))
	var visti := []
	for nascosta in [false, true]:
		b = campo({0: Vector2i(8, 9), 8: Vector2i(9, 5)}, 7, {}, ALTRI); un(b, 8).guardia = true
		if nascosta: via(b)
		ev = b.apply({type = "move", unit = 0, to = Vector2i(7, 7)}); visti.append(uno(ev, "shot").get("unit", -1))
	ok("la guardia le spara solo se la vede %s" % [visti], visti == [8, -1])
	b = campo({0: Vector2i(5, 5), 8: Vector2i(7, 5)}, 7, {}, ALTRI); via(b); b.apply({type = "move", unit = 0, to = Vector2i(6, 5)}); ok("accanto la vedono, ma resta nascosta agli altri", vista(b) and un(b, 0).nascosto)
	b = campo({0: Vector2i(6, 5), 8: Vector2i(7, 5)}, 7, {}, ALTRI); ok("con un nemico accanto non sparisce", via(b).is_empty())
	b = campo({0: Vector2i(5, 5), 8: Vector2i(9, 5)}, 7, {}, ALTRI); via(b); ev = b.apply({type = "shoot", unit = 0, target = 8}); ok("se spara si scopre", not un(b, 0).nascosto and uno(ev, "riappare").perche == "attacco" and vista(b))
	for sd in 20:
		b = campo({0: Vector2i(5, 5), 8: Vector2i(9, 5)}, sd, {}, ALTRI); via(b)
		for i in [5, 6, 7, 9]: un(b, i).hp = 0
		un(b, 8).hp = 1; ev = b.apply({type = "shoot", unit = 0, target = 8})
		if b.is_over: break
	ok("si scopre anche se quel colpo chiude la partita", b.is_over and b.winner == 0 and not un(b, 0).nascosto and uno(ev, "riappare").get("perche") == "attacco")
	b = campo({0: Vector2i(5, 5), 8: Vector2i(9, 5)}, 7, {}, ALTRI); b.apply({type = "shoot", unit = 0, target = 8}); ok("chi ha gia attaccato non sparisce", via(b).is_empty() and un(b, 0).ap == 1)
	b = campo({0: Vector2i(5, 5), 8: Vector2i(9, 5)}, 7, {}, ALTRI); via(b); passa(b); un(b, 8).mano.append(Carte.Id.GRANATA); ev = b.apply({type = "card", unit = 8, card = 0, to = Vector2i(6, 5)})
	ok("una granata alla cieca la scopre", un(b, 0).hp < 5 and not un(b, 0).nascosto and uno(ev, "riappare").perche == "ferita")
	b = campo({0: Vector2i(5, 5), 8: Vector2i(9, 5)}, 7, {}, ALTRI); via(b); b._droni[1].append(Vector2i(5, 6)); b._refresh_sight(); ok("il drone la trova", vista(b))
	b = campo({0: Vector2i(5, 5), 8: Vector2i(9, 5)}, 7, {}, ALTRI); via(b); b.camere[1] = {cella = Vector2i(7, 7), verso = Vector2i(-1, -1)}; b._refresh_sight(); ok("la telecamera no", b.camera_vede(1, Vector2i(5, 5)) and not vista(b))
	b = campo({0: Vector2i(6, 5), 3: Vector2i(8, 5), 8: Vector2i(7, 5)}, 7, {8: DX}, ALTRI); var hp := un(b, 8).hp; b.apply({type = "knife", unit = 0, target = 8}); var suo := hp - un(b, 8).hp
	b = campo({0: Vector2i(6, 5), 3: Vector2i(8, 5), 8: Vector2i(7, 5)}, 7, {8: SX}, ALTRI); hp = un(b, 8).hp; b.apply({type = "knife", unit = 0, target = 8})
	ok("coltello: 3, alle spalle 4 (%d)" % suo, suo == Coltello.DANNO + Ombra.LAMA + Coltello.SORPRESA and hp - un(b, 8).hp == Coltello.DANNO + Ombra.LAMA and Coltello.pieno(un(b, 3), un(b, 8)) == Coltello.DANNO + Coltello.SORPRESA)

func _comando() -> void:
	var b := campo({1: Vector2i(5, 5), 3: Vector2i(7, 5), 4: Vector2i(5, 9), 8: Vector2i(10, 5)}, 7, {}, ALTRI); var u := un(b, 1); var x := un(b, 3)
	ok("solo vicini, solo compagni, non a se stesso", b.comandabili(u) == ([x] as Array[Unit]) and ordine(b, 1).is_empty() and ordine(b, 4).is_empty() and ordine(b, 8).is_empty() and ordine(b, 1, 3).is_empty())
	var verso := u.verso; u.verso = Vector2i(0, 1); var ev := ordine(b, 3); ok("un'azione in piu a lui, una in meno al Comandante", ev[0].type == "ordine" and x.ap == 3 and u.ap == 1); ok("e non si gira", u.verso == Vector2i(0, 1)); u.verso = verso
	ok("una volta per turno", ordine(b, 3).is_empty()); b.apply({type = "shoot", unit = 3, target = 8}); ok("ma spara una volta sola", x.ap == 2 and b.apply({type = "shoot", unit = 3, target = 8}).is_empty())
	passa(b); ok("le azioni avanzate non restano", un(b, 3).ap <= 2 or b.current_team == 1); passa(b); ok("il turno dopo si ricomincia", x.ap == 2 and not u.comandato and not ordine(b, 3).is_empty())
	x.ap = 0; b = campo({1: Vector2i(5, 5), 3: Vector2i(7, 5)}, 7, {}, ALTRI); un(b, 3).ap = 0; ordine(b, 3); ok("anche a chi ha finito", un(b, 3).ap == 1)

## Partite intere fra computer: devono finire, usare tutto, e restare pari.
func _computer(chi: Array) -> void:
	var usi := {}; var vince := [0, 0]; var rotti := 0; var lungo := 0
	for sd in 8:
		seed(sd); var m := Mappa.new(); m.build_rules(); var b := P.crea(TavolaCarte.da(m.board), sd, m.partenze, m.casse_carte if not m.casse_carte.is_empty() else Carte.CASSE, [chi, chi]) as BattagliaOperatori; m.free()
		var c := [P.crea_cpu(0), P.crea_cpu(1)]; var giri := 0
		while not b.is_over and giri < 4000:
			giri += 1; var t := b.current_team; var a: Dictionary = c[t].choose(b); var ev := b.apply(a)
			if ev.is_empty(): rotti += 1; print("rifiutato ", a); break
			for e in ev: usi[e.type] = int(usi.get(e.type, 0)) + 1
		if b.is_over: vince[maxi(b.winner, 0)] += 1; lungo += b.round_number
	print(usi, " vince ", vince, " round medi ", lungo / 8.0)
	ok("nessuna mossa rifiutata e tutte finite", rotti == 0 and vince[0] + vince[1] == 8)
	if chi == ALTRI: ok("il computer sparisce, si scopre e da ordini", usi.has("sparisce") and usi.has("riappare") and usi.has("ordine")); return
	ok("il computer usa cane, lanciagranate, carta e cassa", usi.has("cane") and usi.has("morso") and usi.has("lancia") and usi.has("colpo") and usi.has("ricarica"))
