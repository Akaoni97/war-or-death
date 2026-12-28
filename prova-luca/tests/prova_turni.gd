extends SceneTree
## Turni chiari (Nicholas, 28/12/2026): da soli si va un soldato alla volta con SPAZIO, il turno si chiude solo a conferma, e la fila in alto dice chi gioca e quante azioni gli restano. In due: prova_coop.gd.
var bad := 0; var g: Node
func ok(n: String, v: bool) -> void:
	print("OK      " if v else "ERRORE  ", n)
	if not v: bad += 1
func _init() -> void: _run.call_deferred()
func spazio(tutti := false) -> void:
	var e := InputEventKey.new(); e.keycode = KEY_SPACE; e.pressed = true; e.shift_pressed = tutti; g._tregua = 0; g._unhandled_input(e)
func apri(scena: String, due := false) -> void:
	if g != null: g.queue_free(); await process_frame
	var m := root.get_node("Musica"); m.in_due = due; m.nomi = ["Niko", "Luca"] as Array[String]; m.pending = 1; g = load("res://partita/%s.tscn" % scena).instantiate(); root.add_child(g)
	if g.battle == null: g.start(true)
	for i in 3: await process_frame
	var t := 0
	while g.busy and t < 5000: t += 1; await process_frame
func _run() -> void:
	Impostazioni.percorso = "user://prova_turni.cfg"; Sorteggio.attivo = false; seed(3); await process_frame; Engine.time_scale = 30.0
	await apri("partita"); var h: TurniHud = g.vestito.turni; g.vestito._process(0.0); var v := h.voci()
	ok("da soli: tocca a me, e si leggono le mie azioni", v.size() == 2 and v[0].ora == "TOCCA A TE" and v[0].attivo and v[0].azioni == 10 and v[1].nome == "NEMICO" and v[1].sotto == "DOPO"); ok("la fila si vede", h.visible)
	var visti := []
	ok("il pulsante dice chi viene dopo: " + g._testo_fine()[0], g._testo_fine()[0] == "PROSSIMO: ASSALTO")
	for i in 5:
		visti.append(g.selected)
		if i == 4: ok("con l'ultimo dice FINE TURNO", g._testo_fine()[0] == "FINE TURNO")
		spazio()
	ok("SPAZIO li passa tutti e cinque, uno alla volta %s" % [visti], visti.size() == 5 and visti.all(func(x: int) -> bool: return visti.count(x) == 1)); ok("e il turno e ancora mio", g.battle.current_team == 0 and g._finito())
	g._avviso_aggiorna(0.3); g._avviso_aggiorna(9.0); ok("la scritta al centro resta finche non confermo", g.avviso_fine.visible)
	g._select(3); ok("si torna indietro da chi ha azioni", not g._finito() and g._prossimo() == 3); g._avviso_aggiorna(0.1); ok("e la scritta se ne va", not g.avviso_fine.visible)
	spazio(true); ok("MAIUSC e SPAZIO: finito con tutti, non chiude", g._finito() and g.battle.current_team == 0)
	spazio(); await process_frame; ok("la conferma chiude", g.battle.current_team == 1 or g.battle.round_number == 2)
	if g.battle.current_team == 1: v = h.voci(); ok("turno nemico: lo si dice, con le azioni che gli restano", v[1].ora == "TURNO NEMICO" and v[1].attivo and v[1].azioni >= 0 and not h.mia())
	var t := 0
	while g.busy and t < 20000: t += 1; await process_frame
	ok("al round dopo sono tutti di nuovo da muovere", g.battle.is_over or g._squadra_mia().filter(func(u: Unit) -> bool: return u.ap > 0).all(g._da_fare))
	# contro i morti non si dice quanti se ne muovono al buio
	await apri("partita_zombie"); h = g.vestito.turni; g.battle.current_team = 1; v = h.voci(); ok("dei morti non si danno numeri", v[1].ora == "TOCCA AI MORTI" and v[1].azioni == -1); g.battle.current_team = 0
	await apri("partita_difendi"); ok("di giorno niente fila, e SPAZIO non va un soldato alla volta", not g.vestito.turni.si_vede() and not g._passo_a_passo())
	await apri("partita_coop", true); h = g.vestito.turni; v = h.voci(); ok("in due la fila e intera: %s" % [v.map(func(x: Dictionary) -> String: return x.nome)], v.map(func(x: Dictionary) -> String: return x.nome) == ["NIKO", "LUCA", "COMPUTER", "NEMICO"] and v[0].ora == "TOCCA A NIKO" and v[0].azioni == 4 and v[1].sotto == "DOPO" and v[3].sotto == "")
	g.end_turn(); v = h.voci(); ok("chiuso il mio tocca a Luca, e io ho finito", v[1].attivo and v[1].azioni == 4 and v[0].sotto == "HA FINITO" and v[2].sotto == "DOPO" and h.mia())
	Lingua.codice = "en"; Lingua._cache.clear()
	for s in v.map(func(x: Dictionary) -> String: return x.ora) + ["PROSSIMO: ASSALTO", "PASSA A LUCA", "PASSA AL COMPUTER", "SPAZIO: tocca a LUCA", "TI RESTANO 3 AZIONI", "RESTANO 4 AZIONI", "HAI FINITO", "HA FINITO", "SPAZIO · restano 4 azioni", "Spazio: finito con questo soldato, poi fine turno  •  Maiusc+Spazio: finito con tutti"]:
		var e: String = Lingua.t(s); ok("in inglese: " + e, e != s and ["PROSSIMO", "PASSA", "SPAZIO", "TOCCA", "tocca", "AZIONI", "azioni", "FINITO"].all(func(p: String) -> bool: return not p in e))
	Lingua.codice = "it"; Lingua._cache.clear(); ok("il suono di chi comincia c'e", ResourceLoader.exists("res://audio/effetti/tocca_a_te.ogg"))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Impostazioni.percorso)); print("ERRORI %d" % bad); quit(bad)
