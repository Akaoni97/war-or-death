extends "res://partita/partita_varchi.gd"
## IL GIOCO: chi comincia lo decide l'intercettazione radio. A fine partita si contano XP e statistiche, e salendo di livello si sbloccano mosse e armi.
## Regole e numeri: carte/inizio.gd, interfaccia/carriera.gd.

var sorteggio := Sorteggio.new()
var sblocco := Sblocco.new()
var _da_dire: Array[Dictionary] = []   # appena sbloccate e non ancora mostrate
var _xp := {}                          # quello che ha reso questa partita: Carriera.registra()


func start(vs_cpu: bool) -> void:
	_xp = {}; super(vs_cpu); var g := game; sblocco.visible = false
	for t in 2:
		if _online():
			_b().sbloccate[t] = {}
			for id in _online_config().get("sbloccate", []): _b().sbloccate[t][str(id)] = true
		else:
			_b().sbloccate[t] = Carriera.sbloccate()
	_refresh()
	if _online() and not _prepara_da_se():
		busy = true; _refresh()
		await _comincia(int(_online_config().get("primo", 0)))
		await _online_replay_registro()
		return
	if not Sorteggio.attivo: _si_parte(); return
	busy = true; _refresh(); sorteggio.apri(cpu != null, _parti(), Inizio.spiega(map.nome), Inizio.nota())
	var primo: int = await sorteggio.deciso
	if g == game: await _comincia(primo)


## Chi rifa battaglia e pezzi dopo questo start (zombie, Incursione): online comincia e recupera le mosse da se.
func _prepara_da_se() -> bool: return false


## Come si chiamano le due parti nel sorteggio.
func _parti() -> Array: return ["LA TUA SQUADRA" if cpu != null else "SQUADRA BLU", "IL NEMICO" if cpu != null else "SQUADRA ROSSA"]


func _comincia(primo: int) -> void:
	var g := game; Inizio.applica(_b(), map.nome, primo); busy = false; selected = -1; _show_side(true)
	if _online() and _rete().registro.any(func(v: Dictionary) -> bool: return int(v.seq) > _online_ultima):
		busy = true; _refresh(); return ## rientro: rigioca il registro, niente CPU doppia
	if primo == viewer: _tocca_ora("Cominci tu" if cpu != null else "Comincia il blu"); _select_next(); _si_parte(); _refresh(); return
	busy = true; _refresh()
	if cpu == null:
		if _online(): _avvisa("Comincia " + _nomi_comincia(primo) + Inizio.in_piu(map.nome, 0)); _refresh(); return
		_menu("TURNO " + TEAM[primo], "Passa il mouse all'altro giocatore: niente sbirciate.", false, true); return
	_avvisa("Comincia il nemico" + Inizio.in_piu(map.nome, 0)); _si_parte(); await _aspetta(1.0)
	if _online() and not _rete().host:
		_refresh(); return ## CPU dell'host: arrivano le conferme
	while g == game and not battle.is_over and battle.current_team == cpu.team:
		var a := cpu.choose(battle)
		if _online():
			if a.is_empty(): a = {type = "end_turn"}
			await _online_cpu(a)
		else:
			var ev := _applica(a)
			if not ev.is_empty(): _gesto(a)
			await _play(ev)
		if g != game: return
		await _aspetta(0.12)
	if g != game: return
	busy = false
	if battle.is_over: _finish()
	else: _select_next(); _refresh()


func _nomi_comincia(t: int) -> String: return _rete().nomi[t]   # partita_coppia.gd: a squadre sono piu d'uno


## Il primo turno di chi guarda: e corto (Inizio) e lo dice subito, se no sembra che manchino delle azioni.
func _tocca_ora(t: String) -> void: _avvisa(t + (". " + Inizio.nota() if _b().primo_turno > 0 else ""))


func _play(events: Array[Dictionary]) -> void:
	var g := game; await super(events)
	if g == game and _b() != null and _b().primo_turno > 0 and events.any(func(e: Dictionary) -> bool: return e.type == "turn" and e.round == 1 and e.team == viewer): _tocca_ora("Tocca a te")


func _finish() -> void:
	_registra(1 if battle.winner == viewer else (0 if battle.winner < 0 else -1)); super(); _poi_lo_sblocco()


## Segna la partita finita, prima che si disegni il riepilogo. Uno contro l'altro sullo stesso PC non conta: vincerebbe sempre chi gioca.
func _registra(esito: int) -> void:
	_xp = {}
	if cpu == null and not _online(): return
	_xp = Carriera.registra(modo, esito, _uccisioni(), "%s %d %s" % [modo, _online_seme(), _online_config().get("primo", 0)] if _online() else ""); _da_dire = _xp.get("cose", [] as Array[Dictionary])


func _uccisioni() -> int: return cronaca.squadra(viewer).giu


## La barra degli XP sta fra il riepilogo e i pulsanti.
func _menu(head: String, sub: String, resume := false, swap := false) -> void:
	super(head, sub, resume, swap)
	if _xp.is_empty() or resume or swap or battle == null or not battle.is_over: return
	var b := BarraXp.new(); b.prepara(_xp); cover_box.add_child(b)
	if _fila != null: cover_box.move_child(b, _fila.get_index())


func _poi_lo_sblocco() -> void:
	var g := game
	if _da_dire.is_empty(): return
	await _aspetta(2.4)
	while g == game and _guarda_altro(): await get_tree().process_frame
	if g == game: _mostra_sblocco()


func _mostra_sblocco() -> void:
	if _da_dire.is_empty(): return
	_ag().suona("equipaggiamento"); sblocco.mostra(_da_dire); _da_dire = []


## Chi ha fretta e preme subito un pulsante di fine partita vede prima cosa ha sbloccato, poi va dove voleva.
func _button(t: String, f: Callable) -> void: super(t, _prima_lo_sblocco.bind(f))


func _prima_lo_sblocco(f: Callable) -> void:
	if not _da_dire.is_empty(): _mostra_sblocco(); await sblocco.chiuso
	f.call()


## Prima il riepilogo fino in fondo. E chi ha gia aperto un'altra schermata non se la trova coperta.
func _guarda_altro() -> bool:
	return scelta_squadra.visible or scelta_avversario.visible or impostazioni.visible or cover_box.get_children().any(func(c: Node) -> bool: return (c is Riepilogo or c is BarraXp) and not c.finito())


# --- pulsanti delle mosse ancora chiuse

func _chiusa(id: String) -> bool: return _b() != null and not _b().sbloccate[viewer].has(id)


func _puo_tasto(i: int) -> bool: return super(i) and (i != 0 or _b().puo_guardia(_scelto()))


func _disegna_tasto(i: int) -> void:
	if i == 0 and _chiusa("guardia"): _lucchetto(tasti[0], "GUARDIA", "guardia")
	elif i == 1 and _chiusa("soppressione"): _lucchetto(tasti[1], "SOPPRIMI", "soppressione")
	else: super(i)


func _disegna_reagisci() -> void:
	if _chiusa("reazione"): _lucchetto(reagisci, "REAZIONE", "reazione")
	else: super()


func _spiega_tasto(i: int) -> void:
	if i == 0 and _chiusa("guardia"): _spiega_chiusa("guardia")
	elif i == 1 and _chiusa("soppressione"): _spiega_chiusa("soppressione")
	else: super(i)


func _spiega_reagisci() -> void:
	if _chiusa("reazione"): _spiega_chiusa("reazione")
	else: super()


func _spiega_chiusa(id: String) -> void:
	_ag().ui_hover(); info.visible = true
	info.text = "%s: si sblocca al livello %d. Ogni partita finita dà XP" % [Carriera.mossa(id).nome, Carriera.quando(id)]


func _lucchetto(b: Button, nome: String, id: String) -> void:
	var spento := Color(0.5, 0.52, 0.55); Stile.fascia(b, Rect2(Vector2.ZERO, b.size), Color(0.3, 0.32, 0.35), 12.0)
	Stile.centro(b, Stile.TITOLI, nome, Vector2(b.size.x / 2 + 8, 26), 14, spento); Stile.lucchetto(b, Vector2(b.size.x / 2 - Stile.largo(Stile.TITOLI, nome, 14) / 2 - 5, 23))
	Stile.centro(b, Stile.PIANO, "livello %d" % Carriera.quando(id), Vector2(b.size.x / 2, 45), 12, Color(Stile.ORO, 0.9), 3)


func _build_ui() -> void:
	super(); ui.add_child(PrimoRound.new(self)); ui.add_child(sorteggio); ui.add_child(sblocco)
	sorteggio.suona = func(n: String) -> void: _ag().suona(n)
