extends SceneTree
## godot --headless --path . -s res://tests/prova_vista.gd
## Vista in avanti: cono, GUARDATI ATTORNO, guardia, spari dal buio, fuoco e barricate dietro i muri, computer.
var bad := 0
const DX := Vector2i.RIGHT
const SX := Vector2i.LEFT

func ok(n: String, v: bool) -> void:
	print("OK      " if v else "ERRORE  ", n)
	if not v: bad += 1

## Campo aperto; chi non serve sta chiuso oltre il muro, ognuno dalla sua parte.
func campo(posti: Dictionary, versi := {}) -> BattagliaTattica:
	var tav := TavolaCarte.new(Vector2i(30, 24)); var us: Array[Unit] = []
	for x in 30: tav.add_wall(Vector2i(x, 11), Vector2i(x, 12))
	for y in range(12, 24): tav.add_wall(Vector2i(14, y), Vector2i(15, y))
	for t in 2: for i in 5: us.append(UnitaCarte.new(t * 5 + i, t, Battle.SQUAD[i], posti.get(t * 5 + i, Vector2i(2 + i * 2 + t * 16, 20))))
	for u: UnitaCarte in us: u.verso = versi.get(u.id, DX if u.team == 0 else SX)
	var b := BattagliaTattica.new(tav, us, 7, 0, [])
	for u: UnitaCarte in b.units: u.mano.clear()
	return b

func un(b: Battle, i: int) -> UnitaCarte: return b.units[i] as UnitaCarte
func vede(b: BattagliaTattica, t: int, i: int) -> bool: return b.visible_enemies(t).has(b.units[i])
func tipi(ev: Array[Dictionary]) -> Array: return ev.map(func(e: Dictionary) -> String: return e.type)

func _init() -> void: _cono(); _attorno(); _azioni(); _muri(); _computer(); print("ERRORI ", bad); quit(bad)

func _cono() -> void:
	var o := Vector2i(10, 10)
	ok("davanti si, di fianco e dietro no", Vista.cono(o, DX, Vector2i(18, 10)) and not Vista.cono(o, DX, Vector2i(10, 5)) and not Vista.cono(o, DX, Vector2i(5, 10)))
	ok("120 gradi: 1 avanti e 1 di lato si, 1 avanti e 2 di lato no", Vista.cono(o, DX, Vector2i(12, 12)) and not Vista.cono(o, DX, Vector2i(12, 14)))
	ok("chi e addosso si sente anche alle spalle", Vista.guarda(o, DX, Vector2i(9, 9)) and not Vista.guarda(o, DX, Vector2i(8, 10)))
	var b := campo({1: Vector2i(10, 5), 6: Vector2i(16, 5), 7: Vector2i(5, 5)}); ok("vede chi ha davanti, non chi ha dietro", vede(b, 0, 6) and not vede(b, 0, 7))
	ok("chi guarda di la non vede", vede(b, 1, 1) and not campo({1: Vector2i(10, 5), 6: Vector2i(16, 5)}, {6: DX}).visible_enemies(1).has(b.units[1]))
	b = campo({1: Vector2i(10, 5), 7: Vector2i(5, 5)}); b.apply({type = "move", unit = 1, to = Vector2i(10, 6)}); ok("dopo un passo guarda dove e andato", un(b, 1).verso == Vector2i.DOWN)
	# scoperto passando: resta in vista finche c'e la linea libera, poi il turno dopo no
	b = campo({1: Vector2i(10, 5), 6: Vector2i(12, 5)}, {6: DX}); b.apply({type = "move", unit = 1, to = Vector2i(10, 4)}); ok("nemico gia scoperto: resta in vista nel turno", vede(b, 0, 6) and not b.preview_shot(un(b, 1), b.units[6]).is_empty())
	b.apply({type = "end_turn"}); ok("finito il turno, chi guarda altrove lo perde", not vede(b, 0, 6))
	var P: GDScript = load("res://partita/partita_carte.gd"); var m := Mappa.new(); m.build_rules(); b = P.crea(TavolaCarte.da(m.board), 7); ok("alla partenza le squadre guardano una verso l'altra", un(b, 0).verso != Vector2i.ZERO and un(b, 0).verso == -un(b, 5).verso); m.free()

func _attorno() -> void:
	var b := campo({1: Vector2i(10, 5), 6: Vector2i(5, 5)}, {6: SX}); ok("alle spalle non lo vede", not vede(b, 0, 6))
	var ev := b.apply({type = "look", unit = 1}); ok("GUARDATI ATTORNO: lo scopre, costa 1 azione, si gira verso di lui", tipi(ev) == ["look", "spotted"] and vede(b, 0, 6) and un(b, 1).ap == 2 - Vista.GUARDA_COSTO and un(b, 1).verso == Vector2i(-5, 0))
	ok("due volte dallo stesso posto no", b.apply({type = "look", unit = 1}).is_empty()); ok("il nemico girato non sa niente", ev[0].seen_by == [0])
	b.apply({type = "move", unit = 1, to = Vector2i(11, 5)}); ok("muovendosi torna a guardare avanti", not un(b, 1).attorno and un(b, 1).verso == DX)
	b = campo({1: Vector2i(10, 5)}); b.apply({type = "look", unit = 1}); ok("non scopre nessuno: resta girato com'era", un(b, 1).verso == DX); b.apply({type = "end_turn"}); ok("a fine turno finisce", not un(b, 1).attorno); ok("non nel turno degli altri", b.apply({type = "look", unit = 1}).is_empty())

func _azioni() -> void:
	# sparo da dietro: chi e colpito sente da dove, non vede chi
	var b := campo({1: Vector2i(10, 5), 6: Vector2i(13, 5)}, {6: DX}); un(b, 6).hp = 9; var ev := b.apply({type = "shoot", unit = 1, target = 6})
	ok("sparo alle spalle: si sente da dove", ev.any(func(e: Dictionary) -> bool: return e.type == "noise" and e.get("sparo", false) and e.seen_by == [1]) and b.rumori[1].has(Vector2i(10, 5)) and not vede(b, 1, 1))
	# un compagno vede, l'altro spara e si gira
	b = campo({1: Vector2i(10, 5), 2: Vector2i(9, 7), 6: Vector2i(12, 5)}, {1: SX, 6: DX}); un(b, 6).hp = 9; ev = b.apply({type = "shoot", unit = 1, target = 6}); ok("spara a chi vede un compagno, e si gira", not ev.is_empty() and un(b, 1).verso == Vector2i(2, 0))
	# guardia: solo davanti
	for caso in [[DX, true], [SX, false]]:
		b = campo({1: Vector2i(10, 5), 6: Vector2i(12, 9)}, {1: caso[0], 6: DX}); un(b, 1).guardia = true; b.apply({type = "end_turn"}); un(b, 6).hp = 9
		ev = b.apply({type = "move", unit = 6, to = Vector2i(12, 6)}); ok("guardia girata %s: %s" % [caso[0], "spara" if caso[1] else "non spara"], ("shot" in tipi(ev)) == caso[1])
	ok("in guardia non spara alle spalle nemmeno da vicino", not b._sorveglia(un(b, 1), Vector2i(11, 5)))

func _muri() -> void:
	var b := campo({1: Vector2i(10, 5)}); var tav := b.board as TavolaCarte
	tav.fuoco[Vector2i(12, 5)] = 4; tav.fuoco[Vector2i(20, 14)] = 4; ok("fuoco: davanti si vede, oltre il muro no", b._vede(0, Vector2i(12, 5)) and not b._vede(0, Vector2i(20, 14)))
	tav.add_wall(Vector2i(5, 0), Vector2i(6, 0)); var bordo: Array = [[Vector2i(3, 5), Vector2i(3, 6)]]; tav.sbarra(bordo); b._refresh_sight(); ok("barricata alle spalle: non la conosce", b.sbarre_note[0].is_empty())
	b.apply({type = "look", unit = 1}); ok("guardandosi attorno la scopre, e poi se la ricorda", b.sbarre_note[0].size() == 1); b.apply({type = "end_turn"}); ok("se la ricorda", b.sbarre_note[0].size() == 1)
	tav.libera(bordo); b._refresh_sight(); ok("tolta la barricata, sparisce", b.sbarre_note[0].is_empty())

func _computer() -> void:
	var c := CpuTattica.new(1, [Vector2i(20, 5)] as Array[Vector2i]); var b := campo({1: Vector2i(16, 2), 6: Vector2i(13, 5)}, {1: DX, 6: SX}); b.apply({type = "end_turn"}); b.rumori[1][Vector2i(16, 2)] = 1
	ok("computer: sente un rumore alle spalle e si guarda attorno", c.choose(b) == {type = "look", unit = 6}); b.apply({type = "look", unit = 6}); ok("lo trova e agisce", vede(b, 1, 1) and c.choose(b).type != "look")
	b = campo({1: Vector2i(18, 5), 6: Vector2i(13, 5)}, {6: SX}); b.apply({type = "end_turn"}); c = CpuTattica.new(1, [Vector2i(5, 5)] as Array[Vector2i]); c.choose(b); ok("computer: non sa di chi ha alle spalle", c._last_seen.is_empty())
