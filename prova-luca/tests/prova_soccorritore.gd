extends SceneTree
## Il Soccorritore, primo livello dei medici (carte/soccorso.gd): cura chi ha accanto una volta per turno e rialza chi e a terra. In DeathMatch, contro i morti e col computer. Solo regole, senza scena.
var bad := 0
const R := Unit.Role
const BLU := [R.RESCUER, R.ASSAULT, R.SNIPER, R.HEAVY, R.SCOUT]
const ROSSI := [R.GRENADIER, R.ASSAULT, R.HEAVY, R.SNIPER, R.SCOUT]
const QUI := Vector2i(10, 10)
const LI := Vector2i(11, 10)


func _init() -> void: _run()
func ok(n: String, v: bool) -> void:
	print("OK      " if v else "ERRORE  ", n)
	if not v: bad += 1
func un(b: Battle, i: int) -> UnitaCarte: return b.get_unit(i) as UnitaCarte


## I rossi stanno in fondo, dietro un muro che taglia la mappa.
func campo(posti := {}, blu := BLU) -> BattagliaVetri:
	var tav := TavolaCarte.new(Vector2i(30, 24)); for x in 30: tav.add_wall(Vector2i(x, 19), Vector2i(x, 20))
	var us: Array[Unit] = []
	for i in 5: us.append(UnitaCarte.new(i, 0, blu[i], Vector2i(2 + 5 * i, 2)))
	for i in 5: us.append(UnitaCarte.new(5 + i, 1, ROSSI[i], Vector2i(2 + 5 * i, 22)))
	us[0].cell = QUI
	for i: int in posti: us[i].cell = posti[i]
	var b := BattagliaVetri.new(tav, us, 3, 0, []); b.soglia = 0
	for u: UnitaCarte in b.units: u.mano.clear(); u.scudo = 0; u.verso = Vector2i.ZERO
	b.mazzi = [[], []] as Array[Array]; b._refresh_sight(); return b


func giro(b: Battle) -> void: b.apply({type = "end_turn"}); b.apply({type = "end_turn"})
func cura(b: Battle, chi := 0, a := 1) -> Array[Dictionary]: return b.apply({type = "medica", unit = chi, target = a})
func alza(b: Battle, chi := 0, a := 1) -> Array[Dictionary]: return b.apply({type = "revive", unit = chi, target = a})
func cade(b: BattagliaCarte, i: int) -> void: un(b, i).hp = 0; b._cade(un(b, i))


func _cura() -> void:
	var b := campo({1: LI, 2: Vector2i(10, 11), 3: Vector2i(13, 10)}); var u := un(b, 0)
	ok("6 vita, passo 3, Furetto, niente dardi", u.hp == 6 and u.max_hp == 6 and Unit.MOVE[R.RESCUER] == 3 and Armeria.DI_SERIE[R.RESCUER] == "furetto" and u.dardi == 0)
	for i in [0, 1, 2, 3]: un(b, i).hp = 1
	un(b, 1).sangue = 2; ok("solo chi e accanto, e non se stesso", b.medicabili(u).size() == 2 and un(b, 3) not in b.medicabili(u) and u not in b.medicabili(u))
	var ev := cura(b); ok("+2 vita, 1 azione, sangue fermo", ev[0].amount == 2 and un(b, 1).hp == 3 and un(b, 1).sangue == 0 and u.ap == 1)
	ok("una volta per turno, nemmeno a un altro", b.medicabili(u).is_empty() and cura(b, 0, 2).is_empty() and u.ap == 1 and un(b, 2).hp == 1)
	giro(b); ok("al turno dopo di nuovo", not cura(b, 0, 2).is_empty() and un(b, 2).hp == 3)
	giro(b); un(b, 1).hp = un(b, 1).max_hp - 1; ok("non oltre il massimo", cura(b)[0].amount == 1 and un(b, 1).hp == un(b, 1).max_hp)
	ok("niente dardi e niente aura", b.curabili(u).is_empty() and not b.puo_soccorrere(u) and b.apply({type = "inginocchia", unit = 0}).is_empty())
	b = campo({1: LI}, [R.MEDIC, R.ASSAULT, R.SNIPER, R.HEAVY, R.SCOUT]); un(b, 1).hp = 1; cura(b); cura(b)
	ok("il Medico resta com'era: +1, due volte", un(b, 1).hp == 3)


func _rialza() -> void:
	var b := campo({1: LI}); cade(b, 1); ok("chi cade si puo salvare", b.a_terra(0).size() == 1)
	ok("lo rialza lui", not alza(b).is_empty() and un(b, 1).hp == Carte.RIANIMA_VITA)
	b = campo({1: LI, 2: Vector2i(10, 11)}); un(b, 2).hp = 1; cade(b, 1); cura(b, 0, 2); ok("curare non toglie il rianimare", not alza(b).is_empty())
	b = campo({1: Vector2i(13, 10)}); cade(b, 1); ok("da lontano no", alza(b).is_empty()); ok("e non lo calpesta", not b.reachable(un(b, 0)).has(Vector2i(13, 10)))
	b = campo({1: LI}); cade(b, 0); cade(b, 1); ok("caduto lui, nessuno rialza nessuno", b.a_terra(0).is_empty() and un(b, 0).a_terra == 0)
	var due := [R.RESCUER, R.MEDIC, R.SNIPER, R.HEAVY, R.SCOUT]
	b = campo({1: LI}, due); cade(b, 1); ok("rialza anche il Medico", not alza(b).is_empty() and un(b, 1).is_alive())
	b = campo({1: LI}, due); cade(b, 0); ok("e il Medico rialza lui", not alza(b, 1, 0).is_empty() and un(b, 0).is_alive())


func _morti() -> void:
	var us: Array[Unit] = []; for i in 5: us.append(UnitaCarte.new(i, 0, BLU[i], Vector2i(2 + 4 * i, 2)))
	us[0].cell = QUI; us[1].cell = LI
	var b := BattagliaMana.new(TavolaZombie.new(Vector2i(24, 18)), us, 1, [], {}); b.units.resize(5); b._visible = [{}, {}]; b.ricordi = [{}, {}]; b.current_team = 0
	un(b, 1).hp = 1; cura(b); ok("contro i morti: +2, una volta", un(b, 1).hp == 3 and cura(b).is_empty())
	ok("niente super mossa", Mana.di(R.RESCUER) < 0)
	cade(b, 1); ok("e rialza", not alza(b).is_empty() and un(b, 1).is_alive())


func _computer() -> void:
	var b := campo({1: LI}); cade(b, 1); var a: Dictionary = CpuTattica.new(0, [QUI] as Array[Vector2i]).choose(b); ok("il computer rialza chi ha accanto: %s" % str(a), a.get("type") == "revive")
	b = campo({1: LI}); un(b, 1).hp = 1; a = CpuTattica.new(0, [QUI] as Array[Vector2i]).choose(b); ok("e lo cura: %s" % str(a), a.get("type") == "medica")
	b.apply(a); a = CpuTattica.new(0, [QUI] as Array[Vector2i]).choose(b); ok("una volta sola: %s" % str(a), a.get("type") != "medica")


func _run() -> void:
	await process_frame
	_cura(); _rialza(); _morti(); _computer()
	ok("si sceglie, e si chiama Soccorritore", Libreria.voce(R.RESCUER).nome == "Soccorritore" and Libreria.NOMI[R.RESCUER] == "Soccorritore")
	print("ERRORI ", bad); quit(mini(bad, 1))
