extends SceneTree
## godot --headless --path . -s res://tests/prova_varchi_scena.gd
## La C4 del Guastatore e l'ascia in partita: tasti, scritte, muri tagliati e rimessi, l'ascia scelta prima. Le regole le provano prova_varchi.gd e prova_legno.gd.
var bad := 0
var g: Node
func ok(n: String, v: bool) -> void: bad += int(not v); print("OK      " if v else "ERRORE  ", n)
func fermo() -> void: while g.busy: await process_frame
func un(i: int) -> UnitaCarte: return g.battle.units[i] as UnitaCarte
func metti(i: int, c: Vector2i) -> void: un(i).cell = c; g.pieces[i].cell = c; g.pieces[i].position = Mappa.at(c)
func turno() -> void: un(0).ap = 2; g.battle._refresh_sight(); g._show_side(true); g._select(0); g._refresh()
func tasto(k: Key) -> void: var e := InputEventKey.new(); e.keycode = k; e.pressed = true; g._unhandled_input(e); await process_frame; await fermo()
func _init() -> void: _run()


## Quante maglie della mappa hanno triangoli che attraversano quello spazio. I MultiMesh senza schermo non dicono dove sono i pezzi: per questo si conta nell'Ospedale, dove i muri sono maglie.
func pieno(m: Mappa, v: AABB) -> int:
	var n := 0; v = v.grow(-0.05)
	for x: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
		if x.mesh == null or x.mesh.resource_path.begins_with("res://mappe/modelli/") or not (x.global_transform * x.mesh.get_aabb()).intersects(v): continue
		var f := x.mesh.get_faces()
		for i in range(0, f.size(), 3):
			var c: Vector3 = x.global_transform * ((f[i] + f[i + 1] + f[i + 2]) / 3.0); if v.has_point(c): n += 1
	return n


## Un muro sfondabile lontano dai bordi, con pavimento libero da tutte e due le parti.
func muro(b: BattagliaVarchi) -> Array[Vector2i]:
	for k in b.board._walls:
		var l := TavolaCarte.lati(k)
		if l[0].x > 3 and l[0].y > 3 and l[0].x < 20 and l[0].y < 14 and Cariche.sfondabile(b.board, l[0], l[1]) and b.board.is_walkable(l[0]) and b.board.is_walkable(l[1]) and l.all(func(c: Vector2i) -> bool: return c not in b.casse): return l
	return []


func _run() -> void:
	Impostazioni.percorso = "user://prova_varchi_imp.cfg"; Mappa.file = "user://prova_varchi_mappa.cfg"; Libreria.file = "user://prova_varchi_lib.cfg"; Engine.time_scale = 3.0; await process_frame
	DirAccess.remove_absolute(Libreria.file); var R := Unit.Role
	Libreria.scegli([R.BREACHER, R.ASSAULT, R.MEDIC, R.ENGINEER, R.HEAVY]); Libreria.sorteggio = false
	g = load("res://partita/partita.tscn").instantiate(); g.map = Mappa.new(); root.add_child(g); await process_frame; seed(5); g.start(false); await fermo()
	var b: BattagliaVarchi = g.battle; var u := un(0)
	ok("ognuno col ferro del suo mestiere", b.ha_piede(u) and [0, 1, 2, 3, 4].map(func(i: int) -> bool: return b.ha_ascia(un(i))) == [false, true, false, false, true])
	ok("e l'avversario uguale", [5, 6, 7, 8, 9].all(func(i: int) -> bool: return b.lame.get(i, {}) == Arsenale.di_serie(un(i).role)))
	ok("il Guastatore ha il suo modello e il suo ritratto", u.role == R.BREACHER and Stile.ritratto(R.BREACHER, 0) != null and Stile.ritratto(R.BREACHER, 1) != null)
	for i in range(1, 10): metti(i, Vector2i(0 if i < 5 else 23, 1 + i))
	var l := muro(b)
	metti(0, l[0]); turno(); g.hover = l[1]; g._refresh()
	ok("accanto al muro il tasto c'e: " + g._nome_c4(), g.c4_btn.visible and not g.salta_btn.visible)
	await tasto(KEY_M); ok("M la attacca: 1 azione", b.c4_poste.size() == 1 and u.ap == 1 and b.cariche_di(u) == Cariche.QUANTE - 1); g._refresh(); ok("adesso si puo far saltare", g.salta_btn.visible)
	g._spiega_salta(); ok("e avvisa che ci sta attaccato lui: " + g.info.text, "ATTENTO" in g.info.text)
	metti(0, Vector2i(1, 1)); g._refresh()
	# un muro gia scheggiato dalle granate: dopo il varco non resta niente in aria
	var parete: AABB = g.effetti.danni._muri.filter(func(m: AABB) -> bool: return VarchiVista.volume(l[0], l[1]).has_point(m.get_center()))[0]; var dal := Vector3(l[0].x - l[1].x, 0, l[0].y - l[1].y)
	var colpito := {pos = parete.get_center() + dal * 0.06, normale = dal, limiti = parete, cosa = "muro", nodo = null}; g.effetti.danni.muratura.colpo(colpito, true); for i in 20: await process_frame
	var pezzo: Vector3i = g.effetti.danni.muratura.chiave(parete.get_center()); ok("il muro si era scheggiato", g.effetti.danni.muratura.attivi.has(pezzo))
	await tasto(KEY_Y); ok("Y la fa saltare da lontano", b.c4_poste.is_empty() and u.ap == 0 and not b.board.has_wall(l[0], l[1]))
	ok("e il varco si vede", g.varchi.aperti.size() == 1)
	var va := VarchiVista.volume(l[0], l[1]); var lungo: Vector3 = VarchiVista._posto(l[0], l[1]).basis.x; var mur = g.effetti.danni.muratura; var fatti: Array = mur.fianchi(va, lungo)
	for i in 60: await process_frame
	ok("i muri accanto finiscono strappati %s" % [fatti], not fatti.is_empty() and fatti.all(func(k: float) -> bool: var q: Vector3i = mur.chiave(parete.get_center() + lungo * k); return mur.tolti.has(q) or mur.attivi[q].mesh != null))
	ok("e li non resta il moncone dritto", g.varchi._pezzi.all(func(n: MeshInstance3D) -> bool: return n.mesh.get_surface_count() == 0 or fatti.all(func(k: float) -> bool: return not (n.global_transform * n.mesh.get_aabb()).has_point(parete.get_center() + lungo * k * 0.49))))
	ok("e il pezzo scheggiato non resta in aria", not g.effetti.danni.muratura.attivi[pezzo].visible and parete not in g.effetti.danni._muri)
	for i in 10: ok("vita al passo", g.pieces[i].hp == un(i).hp) if g.pieces[i].hp != un(i).hp else null
	# l'ascia sul legno, in mano al primo
	(b as BattagliaVetri).lame[0] = Arsenale.di_serie(R.HEAVY)
	var c := BattagliaTattica.NESSUNA; var qua := c
	for x: Vector2i in b.board.rompibili:
		for d in TavolaCarte.DIRS: if c == BattagliaTattica.NESSUNA and b.board.in_bounds(x + d) and b.board.is_walkable(x + d) and g._foe(x + d) == null: metti(0, x + d); u.ap = 2; if x in b.spaccabili(u): c = x; qua = x + d
	ok("nel Magazzino c'e del legno da spaccare", c != BattagliaTattica.NESSUNA)
	metti(0, qua); turno(); g.hover = c; g._refresh(); ok("tasto e scritta: " + g.info.text, g.spacca_btn.visible and "SPACCA" in g.info.text and g._azione(c).get("type") == "spacca")
	await tasto(KEY_K); ok("K lo spacca e si passa", b.board.is_walkable(c) and u.ap == 1 and b.lame[0].dura == Arsenale.IN_PARTITA[Arsenale.Arma.ASCIA].dura)
	# partita nuova: tutto in piedi
	g.start(false); await fermo(); b = g.battle
	ok("a partita nuova il muro e intero", b.board.has_wall(l[0], l[1]) and g.varchi.aperti.is_empty() and b.varchi.is_empty()); ok("e il mobile e tornato", not b.board.is_walkable(c)); ok("e anche la parete per i colpi", parete in g.effetti.danni._muri and g.effetti.danni.muratura.attivi.is_empty())
	g.queue_free(); await process_frame
	# il taglio vero
	var m := MappaOspedale.new(); m.build_rules(); root.add_child(m); m.build_view(); var vv := VarchiVista.new(); root.add_child(vv); vv.prepara(m); var t := TavolaCarte.da(m.board); var visti := 0; var giu := 0
	for k in t._walls:
		var q := TavolaCarte.lati(k); if visti >= 12 or not Cariche.sfondabile(t, q[0], q[1]): continue
		var s := VarchiVista.volume(q[0], q[1]); var n := pieno(m, s); if n == 0: continue
		visti += 1; vv.apri(k, q[0], q[1]); giu += int(pieno(m, s) == 0); vv.pulisci(); if pieno(m, s) != n: ok("il muro torna com'era", false)
	ok("nell'Ospedale i muri si tagliano e tornano interi: %d su %d" % [giu, visti], visti == 12 and giu == visti); vv.queue_free(); m.queue_free()
	# negli zombie
	Libreria.sorteggio = false
	for scena in ["partita_zombie", "partita_difendi", "partita_incursione"]:
		if scena == "partita_incursione": Libreria.scegli([R.BREACHER, R.ASSAULT, R.MEDIC, R.ENGINEER])
		g = load("res://partita/%s.tscn" % scena).instantiate(); root.add_child(g); await process_frame; g.start(true); for i in 3: await process_frame
		var z: BattagliaVarchi = g.battle; ok("%s: il Guastatore ha le cariche e il piede di porco" % scena, un(0).role == R.BREACHER and z.cariche_di(un(0)) == Cariche.QUANTE and z.ha_piede(un(0)))
		g.queue_free(); await process_frame
	print("TUTTO OK" if bad == 0 else "%d ERRORI" % bad); quit(bad)
