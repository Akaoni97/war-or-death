extends SceneTree
## godot --headless --path . -s res://tests/prova_porte_schermo.gd
## Le porte in scena: spente non c'e niente; accese si vedono, si aprono con O o col clic, si sfondano, i morti dietro escono. Zombie e DeathMatch.
const S := Porte.Stato
var bad := 0
var g: Node


func ok(n: String, v: bool) -> void: bad += int(not v); print("OK      " if v else "ERRORE  ", n)
func _init() -> void: _tutto()
func fermo() -> void: while g.busy: await process_frame


func apri(scena: String, porte: bool, sd := 3) -> void:
	if g != null: g.queue_free(); await process_frame
	Sviluppatori.imposta("porte", porte, false); seed(sd); g = load("res://partita/%s.tscn" % scena).instantiate(); root.add_child(g); current_scene = g; await process_frame
	g.start(true); if g.has_method("_letto"): g._letto()
	await fermo()


func metti(i: int, c: Vector2i) -> void: g.battle.units[i].cell = c; g.pieces[i].cell = c; g.pieces[i].position = Mappa.at(c); g.battle._refresh_sight(); g._select(i); g.hover = Vector2i(-1, -1); g._refresh()
func tasto(k: Key) -> void: var e := InputEventKey.new(); e.keycode = k; e.pressed = true; g._unhandled_input(e)


## Le caselle di una porta di stanza (dentro, fuori) in quello stato, con o senza morti dietro.
func stanza(stato: int, morti: bool) -> Array:
	for st in Porte.STANZE:
		var k: Vector3i = g.map.board._edge(st.porta[0], st.porta[1])
		if g.map.board.porte[k].stato == stato and (not morti or g.battle.dormono.values().has(k)): return st.porta
	return []


func _tutto() -> void:
	Impostazioni.percorso = "user://prova_imp_porte.cfg"; Mappa.file = "user://prova_m_porte.cfg"; Libreria.file = "user://prova_l_porte.cfg"; Sorteggio.attivo = false; Engine.time_scale = 12.0
	await apri("partita_zombie", false); ok("spente: nessuna porta in scena", g._ante == null and g.map.board.porte.is_empty())
	await _zombie(); await _deathmatch(); g.queue_free(); await process_frame
	print("PROVA PORTE SCHERMO: ", "OK" if bad == 0 else "ERRORI %d" % bad); quit(bad)


func _zombie() -> void:
	var p := []; var sd := 0
	while p.is_empty() and sd < 12: sd += 1; await apri("partita_zombie", true, sd); p = stanza(S.CHIAVE, true)
	ok("accese: una anta per porta", g._ante != null and g._ante.quante() == g.map.board.porte.size() and g._ante.quante() >= 4)
	var k: Vector3i = g.map.board._edge(p[0], p[1]); ok("quella a chiave ha il lucchetto", g._ante.stato(k) == S.CHIAVE and g._ante._di[k].chiave.visible)
	metti(0, p[1]); g.battle.units[0].ap = 2; g.hover = p[0]; g._refresh(); ok("sotto il mouse dice cosa costa: " + g.info.text, "2 azioni" in g.info.text and g._azione(p[0]).get("type", "") == "apre")
	var prima: int = g.battle.allarme; tasto(KEY_O); await fermo()
	ok("O la sfonda: a terra, allarme su", g._ante.stato(k) == S.GIU and not g.map.board.has_wall(p[0], p[1]) and g.battle.allarme > prima and g.battle.units[0].ap == 0)
	ok("dentro si vedono i morti", g.pieces.any(func(x: Node) -> bool: return x is PedinaZombie and x.visible and Porte.stanza(x.cell) >= 0))
	await g.end_turn(); await process_frame; await fermo(); ok("il turno dei morti finisce", g.battle.current_team == 0 or g.battle.is_over)
	p = stanza(S.ACCOSTATA, false)
	while p.is_empty() and sd < 30: sd += 1; await apri("partita_zombie", true, sd); p = stanza(S.ACCOSTATA, false)
	metti(1, p[1]); g.battle.units[1].ap = 2; k = g.map.board._edge(p[0], p[1]); g._refresh(); ok("accostata, una azione: segnata sulla mappa", p[0] in g.battle.apribili(g.battle.units[1]))
	g._click(p[0]); await process_frame; await fermo(); ok("il clic la apre", g._ante.stato(k) == S.APERTA and g.battle.units[1].ap == 1)


func _deathmatch() -> void:
	Mappa.imposta_scelta("uffici"); var trovata := {}
	for sd in range(1, 12):
		await apri("partita", true, sd)
		for q in g.map.board.porte.values(): if Porte.chiusa(q.stato) and trovata.is_empty(): trovata = q
		if not trovata.is_empty(): break
	ok("Uffici: porte in scena, nessuna a chiave", g._ante != null and g.map.board.porte.values().all(func(q: Dictionary) -> bool: return q.stato in [S.APERTA, S.ACCOSTATA]))
	metti(0, trovata.a); g.battle.units[0].ap = 2; tasto(KEY_O); await process_frame; await fermo(); var k: Vector3i = g.map.board._edge(trovata.a, trovata.b); ok("si apre anche qui", g._ante.stato(k) == S.APERTA)
	await g.end_turn(); await process_frame; await fermo(); ok("il computer gioca il suo turno", g.battle.current_team == 0 or g.battle.is_over)
	await apri("partita", false); ok("spente anche nel DeathMatch", g._ante == null and g.map.board.porte.is_empty())
