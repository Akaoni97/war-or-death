extends SceneTree
## godot --headless --path . -s res://tests/prova_varchi.gd
## Il Guastatore e la C4: le regole (BattagliaVarchi), nel DeathMatch e negli zombie, e il computer che la usa e la toglie.
const QUA := Vector2i(3, 4)
const LA := Vector2i(4, 4)
var bad := 0


func ok(n: String, v: bool) -> void: bad += int(not v); print("OK      " if v else "ERRORE  ", n)
func s(b: Battle, i: int) -> UnitaCarte: return b.units[i] as UnitaCarte
func di(ev: Array[Dictionary], t: String) -> Array: return ev.filter(func(e: Dictionary) -> bool: return e.type == t)


## Un muro fra x 3 e 4 da cima a fondo. Lo 0 e il Guastatore, attaccato; il 5 e un nemico.
func campo(nemico := Vector2i(20, 14), cambia := func(_t: TavolaCarte) -> void: pass) -> BattagliaVetri:
	var t := TavolaCarte.new(Vector2i(26, 22)); var us: Array[Unit] = []
	for y in 16: t.add_wall(Vector2i(3, y), Vector2i(4, y))
	for x in 26: t.add_wall(Vector2i(x, 15), Vector2i(x, 16))
	for y in range(16, 22): t.add_wall(Vector2i(12, y), Vector2i(13, y))
	cambia.call(t)
	for i in 10: us.append(UnitaCarte.new(i, i / 5, Unit.Role.BREACHER if i == 0 else Unit.Role.ASSAULT, QUA if i == 0 else (nemico if i == 5 else Vector2i(1 + i % 5 * 2 + i / 5 * 13, 19))))
	for u: UnitaCarte in us: u.verso = Vector2i.ZERO; u.scudo = 0
	var b := BattagliaVetri.new(t, us, 1, 0, [], {})
	for u: UnitaCarte in b.units: u.mano.clear()
	b._refresh_sight(); return b


func turno(b: Battle) -> void: b.apply({type = "end_turn"}); b.apply({type = "end_turn"})


func _init() -> void:
	await process_frame; _muri(); _scoppio(); _togliere(); _zombie(); _computer(); _mappe()
	print("PROVA VARCHI: ", "OK" if bad == 0 else "ERRORI %d" % bad); quit(bad)


func _muri() -> void:
	var b := campo(); var u := s(b, 0)
	ok("si attacca al muro che ha accanto, e solo a quello", b.minabili(u) == ([LA] as Array[Vector2i]) and b.cariche_di(u) == Cariche.QUANTE)
	ok("solo il Guastatore", b.minabili(s(b, 1)).is_empty() and b.apply({type = "c4", unit = 1, to = Vector2i(3, 18)}).is_empty())
	for q: Array in [["una porta", func(t: TavolaCarte) -> void: t.metti_porta(QUA, LA, Porte.Tipo.LEGNO, Porte.Stato.CHIAVE)], ["una vetrina", func(t: TavolaCarte) -> void: t.metti_finestra(QUA, LA)],
			["un container di la", func(t: TavolaCarte) -> void: t.add_crate(LA)], ["un dislivello", func(t: TavolaCarte) -> void: t._walls.erase(t._edge(QUA, LA)); t.add_salto(QUA, LA)], ["niente", func(t: TavolaCarte) -> void: t._walls.erase(t._edge(QUA, LA))]]:
		b = campo(Vector2i(20, 14), q[1]); ok("non su " + q[0], b.minabili(s(b, 0)).is_empty() and b.apply({type = "c4", unit = 0, to = LA}).is_empty())
	b = campo(); u = s(b, 0); u.cell = Vector2i(0, 4); ok("i muri esterni no", b.minabili(u).is_empty() and b.apply({type = "c4", unit = 0, to = Vector2i(-1, 4)}).is_empty())
	b = campo(); for x: Variant in [null, "x", 3, Vector2i(4, 5), Vector2i(-5, -5)]: ok("bersaglio storto: %s" % x, b.apply({type = "c4", unit = 0, to = x}).is_empty() and b.apply({type = "salta", unit = 0, quale = x}).is_empty())


func _scoppio() -> void:
	var b := campo(LA); var u := s(b, 0); var f := s(b, 5)
	ok("il muro divide", not b._visible[0].has(5) and not b.reachable(u).has(LA))
	var ev := b.apply({type = "c4", unit = 0, to = LA})
	ok("piazzata con 1 azione, in silenzio e di nascosto", ev[0].type == "c4" and ev[0].seen_by == [0] and u.ap == 1 and b.cariche_di(u) == 1 and b.allarme == 0 and di(ev, "noise").is_empty())
	ok("due sullo stesso muro no", b.minabili(u).is_empty()); ok("il nemico oltre il muro non la conosce", b.disinnescabili(f).is_empty() and not b.c4_poste[0].nota)
	turno(b); u.cell = Vector2i(0, 0); b._refresh_sight(); var hp := f.hp; var mio := u.hp
	ev = b.apply({type = "salta", unit = 0, quale = 0})
	ok("salta da lontano, un turno dopo, con 1 azione", ev[0].type == "varco" and u.ap == 1 and b.c4_poste.is_empty() and ev[0].seen_by == [0, 1])
	ok("il muro non c'e piu: si passa e si vede", not b.board.has_wall(QUA, LA) and b.board.has_wall(Vector2i(3, 5), Vector2i(4, 5)) and b.board.has_line_of_sight(QUA, LA))
	ok("%d danni a chi ci stava attaccato, niente agli altri" % Cariche.DANNO, f.hp == hp - Cariche.DANNO and u.hp == mio); ok("la sentono tutti: l'allarme sale", b.allarme == Allarme.SCOPPIO)
	b = campo(); u = s(b, 0); b.apply({type = "c4", unit = 0, to = LA}); hp = u.hp; b.apply({type = "salta", unit = 0, quale = 0}); ok("anche a lui, se ci resta attaccato", u.hp == hp - Cariche.DANNO)
	b = campo(LA); s(b, 5).hp = 2; b.apply({type = "c4", unit = 0, to = LA}); s(b, 0).cell = Vector2i(0, 0); ev = b.apply({type = "salta", unit = 0, quale = 0}); ok("ci si muore", di(ev, "eliminated").size() == 1 and not s(b, 5).is_alive() and not b.is_over)
	b = campo(); u = s(b, 0)
	for y in 3: u.cell = Vector2i(3, 4 + y); u.ap = 2; b.apply({type = "c4", unit = 0, to = Vector2i(4, 4 + y)})
	ok("%d a partita" % Cariche.QUANTE, b.mie_cariche(u).size() == Cariche.QUANTE and b.cariche_di(u) == 0); u.cell = Vector2i(0, 0); u.ap = 2
	b.apply({type = "salta", unit = 0, quale = 1}); ok("si sceglie quale", b.board.has_wall(QUA, LA) and not b.board.has_wall(Vector2i(3, 5), Vector2i(4, 5)) and b.mie_cariche(u).size() == 1)
	b = campo(Vector2i(20, 14), func(t: TavolaCarte) -> void: t.rompibili[LA] = {celle = [LA] as Array[Vector2i], nome = "p_scrivania_m", colpi = 0}; t.add_crate(LA))
	b.apply({type = "c4", unit = 0, to = LA}); s(b, 0).cell = Vector2i(0, 0); ev = b.apply({type = "salta", unit = 0, quale = 0})
	ok("il mobile appoggiato va in pezzi col muro", di(ev, "cover").size() == 1 and b.board.is_walkable(LA) and not b._tav().rompibili.has(LA))
	b = campo(Vector2i(20, 14), func(t: TavolaCarte) -> void: t.add_feritoia(QUA, LA)); b.apply({type = "c4", unit = 0, to = LA}); s(b, 0).cell = Vector2i(0, 0); b.apply({type = "salta", unit = 0, quale = 0}); ok("anche un muro con la feritoia", not b.board.has_wall(QUA, LA) and b.board.feritoie.is_empty())


func _togliere() -> void:
	var b := campo(Vector2i(3, 6)); var f := s(b, 5); b.apply({type = "c4", unit = 0, to = LA}); b.apply({type = "end_turn"})
	ok("chi la vede la conosce", b.c4_poste[0].nota); ok("da lontano non la tocca", b.disinnescabili(f).is_empty())
	s(b, 0).cell = Vector2i(0, 0); f.cell = Vector2i(3, 5); b._refresh_sight(); var ev := b.apply({type = "disarm", unit = 5, to = QUA})
	ok("accostato la stacca con 1 azione", ev[0].type == "disarm" and ev[0].get("c4", false) and f.ap == 1 and b.c4_poste.is_empty()); ok("e il muro resta", b.board.has_wall(QUA, LA)); b.apply({type = "end_turn"}); ok("lui non puo piu farla saltare", not b.puo_far_saltare(s(b, 0)) and b.cariche_di(s(b, 0)) == 1)
	b = campo(Vector2i(3, 5)); b.apply({type = "c4", unit = 0, to = LA}); s(b, 0).cell = Vector2i(0, 0); b.apply({type = "end_turn"}); f = s(b, 5); f.cell = QUA; f.ap = 0; ok("senza azioni no", b.disinnescabili(f).is_empty()); f.role = Unit.Role.ENGINEER
	ok("il Genio gratis, anche standoci davanti", b.disinnescabili(f) == ([LA] as Array[Vector2i]) and not b.apply({type = "disarm", unit = 5, to = LA}).is_empty() and f.ap == 0 and b.c4_poste.is_empty())


func _zombie() -> void:
	Sviluppatori.imposta("porte", true, false); var mz := MappaSupermercatoZombie.new(); mz.build_rules(); Sviluppatori.imposta("porte", false, false)
	var b := BattagliaMana.crea(mz, mz.tavola(mz.board), 3, [Unit.Role.BREACHER, Unit.Role.MEDIC, Unit.Role.HEAVY, Unit.Role.SNIPER, Unit.Role.SCOUT])
	var u := b.units[0] as UnitaCarte; ok("negli zombie: due cariche e il suo potere", b.cariche_di(u) == Cariche.QUANTE and b.cariche[u.id] == Mana.ELENCO[Mana.Potere.C4].cariche)
	b.mana = 8; u.ap = 2; var ev := b.apply({type = "potere", unit = 0, to = u.cell}); ok("col mana ne prepara un'altra", ev[0].type == "potere" and b.cariche_di(u) == Cariche.QUANTE + 1 and b.mana == 2 and u.ap == 1)
	var fatto := false
	for st in Porte.STANZE.size():
		var dove := Rect2i(Porte.STANZE[st].dove)
		for c: Vector2i in Carte.area(dove.get_center(), 6, b.board):
			for d in Board.DIRS:
				if fatto or dove.has_point(c) or not dove.has_point(c + d) or not Cariche.sfondabile(b._tav(), c, c + d) or b._is_occupied(c): continue
				var testa := b._nuovo(Zombie.Tipo.VAGANTE, Porte.STANZE[st].morti[0]) if not b._is_occupied(Porte.STANZE[st].morti[0]) else null
				var id: int = testa.id if testa != null else b.units.filter(func(x: Unit) -> bool: return x.cell == Porte.STANZE[st].morti[0])[0].id
				b.dormono[id] = b.board._edge(Porte.STANZE[st].porta[0], Porte.STANZE[st].porta[1]); u.cell = c; u.ap = 2; ev = b.apply({type = "c4", unit = 0, to = c + d}); u.ap = 1; ev = b.apply({type = "salta", unit = 0, quale = 0}); fatto = true
				ok("sfondata una stanza chiusa: chi dormiva dentro si sveglia", not ev.is_empty() and not b.dormono.has(id) and b.zombie(id).meta == c); ok("e i morti la sentono", b.ultimo_rumore == c)
	ok("una stanza da sfondare c'era", fatto); mz.free()


## Un corridoio lunghissimo: dall'altra parte del muro il nemico e a due passi.
func _computer() -> void:
	seed(4); var b := campo(); var f := s(b, 5); s(b, 0).role = Unit.Role.ASSAULT; f.role = Unit.Role.BREACHER; f.cell = LA; f.ap = 2; s(b, 0).cell = Vector2i(0, 4)
	b._tav()._walls.erase(b.board._edge(Vector2i(3, 0), Vector2i(4, 0))); for x in range(4, 25): b.board.add_wall(Vector2i(x, 2), Vector2i(x, 3))
	b._refresh_sight(); b.apply({type = "end_turn"}); var cpu := CpuTelecamera.new(1, [Vector2i(0, 4)] as Array[Vector2i]); var fatte := []
	for giro in 3:
		for k in 12:
			var a := cpu.choose(b); fatte.append(a.type)
			if b.apply(a).is_empty(): fatte.append("RIFIUTATA %s" % a); break
			if a.type == "end_turn": break
		if b.current_team == 0: b.apply({type = "end_turn"})
	ok("il computer mina, si scansa e fa saltare %s" % [fatte], fatte.has("c4") and fatte.has("salta") and fatte.find("salta") > fatte.find("c4") and not fatte.any(func(x: String) -> bool: return x.begins_with("RIF")))
	ok("senza farsi male", f.hp == f.max_hp and not b.board.has_wall(QUA, LA))
	b = campo(Vector2i(3, 5)); b.apply({type = "c4", unit = 0, to = LA}); s(b, 0).cell = Vector2i(12, 0); b.apply({type = "end_turn"});
	cpu = CpuTelecamera.new(1, [Vector2i(0, 4)] as Array[Vector2i]); var a := cpu.choose(b); ok("e stacca quella che vede: %s" % a, a.type == "disarm" and not b.apply(a).is_empty() and b.c4_poste.is_empty())
	# un nemico ricordato dietro il muro: ci va e la attacca proprio li
	b = campo(); f = s(b, 5); s(b, 0).role = Unit.Role.ASSAULT; f.role = Unit.Role.BREACHER; f.cell = LA + Vector2i(2, LA.y - QUA.y); f.ap = 2; s(b, 0).cell = QUA; b._refresh_sight(); b.apply({type = "end_turn"})
	cpu = CpuTelecamera.new(1, [Vector2i(0, 4)] as Array[Vector2i]); cpu._last_seen[0] = QUA; var va := CpuVarchi.idea(cpu, b); b.apply(va); var poi := CpuVarchi.idea(cpu, b)
	ok("cerca il muro dietro cui sa che c'e un nemico: %s, %s" % [va, poi], va.get("type") == "move" and va.to == LA and poi.get("type") == "c4" and poi.to == QUA)


## Ogni mappa ha muri da sfondare, e ognuno porta da qualche parte.
func _mappe() -> void:
	for m: Mappa in [Mappa.new(), MappaFavela.new(), MappaUffici.new(), MappaSupermercato.new(), MappaAvamposto.new(), MappaPresidio.new(), MappaTrincee.new(), MappaOspedale.new(), MappaCitta.new(), MappaIncursione.new(), MappaSupermercatoZombie.new()]:
		m.build_rules(); var n := m.nome; var t := TavolaCarte.da(m.board); var quanti := 0; var chiusi := 0; var passi := Cpu.distances(t, [m.partenze[0][0]] as Array[Vector2i])
		for y in t.size.y: for x in t.size.x: for d: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN]:
			var a := Vector2i(x, y)
			if Cariche.sfondabile(t, a, a + d): quanti += 1; chiusi += int(t.is_walkable(a) and not passi.has(a) or t.is_walkable(a + d) and not passi.has(a + d))
		ok("%s: %d muri da sfondare, %d danno sul niente" % [n, quanti, chiusi], quanti > 0 and chiusi == 0); m.free()
