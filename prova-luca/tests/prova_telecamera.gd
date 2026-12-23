extends SceneTree
## godot --headless --path . -s res://tests/prova_telecamera.gd
## Telecamera: numeri, cono, muri e fumo, piazzare, riprendere, distruggere, segreto, computer.
var bad := 0
const DX := Vector2i.RIGHT
const SX := Vector2i.LEFT
const E0 := 4    # Esploratore blu
const E1 := 9    # Esploratore rosso
const CON := [Unit.Role.MEDIC, Unit.Role.ASSAULT, Unit.Role.ENGINEER, Unit.Role.HEAVY, Unit.Role.SCOUT]
const P := preload("res://partita/partita_carte.gd")

func ok(n: String, v: bool) -> void:
	print("OK      " if v else "ERRORE  ", n)
	if not v: bad += 1

## Campo aperto; chi non serve sta chiuso oltre il muro, ognuno dalla sua parte.
func campo(posti: Dictionary, versi := {}, sd := 7) -> BattagliaTelecamera:
	var tav := TavolaCarte.new(Vector2i(30, 24)); var us: Array[Unit] = []
	for x in 30: tav.add_wall(Vector2i(x, 11), Vector2i(x, 12))
	for y in range(12, 24): tav.add_wall(Vector2i(14, y), Vector2i(15, y))
	for id in Battle.IN_SQUADRA * 2: us.append(UnitaCarte.new(id, Battle.lato(id), CON[Battle.posto(id)], posti.get(id, Vector2i(2 + Battle.posto(id) * 2 + Battle.lato(id) * 16, 20))))
	for u: UnitaCarte in us: u.verso = versi.get(u.id, DX if u.team == 0 else SX)
	var b := BattagliaTelecamera.new(tav, us, sd, 0, [])
	for u: UnitaCarte in b.units: u.mano.clear()
	return b

func un(b: Battle, i: int) -> UnitaCarte: return b.units[i] as UnitaCarte
func vede(b: BattagliaTattica, t: int, i: int) -> bool: return b.visible_enemies(t).has(b.units[i])
func tipi(ev: Array[Dictionary]) -> Array: return ev.map(func(e: Dictionary) -> String: return e.type)
func piazza(b: Battle, to: Vector2i, verso: Vector2i, chi := E0) -> Array[Dictionary]: return b.apply({type = "camera", unit = chi, to = to, verso = verso})
func passa(b: Battle) -> Array[Dictionary]: return b.apply({type = "end_turn"})

func _init() -> void: _numeri(); _cono(); _piazzare(); _guarda(); _distrugge(); _segreto(); _computer(); print("ERRORI ", bad); quit(bad)

func _numeri() -> void:
	var bene := true; var visti := {}
	for t in 2: for p in Battle.IN_SQUADRA:
		var id := Battle.numero(t, p); visti[id] = true; bene = bene and Battle.lato(id) == t and Battle.posto(id) == p
	ok("numeri dei soldati: andata e ritorno", bene and visti.size() == Battle.IN_SQUADRA * 2)
	var giro := []; var s := -1
	for k in 5: s = Battle.dopo(1, s, 1); giro.append(s)
	ok("il giro della squadra rossa", giro == [5, 6, 7, 8, 9] and Battle.dopo(1, s, 1) == 5)
	for m: Mappa in [Mappa.new(), load("res://mappe/mappa_citta.gd").new(), load("res://mappe/mappa_tavola.gd").new()]:
		m.build_rules(); var b := P.crea(TavolaCarte.da(m.board), 3, m.partenze, m.casse_carte if not m.casse_carte.is_empty() else Carte.CASSE, [CON, CON]); var celle := {}
		for u in b.units: celle[u.cell] = m.board.is_walkable(u.cell)
		ok("%s: partenze libere, nessuno in vista" % m.nome, celle.size() == Battle.IN_SQUADRA * 2 and not celle.values().has(false) and b.visible_enemies(0).is_empty() and b.visible_enemies(1).is_empty()); m.free()

func _cono() -> void:
	var o := Vector2i(10, 10)
	ok("90 gradi: diagonale si, oltre no", Telecamera.inquadra(o, DX, Vector2i(13, 13)) and not Telecamera.inquadra(o, DX, Vector2i(12, 13)) and not Telecamera.inquadra(o, DX, Vector2i(9, 10)))
	ok("fino a 8 caselle", Telecamera.inquadra(o, DX, Vector2i(18, 10)) and not Telecamera.inquadra(o, DX, Vector2i(19, 10)))
	ok("verso in diagonale", Telecamera.inquadra(o, Vector2i(1, 1), Vector2i(14, 10)) and Telecamera.inquadra(o, Vector2i(1, 1), Vector2i(10, 14)) and not Telecamera.inquadra(o, Vector2i(1, 1), Vector2i(12, 9)))
	ok("il verso scelto col mouse", Telecamera.versi().all(func(v: Vector2i) -> bool: return Telecamera.verso_per(o, o + v * 5) == v) and Telecamera.verso_per(o, o + Vector2i(6, 1)) == DX and Telecamera.verso_per(o, o) == Vector2i.ZERO)

func _piazzare() -> void:
	var b := campo({E0: Vector2i(5, 5), 1: Vector2i(5, 7)}); var u := un(b, E0)
	ok("solo accanto, solo un verso vero, solo l'Esploratore", piazza(b, Vector2i(8, 5), DX).is_empty() and piazza(b, Vector2i(6, 5), Vector2i(2, 1)).is_empty() and piazza(b, Vector2i(6, 7), DX, 1).is_empty() and u.ap == 2)
	var ev := piazza(b, Vector2i(6, 5), DX); ok("piazzata: 1 azione", ev[0].type == "camera" and u.ap == 1 and b.camere[0].cella == Vector2i(6, 5) and ev[0].seen_by == [0])
	ok("una sola", piazza(b, Vector2i(5, 4), DX).is_empty() and not b.ha_camera(u))
	ok("ci si passa sopra", b.reachable(u).has(Vector2i(6, 5)))
	ok("ripresa: 1 azione, e si puo ripiazzare", tipi(b.apply({type = "camera_take", unit = E0, to = Vector2i(6, 5)})) == ["camera_take"] and u.ap == 0 and b.camere[0].is_empty() and b.ha_camera(u))
	b = campo({E0: Vector2i(5, 5), 1: Vector2i(6, 5)}); piazza(b, Vector2i(5, 6), DX); ok("la riprende solo l'Esploratore, da accanto", b.apply({type = "camera_take", unit = 1, to = Vector2i(5, 6)}).is_empty()); un(b, E0).cell = Vector2i(9, 5); ok("da lontano no", b.apply({type = "camera_take", unit = E0, to = Vector2i(5, 6)}).is_empty())
	b = campo({E0: Vector2i(5, 5)}); b.board.add_wall(Vector2i(5, 5), Vector2i(6, 5)); ok("non attraverso un muro", piazza(b, Vector2i(6, 5), DX).is_empty())

func _guarda() -> void:
	# l'Esploratore piazza e se ne va girato dall'altra parte: vede solo lei
	var b := campo({E0: Vector2i(5, 5), 6: Vector2i(20, 5)}, {E0: SX, 6: Vector2i.UP}); piazza(b, Vector2i(5, 6), DX); un(b, E0).cell = Vector2i(1, 9); un(b, E0).verso = SX; b._refresh_sight(); ok("nessuno in vista", not vede(b, 0, 6))
	passa(b); un(b, 6).cell = Vector2i(14, 5); var ev := b.apply({type = "move", unit = 6, to = Vector2i(12, 5)})
	ok("un nemico passa: lo vede", vede(b, 0, 6) and ev.any(func(e: Dictionary) -> bool: return e.type == "spotted" and e.unit == 6 and e.seen_by == [0])); ok("e basta: nessuno sparo", not tipi(ev).has("shot"))
	ev = b.apply({type = "move", unit = 6, to = Vector2i(14, 5)}); ok("esce dal campo: non lo vede piu", not vede(b, 0, 6))
	b.apply({type = "end_turn"}); un(b, 6).cell = Vector2i(9, 6); b._refresh_sight(); ok("da sola non basta per sparare: serve la linea e la gittata", vede(b, 0, 6) and b.preview_shot(un(b, E0), un(b, 6)).is_empty())
	un(b, 1).cell = Vector2i(9, 8); un(b, 1).verso = Vector2i.DOWN; b._refresh_sight(); ok("un compagno con la linea libera puo sparargli", not b.preview_shot(un(b, 1), un(b, 6)).is_empty())
	b = campo({E0: Vector2i(5, 5), 6: Vector2i(10, 6)}, {6: Vector2i.UP}); b.board.add_wall(Vector2i(8, 6), Vector2i(9, 6)); b.board.add_wall(Vector2i(8, 5), Vector2i(9, 5)); b.board.add_wall(Vector2i(8, 7), Vector2i(9, 7)); piazza(b, Vector2i(5, 6), DX)
	ok("dietro un muro non vede", not b.camera_vede(0, Vector2i(10, 6)) and b.camera_vede(0, Vector2i(8, 6)))
	b = campo({E0: Vector2i(5, 5)}); piazza(b, Vector2i(5, 6), DX); var prima := b.camera_vede(0, Vector2i(11, 6)); (b.board as TavolaCarte).fumo[Vector2i(8, 6)] = 4; ok("il fumo la acceca", prima and not b.camera_vede(0, Vector2i(11, 6)))
	b = campo({E0: Vector2i(5, 5), 6: Vector2i(11, 6)}, {6: Vector2i.UP}); piazza(b, Vector2i(5, 6), DX); un(b, E0).cell = Vector2i(1, 2); un(b, E0).hp = 0; b._refresh_sight(); ok("se l'Esploratore cade continua a vedere", vede(b, 0, 6))

func _distrugge() -> void:
	var colpi := 0
	for sd in 200:
		var b := campo({E0: Vector2i(5, 5), 6: Vector2i(8, 6)}, {}, sd); piazza(b, Vector2i(5, 6), DX); passa(b); var n := un(b, 6); var ev := b.apply({type = "camera_shot", unit = 6, to = Vector2i(5, 6)})
		if ev[0].hit: colpi += 1
		if sd == 0: ok("costa 1 azione e il tiro del turno", n.ap == 1 and n.has_shot and b.apply({type = "camera_shot", unit = 6, to = Vector2i(5, 6)}).is_empty())
		if ev[0].hit != b.camere[0].is_empty() or ev[0].hit != b.perse[0] or ev[0].hit != tipi(ev).has("camera_down"): ok("un colpo a segno la distrugge", false); return
		if ev[0].hit: passa(b); if b.ha_camera(un(b, E0)) or not b.posti_camera(un(b, E0)).is_empty(): ok("distrutta: non ne ha un'altra", false); return
	ok("un colpo la distrugge, per sempre: %d su 200" % colpi, colpi > 130 and colpi < 170)
	var b := campo({E0: Vector2i(5, 5), 6: Vector2i(20, 6)}); piazza(b, Vector2i(5, 6), DX); passa(b); ok("fuori gittata no", b.apply({type = "camera_shot", unit = 6, to = Vector2i(5, 6)}).is_empty())
	b = campo({E0: Vector2i(5, 5)}); piazza(b, Vector2i(5, 6), DX); un(b, E0).cell = Vector2i(1, 1); var ev := b._esplode(Vector2i(6, 6)); ok("una granata la distrugge", tipi(ev).has("camera_down") and b.camere[0].is_empty() and b.perse[0])

func _segreto() -> void:
	var b := campo({E0: Vector2i(5, 5), 6: Vector2i(8, 6)}, {6: DX}); piazza(b, Vector2i(5, 6), DX); passa(b); var n := un(b, 6)
	ok("chi non la guarda non sa che c'e", b.camere_note[1] == BattagliaTattica.NESSUNA and b.apply({type = "camera_shot", unit = 6, to = Vector2i(5, 6)}).is_empty())
	b.apply({type = "look", unit = 6}); ok("la trova guardandosi attorno", b.camere_note[1] == Vector2i(5, 6) and not b.tiro_camera(n, Vector2i(5, 6)).is_empty())
	# portata via di nascosto: resta il ricordo, finche non si guarda
	passa(b); n.verso = DX; un(b, E0).cell = Vector2i(5, 5); b._refresh_sight(); b.apply({type = "camera_take", unit = E0, to = Vector2i(5, 6)}); ok("ripresa di nascosto: il nemico la crede ancora li", b.camere_note[1] == Vector2i(5, 6))
	n.verso = SX; b._refresh_sight(); ok("quando guarda, sa che non c'e piu", b.camere_note[1] == BattagliaTattica.NESSUNA)

func _computer() -> void:
	var b := campo({E0: Vector2i(5, 5)}); b.round_number = 3; var c := CpuTelecamera.new(0, [Vector2i(20, 5)] as Array[Vector2i]); var a := c._piazza(b, un(b, E0)); ok("il computer la piazza dove scopre qualcosa", a.get("type") == "camera" and not b.apply(a).is_empty())
	b = campo({E0: Vector2i(5, 5), 6: Vector2i(8, 6)}); piazza(b, Vector2i(5, 6), DX); un(b, E0).cell = Vector2i(1, 1); un(b, E0).verso = SX; passa(b); c = CpuTelecamera.new(1, [Vector2i(5, 5)] as Array[Vector2i]); ok("e spara a quella nemica", c._prima_di_finire(b).type == "camera_shot")
	var m := Mappa.new(); m.build_rules(); var conta := {camera = 0, camera_shot = 0, camera_down = 0}; var finite := 0; var vuote := 0; var lento := 0
	for g in 6:
		seed(g); b = P.crea(TavolaCarte.da(m.board), 300 + g, m.partenze, Carte.CASSE, [CON, CON]); var ai := [P.crea_cpu(0), P.crea_cpu(1)]; var k := 0
		while not b.is_over and k < 6000:
			var t0 := Time.get_ticks_msec(); a = ai[b.current_team].choose(b); lento = maxi(lento, Time.get_ticks_msec() - t0); var ev := b.apply(a); if ev.is_empty(): vuote += 1; break
			for e in ev: if conta.has(e.type): conta[e.type] += 1
			k += 1
		finite += int(b.is_over)
	m.free(); print("        in 6 partite: ", conta, ", scelta piu lenta %d ms" % lento); ok("6 partite tra computer finite, nessuna azione rifiutata, telecamere usate", finite == 6 and vuote == 0 and conta.camera >= 4)
