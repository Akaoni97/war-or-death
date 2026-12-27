extends SceneTree
## Le cinque squadre avversarie: elenco, partite intere, modi di combattere diversi, nessuna bara, scelta dal menu e in partita.
## Argomento facoltativo: cartella per le immagini.
var bad := 0; var out := ""
func ok(n: String, v: bool) -> void:
	print("OK      " if v else "ERRORE  ", n)
	if not v: bad += 1
func snap(n: String) -> void:
	if out == "": return
	for i in 20: await process_frame
	await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png("%s/%s.png" % [out, n])
func tasto(k: Key) -> void:
	for giu in [true, false]: var e := InputEventKey.new(); e.keycode = k; e.physical_keycode = k; e.pressed = giu; root.push_input(e, true); await process_frame

var P: GDScript
func nuova(m: Mappa, sd: int) -> BattagliaTattica: return P.crea(TavolaCarte.da(m.board), sd, m.partenze, m.casse_carte if not m.casse_carte.is_empty() else Carte.CASSE)
func cpu(t: int, m: Mappa, id: String) -> CpuSquadra: return CpuSquadra.new(t, P.crea_cpu(t, m.pattuglia).patrol, id)

## Partite della squadra id contro il computer di sempre. Conta guardie, coltelli, distanza tra compagni, turni, mosse vuote e la scelta piu lenta.
func gioca(m: Mappa, id: String, semi: Array, chiuse := false) -> Dictionary:
	var r := {finite = 0, vuote = 0, guardie = 0, passi = 0.0, vicini = 0.0, coppie = 0, tempi = [], round = 0, avanti = 0.0}
	for g: int in semi:
		seed(g); var b := nuova(m, g); var mio := g % 2; if chiuse: b.sbloccate = [{}, {}]
		var ai := [P.crea_cpu(0, m.pattuglia), P.crea_cpu(1, m.pattuglia)]; ai[mio] = cpu(mio, m, id); Avversari.equipaggia(b, mio, id); var k := 0
		while not b.is_over and k < 5000:
			k += 1; var chi := b.current_team; var t0 := Time.get_ticks_usec(); var az: Dictionary = ai[chi].choose(b)
			if chi == mio: r.tempi.append((Time.get_ticks_usec() - t0) / 1000.0)
			if chi == mio and az.type == "guard": r.guardie += 1
			if chi == mio and az.type == "end_turn" and b.round_number <= 6:
				var l := b.living(mio); for x in l: for y in l: if x.id < y.id: r.vicini += (Vector2(x.cell) - Vector2(y.cell)).length(); r.coppie += 1
			if chi == mio and az.type == "end_turn" and b.round_number == 2: for u in b.living(mio): r.avanti += (Vector2(u.cell) - Vector2(m.partenze[mio][Battle.posto(u.id)])).length() / (5.0 * semi.size())
			if b.apply(az).is_empty(): r.vuote += 1; break
		r.finite += int(b.is_over); r.round += b.round_number
	r.vicini /= maxi(r.coppie, 1); return r

## Tante carte a testa, e una in piu al Cecchino se c'e (Scorte).
func mani(b: BattagliaCarte, t: int, n: int) -> bool: return b.living(t).all(func(u: UnitaCarte) -> bool: return u.mano.size() == n + int(Scorte.IN_DOTE.has(u.role)))
func _init() -> void: _run()
func _run() -> void:
	var a := OS.get_cmdline_user_args(); out = a[0] if a.size() > 0 else ""; await process_frame; P = load("res://partita/partita_carte.gd")
	Libreria.file = "user://prova_avversari.cfg"; Mappa.file = "user://prova_avversari_mappa.cfg"; Impostazioni.percorso = "user://prova_impostazioni.cfg"
	for f in [Libreria.file, Mappa.file]: DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	# elenco e scelta ricordata
	var ids: Array = Avversari.ELENCO.map(func(v: Dictionary) -> String: return v.id)
	ok("cinque squadre, tutte complete e con uno schema", ids.size() == 5 and Avversari.ELENCO.all(func(v: Dictionary) -> bool: return v.nome != "" and v.stile != "" and v.fa != "" and v.contro != "" and SchemaTattico.MOSSE.has(v.id) and SchemaTattico.MOSSE[v.id].giri.size() == Battle.IN_SQUADRA))
	ok("cinque modi diversi", ids.all(func(i: String) -> bool: return Avversari.ELENCO.filter(func(v: Dictionary) -> bool: return v.stile == Avversari.voce(i).stile).size() == 1))
	ok("la prima volta: quella di mezzo", Avversari.scelto() == Avversari.SERIE and Avversari.livello(Avversari.SERIE) == 3)
	Libreria.scegli(Battle.SQUAD); Avversari.scegli("sas"); ok("scelta ricordata, la squadra resta", Avversari.scelto() == "sas" and Libreria.ricorda() == Array(Battle.SQUAD))
	Avversari.scegli("inventata"); ok("una squadra che non esiste non si salva", Avversari.scelto() == "sas")
	var c := ConfigFile.new(); c.set_value("squadra", "avversario", 7); c.save(Libreria.file); ok("file rovinato: quella di serie", Avversari.scelto() == Avversari.SERIE)
	# nessuna bara: stessa vita, e quello che non vedono non cambia le loro mosse
	var mag := Mappa.new(); mag.build_rules()
	var b0 := nuova(mag, 5); Avversari.equipaggia(b0, 1, "delta"); ok("Delta: due carte in piu a testa, vita uguale", b0.in_mano(0) == 6 and b0.units.slice(5).all(func(u: UnitaCarte) -> bool: return u.mano.size() == 3) and range(5).all(func(i: int) -> bool: return b0.units[i].hp == b0.units[i + 5].hp))
	for id: String in ids:
		var mosse := {}; var n := 0
		for giu: Vector2i in [Vector2i(0, 1), Vector2i(0, -1), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, 2), Vector2i(0, -2), Vector2i(-1, 1), Vector2i(-1, -1)]:   # spostati cosi, il primo che gli lascia almeno tre mosse alla cieca: se li vede subito non c'e niente da confrontare
			mosse.clear()
			for caso: String in ["vero", "celle", "mano"]:
				seed(3); var b := nuova(mag, 5); b.current_team = 1
				for u in b.units: u.ap = 2
				for u: UnitaCarte in b.living(0):
					if caso == "mano": u.mano.clear(); u.giubbotto = 2
					if caso == "celle" and b.board.is_walkable(u.cell + giu): u.cell += giu
				var ai := cpu(1, mag, id); var fatte := []; var cieco := 0   # cieco: mosse decise prima di aver visto qualcuno
				while b.current_team == 1 and fatte.size() < 40:
					if b.visible_enemies(1).is_empty() and ai._last_seen.is_empty() and cieco == fatte.size(): cieco += 1
					var az := ai.choose(b); fatte.append(str(az))
					if b.apply(az).is_empty(): break
				mosse[caso] = [fatte, cieco]
			n = mini(mosse.vero[1], mosse.celle[1])
			if n >= 3: break
		ok("%s: non sa niente di chi non vede" % id, n >= 3 and mosse.vero[0].slice(0, n) == mosse.celle[0].slice(0, n) and mosse.vero[0] == mosse.mano[0])
	# partite intere, e i modi si vedono nei numeri
	var dati := {}
	for id: String in ids: dati[id] = gioca(mag, id, range(40, 46)); var d: Dictionary = dati[id]; d.tempi.sort(); print("        %s: avanti di %.1f in due round, round %.1f, guardie %.1f, distanza %.1f, scelta tipica %.0f ms, la piu lenta %.0f ms" % [id, d.avanti, d.round / 6.0, d.guardie / 6.0, d.vicini, d.tempi[d.tempi.size() / 2], d.tempi[-1]])
	ok("partite finite, nessuna mossa a vuoto", dati.values().all(func(d: Dictionary) -> bool: return d.finite == 6 and d.vuote == 0))
	ok("la SWAT sta piu stretta della GIS", dati.swat.vicini < dati.gis.vicini)
	ok("la SPETSNAZ corre: in due round fa molta piu strada della SWAT", dati.spetsnaz.avanti > dati.swat.avanti * 1.3)
	ok("scelte svelte", dati.values().all(func(d: Dictionary) -> bool: return d.tempi[d.tempi.size() / 2] < 100))
	# con guardia e reazione ancora da sbloccare (interfaccia/carriera.gd) giocano lo stesso
	for id: String in ["swat", "gis"]: var d := gioca(mag, id, [51, 52], true); ok("%s senza guardia: partite finite, niente a vuoto" % id, d.finite == 2 and d.vuote == 0 and d.guardie == 0)
	mag.free()
	for k: GDScript in [MappaSupermercato, MappaCitta, MappaTavola]:
		var m: Mappa = k.new(); m.build_rules(); var id: String = ids[[1, 3, 4][[MappaSupermercato, MappaCitta, MappaTavola].find(k)]]; var d := gioca(m, id, [2]); ok("%s su %s: finita, niente a vuoto" % [id, m.nome], d.finite == 1 and d.vuote == 0); m.free()
	# dal menu: mappa, avversario, squadra
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Libreria.file)); Mappa.imposta_scelta("magazzino")
	var menu: Node = load("res://interfaccia/menu.tscn").instantiate(); root.add_child(menu); await process_frame; await process_frame
	menu.first_btn.pressed.emit(); menu.selezione.carte[0].pressed.emit(); await process_frame; await process_frame
	var s: SelezioneAvversario = menu.avversario; ok("dopo la mappa si sceglie l'avversario", s.visible and not menu.squadra.visible and s.schede.size() == 5 and s.schede[2].has_focus()); await snap("1_avversario")
	var schermo := Rect2(Vector2.ZERO, root.get_visible_rect().size); ok("tutto dentro lo schermo", (s.schede + [s.btn_indietro]).all(func(b: Button) -> bool: return schermo.encloses(b.get_global_rect())))
	await tasto(KEY_RIGHT); await tasto(KEY_RIGHT); await tasto(KEY_RIGHT); ok("frecce: fino all'ultima, poi si ferma", s.schede[4].has_focus())
	await tasto(KEY_ESCAPE); ok("Esc: di nuovo la mappa, niente salvato", menu.selezione.visible and not s.visible and Avversari.scelto() == Avversari.SERIE)
	menu.selezione.carte[0].pressed.emit(); await process_frame; s.schede[3].pressed.emit(); await process_frame; ok("scelta la SAS si passa alla squadra", Avversari.scelto() == "sas" and menu.squadra.visible and not s.visible)
	menu.squadra.btn_indietro.pressed.emit(); await process_frame; ok("indietro dalla squadra: l'avversario, con la SAS gia pronta", s.visible and s.schede[3].has_focus()); s.schede[3].pressed.emit(); menu.squadra.inizia.pressed.emit()
	for i in 6: await process_frame
	menu.queue_free(); await process_frame; var g := current_scene
	ok("si gioca contro la SAS", g != null and g.cpu is CpuSquadra and g.cpu.squadra == "sas" and mani(g.battle, 1, 2) and mani(g.battle, 0, 1)); ok("si legge in alto: " + g._testo_turno()[1], "SAS" in g._testo_turno()[1]); await snap("2_partita")
	# a fine partita si cambia senza passare dal menu
	g.battle.is_over = true; g._menu("VITTORIA", ""); await process_frame; await process_frame; var tutti: Array = g.cover_box.find_children("*", "Button", true, false); var cambia := tutti.filter(func(b: Button) -> bool: return b.text == "Cambia avversario"); await snap("3_fine")
	for b: Button in tutti: if b.text.begins_with("Cambia mappa"): b.text = "Cambia mappa: Citta distrutta"   # il nome piu lungo
	await process_frame
	ok("a fine partita: Cambia avversario, i pulsanti stanno nello schermo", cambia.size() == 1 and tutti.all(func(b: Button) -> bool: return schermo.encloses(b.get_global_rect())))
	cambia[0].pressed.emit(); await process_frame; ok("si apre con l'ultima", g.scelta_avversario.visible and g.scelta_avversario.schede[3].has_focus()); g.scelta_avversario.schede[0].pressed.emit(); await process_frame
	ok("nuova partita contro la SWAT, senza carte in piu", g.cpu.squadra == "swat" and not g.battle.is_over and not g.cover.visible and mani(g.battle, 1, 1) and mani(g.battle, 0, 1))
	for f in [Libreria.file, Mappa.file]: DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	print("VERIFICA AVVERSARI OK" if bad == 0 else "AVVERSARI: %d errori" % bad); quit(1 if bad > 0 else 0)
