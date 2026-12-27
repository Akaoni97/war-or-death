extends SceneTree
## godot --headless --path . -s res://tests/prova_bottino_dm.gd
## Il bottino del DeathMatch: due casse normali alla pari e uguali dentro, dal round 4 una cassa speciale alla volta, un'arma speciale, nient'altro.
const P := preload("res://partita/partita_carte.gd")
var bad := 0


func ok(n: String, v: bool) -> void: bad += int(not v); print("OK      " if v else "ERRORE  ", n)
func un(b: Battle, i: int) -> UnitaCarte: return b.units[i] as UnitaCarte
func di(ev: Array[Dictionary], t: String) -> Array: return ev.filter(func(e: Dictionary) -> bool: return e.type == t)
func passa(b: Battle, n := 1) -> Array[Dictionary]:
	var ev: Array[Dictionary] = []
	for i in n: ev = b.apply({type = "end_turn"})
	return ev
func casse(m: Mappa) -> Array: return m.casse_carte if not m.casse_carte.is_empty() else Carte.CASSE
func nuova(m: Mappa, sd: int, primo := 0) -> BattagliaDeathmatch:
	var b: BattagliaDeathmatch = P.crea(TavolaCarte.da(m.board), sd, m.partenze, casse(m), [Battle.SQUAD, Battle.SQUAD], Punti.di(m)); b.comincia(primo); return b
## Passi della squadra t per stare accanto a quella casella.
func passi(b: Battle, t: int, c: Vector2i) -> int:
	var via: Array[Vector2i] = []; for u in b.units: if u.team == t: via.append(u.cell)
	var p := Cpu.distances(b.board, via); var n := 99
	for x in range(-1, 2): for y in range(-1, 2):
		var v := c + Vector2i(x, y); if p.has(v) and (b as BattagliaCarte)._accanto(v, c): n = mini(n, p[v])
	return n
func accanto(b: BattagliaCarte, u: Unit, c: Vector2i) -> void:
	for x in range(-1, 2): for y in range(-1, 2):
		var v := c + Vector2i(x, y); if v != c and b.board.is_walkable(v) and b._accanto(v, c) and not b._is_occupied(v): u.cell = v; u.ap = 2; b._refresh_sight(); return


func _init() -> void:
	await process_frame
	for m: Mappa in [Mappa.new(), MappaSupermercato.new(), MappaUffici.new(), MappaFavela.new(), MappaTrincee.new(), MappaOspedale.new()]:
		m.build_rules(); _normali(m); _cadono(m); m.free()
	_dentro(); _apre(); _rumore(); _altre()
	print("PROVA BOTTINO DM: ", "OK" if bad == 0 else "ERRORI %d" % bad); quit(bad)


func _normali(m: Mappa) -> void:
	var b := nuova(m, 1); var c := casse(m)
	ok("%s: due casse normali e basta" % m.nome, c.size() == 2 and b.casse.size() == 2 and b.sparsi.is_empty() and m.board.cose.values().count(CassaArmi.NOME) == 2)
	var d := range(2).map(func(t: int) -> Array: var q := c.map(func(x: Vector2i) -> int: return passi(b, t, x)); q.sort(); return q)
	ok("   alla pari: %s passi il blu, %s il rosso" % [d[0], d[1]], absi(d[0][0] - d[1][0]) <= 1 and absi(d[0][1] - d[1][1]) <= 1 and d[0][0] >= 6)


func _cadono(m: Mappa) -> void:
	var giuste := true; var arma := true; var quando := true; var vicine := true; var sparse := {}; var sola := true
	for sd in 24:
		var primo := sd % 2; var b := nuova(m, sd, primo); b.soglia = 14
		for k in 12:
			var ev := passa(b)
			for e in di(ev, "weapon"): arma = arma and absi(b._posti[e.cell]) <= 1 and b.round_number == Carte.ARMA_ROUND and b.current_team != primo
			for e in di(ev, "cassa_speciale"):
				quando = quando and b.round_number == CasseDM.ROUND and b.current_team != primo; giuste = giuste and (absi(b._posti[e.to]) <= 1 or m is MappaTrincee and b._posti[e.to] == (2 if primo == 1 else -2));   # nelle Trincee alla pari non chiude nessuna strada solo da li sparse[e.to] = true
				vicine = vicine and b.units.all(func(u: Unit) -> bool: return (u.cell - Vector2i(e.to)).length() >= CasseDM.VICINO)
			sola = sola and di(ev, "supply").is_empty()
		quando = quando and b.speciale != b.NESSUNA and b.arma_cella != b.NESSUNA and b.cadute == 1
	ok("%s: arma al round %d, al centro, alla pari, nel turno di chi va secondo" % [m.nome, Carte.ARMA_ROUND], arma)
	ok("   cassa speciale al round %d, una sola, alla pari, mai addosso a nessuno (%d posti)" % [CasseDM.ROUND, sparse.size()], quando and giuste and vicine and sola)


## Le due casse danno la stessa cosa, qualunque sia, a chi la puo portare.
func _dentro() -> void:
	var m := Mappa.new(); m.build_rules(); var uguali := true; var viste := {}; var armi := 0; var ferri := 0
	for sd in 150:
		var b := nuova(m, sd); b.trovabili = Carriera.armi(); var trovato := []
		for t in 2:
			var u := un(b, Battle.numero(t, 1)); u.mano.clear(); accanto(b, u, casse(m)[t]); b.current_team = t
			var ev := b.apply({type = "search", unit = u.id, to = casse(m)[t]})
			trovato.append(di(ev, "arma_trovata").map(func(e: Dictionary) -> String: return e.quale) + di(ev, "ferro").map(func(e: Dictionary) -> String: return "ferro %d" % e.quale) + u.mano.map(func(i: int) -> String: return Carte.ELENCO[i].nome))
		uguali = uguali and trovato[0] == trovato[1] and trovato[0].size() == 1; viste[trovato[0]] = true; armi += int("ferro" not in trovato[0][0] and un(b, 1).mano.is_empty()); ferri += int("ferro" in trovato[0][0])
	ok("dentro c'e la stessa cosa per tutti e due (%d cose diverse, %d armi e %d ferri su 150)" % [viste.size(), armi, ferri], uguali and viste.size() > 12 and armi > 0 and ferri > 0)
	var a := nuova(m, 9); var z := nuova(m, 9); passa(a, 8); passa(z, 8); ok("stesso seme, stessa roba negli stessi posti", a._dentro_c == z._dentro_c and a._tiri == z._tiri and a.speciale == z.speciale and a.arma_cella == z.arma_cella); m.free()


func _apre() -> void:
	var m := Mappa.new(); m.build_rules(); var b := nuova(m, 4); passa(b, 7); var c := b.speciale; ok("eccola", c != b.NESSUNA and b.current_team == 1)
	var u := un(b, 6); u.mano.clear(); accanto(b, u, c)
	var prima := b.living(1).map(func(x: UnitaCarte) -> int: return x.caricatore); un(b, 7).caricatore = 0; prima[2] = 0; var altri := b.living(0).map(func(x: UnitaCarte) -> int: return x.caricatore)
	ok("vale sempre la pena aprirla", b.vale_ricarica(1)); var ev := b.apply({type = "ricarica", unit = 6, to = c}); var dopo := b.living(1).map(func(x: UnitaCarte) -> int: return x.caricatore)
	ok("+%d colpi a ogni fucile della squadra, niente agli altri" % CasseDM.COLPI, range(5).all(func(i: int) -> bool: return dopo[i] == mini(Munizioni.MASSIMO, prima[i] + CasseDM.COLPI)) and altri == b.living(0).map(func(x: UnitaCarte) -> int: return x.caricatore))
	ok("e lo si legge", di(ev, "ricarica").size() == 1 and di(ev, "ricarica")[0].chi.any(func(q: Array) -> bool: return q == [7, "+%d COLPI" % CasseDM.COLPI]))
	ok("una carta forte a chi la apre", u.mano.size() == 1 and (u.mano[0] in CasseDM.FORTI) and u.ap == 1 and b.speciale == b.NESSUNA)
	b = nuova(m, 4); passa(b, 7); c = b.speciale; u = un(b, 6); u.mano.assign([0, 0, 0]); for i in [7, 8, 9]: un(b, i).mano.assign([0, 0, 0])
	un(b, 5).mano.clear(); accanto(b, u, c); b.apply({type = "ricarica", unit = 6, to = c}); ok("a mano piena la carta va a un compagno", u.mano.size() == 3 and un(b, 5).mano.size() == 1); m.free()


func _rumore() -> void:
	var m := Mappa.new(); m.build_rules(); var b := nuova(m, 5); b.soglia = 14; var botto: Array[Dictionary] = []
	for i in 5: botto.append({type = "boom"})
	Allarme.ascolta(b, botto); ok("prima della prima cassa il rumore non conta", b.allarme == 0)
	passa(b, 7); botto = botto.slice(0, 5); Allarme.ascolta(b, botto); ok("con la cassa in campo nemmeno", b.allarme == 0 and b.cadute == 1)
	var u := un(b, 6); accanto(b, u, b.speciale); b.apply({type = "ricarica", unit = 6, to = b.speciale}); var r := b.round_number; ok("aperta: adesso conta", b.conta_rumore())
	Allarme.ascolta(b, botto); ok("la barra si riempie", b.allarme == b.soglia and botto[-1].type == "alarm"); var dove := -1; var quante := 0
	for i in 20:
		var ev := passa(b); quante += di(ev, "cassa_speciale").size()
		if quante == 1 and dove < 0: dove = b.round_number
	ok("ne arriva un'altra sola, %d round dopo (almeno %d)" % [dove - r, CasseDM.PAUSA], quante == 1 and dove == r + CasseDM.PAUSA and b.allarme == 0)
	b = nuova(m, 5); b.soglia = 14; passa(b, 7); u = un(b, 6); accanto(b, u, b.speciale); b.apply({type = "ricarica", unit = 6, to = b.speciale}); passa(b, 30); ok("in silenzio non ne arrivano altre", b.cadute == 1 and b.speciale == b.NESSUNA); m.free()


## Le altre modalita tengono le loro casse.
func _altre() -> void:
	var e := MappaEstrazione.new(); e.build_rules(); ok("Estrazione: le casse di prima, tutte col modello giusto", e.casse_carte.size() == Estrazione.POSTI.size() and Estrazione.POSTI.keys().all(func(c: Vector2i) -> bool: return e.board.is_crate(c) and e.board.cose[c] in Estrazione.ADATTI[Estrazione.POSTI[c]])); e.free()
	var z := MappaSupermercatoZombie.new(); z.build_rules(); ok("Supermercato zombie: le dieci casse di prima", z.casse_carte.size() == 10 and z.casse_carte.all(func(c: Vector2i) -> bool: return z.board.is_crate(c) and (z.board.cose[c] == CassaArmi.NOME) == (c in [Vector2i(9, 1), z._specchio(Vector2i(9, 1)), Vector2i(8, 15), z._specchio(Vector2i(8, 15))]))); z.free()
