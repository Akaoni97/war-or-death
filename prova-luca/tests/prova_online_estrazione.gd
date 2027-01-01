extends "res://tests/prova_online_due.gd"
## L'Estrazione e il Bottino in due online, Uffici e Banca, con due copie vere del gioco: la missione di chi ospita, ognuno si veste dal suo armadio, si parte insieme, il quinto lo muove chi ospita, chi rientra si ritrova allo stesso punto e la roba torna a chi l'ha messa addosso.
const STORIE := {estrazione = "tesserino", banca = "banca"}
const GIOCO := {estrazione = "estrazione", banca = "bottino"}
const QUANTE := {estrazione = 400, banca = 60}     # agli Uffici fino in fondo, in Banca un pezzo
const DIVISI := [1, 0, 0, 1, 9]     # Anna (0, ospita) veste 1, 2 e quello del computer; Bruno 0 e 3
var quinto := 0; var guida: CpuTattica; var partito := {}


func _run() -> void:
	var a := OS.get_cmdline_user_args(); Impostazioni.percorso = "user://prova_online_estr_%d.cfg" % OS.get_process_id(); Sorteggio.attivo = false; await process_frame; seed(7 + a.size())
	rete = root.get_node("ReteOnline"); rete.usa_websocket_prova = true; rete.relay_url = ""; rete.rifiuto.connect(func(m: String) -> void: rifiutate.append(m)); rete.desync.connect(func(s: int) -> void: separate.append(s))
	if a.size() == 2: await ospite(a[0], a[1]); butta(); quit(); return
	for modo: String in (STORIE.keys() if a.is_empty() else [a[0]]): await insieme(modo)
	butta(); print("ERRORI %d" % bad); quit(bad)


func butta() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Impostazioni.percorso)); _vuota()
func _vuota() -> void:
	if DirAccess.dir_exists_absolute(Armadio.cartella) and "prova_onl" in Armadio.cartella:
		for f in DirAccess.get_files_at(Armadio.cartella): DirAccess.remove_absolute(Armadio.cartella + f)
		DirAccess.remove_absolute(Armadio.cartella)


## Un armadio nuovo: ognuno dei cinque ha addosso la stessa arma, diversa per i due giocatori.
func casa(modo: String) -> Armadio: return Covo.entra() if modo == "banca" else Armadio.apri()
func armadio(chi: String, arma: String) -> void:
	_vuota(); Armadio.cartella = "user://prova_onl_%s_%d/" % [chi, OS.get_process_id()]; DirAccess.make_dir_recursive_absolute(Armadio.cartella)
	var a := Armadio.apri(); for i in 5: a.posti[i].arma = arma
	a.salva()
	var c := Covo.entra(); c.colpi = {negozietto = 1, supercolpo = 1}; c.livelli.assign([{vita = 2}, {vita = 1, passo = 1}, {}, {mira = 3}, {}] as Array[Dictionary])   # potenziamenti diversi da quelli che non veste lui: contano solo i suoi
	for i in 5: c.posti[i].arma = arma
	c.salva()


func scena(modo: String) -> void:
	root.get_node("Musica").vai_online(); await aspetta(func() -> bool: return current_scene != null and current_scene.is_node_ready()); g = current_scene
	if g.scene_file_path.get_file().get_basename() != "partita_" + modo: ok("   si apre la mappa della missione: " + g.scene_file_path, false)


func insieme(modo: String) -> void:
	rifiutate.clear(); separate.clear(); tipi = {}; quinto = 0; armadio("anna", "mulo"); var file := ProjectSettings.globalize_path("user://prova_online_estr_%s_%d.txt" % [modo, OS.get_process_id()])
	for k in 20: if rete.crea_stanza("coop", "Anna", {"gioco": GIOCO[modo], "storia": STORIE[modo]}, randi_range(20000, 45000), "127.0.0.1") == OK: break
	var w := FileAccess.open(file, FileAccess.WRITE); w.store_string(rete.codice_invito); w.close()
	var altro := OS.create_process(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "-s", "res://tests/prova_online_estrazione.gd", "--", modo, file])
	var insieme_si := await aspetta(func() -> bool: return rete.connesso and rete.puo_avviare()); ok(modo + ": le due copie si collegano", insieme_si)
	if not insieme_si: OS.kill(altro); rete.chiudi(); return
	var ruoli := range(5)
	rete.avvia_partita({"modo": "coop", "gioco": GIOCO[modo], "storia": STORIE[modo], "mappa": "magazzino", "seme": 4243, "primo": 1, "squadre": [ruoli, ruoli], "armi": [[], []], "avversario": "swat", "sbloccate": [], "trovabili": [], "divisi": DIVISI, "versione": Carte.VERSIONE})
	await gioca(modo); var seq: int = g._online_seq_fatta; var stato: int = g._online_hash(); var snap: Dictionary = rete.snapshot(); await aspetta(func() -> bool: return FileAccess.file_exists(file + ".esito"), 25.0); await create_timer(0.2).timeout
	var e: Variant = str_to_var(FileAccess.get_file_as_string(file + ".esito")); var di_la: Dictionary = e if e is Dictionary else {}; await aspetta(func() -> bool: return rete._hash_host.has(di_la.get("seq", 0)), 10.0)
	ok("%s: %d mosse, round %d, il quinto %d, usciti %d, qui %s, la %s" % [modo, seq, g.battle.round_number, quinto, g._es().usciti().size(), tipi, di_la.get("tipi")], (seq >= QUANTE[modo] or g.battle.is_over) and not tipi.is_empty() and not di_la.get("tipi", {}).is_empty())
	ok("   ognuno ha vestito i suoi %s %s" % [partito, di_la.get("partito")], partito == {armi = ["calabrone", "mulo", "mulo", "calabrone", "mulo"], partiti = [1, 2, 4], resta = 2} and di_la.get("partito") == {armi = ["calabrone", "mulo", "mulo", "calabrone", "mulo"], partiti = [0, 3], resta = 3})
	ok("   il quinto lo muove il computer di chi ospita", quinto > 0)
	ok("   nessuna rifiutata, stesso stato %s %s" % [rifiutate, di_la.get("rifiutate")], rifiutate.is_empty() and di_la.get("rifiutate", ["?"]).is_empty() and rete._hash_host.get(di_la.get("seq", 0)) == di_la.get("stato"))
	ok("   mai separati %s" % str(separate), separate.is_empty() and di_la.get("rifatte") == 0)
	if modo == "banca": ok("   ognuno coi potenziamenti di chi lo veste", g.battle.units.slice(0, 5).map(func(u: UnitaEstrazione) -> Dictionary: return u.doti) == [{vita = 2}, {vita = 1, passo = 1}, {}, {mira = 15}, {}])
	if g.battle.is_over: var a := casa(modo); ok("   finita: tornano a casa solo quelli vestiti da qui", a.fuori.is_empty() and a.conti.usciti + a.conti.caduti == 3)
	if altro > 0 and OS.is_process_running(altro): OS.kill(altro)
	unload_current_scene(); rete.chiudi(); await process_frame; await process_frame; armadio("rientro", "calabrone")
	# rientra prima di partire, col suo vestito gia mandato: aspetta l'altro
	var prima := snap.duplicate(true); prima.registro = snap.registro.filter(func(r: Dictionary) -> bool: return r.seq <= 1); await rientra(prima, modo)
	await aspetta(func() -> bool: return g._online_seq_fatta >= 1, 10.0); await create_timer(0.2).timeout; ok("   chi rientra mentre ci si veste ritrova il Comando", g.preparazione.visible and not g._in_campo and g.busy)
	var via := g; root.remove_child(via); via.free(); rete.chiudi(); await process_frame
	await rientra(snap, modo); await aspetta(func() -> bool: return g._online_seq_fatta >= seq, 30.0); await create_timer(0.2).timeout
	ok("   chi rientra si ritrova allo stesso punto %d/%d" % [g._online_seq_fatta, seq], g._online_seq_fatta == seq and g._online_hash() == stato and not g.preparazione.visible)
	ok("   e vede ognuno al suo posto, senza chi e uscito", g.battle.living(0).all(func(u: Unit) -> bool: return g.pieces[u.id].cell == u.cell and g.pieces[u.id].visible) and g._es().usciti().all(func(u: Unit) -> bool: return not g.pieces[u.id].visible))
	via = g; root.remove_child(via); via.free(); rete.ultimo_snapshot = {}; rete.chiudi(); await process_frame; DirAccess.remove_absolute(file); DirAccess.remove_absolute(file + ".esito")


func rientra(snap: Dictionary, modo: String) -> void:
	rete.attivo = true; rete.avviata = true; rete.host = true; rete.connesso = true; rete.modo = "coop"; rete.giocatore = 1; rete.nomi.assign(["Anna", "Bruno"]); rete.config = snap.config; rete.ultimo_seq = 0; rete.registro = []; rete._rpc_snapshot(snap); await scena(modo)


func ospite(modo: String, file: String) -> void:
	armadio("bruno", "calabrone"); rete.unisci(FileAccess.get_file_as_string(file), "Bruno"); if not await aspetta(func() -> bool: return rete.connesso): return
	rete.imposta_pronto(true); if not await aspetta(func() -> bool: return rete.avviata): return
	await gioca(modo); var w := FileAccess.open(file + ".tmp", FileAccess.WRITE); w.store_string(var_to_str({"tipi": tipi, "rifiutate": rifiutate, "seq": g._online_seq_fatta, "stato": g._online_hash(), "rifatte": rete.rifatte, "partito": partito})); w.close(); DirAccess.rename_absolute(file + ".tmp", file + ".esito")
	await create_timer(2.0).timeout


func gioca(modo: String) -> void:
	Engine.time_scale = 20.0; await scena(modo); var fine := Time.get_ticks_msec() + 70000; var bot_uffici := BotEstrazione.new(false, false); var bot_banca := BotBanca.new("tutti"); guida = bot_banca if modo == "banca" else bot_uffici
	if not await aspetta(func() -> bool: return g.preparazione.visible and g.preparazione.inizia.visible, 10.0): ok("   si apre il Comando", false)
	var c: PreparazioneEstrazione = g.preparazione; var altrui: int = 0 if rete.host else 1
	c._scegli(altrui); c._togli(altrui, 0); c._storia(0); if c.scelto == altrui or c.storia.id != STORIE[modo]: rifiutate.append("al Comando si tocca quello dell'altro")
	c.inizia.pressed.emit()
	if not await aspetta(func() -> bool: return g._in_campo and not g.busy, 30.0): rifiutate.append("non si parte")
	var a := casa(modo); partito = {armi = g.battle.units.slice(0, 5).map(func(u: UnitaEstrazione) -> String: return g._portato[u.id].arma), partiti = a.partiti, resta = a.armi.get("mulo" if rete.host else "calabrone", 0)}
	while Time.get_ticks_msec() < fine:
		await process_frame
		if g._online_in_corso: if g.tocca == 9 and g.battle.current_team == 0 and rete.host: quinto += 1
		if g.battle.is_over: break
		if g._online_in_corso or g.battle.current_team != 0: continue
		if g._online_seq_fatta >= QUANTE[modo] and g.tocca != 9: break
		if g.busy or not g._my_turn(): continue
		var suoi: Array = g.liberi(g.tocca); if suoi.is_empty() and g.in_campo < 0: continue
		var prima: int = g._online_seq_fatta; var u: Unit = g.battle.get_unit(g.in_campo) if g.in_campo >= 0 and (suoi.is_empty() or g.battle.get_unit(g.in_campo).ap > 0) else suoi[randi() % suoi.size()]; g._select(u.id); var x: Dictionary = guida._pensa(g.battle, u) if u.ap > 0 else {}   # a azioni finite il turno resta suo finche non lo chiude
		if x.is_empty(): g.end_turn()
		else: tipi[x.type] = tipi.get(x.type, 0) + 1; g._act(x)
		await aspetta(func() -> bool: return g._online_seq_fatta > prima and not g._online_in_corso, 8.0)
	await aspetta(func() -> bool: return not g._online_in_corso, 10.0); Engine.time_scale = 1.0
