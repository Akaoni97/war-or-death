extends SceneTree
## godot --headless --path . -s res://tests/prova_incursione.gd
## Le regole dell'Incursione (carte/incursione.gd, battaglia_incursione.gd, cpu_incursione.gd) e la pianta (mappe/mappa_incursione.gd).
const QUA := Vector2i(8, 4)
const LA := Vector2i(9, 4)
const SQUADRE := [[Unit.Role.MEDIC, Unit.Role.ASSAULT, Unit.Role.ENGINEER, Unit.Role.HEAVY], [Unit.Role.MEDIC, Unit.Role.ASSAULT, Unit.Role.ENGINEER, Unit.Role.HEAVY]]
var bad := 0
var m := MappaIncursione.new()
func ok(n: String, v: bool) -> void: bad += int(not v); print("OK      " if v else "ERRORE  ", n)
func nuova(sd := 7) -> BattagliaIncursione: return BattagliaIncursione.crea(m.board, sd, m.partenze, m.casse_carte, SQUADRE)
func un(b: Battle, i: int) -> UnitaCarte: return b.units[i] as UnitaCarte
## Tutti lontani dalla porta e girati dall'altra parte, poi chi serve si mette.
func pronta(posti := {}) -> BattagliaIncursione:
	var b := nuova()
	for u: UnitaCarte in b.units: if BattagliaIncursione.in_campo(u): u.verso = Vector2i(-1 if u.team == 0 else 1, 0)
	for i: int in posti: un(b, i).cell = posti[i]
	b._refresh_sight(); return b
func di(ev: Array, t: String) -> Array: return ev.filter(func(e: Dictionary) -> bool: return e.type == t)


func _init() -> void:
	m.build_rules(); _pianta(); _schieramento(); _piano(); _calcio(); _granata(); _tempo(); _computer()
	m.free(); print("PROVA INCURSIONE: ", "OK" if bad == 0 else "ERRORI %d" % bad); quit(bad)


## Girata di 180 gradi e la stessa cosa: stare in una stanza o nell'altra non da vantaggi.
func _pianta() -> void:
	var s := 0; var v := 0; var n := 0
	for aperta in [false, true]:
		var b: Board = m.board if aperta else MappaIncursione.chiudi(m.board)
		for i in 162: for j in range(i % 3, 162, 3):
			var p := Vector2i(i % 18, i / 18); var q := Vector2i(j % 18, j / 18)
			if p == q or b.is_crate(p) or b.is_crate(q): continue
			var P := m._specchio(p); var Q := m._specchio(q); s += int(b.has_line_of_sight(p, q) != b.has_line_of_sight(P, Q) or Tiro.riparo(b, p, q) != Tiro.riparo(b, P, Q)); n += 1
			if not aperta and b.has_line_of_sight(p, q) and (p.x < 9) != (q.x < 9): v += 1
	ok("le due stanze sono uguali: %d differenze su %d coppie di caselle" % [s, n], s == 0 and n > 10000); ok("a porta chiusa non si vede niente dall'altra parte", v == 0)
	var passi := Cpu.distances(MappaIncursione.chiudi(m.board), [QUA] as Array[Vector2i]); ok("e non si passa", not passi.has(LA) and passi.has(Vector2i(0, 0)))
	ok("a porta aperta si", Cpu.distances(m.board, [QUA] as Array[Vector2i])[LA] == 1)
	ok("da tre a quattro ripari per stanza, casse comprese", range(18).filter(func(x: int) -> bool: return x < 9).map(func(x: int) -> int: return range(9).filter(func(y: int) -> bool: return m.board.is_crate(Vector2i(x, y))).size()).reduce(func(a: int, c: int) -> int: return a + c) == 4)


func _schieramento() -> void:
	var b := nuova(); ok("quattro per squadra", b.living(0).size() == 4 and b.living(1).size() == 4 and not un(b, 4).is_alive() and not un(b, 9).is_alive())
	ok("ognuno ha gia granata e fumogeno, e basta", range(10).all(func(i: int) -> bool: return un(b, i).mano == (Incursione.MANO if i % 5 < 4 else [])))
	ok("due casse, una per stanza", b.casse.size() == 2 and m.casse_carte.all(func(c: Vector2i) -> bool: return b.casse.has(c)) and m.casse_carte[0].x < 9 and m.casse_carte[1].x >= 9)
	var visti := {}
	for sd in 40:
		b = nuova(sd); visti[b.bottino] = true
		if sd > 3: continue
		for t in 2:
			var u := un(b, t * 5); u.cell = m.casse_carte[t] + Vector2i(0, -1 if t == 0 else 1); b.current_team = t; u.ap = 2; b._refresh_sight(); var ev := b.apply({type = "search", unit = u.id, to = m.casse_carte[t]})
			if ev.is_empty() or u.mano.back() != b.bottino: ok("cassa %d, partita %d: esce %s" % [t, sd, str(b.bottino)], false)
	ok("le due casse danno la stessa cosa, e in 40 manche escono tutte e quattro", visti.size() == Incursione.BOTTINO.size())
	b = nuova()
	for k in range(5, 9): un(b, k).hp = 0
	ok("la panchina non tiene viva la squadra", b.living(1).is_empty())


func _piano() -> void:
	var b := pronta({0: QUA, 5: Vector2i(15, 4)}); ok("davanti alla porta si puo aprire, da un passo indietro no", b.porta_davanti(un(b, 0)) == LA and b.porta_davanti(un(b, 1)) == BattagliaTattica.NESSUNA)
	ok("comandi sbagliati rifiutati", b.apply({type = "porta", unit = 1, to = LA, modo = "piano"}).is_empty() and b.apply({type = "porta", unit = 0, to = LA, modo = "salta"}).is_empty() and b.apply({type = "porta", unit = 0}).is_empty() and b.porta_chiusa())
	var ev := b.apply({type = "porta", unit = 0, to = LA, modo = "piano"}); var e: Dictionary = di(ev, "porta")[0]
	ok("piano: 1 azione, porta aperta, nessun rumore", un(b, 0).ap == 1 and not b.porta_chiusa() and di(ev, "noise").is_empty() and e.colpiti.is_empty())
	ok("il nemico girato non lo sa, noi si", e.seen_by == [0] and b.porta_nota == ([false, true] as Array[bool])); ok("non si apre due volte", b.apply({type = "porta", unit = 0, to = LA, modo = "piano"}).is_empty())
	un(b, 5).verso = Vector2i(-1, 0); ev = b._refresh_sight(); ok("quando si gira se ne accorge", di(ev, "porta_vista").size() == 1 and di(ev, "porta_vista")[0].seen_by == [1] and not b.porta_nota[1])
	b = pronta({0: QUA, 5: Vector2i(13, 4)}); un(b, 5).verso = Vector2i(-1, 0); b._refresh_sight(); e = di(b.apply({type = "porta", unit = 0, to = LA, modo = "piano"}), "porta")[0]; ok("se la guarda, la vede aprirsi", e.seen_by == [0, 1])


func _calcio() -> void:
	var b := pronta({0: QUA, 5: LA, 6: LA + Vector2i.UP, 7: LA + Vector2i(1, 0)}); var vita := un(b, 5).hp
	var ev := b.apply({type = "porta", unit = 0, to = LA, modo = "calcio"}); var e: Dictionary = di(ev, "porta")[0]
	ok("calcio: chi sta attaccato dietro e stordito, un passo indietro no", e.colpiti == [5, 6] and un(b, 5).soppresso and un(b, 6).soppresso and not un(b, 7).soppresso and un(b, 5).hp == vita)
	ok("e lo sentono tutti", e.seen_by == [0, 1]); b.apply({type = "end_turn"}); ok("nel suo turno ha un'azione in meno", un(b, 5).ap == 1 and un(b, 7).ap == 2)


func _granata() -> void:
	for lato in 2:
		var porta: Array = [QUA, LA] if lato == 0 else [LA, QUA]; var d := Vector2i(1 if lato == 0 else -1, 0); var suoi := lato * 5; var loro := (1 - lato) * 5
		var b := pronta({suoi: porta[0] - d * 4, loro: porta[1], loro + 1: porta[1] + Vector2i.DOWN, loro + 2: porta[1] + d}); b.current_team = lato; un(b, suoi).ap = 2; var u := un(b, loro); var prima := u.hp + u.scudo; var lontano := un(b, loro + 2).hp
		var ev := b.apply({type = "card", unit = suoi, card = 0, to = porta[0]}); var e := di(ev, "porta")
		ok("granata dal lato %d: la porta salta" % lato, e.size() == 1 and e[0].modo == "salta" and e[0].to == porta[1] and not b.porta_chiusa() and di(ev, "broken").is_empty())
		ok("chi ci sta attaccato dietro prende %d, chi e un passo piu in la niente" % Incursione.SCOPPIO, prima - u.hp - u.scudo == Incursione.SCOPPIO and un(b, loro + 2).hp == lontano and di(ev, "hurt").filter(func(h: Dictionary) -> bool: return h.unit == loro).size() == 1)
	var b := pronta({0: QUA + Vector2i(-6, 0), 5: LA}); var v := un(b, 5).hp; var ev := b.apply({type = "card", unit = 0, card = 0, to = Vector2i(5, 4)}); ok("lontano dalla porta non succede niente", not ev.is_empty() and b.porta_chiusa() and un(b, 5).hp == v)
	b = pronta({0: Vector2i(5, 4), 5: LA}); un(b, 5).hp = 1; un(b, 5).scudo = 0; for k in range(6, 9): un(b, k).hp = 0
	ev = b.apply({type = "card", unit = 0, card = 0, to = Vector2i(7, 4)}); ok("si puo vincere la manche cosi", b.is_over and b.winner == 0 and not di(ev, "eliminated").is_empty())


func _tempo() -> void:
	for caso: Array in [[3, 0], [0, -1], [-3, 1]]:
		var b := pronta(); b.round_number = Incursione.ROUND; b.current_team = 1 - b._first_team
		for i in 10: un(b, i).scudo = 0; un(b, i).hp = 4 if un(b, i).is_alive() else 0
		un(b, 0).hp += caso[0]; b.apply({type = "end_turn"}); ok("round %d finito, saldo di vita %d: vince %d" % [Incursione.ROUND, caso[0], caso[1]], b.is_over and b.winner == caso[1])


## Partite intere: finiscono, le mosse sono tutte valide, e la porta il computer la apre.
func _computer() -> void:
	var fine := 0; var aperte := 0; var vuote := 0; var tipi := Avversari.ELENCO.map(func(a: Dictionary) -> String: return a.id)
	for g in 6:
		seed(100 + g); var b := nuova(g); b.comincia(g % 2); var k := 0
		var ai := [CpuIncursione.new(0, Array(m.pattuglia[0], TYPE_VECTOR2I, "", null), tipi[g % tipi.size()]), CpuIncursione.new(1, Array(m.pattuglia[1], TYPE_VECTOR2I, "", null), tipi[(g + 1) % tipi.size()])]
		while not b.is_over and k < 2500: k += 1; var ev := b.apply(ai[b.current_team].choose(b)); vuote += int(ev.is_empty()); if ev.is_empty(): break
		fine += int(b.is_over); aperte += int(not b.porta_chiusa())
	ok("sei manche tra computer: finite %d, porta aperta in %d, mosse rifiutate %d" % [fine, aperte, vuote], fine == 6 and aperte == 6 and vuote == 0)
	# chi difende aspetta al suo posto, ma quando e ora avanza
	for id: String in ["gis", "delta"]:
		seed(5); var q := pronta(); var d := CpuIncursione.new(q.current_team, Array(m.pattuglia[q.current_team], TYPE_VECTOR2I, "", null), id); d.choose(q); var prima: bool = not d._posti.is_empty() and d._c("difende", 0.0) > 0
		q.round_number = d.quando; d.choose(q); ok(id + ": tiene il posto finche aspetta, poi avanza", prima and d._posti.is_empty() and d._c("difende", 0.0) == 0.0 and Avversari.voce(id).carattere.difende > 0)
	# non sa quello che non ha visto
	seed(3); var b := pronta({0: QUA}); b.apply({type = "porta", unit = 0, to = LA, modo = "piano"}); b.apply({type = "end_turn"}); var c := CpuIncursione.new(1, Array(m.pattuglia[1], TYPE_VECTOR2I, "", null), "spetsnaz"); c._parti(b); c.quando = 0; c.modo = Incursione.CALCIO
	ok("aperta alle sue spalle: per il computer e ancora chiusa", b.porta_nota[1] and c._fumo(b).is_empty() and c._porta(b).get("type", "") in ["move", "porta"])
