extends SceneTree
## Online per davvero: due copie del gioco, questa ospita e l'altra la lancia lei. Giocano insieme DeathMatch e cooperativa, ognuna col suo giocatore finto:
## nessuna mossa rifiutata, i due computer sempre d'accordo, e chi rientra rigioca il registro e si ritrova allo stesso punto.
## In DeathMatch l'altra copia carica la mappa in ritardo, quando qui si e gia mosso. In cooperativa le si guasta lo stato a meta: deve accorgersene e rimettersi pari.
## Strada diretta su 127.0.0.1: internet vero resta da provare da due case diverse.
const MOSSE := 60
var g: Node; var rete: Node; var bad := 0; var rifiutate := PackedStringArray(); var separate := PackedInt32Array(); var tipi := {}; var salti := 0; var guasta := false
func ok(n: String, v: bool) -> void:
	print("OK      " if v else "ERRORE  ", n)
	if not v: bad += 1
func _init() -> void: _run()
func aspetta(c: Callable, s := 60.0) -> bool:
	var fine := Time.get_ticks_msec() + int(s * 1000)
	while not c.call():
		if Time.get_ticks_msec() > fine: return false
		await process_frame
	return true
func _run() -> void:
	var a := OS.get_cmdline_user_args(); Impostazioni.percorso = "user://prova_online_due_%d.cfg" % OS.get_process_id(); Sorteggio.attivo = false; await process_frame; seed(3 + a.size())
	rete = root.get_node("ReteOnline"); rete.usa_websocket_prova = true; rete.relay_url = ""; rete.rifiuto.connect(func(m: String) -> void: rifiutate.append(m)); rete.desync.connect(func(s: int) -> void: separate.append(s))
	if a.size() == 2: await ospite(a[0], a[1]); DirAccess.remove_absolute(ProjectSettings.globalize_path(Impostazioni.percorso)); quit(); return
	comandi()
	for modo in ["deathmatch", "coop"]: await insieme(modo)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Impostazioni.percorso)); print("ERRORI %d" % bad); quit(bad)


## Tutto quello che la partita e il computer sanno chiedere deve passare anche online.
func comandi() -> void:
	var r := RegEx.create_from_string("\\btype = \"(\\w+)\""); var mancano := {}; var s: Script = load("res://partita/partita_coop.gd"); var testi: Array[String] = []
	while s != null: testi.append(s.source_code); s = s.get_base_script()
	for f in DirAccess.get_files_at("res://carte"): if f.begins_with("cpu_") and f.ends_with(".gd") and not ["compagno", "zombie", "incursione", "orda", "ondate", "superstite", "razze", "infezione", "difendi", "scorta", "colosso"].any(func(z: String) -> bool: return z in f): testi.append((load("res://carte/" + f) as Script).source_code)
	for t in testi: for m in r.search_all(t): if m.get_string(1) not in load("res://partita/partita.gd").ONLINE_AZIONI: mancano[m.get_string(1)] = true
	for m in r.search_all((load("res://carte/cpu_scorta.gd") as Script).source_code): if m.get_string(1) not in load("res://partita/partita.gd").ONLINE_AZIONI + ["estrai"]: mancano[m.get_string(1)] = true   # il quinto dell'Estrazione: "estrai" lo aggiunge partita_spedizione.gd
	ok("online passano tutti i comandi %s" % str(mancano.keys()), mancano.is_empty() and testi.size() > 20)
	# lo stesso per i morti: quello che sanno chiedere le loro schermate e il quinto operatore. La presa era rimasta fuori (v0.151)
	var notte: Node = load("res://partita/partita_zombie.tscn").instantiate(); var passano: Array = notte._online_azioni() + notte._online_liberi(); s = notte.get_script(); testi.clear(); mancano.clear()
	while s != null: testi.append(s.source_code); s = s.get_base_script()
	for f in ["superstite", "compagno", "soccorso", "verso"]: testi.append((load("res://carte/cpu_%s.gd" % f) as Script).source_code)
	for t in testi: for m in r.search_all(t): if m.get_string(1) not in passano: mancano[m.get_string(1)] = true
	ok("e contro i morti pure %s" % str(mancano.keys()), mancano.is_empty() and testi.size() > 20); notte.free()


## La strada vera, quella del menu.
func scena(modo: String) -> void:
	root.get_node("Musica").vai_online(); await aspetta(func() -> bool: return current_scene != null and current_scene.is_node_ready()); g = current_scene; ok("   il computer gioca solo in cooperativa", (g.cpu != null) == (modo == "coop"))


func insieme(modo: String) -> void:
	rifiutate.clear(); separate.clear(); tipi = {}; salti = 0; var file := ProjectSettings.globalize_path("user://prova_online_due_%s_%d.txt" % [modo, OS.get_process_id()])
	for k in 20: if rete.crea_stanza(modo, "Anna", {"mappa": "magazzino"}, randi_range(20000, 45000), "127.0.0.1") == OK: break
	var w := FileAccess.open(file, FileAccess.WRITE); w.store_string(rete.codice_invito); w.close()
	var altro := OS.create_process(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "-s", "res://tests/prova_online_due.gd", "--", modo, file])
	var insieme_si := await aspetta(func() -> bool: return rete.connesso and rete.puo_avviare()); ok(modo + ": le due copie si collegano", insieme_si)
	if not insieme_si: OS.kill(altro); rete.chiudi(); return
	var R := Unit.Role; rete.avvia_partita({"modo": modo, "mappa": "magazzino", "seme": 4242, "primo": 0, "squadre": [[R.HANDLER, R.GRENADIER, R.SHADOW, R.COMMANDER, R.MEDIC], [R.ASSAULT, R.GRENADIER, R.SHADOW, R.HANDLER, R.SNIPER]], "armi": [[], []], "avversario": "swat", "sbloccate": [], "trovabili": ["istrice", "grillo", "muflone", "calabrone", "raganella"]})
	await gioca(modo); var seq: int = g._online_seq_fatta; var stato: int = g._online_hash(); var snap: Dictionary = rete.snapshot(); await aspetta(func() -> bool: return FileAccess.file_exists(file + ".esito"), 20.0); await create_timer(0.2).timeout
	var e: Variant = str_to_var(FileAccess.get_file_as_string(file + ".esito")); var di_la: Dictionary = e if e is Dictionary else {}; await aspetta(func() -> bool: return rete._hash_host.has(di_la.get("seq", 0)), 10.0)
	ok("%s: %d mosse, round %d, tocca a tutti e due (qui %s, la %s)" % [modo, seq, g.battle.round_number, tipi, di_la.get("tipi")], seq >= MOSSE and g.battle.round_number > 1 and not tipi.is_empty() and not di_la.get("tipi", {}).is_empty())
	ok("   nessuna rifiutata, stesso stato %s %s" % [rifiutate, di_la.get("rifiutate")], rifiutate.is_empty() and di_la.get("rifiutate", ["?"]).is_empty() and rete._hash_host.get(di_la.get("seq", 0)) == di_la.get("stato"))
	if modo == "coop": ok("   guastata di la, se ne accorge e si rimette pari una volta sola %s" % str(separate), not separate.is_empty() and di_la.get("rifatte") == 1)
	else: ok("   mai separati, anche se di la la mappa si carica dopo %s" % str(separate), separate.is_empty() and di_la.get("rifatte") == 0); ok("   dopo una mossa resta scelto lo stesso soldato", salti == 0 and di_la.get("salti") == 0)
	if altro > 0 and OS.is_process_running(altro): OS.kill(altro)
	unload_current_scene(); rete.chiudi(); await process_frame; await process_frame
	# rientro: stesse regole, niente da guardare
	rete.attivo = true; rete.avviata = true; rete.host = true; rete.connesso = true; rete.modo = modo; rete.giocatore = 1; rete.nomi.assign(["Anna", "Bruno"]); rete.config = snap.config; rete.ultimo_seq = 0; rete.registro = []; rete._rpc_snapshot(snap); await scena(modo)
	await aspetta(func() -> bool: return g._online_seq_fatta >= seq, 30.0); await create_timer(0.2).timeout; ok("   chi rientra si ritrova allo stesso punto", g._online_seq_fatta == seq and g._online_hash() == stato)
	ok("   con le armi giuste in mano e addosso", g.battle.units.all(func(u: UnitaCarte) -> bool: var p: Pedina = g.pieces[u.id]; return u is UnitaCane or p.arma.nome == u.arma_nome() and (p.addosso.nome if p.addosso != null else "") == g.battle.addosso(u)))
	# chi si rimette pari: le mosse che arrivano prima del cambio di scena le rifa la scena nuova, quella vecchia non dice piu niente
	var vecchia := g; var rifatte: int = rete.rifatte; var separati := snap.merged({"separati": seq + 1}); g._online_snapshot(separati); g._online_fatta(seq + 1); g._online_snapshot(separati)
	ok("   chi si rimette pari lo fa una volta, e la scena vecchia tace", rete.rifatte == rifatte + 1 and not rete._hash_host.has(seq + 1))
	await aspetta(func() -> bool: return current_scene != null and current_scene.is_node_ready() and not is_instance_valid(vecchia), 20.0); g = current_scene; await aspetta(func() -> bool: return g._online_seq_fatta >= seq, 20.0); ok("   e la scena nuova arriva allo stesso punto", g._online_seq_fatta == seq and g._online_hash() == stato)
	# chi cambia scena resta vivo fino a fine fotogramma: da li in poi non deve piu sentire la rete
	var via := g; root.remove_child(via); ok("   chi esce dalla partita non sente piu la rete", [rete.conferma, rete.rifiuto, rete.snapshot_ricevuto, rete.connessione_cambiata].all(func(s: Signal) -> bool: return s.get_connections().all(func(c: Dictionary) -> bool: return c.callable.get_object() != via)))
	rete.conferma.emit(9999, 0, {}); rete.connessione_cambiata.emit(false); via.free(); rete.ultimo_snapshot = {}; rete.chiudi(); await process_frame; DirAccess.remove_absolute(file); DirAccess.remove_absolute(file + ".esito")


func ospite(modo: String, file: String) -> void:
	rete.unisci(FileAccess.get_file_as_string(file), "Bruno"); if not await aspetta(func() -> bool: return rete.connesso): return
	rete.imposta_pronto(true); if not await aspetta(func() -> bool: return rete.avviata): return
	if modo != "coop": await create_timer(2.5).timeout
	guasta = modo == "coop"; await gioca(modo); var w := FileAccess.open(file + ".tmp", FileAccess.WRITE); w.store_string(var_to_str({"tipi": tipi, "rifiutate": rifiutate, "seq": g._online_seq_fatta, "stato": g._online_hash(), "salti": salti, "rifatte": rete.rifatte})); w.close(); DirAccess.rename_absolute(file + ".tmp", file + ".esito"); await create_timer(1.0).timeout


## Un giocatore finto per copia: gioca come il computer, solo quando tocca a lui. Tutti e due si fermano alla stessa mossa.
func gioca(modo: String) -> void:
	Engine.time_scale = 8.0; await scena(modo); await create_timer(1.0).timeout; var fine := Time.get_ticks_msec() + 100000
	while Time.get_ticks_msec() < fine:
		await process_frame
		if not is_instance_valid(g) or g != current_scene: g = null; await aspetta(func() -> bool: return current_scene != null and current_scene.is_node_ready()); g = current_scene; continue   # si e rimessa pari: la scena e nuova
		if g.battle.is_over or g._online_seq_fatta >= MOSSE and (modo != "coop" or g.tocca != 9 or g.battle.current_team != 0): break   # il quinto lo muove chi ospita: non si resta a meta
		if not g._my_turn(): continue
		if guasta and g._online_seq_fatta > 25: guasta = false; g.battle.units[0].dardi += 1
		var b: BattagliaArmi = g.battle; var x: Dictionary = g.crea_cpu(b.current_team).choose(b); var chi: int = x.get("unit", -1)
		if modo == "coop":   # uno alla volta: chi e in campo, o uno dei suoi che non ha ancora agito
			var suoi: Array = g.liberi(g.tocca); var u: Unit = b.get_unit(g.in_campo) if g.in_campo >= 0 else (suoi[randi() % suoi.size()] if not suoi.is_empty() else null)
			if u == null: continue
			g._select(u.id); x = g._mossa_bot(u)
		var prima: int = g._online_seq_fatta; var scena_di_ora := g.get_instance_id(); chi = -1
		if x.is_empty() or x.type == "end_turn": g.end_turn()
		else:
			if g.selected != x.unit: g._select(x.unit)
			chi = x.unit; tipi[x.type] = tipi.get(x.type, 0) + 1; g._act(x)
		await aspetta(func() -> bool: return current_scene == null or current_scene.get_instance_id() != scena_di_ora or current_scene._online_seq_fatta > prima and not current_scene._online_in_corso, 6.0)
		if chi >= 0 and is_instance_valid(g) and g == current_scene and modo != "coop" and g._my_turn() and b.get_unit(chi).ap > 0 and b.get_unit(chi).is_alive() and g.selected != chi: salti += 1
	await aspetta(func() -> bool: return not g._online_in_corso, 10.0); Engine.time_scale = 1.0
