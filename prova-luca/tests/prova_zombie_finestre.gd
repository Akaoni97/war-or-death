extends SceneTree
## Sopravvivenza zombie: finestre da rompere, ripulire e scavalcare. Solo regole, senza scena.
var bad := 0


func _init() -> void: _run()
func ok(n: String, v: bool) -> void:
	print("OK      " if v else "ERRORE  ", n)
	if not v: bad += 1
func di(ev: Array[Dictionary], t: String) -> Array: return ev.filter(func(e: Dictionary) -> bool: return e.type == t)
func s(b: BattagliaZombie, i: int) -> UnitaCarte: return b.units[i]


## Un muro da cima a fondo tra x 3 e 4, con una finestra a y 4. Il soldato 0 ci sta attaccato, gli altri lontani.
func campo(sd := 1, stato := Finestre.Stato.INTERA) -> BattagliaZombie:
	var t := TavolaZombie.new(Vector2i(24, 18))
	for y in 18: if y != 4: t.add_wall(Vector2i(3, y), Vector2i(4, y))
	t.metti_finestra(Vector2i(3, 4), Vector2i(4, 4), stato)
	var us: Array[Unit] = []
	for i in 5: us.append(UnitaCarte.new(i, 0, Unit.Role.ASSAULT, Vector2i(3, 4) if i == 0 else Vector2i(0, 8 + i * 2)))
	var b := BattagliaZombie.new(t, us, sd, [], {}); b.units.resize(5); b.mazzi[0].clear(); b._visible = [{}, {}]; b.ricordi = [{}, {}]
	for u: UnitaCarte in b.units: u.verso = Vector2i.ZERO; u.mano.clear(); u.scudo = 0
	b._refresh_sight(); return b


func morto(b: BattagliaZombie, c: Vector2i, tipo := Zombie.Tipo.VAGANTE) -> UnitaZombie: var z := b._nuovo(tipo, c); z.start_turn(); z.verso = Vector2i.ZERO; b._refresh_sight(); return z


func _run() -> void:
	const DI_LA := Vector2i(4, 4); const DI_QUA := Vector2i(3, 4)
	var b := campo(); var t := b._tz()
	ok("dalla finestra si vede, dal muro no", t.has_line_of_sight(DI_QUA, Vector2i(9, 4)) and not t.has_line_of_sight(Vector2i(3, 9), Vector2i(9, 9)))
	ok("ma non ci si passa, e copre", not b.reachable(s(b, 0)).has(DI_LA) and t.is_covered(DI_QUA, Vector2i(9, 4)))
	var z := morto(b, DI_LA); ok("col vetro intero non ci si tocca", b.accoltellabili(s(b, 0)).is_empty() and b.mordibili(z).is_empty())
	ok("intera non si scavalca e non ha schegge da togliere", b.apply({type = "climb", unit = 0, to = DI_LA}).is_empty() and b.apply({type = "clear", unit = 0, to = DI_LA}).is_empty())
	z.cell = Vector2i(9, 4); z.meta = BattagliaTattica.NESSUNA; z.verso = Vector2i.RIGHT; var ev := b.apply({type = "smash", unit = 0, to = DI_LA})
	ok("romperla costa un'azione, fa rumore e chiama i morti", di(ev, "smash").size() == 1 and t.finestra(DI_QUA, DI_LA) == Finestre.Stato.SCHEGGE and s(b, 0).ap == 1 and b.allarme == Finestre.ALLARME and z.meta == DI_LA)
	b.apply({type = "clear", unit = 0, to = DI_LA}); ok("il fucile toglie le schegge", t.finestra(DI_QUA, DI_LA) == Finestre.Stato.PULITA and s(b, 0).ap == 0)
	s(b, 0).ap = 2; ev = b.apply({type = "climb", unit = 0, to = DI_LA}); ok("pulita: si passa senza un graffio", s(b, 0).cell == DI_LA and s(b, 0).ap == 1 and b.ferite[0].is_empty())
	var tagli := 0; var N := 300; var guanti := 0
	for sd in N:
		b = campo(sd, Finestre.Stato.SCHEGGE); b.apply({type = "climb", unit = 0, to = DI_LA}); tagli += int(b.ferite[0].has(Ferite.Parte.BRACCIA) and s(b, 0).sangue > 0)
		b = campo(sd, Finestre.Stato.SCHEGGE); b.vesti[0][Ferite.Parte.BRACCIA] = 3; b.apply({type = "climb", unit = 0, to = DI_LA}); guanti += int(b.ferite[0].is_empty())
	ok("sulle schegge ci si taglia le braccia (%d%%)" % (tagli * 100 / N), absi(tagli * 100 / N - Finestre.TAGLIO) < 9)
	ok("coi guanti mai", guanti == N)
	b = campo(1, Finestre.Stato.SCHEGGE); z = morto(b, DI_LA); var lame := b.accoltellabili(s(b, 0)).size(); b.current_team = 1; ok("rotta, ci si accoltella e ci si morde attraverso", lame == 1 and b.mordibili(z).size() == 1); b.current_team = 0
	ok("non si scavalca addosso a qualcuno", b.apply({type = "climb", unit = 0, to = DI_LA}).is_empty())
	b = campo(); z = morto(b, Vector2i(7, 4)); ev = b.apply({type = "shoot", unit = 0, target = z.id}); var i := ev.find_custom(func(e: Dictionary) -> bool: return e.type == "smash"); var j := ev.find_custom(func(e: Dictionary) -> bool: return e.type == "shot")
	ok("un colpo che ci passa la rompe, e si vede prima del colpo", i >= 0 and i < j and b._tz().finestra(DI_QUA, DI_LA) == Finestre.Stato.SCHEGGE)
	b = campo(); b.lame[0] = {quale = Arsenale.Arma.PIEDE, dura = 0}; b.apply({type = "smash", unit = 0, to = DI_LA}); ok("il piede di porco si porta via anche le schegge", b._tz().finestra(DI_QUA, DI_LA) == Finestre.Stato.PULITA)
	b = campo(); b._esplode(Vector2i(5, 4)); ok("uno scoppio vicino la fa saltare", b._tz().finestra(DI_QUA, DI_LA) == Finestre.Stato.SCHEGGE)
	b = campo(1, Finestre.Stato.PULITA); s(b, 0).mano.assign([Carte.Id.BARRICATA]); ev = b.apply({type = "card", unit = 0, card = 0, to = DI_LA})
	ok("ci si inchiodano le assi: non si vede e non si passa", not ev.is_empty() and not b._tz().has_line_of_sight(DI_QUA, Vector2i(9, 4)) and b.scavalcabili(s(b, 0)).is_empty())
	s(b, 1).cell = DI_QUA + Vector2i.UP; s(b, 0).ap = 2; ev = b.apply({type = "force", unit = 0, to = DI_LA})
	ok("tolte le assi, sotto c'e la finestra di prima", not ev.is_empty() and b._tz().finestra(DI_QUA, DI_LA) == Finestre.Stato.PULITA and b._tz().has_line_of_sight(DI_QUA, Vector2i(9, 4)) and not b.reachable(s(b, 0)).has(DI_LA))
	b = campo(1, Finestre.Stato.PULITA); b.ferite[0][Ferite.Parte.GAMBE] = {tipo = Ferite.Tipo.FRATTURA, chiusa = false, da = 0, febbre = false}; ok("con una gamba rotta non si scavalca", b.scavalcabili(s(b, 0)).is_empty())
	# i morti
	b = campo(); b.apply({type = "end_turn"}); for m in b.living(1): m.hp = 0
	z = morto(b, DI_LA); var cpu := CpuZombie.new(1); var fatte := []
	for k in 2: var a := cpu.choose(b); fatte.append(a.type); b.apply(a)
	ok("un morto la prende a manate: due per buttarla giu %s" % [fatte], fatte == ["smash", "smash"] and b._tz().finestra(DI_QUA, DI_LA) == Finestre.Stato.SCHEGGE)
	s(b, 0).cell = Vector2i(0, 4); z.ap = 2; z.fermo = false; z.accoltellato = false; b._refresh_sight(); z.meta = s(b, 0).cell; var a2 := cpu.choose(b); b.apply(a2)
	ok("poi la scavalca, si porta via le schegge e finisce li", a2.type == "climb" and z.cell == DI_QUA and z.ap == 0 and b._tz().finestra(DI_QUA, DI_LA) == Finestre.Stato.PULITA)
	b = campo(1, Finestre.Stato.PULITA); b.apply({type = "end_turn"}); z = morto(b, DI_LA, Zombie.Tipo.CORRIDORE); s(b, 0).cell = Vector2i(0, 4); b.apply({type = "climb", unit = z.id, to = DI_QUA}); ok("il corridore la salta e continua", z.cell == DI_QUA and z.ap == 1)
	b = campo(1, Finestre.Stato.PULITA); s(b, 0).cell = Vector2i(1, 4); s(b, 0).guardia = true; s(b, 0).verso = Vector2i.RIGHT; b.current_team = 1; z = morto(b, DI_LA); z.hp = 50; ev = b.apply({type = "climb", unit = z.id, to = DI_QUA})
	ok("chi fa la guardia lo aspetta di qua", di(ev, "climb").size() == 1)
	# la mappa vera
	var m := MappaSupermercatoZombie.new(); m.build_rules(); var tz := m.tavola(m.board); var male := 0
	for f in m.finestre: male += int(not tz.is_walkable(f[0]) or not tz.is_walkable(f[1]) or tz.finestra(f[0], f[1]) != Finestre.Stato.INTERA or m.walls.has(f) or m.walls.has([f[1], f[0]]))
	ok("%d finestre nel Supermercato, tutte con posto da una parte e dall'altra" % m.finestre.size(), m.finestre.size() == 14 and male == 0)
	var sm := MappaSupermercato.new(); sm.build_rules(); ok("le altre partite sul Supermercato hanno le stesse finestre (v0.92)", sm.walls.size() == m.walls.size() and sm.board.finestre.size() == 14 and sm.board._walls.size() == tz._walls.size()); m.free(); sm.free()
	print("--- %d errori" % bad); quit(1 if bad else 0)
