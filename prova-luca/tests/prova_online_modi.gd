extends "res://tests/prova_online_due.gd"
## Online in due nelle altre modalita: Sopravvivenza zombie, Difendi o Muori e Incursione. Due copie vere del gioco, come prova_online_due.gd.
## I morti li muove ogni computer da se: qui si vede che restano uguali. Il quinto operatore lo muove chi ospita. Chi rientra si ritrova allo stesso punto.
const MODI := ["zombie", "difendi", "incursione"]
const QUANTE := {zombie = 70, difendi = 60, incursione = 90}
const SCENE := {zombie = "partita_zombie", difendi = "partita_difendi", incursione = "partita_incursione"}
var quinto := 0; var manche := 0


func _run() -> void:
	var a := OS.get_cmdline_user_args(); Impostazioni.percorso = "user://prova_online_modi_%d.cfg" % OS.get_process_id(); Sorteggio.attivo = false; await process_frame; seed(7 + a.size())
	rete = root.get_node("ReteOnline"); rete.usa_websocket_prova = true; rete.relay_url = ""; rete.rifiuto.connect(func(m: String) -> void: if not (is_instance_valid(g) and g.get("_posando")): rifiutate.append(m))   # di giorno si costruisce insieme: il compagno puo fare prima
	rete.desync.connect(func(s: int) -> void: separate.append(s))
	if a.size() == 2: await ospite(a[0], a[1]); DirAccess.remove_absolute(ProjectSettings.globalize_path(Impostazioni.percorso)); quit(); return
	for modo in (MODI if a.is_empty() else [a[0]]): await insieme(modo)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Impostazioni.percorso)); print("ERRORI %d" % bad); quit(bad)


func scena(modo: String) -> void:
	root.get_node("Musica").vai_online(); await aspetta(func() -> bool: return current_scene != null and current_scene.is_node_ready()); g = current_scene
	if g.scene_file_path.get_file().get_basename() != SCENE[modo]: ok("   si apre la modalita giusta: " + g.scene_file_path, false)


func insieme(modo: String) -> void:
	rifiutate.clear(); separate.clear(); tipi = {}; quinto = 0; manche = 0; var file := ProjectSettings.globalize_path("user://prova_online_modi_%s_%d.txt" % [modo, OS.get_process_id()])
	for k in 20: if rete.crea_stanza("coop", "Anna", {"gioco": modo}, randi_range(20000, 45000), "127.0.0.1") == OK: break
	var w := FileAccess.open(file, FileAccess.WRITE); w.store_string(rete.codice_invito); w.close()
	var altro := OS.create_process(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "-s", "res://tests/prova_online_modi.gd", "--", modo, file])
	var insieme_si := await aspetta(func() -> bool: return rete.connesso and rete.puo_avviare()); ok(modo + ": le due copie si collegano", insieme_si)
	if not insieme_si: OS.kill(altro); rete.chiudi(); return
	var R := Unit.Role; var n := 4 if modo == "incursione" else 5; var squadre := [[R.HANDLER, R.GRENADIER, R.MEDIC, R.COMMANDER, R.HEAVY].slice(0, n), [R.ASSAULT, R.GRENADIER, R.SHADOW, R.SNIPER, R.MEDIC].slice(0, n)]
	rete.avvia_partita({"modo": "coop", "gioco": modo, "mappa": "magazzino", "seme": 4243, "primo": 1, "squadre": squadre, "armi": [[], []], "avversario": "swat", "sbloccate": ["guardia"], "trovabili": ["istrice"], "divisi": [1, 0, 0, 1, 2].slice(0, n), "versione": Carte.VERSIONE})
	await gioca(modo); var seq: int = g._online_seq_fatta; var stato: int = g._online_hash(); var snap: Dictionary = rete.snapshot(); await aspetta(func() -> bool: return FileAccess.file_exists(file + ".esito"), 25.0); await create_timer(0.2).timeout
	var e: Variant = str_to_var(FileAccess.get_file_as_string(file + ".esito")); var di_la: Dictionary = e if e is Dictionary else {}; await aspetta(func() -> bool: return rete._hash_host.has(di_la.get("seq", 0)), 10.0)
	ok("%s: %d mosse, round %d, manche %d, il quinto %d, qui %s, la %s" % [modo, seq, g.battle.round_number, manche, quinto, tipi, di_la.get("tipi")], (seq >= QUANTE[modo] or g.battle.is_over) and not tipi.is_empty() and not di_la.get("tipi", {}).is_empty())
	ok("   il quinto lo muove il computer di chi ospita" if n == 5 else "   in quattro nessun quinto", quinto > 0 if n == 5 else quinto == 0)
	ok("   nessuna rifiutata, stesso stato %s %s" % [rifiutate, di_la.get("rifiutate")], rifiutate.is_empty() and di_la.get("rifiutate", ["?"]).is_empty() and rete._hash_host.get(di_la.get("seq", 0)) == di_la.get("stato"))
	ok("   mai separati %s" % str(separate), separate.is_empty() and di_la.get("rifatte") == 0)
	if altro > 0 and OS.is_process_running(altro): OS.kill(altro)
	unload_current_scene(); rete.chiudi(); await process_frame; await process_frame
	rete.attivo = true; rete.avviata = true; rete.host = true; rete.connesso = true; rete.modo = "coop"; rete.giocatore = 1; rete.nomi.assign(["Anna", "Bruno"]); rete.config = snap.config; rete.ultimo_seq = 0; rete.registro = []; rete._rpc_snapshot(snap); await scena(modo)
	await aspetta(func() -> bool: return g._online_seq_fatta >= seq, 30.0); await create_timer(0.2).timeout; ok("   chi rientra si ritrova allo stesso punto", g._online_seq_fatta == seq and g._online_hash() == stato)
	ok("   e vede ognuno al suo posto", g.battle.living(0).all(func(u: Unit) -> bool: return g.pieces[u.id].cell == u.cell and g.pieces[u.id].hp == u.hp and g.pieces[u.id].visible))
	var via := g; root.remove_child(via); via.free(); rete.ultimo_snapshot = {}; rete.chiudi(); await process_frame; DirAccess.remove_absolute(file); DirAccess.remove_absolute(file + ".esito")


func ospite(modo: String, file: String) -> void:
	rete.unisci(FileAccess.get_file_as_string(file), "Bruno"); if not await aspetta(func() -> bool: return rete.connesso): return
	rete.imposta_pronto(true); if not await aspetta(func() -> bool: return rete.avviata): return
	await gioca(modo); var w := FileAccess.open(file + ".tmp", FileAccess.WRITE); w.store_string(var_to_str({"tipi": tipi, "rifiutate": rifiutate, "seq": g._online_seq_fatta, "stato": g._online_hash(), "rifatte": rete.rifatte})); w.close(); DirAccess.rename_absolute(file + ".tmp", file + ".esito")
	await create_timer(2.0).timeout


## Come prova_online_due, ma con le mosse di chi comanda il suo operatore, che ogni tanto passa all'altro suo a meta. Ci si ferma quando tocca a uno dei due: il quinto non deve restare a meta.
func gioca(modo: String) -> void:
	Engine.time_scale = 20.0; await scena(modo); var fine := Time.get_ticks_msec() + 70000; var costruite := 0
	while Time.get_ticks_msec() < fine:
		await process_frame
		if not is_instance_valid(g) or g != current_scene: g = null; await aspetta(func() -> bool: return current_scene != null and current_scene.is_node_ready()); g = current_scene; continue
		if g._online_in_corso: if g.tocca == 2 and g.battle.current_team == 0 and rete.host: quinto += 1
		if g._online_in_corso or g.battle.current_team != 0 and not g.battle.is_over: continue
		if g.battle.is_over:
			if modo != "incursione" or g.vinte.max() >= Incursione.VITTORIE: break
			if rete.host and g.cartello.visible: manche += 1; var ora: int = g._online_seq_fatta; g.cartello.visible = false; g.cartello.avanti.emit(); await aspetta(func() -> bool: return g._online_seq_fatta > ora, 6.0)
			continue
		if g._online_seq_fatta >= QUANTE[modo] and (not g._a_ruota() or g.tocca != 2): break
		if g.busy or not g._my_turn(): continue
		var prima: int = g._online_seq_fatta; var scena_di_ora := g.get_instance_id(); var x := {}
		if not g._a_ruota():   # di giorno: una difesa a testa, poi chi ospita dice PRONTI
			if costruite <= g.battle.round_number and not g.battle.dove_difesa(Difendi.Difesa.SACCHI).is_empty(): costruite = g.battle.round_number + 1; x = {type = "difesa", unit = g.battle.living(0)[0].id, quale = Difendi.Difesa.SACCHI, to = g.battle.dove_difesa(Difendi.Difesa.SACCHI)[3 if rete.host else 9]}
			elif not rete.host or g._online_seq_fatta < 2: continue
			else: g._pronti()
		else:
			var suoi: Array = g.liberi(g.tocca); if suoi.is_empty() and g.in_campo < 0: continue
			var u: Unit = g.battle.get_unit(g.in_campo) if g.in_campo >= 0 and (suoi.is_empty() or randf() < 0.6) else suoi[randi() % suoi.size()]; g._select(u.id); x = g._mossa_bot(u)
			if x.is_empty(): g.end_turn()
		if not x.is_empty(): tipi[x.type] = tipi.get(x.type, 0) + 1; g._act(x)
		await aspetta(func() -> bool: return current_scene == null or current_scene.get_instance_id() != scena_di_ora or current_scene._online_seq_fatta > prima and not current_scene._online_in_corso, 8.0)
	await aspetta(func() -> bool: return not g._online_in_corso, 10.0); Engine.time_scale = 1.0
