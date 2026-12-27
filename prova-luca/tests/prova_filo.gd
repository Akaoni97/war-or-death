extends SceneTree
## Il filo a strappo che esplode come una granata, attorno a tutto il filo (richiesta di Luca, 27/12/2026). Senza scena.
var bad := 0
const I := Carte.Id
const F := Vector2i(10, 8)     # la casella di mezzo: il filo va da (10, 7) a (10, 9)


func _init() -> void: _dove(); _come(); _catene(); _morti(); _computer(); print("ERRORI %d" % bad); quit(bad)
func ok(n: String, v: bool) -> void:
	print("OK      " if v else "ERRORE  ", n)
	if not v: bad += 1
func un(b: Battle, i: int) -> UnitaCarte: return b.units[i]
func di(ev: Array[Dictionary], t: String) -> Array: return ev.filter(func(e: Dictionary) -> bool: return e.type == t)


## Il blu 0 in (9, 8) ha teso il filo verso destra e poi si e tolto. Il rosso 5 arriva da destra. Gli altri lontani, oltre un muro.
func campo(posti := {}, prepara := Callable()) -> BattagliaOperatori:
	var t := TavolaCarte.new(Vector2i(24, 20))
	for x in 24: t.add_wall(Vector2i(x, 14), Vector2i(x, 15))
	if prepara.is_valid(): prepara.call(t)
	var us: Array[Unit] = []
	for id in 10: us.append(UnitaCarte.new(id, id / 5, Unit.Role.ASSAULT, Vector2i(id % 5 * 2 + (0 if id < 5 else 12), 18)))
	var b := BattagliaOperatori.new(t, us, 3, 0, [])
	un(b, 0).cell = Vector2i(9, 8); un(b, 5).cell = Vector2i(13, 8)
	for u: UnitaCarte in b.units: u.verso = Vector2i.ZERO; u.mano.clear(); u.scudo = 0
	b._refresh_sight(); un(b, 0).mano = [I.FILO] as Array[int]; b.apply({type = "card", unit = 0, card = 0, to = F})
	un(b, 0).cell = Vector2i(1, 18); for id: int in posti: un(b, id).cell = posti[id]
	b._refresh_sight(); b.apply({type = "end_turn"}); return b


func passa(b: Battle, to := Vector2i(10, 8)) -> Array[Dictionary]: return b.apply({type = "move", unit = 5, to = to})


func _dove() -> void:
	var b := campo(); var z := b.zona_filo(b.trappole[F].celle); var attese := []
	for x in range(9, 12): for y in range(6, 11): attese.append(Vector2i(x, y))
	ok("filo intero: 5x3, una casella oltre ogni capo", z.size() == 15 and attese.all(func(c: Vector2i) -> bool: return c in z))
	b = campo({}, func(t: TavolaCarte) -> void: t.add_wall(Vector2i(10, 9), Vector2i(10, 10)); t.add_wall(Vector2i(9, 9), Vector2i(9, 10)); t.add_wall(Vector2i(11, 9), Vector2i(11, 10)))
	z = b.zona_filo(b.trappole[F].celle); ok("il muro ripara", Vector2i(10, 10) not in z and Vector2i(10, 6) in z)
	ok("una granata resta 3x3", b.area_granata(F).size() == 9); passa(b); ok("anche dopo lo scoppio", b._larghi.is_empty() and b.area_granata(F).size() == 9)


func _come() -> void:
	var b := campo({6: Vector2i(11, 6), 1: Vector2i(9, 10), 2: Vector2i(8, 8)}); var ev := passa(b)
	ok("chi ci passa prende i danni di una granata", un(b, 5).hp == un(b, 5).max_hp - Carte.GRANATA_DANNO and di(ev, "boom").size() == 1 and di(ev, "trap").size() == 1)
	ok("anche il compagno in fondo al filo", un(b, 6).hp <= un(b, 6).max_hp - Carte.GRANATA_DANNO)
	ok("e gli amici di chi l'ha teso", un(b, 1).hp <= un(b, 1).max_hp - Carte.GRANATA_DANNO); ok("fuori dalla zona niente", un(b, 2).hp == un(b, 2).max_hp)
	ok("spinge via", di(ev, "push").size() >= 2); ok("il filo non c'e piu", b.trappole.is_empty()); ok("fa rumore per l'allarme", ev.reduce(func(n: int, e: Dictionary) -> int: return n + Allarme.rumore(e), 0) == Allarme.SCOPPIO)
	b = campo(); un(b, 5).hp = 2; ev = passa(b); ok("chi muore cade una volta sola", not un(b, 5).is_alive() and di(ev, "eliminated").size() == 1)
	b = campo({5: Vector2i(13, 7)}); passa(b, Vector2i(10, 7)); ok("da un capo del filo vola via", un(b, 5).hp <= un(b, 5).max_hp - 2 and un(b, 5).cell == Vector2i(10, 6))
	b = campo(); for i in range(6, 10): un(b, i).hp = 0
	un(b, 5).hp = 1; ev = passa(b); ok("se era l'ultimo finisce la partita, una volta", b.is_over and di(ev, "game_over").size() <= 1)
	var cr := Cronaca.new(); b = campo({1: Vector2i(9, 10)}); cr.segna({type = "card", unit = 0}, [{type = "card", unit = 0, id = I.FILO, to = F}] as Array[Dictionary]); ev = passa(b); cr.segna({type = "move", unit = 5}, ev)
	ok("il merito e di chi l'ha teso, il fuoco amico no", cr.soldati[0].danni == 2)


func _catene() -> void:
	var b := campo({}, func(t: TavolaCarte) -> void:
		t.add_crate(Vector2i(11, 6), "p_barile_m"); t.barili[Vector2i(11, 6)] = true
		t.add_crate(Vector2i(9, 10), "p_scatoloni_m"); t.rompibili[Vector2i(9, 10)] = {celle = [Vector2i(9, 10)], nome = "p_scatoloni_m", colpi = 0})
	var ev := passa(b); ok("fa saltare il barile vicino", di(ev, "boom").size() == 2 and b.board.barili.is_empty()); ok("e rompe i ripari", b.board.is_walkable(Vector2i(9, 10)) or not di(ev, "cover").is_empty())
	# un filo che ne spinge uno su un altro filo
	b = campo({5: Vector2i(13, 7)}); var altro := {team = 0, tipo = I.FILO, celle = [Vector2i(10, 6)]}; b.trappole[Vector2i(10, 6)] = altro; ev = passa(b, Vector2i(10, 7))
	ok("chi vola su un altro filo fa saltare anche quello", di(ev, "boom").size() == 2 and b.trappole.is_empty() and b._larghi.is_empty())


## Contro i morti: stessa cosa, e il rumore li chiama.
func _morti() -> void:
	var t := TavolaZombie.new(Vector2i(24, 18)); var us: Array[Unit] = []
	for i in 5: us.append(UnitaCarte.new(i, 0, Unit.Role.ASSAULT, Vector2i(0, 4 + i * 3)))
	var b := BattagliaRazze.new(t, us, 1, [], {}); b.units.resize(5); b._visible = [{}, {}]; b.ricordi = [{}, {}]; b.current_team = 1
	var z := b._nuovo(Zombie.Tipo.VAGANTE, Vector2i(11, 8)); var y := b._nuovo(Zombie.Tipo.VAGANTE, Vector2i(9, 10)); z.start_turn(); z.verso = Vector2i.ZERO; b._refresh_sight()
	var celle := [F, F + Vector2i.DOWN, F + Vector2i.UP]; for c: Vector2i in celle: b.trappole[c] = {team = 0, tipo = I.FILO, celle = celle}
	var vz := z.hp; var vy := y.hp; var ev: Array[Dictionary] = []; z.cell = F; b._passo(z, Vector2i(11, 8), ev); b._ascoltano(ev)
	ok("ne prende due insieme", (z.hp < vz or not z.is_alive()) and (y.hp < vy or not y.is_alive())); ok("e lo sentono", b.ultimo_rumore == F)


func _computer() -> void:
	var b := campo(); ok("il computer sa dove salterebbe col suo filo", b.sotto_filo(0, Vector2i(9, 8)) and b.sotto_filo(0, Vector2i(11, 10)) and not b.sotto_filo(0, Vector2i(8, 8)) and not b.sotto_filo(1, Vector2i(9, 8)))
