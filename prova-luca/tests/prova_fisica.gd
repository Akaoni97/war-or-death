extends SceneTree
## Colpi veri e onda d'urto: le regole. La scena la guarda prova_fisica_schermo.gd.
var bad := 0
const UNO := Vector2i(10, 9)


func _init() -> void: _run.call_deferred()
func ok(n: String, v: bool) -> void:
	print("OK      " if v else "ERRORE  ", n)
	if not v: bad += 1
func un(b: BattagliaTattica, i: int) -> UnitaCarte: return b.units[i]
func di(ev: Array[Dictionary], t: String) -> Array: return ev.filter(func(e: Dictionary) -> bool: return e.type == t)
func fine(v: Dictionary) -> String: return v.passi[-1].tipo


## Campo aperto: il blu 0 in (10, 9), il rosso 5 in (12, 9), gli altri lontani. cose: casella -> modello. prepara: ritocca la tavola.
func campo(sd: int, cose := {}, prepara := Callable()) -> BattagliaFisica:
	var t := TavolaCarte.new(Vector2i(24, 18))
	for c in cose:
		t.add_crate(c, cose[c])
		if cose[c] == "p_barile_m": t.barili[c] = true
		if Ripari.PEZZO.has(cose[c]): t.rompibili[c] = {celle = [c], nome = cose[c], colpi = 0}
	if prepara.is_valid(): prepara.call(t)
	var us: Array[Unit] = []
	for id in 10: us.append(UnitaCarte.new(id, id / 5, Unit.Role.ASSAULT, Vector2i(id % 5 * 2, 0 if id < 5 else 17)))
	var b := BattagliaFisica.new(t, us, sd, 0, [])
	un(b, 0).cell = UNO; un(b, 5).cell = Vector2i(12, 9)
	for u: UnitaCarte in b.units: u.verso = Vector2i.ZERO; u.mano.clear()
	b._refresh_sight(); return b


## Tanti tiri uguali: restituisce [mancati, quanti hanno fatto `cosa`].
func tiri(n: int, fai: Callable, cosa: Callable) -> Array:
	var persi := 0; var si := 0
	for sd in n:
		var b: BattagliaFisica = fai.call(sd); var ev := b.apply({type = "shoot", unit = 0, target = 5})
		if ev[0].hit: continue
		persi += 1; si += int(cosa.call(b, ev))
	return [persi, si]


func _strada() -> void:
	var b := Board.new(Vector2i(24, 18)); var v := Traiettoria.segui(b, UNO, Vector2i(12, 9))
	ok("va dritto per %d caselle" % Traiettoria.OLTRE, v.passi.size() == Traiettoria.OLTRE and v.passi[-1].cella == Vector2i(16, 9) and v.punti[-1].is_equal_approx(Vector2(17, 9.5)))
	v = Traiettoria.segui(b, UNO, Vector2i(12, 11)); ok("anche in diagonale", v.passi[-1].cella == Vector2i(16, 15))
	v = Traiettoria.segui(b, UNO, Vector2i(14, 10)); ok("e di sbieco, un lato alla volta", v.passi[0].cella == Vector2i(15, 10) and v.passi[-1].cella == Vector2i(18, 11))
	v = Traiettoria.segui(b, UNO, Vector2i(22, 9)); ok("esce dalla mappa", fine(v) == "vuoto" and v.passi.size() == 2)
	b.add_wall(Vector2i(13, 9), Vector2i(14, 9)); v = Traiettoria.segui(b, UNO, Vector2i(12, 9)); ok("il muro lo ferma", fine(v) == "muro" and v.passi[-1].cella == Vector2i(13, 9) and v.punti[-1].is_equal_approx(Vector2(14, 9.5)))
	b = Board.new(Vector2i(24, 18)); b.add_crate(Vector2i(14, 9), "p_jersey_m"); ok("il cemento lo ferma", fine(Traiettoria.segui(b, UNO, Vector2i(12, 9))) == "solido")
	b.add_crate(Vector2i(14, 9), "p_containerA_m"); v = Traiettoria.segui(b, UNO, Vector2i(12, 9))
	ok("sulla lamiera di fronte torna indietro", v.passi.map(func(p: Dictionary) -> Vector2i: return p.cella) == [Vector2i(13, 9), Vector2i(14, 9), Vector2i(12, 9), Vector2i(11, 9), UNO])
	# parete di lamiera lunga, presa di sbieco: angolo uguale
	b = Board.new(Vector2i(24, 18)); for x in 24: b.add_crate(Vector2i(x, 12), "p_containerA_m")
	v = Traiettoria.segui(b, Vector2i(8, 9), Vector2i(10, 10)); var p: Array = v.punti
	ok("di sbieco rimbalza ad angolo uguale", p.size() == 3 and is_equal_approx(p[1].y, 12.0) and is_equal_approx((p[1] - p[0]).normalized().x, (p[2] - p[1]).normalized().x) and is_equal_approx((p[1] - p[0]).normalized().y, -(p[2] - p[1]).normalized().y))
	v = Traiettoria.segui(b, Vector2i(8, 8), Vector2i(10, 10)); ok("anche giusto sullo spigolo", v.passi.map(func(q: Dictionary) -> Vector2i: return q.cella) == [Vector2i(11, 11), Vector2i(12, 12), Vector2i(12, 11), Vector2i(13, 10), Vector2i(14, 9), Vector2i(15, 8)])
	b.add_crate(Vector2i(13, 9), "p_containerA_m"); ok("rimbalza una volta sola", Traiettoria.segui(b, Vector2i(8, 8), Vector2i(10, 10)).passi.filter(func(q: Dictionary) -> bool: return q.tipo == "rimbalzo").size() == 1)
	# altezze
	b = Board.new(Vector2i(24, 18)); for x in 24: for y in 18: b.quote[Vector2i(x, y)] = 2 if x > 13 else 0
	ok("un piano piu su lo ferma", fine(Traiettoria.segui(b, UNO, Vector2i(12, 9))) == "muro"); ok("un piano piu giu ci vola sopra", fine(Traiettoria.segui(b, Vector2i(17, 9), Vector2i(15, 9))) == "sopra")
	# avanti e indietro in ogni direzione: nessuna strada infinita, nessun salto
	var bene := true; var caso := RandomNumberGenerator.new(); caso.seed = 4
	for k in 3000:
		b = Board.new(Vector2i(24, 18)); for i in 60: b.add_crate(Vector2i(caso.randi_range(0, 23), caso.randi_range(0, 17)), ["p_containerA_m", "p_cassa_m"][i % 2])
		var da := Vector2i(caso.randi_range(0, 23), caso.randi_range(0, 17)); var a := Vector2i(caso.randi_range(0, 23), caso.randi_range(0, 17))
		if da == a or b.is_crate(a): continue
		v = Traiettoria.segui(b, da, a); var prima := a
		for q: Dictionary in v.passi:
			if q.tipo not in ["passa", "sopra"]: continue
			var d: Vector2i = (q.cella - prima).abs(); bene = bene and maxi(d.x, d.y) == 1 and not b.is_crate(q.cella); prima = q.cella
		for i in range(1, v.punti.size()): bene = bene and v.punti[i].distance_to(v.punti[i - 1]) < 8 and Rect2(-0.01, -0.01, 24.02, 18.02).has_point(v.punti[i])
	ok("3000 tiri a caso: passi sempre vicini, mai dentro un oggetto", bene)


func _colpi() -> void:
	var dietro := func(chi: int) -> Callable: return func(sd: int) -> BattagliaFisica: var b := campo(sd); un(b, chi).cell = Vector2i(15, 9); b._refresh_sight(); return b
	var r := tiri(1200, dietro.call(6), func(b: BattagliaFisica, ev: Array[Dictionary]) -> bool: return un(b, 6).hp < un(b, 6).max_hp and di(ev, "hurt").size() == 1 and ev.filter(func(e: Dictionary) -> bool: return e.has("vagante"))[0].damage == Traiettoria.DANNO)
	ok("chi sta dietro lo prende il %d%% (%d%%)" % [Traiettoria.PERCENTO, 100 * r[1] / r[0]], absf(100.0 * r[1] / r[0] - Traiettoria.PERCENTO) < 8)
	r = tiri(400, dietro.call(1), func(b: BattagliaFisica, _ev: Array[Dictionary]) -> bool: return un(b, 1).hp < un(b, 1).max_hp); ok("compagni compresi (%d%%)" % (100 * r[1] / r[0]), r[1] > r[0] / 3)
	r = tiri(200, dietro.call(6), func(b: BattagliaFisica, _ev: Array[Dictionary]) -> bool: un(b, 6).hp = 5; return un(b, 5).hp < un(b, 5).max_hp); ok("chi e stato mancato resta illeso", r[1] == 0)
	r = tiri(240, func(sd: int) -> BattagliaFisica: return campo(sd, {Vector2i(11, 9): "p_jersey_m"}), func(_b: BattagliaFisica, ev: Array[Dictionary]) -> bool: return not di(ev, "prosegue").is_empty()); ok("se il bersaglio e al riparo il colpo si ferma li", r[0] > 5 and r[1] == 0)
	r = tiri(240, func(sd: int) -> BattagliaFisica: var b := campo(sd, {Vector2i(11, 9): "p_cassa_m"}); b.board.rompibili[Vector2i(11, 9)].colpi = 2; return b, func(_b: BattagliaFisica, ev: Array[Dictionary]) -> bool: return not di(ev, "prosegue").is_empty()); ok("anche se e il colpo che lo distrugge", r[0] > 5 and r[1] == 0)
	r = tiri(240, func(sd: int) -> BattagliaFisica: return campo(sd, {Vector2i(14, 9): "p_barile_m"}), func(b: BattagliaFisica, ev: Array[Dictionary]) -> bool: return di(ev, "boom").size() == 1 and not b.board.is_crate(Vector2i(14, 9))); ok("il barile salta sempre", r[0] > 5 and r[1] == r[0])
	r = tiri(240, func(sd: int) -> BattagliaFisica: return campo(sd, {Vector2i(14, 9): "p_cassa_m"}), func(b: BattagliaFisica, ev: Array[Dictionary]) -> bool: return di(ev, "cover").size() == 1 and b.board.rompibili[Vector2i(14, 9)].colpi == 1); ok("il riparo dietro prende un colpo", r[0] > 5 and r[1] == r[0])
	r = tiri(240, func(sd: int) -> BattagliaFisica: return campo(sd, {Vector2i(14, 9): "p_server_m"}), func(b: BattagliaFisica, ev: Array[Dictionary]) -> bool: return b.board.rompibili[Vector2i(14, 9)].colpi == 1 and di(ev, "prosegue")[0].punti.size() == 3 or un(b, 0).hp < un(b, 0).max_hp or un(b, 5).hp < un(b, 5).max_hp); ok("il server prende il colpo e lo rimanda", r[0] > 5 and r[1] == r[0])
	r = tiri(300, func(sd: int) -> BattagliaFisica: return campo(sd, {Vector2i(14, 9): "p_containerA_m"}), func(b: BattagliaFisica, _ev: Array[Dictionary]) -> bool: return un(b, 0).hp < un(b, 0).max_hp or un(b, 5).hp < un(b, 5).max_hp); ok("di rimbalzo ci si puo sparare addosso (%d su %d)" % [r[1], r[0]], r[1] > r[0] / 3)
	var luce := func(t: TavolaCarte) -> void: t.add_wall(Vector2i(14, 9), Vector2i(15, 9)); t.quadri = [{nome = "Prova", cella = Vector2i(14, 9), su = Vector2i.RIGHT, zona = [Rect2i(12, 7, 6, 6)], lampade = []}]
	r = tiri(240, func(sd: int) -> BattagliaFisica: return campo(sd, {}, luce), func(b: BattagliaFisica, ev: Array[Dictionary]) -> bool: return di(ev, "quadro").size() == 1 and b._tav().al_buio(Vector2i(13, 8))); ok("il quadro sul muro si stacca", r[0] > 5 and r[1] == r[0])
	# materiali
	var b := campo(1, {Vector2i(11, 9): "p_scatoloni_m"}); ok("il cartone non ripara", b.tiro_noto(un(b, 0), un(b, 5)).damage == Battle.DAMAGE)
	b = campo(1, {Vector2i(11, 9): "p_cassa_m"}); ok("il legno si", b.tiro_noto(un(b, 0), un(b, 5)).damage == Battle.DAMAGE_COVERED)
	var senza := BattagliaTelecamera.new(TavolaCarte.da(b.board), b.units, 1, 0, []); ok("fuori da qui i materiali non contano", not senza._tav().fisica)
	# guardia e reazione
	var visti := 0
	for sd in 80:
		b = campo(sd); var lontano: int = UNO.x + Unit.REACH[Unit.Role.ASSAULT] + 1; un(b, 0).guardia = true; un(b, 5).cell = Vector2i(lontano, 9); b.current_team = 1; un(b, 5).ap = 2; b._refresh_sight(); var ev := b.apply({type = "move", unit = 5, to = Vector2i(lontano - 1, 9)})
		for i in ev.size(): if ev[i].type == "shot" and not ev[i].hit: visti += int(ev.slice(i).any(func(e: Dictionary) -> bool: return e.type == "prosegue"))
	ok("vale anche per la guardia (%d)" % visti, visti > 5)


## Una granata del blu 0 in `centro`, col rosso 5 in `chi`.
func granata(centro: Vector2i, chi: Vector2i, cose := {}, prepara := Callable(), fai := Callable()) -> Array:
	var b := campo(3, cose, prepara); un(b, 0).cell = Vector2i(5, 9); un(b, 5).cell = chi; un(b, 5).hp = 6; if fai.is_valid(): fai.call(b)
	b._refresh_sight(); return [b, b._esplode(centro)]


func _spinte() -> void:
	var c := Vector2i(12, 9); var r := granata(c, Vector2i(13, 9)); var b: BattagliaFisica = r[0]; var x := un(b, 5)
	ok("una casella verso fuori", x.cell == Vector2i(14, 9) and x.hp == 6 - Carte.GRANATA_DANNO and di(r[1], "push")[0].esito == "libero")
	r = granata(c, Vector2i(13, 10)); ok("anche in diagonale", un(r[0], 5).cell == Vector2i(14, 11))
	r = granata(c, c); ok("al centro non ci si muove", un(r[0], 5).cell == c and di(r[1], "push").is_empty())
	r = granata(c, Vector2i(13, 9), {}, Callable(), func(q: BattagliaFisica) -> void: un(q, 5).guardia = true; un(q, 5).reazione = 1); ok("chi vola perde guardia e reazione", not un(r[0], 5).guardia and un(r[0], 5).reazione == 0)
	r = granata(c, Vector2i(13, 9), {}, func(t: TavolaCarte) -> void: t.add_wall(Vector2i(13, 9), Vector2i(14, 9))); ok("contro il muro 1 danno in piu", un(r[0], 5).cell == Vector2i(13, 9) and un(r[0], 5).hp == 5 - Carte.GRANATA_DANNO)
	r = granata(c, Vector2i(13, 9), {Vector2i(14, 9): "p_cassa_m"}); ok("contro una cassa anche, e la cassa ne prende uno", un(r[0], 5).hp == 5 - Carte.GRANATA_DANNO and r[0].board.rompibili[Vector2i(14, 9)].colpi == 1)
	r = granata(c, Vector2i(13, 9), {}, Callable(), func(q: BattagliaFisica) -> void: un(q, 6).cell = Vector2i(14, 9)); ok("addosso a un altro: 1 a testa e nessuno si sposta", un(r[0], 5).cell == Vector2i(13, 9) and un(r[0], 5).hp == 5 - Carte.GRANATA_DANNO and un(r[0], 6).hp == un(r[0], 6).max_hp - 1)
	r = granata(Vector2i(22, 9), Vector2i(23, 9)); ok("al bordo della mappa niente", un(r[0], 5).cell == Vector2i(23, 9) and un(r[0], 5).hp == 6 - Carte.GRANATA_DANNO)
	r = granata(c, Vector2i(13, 9), {}, Callable(), func(q: BattagliaFisica) -> void: q._tav().fuoco[Vector2i(14, 9)] = 4); ok("dentro il fuoco brucia", un(r[0], 5).hp == 6 - Carte.GRANATA_DANNO - Carte.MOLOTOV_DANNO)
	r = granata(c, Vector2i(13, 9), {}, Callable(), func(q: BattagliaFisica) -> void: un(q, 5).max_hp = 9; un(q, 5).hp = 9; q.trappole[Vector2i(14, 9)] = {team = 0, tipo = Carte.Id.CLAYMORE, celle = [Vector2i(14, 9)] as Array[Vector2i]}); ok("sulla mina salta", di(r[1], "trap").size() == 1 and un(r[0], 5).hp == 9 - Carte.GRANATA_DANNO - Carte.CLAYMORE_DANNO)
	r = granata(c, Vector2i(13, 9), {}, Callable(), func(q: BattagliaFisica) -> void: un(q, 0).guardia = true; un(q, 0).cell = Vector2i(14, 4)); ok("la guardia non spara a chi vola, e resta di guardia", di(r[1], "shot").is_empty() and un(r[0], 0).guardia)
	var piani := func(alto: int, basso: int, suolo: int) -> Callable: return func(t: TavolaCarte) -> void:
		t.suolo = suolo; for x2 in 24: for y in 18: t.quote[Vector2i(x2, y)] = alto if x2 < 14 else basso
		for y in 18: t.add_salto(Vector2i(13, y), Vector2i(14, y))
	r = granata(c, Vector2i(13, 9), {}, piani.call(2, 0, 0)); ok("giu dal tetto: %d danni e continua da sotto" % Urto.CADUTA, un(r[0], 5).cell == Vector2i(14, 9) and un(r[0], 5).hp == 6 - Carte.GRANATA_DANNO - Urto.CADUTA)
	r = granata(c, Vector2i(13, 9), {}, piani.call(2, 1, 2)); ok("in trincea ci finisce senza farsi male", un(r[0], 5).cell == Vector2i(14, 9) and un(r[0], 5).hp == 6 - Carte.GRANATA_DANNO)
	r = granata(c, Vector2i(13, 9), {}, piani.call(2, 0, 2)); ok("nel burrone no: si ferma sul ciglio", un(r[0], 5).cell == Vector2i(13, 9) and un(r[0], 5).hp == 6 - Carte.GRANATA_DANNO)
	r = granata(c, Vector2i(13, 9), {}, piani.call(1, 2, 2)); ok("dalla trincea sbatte contro la terra", un(r[0], 5).cell == Vector2i(13, 9) and un(r[0], 5).hp == 5 - Carte.GRANATA_DANNO)
	b = campo(3); un(b, 5).cell = Vector2i(13, 9); un(b, 6).cell = Vector2i(14, 9); ok("l'anteprima non tradisce chi non si vede", Urto.esito(b.board, c, Vector2i(13, 9), {Vector2i(13, 9): 5}).esito == "libero")


## Il computer mette in conto dove finisce chi viene spinto.
func _computer() -> void:
	var c := Vector2i(12, 9); var libero := campo(3); un(libero, 5).cell = Vector2i(13, 9); un(libero, 5).hp = 6; libero._refresh_sight(); ok("spinta nel vuoto: non cambia niente", CpuFisica.spinta(libero, 0, c, Carte.GRANATA_DANNO) == 0)
	var b := campo(3, {}, func(t: TavolaCarte) -> void: t.add_wall(Vector2i(13, 9), Vector2i(14, 9))); un(b, 5).cell = Vector2i(13, 9); un(b, 5).hp = 6; b._refresh_sight()
	ok("contro il muro vale di piu", CpuFisica.spinta(b, 0, c, Carte.GRANATA_DANNO) == 1); un(b, 5).hp = Carte.GRANATA_DANNO + 1; ok("se la spinta lo finisce ancora di piu", CpuFisica.spinta(b, 0, c, Carte.GRANATA_DANNO) == 3)
	ok("un compagno contro il muro e un guaio", CpuFisica.spinta(b, 1, c, Carte.GRANATA_DANNO) == -4)
	un(b, 5).hp = 6; b._visible[0].erase(5); ok("non sa di chi non vede", CpuFisica.spinta(b, 0, c, Carte.GRANATA_DANNO) == 0)


## Partite intere tra computer sulle mappe vere: finiscono, e rifatte con lo stesso seme danno le stesse cose.
func _partite() -> void:
	var P = load("res://partita/partita_carte.gd"); var tutti := {}
	for m: Mappa in [Mappa.new(), MappaFavela.new(), MappaTrincee.new()]:
		m.build_rules(); var esiti := []
		for giro in 2:
			seed(7); var us: Array[Unit] = []
			for id in 10: us.append(UnitaCarte.new(id, id / 5, Battle.SQUAD[id % 5], m.partenze[id / 5][id % 5]))
			Vista.schiera(us); var b := BattagliaFisica.new(TavolaCarte.da(m.board), us, 70, 0, m.casse_carte if not m.casse_carte.is_empty() else Carte.CASSE); var ai := [P.crea_cpu(0, m.pattuglia), P.crea_cpu(1, m.pattuglia)]; var n := 0; var bene := true
			while not b.is_over and n < 4000:
				n += 1; var ev := b.apply(ai[b.current_team].choose(b))
				for e in ev: tutti[e.type] = true
				bene = bene and not ev.is_empty() and b.living(0).all(func(u: Unit) -> bool: return b.board.is_walkable(u.cell)); var posti := {}
				for u in b.units: if u.is_alive(): bene = bene and not posti.has(u.cell); posti[u.cell] = true
				if not bene: break
			esiti.append([b.winner, n, b.units.map(func(u: Unit) -> Array: return [u.cell, u.hp])]); if giro == 0: ok("%s: la partita finisce (%d mosse), nessuno nei muri o in due sulla stessa casella" % [m.nome, n], b.is_over and bene)
		ok("%s: stesso seme, stessa partita" % m.nome, esiti[0] == esiti[1]); m.free()
	ok("i colpi veri si vedono in partita", tutti.has("prosegue"))


func _run() -> void:
	_strada(); _colpi(); _spinte(); _computer(); _partite()
	print("TUTTO OK" if bad == 0 else "ERRORI: %d" % bad); quit(bad)
