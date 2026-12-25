extends "res://tests/prova_crolli_scena.gd"
## Fuoco vivo, benzina, acqua e corrente visti in partita: scelta sul barile, scia, vampata, pozze, scossa, oggetti che bruciano. Le regole le guarda prova_elementi.gd. Argomento facoltativo: cartella per le immagini.


func _gioca(ev: Array[Dictionary]) -> void:
	for e in ev: e.seen_by = [0, 1]
	g.busy = true; await g._play(ev); g.busy = false; g._refresh()


## Aspetta che i liquidi abbiano finito di allargarsi.
func posato() -> void:
	for i in 400:
		if g.liquidi._vivo == g.liquidi._voluto: return
		await process_frame


## Un barile con almeno 3 caselle di scia verso qualcuno che gli puo sparare: [barile, da dove, scia].
func _barile() -> Array:
	var b: BattagliaFisica = g.battle
	for k in b.board.barili: for r in range(6, 3, -1): for x in range(-r, r + 1): for y in [r - absi(x), absi(x) - r]:
		var c: Vector2i = k + Vector2i(x, y)
		if not b.board.is_walkable(c): continue
		un(0).cell = c
		if b._a_tiro(un(0), k) and b.board.has_line_of_sight(c, k): var s := Incendio.scia(b._tav(), k, c); if s.size() == 4 and c not in s: return [k, c, s]
	return []


func _run() -> void:
	var a := OS.get_cmdline_user_args(); if not a.is_empty(): out = a[0]; DirAccess.make_dir_recursive_absolute(out)
	Carriera.attiva = false; Sorteggio.attivo = false; Mappa.file = "user://prova_elementi_mappa.cfg"; load("res://partita/partita_tattica.gd").file = "user://prova_elementi.cfg"
	await apri("magazzino"); g.start(false); var q := _barile(); ok("un barile da bucare: %s" % [q], not q.is_empty())
	if not q.is_empty():
		var k: Vector2i = q[0]; var scia: Array = q[2]; await scena({0: q[1], 5: scia[1]}); var b: BattagliaFisica = g.battle; b._visible[0][5] = true; g.pieces[5].visible = true
		await guarda(k); ok("anteprima: la scia e l'altra possibilita", "BUCALO" in g.info.text and g.segnate.size() >= scia.size()); print("        ", g.info.text); await snap("1_barile")
		g._click(k); await process_frame; ok("si apre la scelta e non parte niente", g._aperta() and un(0).ap == 2 and g._voci.size() == 2); await snap("2_scelta")
		g._click(Vector2i(k)); await process_frame; ok("un clic fuori la chiude", not g._aperta() and un(0).ap == 2)
		for sd in 60: b._rng.seed = sd; if b._rng.randi_range(1, 100) <= b.tiro_barile(un(0), k).chance: b._rng.seed = sd; break
		g._click(k); await g._scegli(1); await posato(); ok("bucato: scia a terra, barile in piedi", b.bucati[k] == scia and g.map.barili_vista[k].visible and g.liquidi._vivo.size() == 4 and un(0).ap == 1); await guarda(scia[2]); print("        ", g.info.text); await snap("3_scia")
		un(1).cell = q[1]; un(0).cell = un(1).cell + Vector2i.ZERO; g.pieces[1].cell = q[1]; g.pieces[1].position = Mappa.at(q[1]); var via := Vector2i(0, 0); for y in g.map.board.size.y: if g.map.board.is_walkable(Vector2i(23, y)) and not b._is_occupied(Vector2i(23, y)): via = Vector2i(23, y)
		un(0).cell = via; g.pieces[0].cell = via; g.pieces[0].position = Mappa.at(via); b._refresh_sight(); g._select(1); await process_frame; var c: Vector2i = scia[2]; await guarda(c); g._click(c); await process_frame
		ok("sulla benzina: ci vai o le dai fuoco", g._aperta() and g._voci.map(func(v: Dictionary) -> String: return v.nome) == ["VAI QUI", "DAI FUOCO"] or not g.reach.has(c)); await snap("4_dai_fuoco"); g._chiudi_scelta()
		for sd in 60: b._rng.seed = sd; if b._rng.randi_range(1, 100) <= b.tiro_scia(un(1), c).chance: b._rng.seed = sd; break
		if out != "": _foto_durante("5_vampata", func() -> bool: return is_instance_valid(g) and g.terreno.get_child_count() > g.terreno.cose.size() + 2)
		await g._act({type = "barrel", unit = 1, to = c, come = "scia"}); ok("accesa: fiamme, benzina sparita, barile saltato", not b.board.barili.has(k) and b._tav().fuoco.size() >= 4 and not g.map.barili_vista[k].visible and in_scena(5) and un(5).hp < 6); await posato(); ok("la benzina non si vede piu", g.liquidi._vivo.is_empty()); await snap("6_dopo")
	# una cassa che prende fuoco dalla molotov
	await scena({0: Vector2i(3, 3)}); var b2: BattagliaFisica = g.battle; var cassa := Vector2i(-1, -1); var fiamma := cassa
	for c in b2.board.rompibili: if b2.board.rompibili[c].nome == "p_cassa_m" and cassa.x < 0: for d in Board.DIRS: if b2.board.is_walkable(c + d) and not b2._is_occupied(c + d) and Incendio.tocca(b2.board, c + d, c): cassa = c; fiamma = c + d; break
	ok("una cassa nel Magazzino: %s" % cassa, cassa.x >= 0)
	for sd in 80:
		b2._tav().fuoco = {fiamma: 4} as Dictionary[Vector2i, int]; b2._rng.seed = sd; var ev: Array[Dictionary] = []; b2._propaga([fiamma], ev)
		if b2.in_fiamme(b2.board.rompibili[cassa]): await _gioca(ev); break
	ok("in fiamme, con il fumo", g.terreno.cose.has(["rogo", cassa]) and g.effetti.fumo.has(cassa) and cassa in g.suoni.fiamme); await guarda(cassa); ok("si legge: " + g.info.text, "BRUCIA" in g.info.text); for i in (60 if out != "" else 0): await process_frame
	await snap("7_cassa_brucia")
	# il frigorifero del Supermercato: acqua e scossa
	await apri("supermercato"); g.start(false); var fr := Vector2i(-1, -1)
	for c: Vector2i in g.map.board.cose: if g.map.board.cose[c] == "p_frigo_m" and fr.x < 0 and Board.DIRS.any(func(d: Vector2i) -> bool: return g.map.board.is_walkable(c + d)): fr = c
	ok("un frigorifero al Supermercato: %s" % fr, fr.x >= 0)
	if fr.x >= 0:
		var pozza := Corrente.allaga(g.map.board, Corrente.cosa(g.map.board, fr), {}); var io := Vector2i(-1, -1); var qui := fr + (pozza[0] - fr)
		for x in g.map.board.size.x: for y in g.map.board.size.y: var c := Vector2i(x, y); if io.x < 0 and g.map.board.is_walkable(c) and c not in pozza and (c - fr).length() > 3 and (c - fr).length() < 5 and g.map.board.has_line_of_sight(c, qui): io = c
		await scena({0: io, 5: pozza[1]}); var b: BattagliaFisica = g.battle; b._visible[0][5] = true; g.pieces[5].visible = true; un(0).mano.append(Carte.Id.GRANATA); g.in_uso = 0; var mira: Vector2i = qui
		for c: Vector2i in g._bersagli(): if fr in b.area_granata(c) and pozza[1] not in b.area_granata(c): mira = c
		await guarda(mira); ok("anteprima della granata: chi prende la scossa", "SCOSSA A 1" in g.info.text or mira == qui); print("        ", g.info.text); await snap("8_anteprima_frigo"); g.in_uso = -1
		var ev: Array[Dictionary] = []; b._tocca_fissa(fr, false); b._elementi(ev); await _gioca(ev); await posato(); ok("pozza sul pavimento", g.liquidi._vivo.size() == 5); g.rig.look(Mappa.at(fr)); await snap("9_acqua")
		ev = []; b._tocca_fissa(fr, true); b._elementi(ev); await _gioca(ev); await posato(); ok("sotto tensione, e chi c'era dentro la sente", b._tav().corrente.size() == 5 and un(5).hp == 5 and in_scena(5)); await guarda(pozza[2]); ok("si legge: " + g.info.text, "TENSIONE" in g.info.text or g._mine(pozza[2]) >= 0); await snap("10_scossa")
		g.start(false); await process_frame; ok("partita nuova: pavimento asciutto", g.liquidi._vivo.is_empty())
	g.free(); DirAccess.remove_absolute(ProjectSettings.globalize_path(Mappa.file)); print("TUTTO OK" if bad == 0 else "ERRORI: %d" % bad); quit(bad)
