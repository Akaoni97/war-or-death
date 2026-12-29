extends SceneTree
## Sopravvivenza zombie: le regole, senza scena. In fondo, qualche notte intera giocata da due computer.
var bad := 0
const LONTANO := Vector2i(23, 17)


func _init() -> void: _run()
func ok(n: String, v: bool) -> void:
	print("OK      " if v else "ERRORE  ", n)
	if not v: bad += 1
func di(ev: Array[Dictionary], t: String) -> Array: return ev.filter(func(e: Dictionary) -> bool: return e.type == t)
func s(b: BattagliaZombie, i: int) -> UnitaCarte: return b.units[i]


## Campo aperto: cinque soldati in colonna a sinistra, nessun morto, niente da frugare se non detto.
func campo(sd := 1, casse := [], posti := {}) -> BattagliaZombie:
	var t := TavolaCarte.new(Vector2i(24, 18)); for c: Vector2i in posti: if posti[c] != "scaffale": t.add_crate(c)
	for c: Vector2i in casse: t.add_crate(c)
	var us: Array[Unit] = []
	for i in 5: us.append(UnitaCarte.new(i, 0, Unit.Role.ASSAULT, Vector2i(0, i * 2)))
	var b := BattagliaZombie.new(t, us, sd, casse, posti)
	b.units.resize(5); b.mazzi[0].clear(); b._visible = [{}, {}]; b.ricordi = [{}, {}]
	for u: UnitaCarte in b.units: u.verso = Vector2i.ZERO; u.mano.clear(); u.scudo = 0
	b._refresh_sight(); return b


func morto(b: BattagliaZombie, c: Vector2i, tipo := Zombie.Tipo.VAGANTE) -> UnitaZombie: var z := b._nuovo(tipo, c); z.start_turn(); b._refresh_sight(); return z


func _colpi() -> void:
	var b := campo(); var z := morto(b, Vector2i(4, 0)); z.hp = 90; z.max_hp = 90
	ok("si parte con %d colpi e una benda" % Zombie.COLPI, b.colpi[0] == Zombie.COLPI and b.bende[0] == Scorte.BENDE)
	b.apply({type = "shoot", unit = 0, target = z.id}); ok("sparare costa un colpo", b.colpi[0] == Zombie.COLPI - 1)
	b = campo(); z = morto(b, Vector2i(4, 0)); b.colpi[0] = 0
	ok("a secco non si spara, non si fa la guardia, non si sopprime", b.apply({type = "shoot", unit = 0, target = z.id}).is_empty() and b.apply({type = "guard", unit = 0}).is_empty() and b.sopprimibili(s(b, 0)).is_empty())
	z.cell = Vector2i(1, 0); z.hp = 1; var ev := b.apply({type = "knife", unit = 0, target = z.id})
	ok("il coltello funziona lo stesso, muto", not di(ev, "knife").is_empty() and not z.is_alive() and b.allarme == 0 and b.ultimo_rumore == BattagliaTattica.NESSUNA)
	s(b, 1).cell = Vector2i(0, 1); b.colpi[1] = 3; ev = b.apply({type = "give", unit = 1, target = 0})
	ok("si passano %d colpi al compagno accanto" % Zombie.COLPI_PASSATI, b.colpi[0] == 2 and b.colpi[1] == 1 and s(b, 1).ap == 1 and di(ev, "give").size() == 1)
	ok("non a chi e lontano, non a se stessi, non ai morti", b.apply({type = "give", unit = 1, target = 3}).is_empty() and b.apply({type = "give", unit = 1, target = 1}).is_empty() and b.apply({type = "give", unit = 1, target = z.id}).is_empty())
	b.colpi[1] = 0; ok("non si passa quello che non si ha", b.apply({type = "give", unit = 1, target = 0}).is_empty())
	b = campo(); s(b, 0).verso = Vector2i.RIGHT; b.apply({type = "guard", unit = 0}); b.colpi[0] = 1; b.apply({type = "end_turn"}); z = morto(b, Vector2i(7, 0)); z.hp = 50
	var spari := 0
	for x in [6, 5, 7, 6]: z.ap = 2; spari += di(b.apply({type = "move", unit = z.id, to = Vector2i(x, 0)}), "shot").size()
	ok("la guardia spara e consuma, poi tace", spari == 1 and b.colpi[0] == 0)


func _roba() -> void:
	var cosa := {}; var N := 400
	for sd in N:
		var b := campo(sd, [Vector2i(1, 0)], {Vector2i(1, 2): "farmacia"}); b.bende[1] = 0; b.nascosti.clear(); b.apply({type = "search", unit = 0, to = Vector2i(1, 0)}); b.apply({type = "search", unit = 1, to = Vector2i(1, 2)})
		cosa.militare = cosa.get("militare", 0) + int(b.colpi[0] == Zombie.COLPI + Zombie.COLPI_TROVATI); cosa.farmaci = cosa.get("farmaci", 0) + int(b.bende[1] + b.antidoti[1] + b.stecche[1] + ((b.units[1] as UnitaCarte).mano + (b.units[1] as UnitaCarte).zaino).count(Carte.Id.KIT) > 0)
	ok("nelle casse di legno un po' di tutto, colpi piu spesso di ogni altra cosa (%d%%); ai farmaci solo roba medica (%d%%)" % [100 * cosa.militare / N, 100 * cosa.farmaci / N], cosa.militare > N / 4 and Zombie.MISTO.max() == Zombie.MISTO[Zombie.Roba.COLPI] and Zombie.MISTO.count(Zombie.MISTO.max()) == 1 and Zombie.MISTO.reduce(func(x: int, y: int) -> int: return x + y) == 100 and cosa.farmaci == N)
	var b := campo(1, [], {Vector2i(0, 0): "scaffale", Vector2i(1, 2): "ufficio"}); s(b, 0).mano.assign([Carte.Id.PIASTRA, Carte.Id.PIASTRA, Carte.Id.PIASTRA])
	ok("lo scaffale si fruga stando li, anche con la mano piena", Vector2i(0, 0) in b.casse_vicine(s(b, 0)) and not b.apply({type = "search", unit = 0, to = Vector2i(0, 0)}).is_empty())
	ok("una volta sola", b.apply({type = "search", unit = 0, to = Vector2i(0, 0)}).is_empty())
	var z := morto(b, Vector2i(1, 4)); z.hp = 0; b._cade(z); ok("anche un cadavere si fruga, una volta", not b.apply({type = "loot", unit = 2, to = z.cell}).is_empty() and b.apply({type = "loot", unit = 2, to = z.cell}).is_empty())
	b.allarme = b.soglia; b.casse[Vector2i(1, 2)] = false; b.apply({type = "end_turn"}); ok("nessuno paracaduta rifornimenti", not b.casse[Vector2i(1, 2)])


func _morsi() -> void:
	var b := campo(); b.bende[0] = 0; b.apply({type = "end_turn"}); var z := morto(b, Vector2i(1, 0)); var vita := s(b, 0).hp; var ev := b.apply({type = "bite", unit = z.id, target = 0})
	ok("il morso toglie vita e apre una ferita", di(ev, "bite").size() == 1 and s(b, 0).hp == vita - 2 and s(b, 0).sangue > 0)
	ok("un morso solo per turno", b.apply({type = "bite", unit = z.id, target = 0}).is_empty())
	z.cell = LONTANO; vita = s(b, 0).hp; s(b, 0).max_hp = 30; s(b, 0).hp = 30
	for i in 12: b.current_team = 1; b.apply({type = "end_turn"}); for m: UnitaZombie in b.living(1): m.cell = LONTANO
	ok("senza benda non smette mai (-%d in 12 turni)" % (30 - s(b, 0).hp), s(b, 0).hp == 18 and s(b, 0).sangue > 0)
	b.current_team = 0; s(b, 0).ap = 2; ok("senza bende niente fasciatura", b.apply({type = "bandage", unit = 0}).is_empty())
	b.bende[0] = 1; b.apply({type = "bandage", unit = 0}); ok("la benda la chiude e si consuma", s(b, 0).sangue == 0 and b.bende[0] == 0)
	s(b, 1).cell = Vector2i(0, 1); s(b, 0).sangue = 99; b.bende[1] = 1; s(b, 1).ap = 2; b.apply({type = "bandage", unit = 1, target = 0}); ok("si fascia anche il compagno accanto", s(b, 0).sangue == 0 and b.bende[1] == 0)
	b = campo(); z = morto(b, Vector2i(3, 0)); z.hp = 9; for i in 4: s(b, 0).ap = 2; s(b, 0).has_shot = false; b.apply({type = "shoot", unit = 0, target = z.id})
	ok("i morti non sanguinano", z.sangue == 0)
	b = campo(); b.apply({type = "end_turn"}); var u := morto(b, Vector2i(1, 0), Zombie.Tipo.URLATORE); ok("l'urlatore non morde", b.apply({type = "bite", unit = u.id, target = 0}).is_empty())
	var lontano := morto(b, Vector2i(10, 0)); lontano.verso = Vector2i.RIGHT; lontano.meta = BattagliaTattica.NESSUNA; ev = b.apply({type = "scream", unit = u.id})
	ok("ma urla: chi e in giro viene, e l'allarme sale", di(ev, "scream").size() == 1 and lontano.meta == s(b, 0).cell and b.allarme == Zombie.URLO_ALLARME)


func _infezione() -> void:
	var b := campo(); b.apply({type = "end_turn"}); var z := morto(b, Vector2i(1, 0)); s(b, 0).hp = 1; b.colpi[0] = 3; b.apply({type = "bite", unit = z.id, target = 0})
	ok("chi muore di morso resta a terra", s(b, 0).a_terra > 0 and b.infetti.has(0))
	var quanti := 0; var turni := 0
	while quanti == 0 and turni < 6:
		z.hp = 0
		for m in b.living(1): m.hp = 0
		var ev := b.apply({type = "end_turn"}); quanti = di(ev, "rises").size(); if b.current_team == 1: turni += 1
	var r := b.units.filter(func(x: Unit) -> bool: return x is UnitaZombie and (x as UnitaZombie).era >= 0)
	ok("dopo %d turni si rialza da zombie, con le sue tasche" % turni, turni == Zombie.RIALZA and r.size() == 1 and r[0].team == 1 and r[0].tasche.colpi == 3 and b.a_terra(0).is_empty())
	b = campo(); b.units[1].role = Unit.Role.MEDIC; b.apply({type = "end_turn"}); z = morto(b, Vector2i(1, 0)); s(b, 0).hp = 1; b.apply({type = "bite", unit = z.id, target = 0}); z.hp = 0; b.apply({type = "end_turn"})
	s(b, 1).cell = Vector2i(0, 1); var ev2 := b.apply({type = "revive", unit = 1, target = 0}); var alzati := 0
	for i in 8:
		for m in b.living(1): m.hp = 0
		alzati += di(b.apply({type = "end_turn"}), "rises").size()
	ok("se il Medico arriva prima, no", not ev2.is_empty() and s(b, 0).is_alive() and alzati == 0)


## Chi e in guardia spara anche al morto che vedeva gia, se si avvicina. Uno solo.
func _guardia() -> void:
	var b := campo(); var z := morto(b, Vector2i(5, 0)); z.hp = 90; z.max_hp = 90; s(b, 0).verso = Vector2i.RIGHT; b._refresh_sight(); b.apply({type = "guard", unit = 0}); b.current_team = 1
	ok("il morto era gia in vista e a tiro", b._sorveglia(s(b, 0), z.cell) and s(b, 0).guardia)
	var ev := b.apply({type = "move", unit = z.id, to = Vector2i(4, 0)}); ok("si avvicina: la guardia gli spara, una volta sola", di(ev, "shot").size() == 1 and ev.any(func(e: Dictionary) -> bool: return e.get("guardia", false)) and not s(b, 0).guardia)
	z.start_turn(); ok("e dopo non spara piu", di(b.apply({type = "move", unit = z.id, to = Vector2i(3, 0)}), "shot").is_empty())
	b = campo(); z = morto(b, Vector2i(4, 0)); z.hp = 90; s(b, 0).verso = Vector2i.RIGHT; b._refresh_sight(); b.apply({type = "guard", unit = 0}); b.current_team = 1
	ok("se si allontana no", di(b.apply({type = "move", unit = z.id, to = Vector2i(5, 0)}), "shot").is_empty() and s(b, 0).guardia)
	b = campo(); z = morto(b, Vector2i(4, 0)); z.hp = 90; s(b, 0).verso = Vector2i.LEFT; b._refresh_sight(); s(b, 0).guardia = true; b.current_team = 1
	ok("alle spalle no: si guarda solo davanti", di(b.apply({type = "move", unit = z.id, to = Vector2i(3, 0)}), "shot").is_empty())
	b = campo(); var lontano: int = s(b, 0).gittata() + 1; z = morto(b, Vector2i(lontano, 0)); z.hp = 90; s(b, 0).verso = Vector2i.RIGHT; b._refresh_sight(); s(b, 0).guardia = true; b.current_team = 1
	ok("da lontano, appena entra a tiro", di(b.apply({type = "move", unit = z.id, to = Vector2i(lontano - 1, 0)}), "shot").size() == 1)


func _rumore() -> void:
	var b := campo(); var vicino := morto(b, Vector2i(5, 2)); var lontano := morto(b, Vector2i(20, 16)); vicino.hp = 9
	for z in [vicino, lontano]: z.meta = BattagliaTattica.NESSUNA; z.verso = Vector2i.RIGHT
	b.apply({type = "shoot", unit = 0, target = vicino.id}); ok("lo sparo attira chi e vicino, non chi sta dall'altra parte", vicino.meta == s(b, 0).cell and lontano.meta == BattagliaTattica.NESSUNA)
	b.allarme = b.soglia; b.ultimo_rumore = Vector2i(0, 0); var ev := b.apply({type = "end_turn"}); var o := di(ev, "horde")
	ok("allarme pieno: arriva l'orda (%d) e la barra si svuota" % (o[0].quanti if not o.is_empty() else 0), o.size() == 1 and o[0].quanti == Zombie.ORDA[0] + Zombie.ORDA[1] and b.allarme == 0)
	var male := 0
	for i in range(7, b.units.size()):
		var c: Vector2i = b.units[i].cell
		if b.living(0).any(func(u: Unit) -> bool: return (u.cell - c).length_squared() < Zombie.LONTANI ** 2): male += 1
	ok("entrano dai bordi, mai addosso, anche se li si sorveglia tutti", male == 0 and b.units.size() > 7)
	b = campo(); for i in 40: b._entra(Zombie.Tipo.VAGANTE)
	ok("mai piu di %d in piedi" % Zombie.MASSIMI, b.living(1).size() == Zombie.MASSIMI)
	ok("piu tardi e, piu corridori", range(1, 101).filter(func(d: int) -> bool: return Zombie.quale(15, d) == Zombie.Tipo.CORRIDORE).size() > range(1, 101).filter(func(d: int) -> bool: return Zombie.quale(1, d) == Zombie.Tipo.CORRIDORE).size())


func _uscita() -> void:
	var b := campo(); var ev: Array[Dictionary] = []
	while b.round_number <= Zombie.ROUND_USCITA:
		ok("round %d: ancora chiusa" % b.round_number, false) if not b.uscita.is_empty() else null
		for m in b.living(1): m.hp = 0
		ev = b.apply({type = "end_turn"})
	ok("dopo %d round si apre l'uscita, sul bordo e non addosso" % Zombie.ROUND_USCITA, b.uscita.size() == Zombie.USCITA_LARGA and di(ev, "exit").size() == 1 and b.uscita.all(func(c: Vector2i) -> bool: return c.x in [0, 23] or c.y in [0, 17]))
	ok("finire i morti non chiude la notte", not b.is_over)
	for m in b.living(1): m.hp = 0
	var e := b.uscita[1]; var dentro := e + (Vector2i(1, 0) if e.x == 0 else (Vector2i(-1, 0) if e.x == 23 else (Vector2i(0, 1) if e.y == 0 else Vector2i(0, -1))))
	s(b, 0).cell = dentro; ev = b.apply({type = "move", unit = 0, to = e}); ok("chi ci arriva e salvo e lascia la mappa", b.salvi == [0] and di(ev, "escaped").size() == 1 and not s(b, 0).is_alive() and b.a_terra(0).is_empty() and not b.is_over)
	for i in range(1, 5): s(b, i).hp = 0; b._cade(s(b, i))
	s(b, 4).hp = 1; s(b, 4).cell = dentro; ev = b.apply({type = "move", unit = 4, to = e}); ok("usciti gli ultimi, vinta", b.is_over and b.winner == 0 and di(ev, "over").size() == 1)
	b = campo(); b.apply({type = "end_turn"}); for i in range(1, 5): s(b, i).hp = 0
	var z := morto(b, Vector2i(1, 0)); s(b, 0).hp = 1; ev = b.apply({type = "bite", unit = z.id, target = 0}); ok("se cadono tutti, persa", b.is_over and b.winner == 1)


func _notti() -> void:
	var m := MappaSupermercatoZombie.new(); m.build_rules(); var stesse := []; var vuote := 0; var finite := 0
	for sd in [3, 3, 8, 21]:
		var b := BattagliaZombie.crea(m, m.tavola(m.board), sd, Battle.SQUAD); var c := [CpuSuperstite.new(), CpuZombie.new(sd)]; var n := 0; var storia := []
		for p: Vector2i in Zombie.DOVE[m.nome]: if b.board.is_walkable(p) != (Zombie.DOVE[m.nome][p] in ["scaffale", "farmacia"]): vuote += 100
		while not b.is_over and n < 4000: n += 1; var a: Dictionary = c[b.current_team].choose(b); storia.append(a); vuote += int(b.apply(a).is_empty())
		finite += int(b.is_over); stesse.append(storia)
	ok("quattro notti intere finiscono, senza mosse rifiutate", finite == 4 and vuote == 0)
	ok("stesso seme, stessa notte", stesse[0] == stesse[1])
	ok("ogni posto da frugare si raggiunge", _raggiunti(m)); m.free()


func _raggiunti(m: Mappa) -> bool:
	var passi := Cpu.distances(m.board, [m.board.size / 2] as Array[Vector2i])
	for p: Vector2i in Zombie.DOVE[m.nome].keys() + m.casse_carte:
		if passi.has(p): continue
		if not Board.DIRS.any(func(d: Vector2i) -> bool: return passi.has(p + d) and not m.board.has_wall(p, p + d)): print("irraggiungibile ", p); return false
	return true


func _run() -> void:
	Presa.spenta = true   # qui si guardano gli effetti di un colpo a segno: i dadi della presa sono in prova_presa.gd
	_colpi(); _roba(); _morsi(); _infezione(); _guardia(); _rumore(); _uscita(); Presa.spenta = false; _notti()
	print("--- %d errori" % bad); quit(1 if bad else 0)
