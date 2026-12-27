extends SceneTree
## Carrellista, Finto morto e Bruciato (BattagliaRazze, CpuRazze, Bestiario), senza scena. In fondo, qualche notte intera a orde giocata da due computer.
var bad := 0
const T := Zombie.Tipo


func _init() -> void: _run()
func ok(n: String, v: bool) -> void:
	print("OK      " if v else "ERRORE  ", n)
	if not v: bad += 1
func di(ev: Array[Dictionary], t: String) -> Array: return ev.filter(func(e: Dictionary) -> bool: return e.type == t)
func s(b: BattagliaRazze, i: int) -> UnitaCarte: return b.units[i]


## Campo aperto: cinque soldati in colonna a sinistra che vedono ovunque, nessun morto. turno: 0 dei soldati, 1 dei morti.
func campo(turno := 0, sd := 1, muri := []) -> BattagliaRazze:
	var t := TavolaZombie.new(Vector2i(24, 18)); for m: Array in muri: t.add_wall(m[0], m[1])
	var us: Array[Unit] = []
	for i in 5: us.append(UnitaCarte.new(i, 0, Unit.Role.ASSAULT, Vector2i(0, 4 + i * 3)))
	var b := BattagliaRazze.new(t, us, sd, [], {})
	b.units.resize(5); b.mazzi[0].clear(); b._visible = [{}, {}]; b.ricordi = [{}, {}]; b.current_team = turno
	for u: UnitaCarte in b.units: u.verso = Vector2i.ZERO; u.mano.clear(); u.scudo = 0; u.hp = u.max_hp
	b._refresh_sight(); return b


func morto(b: BattagliaRazze, c: Vector2i, tipo: Zombie.Tipo) -> UnitaZombie: var z := b._nuovo(tipo, c); z.start_turn(); z.verso = Vector2i.ZERO; b._refresh_sight(); return z
func turno(b: BattagliaRazze, quale: int) -> Array[Dictionary]:
	var ev: Array[Dictionary] = []
	while b.current_team != quale or ev.is_empty(): ev.append_array(b.apply({type = "end_turn"}))
	return ev


func _carrellista() -> void:
	var cpu := CpuRazze.new(); var b := campo(1); var z := morto(b, Vector2i(5, 7), T.CARRELLISTA); var a := cpu.choose(b); var ev := b.apply(a)
	ok("vede qualcuno in linea: prende la mira e per questo turno ha finito", a.type == "aim" and a.dir == Vector2i.LEFT and z.carica == Vector2i.LEFT and z.ap == 0 and di(ev, "lines_up")[0].cells.size() == 5)
	ok("intanto non ha toccato nessuno", s(b, 1).hp == s(b, 1).max_hp and di(ev, "run_over").is_empty())
	b.apply({type = "end_turn"}); ok("la corsia si legge durante il turno dei soldati", b.current_team == 0 and b.corsia_di(z).size() == 5 and b.corsia_di(z)[0] == Vector2i(4, 7) and b.corsia_di(z)[4] == Vector2i(0, 7))
	b.apply({type = "end_turn"}); var vita := s(b, 1).hp; a = cpu.choose(b); ev = b.apply(a); var urto: Dictionary = di(ev, "run_over")[0]
	ok("al turno dopo parte: %d danni, e chi c'era vola di lato" % Bestiario.TRAVOLTO, a.type == "charge" and s(b, 1).hp == vita - Bestiario.TRAVOLTO and urto.from == Vector2i(0, 7) and s(b, 1).cell != Vector2i(0, 7) and s(b, 1).cell == urto.to and z.cell == Vector2i(0, 7))
	ok("poi trova il bordo e resta stordito", di(ev, "crash").size() == 1 and di(ev, "crash")[0].contro == "muro" and z.stordito and di(ev, "step").all(func(e: Dictionary) -> bool: return e.corsa))
	ok("chi gli spara ha 15 in piu", b._malus(z) == -15); b.apply({type = "end_turn"}); b.apply({type = "end_turn"}); ok("e perde un turno intero", b.current_team == 1 and z.ap == 0 and not z.stordito); b.apply({type = "end_turn"}); b.apply({type = "end_turn"}); ok("solo uno", z.ap == 2)
	# schivata
	b = campo(1); z = morto(b, Vector2i(5, 7), T.CARRELLISTA); b.apply({type = "aim", unit = z.id, dir = Vector2i.LEFT}); b.apply({type = "end_turn"}); b.apply({type = "move", unit = 1, to = Vector2i(0, 8)}); b.apply({type = "end_turn"}); ev = b.apply({type = "charge", unit = z.id})
	ok("chi si sposta di lato non si fa niente, e lui va a sbattere", s(b, 1).hp == s(b, 1).max_hp and di(ev, "run_over").is_empty() and z.stordito and z.cell == Vector2i(0, 7))
	# soppresso
	b = campo(1); z = morto(b, Vector2i(5, 7), T.CARRELLISTA); b.apply({type = "aim", unit = z.id, dir = Vector2i.LEFT}); b.apply({type = "end_turn"}); z.soppresso = true; b.apply({type = "end_turn"}); ok("chi lo sopprime gli fa perdere la rincorsa", z.carica == Vector2i.ZERO and b.apply({type = "charge", unit = z.id}).is_empty())
	# muri, vetri, assi
	b = campo(1, 1, [[Vector2i(2, 7), Vector2i(3, 7)]]); z = morto(b, Vector2i(5, 7), T.CARRELLISTA); ok("con un muro in mezzo non prende la mira", b.allineati(z).is_empty())
	b = campo(1); z = morto(b, Vector2i(5, 7), T.CARRELLISTA); b._tz().metti_finestra(Vector2i(2, 7), Vector2i(3, 7)); z.carica = Vector2i.LEFT; ev = b.apply({type = "charge", unit = z.id})
	ok("contro una vetrina la manda in frantumi e si ferma li", di(ev, "crash")[0].contro == "vetro" and b._tz().finestra(Vector2i(2, 7), Vector2i(3, 7)) == Finestre.Stato.SCHEGGE and z.cell == Vector2i(3, 7) and z.stordito)
	b = campo(1); z = morto(b, Vector2i(2, 7), T.CARRELLISTA); s(b, 1).cell = Vector2i(1, 7); ok("a un passo non ha lo spazio per partire: morde", b.allineati(z).is_empty() and cpu.choose(b).type == "bite")
	b = campo(1); z = morto(b, Vector2i(12, 7), T.CARRELLISTA); ok("oltre %d caselle non arriva" % Bestiario.RINCORSA, b.allineati(z).is_empty())
	# altri morti in mezzo
	b = campo(1); z = morto(b, Vector2i(5, 7), T.CARRELLISTA); var v := morto(b, Vector2i(3, 7), T.VAGANTE); ok("un altro morto davanti non lo ferma: prende la mira lo stesso", b.allineati(z).has(Vector2i.LEFT)); z.carica = Vector2i.LEFT; v.hp = 2; ev = b.apply({type = "charge", unit = z.id})
	ok("e poi travolge anche lui", not v.is_alive() and di(ev, "run_over").size() == 2)
	b = campo(1); z = morto(b, Vector2i(5, 7), T.CARRELLISTA); v = morto(b, Vector2i(3, 7), T.BESTIONE); ok("dietro a un bestione lascia stare", b.allineati(z).is_empty()); z.carica = Vector2i.LEFT; ev = b.apply({type = "charge", unit = z.id}); ok("il bestione non si sposta e lo ferma", v.cell == Vector2i(3, 7) and v.hp == 4 - Bestiario.TRAVOLTO and z.cell == Vector2i(4, 7) and di(ev, "crash")[0].contro == "corpo")
	# in un corridoio stretto: niente posto di lato, si rompe una gamba
	b = campo(1); for q in 24: b.board.add_wall(Vector2i(q, 6), Vector2i(q, 7)); b.board.add_wall(Vector2i(q, 7), Vector2i(q, 8))
	z = morto(b, Vector2i(5, 7), T.CARRELLISTA); z.carica = Vector2i.LEFT; ev = b.apply({type = "charge", unit = z.id}); ok("senza posto di lato si rompe una gamba", di(ev, "run_over")[0].muro and di(ev, "wound")[0].tipo == Ferite.Tipo.FRATTURA and di(ev, "wound")[0].parte == Ferite.Parte.GAMBE and z.cell == Vector2i(1, 7) and di(ev, "crash")[0].contro == "corpo")
	# le guardie
	var presi := 0
	for sd in 12:
		b = campo(1, sd); z = morto(b, Vector2i(5, 7), T.CARRELLISTA); z.hp = 1; s(b, 1).verso = Vector2i.RIGHT; s(b, 1).guardia = true; z.carica = Vector2i.LEFT; z.cell = Vector2i(8, 7); s(b, 1).cell = Vector2i(0, 7); ev = b.apply({type = "charge", unit = z.id}); presi += int(not z.is_alive() and di(ev, "run_over").is_empty())
	ok("chi e in guardia puo fermarlo in corsa (%d su 12)" % presi, presi > 2)
	# si mette in fila da solo
	b = campo(1); z = morto(b, Vector2i(6, 8), T.CARRELLISTA); a = cpu.choose(b); b.apply(a); var a2 := cpu.choose(b); ok("se non e in linea ci si mette, e prende la mira nello stesso turno", a.type == "move" and a2.type == "aim")
	b.apply(a2); b.apply({type = "end_turn"}); b.apply({type = "end_turn"}); v = morto(b, Vector2i(20, 1), T.VAGANTE); ok("chi ha gia preso la mira parte prima di tutti", cpu.choose(b).type == "charge")
	b = campo(1); z = morto(b, Vector2i(13, 9), T.CARRELLISTA); for i in [0, 2, 3, 4]: s(b, i).cell = Vector2i(23, 13 + i); b._refresh_sight()
	b.board.add_wall(Vector2i(8, 7), Vector2i(9, 7)); z.meta = Vector2i(0, 7); z.verso = Vector2i.LEFT; s(b, 1).cell = Vector2i(5, 7); a = cpu.choose(b); b.apply(a); ok("troppo lontano per mirare: intanto si avvicina a dove la corsa sarebbe libera, senza perdere di vista la preda", a.type == "move" and z.verso == s(b, 1).cell - z.cell and CpuRazze._pista(b, z, s(b, 1).cell) != z.cell)
	# si rompe il collo su un filo
	b = campo(1); z = morto(b, Vector2i(5, 7), T.CARRELLISTA); b.trappole[Vector2i(3, 7)] = {tipo = Carte.Id.FILO, team = 0, celle = [Vector2i(3, 7)]}; z.hp = 3; z.carica = Vector2i.LEFT; ev = b.apply({type = "charge", unit = z.id}); ok("un filo a strappo lo ferma e lo stordisce", z.cell == Vector2i(3, 7) and z.stordito and di(ev, "crash")[0].contro == "filo")


func _finto() -> void:
	var b := campo(0); var z := morto(b, Vector2i(3, 7), T.FINTO); ok("in piedi sembra un vagante in tutto e per tutto", z.nome() == "Vagante" and z.dice() == Zombie.TIPI[T.VAGANTE].dice and z.max_hp == Zombie.TIPI[T.VAGANTE].vita and z.aspetto() == T.VAGANTE)
	z.hp = 0; b._cade(z); ok("cade e finge: sta fra i cadaveri come gli altri", z.finge and not z.is_alive() and z.id in b.corpi[Vector2i(3, 7)] and b.abbattuti == 1)
	s(b, 1).cell = Vector2i(2, 7); var vita := s(b, 1).hp; var ev := b.apply({type = "loot", unit = 1, to = Vector2i(3, 7)}); var e: Dictionary = di(ev, "grab")[0]; var n := b.zombie(e.unit)
	ok("chi lo fruga ci rimette le gambe: %d danno, un morso li e il turno finito" % Bestiario.FINTO_PRESA, s(b, 1).hp == vita - Bestiario.FINTO_PRESA and di(ev, "wound")[0].parte == Ferite.Parte.GAMBE and di(ev, "wound")[0].tipo == Ferite.Tipo.MORSO and s(b, 1).ap == 0)
	ok("adesso e in piedi, con %d di vita, e si vede chi e" % Bestiario.FINTO_VITA, n.is_alive() and n.hp == Bestiario.FINTO_VITA and n.nome() == "Finto morto" and n.cell == Vector2i(3, 7) and not b.corpi.has(Vector2i(3, 7)) and n.persona == z.persona)
	n.hp = 0; b._cade(n); ok("la seconda volta muore davvero", not n.finge)
	# stivali
	b = campo(0); z = morto(b, Vector2i(3, 7), T.FINTO); z.hp = 0; b._cade(z); s(b, 1).cell = Vector2i(2, 7); b.vesti[1] = {Ferite.Parte.GAMBE: 2}; vita = s(b, 1).hp; ev = b.apply({type = "loot", unit = 1, to = Vector2i(3, 7)}); ok("con gli stivali buoni non apre ferite", di(ev, "wound").is_empty() and s(b, 1).hp == vita and di(ev, "grab")[0].para)
	# il coltello prima
	b = campo(0); z = morto(b, Vector2i(3, 7), T.FINTO); z.hp = 0; b._cade(z); s(b, 1).cell = Vector2i(2, 7); ok("il coltello si offre su ogni cadavere vicino", b.finibili(s(b, 1)).size() == 1 and b.finibili(s(b, 1))[0] == Vector2i(3, 7)); ev = b.apply({type = "finish", unit = 1, to = Vector2i(3, 7)})
	ok("una coltellata lo finisce: 1 azione, zitta", ev[0].type == "finish" and ev[0].finto and not z.finge and s(b, 1).ap == 1 and di(ev, "noise").is_empty() and b.finibili(s(b, 1)).is_empty())
	ev = b.apply({type = "loot", unit = 1, to = Vector2i(3, 7)}); ok("e addosso ha la roba di chi c'e cascato", di(ev, "grab").is_empty() and di(ev, "found_item").any(func(q: Dictionary) -> bool: return q.cosa == "colpi" and q.quanti == Bestiario.FINTO_TASCHE.colpi))
	b = campo(0); z = morto(b, Vector2i(3, 7), T.VAGANTE); z.hp = 0; b._cade(z); s(b, 1).cell = Vector2i(2, 7); ev = b.apply({type = "finish", unit = 1, to = Vector2i(3, 7)}); ok("su un cadavere vero e solo un'azione spesa bene: adesso e sicuro", not ev[0].finto and b.certi.has(z.id) and b.corpi.has(Vector2i(3, 7)))
	# chi cade di lama, fuoco o esplosione non finge
	b = campo(0); z = morto(b, Vector2i(1, 7), T.FINTO); z.hp = 1; b.apply({type = "knife", unit = 1, target = z.id}); ok("abbattuto col coltello non finge", not z.is_alive() and not z.finge)
	b = campo(0); z = morto(b, Vector2i(9, 9), T.FINTO); z.hp = 1; b._esplode(Vector2i(9, 9)); ok("ne saltato in aria", not z.is_alive() and not z.finge)
	b = campo(0); z = morto(b, Vector2i(9, 9), T.FINTO); z.hp = 0; b._cade(z); ok("(a colpi si)", z.finge); b._esplode(Vector2i(9, 9)); ok("una granata sul cadavere toglie il dubbio", not z.finge and b.corpi.has(Vector2i(9, 9)))
	b = campo(0); z = morto(b, Vector2i(9, 9), T.FINTO); z.hp = 0; b._cade(z); b._tav().fuoco[Vector2i(9, 9)] = 4; b.apply({type = "end_turn"}); ok("anche il fuoco", not z.finge)
	# lasciato li
	b = campo(0); z = morto(b, Vector2i(9, 9), T.FINTO); z.hp = 0; b._cade(z); var v := morto(b, Vector2i(9, 9), T.VAGANTE); var dopo: Array[Dictionary] = []; b._nuova_orda(dopo); n = b.zombie(di(dopo, "gets_up")[0].unit)
	ok("chi e stato lasciato li si alza con l'orda dopo, li accanto se c'e qualcuno sopra", n.is_alive() and n.cell != Vector2i(9, 9) and (n.cell - Vector2i(9, 9)).length() < 2.0 and n.ap == 0 and v.is_alive())
	# la vedova
	b = campo(1); var w := morto(b, Vector2i(12, 9), T.VEDOVA); z = morto(b, Vector2i(13, 9), T.FINTO); z.hp = 0; b._cade(z); ev = b.apply({type = "raise", unit = w.id}); n = b.zombie(di(ev, "risen")[0].nuovo); n.hp = 0; b._cade(n); ok("rialzato dalla vedova non finge piu", n.nome() == "Finto morto" and not n.finge)


func _bruciato() -> void:
	var b := campo(1); var z := morto(b, Vector2i(8, 7), T.BRUCIATO); var ev := b.apply({type = "move", unit = z.id, to = Vector2i(5, 7)}); var f := b._tav().fuoco
	ok("lascia fuoco in ogni casella da cui passa, non dove sta", di(ev, "trail").size() == 3 and f.has(Vector2i(8, 7)) and f.has(Vector2i(7, 7)) and f.has(Vector2i(6, 7)) and not f.has(Vector2i(5, 7)))
	var vita := z.hp; b._passo(z, Vector2i(4, 7), []); z.cell = Vector2i(6, 7); b._brucia(z, []); ok("a lui il fuoco non fa niente", z.hp == vita); z.cell = Vector2i(5, 7)
	b.apply({type = "end_turn"}); ok("la scia brucia ancora nel turno dei soldati", f.has(Vector2i(7, 7))); var q := s(b, 1); q.cell = Vector2i(7, 6); vita = q.hp; b.apply({type = "move", unit = 1, to = Vector2i(7, 7)}); ok("e chi ci entra si scotta", q.hp == vita - Carte.MOLOTOV_DANNO)
	ev = b.apply({type = "end_turn"}); ok("poi si spegne", not f.has(Vector2i(7, 7))); ok("a ogni suo turno perde %d di vita" % Bestiario.CONSUMA, z.hp == z.max_hp - 1 and di(ev, "hurt").any(func(e: Dictionary) -> bool: return e.unit == z.id and e.causa == "brace"))
	for i in 8: b.apply({type = "end_turn"})
	ok("dopo cinque turni si consuma da solo, e dove cade resta il fuoco", not z.is_alive() and b.corpi.has(z.cell) and f.has(z.cell))
	b = campo(1); z = morto(b, Vector2i(1, 7), T.BRUCIATO); vita = s(b, 1).hp; ev = b.apply({type = "bite", unit = z.id, target = 1}); ok("chi morde prende fuoco dove sta", b._tav().fuoco.has(s(b, 1).cell) and s(b, 1).hp == vita - 1 and ev[1].type == "trail" and ev[1].preso == 1)
	b.apply({type = "end_turn"}); ok("e a inizio turno brucia", s(b, 1).hp <= vita - 2)
	b = campo(1); b._tav().barili[Vector2i(6, 6)] = true; b.board.add_crate(Vector2i(6, 6)); z = morto(b, Vector2i(9, 7), T.BRUCIATO); var g := morto(b, Vector2i(7, 5), T.CORRIDORE); ev = b.apply({type = "move", unit = z.id, to = Vector2i(6, 7)}); ok("i barili che sfiora saltano, con chi c'e intorno", di(ev, "boom").size() == 1 and not g.is_alive())
	b = campo(1); z = morto(b, Vector2i(8, 7), T.BRUCIATO); var v := morto(b, Vector2i(8, 8), T.VAGANTE); b.apply({type = "move", unit = z.id, to = Vector2i(5, 7)}); vita = v.hp; b.apply({type = "move", unit = v.id, to = Vector2i(8, 7)}); ok("il suo fuoco brucia anche gli altri morti", v.hp == vita - 1)


func _notti() -> void:
	var m := MappaSupermercatoZombie.new(); m.build_rules(); var vuote := 0; var finite := 0; var fatto := {}
	for sd in 4:
		var b := BattagliaMana.crea(m, m.tavola(m.board), 900 + sd, Battle.SQUAD); var c := [CpuSuperstite.new(), CpuOndate.new(sd)]; var n := 0
		while not b.is_over and n < 6000:
			n += 1; var ev := b.apply(c[b.current_team].choose(b)); vuote += int(ev.is_empty())
			if ev.is_empty(): break
			for e in ev: fatto[e.type] = fatto.get(e.type, 0) + 1
		finite += int(b.is_over)
	ok("quattro notti a orde intere, nessuna mossa rifiutata", finite == 4 and vuote == 0)
	ok("si sono visti tutti e tre all'opera %s" % [["lines_up", "charge", "crash", "grab", "gets_up", "trail"].map(func(k: String) -> String: return "%s %d" % [k, fatto.get(k, 0)])], ["lines_up", "charge", "trail"].all(func(k: String) -> bool: return fatto.has(k)) and (fatto.has("grab") or fatto.has("gets_up") or fatto.has("finish")))
	var x := BattagliaMana.crea(m, m.tavola(m.board), 7, Battle.SQUAD); var y := BattagliaMana.crea(m, m.tavola(m.board), 7, Battle.SQUAD); var c := [CpuSuperstite.new(), CpuOndate.new(7)]; var d := [CpuSuperstite.new(), CpuOndate.new(7)]
	for i in 700:
		if x.is_over: break
		x.apply(c[x.current_team].choose(x)); y.apply(d[y.current_team].choose(y))
	ok("stesso seme, stessa notte", x.units.size() == y.units.size() and range(x.units.size()).all(func(i: int) -> bool: return x.units[i].cell == y.units[i].cell and x.units[i].hp == y.units[i].hp)); m.free()


func _run() -> void:
	Presa.spenta = true   # qui si guardano gli effetti di un colpo a segno: i dadi della presa sono in prova_presa.gd
	await process_frame
	_carrellista(); _finto(); _bruciato(); Presa.spenta = false; _notti()
	print("ERRORI: ", bad); quit(1 if bad else 0)
