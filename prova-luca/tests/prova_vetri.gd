extends SceneTree
## godot --headless --path . -s res://tests/prova_vetri.gd
## Le cose nate con gli zombie che valgono anche nel DeathMatch: vetri, ferri, pallini, torretta e adrenalina (BattagliaVetri).
const P := preload("res://partita/partita_carte.gd")
const QUA := Vector2i(3, 4)
const LA := Vector2i(4, 4)
const S := Finestre.Stato
var bad := 0


func ok(n: String, v: bool) -> void: bad += int(not v); print("OK      " if v else "ERRORE  ", n)
func s(b: Battle, i: int) -> UnitaCarte: return b.units[i] as UnitaCarte
func di(ev: Array[Dictionary], t: String) -> Array: return ev.filter(func(e: Dictionary) -> bool: return e.type == t)
func tipi(ev: Array[Dictionary]) -> Array: return ev.map(func(e: Dictionary) -> String: return e.type)


## Un muro da cima a fondo tra x 3 e 4, con una finestra a y 4. Lo 0 ci sta attaccato, il 5 e di la; gli altri in fondo, dietro a un muro.
func campo(sd := 1, stato := S.INTERA, nemico := Vector2i(7, 4), casse := []) -> BattagliaVetri:
	var t := TavolaCarte.new(Vector2i(26, 22)); var us: Array[Unit] = []
	for y in 16: if y != 4: t.add_wall(Vector2i(3, y), Vector2i(4, y))
	for x in 26: t.add_wall(Vector2i(x, 15), Vector2i(x, 16))
	for y in range(16, 22): t.add_wall(Vector2i(12, y), Vector2i(13, y))
	for c in casse: t.add_crate(c)
	t.metti_finestra(QUA, LA, stato)
	for i in 10: us.append(UnitaCarte.new(i, i / 5, Unit.Role.ASSAULT, QUA if i == 0 else (nemico if i == 5 else Vector2i(1 + i % 5 * 2 + i / 5 * 13, 19))))
	for u: UnitaCarte in us: u.verso = Vector2i.ZERO; u.scudo = 0
	var b := BattagliaVetri.new(t, us, sd, 0, casse, {})
	for u: UnitaCarte in b.units: u.mano.clear()
	b._refresh_sight(); return b


func gioca(b: BattagliaVetri, chi: int, id: int, to: Vector2i) -> Array[Dictionary]: s(b, chi).mano.assign([id]); return b.apply({type = "card", unit = chi, card = 0, to = to})


func _init() -> void:
	await process_frame; _vetri(); _colpi(); _ferri(); _pallini(); _carte(); _torretta(); _mappe(); await _partite()
	print("PROVA VETRI: ", "OK" if bad == 0 else "ERRORI %d" % bad); quit(bad)


func _vetri() -> void:
	var b := campo(); var u := s(b, 0)
	ok("dal vetro ci si vede e ci si spara, ma non ci si passa", b._visible[0].has(5) and b._visible[1].has(0) and not b.preview_shot(u, s(b, 5)).is_empty() and not b.reachable(u).has(LA) and b.board.has_wall(QUA, LA))
	ok("e copre come un muro", b.board.is_covered(QUA, Vector2i(7, 4)))
	ok("da vicino il vetro ferma il coltello", not b._accanto(QUA, LA))
	var ev := b.apply({type = "smash", unit = 0, to = LA}); ok("romperlo: 1 azione, restano le schegge, un po' di rumore", tipi(ev)[0] == "smash" and u.ap == 1 and b._tav().finestra(QUA, LA) == S.SCHEGGE and b.allarme == Finestre.ALLARME)
	ok("ora ci passano le mani", b._accanto(QUA, LA) and b.scavalcabili(u) == ([LA] as Array[Vector2i]))
	b.apply({type = "clear", unit = 0, to = LA}); ok("via le schegge", b._tav().finestra(QUA, LA) == S.PULITA and u.ap == 0)
	u.ap = 2; ev = b.apply({type = "climb", unit = 0, to = LA}); ok("scavalcata con 1 azione, senza un graffio", u.cell == LA and u.ap == 1 and u.sangue == 0 and di(ev, "climb").size() == 1)
	var tagli := 0
	for k in 200: b = campo(k, S.SCHEGGE, Vector2i(20, 14)); b.apply({type = "climb", unit = 0, to = LA}); tagli += int(s(b, 0).sangue == Carte.SANGUE_TURNI)
	ok("sulle schegge ci si taglia circa %d volte su 100 (%d)" % [Finestre.TAGLIO, tagli / 2], absi(tagli / 2 - Finestre.TAGLIO) <= 9)
	b = campo(); ok("non si scavalca un vetro intero, ne si pulisce", b.apply({type = "climb", unit = 0, to = LA}).is_empty() and b.apply({type = "clear", unit = 0, to = LA}).is_empty() and s(b, 0).ap == 2)
	b = campo(1, S.PULITA, LA); ok("ne si scavalca addosso a uno", b.apply({type = "climb", unit = 0, to = LA}).is_empty() and s(b, 5) in b.accoltellabili(s(b, 0)))
	b = campo(); ev = gioca(b, 0, Carte.Id.BARRICATA, LA); ok("si sbarra: non ci si vede piu e non si rompe a calci", not ev.is_empty() and b.finestre_vicine(s(b, 0)).is_empty() and b.preview_shot(s(b, 0), s(b, 5)).is_empty())
	b._tav().libera([[QUA, LA]]); ok("tolte le assi la finestra c'e ancora", b._tav().finestra(QUA, LA) == S.INTERA and b.board.has_wall(QUA, LA))
	b = campo(1, S.PULITA, Vector2i(4, 8)); s(b, 5).guardia = true; var hp := s(b, 0).hp; ev = b.apply({type = "climb", unit = 0, to = LA}); ok("chi e di guardia spara a chi scavalca", di(ev, "shot").size() == 1 and (s(b, 0).hp < hp or not di(ev, "shot")[0].hit))


func _colpi() -> void:
	var b := campo(); var ev := b.apply({type = "shoot", unit = 0, target = 5}); var t := tipi(ev)
	ok("il colpo rompe il vetro, e si vede cadere prima", t.find("smash") >= 0 and t.find("smash") < t.find("shot") and b._tav().finestra(QUA, LA) == S.SCHEGGE and ev[t.find("smash")].from == QUA)
	b = campo(); ev = b.apply({type = "suppress", unit = 0, target = 5}); ok("anche la soppressione", ev.is_empty() or b._tav().finestra(QUA, LA) == S.SCHEGGE)
	b = campo(); ev = gioca(b, 0, Carte.Id.GRANATA, Vector2i(6, 4)); ok("anche una granata lanciata attraverso", not ev.is_empty() and b._tav().finestra(QUA, LA) == S.SCHEGGE)
	b = campo(1, S.INTERA, Vector2i(9, 9)); ev = b._esplode(Vector2i(5, 4)); ok("e uno scoppio vicino", di(ev, "smash").size() == 1 and di(ev, "smash")[0].unit == Battle.NONE and b._tav().finestra(QUA, LA) == S.SCHEGGE)
	b = campo(); ok("lo scoppio non passa da un vetro intero", Vector2i(3, 4) not in b.area_granata(Vector2i(4, 4))); b = campo(1, S.PULITA); ok("da uno rotto si", Vector2i(3, 4) in b.area_granata(Vector2i(4, 4)))


func _ferri() -> void:
	const C := Vector2i(2, 5); var n := [0, 0, 0]; var tot := 0
	for k in 600:
		var b := campo(k, S.INTERA, Vector2i(7, 4), [C]); var ev := b.apply({type = "search", unit = 0, to = C}); var f := di(ev, "ferro")
		if not f.is_empty(): tot += 1; n[f[0].quale] += 1; if s(b, 0).mano.size() > 0: ok("o il ferro o la carta", false)
	ok("una cassa mista da un ferro circa %d volte su 100 (%.1f), tutti e tre %s" % [Carte.FERRO_PERCENTO, tot / 6.0, n], absf(tot / 6.0 - Carte.FERRO_PERCENTO) < 4.5 and n.min() > 0)
	var ne := 0
	for k in 60:
		var b := campo(k, S.INTERA, Vector2i(7, 4), [C]); b.lame[0] = {quale = 0, dura = 0}; ne += di(b.apply({type = "search", unit = 0, to = C}), "ferro").size()
		b = campo(k, S.INTERA, Vector2i(7, 4), [C]); b.punti = {casse = {C: Punti.INFERMERIA}, bende = [], nascosti = [], motivi = {}}; ne += di(b.apply({type = "search", unit = 0, to = C}), "ferro").size()
		b = campo(k, S.INTERA, Vector2i(7, 4), [C]); b.rifornimenti[C] = Carte.Id.PIASTRA; ne += di(b.apply({type = "search", unit = 0, to = C}), "ferro").size()
	ok("mai a chi ne ha gia uno, mai dall'infermeria o da un rifornimento", ne == 0)
	for q in 3:
		var b := campo(1, S.PULITA, LA); var x := s(b, 5); x.verso = Vector2i.LEFT; x.max_hp = 9; x.hp = 9; var v: Dictionary = Arsenale.IN_PARTITA[q]; b.lame[0] = {quale = q, dura = v.dura}; var ev := b.apply({type = "knife", unit = 0, target = 5})
		ok("%s: danno %d%s" % [Arsenale.voce(q).nome, v.danno, " e stordisce" if q == Arsenale.Arma.MAZZA else ""], 9 - x.hp == v.danno and x.soppresso == (q == Arsenale.Arma.MAZZA) and s(b, 0).ap == 1 and di(ev, "knife")[0].quale == q)
		for k in 6: if b.ferro(s(b, 0)) >= 0: x.hp = 9; s(b, 0).ap = 2; s(b, 0).accoltellato = false; ev = b.apply({type = "knife", unit = 0, target = 5}); tot = k + 2
		ok("   " + ("non si rompe" if v.dura == 0 else "si rompe dopo %d colpi" % v.dura), (b.ferro(s(b, 0)) == q) if v.dura == 0 else (tot == v.dura and b.ferro(s(b, 0)) < 0 and di(ev, "spenta").size() == 1))
	var b := campo(1, S.PULITA, LA); s(b, 5).giubbotto = 4; b.lame[0] = {quale = 2, dura = 2}; var hp := s(b, 5).hp; b.apply({type = "knife", unit = 0, target = 5}); ok("il giubbotto ferma anche l'ascia", hp - s(b, 5).hp == 1)
	b = campo(); b.lame[0] = {quale = 0, dura = 0}; b.apply({type = "smash", unit = 0, to = LA}); ok("il piede di porco toglie il vetro e le schegge insieme", b._tav().finestra(QUA, LA) == S.PULITA)


func _pallini() -> void:
	var preso := 0; var amico := 0; var colpi := 0
	for k in 40:
		var b := campo(k, S.PULITA, Vector2i(6, 4)); var u := s(b, 0); u.armamento = "istrice"
		s(b, 6).cell = Vector2i(6, 5); s(b, 1).cell = Vector2i(6, 3); s(b, 7).cell = Vector2i(8, 4); b._refresh_sight()
		if k == 0: ok("i pallini si sanno prima: nemico e amico attaccati, non chi e a due caselle", b.a_pallini(u) and b.pallini(u, s(b, 5), 0).map(func(x: Unit) -> int: return x.id) == [1, 6])
		var ev := b.apply({type = "shoot", unit = 0, target = 5}); var h := di(ev, "hurt").filter(func(e: Dictionary) -> bool: return e.get("causa") == "pallini").map(func(e: Dictionary) -> int: return e.unit)
		if di(ev, "shot")[0].hit: colpi += 1; preso += int(6 in h); amico += int(1 in h)
		elif not h.is_empty(): ok("chi manca non fa pallini", false)
	ok("a segno %d volte: ogni volta anche ai due accanto" % colpi, colpi > 10 and preso == colpi and amico == colpi)
	var b := campo(1, S.PULITA, Vector2i(6, 4)); ok("le altre armi no", not b.a_pallini(s(b, 0)))


func _carte() -> void:
	var b := campo(); var tutte: Array = b.mazzi[0].duplicate(); ok("due copie a testa nel mazzo, e nella Sopravvivenza zombie nessuna", Carte.di_partita().all(func(id: int) -> bool: return b.mazzi[0].count(id) <= Carte.COPIE and b.mazzi[1].count(id) <= Carte.COPIE) and tutte.has(Carte.Id.TORRETTA) and Carte.comuni().all(func(id: int) -> bool: return id not in Carte.di_partita()))
	b = campo(); var u := s(b, 0); gioca(b, 0, Carte.Id.ADRENALINA, QUA); ok("adrenalina: gratis, un'azione in piu", u.ap == 3 and u.mano.is_empty())
	ok("una dietro l'altra no", gioca(b, 0, Carte.Id.ADRENALINA, QUA).is_empty() and u.ap == 3); u.ap = 0; ok("a chi ha finito non serve", gioca(b, 0, Carte.Id.ADRENALINA, QUA).is_empty())
	b.apply({type = "end_turn"}); b.apply({type = "end_turn"}); ok("al turno dopo sono di nuovo due", u.ap == 2)


func _torretta() -> void:
	const T := Vector2i(3, 5); const X := Vector2i(1, 7)
	var b := campo(1, S.PULITA, X); var u := s(b, 0); var x := s(b, 5); x.max_hp = 30; x.hp = 30
	ok("non oltre un vetro intero, non lontano", LA not in campo().bersagli(s(campo(), 0), Carte.Id.TORRETTA) and gioca(b, 0, Carte.Id.TORRETTA, X).is_empty() and u.ap == 2)
	var ev := gioca(b, 0, Carte.Id.TORRETTA, T); ok("si mette accanto: 1 azione, occupa la casella, la vedono tutti", tipi(ev).slice(0, 2) == ["card", "turret_up"] and u.ap == 1 and b.board.is_crate(T) and ev[1].seen_by == [0, 1])
	var hp := x.hp; ok("non spara subito", x.hp == hp); ev = b.apply({type = "end_turn"}); var c := di(ev, "turret"); ok("un colpo a fine turno", c.size() == 1 and c[0].target == 5 and b.torrette[T].colpi == Carte.TORRETTA_COLPI - 1 and hp - x.hp == c[0].damage)
	ev = b.apply({type = "end_turn"}); ok("nel turno dell'altro tace", di(ev, "turret").is_empty())
	b.apply({type = "end_turn"}); b.apply({type = "end_turn"}); ev = b.apply({type = "end_turn"}); ok("finiti i colpi se ne va e libera la casella", di(ev, "turret_out").size() == 1 and di(ev, "turret_out")[0].perche == "secco" and b.torrette.is_empty() and b.board.is_walkable(T))
	var presi := 0
	for k in 200: b = campo(k, S.PULITA, X); gioca(b, 0, Carte.Id.TORRETTA, T); presi += int(di(b.apply({type = "end_turn"}), "turret")[0].hit)
	ok("prende circa %d volte su 100 (%d)" % [Carte.TORRETTA_MIRA, presi / 2], absi(presi / 2 - Carte.TORRETTA_MIRA) <= 10)
	b = campo(1, S.PULITA, X); s(b, 5).nascosto = true; b._refresh_sight(); gioca(b, 0, Carte.Id.TORRETTA, T); ok("chi e sparito non lo vede", s(b, 5).cell == X and di(b.apply({type = "end_turn"}), "turret").is_empty())
	b = campo(1, S.PULITA, X); gioca(b, 0, Carte.Id.TORRETTA, T); u = s(b, 0); u.cell = Vector2i(1, 20); b._refresh_sight(); ok("fa anche da sentinella", b._visible[0].has(5))
	# contro quella nemica
	b = campo(1, S.PULITA, X); gioca(b, 0, Carte.Id.TORRETTA, T); b.apply({type = "end_turn"}); x = s(b, 5); x.hp = x.max_hp; x.cell = Vector2i(2, 6); b._refresh_sight()
	ev = b.apply({type = "disarm", unit = 5, to = T}); ok("da accanto si spegne: 1 azione", x.ap == 1 and b.torrette.is_empty() and tipi(ev).slice(0, 2) == ["disarm", "turret_out"])
	var giu := 0
	for k in 60:
		b = campo(k, S.PULITA, X); gioca(b, 0, Carte.Id.TORRETTA, T); b.apply({type = "end_turn"}); x = s(b, 5)
		if k == 0: ok("le si spara al posto del tiro", b.tiro_torretta(x, T).chance == int(x.imbracciata().mira))
		b.apply({type = "turret_shot", unit = 5, to = T}); giu += int(b.torrette.is_empty())
	ok("e a volte si manca (%d su 60)" % giu, giu > 20 and giu < 60); ok("dopo ha gia sparato", x.has_shot and b.tiro_torretta(x, T).is_empty())
	b = campo(1, S.PULITA, X); gioca(b, 0, Carte.Id.TORRETTA, T); ev = b._esplode(Vector2i(2, 6)); ok("uno scoppio la distrugge", b.torrette.is_empty() and di(ev, "turret_out")[0].perche == "colpita" and b.board.is_walkable(T))
	b = campo(1, S.PULITA, X); ok("la propria non si spegne per sbaglio", not gioca(b, 0, Carte.Id.TORRETTA, T).is_empty() and T not in b.disinnescabili(s(b, 0)) and b.tiro_torretta(s(b, 0), T).is_empty())
	b = campo(1, S.PULITA, X); b.trappole[T] = {tipo = Carte.Id.FILO, team = 1, celle = [T]}; ev = gioca(b, 0, Carte.Id.TORRETTA, T); ok("su una trappola nemica nascosta: la scopre, tiene carta e azione", tipi(ev) == ["found"] and s(b, 0).ap == 2 and s(b, 0).mano.size() == 1 and b.trappole_note[0].has(T))
	b = campo(1, S.PULITA, X); s(b, 5).hp = 1; for i in range(6, 10): s(b, i).hp = 0
	gioca(b, 0, Carte.Id.TORRETTA, T); var fine := false
	for k in 3: if not b.is_over: fine = di(b.apply({type = "end_turn"}), "over").size() > 0 or fine; if not b.is_over: b.apply({type = "end_turn"})
	ok("puo chiudere la partita", b.is_over == fine)


func _mappe() -> void:
	for m: Mappa in [Mappa.new(), MappaSupermercato.new(), MappaUffici.new(), MappaFavela.new(), MappaTrincee.new(), MappaOspedale.new()]:
		m.build_rules(); var n := 14 if m is MappaSupermercato else 0; var pari := true
		for k in m.board.finestre: var l := TavolaCarte.lati(k); if n > 0 and not m.board.finestre.has(m.board._edge((m as MappaSupermercato)._specchio(l[1]), (m as MappaSupermercato)._specchio(l[0]))): pari = false
		ok("%s: %d finestre, alla pari" % [m.nome, n], m.board.finestre.size() == n and pari and TavolaCarte.da(m.board).finestre == m.board.finestre); m.free()


## Il computer contro se stesso: mosse sempre valide, partite che finiscono, e rifatte da capo vengono identiche (serve online).
func _partite() -> void:
	var fatto := {}; var via := Time.get_ticks_msec(); var n := 0; var trovate := 0
	for g in 12:
		var m: Mappa = MappaSupermercato.new() if g % 3 != 2 else MappaUffici.new(); m.build_rules(); seed(g)
		var nuova := func() -> BattagliaVetri: return P.crea(TavolaCarte.da(m.board), 100 + g, m.partenze, m.casse_carte, [Battle.SQUAD, Battle.SQUAD], Punti.di(m)) as BattagliaVetri
		var b: BattagliaVetri = nuova.call(); var ai := [CpuSquadra.new(0, P.crea_cpu(0, m.pattuglia).patrol, "swat"), CpuSquadra.new(1, P.crea_cpu(1, m.pattuglia).patrol, "swat")]; var mosse: Array[Dictionary] = []; var male := {}
		while not b.is_over and mosse.size() < 4000:
			var a: Dictionary = ai[b.current_team].choose(b); var ev := b.apply(a); mosse.append(a)
			if ev.is_empty(): male = a; break
			for e in ev: fatto[e.type] = fatto.get(e.type, 0) + 1
			if a.type == "card": fatto["c%d" % ev[0].get("id", -1)] = fatto.get("c%d" % ev[0].get("id", -1), 0) + 1
			if a.type in ["smash", "climb", "clear"]: fatto["cpu_" + a.type] = fatto.get("cpu_" + a.type, 0) + 1
		var b2: BattagliaVetri = nuova.call()
		for a in mosse: b2.apply(a)
		var uguali := b2.board.finestre == b.board.finestre and b2.lame == b.lame and b2.torrette == b.torrette and b2.units.map(func(u: UnitaCarte) -> Array: return [u.cell, u.hp, u.ap, u.mano]) == b.units.map(func(u: UnitaCarte) -> Array: return [u.cell, u.hp, u.ap, u.mano])
		if not (b.is_over and male.is_empty() and uguali): ok("partita %d su %s: %d mosse, male %s, uguali %s" % [g, m.nome, mosse.size(), male, uguali], false)
		for u: UnitaCarte in b.units: for id in Carte.di_partita(): trovate += u.mano.count(id)
		n += 1; m.free(); await process_frame
		if Time.get_ticks_msec() - via > 60000: break
	ok("%d partite del computer: finiscono, senza mosse sbagliate, e rifatte vengono uguali" % n, n >= 4)
	print("        rimaste in mano: %d, visto: " % trovate, fatto); ok("il computer usa torretta e adrenalina", fatto.get("c%d" % Carte.Id.TORRETTA, 0) > 0 and fatto.get("adrenalina", 0) > 0 and fatto.get("turret", 0) > 0)
