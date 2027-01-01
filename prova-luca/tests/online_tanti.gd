extends SceneTree
## Aiuto per prova_online_tre.gd e prova_online_quattro.gd: tre o quattro copie vere del gioco nella stessa stanza, ognuna col suo giocatore finto. Questa ospita e lancia le altre.
## Non e una prova: non comincia per prova_. Strada diretta su 127.0.0.1.
const SCENE := {"coop": "partita_coop", "zombie": "partita_zombie", "estrazione": "partita_estrazione", "incursione": "partita_incursione", "deathmatch": "partita_coop"}
const NOMI := ["Anna", "Bruno", "Carla", "Dario"]
var MOSSE := 45
var g: Node; var rete: Node; var bad := 0; var rifiutate := PackedStringArray(); var separate := PackedInt32Array(); var mie := 0; var quinti := {}; var io_sono := 0
func ok(n: String, v: bool) -> void:
	print("OK      " if v else "ERRORE  ", n)
	if not v: bad += 1
func aspetta(c: Callable, s := 60.0) -> bool:
	var fine := Time.get_ticks_msec() + int(s * 1000)
	while not c.call():
		if Time.get_ticks_msec() > fine: return false
		await process_frame
	return true


## prove: [[modo, gioco, persone, lati], ...]. Le copie ospiti arrivano qui con [modo, gioco, file, nome].
func tutte(prove: Array) -> void:
	var a := OS.get_cmdline_user_args(); Impostazioni.percorso = "user://prova_online_tanti_%d.cfg" % OS.get_process_id(); Sorteggio.attivo = false; await process_frame; seed(3 + hash(a))
	rete = root.get_node("ReteOnline"); rete.usa_websocket_prova = true; rete.relay_url = ""; rete.rifiuto.connect(func(m: String) -> void: rifiutate.append(m)); rete.desync.connect(func(s: int) -> void: separate.append(s))
	if a.size() == 4: await ospite(a[0], a[1], a[2], a[3])
	else: for p: Array in prove: await insieme(p[0], p[1], p[2], p[3])
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Impostazioni.percorso))
	if a.size() == 4: quit(); return
	print("ERRORI %d" % bad); quit(bad)


func scena(gioco: String) -> void:
	root.get_node("Musica").vai_online(); await aspetta(func() -> bool: return current_scene != null and current_scene.is_node_ready()); g = current_scene
	if g.scene_file_path.get_file().get_basename() != SCENE[gioco]: ok("   si apre la modalita giusta: " + g.scene_file_path, false)


func insieme(modo: String, gioco: String, persone: int, lati: Array) -> void:
	rifiutate.clear(); separate.clear(); mie = 0; quinti = {}; var file := ProjectSettings.globalize_path("user://prova_online_tanti_%s%d_%d.txt" % [gioco, persone, OS.get_process_id()])
	var c := {"gioco": gioco if gioco not in ["coop", "deathmatch"] else "", "mappa": "magazzino", "persone": persone, "lati": lati}; Giocatori.imposta(persone, modo == "deathmatch")
	for k in 20: if rete.crea_stanza(modo, NOMI[0], c, randi_range(20000, 45000), "127.0.0.1") == OK: break
	var w := FileAccess.open(file, FileAccess.WRITE); w.store_string(rete.codice_invito); w.close(); var altri := []
	for i in range(1, persone): altri.append(OS.create_process(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "-s", get_script().resource_path, "--", modo, gioco, file, NOMI[i]]))
	var su := await aspetta(func() -> bool: return rete.connesso and rete.puo_avviare()); ok("%s in %d: tutte le copie nella stanza %s" % [gioco, persone, rete.nomi], su and rete.nomi.size() == persone and not "" in rete.nomi)
	if not su: altri.map(func(p: int) -> void: OS.kill(p)); rete.chiudi(); return
	var R := Unit.Role; var n := Battle.IN_SQUADRA; var squadre := [[R.HANDLER, R.GRENADIER, R.MEDIC, R.COMMANDER, R.HEAVY, R.SCOUT].slice(0, n), [R.ASSAULT, R.GRENADIER, R.SHADOW, R.SNIPER, R.MEDIC, R.ENGINEER].slice(0, n)]
	var chi := Giocatori.solita(n, persone if modo == "coop" else 2)
	rete.avvia_partita(c.merged({"modo": modo, "seme": 4243, "primo": 0, "squadre": squadre, "armi": [[], []], "avversario": "swat", "sbloccate": [], "trovabili": ["istrice"], "divisi": chi, "versione": Carte.VERSIONE, "storia": "tesserino"}, true))
	await gioca(gioco); var seq: int = g._online_seq_fatta; var stato: int = g._online_hash(); var snap: Dictionary = rete.snapshot(); var miei := mie; var di_la := []
	for i in range(1, persone): await aspetta(func() -> bool: return FileAccess.file_exists(file + NOMI[i]), 25.0); var e: Variant = str_to_var(FileAccess.get_file_as_string(file + NOMI[i])); di_la.append(e if e is Dictionary else {})
	await create_timer(0.2).timeout
	ok("   %d mosse, round %d, ognuno le sue: qui %d, di la %s" % [seq, g.battle.round_number, miei, di_la.map(func(e: Dictionary) -> int: return e.get("mie", 0))], (seq >= MOSSE or g.battle.is_over) and miei > 0 and di_la.all(func(e: Dictionary) -> bool: return e.get("mie", 0) > 0))
	ok("   ognuno sa chi e: %s" % str(di_la.map(func(e: Dictionary) -> int: return e.get("io", -1))), range(persone - 1).all(func(i: int) -> bool: return rete.nomi[di_la[i].get("io", 0)] == NOMI[i + 1]))
	ok("   nessuna rifiutata, mai separati %s %s %s" % [rifiutate, separate, di_la.map(func(e: Dictionary) -> Array: return [e.get("rifiutate"), e.get("rifatte")])], rifiutate.is_empty() and separate.is_empty() and di_la.all(func(e: Dictionary) -> bool: return e.get("rifatte") == 0 and e.get("rifiutate").is_empty()))
	ok("   stesso stato per tutti", di_la.all(func(e: Dictionary) -> bool: return rete._hash_host.get(e.get("seq", 0)) == e.get("stato")))
	ok("   i quinti li muove il computer di chi ospita %s" % str(quinti.keys()), quinti.size() == (0 if modo == "coop" and persone == 3 else persone - 2))
	if modo == "deathmatch": ok("   ognuno vede dalla sua squadra", g.viewer == lati[0] and di_la.all(func(e: Dictionary) -> bool: return e.get("vede") == lati[e.io]) and g.cpu == null)
	for p: int in altri: if p > 0 and OS.is_process_running(p): OS.kill(p)
	unload_current_scene(); rete.chiudi(); await process_frame; await process_frame
	# chi rientra rigioca il registro: l'ultimo arrivato
	rete.attivo = true; rete.avviata = true; rete.host = true; rete.connesso = true; rete.modo = modo; rete.giocatore = persone - 1; rete.nomi.assign(snap.config.nomi); rete.quanti = persone; rete.config = snap.config; rete.ultimo_seq = 0; rete.registro = []; rete._rpc_snapshot(snap); await scena(gioco)
	await aspetta(func() -> bool: return g._online_seq_fatta >= seq, 30.0); await create_timer(0.2).timeout; ok("   chi rientra si ritrova allo stesso punto", g._online_seq_fatta == seq and g._online_hash() == stato)
	var via := g; root.remove_child(via); via.free(); rete.ultimo_snapshot = {}; rete.chiudi(); await process_frame; DirAccess.remove_absolute(file)
	for n_ in NOMI: if FileAccess.file_exists(file + n_): DirAccess.remove_absolute(file + n_)


func ospite(_modo: String, gioco: String, file: String, nome: String) -> void:
	rete.unisci(FileAccess.get_file_as_string(file), nome); if not await aspetta(func() -> bool: return rete.connesso): return
	rete.imposta_pronto(true); if not await aspetta(func() -> bool: return rete.avviata): return
	await gioca(gioco); var w := FileAccess.open(file + ".tmp" + nome, FileAccess.WRITE); w.store_string(var_to_str({"mie": mie, "io": rete.giocatore, "vede": g.viewer, "rifiutate": rifiutate, "seq": g._online_seq_fatta, "stato": g._online_hash(), "rifatte": rete.rifatte})); w.close(); DirAccess.rename_absolute(file + ".tmp" + nome, file + nome)
	await create_timer(4.0).timeout


## Un giocatore finto per copia: uno dei suoi alla volta, con la testa del quinto. Ci si ferma quando tocca a una persona.
func gioca(gioco: String) -> void:
	Engine.time_scale = 20.0; await scena(gioco); var fine := Time.get_ticks_msec() + 50000
	if gioco == "estrazione" and await aspetta(func() -> bool: return g.preparazione.visible and g.preparazione.inizia.visible, 10.0): g.preparazione.inizia.pressed.emit(); await aspetta(func() -> bool: return g._in_campo and not g.busy, 30.0)   # si vestono tutti, poi si parte
	while Time.get_ticks_msec() < fine:
		await process_frame
		if not is_instance_valid(g) or g != current_scene: g = null; await aspetta(func() -> bool: return current_scene != null and current_scene.is_node_ready()); g = current_scene; continue
		if g._online_in_corso and g._nostra() and g.tocca == 9 and rete.host: quinti[g.battle.current_team] = 1
		if g._online_in_corso or not g._nostra() and not g.battle.is_over: continue
		if g.battle.is_over or g._online_seq_fatta >= MOSSE and g.tocca != 9: break
		if g.busy or not g._my_turn(): continue
		var prima: int = g._online_seq_fatta; var ora := g.get_instance_id(); var suoi: Array = g.liberi(g.tocca).filter(g._da_fare); var x := {}
		if not suoi.is_empty(): var u: Unit = suoi[randi() % suoi.size()]; g._select(u.id); x = g._mossa_bot(u)
		if x.is_empty(): g.end_turn()
		else: mie += 1; g._act(x)
		await aspetta(func() -> bool: return current_scene == null or current_scene.get_instance_id() != ora or current_scene._online_seq_fatta > prima and not current_scene._online_in_corso, 8.0)
	await aspetta(func() -> bool: return not g._online_in_corso, 10.0); Engine.time_scale = 1.0
