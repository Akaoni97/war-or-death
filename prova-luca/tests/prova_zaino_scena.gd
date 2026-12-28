extends SceneTree
## Lo zaino in partita: le quattro caselle accanto alla valigetta, il clic che usa la cosa, lo zaino in spalla e a terra, raccolto col clic. Dove non ci sono zaini non si vede niente.
## godot --headless --path . -s res://tests/prova_zaino_scena.gd
var bad := 0
var g: Node


func ok(s: String, si: bool) -> void:
	print("  ok  " if si else "ERRORE  ", s)
	if not si: bad += 1


func fr(n: int) -> void: for i in n: await process_frame
func _init() -> void: _tutto.call_deferred()


func _tutto() -> void:
	await process_frame; Sorteggio.attivo = false; Presa.spenta = true
	for s: String in ["partita_zombie", "partita_difendi", "partita_estrazione"]: await _modalita(s)
	await apri("partita"); ok("DeathMatch: niente zaino", not g.striscia.visible and g.pieces.all(func(p: Pedina) -> bool: return not addosso(p)))
	Lingua.codice = "en"; Lingua._cache.clear()
	for s in ["ZAINO", "ZAINO A TERRA", "ZAINO TROVATO", "ZAINO PRESO", "RACCOGLI LO ZAINO: 1 azione", "Zaino a terra: vai accanto per raccoglierlo, uno a testa", "Casella libera: ci vanno cibo e cure", "Cibo e cure vanno nello zaino da soli: in mano restano le carte per combattere"]: ok("in inglese: " + s, Lingua.t(s) != s)
	Lingua.codice = "it"; Lingua._cache.clear(); print("FALLITE: ", bad); quit(1 if bad else 0)


func addosso(p: Pedina) -> bool: return p.ossa.get_node_or_null("zaino_trovato") != null


func apri(s: String) -> void:
	if g != null: g.queue_free(); await fr(2)
	seed(4); Engine.time_scale = 12.0; g = load("res://partita/%s.tscn" % s).instantiate(); root.add_child(g); current_scene = g; g.cpu = null if s == "partita" else g.cpu; g.start(true)
	if g.has_method("_letto"): g._letto()
	await fermo()
	if g.vestito._morti() and g.vestito._di_giorno(): g.vestito.giorno.pronti.pressed.emit(); await fr(4); await fermo()


func fermo() -> void:
	var t := Time.get_ticks_msec(); await fr(3)
	while g.busy and Time.get_ticks_msec() - t < 12000: await process_frame
	await fr(2)


func _modalita(s: String) -> void:
	await apri(s); var b: BattagliaZaino = g.battle; var u: UnitaCarte = b.units[0]
	if g.selected != 0: g._select(0)
	await fermo(); var h: ZainoHud = g.striscia
	ok(s + ": senza zaino le caselle non ci sono", not h.visible and not addosso(g.pieces[0]))
	# a terra, accanto: si legge, si clicca, si raccoglie
	var c := Vector2i(-1, -1)
	for q in b.board.size.x * b.board.size.y:   # un posto aperto, lontano da porte e uscite
		var p := Vector2i(q % b.board.size.x, q / b.board.size.x)
		if Board.DIRS.all(func(d: Vector2i) -> bool: return b.board.in_bounds(p + d) and b.board.is_walkable(p + d) and not b._is_occupied(p + d) and b._accanto(p, p + d)) and b.board.is_walkable(p) and not b._is_occupied(p): u.cell = p; break
	g.pieces[0].cell = u.cell; g.pieces[0].position = Mappa.at(u.cell); g._refresh()
	for d in Board.DIRS: if c.x < 0 and b.board.in_bounds(u.cell + d) and b.board.is_walkable(u.cell + d) and not b._is_occupied(u.cell + d) and b._accanto(u.cell, u.cell + d): c = u.cell + d
	if c.x < 0: ok(s + ": c'e posto accanto", false); return
	b._posa_borsa(c, [Carte.Id.KIT, Carte.Id.KIT, Carte.Id.RAZIONE]); b.borse_note[c] = true; u.ap = 2; u.mano.assign([Carte.Id.GRANATA]); g.hover = c; g._terreno(); g._refresh()
	ok(s + ": a terra si vede e si legge", g.info.text.begins_with("RACCOGLI LO ZAINO") and g._azione(c).get("type", "") == "borsa")
	await g._click(c); await fermo()
	ok(s + ": raccolto, in spalla, 1 azione", u.ha_zaino and u.ap == 1 and addosso(g.pieces[0]) and not b.borse.has(c))
	if g.selected != 0: g._select(0)
	g._refresh(); ok(s + ": le caselle contano giusto", h.visible and h._roba.size() == 2 and h._roba[0][1] == 2 and h.caselle[3].disabled)
	# non copre valigetta, soldati, mano
	var r := h.get_global_rect(); var v: Rect2 = g.vestito.valigia.occupa()
	ok(s + ": sta nello schermo e non copre la valigetta", root.get_visible_rect().encloses(r) and not r.intersects(v.grow(-1)))
	# il clic usa il kit: resta uno
	u.hp = 2; g._refresh(); ok(s + ": ferito, il kit si puo usare", not h.caselle[0].disabled)
	h.caselle[0].pressed.emit(); await fermo()
	if u.zaino.count(Carte.Id.KIT) == 2: await g._click(u.cell); await fermo()
	ok(s + ": un clic e il kit cura (mano intatta)", u.zaino.count(Carte.Id.KIT) == 1 and u.hp > 2 and u.mano == Array([Carte.Id.GRANATA], TYPE_INT, "", null))
	# chi cade lo lascia
	u.hp = 0; b._cade(u); g.pieces[0].hp = 0; await g._nuovo({type = "zaino_a_terra", unit = 0, to = u.cell}, true); await fermo()
	ok(s + ": chi cade lo lascia a terra", not u.ha_zaino and not addosso(g.pieces[0]) and b.borse.has(u.cell) and g._borsa_li(u.cell) and not h.visible)
	print("    ", s, " fatto")
