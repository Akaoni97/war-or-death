extends SceneTree
## Libreria degli operatori e scelta della squadra, fino alla partita. Argomento facoltativo: cartella per le immagini.
var bad := 0; var out := ""
const R := Unit.Role
func ok(n: String, v: bool) -> void:
	print("OK      " if v else "ERRORE  ", n)
	if not v: bad += 1
func snap(n: String) -> void:
	if out == "": return
	for i in 20: await process_frame
	await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png("%s/%s.png" % [out, n])
func casella(s: SelezioneSquadra, ruolo: int) -> Button: return s.griglia[range(Libreria.ELENCO.size()).filter(func(i: int) -> bool: return Libreria.ELENCO[i].ruolo == ruolo)[0]]
func clic(b: Control) -> void:
	var p := b.get_global_rect().get_center(); var m := InputEventMouseMotion.new(); m.position = p; m.global_position = p; root.push_input(m, true); await process_frame
	for giu in [true, false]: var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_LEFT; e.pressed = giu; e.position = p; e.global_position = p; root.push_input(e, true); await process_frame

func _init() -> void: _run()
func _run() -> void:
	var a := OS.get_cmdline_user_args(); out = a[0] if a.size() > 0 else ""; await process_frame
	Libreria.file = "user://prova_squadra.cfg"; Mappa.file = "user://prova_squadra_mappa.cfg"; Impostazioni.percorso = "user://prova_impostazioni.cfg"
	for f in [Libreria.file, Mappa.file]: DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	# la libreria e completa
	for v in Libreria.ELENCO: ok("%s: numeri, modello, ritratti, testo" % v.nome, Unit.MOVE.has(v.ruolo) and Unit.REACH.has(v.ruolo) and UnitaCarte.VITA.has(v.ruolo) and Libreria.NOMI[v.ruolo] == v.nome and v.fa != "" and v.esperto != "" and not (Libreria.speciali(v.ruolo).is_empty() and Libreria.scarti(v.ruolo).is_empty()) and Stile.ritratto(v.ruolo, 0) != null and Stile.ritratto(v.ruolo, 1) != null and ResourceLoader.exists("res://operatori/modelli/%s_m.res" % Pedina.FILES[v.ruolo]))
	# gittate della v0.65, scelte da Luca: chi e a sei caselle in linea libera si colpisce, col cecchino a dieci
	var fuc := [R.ASSAULT, R.MEDIC, R.ENGINEER, R.SCOUT]
	ok("gittate: fucili 6, mitragliatrice 7, cecchino 10", fuc.all(func(r: int) -> bool: return Unit.REACH[r] == 6) and Unit.REACH[R.HEAVY] == 7 and Unit.REACH[R.SNIPER] == 10)
	# il computer con l'arma lunga non si pianta: cieco si avvicina fino in fondo, con il nemico in vista si ferma a qualche passo
	var nessuno: Array[Unit] = []; var uno: Array[Unit] = [Unit.new(5, 0, R.ASSAULT, Vector2i.ZERO)]; var tiratore := Unit.new(0, 1, R.SNIPER, Vector2i.ZERO); var pc := Cpu.new(1, [Vector2i.ZERO] as Array[Vector2i])
	ok("il computer cerca invece di aspettare a gittata", pc._fermo(tiratore, nessuno) == Cpu.FERMO_CIECO and pc._fermo(tiratore, uno) == Cpu.FERMO and Cpu.FERMO < Unit.REACH[R.SNIPER] - 1)
	ok("squadra di serie giusta, nessun doppione", Libreria.valida(Battle.SQUAD) and not Libreria.valida([R.MEDIC, R.MEDIC, R.HEAVY, R.SNIPER, R.SCOUT]) and not Libreria.valida([R.MEDIC]))
	var sempre := true; var usciti := {}
	for i in 100: var s := Libreria.a_caso(); sempre = sempre and Libreria.valida(s); for r in s: usciti[r] = true
	ok("avversario a caso: sempre valido, prima o poi escono tutti", sempre and usciti.size() == Libreria.ELENCO.size())
	var c := ConfigFile.new(); c.set_value("squadra", "operatori", ["Medico", "Fantasma"]); c.save(Libreria.file); ok("file rovinato: squadra di serie", Libreria.ricorda() == Array(Battle.SQUAD))
	# un solo medico per squadra (Luca, 28/12/2026)
	var medici := [R.RESCUER, R.FIELD_MEDIC, R.MEDIC]
	for x: int in medici: ok("%s da solo va bene" % Libreria.NOMI[x], Libreria.valida([x, R.ASSAULT, R.HEAVY, R.SNIPER, R.SCOUT]))
	for x: int in medici: for y: int in medici: if x != y: ok("%s e %s insieme no" % [Libreria.NOMI[x], Libreria.NOMI[y]], not Libreria.valida([x, R.ASSAULT, y, R.SNIPER, R.SCOUT]) and not Libreria.valida([x, y, R.SNIPER, R.SCOUT], 4))
	ok("nemmeno al computer", range(300).all(func(_i: int) -> bool: return Libreria.a_caso().filter(func(r: int) -> bool: return r in medici).size() <= 1))
	c.set_value("squadra", "operatori", ["Soccorritore", "Ombra", "Medico", "Medico tattico", "Cecchino"]); c.save(Libreria.file)
	ok("squadra salvata con tre medici: resta il primo, gli altri li rimpiazza la serie", Libreria.ricorda() == [R.RESCUER, R.SHADOW, R.ASSAULT, R.ENGINEER, R.SNIPER])
	c.set_value("squadra", "operatori", ["Medico", "Fantasma"]); c.save(Libreria.file)
	# il computer gioca con qualunque squadra: partite intere, senza errori
	var P := preload("res://partita/partita_carte.gd"); var m := Mappa.new(); m.build_rules(); var finite := 0
	for k in 4:
		var schiere := [Libreria.a_caso(), Libreria.a_caso()]; var b := P.crea(TavolaCarte.da(m.board), 900 + k, m.partenze, Carte.CASSE, schiere); var cpu := [P.crea_cpu(0, m.pattuglia), P.crea_cpu(1, m.pattuglia)]; var passi := 0
		while not b.is_over and passi < 6000:
			passi += 1
			if b.apply(cpu[b.current_team].choose(b)).is_empty(): break
		finite += int(b.is_over and range(10).all(func(i: int) -> bool: return b.units[i].role == schiere[Battle.lato(i)][Battle.posto(i)]))
	m.free(); ok("4 partite del computer con squadre a caso, tutte finite", finite == 4)
	# dal menu: mappa, avversario, squadra, partita
	var menu: Node = load("res://interfaccia/menu.tscn").instantiate(); root.add_child(menu); await process_frame; await process_frame
	menu.first_btn.pressed.emit(); menu.selezione.carte[0].pressed.emit(); menu.avversario.schede[1].pressed.emit(); await process_frame; await process_frame
	var s: SelezioneSquadra = menu.squadra; ok("dopo l'avversario si sceglie la squadra, gia pronta", s.visible and s.piena() and not s.inizia.disabled and s.posti.filter(func(b: Control) -> bool: return b.visible).size() == Battle.IN_SQUADRA and s.griglia.size() == Libreria.ELENCO.size() and s._soldati.size() == Battle.IN_SQUADRA and s._dettaglio >= 0); await snap("1_squadra")
	var schermo := Rect2(Vector2.ZERO, root.get_visible_rect().size); ok("tutto dentro lo schermo", (s.posti + s.griglia + [s.inizia, s.btn_indietro]).all(func(b: Button) -> bool: return schermo.encloses(b.get_global_rect())))
	await clic(casella(s, R.SCOUT)); ok("squadra piena: non entra e lo dice", not R.SCOUT in s.squadra and "piena" in s._testo.text)
	var dove := s.squadra.find(R.MEDIC); await clic(casella(s, R.RESCUER)); ok("squadra piena, altro medico: si scambiano", s.piena() and s.squadra[dove] == R.RESCUER and not R.MEDIC in s.squadra and "solo medico" in s._testo.text); await snap("1b_scambio")
	await clic(casella(s, R.FIELD_MEDIC)); await clic(casella(s, R.MEDIC)); ok("e si torna indietro", s.piena() and s.squadra[dove] == R.MEDIC)
	await clic(casella(s, R.ENGINEER)); ok("click su chi c'e: esce, non si parte", s.squadra[2] == -1 and s.inizia.disabled); await clic(s.posti[0]); ok("si toglie anche dall'alto", s.squadra[0] == -1); await snap("2_mancano")
	s._via(); ok("incompleta non parte", s.visible)
	await clic(casella(s, R.SCOUT)); ok("entra nel primo posto libero: " + s._nome.text, s.squadra[0] == R.SCOUT and "ESPLORATORE" in s._nome.text); await clic(casella(s, R.MEDIC)); ok("di nuovo piena", s.piena()); await snap("3_con_esploratore")
	s.btn_indietro.pressed.emit(); ok("indietro: di nuovo l'avversario, niente salvato", menu.avversario.visible and not s.visible and Libreria.ricorda() == Array(Battle.SQUAD))
	menu.avversario.schede[1].pressed.emit(); await process_frame; await clic(casella(s, R.MEDIC)); await clic(casella(s, R.SCOUT))
	# l'ARMERIA: si apre dall'arma sotto l'operatore, si sceglie, si prova, si torna
	ok("sotto ogni operatore c'e la sua arma", s.armi.slice(0, Battle.IN_SQUADRA).all(func(b: Button) -> bool: return b.visible and schermo.encloses(b.get_global_rect())))
	await clic(s.armi[1]); await process_frame; var ar: SceltaArma = s.armeria; ok("si apre con le armi dell'Assalto", ar.visible and ar.carte.size() == Armeria.di(R.ASSAULT).size() and Armeria.di(R.ASSAULT).all(func(n: String) -> bool: return ar.carte.has(n)) and ar.sua() == "mastino" and ar.soldato.arma.nome == "mastino")
	ok("ARMERIA tutta dentro lo schermo", (ar.carte.values() + [ar.prova, ar.fatto]).all(func(b: Button) -> bool: return schermo.encloses(b.get_global_rect()))); await snap("3b_armeria")
	await clic(ar.carte["volpe"]); ok("presa in mano", ar.sua() == "volpe" and ar.soldato.arma.nome == "volpe" and Libreria.armi.get(R.ASSAULT) == "volpe")
	var ag: Node = root.get_node("AudioGioco"); ag.armi.suonati.clear(); await clic(ar.prova); await create_timer(0.8).timeout
	ok("PROVALA: spara con la sua voce", ag.armi.suonati.any(func(n: String) -> bool: return "volpe" in n)); await clic(ar.fatto); await process_frame; ok("FATTO: si torna alla squadra", not ar.visible and s.visible and s._arma(R.ASSAULT).nome == "VOLPE")
	s.apri("SOPRAVVIVENZA", false); ok("contro gli zombie le armi non si scelgono", s.armi.all(func(b: Button) -> bool: return not b.visible) and s._arma(R.ASSAULT).nome == "MASTINO"); s.apri("DEATHMATCH"); await process_frame; await clic(casella(s, R.MEDIC)); await clic(casella(s, R.SCOUT)); s.inizia.pressed.emit()
	for i in 6: await process_frame
	menu.queue_free(); await process_frame
	var voluta := [R.SCOUT, R.ASSAULT, R.ENGINEER, R.HEAVY, R.SNIPER]; var g := current_scene
	ok("si gioca con quella squadra", g != null and g.battle != null and range(5).all(func(i: int) -> bool: return g.battle.units[i].role == voluta[i] and g._scheda(g.battle.units[i]).nome == Libreria.NOMI[voluta[i]]))
	ok("e con le armi scelte", g.battle.units[1].arma_nome() == "volpe" and g.pieces[1].arma.nome == "volpe" and g.battle.units[2].arma_nome() == "mulo")
	ok("modelli uguali alle regole", g.pieces.all(func(p: Pedina) -> bool: return p.fig.mesh.resource_path.get_file() == Pedina.FILES[g.battle.units[p.unit_id].role] + "_m.res"))
	ok("avversario valido, pescato dalla libreria", Libreria.sorteggio and Libreria.valida(g.battle.units.slice(5, 10).map(func(u: Unit) -> int: return u.role)))
	ok("scelta ricordata", Libreria.ricorda() == voluta); await snap("4_partita")
	# a fine partita si cambia senza passare dal menu
	g.battle.is_over = true; g._menu("VITTORIA", ""); await process_frame; var cambia: Array = g.cover_box.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.text == "Cambia squadra"); ok("a fine partita: Cambia squadra", cambia.size() == 1)
	await process_frame; ok("i bottoni di fine partita stanno nello schermo", cambia[0].get_parent().get_children().all(func(b: Control) -> bool: return schermo.encloses(b.get_global_rect())))
	cambia[0].pressed.emit(); await process_frame; var s2: SelezioneSquadra = g.scelta_squadra; ok("si apre con l'ultima", s2.visible and s2.squadra == voluta); await clic(s2.posti[0]); await clic(casella(s2, R.MEDIC)); s2.inizia.pressed.emit(); await process_frame
	ok("e riparte con la nuova", g.battle.units[0].role == R.MEDIC and not g.cover.visible and not g.battle.is_over and not g.tasti[4].visible)
	for f in [Libreria.file, Mappa.file]: DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	print("ERRORI ", bad); quit(bad)
