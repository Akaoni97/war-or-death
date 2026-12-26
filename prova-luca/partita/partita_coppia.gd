extends "res://partita/partita_carriera.gd"
## IN DUE (Nicholas e Luca, 26/12/2026): due giocatori, una squadra, contro il computer o i morti. In ogni modalita, sullo stesso PC o online.
## Due operatori a uno, due all'altro, il quinto lo guida il computer: chi ha chi si sceglie prima di partire (interfaccia/divisione.gd). Al primo che perde un uomo passa il quinto (eredita.gd).
## A turni interi (Luca, 26/12/2026): il primo muove tutti e due i suoi, poi il secondo i suoi, poi il quinto da solo, e poi tocca al nemico. L'ordine e sempre quello.
## Qui c'e solo di chi e il turno: con in_due spento e come se questo file non ci fosse. Le regole restano quelle di ogni modalita.

const COLORI := [Color(0.42, 0.70, 1.0), Color(0.80, 0.58, 1.0)]
const DEL_COMPUTER := Color(0.72, 0.78, 0.70)
const COMPUTER := 2
const MOSSE_BOT := 8                         # piu di cosi in un turno non ne fa: non deve mai restare fermo a pensare
const TREGUA := 900                          # millesimi
static var divisione_solita := [0, 1, 0, 1, COMPUTER]
var in_due := false                          # lo dice Musica, dal menu
var nomi: Array[String] = ["Giocatore 1", "Giocatore 2"]
var divisi: Array = divisione_solita         # posto in squadra -> 0, 1 o COMPUTER
var tocca: int: get = _chi_tocca             # quale dei due giocatori, o COMPUTER. Si ricava da chi ha gia agito: non puo restare indietro
var in_campo := -1                           # l'ultimo soldato che ha agito e non ha ancora passato: fra i propri si cambia quando si vuole
var fatti := {}                              # soldato -> chi lo ha usato in questo round
var _tocca_detto := []                             # l'ultimo TOCCA A gia scritto: al secondo soldato dello stesso non si ripete
var _tregua := 0                             # fino a quando PASSA non sente: vedi _premo_passa
var _giri := 0                               # quante volte si e passato
var _chiudendo := false
var _lascito := ""                            # il passaggio del quinto, ancora da dire
var _bot: Cpu                                # la testa del quinto operatore
var _annuncio := Label.new()
var _annuncio_tw: Tween


func start(vs_cpu: bool) -> void:
	var m := get_node_or_null("/root/Musica"); if m != null and m.in_due: in_due = true
	if in_due and m != null:
		if m.nomi.size() == 2: nomi = m.nomi
		divisi = _online_config().get("divisi", divisione_solita) if _online() else (m.divisi if m.divisi.size() >= 4 else divisione_solita)
	divisi = divisi.duplicate(); _lascito = ""   # cambia in partita: quella scelta nel menu resta com'e
	in_campo = -1; fatti.clear(); _tocca_detto = []; _bot = null; _chiudendo = false
	super(vs_cpu or in_due)
	if in_due and not busy and not _prepara_da_se(): _tocca_a()


## Adesso ci si alterna? In Difendi o Muori di giorno no: si costruisce insieme.
func _a_ruota() -> bool: return in_due and battle != null and not _giro_fermo()
func _giro_fermo() -> bool: return false


func _di(id: int) -> int: return int(divisi[id]) if id >= 0 and id < divisi.size() else COMPUTER
func _nome_di(chi: int) -> String: return nomi[chi] if chi < 2 else "Computer"
func _colore_di(chi: int) -> Color: return COLORI[chi] if chi < 2 else DEL_COMPUTER


## Chi puo ancora agire in questo round: tutti, o solo quelli di uno.
func liberi(di := -1) -> Array[Unit]:
	return battle.living(0).filter(func(u: Unit) -> bool: return u.ap > 0 and not fatti.has(u.id) and (di < 0 or _di(u.id) == di))


func _chi_tocca() -> int:
	if battle == null: return 0
	if in_campo >= 0: return _di(in_campo)
	var primo := 0
	if not fatti.is_empty() and int(fatti.values()[-1]) < 2: primo = int(fatti.values()[-1])   # chi ha cominciato finisce i suoi
	for chi: int in [primo, 1 - primo, COMPUTER]: if not liberi(chi).is_empty(): return chi
	return primo


## Hanno agito tutti: qui comincia il turno del nemico. Ogni modalita ha il suo (partita_zombie.gd).
func _chiude_giro() -> void: await super.end_turn()
## Lo stesso senza guardarlo, per chi rientra online.
func _chiude_in_fretta(a := {type = "end_turn"}) -> void: _applica(a)
## Chi puo chiudere: chi gioca, o la mossa confermata che arriva dalla rete.
func _posso_chiudere() -> bool: return _my_turn() or _online_esegui and not battle.is_over and battle.current_team == viewer


## Quando tocca al quinto non si comanda. Ma se e rimasto solo lui, il giro lo chiude lui.
func _my_turn() -> bool: return super() and not (_a_ruota() and tocca == COMPUTER and not _chiudendo)


# --- online

func _online_tocca() -> int: return tocca
func _online_tocca_a_me() -> bool:
	var rete := _rete()
	return rete == null or not rete.attivo or not _a_ruota() or tocca == rete.giocatore


## Comandi che non sono di un soldato: valgono da chi tocca, e di giorno da tutti e due. Se sono sbagliati li rifiutano le regole.
func _online_liberi() -> Array: return []
func _online_valida(a: Dictionary, chi: int) -> bool:
	if not in_due or battle == null or not _online() or battle.is_over or battle.current_team != 0: return super(a, chi)
	var tipo := str(a.get("type", ""))
	if tipo in _online_liberi(): return chi in [0, 1] and (not _a_ruota() or chi == tocca) and (not a.has("to") or a.to is Vector2i) and (not a.has("unit") or a.unit is int and a.unit in range(Battle.IN_SQUADRA))
	if not _a_ruota(): return chi in [0, 1] and tipo in _online_azioni() and _online_unita_ok(a, 0)
	return super(a, chi) if chi != COMPUTER else tocca == COMPUTER and tipo in _online_azioni() and _online_unita_ok(a, 0)


## Ognuno i suoi, nel suo turno: chi ha gia passato aspetta il round dopo.
func _online_unita_ok(a: Dictionary, team: int) -> bool:
	return super(a, team) and (team != 0 or not _a_ruota() or not fatti.has(a.unit) and _di(a.unit) == tocca)
func _online_passa(a: Dictionary) -> void: await _passa(a.unit)
func _online_passa_rapido(a: Dictionary) -> void: if _fatto(a.unit): _chiude_in_fretta()


## Rientro: le stesse mosse di _act, senza guardarle.
func _online_rigioca(a: Dictionary) -> void:
	if a.get("type") in ["end_turn", "pronti"]: _da_capo(); _chiude_in_fretta(a); return
	var u := battle.get_unit(a.get("unit", -1)) as UnitaCarte
	if not _a_ruota() or u == null or u.team != 0: super(a); return
	var prima := [u.ap, u.mano.size()]; var era := in_campo; in_campo = u.id; super(a)
	if battle.is_over or not _a_ruota(): return
	if not u.is_alive() or u.ap < 1: _online_passa_rapido(a)
	elif prima == [u.ap, u.mano.size()]: in_campo = era
## Chi rientra a cose finite vede com'e andata.
func _online_replay_registro() -> void:
	await super()
	if in_due and battle.is_over: _finish()
## Anche di chi tocca devono saperlo tutti e due allo stesso modo.
func _online_hash() -> int: return [super(), in_campo, fatti, divisi].hash() if in_due else super()


func _comincia(primo: int) -> void:
	var g := game; await super(primo)
	if in_due and g == game and not battle.is_over and battle.current_team == 0: await _tocca_a()


# --- un turno a testa

func _select(id: int) -> void:
	if not _a_ruota() or id < 0: super(id); return
	if fatti.has(id): _annuncia("%s ha già agito in questo round" % NAMES[battle.get_unit(id).role], 24); return
	if _di(id) != tocca: _annuncia("%s lo comanda %s" % [NAMES[battle.get_unit(id).role], "il computer" if _di(id) == COMPUTER else nomi[_di(id)]], 24, _colore_di(_di(id))); return
	super(id)


func _select_next() -> void:
	if not _a_ruota(): super(); return
	if not _my_turn(): return
	var ids := liberi(tocca).map(func(u: Unit) -> int: return u.id)
	for k in range(1, Battle.IN_SQUADRA + 1):
		var id := Battle.dopo(viewer, selected, k)
		if id in ids: _select(id); rig.look(Mappa.at(battle.get_unit(id).cell)); return
	_select(-1)


func _act(a: Dictionary) -> void:
	var u := battle.get_unit(a.unit) as UnitaCarte if a.has("unit") else null
	if not _a_ruota() or u == null or u.team != 0 or _online() and not _online_esegui: await super(a); return   # online: la mia mossa, finche non e confermata, non muove il giro
	var g := game; var prima := [u.ap, u.mano.size()]; var era := in_campo; var giro := _giri; in_campo = u.id; await super(a)
	if g != game or battle.is_over or giro != _giri or not _a_ruota(): return
	if not u.is_alive() or u.ap < 1: _tregua = Time.get_ticks_msec() + TREGUA; await _passa(u.id)
	elif prima == [u.ap, u.mano.size()]: in_campo = era   # azione non valida: niente e cominciato


## Finite le azioni si passa da soli: chi preme SPAZIO lo stesso, per abitudine, toglierebbe il turno al soldato dopo, magari del compagno. Per un attimo il comando non sente, e lo stesso quando la mano passa a un altro.
func _premo_passa() -> void: if not _a_ruota() or Time.get_ticks_msec() >= _tregua: end_turn()
func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.keycode == KEY_SPACE and _a_ruota() and Time.get_ticks_msec() < _tregua: return
	super(ev)


## PASSA (o Spazio): il soldato scelto ha finito, anche con azioni avanzate.
func end_turn() -> void:
	if not in_due: await _chiude_giro(); return
	var g := game
	if _online_esegui and battle.current_team != 0:   # online: ha finito il computer nemico
		await _chiude_giro()
		if g == game and not battle.is_over and not _rete().host: await _tocca_a()
		return
	if not _a_ruota(): await _tutti_insieme({type = "end_turn"}); return
	if not _my_turn(): return
	if selected < 0 and in_campo < 0: _select_next(); return
	_ag().suona("fine_turno"); var chi := selected if selected >= 0 else in_campo
	if _online() and not _online_esegui and not _online_replay:
		busy = true; _rete().invia_intento({type = "passa", unit = chi}); return   # l'altro computer non sa chi ho scelto io
	await _passa(chi)


## Un comando che chiude il giro per tutti e due (PRONTI, o fine turno di giorno). Online passa prima dalla rete.
func _tutti_insieme(a: Dictionary) -> void:
	if in_due and _online() and not _online_esegui: if _my_turn(): busy = true; _rete().invia_intento(a); _refresh()
	if in_due and _online() and not _online_esegui or not _posso_chiudere(): return
	var g := game; _da_capo(); await _chiude_insieme(a)
	if in_due and g == game and not battle.is_over and battle.current_team == 0: await _tocca_a()
func _chiude_insieme(_a: Dictionary) -> void: await _chiude_giro()
func _online_esegui_azione(a: Dictionary) -> void:
	if a.get("type") == "pronti": await _tutti_insieme(a)
	else: await super(a)


func _passa(chi: int) -> void:
	var g := game
	if _fatto(chi):
		_chiudendo = true; await _chiude_giro()
		if g == game: _chiudendo = false
	else: _select_next(); _refresh()
	if g == game and not battle.is_over and battle.current_team == 0: await _tocca_a()


## Vero = hanno agito tutti, tocca al nemico.
func _fatto(chi: int) -> bool:
	fatti[chi] = _di(chi); in_campo = -1; selected = -1; in_uso = -1; _giri += 1
	if not liberi().is_empty(): return false
	fatti.clear(); return true
func _da_capo() -> void: fatti.clear(); in_campo = -1; selected = -1; in_uso = -1; _giri += 1


## La cronaca segna anche quale dei due ha giocato: alla fine c'e la sfida.
func _applica(a: Dictionary) -> Array[Dictionary]:
	if in_due: cronaca.giocatore = tocca if tocca < 2 else -1
	var ev := super(a)
	if a.get("type") == "ordine" and not ev.is_empty(): fatti.erase(a.target)   # aveva gia agito: con l'azione del Comandante rientra nel giro
	if in_due and not ev.is_empty(): _eredita()
	return ev


# --- il quinto operatore

## Il primo che perde un uomo prende il quinto. Se il computer lo sta muovendo, prima finisce il turno. Se ha gia agito, lo si comanda dal round dopo.
func _eredita() -> void:
	if battle.is_over or in_campo >= 0 and _di(in_campo) == COMPUTER: return
	var e := Eredita.passa(battle, divisi, COMPUTER); if e.is_empty(): return
	divisi[e.chi] = e.a; _bot = null; _lascito = "%s PASSA A %s" % [NAMES[battle.get_unit(e.chi).role].to_upper(), nomi[e.a].to_upper()]


## La testa per giocare dalla parte nostra: ogni modalita puo darne una sua.
func _crea_bot() -> Cpu:
	var c := CpuSquadra.new(0, make_cpu(0, map.pattuglia).patrol)
	if Ambiente.adatta(map): c.giro.assign(Mappa.GIRO[0])
	elif not map.giri.is_empty(): c.giro.assign(map.giri[0][0])
	return c


## Sceglie come sempre, ma per uno solo: gli altri per un attimo non hanno azioni.
func _mossa_bot(u: Unit) -> Dictionary:
	if _bot == null: _bot = _crea_bot()
	var azioni := {}
	for x in battle.living(0): if x != u: azioni[x] = x.ap; x.ap = 0
	var a := _bot.choose(battle)
	for x: Unit in azioni: x.ap = azioni[x]
	return a if a.get("unit", -1) == u.id else {}


## Online lo muove chi ospita, e le sue mosse passano dalla rete come quelle del nemico.
func _gioca_bot() -> void:
	if _online() and (not _rete().host or _online_replay): return
	var g := game; var vivi := liberi(COMPUTER); if vivi.is_empty(): return
	var u := vivi[0]; var giro := _giri; var n := 0; selected = -1; _refresh(); rig.look(Mappa.at(u.cell)); await _aspetta(0.55)
	while g == game and giro == _giri and not battle.is_over and _a_ruota():   # se ha ucciso l'ultimo morto si e fatto giorno: non passa piu niente
		var a := _mossa_bot(u) if n < MOSSE_BOT else {}; n += 1; var prima := [u.ap, u.mano.size()]
		if a.is_empty() or not u.is_alive(): a = {type = "passa", unit = u.id}
		if _online(): await _online_cpu(a)
		elif a.type == "passa": await _passa(u.id)
		else: await _act(a)
		if g != game or giro != _giri or battle.is_over: return
		if prima == [u.ap, u.mano.size()] and not (_online() and not _rete().connesso): n = MOSSE_BOT   # mossa a vuoto: basta cosi
		await _aspetta(0.15)
	if g == game and giro == _giri and not battle.is_over and not _a_ruota(): _select_next(); _refresh()


# --- interfaccia

func _tocca_a() -> void:
	if not _a_ruota() or battle.current_team != 0: return
	var chi := tocca
	var ora := [battle.round_number, chi]
	if ora != _tocca_detto or _lascito != "":
		if ora != _tocca_detto: _tregua = Time.get_ticks_msec() + TREGUA
		var t := ("TOCCA A " + nomi[chi].to_upper()) if chi < 2 else "IL COMPUTER MUOVE %s" % _nome_bot()
		_tocca_detto = ora; _annuncia(t if _lascito == "" else _lascito + "\n" + t, 46 if chi < 2 and _lascito == "" else 30, Color.TRANSPARENT, 1.5 if _lascito == "" else 3.0); _lascito = ""
	if chi == COMPUTER: await _gioca_bot()
	elif selected < 0: _select_next()


func _nome_bot() -> String: var v := liberi(COMPUTER); return "" if v.is_empty() else NAMES[v[0].role].to_upper()


func _annuncia(t: String, corpo: int, colore := Color.TRANSPARENT, resta := 1.5) -> void:
	if _annuncio_tw != null: _annuncio_tw.kill()
	_annuncio.text = t; _annuncio.add_theme_font_size_override("font_size", corpo); _annuncio.add_theme_color_override("font_color", colore if colore.a > 0 else _colore_di(tocca)); _annuncio.modulate.a = 0.0
	_annuncio_tw = create_tween(); _annuncio_tw.tween_property(_annuncio, "modulate:a", 1.0, 0.15); _annuncio_tw.tween_interval(resta); _annuncio_tw.tween_property(_annuncio, "modulate:a", 0.0, 0.4)


func _build_ui() -> void:
	super(); end_btn.pressed.disconnect(end_turn); end_btn.pressed.connect(_premo_passa)
	_annuncio.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; _annuncio.mouse_filter = Control.MOUSE_FILTER_IGNORE; _annuncio.modulate.a = 0.0
	_annuncio.add_theme_font_override("font", Stile.TITOLI); _annuncio.add_theme_constant_override("outline_size", 14); _annuncio.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	_place(_annuncio, 0.5, 0, Rect2(-450, 186, 900, 64)); ui.move_child(cover, -1)


func _colore_turno() -> Color: return _colore_di(tocca) if _a_ruota() and battle.current_team == 0 else super()


func _testo_turno() -> Array:
	if not _a_ruota() or battle.current_team != 0: return super()
	return [_nome_di(tocca).to_upper(), "%s, soldato %d di %d" % [modo, mini(fatti.size() + 1, Battle.IN_SQUADRA), fatti.size() + liberi().size()]]


func _sfidanti() -> Array: return nomi if in_due else super()
func _colori_sfida() -> Array: return COLORI if in_due else super()
func _testo_fine() -> Array: return ["PASSA", "SPAZIO"] if _a_ruota() else super()
func _tocca_altri() -> Array: return [_nome_di(tocca).to_upper(), _colore_di(tocca)] if _a_ruota() and battle.current_team == 0 and not _my_turn() else super()
## Con PASSA si chiude un soldato solo: contano le sue azioni, non quelle di tutti.
func _mosse_rimaste() -> int:
	var u := battle.get_unit(selected if selected >= 0 else in_campo) if _a_ruota() else null
	return super() if not _a_ruota() else (maxi(u.ap, 0) if u != null else 0)
func _finito() -> bool: return not _a_ruota() and super()   # in due, a soldato finito si passa da soli


func _scheda(b: Unit) -> Dictionary:
	var d := super(b)
	if in_due and b.team == 0 and b.is_alive() and fatti.has(b.id): d.merge({azioni = 0, velo = true}, true)
	return d


## Di chi e: il nome nel suo colore, sul ritratto.
func _draw_card(i: int) -> void:
	super(i)
	if not in_due or battle == null or i >= cards.size() or i >= Battle.IN_SQUADRA: return
	var c := cards[i]; var chi := _di(i); var t := (nomi[chi] if chi < 2 else "CPU").to_upper(); var corpo := 12 if t.length() < 9 else 10; var l := Stile.largo(Stile.TITOLI, t, corpo); var x := (c.size.x - l) / 2
	c.draw_rect(Rect2(x - 7, 5, l + 14, 17), Color(0.02, 0.03, 0.04, 0.88)); c.draw_rect(Rect2(x - 7, 5, l + 14, 2), _colore_di(chi)); Stile.scrivi(c, Stile.TITOLI, t, Vector2(x, 19), corpo, _colore_di(chi), 3)


func _menu(head: String, sub: String, resume := false, swap := false) -> void:
	if in_due and (head.begins_with("VINCE IL") or head == "PAREGGIO"):
		sub = "%s e %s\n%s" % [nomi[0], nomi[1], sub]
		if head != "PAREGGIO": head = "VITTORIA" if battle.winner == viewer else "SCONFITTA"
	super(head, sub, resume, swap)
