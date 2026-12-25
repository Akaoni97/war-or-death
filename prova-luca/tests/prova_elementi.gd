extends SceneTree
## Fuoco vivo, benzina, acqua e corrente: le regole. La scena la guarda prova_elementi_scena.gd.
var bad := 0
const IO := Vector2i(10, 9)
const LUI := Vector2i(16, 9)


func _init() -> void: _run.call_deferred()
func ok(n: String, v: bool) -> void:
	print("OK      " if v else "ERRORE  ", n)
	if not v: bad += 1
func un(b: BattagliaTattica, i: int) -> UnitaCarte: return b.units[i]
func di(ev: Array[Dictionary], t: String) -> Array: return ev.filter(func(e: Dictionary) -> bool: return e.type == t)


## cose: elenco di [modello, caselle]. Blu 0 in (10, 9), rosso 5 in (16, 9), gli altri lontani.
func campo(cose := [], prepara := Callable(), sd := 1) -> BattagliaFisica:
	var t := TavolaCarte.new(Vector2i(24, 18))
	for c in cose:
		var o := {celle = c[1], nome = c[0], colpi = 0}
		for q in c[1]: t.add_crate(q, c[0]); if c[0] == "p_barile_m": t.barili[q] = true
		if Ripari.PEZZO.has(c[0]): for q in c[1]: t.rompibili[q] = o
	if prepara.is_valid(): prepara.call(t)
	var us: Array[Unit] = []
	for id in 10: us.append(UnitaCarte.new(id, id / 5, Unit.Role.ASSAULT, Vector2i(id % 5 * 2, 0 if id < 5 else 17)))
	var b := BattagliaFisica.new(t, us, sd, 0, [])
	un(b, 0).cell = IO; un(b, 5).cell = LUI
	for u: UnitaCarte in b.units: u.verso = Vector2i.ZERO; u.mano.clear()
	b._refresh_sight(); return b


func fine(b: BattagliaFisica) -> Array[Dictionary]: return b.apply({type = "end_turn"})
func fuoco(b: BattagliaFisica, c: Vector2i, turni := 4) -> void: b._tav().fuoco[c] = turni


## Prova con tanti semi finche `si` non e vera: il fuoco si allarga a caso.
func seme(cose: Array, si: Callable, prepara := Callable()) -> BattagliaFisica:
	for sd in range(1, 60):
		var b := campo(cose, prepara, sd)
		if si.call(b): return b
	return null


func _fuoco() -> void:
	var c := Vector2i(12, 4); var quante := 0
	for sd in 200:
		var b := campo([["p_cassa_m", [c]]], Callable(), sd); fuoco(b, c + Vector2i.LEFT); fine(b)
		if not b.incendi.is_empty(): ok("a meta round ancora niente", false)
		fine(b); if not b.incendi.is_empty(): quante += 1
	ok("a fine round prende fuoco circa una volta su due (%d su 200)" % quante, quante > 75 and quante < 125)
	for cosa in ["p_jersey_m", "p_server_m", "p_pallet_m", "p_mattoni_m"]:
		var mai := true
		for sd in 20: var b := campo([[cosa, [c]]], Callable(), sd); fuoco(b, c + Vector2i.LEFT); fine(b); fine(b); mai = mai and b.incendi.is_empty()
		ok("non brucia: " + cosa, mai)
	var acceso := func(b: BattagliaFisica) -> bool: fuoco(b, c + Vector2i.LEFT, 2); fine(b); fine(b); return not b.incendi.is_empty()
	var b := seme([["p_cassa_m", [c]]], acceso); ok("fa fumo sulla sua casella", b._tav().fumo.get(c, 0) == 4 and not b.board.has_line_of_sight(c + Vector2i(-3, 0), c + Vector2i(3, 0)))
	un(b, 0).cell = c + Vector2i.RIGHT; un(b, 5).cell = c + Vector2i.DOWN; var ev := fine(b)
	ok("scotta chi comincia il turno attaccato", un(b, 5).hp == un(b, 5).max_hp - 1 and un(b, 0).hp == un(b, 0).max_hp and di(ev, "hurt")[0].causa == "fuoco")
	ev = fine(b); ok("anche l'altra squadra, al suo turno", un(b, 0).hp == un(b, 0).max_hp - 1); fine(b); ok("dopo tre turni regge ancora", b.board.is_crate(c)); ev = fine(b)
	ok("dopo 2 round e cenere", not b.board.is_crate(c) and b.incendi.is_empty() and di(ev, "cover")[0].causa == "fuoco" and di(ev, "cover")[0].giu and not b._tav().fumo.has(c))
	# in fila: al massimo due passaggi
	var fila := range(4).map(func(i: int) -> Array: return ["p_cassa_m", [c + Vector2i(i, 0)]]); var max_passi := 0; var arrivati := {}
	for sd in 40:
		b = campo(fila, Callable(), sd); fuoco(b, c + Vector2i.LEFT)
		for k in 16: fine(b); for i in b.incendi: max_passi = maxi(max_passi, i.passi); arrivati[i.o.celle[0].x - c.x] = true
		if b.is_over: ok("la partita non doveva finire", false)
	ok("al massimo due passaggi: brucia la prima e la seconda", max_passi == 2 and arrivati.has(0) and arrivati.has(1) and not arrivati.has(2) and not arrivati.has(3))
	var salvo := true
	for sd in 20: b = campo([["p_cassa_m", [c]]], func(t: TavolaCarte) -> void: t.add_wall(c, c + Vector2i.LEFT), sd); fuoco(b, c + Vector2i.LEFT); fine(b); fine(b); salvo = salvo and b.incendi.is_empty()
	ok("non passa i muri", salvo); salvo = true
	for sd in 20: b = campo([["p_cassa_m", [c]]], func(t: TavolaCarte) -> void: t.pioggia[c] = true, sd); fuoco(b, c + Vector2i.LEFT); fine(b); fine(b); salvo = salvo and b.incendi.is_empty()
	ok("sotto la pioggia non prende", salvo)
	b = seme([["p_cassa_m", [c]]], acceso); var o := b.board.rompibili[c]; b._cede(o, IO, true); ok("se lo rompono prima, non brucia piu", b.incendi.is_empty())
	b = campo([], func(t: TavolaCarte) -> void: t.pioggia[Vector2i(12, 9)] = true); un(b, 0).mano.append(Carte.Id.MOLOTOV); ev = b.apply({type = "card", unit = 0, card = 0, to = Vector2i(12, 9)})
	ok("la molotov sotto la pioggia dura un round", not ev.is_empty() and b._tav().fuoco[Vector2i(12, 9)] == 2 and b._tav().fuoco[Vector2i(12, 8)] == 4)


func _barile() -> void:
	var k := Vector2i(15, 9); var cose := [["p_barile_m", [k]]]; var buca := {type = "barrel", unit = 0, to = k, come = "buca"}; var scia := [Vector2i(14, 9), Vector2i(13, 9), Vector2i(12, 9), Vector2i(11, 9)]
	var bucato := func(b: BattagliaFisica) -> bool: un(b, 5).cell = Vector2i(12, 9); return not di(b.apply(buca), "scia").is_empty()
	var b := campo(cose); ok("dove colerebbe, prima di sparare", Array(b.bucabile(un(b, 0), k)) == scia and b.bucati.is_empty())
	b = seme(cose, bucato); ok("bucato: 4 caselle verso chi ha sparato, il barile resta", b.bucati[k] == scia and b.board.barili.has(k) and un(b, 0).ap == 1 and un(b, 0).has_shot)
	ok("non si buca due volte", b.apply(buca.merged({unit = 1}, true)).is_empty()); ok("chi ha gia sparato non accende", b.tiro_scia(un(b, 0), scia[1]).is_empty())
	ok("senza fiamme non succede niente", un(b, 5).hp == un(b, 5).max_hp and b._tav().fuoco.is_empty())
	var ev: Array[Dictionary] = []
	for sd in 40:
		b = seme(cose, bucato); b._rng.seed = sd; un(b, 1).cell = Vector2i(12, 5); ev = b.apply({type = "barrel", unit = 1, to = scia[2], come = "scia"})
		if not ev.is_empty() and ev[0].hit: break
	ok("un tiro la accende tutta, poi salta il barile", di(ev, "vampa").size() == 1 and di(ev, "boom").size() == 1 and not b.board.barili.has(k) and scia.all(func(c: Vector2i) -> bool: return b._tav().fuoco.has(c)))
	ok("chi ci stava sopra prende 1", un(b, 5).hp == un(b, 5).max_hp - 1 and di(ev, "hurt")[0].causa == "vampata"); ok("la vampata viene prima del botto", ev.find(di(ev, "vampa")[0]) < ev.find(di(ev, "boom")[0]))
	fine(b); fine(b); ok("dura un round", scia.all(func(c: Vector2i) -> bool: return not b._tav().fuoco.has(c)))
	b = seme(cose, bucato); b._tav().fuoco[Vector2i(13, 10)] = 4; ev = fine(b); ok("si accende anche da una fiamma accanto", di(ev, "vampa").size() == 1 and di(ev, "boom").size() == 1)
	b = seme(cose, bucato); ev = b._esplode(Vector2i(11, 7)); b._elementi(ev); ok("e da uno scoppio li vicino no, se non la tocca", di(ev, "vampa").is_empty())
	ev = b._esplode(Vector2i(11, 8)); b._elementi(ev); ok("se la tocca si", di(ev, "vampa").size() == 1)
	b = seme(cose, bucato); un(b, 1).cell = Vector2i(15, 5); un(b, 1).mira = true; ev = []
	for sd in 40: b._rng.seed = sd; un(b, 1).ap = 2; un(b, 1).has_shot = false; ev = b.apply({type = "barrel", unit = 1, to = k}); if ev[0].hit: break
	ok("FAI SALTARE su un barile bucato accende anche la scia", di(ev, "boom").size() == 1 and di(ev, "vampa").size() == 1)
	b = campo(cose, func(t: TavolaCarte) -> void: t.add_wall(Vector2i(13, 9), Vector2i(12, 9))); ok("la benzina non passa i muri", Array(b.bucabile(un(b, 0), k)).size() <= 2)
	b = campo(cose + [["p_libreria_m", [Vector2i(14, 9)]]]); var evv: Array[Dictionary] = [b._cede(b.board.rompibili[Vector2i(14, 9)], IO, true)]; b._crollano(evv); b._elementi(evv)
	ok("schiacciato da un crollo perde benzina dall'altra parte", b.bucati.get(k, []) == [Vector2i(16, 9), Vector2i(17, 9), Vector2i(18, 9), Vector2i(19, 9)])
	var due := campo([["p_barile_m", [k]], ["p_barile_m", [Vector2i(11, 10)]]]); due.bucati[k] = scia; due.bucati[Vector2i(11, 10)] = [Vector2i(10, 9), Vector2i(9, 9)]; ev = due._esplode(Vector2i(15, 10)); due._elementi(ev)
	ok("una scia accende l'altra", di(ev, "vampa").size() == 2 and due.board.barili.is_empty())


func _acqua() -> void:
	var c := Vector2i(14, 9); var b := campo([["p_distributore_m", [c]]]); var ev: Array[Dictionary] = [b._cede(b.board.rompibili[c], IO, false)]; b._elementi(ev)
	ok("colpito perde acqua: 5 caselle attorno", b._tav().acqua.size() == 5 and di(ev, "allaga")[0].celle.size() == 5 and b._tav().corrente.is_empty())
	b._cede(b.board.rompibili[c], IO, false); b._elementi(ev); ok("una volta sola", b._tav().acqua.size() == 5)
	var dentro: Vector2i = b._tav().acqua.keys()[1]; un(b, 5).cell = dentro; ev = [b._cede(b.board.rompibili[c], IO, true)]; b._pendono.clear(); b._elementi(ev)
	ok("distrutto da la scossa a tutta la pozza", di(ev, "scossa").size() == 1 and b._tav().corrente.size() == 5 and un(b, 5).hp == un(b, 5).max_hp - 1 and di(ev, "hurt")[0].causa == "scossa")
	b._folgora([dentro], ev); ok("una volta per turno", un(b, 5).hp == un(b, 5).max_hp - 1); fine(b)
	ok("al suo turno: un'azione in meno e un'altra scossa", un(b, 5).ap == Unit.MAX_AP - 1 and un(b, 5).hp == un(b, 5).max_hp - 2); un(b, 5).cell = LUI; fine(b); fine(b); ok("poi di nuovo una in meno, e basta", un(b, 5).ap == 1); fine(b); fine(b); ok("e poi torna intera", un(b, 5).ap == 2)
	ok("dopo 2 round la corrente finisce, l'acqua resta", b._tav().corrente.is_empty() and b._tav().acqua.size() == 5)
	# chi ci entra
	b = campo(); b._tav().acqua = {Vector2i(11, 9): true, Vector2i(12, 9): true}; b._tav().corrente = {Vector2i(11, 9): 4, Vector2i(12, 9): 4}; b.apply({type = "move", unit = 0, to = Vector2i(13, 9)})
	ok("attraversarla: una scossa sola", (un(b, 0).cell != Vector2i(13, 9)) or un(b, 0).hp in [un(b, 0).max_hp, un(b, 0).max_hp - 1]); un(b, 1).cell = Vector2i(11, 8); un(b, 1).hp = 1; ev = b.apply({type = "move", unit = 1, to = Vector2i(11, 9)})
	ok("puo mettere a terra", not un(b, 1).is_alive() and di(ev, "eliminated").size() == 1)
	b = campo(); b._tav().corrente = {IO: 4}; un(b, 0).soppresso = true; b.scossi[0] = true; fine(b); un(b, 0).cell = Vector2i(9, 9); fine(b); ok("soppresso e fulminato: una sola azione in meno", un(b, 0).ap == 1)
	# acqua e fuoco
	b = campo([["p_serbatoio_m", [c]], ["p_cassa_m", [Vector2i(14, 11)]]]); fuoco(b, Vector2i(14, 10)); b.incendi.append({o = b.board.rompibili[Vector2i(14, 11)], turni = 4, passi = 1}); b.bucati[Vector2i(1, 1)] = [Vector2i(13, 9), Vector2i(3, 3)]
	ev = [b._cede(b.board.rompibili[c], IO, false)]; b._elementi(ev); ok("l'acqua spegne fiamme, oggetti e benzina", not b._tav().fuoco.has(Vector2i(14, 10)) and b.incendi.is_empty() and di(ev, "spento").size() == 1 and b.bucati[Vector2i(1, 1)] == [Vector2i(3, 3)])
	ok("e la molotov li non prende", Vector2i(14, 10) not in b.caselle_fuoco(Vector2i(14, 11)))
	b = campo([["p_serbatoio_m", [c]]], func(t: TavolaCarte) -> void: for x in 24: for y in 18: t.quote[Vector2i(x, y)] = 0 if x >= 14 else 1); b._cede(b.board.rompibili[c], IO, false); b._elementi(ev); ok("l'acqua non sale", b._tav().acqua.keys().all(func(q: Vector2i) -> bool: return q.x >= 14))
	# frigoriferi veri: non si rompono ma perdono, e uno scoppio li frigge
	var f := [["p_frigo_m", [c, Vector2i(14, 10)]]]; b = campo(f); ev = b._esplode(Vector2i(13, 8)); b._elementi(ev); ok("frigorifero: uno scoppio allaga e da la scossa insieme", b._tav().acqua.size() == 5 and b._tav().corrente.size() == 5 and b.board.is_crate(c))
	b = campo(f); ev = []; un(b, 5).cell = Vector2i(15, 9); b._rovina(Vector2i(15, 9), IO, ev, 0); b._elementi(ev); ok("un colpo a chi ci sta dietro: solo acqua", b._tav().acqua.size() == 5 and b._tav().corrente.is_empty())
	b = campo(f); var pre := b.prevista(b.area_granata(Vector2i(13, 8))); ev = b._esplode(Vector2i(13, 8)); b._elementi(ev); ok("l'anteprima dice il vero", pre.acqua == di(ev, "allaga")[0].celle and pre.scossa.size() == 5)
	b = campo([["p_server_m", [c]]]); ok("senza acqua niente scossa", b.prevista(b.area_granata(c)).scossa.is_empty())
	b = campo([["p_server_m", [c]]], func(t: TavolaCarte) -> void: t.quadri = [{nome = "X", cella = Vector2i(1, 1), su = Vector2i.UP, zona = [Rect2i(12, 7, 5, 5)], lampade = []}]); b._tav().acqua[Vector2i(14, 10)] = true
	var spento := campo([["p_server_m", [c]]], func(t: TavolaCarte) -> void: t.quadri = b.board.quadri); spento._tav().acqua[Vector2i(14, 10)] = true; spento._tav().gira_quadro(0)
	var strappo := campo([], func(t: TavolaCarte) -> void: t.quadri = b.board.quadri); strappo._tav().acqua[Vector2i(1, 2)] = true; var se: Array[Dictionary] = []; strappo._quadro_colpito(un(strappo, 0), Vector2i(1, 1), Vector2i.UP, {fine = ""}, se); strappo._elementi(se)
	ok("un quadro strappato vicino all'acqua da la scossa", strappo._tav().corrente.size() == 1)
	for x in [b, spento]: var e: Array[Dictionary] = [x._cede(x.board.rompibili[c], IO, true)]; x._pendono.clear(); x._elementi(e)
	ok("col quadro staccato non c'e corrente", b._tav().corrente.size() == 1 and spento._tav().corrente.is_empty()); un(b, 0).cell = Vector2i(1, 2); b.apply({type = "quadro", unit = 0, to = Vector2i(1, 1)}); ok("e staccarlo la toglie", b._tav().corrente.is_empty())


## Partite intere del computer su ogni mappa, e la stessa partita due volte con lo stesso seme.
func _partite() -> void:
	const P := preload("res://partita/partita_carte.gd"); var conta := {}
	for m: Mappa in [Mappa.new(), MappaSupermercato.new(), MappaUffici.new(), MappaFavela.new(), MappaTrincee.new(), MappaOspedale.new()]:
		m.build_rules(); var esiti := []; var bene := true; var piu := 0; var n := 0
		for giro in 2:
			seed(5); var us: Array[Unit] = []
			for id in 10: us.append(UnitaCarte.new(id, id / 5, Battle.SQUAD[id % 5], m.partenze[id / 5][id % 5]))
			Vista.schiera(us); var b := BattagliaFisica.new(TavolaCarte.da(m.board), us, 95, 0, m.casse_carte if not m.casse_carte.is_empty() else Carte.CASSE); var ai := [P.crea_cpu(0, m.pattuglia), P.crea_cpu(1, m.pattuglia)]; n = 0
			while not b.is_over and n < 4000 and bene:
				var t := Time.get_ticks_msec(); var a: Dictionary = ai[b.current_team].choose(b); piu = maxi(piu, Time.get_ticks_msec() - t); n += 1; var ev := b.apply(a)
				bene = not ev.is_empty() and b._perdite.is_empty() and b._scariche.is_empty() and b._vampe.is_empty() and b._tav().corrente.keys().all(func(c: Vector2i) -> bool: return b._tav().acqua.has(c))
				for e in ev: conta[e.type] = conta.get(e.type, 0) + 1
			bene = bene and b.is_over; esiti.append([b.winner, n, b.units.map(func(u: Unit) -> Array: return [u.cell, u.hp])])
		ok("%s: finisce, scelta piu lenta %d ms" % [m.nome, piu], bene and piu < 400); ok("%s: stesso seme, stessa partita" % m.nome, esiti[0] == esiti[1]); m.free()
	print("        ", conta)


func _run() -> void:
	_fuoco(); _barile(); _acqua(); _partite()
	print("TUTTO OK" if bad == 0 else "ERRORI: %d" % bad); quit(bad)
