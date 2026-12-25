extends SceneTree
## La fisica vista in partita: scia del colpo mancato, spinte, anteprime. Le regole le guarda prova_fisica.gd. Argomento facoltativo: cartella per le immagini.
var g: Node; var out := ""; var bad := 0


func _init() -> void: _run.call_deferred()
func ok(n: String, v: bool) -> void:
	print("OK      " if v else "ERRORE  ", n)
	if not v: bad += 1
func un(i: int) -> UnitaCarte: return g.battle.units[i]
func di(ev: Array[Dictionary], t: String) -> Array: return ev.filter(func(e: Dictionary) -> bool: return e.type == t)


func snap(nome: String) -> void:
	if out == "": return
	for i in 3: await process_frame
	root.get_texture().get_image().save_png("%s/%s.png" % [out, nome])


## Partita nuova con solo questi soldati al loro posto: numero -> casella. Gli altri restano lontani, girati di spalle non conta: verso libero.
func metti(posti: Dictionary, sd := 1) -> void:
	g.start(false); await process_frame; g.cover.visible = false; g.busy = false; var b: BattagliaFisica = g.battle; b._rng.seed = sd; b.current_team = 0
	for u: UnitaCarte in b.units: u.verso = Vector2i.ZERO; u.mano.clear(); u.max_hp = 6; u.hp = 6; u.scudo = 0; u.ap = 2; u.has_shot = false
	for i in posti: un(i).cell = posti[i]
	b._refresh_sight()
	for p in g.pieces: var u := un(p.unit_id); p.cell = u.cell; p.position = Mappa.at(u.cell); p.hp = 6; p.visible = u.team == 0 or b._visible[0].has(u.id); p.rest(g.map.board)
	g._fog(); g._select(0); await process_frame


## Una fila libera di sette caselle, con spazio sotto quella di mezzo. Restituisce la prima.
func fila() -> Vector2i:
	var b: Board = g.map.board
	for y in range(b.size.y - 2):
		for x in range(b.size.x - 6):
			var p := Vector2i(x, y); var bene := true
			for i in 7: bene = bene and b.is_walkable(p + Vector2i(i, 0)) and (i == 0 or not b.has_wall(p + Vector2i(i - 1, 0), p + Vector2i(i, 0)))
			for s in [1, 2]: bene = bene and b.is_walkable(p + Vector2i(3, s)) and not b.has_wall(p + Vector2i(3, s - 1), p + Vector2i(3, s))
			if bene: return p
	return Vector2i(-1, -1)


## Il primo caso in cui il blu manca il rosso 5 e il colpo prende, o no, chi sta dietro. Cercato con le sole regole.
func _seme(colpito: bool, P: Callable) -> int:
	for sd in 400:
		var us: Array[Unit] = []
		for u: UnitaCarte in g.battle.units: var x := UnitaCarte.new(u.id, u.team, u.role, u.cell); x.set("armamento", u.get("armamento")); x.max_hp = 6; x.hp = 6; x.verso = Vector2i.ZERO; us.append(x)
		us[0].cell = P.call(0); us[5].cell = P.call(3); us[6].cell = P.call(5); us[1].cell = Vector2i(-9, -9)   # il compagno della scena prima era in fila anche lui
		var b := BattagliaFisica.new(TavolaCarte.da(g.map.board), us, sd, 0, []); b._rng.seed = sd
		for u: UnitaCarte in us: u.verso = Vector2i.ZERO; u.ap = 2
		b._refresh_sight(); var ev := b.apply({type = "shoot", unit = 0, target = 5})
		if not di(ev, "prosegue").is_empty() and ev.any(func(e: Dictionary) -> bool: return e.has("vagante")) == colpito: return sd
	return 0


func guarda(c: Vector2i) -> void: g.hover = c; g._refresh(); g.rig.look(Mappa.at(c)); for i in (40 if out != "" else 1): await process_frame


func in_scena(i: int) -> bool: return g.pieces[i].cell == un(i).cell and g.pieces[i].hp == maxi(un(i).hp, 0) and (not un(i).is_alive() or g.pieces[i].position.distance_to(Mappa.at(un(i).cell)) < 0.05)


func _run() -> void:
	var a := OS.get_cmdline_user_args(); if not a.is_empty(): out = a[0]; DirAccess.make_dir_recursive_absolute(out)
	Carriera.attiva = false; Sorteggio.attivo = false; load("res://partita/partita_tattica.gd").file = "user://prova_fisica.cfg"
	g = load("res://partita/partita.tscn").instantiate(); root.add_child(g); await process_frame
	ok("la partita usa la fisica", g.battle == null or g.battle is BattagliaFisica)
	# colpo mancato: blu 0 spara al rosso 5, dietro c'e il rosso 6
	g.start(false); var f := fila(); ok("c'e una fila libera nel Magazzino: %s" % f, f.x >= 0)
	var P := func(i: int, su := 0) -> Vector2i: return f + Vector2i(i, su)
	await metti({0: P.call(0), 5: P.call(3), 6: P.call(5), 1: P.call(6)}); await guarda(P.call(3))
	ok("anteprima: la linea oltre il bersaglio e chi rischia", not g.oltre.is_empty() and g.oltre.get("presi") == [[6, 50], [1, 25]] and "SE MANCA" in g.info.text and "DEI TUOI" in g.info.text); print("        ", g.info.text); await snap("1_anteprima")
	for colpito in [true, false]:
		await metti({0: P.call(0), 5: P.call(3), 6: P.call(5)}, _seme(colpito, P)); var ev: Array[Dictionary] = g._applica({type = "shoot", unit = 0, target = 5}); g.busy = true
		if out != "" and colpito: _foto_durante("2_vagante", func() -> bool: return g.get_children().any(func(n: Node) -> bool: return n is TraiettoriaVista and n.get_child_count() > 0))
		await g._play(ev); ok("in scena, colpo che %s" % ("prende chi sta dietro" if colpito else "tira dritto"), di(ev, "prosegue").size() == 1 and ev.any(func(e: Dictionary) -> bool: return e.has("vagante")) == colpito and in_scena(6) and in_scena(5) and in_scena(0))
	# scoppio
	await metti({0: P.call(0), 5: P.call(3, 1), 6: P.call(4), 1: P.call(2)}); un(0).mano.append(Carte.Id.GRANATA); g.in_uso = 0; await guarda(P.call(3))
	ok("anteprima: le frecce di chi viene spinto", g.spinte.size() == 3); print("        ", g.spinte.map(func(s: Dictionary) -> Array: return [s.id, s.esito.esito, s.esito.to])); await snap("3_frecce")
	var ev: Array[Dictionary] = g._applica({type = "card", unit = 0, card = 0, to = P.call(3)}); g.in_uso = -1; g.busy = true
	if out != "": _foto_durante("4_spinta", func() -> bool: return g.pieces[6].position.y > 0.3 or g.pieces[5].position.y > 0.3 or g.pieces[1].position.y > 0.3)
	await g._play(ev); ok("in scena: " + str(ev.map(func(e: Dictionary) -> String: return e.type)), di(ev, "push").size() == 3 and in_scena(1) and in_scena(5) and in_scena(6)); await snap("5_dopo")
	# chi non si vede non viene svelato
	await metti({0: P.call(0), 5: P.call(3), 6: P.call(5)}); (g.battle as BattagliaFisica)._visible[0].erase(6); g.pieces[6].visible = false; await guarda(P.call(3))
	ok("l'anteprima non svela chi e nascosto", g.oltre.get("presi") == [])
	# dietro al divano: la scritta non dice che ripara
	await metti({0: P.call(0), 5: P.call(3)}); var t: TavolaCarte = g.battle.board; t.add_crate(P.call(2), "p_divano_m"); t.rompibili[P.call(2)] = {celle = [P.call(2)], nome = "p_divano_m", colpi = 0}; g.battle._visible[0][5] = true; await guarda(P.call(3))
	ok("divano: non ripara, e lo dice", ("NON È RIPARATO" in g.info.text or "Lui non lo vede" in g.info.text) and not "IL RIPARO" in g.info.text and "non ripara" in g._riparo(t.rompibili[P.call(2)])); print("        ", g.info.text)
	t._crates.erase(P.call(2)); t.rompibili.erase(P.call(2)); t.cose.erase(P.call(2))
	print("TUTTO OK" if bad == 0 else "ERRORI: %d" % bad); quit(bad)


func _foto_durante(nome: String, quando: Callable) -> void:
	for i in 900:
		await process_frame
		if quando.call(): root.get_texture().get_image().save_png("%s/%s.png" % [out, nome]); return
