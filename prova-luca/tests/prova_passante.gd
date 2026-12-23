extends SceneTree
## godot --headless --path . -s res://tests/prova_passante.gd
## Colpo passante di Assalto, Pesante e Cecchino, e danno in piu a chi non ti vede (carte/passante.gd).
var bad := 0

func ok(n: String, v: bool) -> void:
	print("OK      " if v else "ERRORE  ", n)
	if not v: bad += 1

## Blu 0-4 e rossi 5-9 nell'ordine di Battle.SQUAD; chi non serve sta oltre un muro. I bersagli guardano verso chi spara.
func campo(posti := {}, tav: TavolaCarte = null, sd := 7) -> BattagliaTattica:
	if tav == null: tav = TavolaCarte.new(Vector2i(30, 24))
	for x in 30: tav.add_wall(Vector2i(x, 11), Vector2i(x, 12))
	for y in range(12, 24): tav.add_wall(Vector2i(14, y), Vector2i(15, y))
	var us: Array[Unit] = []
	for t in 2: for i in 5: us.append(UnitaCarte.new(t * 5 + i, t, Battle.SQUAD[i], posti.get(t * 5 + i, Vector2i(2 + i * 2 + t * 16, 20))))
	var b := BattagliaTattica.new(tav, us, sd, 0, [])
	for u: UnitaCarte in b.units: u.mano.clear(); u.verso = Vector2i.ZERO; u.scudo = 0
	b._refresh_sight(); return b
func un(b: BattagliaTattica, i: int) -> UnitaCarte: return b.units[i] as UnitaCarte
func spara(b: BattagliaTattica, da: int, a: int) -> Array[Dictionary]: un(b, da).mira = true; return b.apply({type = "shoot", unit = da, target = a})
func passati(ev: Array[Dictionary]) -> Array: return ev.filter(func(e: Dictionary) -> bool: return e.get("trapassa", false))
func ruolo(r: Unit.Role) -> int: return Battle.SQUAD.find(r)
## Primo semino con cui il colpo va a segno: cosi la prova non dipende dalla fortuna.
func a_segno(posti: Dictionary, da: int, a: int, prepara := Callable(), tav := Callable()) -> Array:
	for sd in range(1, 40):
		var b := campo(posti, tav.call() if tav.is_valid() else null, sd)
		if prepara.is_valid(): prepara.call(b)
		var ev := spara(b, da, a)
		if not ev.is_empty() and ev[0].hit: return [b, ev]
	return [null, []]

func _init() -> void:
	var A := ruolo(Unit.Role.ASSAULT); var P := ruolo(Unit.Role.HEAVY); var C := ruolo(Unit.Role.SNIPER); var M := ruolo(Unit.Role.MEDIC); var Q := ruolo(Unit.Role.ENGINEER)
	var qui := Vector2i(5, 5)
	for c: Array in [[A, "Assalto", true], [P, "Pesante", true], [C, "Cecchino", true], [M, "Medico", false], [Q, "Genio", false]]:
		var r := a_segno({c[0]: qui, 6: qui + Vector2i(2, 0), 7: qui + Vector2i(3, 0)}, c[0], 6); var b: BattagliaTattica = r[0]
		ok("%s: 2 al primo, %d a quello dietro" % [c[1], 1 if c[2] else 0], un(b, 6).max_hp - un(b, 6).hp == 2 and un(b, 7).max_hp - un(b, 7).hp == (1 if c[2] else 0))
	for d: Vector2i in [Vector2i(1, 1), Vector2i(-1, 1), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, -1)]:
		ok("in fila verso %s passa" % d, passati(a_segno({A: qui, 6: qui + d * 2, 7: qui + d * 3}, A, 6)[1]).size() == 1)
	ok("fuori linea non passa", passati(a_segno({C: qui, 6: qui + Vector2i(2, 1), 7: qui + Vector2i(3, 1)}, C, 6)[1]).is_empty())
	ok("staccati di una casella non passa", passati(a_segno({C: qui, 6: qui + Vector2i(2, 0), 7: qui + Vector2i(4, 0)}, C, 6)[1]).is_empty())
	ok("un compagno dietro non si fa male", un(a_segno({A: qui, 6: qui + Vector2i(1, 0), M: qui + Vector2i(2, 0)}, A, 6)[0], M).hp == UnitaCarte.VITA[Unit.Role.MEDIC])
	ok("il giubbotto ferma il colpo", passati(a_segno({A: qui, 6: qui + Vector2i(2, 0), 7: qui + Vector2i(3, 0)}, A, 6, func(b: BattagliaTattica) -> void: un(b, 6).giubbotto = 12)[1]).is_empty())
	ok("il Perforante no", passati(a_segno({A: qui, 6: qui + Vector2i(2, 0), 7: qui + Vector2i(3, 0)}, A, 6, func(b: BattagliaTattica) -> void: un(b, 6).giubbotto = 12; un(b, A).perforante = true)[1]).size() == 1)
	ok("la copertura ferma il colpo", passati(a_segno({C: qui, 6: qui + Vector2i(3, 0), 7: qui + Vector2i(4, 0)}, C, 6, Callable(), func() -> TavolaCarte: var t := TavolaCarte.new(Vector2i(30, 24)); t.add_crate(qui + Vector2i(2, 0)); return t)[1]).is_empty())
	var muro := campo({A: qui, 6: qui + Vector2i(2, 0), 7: qui + Vector2i(3, 0)}); muro.board.add_wall(qui + Vector2i(2, 0), qui + Vector2i(3, 0)); ok("un muro in mezzo ferma il colpo", Passante.secondo(muro, un(muro, A), un(muro, 6)) == null)
	var b := campo({A: qui, 6: qui + Vector2i(2, 0), 7: qui + Vector2i(3, 0)}); un(b, 6).giubbotto = 12
	ok("l'anteprima mostra il secondo e non tradisce il giubbotto", b.trapassato(un(b, A), un(b, 6)) == un(b, 7)); b._visible[0].erase(7); ok("ma non un nemico nascosto", b.trapassato(un(b, A), un(b, 6)) == null)
	var due := a_segno({A: qui, 6: qui + Vector2i(2, 0), 7: qui + Vector2i(3, 0)}, A, 6, func(x: BattagliaTattica) -> void: un(x, 6).hp = 1; un(x, 7).hp = 1; for i in [5, 8, 9]: un(x, i).hp = 0)
	ok("un colpo ne abbatte due e chiude la partita", due[0].is_over and due[0].winner == 0 and due[1].filter(func(e: Dictionary) -> bool: return e.type == "eliminated").size() == 2 and due[1].filter(func(e: Dictionary) -> bool: return e.type == "over").size() == 1)
	# guardia: il colpo passa anche li, e due morti insieme contano tutti e due
	var fatto := false
	for sd in range(1, 60):
		b = campo({A: qui, 6: qui + Vector2i(5, 0), 7: qui + Vector2i(4, 0)}, null, sd); un(b, 6).cell = qui + Vector2i(3, 3); un(b, 7).cell = qui + Vector2i(4, 0); un(b, 6).hp = 1; un(b, 7).hp = 1; for i in [5, 8, 9]: un(b, i).hp = 0
		b._refresh_sight(); un(b, A).verso = Vector2i(1, 0); b.apply({type = "guard", unit = A}); b.apply({type = "end_turn"}); un(b, 6).scatto = 3
		var ev: Array[Dictionary] = []
		un(b, 6).cell = qui + Vector2i(3, 0); b._refresh_sight(); b._colpo_di_guardia(un(b, A), un(b, 6), ev)
		if ev[0].hit: fatto = b.is_over and b.winner == 0 and ev.filter(func(e: Dictionary) -> bool: return e.type == "eliminated").size() == 2; break
	ok("anche il colpo di guardia passa", fatto)
	# alle spalle
	b = campo({M: qui, 6: qui + Vector2i(2, 0)}); un(b, 6).verso = Vector2i(-1, 0); ok("se ti vede: 2", b.preview_shot(un(b, M), un(b, 6)).damage == 2)
	un(b, 6).verso = Vector2i(1, 0); ok("alle spalle: 3", b.preview_shot(un(b, M), un(b, 6)).damage == 3 and b.tiro_noto(un(b, M), un(b, 6)).spalle)
	un(b, 6).attorno = true; ok("se si e guardato attorno: 2", b.preview_shot(un(b, M), un(b, 6)).damage == 2); un(b, 6).attorno = false
	un(b, 6).giubbotto = 12; ok("col giubbotto resta 1, e l'anteprima non lo dice", b.preview_shot(un(b, M), un(b, 6)).damage == 1 and b.tiro_noto(un(b, M), un(b, 6)).damage == 3)
	b = campo({M: qui, 6: qui + Vector2i(1, 0)}); un(b, 6).verso = Vector2i(1, 0); ok("chi ti e attaccato ti sente: 2", b.preview_shot(un(b, M), un(b, 6)).damage == 2)
	var t := TavolaCarte.new(Vector2i(30, 24)); t.add_crate(qui + Vector2i(2, 0)); b = campo({C: qui, 6: qui + Vector2i(3, 0), 7: qui + Vector2i(4, 0)}, t); un(b, 6).verso = Vector2i(1, 0)
	ok("alle spalle e in copertura: 2, ma non trapassa", b.preview_shot(un(b, C), un(b, 6)).damage == 2 and b.trapassato(un(b, C), un(b, 6)) == null)
	print("ERRORI ", bad); quit(bad)
