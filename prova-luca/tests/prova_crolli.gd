extends SceneTree
## I crolli: cosa cade, dove, su chi. La scena la guarda prova_fisica_scena.gd.
var bad := 0
const IO := Vector2i(10, 9)
const LUI := Vector2i(13, 9)


func _init() -> void: _run.call_deferred()
func ok(n: String, v: bool) -> void:
	print("OK      " if v else "ERRORE  ", n)
	if not v: bad += 1
func un(b: BattagliaTattica, i: int) -> UnitaCarte: return b.units[i]
func di(ev: Array[Dictionary], t: String) -> Array: return ev.filter(func(e: Dictionary) -> bool: return e.type == t)


## cose: elenco di [modello, caselle]. Blu 0 in (10, 9), rosso 5 in (13, 9).
func campo(cose := [], prepara := Callable(), sd := 1) -> BattagliaFisica:
	var t := TavolaCarte.new(Vector2i(24, 18))
	for c in cose:
		var o := {celle = c[1], nome = c[0], colpi = 0}
		for q in c[1]: t.add_crate(q, c[0]); if Ripari.PEZZO.has(c[0]): t.rompibili[q] = o
	if prepara.is_valid(): prepara.call(t)
	var us: Array[Unit] = []
	for id in 10: us.append(UnitaCarte.new(id, id / 5, Unit.Role.ASSAULT, Vector2i(id % 5 * 2, 0 if id < 5 else 17)))
	var b := BattagliaFisica.new(t, us, sd, 0, [])
	un(b, 0).cell = IO; un(b, 5).cell = LUI
	for u: UnitaCarte in b.units: u.verso = Vector2i.ZERO; u.mano.clear()
	b._refresh_sight(); return b


## L'oggetto in quella casella riceve il colpo di grazia da `da`.
func giu(b: BattagliaFisica, c: Vector2i, da := IO) -> Array[Dictionary]:
	var ev: Array[Dictionary] = [b._cede(b.board.rompibili[c], da, true)]; b._crollano(ev); return ev


func _dove() -> void:
	var c := Vector2i(12, 9); var b := campo([["p_libreria_m", [c]]]); var ev := giu(b, c)
	ok("cade lontano da chi ha sparato, addosso a chi c'e dietro", ev[0].cade == [LUI] and ev[0].verso == Vector2i.RIGHT and un(b, 5).hp == un(b, 5).max_hp - Crolli.DANNO)
	ok("la base si libera, dove cade resta un mucchio che ripara", b.board.is_walkable(c) and b.board.is_crate(LUI) and b.board.rompibili[LUI].has("mucchio") and b.board.is_covered(Vector2i(14, 9), IO))
	ok("chi c'era sotto si sposta accanto", un(b, 5).cell != LUI and (un(b, 5).cell - LUI).length_squared() == 1 and di(ev, "push")[0].esito == "crollo")
	giu(b, LUI, Vector2i(5, 9)); ok("un mucchio non cade di nuovo", not b.board.is_crate(LUI) and not b.board.is_crate(Vector2i(14, 9)))
	b = campo([["p_libreria_m", [c]]]); ev = giu(b, c, Vector2i(12, 14)); ok("sparato da sotto cade in su", ev[0].cade == [Vector2i(12, 8)])
	b = campo([["p_scaffale_m", [c, Vector2i(12, 10)]]]); ev = giu(b, c); ok("una cosa lunga cade di fianco", ev[0].cade == [LUI, Vector2i(13, 10)])
	ev = giu(campo([["p_scaffale_m", [Vector2i(11, 9), c]]]), c); ok("anche se le sparano di testa", ev[0].cade.size() == 2 and ev[0].verso.x == 0)
	ev = giu(campo([["p_scaffale_m", [Vector2i(11, 9), c]], ["p_jersey_m", [Vector2i(11, 10)]]]), c); ok("e sceglie il lato libero", ev[0].verso == Vector2i.UP)
	b = campo([["p_lampione_m", [Vector2i(11, 9)]]]); ev = giu(b, Vector2i(11, 9)); ok("il lampione ne prende due", ev[0].cade == [c, LUI] and un(b, 5).hp == un(b, 5).max_hp - Crolli.DANNO)
	b = campo([["p_libreria_m", [c]]], func(t: TavolaCarte) -> void: t.add_wall(c, LUI)); ev = giu(b, c); ok("contro il muro si sbriciola sul posto", not ev[0].has("cade") and b.board.is_walkable(c) and un(b, 5).hp == un(b, 5).max_hp)
	b = campo([["p_libreria_m", [c]], ["p_jersey_m", [LUI]]], func(_t: TavolaCarte) -> void: pass); ok("contro il cemento anche", not giu(b, c)[0].has("cade"))
	b = campo([["p_cassa_m", [c]]]); ok("una cassa non cade su nessuno", not giu(b, c)[0].has("cade") and un(b, 5).hp == un(b, 5).max_hp)
	b = campo([["p_libreria_m", [c]]], func(t: TavolaCarte) -> void: for x in 24: for y in 18: t.quote[Vector2i(x, y)] = 2 if x < 13 else 0); ok("non cade giu da un piano", not giu(b, c)[0].has("cade"))
	b = campo([["p_libreria_m", [c]]], func(t: TavolaCarte) -> void: for y in 18: if y != 9: t.add_crate(Vector2i(13, y))); ev = giu(b, c)
	ok("se chiude l'unica strada ci si cammina sopra", ev[0].a_piedi and b.board.is_walkable(LUI) and un(b, 5).cell == LUI and un(b, 5).hp == un(b, 5).max_hp - Crolli.DANNO)


func _chi() -> void:
	var c := Vector2i(12, 9); var b := campo([["p_libreria_m", [c]]]); un(b, 5).scudo = 3; un(b, 5).guardia = true; var ev := giu(b, c)
	ok("lo scudo assorbe, la guardia salta", un(b, 5).hp == un(b, 5).max_hp and un(b, 5).scudo == 1 and not un(b, 5).guardia and di(ev, "hurt")[0].urto == "crollo")
	b = campo([["p_libreria_m", [c]]]); un(b, 5).giubbotto = 5; giu(b, c); ok("il giubbotto no", un(b, 5).hp == un(b, 5).max_hp - Crolli.DANNO)
	b = campo([["p_libreria_m", [c]]]); un(b, 5).cell = Vector2i(20, 9); un(b, 1).cell = LUI; giu(b, c); ok("vale anche per i compagni", un(b, 1).hp == un(b, 1).max_hp - Crolli.DANNO)
	b = campo([["p_libreria_m", [c]]]); un(b, 5).hp = 1; un(b, 6).role = Unit.Role.MEDIC; un(b, 6).cell = Vector2i(15, 9); ev = giu(b, c)
	ok("chi ci resta non finisce sotto: il medico lo raggiunge", di(ev, "eliminated").size() == 1 and un(b, 5).a_terra > 0 and b.board.is_walkable(un(b, 5).cell))
	b = campo([["p_libreria_m", [c]]]); un(b, 5).hp = 0; b._cade(un(b, 5)); un(b, 5).cell = LUI; un(b, 6).role = Unit.Role.MEDIC; giu(b, c); ok("nemmeno chi era gia a terra", b.board.is_walkable(un(b, 5).cell))
	b = campo([["p_libreria_m", [c]]]); un(b, 5).cell = Vector2i(20, 9); b.arma_cella = LUI; ev = giu(b, c); ok("l'arma speciale non resta sepolta", ev[0].a_piedi and b.board.is_walkable(LUI))
	b = campo([["p_libreria_m", [c]]]); un(b, 5).cell = Vector2i(20, 9); b.camere[1] = {cella = LUI, verso = Vector2i.LEFT}; b.trappole[LUI] = {team = 1, tipo = Carte.Id.CLAYMORE, celle = [LUI] as Array[Vector2i]}; giu(b, c); ok("telecamere e mine li sotto sono perse", b.camere[1].is_empty() and b.trappole.is_empty())


func _domino() -> void:
	var a := Vector2i(11, 9); var c := Vector2i(12, 9); var b := campo([["p_libreria_m", [a]], ["p_armadio_m", [c]]]); var ev := giu(b, a); var g := di(ev, "cover")
	ok("il domino arriva al soldato", g.size() == 2 and g[1].get("domino", false) and g[1].cade == [LUI] and un(b, 5).hp == un(b, 5).max_hp - Crolli.DANNO and b.board.is_walkable(a) and b.board.is_walkable(c))
	b = campo([["p_libreria_m", [a]], ["p_scaffale_m", [c, LUI]]]); un(b, 5).cell = Vector2i(14, 9); ev = giu(b, a); ok("preso di testa lo scaffale lungo resta su", di(ev, "cover").size() == 1 and b.board.is_crate(c))
	var fila := []; for x in range(11, 20): fila.append(["p_server_m", [Vector2i(x, 9)]])
	b = campo(fila); un(b, 5).cell = Vector2i(20, 9); ev = giu(b, a); ok("nove armadi di fila: tutti, una volta sola", di(ev, "cover").size() == 9 and un(b, 5).hp == un(b, 5).max_hp - Crolli.DANNO)


func _corsie() -> void:
	var corsia := func(t: TavolaCarte) -> void: t.add_corsia([[Vector2i(12, 9), LUI], [Vector2i(12, 10), Vector2i(13, 10)]], "p_corsiaA_m")
	var b := campo([], corsia); var o := b.board.corsia(LUI, Vector2i(12, 9)); ok("la corsia toglie la vista", not b.board.has_line_of_sight(IO, LUI) and o.nome == "p_corsiaA_m")
	un(b, 0).cell = Vector2i(12, 6); b._refresh_sight(); ok("e ripara: conta i colpi", b.board.ripari(LUI, Vector2i(8, 9)) == [o] and b.board.is_covered(LUI, Vector2i(8, 9)))
	var ev: Array[Dictionary] = []; un(b, 0).cell = IO; for k in 3: b._rovina(LUI, IO, ev, ev.size())
	b._crollano(ev); var g := di(ev, "cover"); ok("al terzo colpo cade dall'altra parte", g.size() == 3 and g[2].cade == [LUI, Vector2i(13, 10)] and un(b, 5).hp == un(b, 5).max_hp - Crolli.DANNO)
	ok("e si apre la vista", b.board.corsie.is_empty() and b.board.has_line_of_sight(IO, Vector2i(14, 9)) and not b.board.has_wall(Vector2i(12, 9), LUI))
	b = campo([["p_libreria_m", [Vector2i(12, 9)]]]); b.board.rompibili[Vector2i(12, 9)].colpi = 2; ev = b.apply({type = "suppress", unit = 0, target = 5}); ok("la butta giu anche il fuoco di soppressione", di(ev, "cover")[0].get("cade", []) == [LUI] and di(ev, "hurt").size() == 1)
	b = campo([], corsia); ev = b._esplode(Vector2i(11, 9)); ok("uno scoppio la butta giu subito", di(ev, "cover").size() == 1 and un(b, 5).hp == un(b, 5).max_hp - Crolli.DANNO)
	b = campo([], corsia); ev = b._esplode(Vector2i(14, 9)); ok("dall'altro lato cade verso di me", di(ev, "cover")[0].cade == [Vector2i(12, 9), Vector2i(12, 10)])
	var senza := BattagliaTelecamera.new(TavolaCarte.da(campo([], corsia).board), b.units, 1, 0, []); ok("fuori da qui la corsia e un muro e basta", senza.board.ripari(LUI, IO).is_empty() and not senza._tav().fisica)
	var m := MappaSupermercato.new(); m.build_rules(); ok("al Supermercato ci sono 18 pezzi di corsia", m.board.corsie.size() == 36 and TavolaCarte.da(m.board).corsie.size() == 36); m.free()


func _computer() -> void:
	var c := Vector2i(12, 9); var b := campo([["p_libreria_m", [c]]]); b.board.rompibili[c].colpi = 2; var cpu := CpuCarte.new(0, [] as Array[Vector2i])
	var a := CpuFisica.fai_cadere(b, 0, cpu._tiro); ok("il computer spara quando il riparo gli cade addosso", a == {type = "shoot", unit = 0, target = 5})
	b.board.rompibili[c].colpi = 0; ok("se regge ancora no", CpuFisica.fai_cadere(b, 0, cpu._tiro).is_empty())
	b.board.rompibili[c].colpi = 2; ok("e non resta dietro a una cosa che sta per cadergli addosso", CpuFisica.in_bilico(b, LUI, [un(b, 0)] as Array[Unit]) and not CpuFisica.in_bilico(b, Vector2i(12, 8), [un(b, 0)] as Array[Unit]))
	ok("mette in conto cosa fa cadere una granata", CpuFisica.spinta(b, 0, Vector2i(11, 9), Carte.GRANATA_DANNO) >= Crolli.DANNO); var prima := b.board._crates.duplicate(); CpuFisica.spinta(b, 0, Vector2i(11, 9), 2); ok("senza toccare niente", b.board._crates == prima)


## Partite intere sulle mappe vere: finiscono, nessuno resta dentro un mucchio, la mappa non si spezza mai, e con lo stesso seme va uguale.
func _partite() -> void:
	var P = load("res://partita/partita_carte.gd"); var cadute := 0; var feriti := 0
	for m: Mappa in [MappaSupermercato.new(), Mappa.new(), MappaUffici.new(), MappaOspedale.new()]:
		m.build_rules(); var esiti := []; var bene := true; var finite := true; var n := 0
		for giro in 3:
			var s: int = [5, 5, 6][giro]; seed(s); var us: Array[Unit] = []
			for id in 10: us.append(UnitaCarte.new(id, id / 5, Battle.SQUAD[id % 5], m.partenze[id / 5][id % 5]))
			Vista.schiera(us); var b := BattagliaFisica.new(TavolaCarte.da(m.board), us, 90 + s, 0, m.casse_carte if not m.casse_carte.is_empty() else Carte.CASSE); var ai := [P.crea_cpu(0, m.pattuglia), P.crea_cpu(1, m.pattuglia)]; n = 0
			while not b.is_over and n < 4000:
				n += 1; var ev := b.apply(ai[b.current_team].choose(b)); bene = bene and not ev.is_empty() and b._pendono.is_empty()
				for u: UnitaCarte in b.units: if u.is_alive() or u.a_terra > 0: bene = bene and b.board.is_walkable(u.cell)
				for e in ev: if e.has("cade"): cadute += 1
				for e in ev: feriti += int(e.get("urto", "") == "crollo")
				if not bene: break
			finite = finite and b.is_over; esiti.append([b.winner, n, b.units.map(func(u: Unit) -> Array: return [u.cell, u.hp])])
		ok("%s: finisce, e nessuno resta sotto" % m.nome, finite and bene); ok("%s: stesso seme, stessa partita" % m.nome, esiti[0] == esiti[1]); m.free()
	ok("in partita qualcosa cade (%d volte, %d presi)" % [cadute, feriti], cadute > 0)


func _run() -> void:
	_dove(); _chi(); _domino(); _corsie(); _computer(); _partite()
	print("TUTTO OK" if bad == 0 else "ERRORI: %d" % bad); quit(bad)
