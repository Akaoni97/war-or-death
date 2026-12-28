extends SceneTree
## I mestieri dei morti (Bestiario, BattagliaOrda, CpuOrda), senza scena. In fondo, qualche notte intera giocata da due computer.
var bad := 0
const T := Zombie.Tipo


func _init() -> void: _run()
func ok(n: String, v: bool) -> void:
	print("OK      " if v else "ERRORE  ", n)
	if not v: bad += 1
func di(ev: Array[Dictionary], t: String) -> Array: return ev.filter(func(e: Dictionary) -> bool: return e.type == t)
func s(b: BattagliaOrda, i: int) -> UnitaCarte: return b.units[i]


## Campo aperto: cinque soldati in colonna a sinistra che vedono ovunque, nessun morto. turno: 0 dei soldati, 1 dei morti.
func campo(turno := 0, sd := 1, muri := []) -> BattagliaOrda:
	var t := TavolaZombie.new(Vector2i(24, 18)); for m: Array in muri: t.add_wall(m[0], m[1])
	var us: Array[Unit] = []
	for i in 5: us.append(UnitaCarte.new(i, 0, Unit.Role.ASSAULT, Vector2i(0, 4 + i * 3)))
	var b := BattagliaOrda.new(t, us, sd, [], {})
	b.units.resize(5); b.mazzi[0].clear(); b._visible = [{}, {}]; b.ricordi = [{}, {}]; b.current_team = turno
	for u: UnitaCarte in b.units: u.verso = Vector2i.ZERO; u.mano.clear(); u.scudo = 0; u.hp = u.max_hp
	b._refresh_sight(); return b


func morto(b: BattagliaOrda, c: Vector2i, tipo: Zombie.Tipo) -> UnitaZombie: var z := b._nuovo(tipo, c); z.start_turn(); z.verso = Vector2i.ZERO; b._refresh_sight(); return z


func _razze() -> void:
	ok("diciassette razze e i tre del Colosso, ognuno con vita, passo e una riga che la spiega", Zombie.TIPI.size() == 20 and T.values().all(func(t: int) -> bool: return Zombie.TIPI[t].vita > 0 and (Zombie.TIPI[t].passo > 0 or t == T.BOZZO) and Zombie.TIPI[t].dice != ""))
	ok("i boss hanno 6 di vita, piu di tutti gli altri. Il Colosso 16", Zombie.TIPI[T.COLOSSO].vita == 16 and T.values().all(func(t: int) -> bool: return t == T.COLOSSO or (Zombie.TIPI[t].vita == 6 if t in Bestiario.BOSS else Zombie.TIPI[t].vita < 6)))
	ok("il cane ha 1 di vita ed e il piu veloce, il bestione e lento e grosso", Zombie.TIPI[T.CANE].vita == 1 and T.values().all(func(t: int) -> bool: return Zombie.TIPI[t].passo <= Zombie.TIPI[T.CANE].passo) and Zombie.TIPI[T.BESTIONE].passo == 1)
	var chi := {}; for d in range(1, 101): chi[Zombie.quale(15, d)] = true
	ok("all'uscita arriva di tutto, ma mai un boss a caso", chi.size() == 9 and Bestiario.BOSS.all(func(t: int) -> bool: return not chi.has(t)) or chi.size() == 8 and not chi.has(T.STRISCIANTE))
	var b := campo(); var prima := b.units.size(); b._entra(T.CANE); ok("i cani arrivano in due, vicini", b.units.size() == prima + 2 and (b.units[-1].cell - b.units[-2].cell).length() < 3.0)
	b = campo(); var a := morto(b, Vector2i(5, 4), T.VAGANTE); var c := morto(b, Vector2i(5, 7), T.CANE); var g := morto(b, Vector2i(5, 10), T.BESTIONE)   # un po' lontani: da vicino il tetto del 96 nasconde la differenza
	ok("al cane si mira peggio, al bestione meglio", b.tiro_noto(s(b, 1), c).chance == b.tiro_noto(s(b, 0), a).chance - 15 and b.tiro_noto(s(b, 2), g).chance == b.tiro_noto(s(b, 0), a).chance + 10)


func _gonfio() -> void:
	var b := campo(); var z := morto(b, Vector2i(5, 5), T.GONFIO); var v := morto(b, Vector2i(6, 5), T.VAGANTE); var h := morto(b, Vector2i(6, 6), T.GONFIO); var w := morto(b, Vector2i(7, 7), T.VAGANTE); w.hp = 2
	z.hp = 0; b._cade(z); var ev: Array[Dictionary] = []; b._conseguenze(ev)
	ok("il gonfio scoppia su chi ha attorno, e ne fa scoppiare un altro", di(ev, "burst").size() == 2 and not h.is_alive() and not v.is_alive() and not w.is_alive())
	ok("di lui non resta niente da frugare", not b.corpi.has(Vector2i(5, 5)) and not b.corpi.has(Vector2i(6, 6)) and b.corpi.has(w.cell))
	b = campo(1); z = morto(b, Vector2i(1, 4), T.GONFIO); var vita := s(b, 0).hp; var a := CpuOrda.new().choose(b); ev = b.apply(a)
	ok("se arriva addosso a qualcuno si fa scoppiare da solo", a.type == "burst" and not z.is_alive() and s(b, 0).hp == vita - Bestiario.SCOPPIO and di(ev, "eliminated").size() == 1)
	b = campo(1); z = morto(b, Vector2i(4, 4), T.GONFIO); ok("da lontano no", b.apply({type = "burst", unit = z.id}).is_empty() and z.is_alive())
	b = campo(1, 1, [[Vector2i(0, 4), Vector2i(1, 4)]]); z = morto(b, Vector2i(1, 4), T.GONFIO); ok("un muro ripara dallo scoppio", b.addosso(z).is_empty())
	b = campo(1); for i in 5: s(b, i).hp = 1; s(b, i).cell = Vector2i(i % 3, i / 3)
	z = morto(b, Vector2i(1, 1), T.GONFIO); s(b, 4).cell = Vector2i(2, 1); b.apply({type = "burst", unit = z.id}); ok("se porta via tutti, la notte e finita", b.is_over and b.winner == 1)


func _bestione() -> void:
	var b := campo(1); var z := morto(b, Vector2i(6, 7), T.BESTIONE); s(b, 1).cell = Vector2i(5, 7); var vita := s(b, 1).hp; var ev := b.apply({type = "bite", unit = z.id, target = 1})
	ok("il pugno del bestione fa 3 e scaraventa indietro", s(b, 1).hp == vita - 3 and s(b, 1).cell == Vector2i(4, 7) and not di(ev, "push")[0].muro and di(ev, "wound").is_empty())
	b = campo(1); z = morto(b, Vector2i(1, 7), T.BESTIONE); ev = b.apply({type = "bite", unit = z.id, target = 1})
	ok("contro il bordo si rompe un osso", s(b, 1).cell == Vector2i(0, 7) and di(ev, "push")[0].muro and di(ev, "wound")[0].tipo == Ferite.Tipo.FRATTURA)
	b = campo(1); z = morto(b, Vector2i(1, 7), T.BESTIONE); s(b, 1).hp = 1; b.apply({type = "bite", unit = z.id, target = 1}); ok("chi muore di pugno non si rialza", not s(b, 1).is_alive() and not b.infetti.has(1))
	b = campo(1); b._tz().metti_finestra(Vector2i(9, 9), Vector2i(10, 9)); z = morto(b, Vector2i(10, 9), T.BESTIONE); b.apply({type = "smash", unit = z.id, to = Vector2i(9, 9)}); ok("una finestra la porta via in un colpo", b._tz().finestra(Vector2i(9, 9), Vector2i(10, 9)) == Finestre.Stato.PULITA)


func _cane() -> void:
	var b := campo(1); var z := morto(b, Vector2i(1, 4), T.CANE); var ev := b.apply({type = "bite", unit = z.id, target = 0}); ok("il cane azzanna sempre le gambe", ev[0].damage == 1 and ev[0].parte == Ferite.Parte.GAMBE and s(b, 0).sangue > 0)
	b = campo(1); b._tz().metti_finestra(Vector2i(9, 9), Vector2i(10, 9), Finestre.Stato.PULITA); z = morto(b, Vector2i(10, 9), T.CANE); b.apply({type = "climb", unit = z.id, to = Vector2i(9, 9)}); ok("salta le finestre senza fermarsi", z.cell == Vector2i(9, 9) and z.ap == 1)
	var quanti := 0; var pezzi := 0
	for sd in 200:
		b = campo(0, sd); z = morto(b, Vector2i(1, 4), T.VAGANTE); z.hp = 1; ev = b.apply({type = "knife", unit = 0, target = z.id}); quanti += di(ev, "crawls").size()
		if not di(ev, "crawls").is_empty(): var m := b.zombie(di(ev, "crawls")[0].nuovo); pezzi += int(m.tipo == T.STRISCIANTE and m.cell == Vector2i(1, 4) and m.is_alive() and m.fermo and not b.corpi.has(m.cell))
	ok("un vagante su cinque continua a strisciare (%d su 200), al posto del cadavere" % quanti, quanti > 20 and quanti < 60 and pezzi == quanti)


func _vomito() -> void:
	var b := campo(1); var z := morto(b, Vector2i(4, 4), T.VOMITATORE); b.vesti[0] = {Ferite.Parte.BUSTO: 2}; var vita := s(b, 0).hp; var a := CpuOrda.new().choose(b); var ev := b.apply(a)
	ok("vomita da %d caselle: 1 danno e la protezione si scioglie" % Bestiario.VOMITO, a.type == "vomit" and s(b, 0).hp == vita - 1 and b.vesti[0].is_empty() and ev[0].sciolto == Ferite.Parte.BUSTO)
	ok("resta l'acido per terra, sotto e accanto", b.acido.has(Vector2i(0, 4)) and b.acido.size() == 2)
	ok("un turno si e uno no", b.apply({type = "vomit", unit = z.id, target = 0}).is_empty()); z.start_turn(); ok("...al prossimo turno riposa", b.vomitabili(z).is_empty()); z.start_turn(); ok("...poi ricomincia", b.vomitabili(z).size() == 1)
	b.apply({type = "end_turn"}); ok("chi ci comincia il turno si brucia", s(b, 0).hp == vita - 2)
	s(b, 1).cell = Vector2i(0, 5); b.acido = {Vector2i(1, 5): 3} as Dictionary[Vector2i, int]; vita = s(b, 1).hp; b.apply({type = "move", unit = 1, to = Vector2i(2, 5)}); ok("anche chi ci passa sopra", s(b, 1).hp == vita - 1 or not s(b, 1).cell == Vector2i(2, 5))
	z.cell = Vector2i(1, 5); vita = z.hp; z.cell = Vector2i(1, 5); b._passo(z, Vector2i(2, 5), []); ok("ai morti non fa niente", z.hp == vita)
	for i in 6: b.current_team = i % 2; b._end_turn()
	ok("poi si asciuga", b.acido.is_empty())
	b = campo(1); z = morto(b, Vector2i(9, 4), T.VOMITATORE); ok("troppo lontano no", b.vomitabili(z).is_empty())
	b = campo(1, 1, [[Vector2i(1, 4), Vector2i(2, 4)]]); z = morto(b, Vector2i(3, 4), T.VOMITATORE); ok("attraverso un muro no", s(b, 0) not in b.vomitabili(z))


func _corazzato() -> void:
	var b := campo(); var z := morto(b, Vector2i(4, 4), T.CORAZZATO); z.verso = Vector2i.LEFT; ok("di fronte lo scudo para 1 danno", b.tiro_noto(s(b, 0), z).damage == Battle.DAMAGE - 1 and b.tiro_noto(s(b, 0), z).scudato)
	z.verso = Vector2i.UP; ok("di fianco no", b.tiro_noto(s(b, 0), z).damage >= Battle.DAMAGE); z.verso = Vector2i.LEFT; z.cell = Vector2i(1, 4); b._refresh_sight()
	b.apply({type = "knife", unit = 0, target = z.id}); ok("il coltello passa lo stesso", z.hp == z.max_hp - Coltello.DANNO)
	for sd in 30:
		b = campo(0, sd); z = morto(b, Vector2i(4, 4), T.CORAZZATO); z.verso = Vector2i.LEFT; var ev := b.apply({type = "shoot", unit = 0, target = z.id})
		if ev[0].hit: ok("il tiro toglie quello che diceva l'anteprima", z.hp == z.max_hp - 1); break


func _macellaio() -> void:
	var b := campo(1); var z := morto(b, Vector2i(5, 7), T.MACELLAIO); var vita := s(b, 1).hp; s(b, 0).cell = Vector2i(20, 0); s(b, 2).cell = Vector2i(20, 17); var cpu := CpuOrda.new(); var a := cpu.choose(b); var ev := b.apply(a)
	ok("il macellaio aggancia da lontano e tira a se", a.type == "hook" and s(b, 1).cell == Vector2i(4, 7) and di(ev, "hook")[0].from == Vector2i(0, 7) and s(b, 1).hp == vita - 1)
	a = cpu.choose(b); ev = b.apply(a); ok("poi mannaia: 3 danni, un taglio e niente infezione", a.type == "bite" and ev[0].modo == "mannaia" and ev[0].damage == 3 and di(ev, "wound")[0].tipo == Ferite.Tipo.TAGLIO)
	z.start_turn(); ok("il gancio riposa un turno", b.agganciabili(z).is_empty())
	b = campo(1, 1, [[Vector2i(2, 7), Vector2i(3, 7)]]); z = morto(b, Vector2i(5, 7), T.MACELLAIO); ok("un muro lo ferma", s(b, 1) not in b.agganciabili(z))
	z.hp = 0; b._cade(z); s(b, 1).cell = Vector2i(4, 7); b.current_team = 0; ev = b.apply({type = "loot", unit = 1, to = z.cell}); var cose := di(ev, "found_item").map(func(e: Dictionary) -> String: return e.cosa)
	ok("addosso a un boss c'e sempre un'arma, colpi e medicine", "arma" in cose and "colpi" in cose and "benda" in cose)


func _vedova() -> void:
	var b := campo(1); var z := morto(b, Vector2i(12, 9), T.VEDOVA); ok("senza cadaveri non ha niente da rialzare", b.apply({type = "raise", unit = z.id}).is_empty())
	var cad := []
	for q: Array in [[Vector2i(13, 9), T.VAGANTE], [Vector2i(14, 9), T.CORRIDORE], [Vector2i(15, 9), T.VAGANTE], [Vector2i(20, 9), T.VAGANTE]]: var m := morto(b, q[0], q[1]); m.hp = 0; b._cade(m); b._da_spezzare.clear(); cad.append(m)
	var a := CpuOrda.new().choose(b); var ev := b.apply(a); var su := di(ev, "risen"); ok("rialza i due piu vicini, con %d di vita" % Bestiario.RIALZA_VITA, a.type == "raise" and su.size() == 2 and su[0].to == Vector2i(13, 9) and b.zombie(su[1].nuovo).tipo == T.CORRIDORE and b.zombie(su[0].nuovo).hp == Bestiario.RIALZA_VITA)
	ok("e i loro cadaveri non ci sono piu", b.corpi.size() == 2 and b.rialzabili(z).is_empty())
	b.corpi.erase(Vector2i(15, 9)); z.pausa = 0; ok("chi e stato frugato, o e lontano, resta giu", b.rialzabili(z).is_empty())


func _boss() -> void:
	var visti := {}; var giri := {}
	for sd in 6:
		var b := campo(1, sd)
		for i in 30:
			for z: UnitaCarte in b.living(1): z.cell = Vector2i(23, 17)
			for u: UnitaCarte in b.living(0): u.hp = u.max_hp
			for e in di(b.apply({type = "end_turn"}), "boss"): visti[e.tipo] = visti.get(e.tipo, 0) + 1; giri[b.round_number] = giri.get(b.round_number, 0) + 1
	ok("un boss al round %d e l'altro al %d, sempre tutti e due (%s)" % [Bestiario.BOSS_ROUND[0], Bestiario.BOSS_ROUND[1], giri], visti.size() == 2 and visti.values() == [6, 6] and giri.keys().all(func(r: int) -> bool: return r in Bestiario.BOSS_ROUND))


func _notti() -> void:
	var m := MappaSupermercatoZombie.new(); m.build_rules(); var vuote := 0; var finite := 0; var fatto := {}
	for sd in 5:
		var b := BattagliaOrda.crea(m, m.tavola(m.board), 700 + sd, Battle.SQUAD); var c := [CpuSuperstite.new(), CpuOrda.new(sd)]; var n := 0
		while not b.is_over and n < 5000:
			n += 1; var ev := b.apply(c[b.current_team].choose(b)); vuote += int(ev.is_empty())
			if ev.is_empty(): break
			for e in ev: fatto[e.type] = fatto.get(e.type, 0) + 1
		finite += int(b.is_over)
	ok("cinque notti intere, nessuna mossa rifiutata", finite == 5 and vuote == 0)
	ok("in cinque notti si e visto di tutto", ["vomit", "burst", "boss", "crawls", "bite", "horde"].all(func(k: String) -> bool: return fatto.has(k)))
	var x := BattagliaOrda.crea(m, m.tavola(m.board), 7, Battle.SQUAD); var y := BattagliaOrda.crea(m, m.tavola(m.board), 7, Battle.SQUAD); var c := CpuOrda.new(7); var d := CpuOrda.new(7)
	for i in 200:
		if x.current_team == 0: x.apply({type = "end_turn"}); y.apply({type = "end_turn"}); continue
		x.apply(c.choose(x)); y.apply(d.choose(y))
	ok("stesso seme, stessa notte", x.units.size() == y.units.size() and range(x.units.size()).all(func(i: int) -> bool: return x.units[i].cell == y.units[i].cell and x.units[i].hp == y.units[i].hp)); m.free()


func _run() -> void:
	Presa.spenta = true   # qui si guardano gli effetti di un colpo a segno: i dadi della presa sono in prova_presa.gd
	await process_frame
	_razze(); _gonfio(); _bestione(); _cane(); _vomito(); _corazzato(); _macellaio(); _vedova(); _boss(); Presa.spenta = false; _notti()
	print("ERRORI: ", bad); quit(1 if bad else 0)
