extends SceneTree
## PRESIDIO: la pianta regge? Dappertutto si arriva, ogni ingresso porta alla collina, si fruga dove si puo arrivare, si esce dalla metropolitana, e il computer finisce le sue notti.
var bad := 0
var m := MappaPresidio.new()
func ok(n: String, v: bool) -> void:
	print("OK      " if v else "ERRORE  ", n)
	if not v: bad += 1


func _init() -> void:
	m.build_rules(); var b := m.board; var t := m.tavola(b); var via: Array[Vector2i] = []; via.assign(m.partenze[0])
	ok("28x20, a piani, con la metropolitana scavata", b.size == Vector2i(28, 20) and b.suolo == 2 and b.quote.values().has(0) and b.quote.values().has(6))
	var passi := Cpu.distances(b, [via[0]] as Array[Vector2i]); var libere := 0; var chiuse := []
	for y in b.size.y: for x in b.size.x: var c := Vector2i(x, y); if b.is_walkable(c): libere += 1; if not passi.has(c): chiuse.append(c)
	ok("%d caselle libere, e da nessuna si resta chiusi %s" % [libere, chiuse], chiuse.is_empty() and libere > 380)
	ok("si parte dalla collina", via.size() == 6 and via.all(func(c: Vector2i) -> bool: return b.is_walkable(c) and b.quota(c) == MappaPresidio.SU))
	# gli ingressi: ognuno porta su, e per strade diverse
	for l in 4: for c: Vector2i in MappaPresidio.INGRESSI[l]: ok("da %s si arriva alla squadra in %d passi" % [c, passi.get(c, 999)], passi.get(c, 999) < 40 and b.is_walkable(c) and passi[c] > 7)
	var solo := m.tavola(b); for x in [9, 10, 16, 17]: solo.add_wall(Vector2i(x, 7), Vector2i(x, 8))
	ok("chiuse le due salite, dal ponte si arriva lo stesso", Cpu.distances(solo, [via[0]] as Array[Vector2i]).has(Vector2i(23, 0)))
	solo.add_wall(Vector2i(19, 2), Vector2i(20, 2)); ok("tolta anche la passerella, la collina e chiusa: le strade sono tre", not Cpu.distances(solo, [via[0]] as Array[Vector2i]).has(Vector2i(0, 11)))
	ok("dal tetto alla torre sulla passerella", Cpu.distances(b, [Vector2i(13, 2)] as Array[Vector2i]).get(Vector2i(17, 2), 99) == 4)
	ok("dal tetto si tiene d'occhio la strada", b.has_line_of_sight(Vector2i(12, 2), Vector2i(12, 9)) or b.has_line_of_sight(Vector2i(18, 2), Vector2i(21, 9)))
	ok("in metropolitana si scende", b.quota(Vector2i(13, 19)) == 0 and passi.has(Vector2i(13, 19)))
	# il campo: fra tenda, falo e sacchi si passa anche con uno fermo in mezzo, e intorno alla tenda si gira (Nicholas, 27/12/2026)
	var davanti := Cpu.distances(b, [Vector2i(14, 5)] as Array[Vector2i]); ok("dal campo a davanti alla tenda in %d passi" % davanti.get(Vector2i(17, 6), 99), davanti.get(Vector2i(17, 6), 99) == 4 and b.is_walkable(Vector2i(19, 6)))
	for c: Vector2i in [Vector2i(15, 5), Vector2i(15, 6), Vector2i(14, 7), Vector2i(15, 7), Vector2i(16, 6), Vector2i(16, 7)]: ok("uno fermo in %s non chiude la strada" % c, b.is_walkable(c) and not CpuCompagno._tappa(b, c))
	# la roba
	var dove := Bottino.dove(m); var male := []
	for c: Vector2i in dove.keys() + m.casse_carte: if not b.is_crate(c) or not Board.DIRS.any(func(d: Vector2i) -> bool: return passi.has(c + d) and not b.has_wall(c, c + d)): male.append(c)
	ok("a tutto quello che si fruga si arriva accanto %s" % [male], male.is_empty())
	var su := dove.keys().filter(func(c: Vector2i) -> bool: return MappaPresidio.COLLINA.has_point(c)).size(); ok("sulla collina c'e poco: %d posti su %d" % [su, dove.size()], su * 4 <= dove.size() and dove.size() >= 24)
	for n: String in b.cose.values(): if not Tiro.COSE.has(n): ok("manca la misura di %s in Tiro.COSE" % n, false)
	ok("dove si e", m.dove(Vector2i(12, 2)) == "SUL TETTO" and m.dove(Vector2i(18, 2)) == "SULLA TORRE" and m.dove(Vector2i(13, 11)) == "NELL'AUTOBUS" and m.dove(Vector2i(13, 18)) == "NELLA METROPOLITANA" and m.dove(Vector2i(26, 5)) == "")
	_regole(); _notti(); m.free(); print("ERRORI: ", bad); quit(1 if bad else 0)


func _regole() -> void:
	var b := BattagliaPresidio.crea(m, m.tavola(m.board), 5, Battle.SQUAD); var fuori := true; var lontani := true; var tutti := BattagliaPresidio._tutti()
	ok("la squadra e sulla collina", b is BattagliaPresidio and b.living(0).all(func(u: Unit) -> bool: return MappaPresidio.COLLINA.has_point(u.cell)))
	for l in 4: b.lati.assign([l]); for c in b.ingressi(): fuori = fuori and c in MappaPresidio.INGRESSI[l]; lontani = lontani and b.living(0).all(func(u: Unit) -> bool: return (u.cell - c).length() >= Zombie.LONTANI)
	ok("ogni lato ha i suoi ingressi", fuori and lontani)
	for i in 5: b.units[i].cell = [Vector2i(26, 11), Vector2i(26, 12), Vector2i(25, 11), Vector2i(25, 12), Vector2i(24, 11)][i]
	b.lati.assign([1]); var c := b.ingressi(); ok("se la squadra e su un ingresso, entrano da un altro", not c.is_empty() and c.all(func(q: Vector2i) -> bool: return q in tutti and q.x < 27))
	for i in 5: b.units[i].cell = [Vector2i(1, 8), Vector2i(1, 11), Vector2i(26, 11), Vector2i(23, 1), Vector2i(5, 18)][i]
	ok("uno di guardia su ogni ingresso non li ferma", not b.ingressi().is_empty())
	b._fermi = false; var ev: Array[Dictionary] = []; b._apri(ev); ok("l'uscita e la galleria", b.uscita == MappaPresidio.USCITA and ev[0].type == "exit" and b.uscita.size() == Zombie.USCITA_LARGA)
	ok("al Supermercato non cambia niente", _altrove())


func _altrove() -> bool: var s := MappaSupermercatoZombie.new(); s.build_rules(); var b := BattagliaPresidio.crea(s, s.tavola(s.board), 5, Battle.SQUAD); s.free(); return not b is BattagliaPresidio


## Notti intere del computer: nessuna mossa rifiutata, si arriva in fondo.
func _notti() -> void:
	var finite := 0; var rifiutate := 0; var orde := []
	for s in 3:
		var b := BattagliaPresidio.crea(m, m.tavola(m.board), 70 + s, Battle.SQUAD); var c := [CpuSuperstite.new(), CpuOndate.new(s)]; var k := 0
		while not b.is_over and k < 4000: k += 1; var a: Dictionary = c[b.current_team].choose(b); if b.apply(a).is_empty(): rifiutate += 1; print("rifiutata ", a); break
		finite += int(b.is_over); orde.append(b.pulite)
	ok("tre notti del computer arrivano in fondo (orde respinte %s)" % [orde], finite == 3 and rifiutate == 0)
