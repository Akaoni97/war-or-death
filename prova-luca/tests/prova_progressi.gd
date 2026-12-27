extends SceneTree
## XP, livelli e statistiche (interfaccia/carriera.gd): quanto rende una partita, il ritmo, il salvataggio che resiste, chi viene dalle vittorie contate, l'interruttore TUTTO SBLOCCATO, e che conti ogni modalita vera.
## Uso: godot --headless --path . -s tests/prova_progressi.gd [-- <cartella schermate> [modalita da fotografare]]
const SCENE := {coop = "partita_coop", zombie = "partita_zombie", difendi = "partita_difendi", incursione = "partita_incursione", estrazione = "partita_estrazione", deathmatch = "partita"}
var bad := 0
var out := ""


func ok(nome: String, cond: bool) -> void: bad += int(not cond); print("OK " if cond else "ERRORE ", nome)
func via() -> void: for f: String in ["", ".prima", ".nuovo"]: DirAccess.remove_absolute(ProjectSettings.globalize_path(Carriera.file + f))
func scrivi(coda: String, testo: String) -> void: var f := FileAccess.open(Carriera.file + coda, FileAccess.WRITE); f.store_string(testo); f.close()
func snap(n: String) -> void:
	if out == "": return
	for i in 4: await process_frame
	await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png("%s/%s.png" % [out, n])


func _init() -> void:
	await process_frame
	var a := OS.get_cmdline_user_args(); out = a[0] if a.size() > 0 else ""; var pid := OS.get_process_id()
	Carriera.file = "user://prova_progressi_%d.cfg" % pid; Impostazioni.percorso = "user://prova_progressi_imp.cfg"; Sviluppatori.percorso = "user://prova_progressi_svi_%d.cfg" % pid; via(); Carriera.attiva = true; Sorteggio.attivo = false
	if a.size() < 2: _xp(); _file(); _interruttore(); await _schermo()
	await _modalita(); via(); DirAccess.remove_absolute(ProjectSettings.globalize_path(Sviluppatori.percorso))
	print("PROVA PROGRESSI: ", "OK" if bad == 0 else "ERRORI %d" % bad); quit(bad)


func _xp() -> void:
	var d := Carriera.registra("DeathMatch", -1, 0); ok("la prima partita, anche persa, fa salire: %s" % [d.voci], d.xp == 200 and Carriera.livello() == 2 and d.cose.size() == 1 and d.cose[0].id == "guardia")
	d = Carriera.registra("DeathMatch", 1, 4); ok("vinta con quattro uccisioni, prima vittoria", d.xp == 340 and d.prima == 200 and d.dopo == 540 and Carriera.xp() == 540)
	d = Carriera.registra("Sopravvivenza zombie", 0, 40); ok("i morti valgono meno", d.xp == Carriera.PARTITA + 80 + Carriera.PRIMA_VOLTA); d = Carriera.registra("Sopravvivenza zombie", -1, 900); ok("e c'e un tetto", d.xp == Carriera.PARTITA + Carriera.UCCISIONI_MAX)
	ok("il conto di ogni modalita", Carriera.conti("deathmatch") == {giocate = 2, vinte = 1, perse = 1, pari = 0, uccisioni = 4} and Carriera.conti("zombie") == {giocate = 2, vinte = 0, perse = 1, pari = 1, uccisioni = 940}); ok("e quello di tutte", Carriera.conti() == {giocate = 4, vinte = 1, perse = 2, pari = 1, uccisioni = 944})
	var x := Carriera.xp(); d = Carriera.registra("Cooperativa", 1, 0, "stanza 1"); ok("online: la stessa partita non si conta due volte", not d.is_empty() and Carriera.registra("Cooperativa", 1, 0, "stanza 1").is_empty() and Carriera.xp() == x + d.xp and not Carriera.registra("Cooperativa", 1, 0, "stanza 2").is_empty())
	ok("livelli e soglie tornano", range(1, 60).all(func(l: int) -> bool: return Carriera.livello_con(Carriera.soglia(l)) == l and Carriera.livello_con(Carriera.soglia(l + 1) - 1) == l and Carriera.barra(Carriera.soglia(l) + 7) == {livello = l, fatti = 7, servono = Carriera.costo(l)}))
	# il ritmo chiesto da Luca: circa 25 partite medie, le prime un livello a partita
	seed(7); var quante := []; var primi := []
	for g in 60:
		via(); var n := 0
		while not Carriera.chiuse().is_empty():
			n += 1; Carriera.registra(["DeathMatch", "DeathMatch", "Incursione", "Sopravvivenza zombie"][randi() % 4], 1 if randf() < 0.5 else -1, randi_range(2, 6))
			if n == 6: primi.append(Carriera.livello())
		quante.append(n)
	quante.sort(); ok("tutto aperto in %d partite, da %d a %d; dopo 6 partite almeno al livello %d" % [quante[30], quante[0], quante[-1], primi.min()], quante[30] >= 22 and quante[30] <= 28 and primi.min() >= 6)
	via()


func _file() -> void:
	# chi ha giocato quando si contavano le vittorie
	for v in [0, 1, 4, 9, 30]:
		via(); scrivi("", "[carriera]\n\nvittorie=%d\nnuove=[\"grillo\"]\n" % v); var gia := []; for r: Array in Carriera.VECCHIE.slice(0, v): gia.append_array(r)
		ok("con %d vittorie di prima: livello %d, niente si richiude" % [v, Carriera.livello()], gia.all(func(n: String) -> bool: return Carriera.aperta(n)) and Carriera.conti().vinte == v and Carriera.nuove() == ["grillo"] and Carriera.aperta("soppressione") == (v > 0))
		Carriera.registra("DeathMatch", -1, 0); ok("  e resta cosi anche dopo una partita", gia.all(func(n: String) -> bool: return Carriera.aperta(n)) and Carriera.conti().vinte == v and Carriera.conti().giocate == v + 1)
	via(); scrivi("", "[carriera]\n\nvittorie=1\n"); Carriera.metti_xp(Carriera.soglia(3) - 1); ok("cio che era gia aperto non si annuncia di nuovo", Carriera.registra("DeathMatch", -1, 0).cose.is_empty())
	# file rovinati
	via(); Carriera.metti_xp(900); Carriera.metti_xp(1000); scrivi("", "[carriera\nxp=="); ok("file rovinato: si riparte dalla copia di prima", Carriera.xp() == 900); Carriera.registra("DeathMatch", -1, 0); ok("e si continua a salvare", Carriera.xp() == 1100)
	DirAccess.rename_absolute(ProjectSettings.globalize_path(Carriera.file), ProjectSettings.globalize_path(Carriera.file + ".nuovo")); ok("chiuso mentre salvava: niente perso", Carriera.xp() == 1100)
	via(); scrivi("", "[carriera]\n\nxp=\"tanti\"\nnuove=[\"bazooka\", 3, \"grillo\"]\ngia=7\n[deathmatch]\ngiocate=-4\n"); ok("numeri senza senso: da zero, senza errori", Carriera.xp() == 0 and Carriera.nuove() == ["grillo"] and Carriera.conti().giocate == 0); via()


func _interruttore() -> void:
	Carriera.metti_xp(150); var prima := FileAccess.get_file_as_string(Carriera.file); Sviluppatori.imposta("sblocca", true)
	ok("TUTTO SBLOCCATO: mosse e armi aperte", Carriera.sbloccate().size() == Carriera.MOSSE.size() and Carriera.chiuse().is_empty() and Carriera.trovabili() == Carriera.armi())
	ok("XP, livello e file come prima", Carriera.xp() == 150 and Carriera.livello() == 2 and FileAccess.get_file_as_string(Carriera.file) == prima); Carriera.registra("Estrazione", -1, 0); ok("e intanto gli XP salgono", Carriera.xp() == 350)
	Sviluppatori.imposta("sblocca", false); ok("spento: si torna al proprio livello", Carriera.sbloccate().keys() == ["guardia", "soppressione"] and Carriera.chiuse().size() == Carriera.armi().size()); via()


func _schermo() -> void:
	Carriera.metti_xp(Carriera.soglia(9) + 90); for m: String in ["DeathMatch", "Sopravvivenza zombie", "Incursione"]: Carriera.registra(m, 1 if m != "Incursione" else -1, 7)
	var menu: Node = load("res://interfaccia/menu.tscn").instantiate(); root.add_child(menu); await process_frame; await process_frame
	var l: TargaLivello = menu.livello; ok("la targa nel menu: %s" % [l._b], l.visible and l._b.livello == Carriera.livello() and not l.get_global_rect().intersects(menu.targa.btn.get_global_rect())); await snap("menu")
	l.pressed.emit(); await process_frame; var p: SchermataProgressi = menu.progressi; ok("un clic apre PROGRESSI coi conti giusti", p.visible and p._dati.tutti.giocate == 3 and p._dati.tutti.uccisioni == 21); for i in 20: await process_frame
	await snap("progressi"); var e := InputEventKey.new(); e.keycode = KEY_ESCAPE; e.pressed = true; p._input(e); ok("Esc chiude", not p.visible)
	menu._show_sviluppatori(); await process_frame; var s: Sviluppatori = menu.panel_body.find_children("*", "Sviluppatori", true, false)[0]; s.interruttori.sblocca.button_pressed = true; ok("l'interruttore si accende dal menu e la targa se ne accorge", Carriera.chiuse().is_empty() and l._poi.is_empty()); await snap("sviluppatori")
	s.interruttori.sblocca.button_pressed = false; menu.queue_free(); await process_frame; via()


## Ogni scena vera, finita di colpo: conta una volta sola, nella sua modalita.
func _modalita() -> void:
	var a := OS.get_cmdline_user_args()
	for id: String in SCENE:
		if a.size() > 1 and not id in a: continue
		via(); var g: Node = load("res://partita/%s.tscn" % SCENE[id]).instantiate(); root.add_child(g); await process_frame; g.start(true); await process_frame; await process_frame
		for vinta: bool in [true, false]:
			if id == "estrazione":
				if not vinta: g.start(true); await process_frame
				g.battle.units[0].uscito = vinta
			g.game += 1; g.battle.is_over = true; g.battle.winner = 0 if vinta else 1
			if id == "incursione": g.vinte.assign([Incursione.VITTORIE - 1, 0] if vinta else [0, Incursione.VITTORIE - 1])
			g._finish(); await process_frame; var c := Carriera.conti(id)
			ok("%s %s: %s" % [id, "vinta" if vinta else "persa", c], c.giocate == (1 if vinta else 2) and c.vinte == 1 and c.perse == (0 if vinta else 1) and Carriera.conti().giocate == c.giocate)
			ok("  con la barra degli XP", g.cover_box.get_children().any(func(n: Node) -> bool: return n is BarraXp and not n.is_queued_for_deletion()))
			if vinta: RenderingServer.render_loop_enabled = out == ""; await create_timer(6.0 if out != "" else 0.1).timeout; g.sblocco.visible = false; RenderingServer.render_loop_enabled = true; await snap("fine_" + id)
			if vinta and id != "estrazione": g._da_dire.clear(); g.sblocco.visible = false; g.start(true); await process_frame; await process_frame
		g.queue_free(); await process_frame
