extends SceneTree
## godot --headless --path . -s res://tests/prova_tattica.gd
## Trappole, guardia, barili, barricate, rumore, ferite, zaini, fuoco, arma speciale, fuoco incrociato, soppressione.
var bad := 0
var P: GDScript
var m: Mappa
const I := Carte.Id

func ok(n: String, v: bool) -> void:
	print("OK      " if v else "ERRORE  ", n)
	if not v: bad += 1

## Campo aperto: blu 0-4 in basso a sinistra, rossi 5-9 in alto a destra, tutti fuori dai piedi salvo chi serve.
func campo(posti := {}, sd := 7, tav: TavolaCarte = null) -> BattagliaTattica:
	if tav == null: tav = TavolaCarte.new(Vector2i(30, 24))
	for x in 30: tav.add_wall(Vector2i(x, 11), Vector2i(x, 12))   # i giocatori fuori scena stanno oltre il muro
	for y in range(12, 24): tav.add_wall(Vector2i(14, y), Vector2i(15, y))
	var us: Array[Unit] = []
	for t in 2: for i in 5: us.append(UnitaCarte.new(t * 5 + i, t, Battle.SQUAD[i], posti.get(t * 5 + i, Vector2i(2 + i * 2 + t * 16, 20))))
	var b := BattagliaTattica.new(tav, us, sd, 0, [])
	for u: UnitaCarte in b.units: u.mano.clear()
	return b

func gioca(b: BattagliaTattica, u: int, id: int, to: Vector2i) -> Array[Dictionary]:
	(b.units[u] as UnitaCarte).mano = [id] as Array[int]; return b.apply({type = "card", unit = u, card = 0, to = to})
func muovi(b: BattagliaTattica, u: int, to: Vector2i) -> Array[Dictionary]: return b.apply({type = "move", unit = u, to = to})
func passa(b: BattagliaTattica, n := 1) -> Array[Dictionary]: 
	var e: Array[Dictionary] = []
	for i in n: e = b.apply({type = "end_turn"})
	return e
func di(ev: Array[Dictionary], tipo: String) -> Array: return ev.filter(func(e: Dictionary) -> bool: return e.type == tipo)
func un(b: BattagliaTattica, i: int) -> UnitaCarte: return b.units[i] as UnitaCarte

func _init() -> void:
	P = load("res://partita/partita_carte.gd"); m = Mappa.new(); m.build_rules()
	_trappole(); _filo(); _guardia(); _barili(); _barricate(); _rumore(); _sangue(); _zaini(); _fuoco(); _arma(); _tiri(); _computer()
	print("ERRORI ", bad); m.free(); quit(bad)

func _trappole() -> void:
	var b := campo({1: Vector2i(5, 5), 6: Vector2i(8, 5)}); var a := un(b, 1); var n := un(b, 6)
	ok("claymore solo accanto", gioca(b, 1, I.CLAYMORE, Vector2i(8, 5)).is_empty() and a.ap == 2)
	var ev := gioca(b, 1, I.CLAYMORE, Vector2i(6, 5)); ok("claymore: 1 azione, il nemico in vista non lo sa", a.ap == 1 and ev[0].seen_by == [0] and b.trappole.has(Vector2i(6, 5)))
	muovi(b, 1, Vector2i(6, 5)); ok("i compagni ci passano sopra", a.hp == 6 and b.trappole.size() == 1); a.cell = Vector2i(1, 9); b._refresh_sight(); passa(b)
	ok("il nemico la crede una casella libera", b.reachable(n).has(Vector2i(6, 5)))
	ev = muovi(b, 6, Vector2i(5, 5)); ok("chi ci passa sopra: 2 danni e si ferma li", n.cell == Vector2i(6, 5) and n.hp == 4 and di(ev, "trap").size() == 1 and b.trappole.is_empty())
	b = campo({1: Vector2i(5, 5), 6: Vector2i(10, 5), 7: Vector2i(10, 8)}); gioca(b, 1, I.CLAYMORE, Vector2i(6, 5)); un(b, 1).cell = Vector2i(1, 9); b._refresh_sight(); passa(b); n = un(b, 6); n.scatto = 3
	ev = muovi(b, 6, Vector2i(7, 4)); ok("finendo il movimento accanto la scopre", di(ev, "found").size() == 1 and di(ev, "found")[0].seen_by == [1] and b.trappole_note[1].has(Vector2i(6, 5)))
	ok("e non ci cammina piu sopra", not b.reachable(n).has(Vector2i(6, 5))); b.apply({type = "disarm", unit = 6, to = Vector2i(6, 5)}); ok("disinnescare costa 1 azione", n.ap == 0 and b.trappole.is_empty() and b.trappole_note[1].is_empty())
	b = campo({1: Vector2i(5, 5), 7: Vector2i(8, 5)}); gioca(b, 1, I.CLAYMORE, Vector2i(6, 5)); un(b, 1).cell = Vector2i(1, 9); b._refresh_sight(); passa(b); muovi(b, 7, Vector2i(7, 5)); un(b, 7).ap = 0; b.apply({type = "disarm", unit = 7, to = Vector2i(6, 5)}); ok("al Genio non costa niente", b.trappole.is_empty() and un(b, 7).ap == 0)
	b = campo({1: Vector2i(5, 5), 6: Vector2i(9, 9)}); gioca(b, 1, I.CLAYMORE, Vector2i(6, 5)); un(b, 1).cell = Vector2i(1, 9); b._refresh_sight(); passa(b); n = un(b, 6); n.cell = Vector2i(7, 7); n.scatto = 3; ev = muovi(b, 6, Vector2i(7, 3)); ok("passandoci accanto di corsa non la vede", n.cell == Vector2i(7, 3) and di(ev, "found").is_empty())
	b = campo({1: Vector2i(5, 5), 6: Vector2i(7, 5)}); gioca(b, 1, I.CLAYMORE, Vector2i(6, 5)); passa(b); n = un(b, 6); ev = gioca(b, 6, I.CLAYMORE, Vector2i(6, 5)); ok("piazzare sopra una trappola nemica la scopre, senza spendere", di(ev, "found").size() == 1 and n.ap == 2 and n.mano.size() == 1)

func _filo() -> void:
	var b := campo({1: Vector2i(5, 5), 6: Vector2i(8, 6)}); gioca(b, 1, I.FILO, Vector2i(6, 5)); ok("filo su 3 caselle di traverso", b.trappole.keys().size() == 3 and [4, 5, 6].all(func(y: int) -> bool: return b.trappole.has(Vector2i(6, y))))
	un(b, 1).cell = Vector2i(1, 9); b._refresh_sight(); passa(b); var ev := muovi(b, 6, Vector2i(5, 6)); ok("filo: 1 danno, si ferma, il filo sparisce tutto", un(b, 6).hp == 5 and un(b, 6).cell == Vector2i(6, 6) and b.trappole.is_empty())
	ok("chi inciampa non resta visibile", not b.visible_enemies(0).has(un(b, 6)) or b.board.has_line_of_sight(un(b, 1).cell, un(b, 6).cell)); ok("un evento solo", di(ev, "trap").size() == 1)
	var t := TavolaCarte.new(Vector2i(30, 24)); t.add_crate(Vector2i(6, 4)); b = campo({1: Vector2i(5, 5)}, 7, t); gioca(b, 1, I.FILO, Vector2i(6, 5)); ok("il filo si ferma contro gli oggetti", b.trappole.size() == 2)

func _guardia() -> void:
	var colpi := 0; var spari := 0
	for sd in 200:
		var t := TavolaCarte.new(Vector2i(30, 24)); for y in 5: t.add_wall(Vector2i(8, y), Vector2i(9, y))
		var b := campo({1: Vector2i(7, 5), 6: Vector2i(10, 3)}, sd, t); b.apply({type = "guard", unit = 1})
		if sd == 0: ok("guardia: 1 azione e niente tiro", un(b, 1).ap == 1 and un(b, 1).has_shot and un(b, 1).guardia)
		passa(b); var ev := muovi(b, 6, Vector2i(9, 5)); spari += di(ev, "shot").size(); colpi += di(ev, "shot").filter(func(e: Dictionary) -> bool: return e.hit).size()
		if sd == 0: ok("spara una volta sola", not un(b, 1).guardia and di(muovi(b, 6, Vector2i(9, 6)), "shot").is_empty())
	ok("spara al primo che spunta, sempre: %d su 200" % spari, spari == 200); ok("a due passi colpisce circa il %d%%: %d su 200" % [Carte.GUARDIA_PERCENTO + Tiro.AL_VOLO_VICINO, colpi], absi(colpi - 2 * (Carte.GUARDIA_PERCENTO + Tiro.AL_VOLO_VICINO)) <= 25)
	var b := campo({1: Vector2i(5, 5), 6: Vector2i(8, 5)}); b.apply({type = "guard", unit = 1}); passa(b); ok("chi era gia sotto tiro non la fa scattare", di(muovi(b, 6, Vector2i(9, 5)), "shot").is_empty()); passa(b); ok("finisce al proprio turno", not un(b, 1).guardia and not un(b, 1).has_shot)
	b = campo({1: Vector2i(5, 5)}); un(b, 1).has_shot = true; ok("dopo aver sparato non si fa la guardia", b.apply({type = "guard", unit = 1}).is_empty())

func _barili() -> void:
	ok("barili sulle mappe", m.board.barili.size() == 4 and m.board.barili.keys().all(func(c: Vector2i) -> bool: return m.board.is_crate(c)))
	var citta := MappaCitta.new(); citta.build_rules(); ok("anche in citta", citta.board.barili.size() == 6 and citta.board.barili.keys().all(func(c: Vector2i) -> bool: return citta.board.is_crate(c))); citta.free()
	for sd in 30:
		var t := TavolaCarte.new(Vector2i(30, 24)); for c in [Vector2i(8, 5), Vector2i(9, 6)]: t.add_crate(c); t.barili[c] = true
		var b := campo({1: Vector2i(5, 5), 6: Vector2i(9, 5), 7: Vector2i(10, 7)}, sd, t); var ev := b.apply({type = "barrel", unit = 1, to = Vector2i(8, 5)})
		if not ev[0].hit: ok("mancato: barile intatto", un(b, 1).ap == 1 and b.board.barili.size() == 2) if bad == 0 and sd < 8 else null; continue
		ok("barile: 2 danni, scoppia anche quello accanto", di(ev, "boom").size() == 2 and un(b, 6).hp == 2 and un(b, 7).hp == 4); ok("il riparo sparisce", b.board.is_walkable(Vector2i(8, 5)) and b.board.barili.is_empty() and un(b, 1).has_shot); break
	var t := TavolaCarte.new(Vector2i(30, 24)); t.add_crate(Vector2i(8, 5)); t.barili[Vector2i(8, 5)] = true; var b := campo({1: Vector2i(4, 5)}, 7, t); gioca(b, 1, I.GRANATA, Vector2i(7, 5)); ok("la granata lo fa saltare", b.board.barili.is_empty())
	ok("la tavola pulita non cambia", TavolaCarte.da(m.board).barili.size() == 4)

func _porta(largo: int) -> TavolaCarte:
	var t := TavolaCarte.new(Vector2i(30, 24))
	for y in 12: if y < 5 or y >= 5 + largo: t.add_wall(Vector2i(6, y), Vector2i(7, y))
	return t

func _barricate() -> void:
	var b := campo({1: Vector2i(6, 5), 6: Vector2i(9, 5)}, 7, _porta(2)); ok("si vede attraverso la porta", b.visible_enemies(0).has(un(b, 6)))
	ok("nel terreno aperto non si sbarra", b.bersagli(un(b, 1), I.BARRICATA) == [Vector2i(7, 5)]); gioca(b, 1, I.BARRICATA, Vector2i(7, 5))
	ok("chiude passo e vista su tutta la porta", b.board.has_wall(Vector2i(6, 5), Vector2i(7, 5)) and b.board.has_wall(Vector2i(6, 6), Vector2i(7, 6)) and b.visible_enemies(0).is_empty() and un(b, 1).ap == 1)
	passa(b); un(b, 6).cell = Vector2i(7, 5); ok("con 1 azione non si sfonda", b.sfondabili(un(b, 6)) == [Vector2i(6, 5)]); un(b, 6).ap = 1; ok("  (rifiutata)", b.apply({type = "force", unit = 6, to = Vector2i(6, 5)}).is_empty()); un(b, 6).ap = 2
	b.apply({type = "force", unit = 6, to = Vector2i(6, 5)}); ok("con 2 azioni cade tutta", un(b, 6).ap == 0 and not b.board.has_wall(Vector2i(6, 6), Vector2i(7, 6)) and (b.board as TavolaCarte).barricate.is_empty() and b.visible_enemies(0).has(un(b, 6)))
	b = campo({1: Vector2i(6, 5)}, 7, _porta(1)); gioca(b, 1, I.BARRICATA, Vector2i(7, 5)); un(b, 1).cell = Vector2i(2, 5); gioca(b, 1, I.GRANATA, Vector2i(6, 5)); ok("una granata la butta giu, i muri veri no", not b.board.has_wall(Vector2i(6, 5), Vector2i(7, 5)) and b.board.has_wall(Vector2i(6, 4), Vector2i(7, 4)))
	b = campo({1: Vector2i(6, 5)}, 7, _porta(3)); ok("passaggio di 3 caselle: troppo largo", b.bersagli(un(b, 1), I.BARRICATA).is_empty())

func _rumore() -> void:
	var t := TavolaCarte.new(Vector2i(30, 24)); for x in 30: t.add_wall(Vector2i(x, 5), Vector2i(x, 6))
	var b := campo({1: Vector2i(5, 7), 6: Vector2i(8, 3)}, 7, t); ok("un movimento a passo pieno non si sente", di(muovi(b, 1, Vector2i(5 + un(b, 1).passo(), 7)), "noise").is_empty())
	var ev := di(muovi(b, 1, Vector2i(5, 7)), "noise"); ok("il secondo si, entro 6 caselle", ev.size() == 1 and ev[0].seen_by == [0, 1] and b.rumori[1] == {Vector2i(5, 7): 1}); passa(b, 1); ok("resta nel turno di chi ha sentito", b.rumori[1].size() == 1); passa(b); ok("poi svanisce", b.rumori[1].is_empty())
	b = campo({1: Vector2i(5, 7), 6: Vector2i(20, 3)}, 7, t); muovi(b, 1, Vector2i(5 + un(b, 1).passo(), 7)); ev = di(muovi(b, 1, Vector2i(5, 7)), "noise"); ok("da lontano nessuno sente", ev[0].seen_by == [0] and b.rumori[1].is_empty())

func _sangue() -> void:
	var ferite := 0; var pieni := 0
	for sd in 400:
		var b := campo({1: Vector2i(5, 5), 6: Vector2i(8, 5)}, sd); var ev := b.apply({type = "shoot", unit = 1, target = 6}); if ev[0].hit: pieni += 1; ferite += di(ev, "bleed").size()
	ok("ferita in 1 colpo su 4: %d su %d" % [ferite, pieni], absf(ferite / float(pieni) - 0.25) < 0.07)
	var b := campo({1: Vector2i(5, 5), 0: Vector2i(5, 7)}); var a := un(b, 1); a.sangue = 3; passa(b, 2); ok("-1 vita a inizio turno", a.hp == 5 and a.sangue == 2); passa(b, 4); ok("per 3 turni e basta", a.hp == 3 and a.sangue == 0); passa(b, 2); ok("poi si ferma", a.hp == 3)
	a.sangue = 3; b.apply({type = "bandage", unit = 1}); ok("bendarsi: 1 azione", a.sangue == 0 and a.ap == 1); ok("bendarsi senza ferite: no", b.apply({type = "bandage", unit = 1}).is_empty())
	a.sangue = 3; b.apply({type = "dart", unit = 0, target = 1}); ok("il dardo chiude la ferita", a.sangue == 0); a.sangue = 3; gioca(b, 1, I.KIT, a.cell); ok("il kit anche", a.sangue == 0)
	a.hp = 1; a.sangue = 2; var ev := passa(b, 2); ok("si puo morire dissanguati, e il medico puo ancora rialzarlo", not a.is_alive() and di(ev, "eliminated").size() == 1 and a in b.a_terra(0) and a.a_terra == Carte.A_TERRA_TURNI + 1)
	b = campo(); for i in range(1, 5): un(b, i).hp = 0
	un(b, 0).hp = 1; un(b, 0).sangue = 1; passa(b, 2); ok("se era l'ultimo la partita finisce", b.is_over and b.winner == 1)

func _zaini() -> void:
	var b := campo({1: Vector2i(5, 5), 2: Vector2i(5, 8), 6: Vector2i(7, 5)}); var n := un(b, 6); var a := un(b, 1); n.mano = [I.MIRA, I.KIT] as Array[int]; n.hp = 2; gioca(b, 1, I.GRANATA, Vector2i(8, 5))
	ok("chi muore lascia le carte, chi uccide non pesca", b.zaini == {Vector2i(7, 5): [I.MIRA, I.KIT]} and a.mano.is_empty()); passa(b, 2); ok("da lontano non si prende", b.apply({type = "loot", unit = 1, to = Vector2i(7, 5)}).is_empty())
	muovi(b, 1, Vector2i(6, 5)); b.apply({type = "loot", unit = 1, to = Vector2i(7, 5)}); ok("accanto: 1 azione, 1 carta", a.ap == 0 and a.mano == [I.KIT] and b.zaini[Vector2i(7, 5)] == [I.MIRA])
	a.ap = 1; a.mano = [0, 0, 0] as Array[int]; ok("mano piena: no", b.apply({type = "loot", unit = 1, to = Vector2i(7, 5)}).is_empty()); a.mano.clear(); b.apply({type = "loot", unit = 1, to = Vector2i(7, 5)}); ok("finite le carte lo zaino sparisce", b.zaini.is_empty() and b.zaini_noti[0].is_empty())

func _fuoco() -> void:
	var b := campo({1: Vector2i(3, 5), 6: Vector2i(8, 5), 7: Vector2i(8, 9)}); var tav := b.board as TavolaCarte; gioca(b, 1, I.MOLOTOV, Vector2i(8, 5)); ok("molotov: fuoco 3x3, nessun danno subito", tav.fuoco.size() == 9 and un(b, 6).hp == 6)
	var ev := passa(b); ok("chi ci comincia il turno: 1 danno", un(b, 6).hp == 5 and di(ev, "hurt")[0].causa == "fuoco"); muovi(b, 6, Vector2i(7, 5)); ok("spostarsi dentro non brucia di nuovo", un(b, 6).hp == 5); muovi(b, 7, Vector2i(8, 6)); ok("entrarci: 1 danno", un(b, 7).hp == 5)
	passa(b, 2); ok("brucia ancora al secondo round", tav.fuoco.size() == 9 and un(b, 6).hp == 4); passa(b); ok("poi si spegne", tav.fuoco.is_empty())

func _arma() -> void:
	for mappa: Array in [[m.board, P.START, Carte.CASSE]]:
		var luoghi := {}
		for sd in 40:
			var b: BattagliaTattica = P.crea(TavolaCarte.da(mappa[0]), sd, mappa[1], mappa[2]); passa(b, 3)
			if b.arma_cella != BattagliaTattica.NESSUNA: ok("non prima del round 3", false)
			var ev := passa(b); if di(ev, "weapon").size() != 1 or di(ev, "weapon")[0].seen_by != [0, 1] or not b.board.is_walkable(b.arma_cella): ok("arma al round 3 (seme %d)" % sd, false)
			luoghi[b.arma_cella] = true
		ok("arma speciale al round 3, annunciata, posti %s" % [luoghi.keys()], luoghi.size() >= 1)
	var b := campo({1: Vector2i(5, 5), 6: Vector2i(9, 5)}); var a := un(b, 1); var n := un(b, 6); b.arma_cella = Vector2i(6, 5); b.arma_colpi = 3; var ev := muovi(b, 1, Vector2i(5, 6)); ok("solo passandoci sopra", a.arma == 0); ev = muovi(b, 1, Vector2i(6, 5)); ok("si prende senza spendere azioni in piu", a.arma == 3 and b.arma_cella == BattagliaTattica.NESSUNA and di(ev, "armed").size() == 1 and a.ap == 0)
	a.ap = 2; ok("3 danni", b.preview_shot(a, n).damage == 3); n.giubbotto = 4; ok("1 contro il giubbotto, ma non lo svela", b.preview_shot(a, n).damage == 1 and b.tiro_noto(a, n).damage == 3); n.giubbotto = 0
	b.board.add_crate(Vector2i(8, 5)); ok("2 in copertura", b.preview_shot(a, n).damage == 2); b.apply({type = "shoot", unit = 1, target = 6}); ok("un colpo in meno", a.arma == 2)
	a.hp = 0; b._cade(a); ok("se muore cade a terra coi colpi rimasti", b.arma_cella == a.cell and b.arma_colpi == 2 and a.arma == 0)

func _tiri() -> void:
	var t := TavolaCarte.new(Vector2i(30, 24)); t.add_crate(Vector2i(7, 5)); t.add_crate(Vector2i(9, 5)); var b := campo({1: Vector2i(5, 5), 2: Vector2i(11, 5), 3: Vector2i(5, 6), 6: Vector2i(8, 5)}, 7, t); var n := un(b, 6); n.hp = 6
	ok("in copertura da tutti e due i lati", b.preview_shot(un(b, 1), n).damage == 1 and b.preview_shot(un(b, 2), n).damage == 1); b.apply({type = "shoot", unit = 1, target = 6})
	ok("fuoco incrociato: dal lato opposto ignora la copertura", b.preview_shot(un(b, 2), n).damage == 2 and b.preview_shot(un(b, 2), n).incrociato); ok("dallo stesso lato no", b.preview_shot(un(b, 3), n).get("damage", 1) == 1)
	passa(b, 2); ok("il turno dopo si ricomincia", b.preview_shot(un(b, 2), n).damage == 1)
	b = campo({1: Vector2i(5, 5), 2: Vector2i(5, 6), 3: Vector2i(5, 7), 6: Vector2i(8, 5), 7: Vector2i(8, 6)}); n = un(b, 6); var ev := b.apply({type = "suppress", unit = 1, target = 6}); ok("soppressione: niente danni, al posto del tiro", ev[0].targets == [6] and n.hp == 6 and un(b, 1).has_shot and un(b, 1).ap == 1)
	ok("una volta per bersaglio", b.apply({type = "suppress", unit = 2, target = 6}).is_empty()); passa(b); ok("il bersaglio parte con 1 azione", n.ap == 1 and un(b, 7).ap == 2); passa(b, 2); ok("solo per un turno", n.ap == 2)
	passa(b); ev = b.apply({type = "suppress", unit = 3, target = 6}); ok("il Pesante ne prende due vicini", ev[0].targets == [6, 7]); passa(b); ok("  tutti e due con 1 azione", n.ap == 1 and un(b, 7).ap == 1)

func _computer() -> void:
	var usi := {}; var peggio := 0; var giri := 0
	for g in 16:
		var b: BattagliaTattica = P.crea(TavolaCarte.da(m.board), 500 + g); var ai := [P.crea_cpu(0), P.crea_cpu(1)]; var k := 0
		while not b.is_over and k < 6000:
			k += 1; var a: Dictionary = ai[b.current_team].choose(b); var chiave: String = a.type if a.type != "card" else Carte.ELENCO[un(b, a.unit).mano[a.card]].nome; usi[chiave] = usi.get(chiave, 0) + 1
			for ev in b.apply(a): if ev.type in ["trap", "noise", "bleed", "armed", "broken", "boom", "found"]: usi["evento " + ev.type] = usi.get("evento " + ev.type, 0) + 1
			for u: UnitaCarte in b.units: if u.hp < 0 or u.ap < 0 or u.sangue < 0 or u.mano.size() > 3: peggio += 1
		if not b.is_over: ok("partita %d finisce" % g, false)
		giri += b.round_number
	print("16 partite, round medi %.1f\n%s" % [giri / 16.0, usi]); ok("stati sempre sensati", peggio == 0)
	# in una trappola il computer finisce circa una volta ogni 25 partite (misurato con la v0.98): si gioca finche succede
	var altre := 0
	while not usi.has("evento trap") and altre < 160:
		var b: BattagliaTattica = P.crea(TavolaCarte.da(m.board), 600 + altre); var ai := [P.crea_cpu(0), P.crea_cpu(1)]; altre += 1; var k := 0
		while not b.is_over and k < 6000 and not usi.has("evento trap"):
			k += 1; for ev in b.apply(ai[b.current_team].choose(b)): if ev.type == "trap": usi["evento trap"] = 1
	for c in ["guard", "suppress", "loot", "Claymore", "Filo a strappo", "Molotov", "evento trap", "evento noise", "evento bleed", "evento armed"]: ok("il computer lo usa: " + c, usi.get(c, 0) > 0)
