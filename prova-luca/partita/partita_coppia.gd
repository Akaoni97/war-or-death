extends "res://partita/partita_turni.gd"
## IN PIU GIOCATORI (Nicholas e Luca, 26/12/2026; in tre e in quattro, Luca, 29/12/2026). In una squadra sola contro il computer o i morti, in ogni modalita, sullo stesso PC o online: in due o in tre.
## Oppure a squadre, nel DeathMatch: uno contro due o due contro due (a_squadre). Il giro e lo stesso, ma lo fa la squadra a cui tocca, e poi tocca all'altra.
## Due operatori a testa, e se ne avanza uno lo guida il computer: chi ha chi si sceglie prima di partire (interfaccia/divisione.gd). Al primo che perde un uomo passa il quinto (eredita.gd).
## A turni interi (Luca, 26/12/2026): il primo muove tutti i suoi, poi gli altri i loro, poi il quinto da solo, e poi tocca al nemico. L'ordine e sempre quello.
## Qui c'e solo di chi e il turno: con in_due spento e come se questo file non ci fosse. Le regole restano quelle di ogni modalita.

const COLORI := Giocatori.COLORI
const DEL_COMPUTER := Giocatori.DEL_COMPUTER
const COMPUTER := Giocatori.COMPUTER
const MOSSE_BOT := 8                         # piu di cosi in un turno non ne fa: non deve mai restare fermo a pensare
const TREGUA := 900                          # millesimi
static var divisione_solita := Giocatori.solita(5)
var in_due := false                          # lo dice Musica, dal menu
var nomi: Array[String] = ["Giocatore 1", "Giocatore 2"]
var a_squadre := false                       # DeathMatch fra persone, in tre o in quattro
var lati: Array = []                         # a squadre: giocatore -> squadra
var divisi: Array = divisione_solita         # posto nella squadra blu -> giocatore o COMPUTER
var divisi_rossi: Array = []                 # a squadre, lo stesso per i rossi
var tocca: int: get = _chi_tocca             # quale giocatore, o COMPUTER. Si ricava da chi ha gia agito: non puo restare indietro
var in_campo := -1                           # l'ultimo soldato che ha agito: finche chi gioca non chiude il suo turno, tocca a lui
var fatti := {}                              # soldato -> chi lo ha usato: tutti i suoi insieme, quando chiude il suo turno
var _tocca_detto := []                             # l'ultimo TOCCA A gia scritto: al secondo soldato dello stesso non si ripete
var _giri := 0                               # quanti turni si sono chiusi
var _chiudendo := false
var _lascito := {}                           # squadra -> il passaggio del quinto, ancora da dire
var _bot := {}                               # squadra -> la testa del suo quinto operatore
var _annuncio := Label.new()
var _annuncio_tw: Tween


func start(vs_cpu: bool) -> void:
	var m := get_node_or_null("/root/Musica"); if m != null and m.in_due: in_due = true
	if in_due and m != null:
		if m.nomi.size() >= 2: nomi = m.nomi
		a_squadre = m.a_squadre
		var scelti: Array = _online_config().get("divisi", []) if _online() else m.divisi
		divisi = scelti if scelti.size() >= 4 else Giocatori.solita(Battle.IN_SQUADRA, nomi.size())
		if a_squadre:
			lati = _online_config().get("lati", []) if _online() else m.lati
			if not Giocatori.lati_validi(lati, nomi.size()): lati = Giocatori.lati_soliti(nomi.size())
			divisi = Giocatori.divisi_di(lati, 0, scelti); divisi_rossi = Giocatori.divisi_di(lati, 1, (_online_config().get("divisi_rossi", []) if _online() else m.divisi_rossi))
	divisi = divisi.duplicate(); _lascito.clear()   # cambia in partita: quella scelta nel menu resta com'e
	in_campo = -1; fatti.clear(); _tocca_detto = []; _bot.clear(); _chiudendo = false
	super((vs_cpu or in_due) and not a_squadre)
	if in_due and not busy and not _prepara_da_se(): _tocca_a()


## Adesso ci si alterna? In Difendi o Muori di giorno no: si costruisce insieme.
func _a_ruota() -> bool: return in_due and battle != null and not _giro_fermo()
func _giro_fermo() -> bool: return false


## La squadra che si divide: quella blu, o a squadre quella a cui tocca.
func _lato() -> int: return battle.current_team if a_squadre else 0
func _nostra() -> bool: return battle.current_team == _lato()
func _divisi_di(t: int) -> Array: return divisi if t == 0 else divisi_rossi
func _di(id: int) -> int:
	if id < 0 or id >= Battle.IN_SQUADRA * 2: return COMPUTER
	var d := _divisi_di(Battle.lato(id)); var i := Battle.posto(id); return int(d[i]) if i < d.size() else COMPUTER
func _nome_di(chi: int) -> String: return nomi[chi] if chi >= 0 and chi < nomi.size() else "Computer"
func _colore_di(chi: int) -> Color: return Giocatori.colore(chi)
## Le persone che si alternano adesso, in ordine.
func _ordine() -> Array: return Giocatori.di_squadra(lati, _lato()) if a_squadre else range(nomi.size())
func _fra_persone() -> bool: return a_squadre
## Sullo stesso computer i rossi hanno scelto la loro nel menu. Online, come sempre, ha quella di serie chi non ospita.
func _online_squadre() -> Array:
	var m := get_node_or_null("/root/Musica")
	return [Libreria.blu.duplicate(), m.rossi.duplicate() if m != null and Libreria.valida(m.rossi, 5) else Battle.schiera()] if a_squadre and not _online() else super()
func _online_viewer() -> int: return lati[_rete().giocatore] if a_squadre and _online() else super()
func _nomi_squadra(t: int) -> Array: return Giocatori.di_squadra(lati, t).map(_nome_di)


## Chi puo ancora agire in questo round: tutti, o solo quelli di uno.
func liberi(di := -1) -> Array[Unit]:
	return battle.living(_lato()).filter(func(u: Unit) -> bool: return u.ap > 0 and not fatti.has(u.id) and (di < 0 or _di(u.id) == di))


func _chi_tocca() -> int:
	if battle == null: return 0
	if in_campo >= 0: return _di(in_campo)
	var ordine := _ordine(); var primo: int = ordine[0]
	if not fatti.is_empty() and int(fatti.values()[-1]) in ordine: primo = int(fatti.values()[-1])   # chi ha cominciato finisce i suoi
	for chi: int in [primo] + ordine + [COMPUTER]: if not liberi(chi).is_empty(): return chi
	for chi: int in ordine: if battle.living(_lato()).any(func(u: Unit) -> bool: return _di(u.id) == chi): return chi   # nessuno ha piu azioni: chiude il primo che ha ancora qualcuno
	return primo


## Il turno e di chi lo gioca, non della squadra.
func _questo_turno() -> Array: return super() + [tocca if _a_ruota() else -1]
func _squadra_mia() -> Array[Unit]:
	if not _a_ruota(): return super()
	var chi := tocca; return battle.living(_lato()).filter(func(u: Unit) -> bool: return _di(u.id) == chi and not fatti.has(u.id))


## Chiuso il mio, chi c'e: come _chi_tocca, senza di me.
func _dopo_di_me() -> String:
	if not _a_ruota(): return super()
	for chi: int in _ordine() + [COMPUTER]: if chi != tocca and not liberi(chi).is_empty(): return _nome_di(chi)
	return ""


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
	if not in_due or battle == null or not _online() or battle.is_over or not _nostra(): return super(a, chi)
	var tipo := str(a.get("type", "")); var persona := chi >= 0 and chi < nomi.size()
	if a_squadre and tipo != "passa": return tipo != "end_turn" and chi == tocca and _online_forma_ok(a) and _online_unita_ok(a, _lato())   # il turno lo chiude l'ultimo che passa
	if tipo in _online_liberi(): return persona and (not _a_ruota() or chi == tocca) and (not a.has("to") or a.to is Vector2i) and (not a.has("unit") or a.unit is int and a.unit in range(Battle.IN_SQUADRA))
	if not _a_ruota(): return persona and tipo in _online_azioni() and _online_unita_ok(a, 0)
	if tipo == "passa": return chi == tocca and a.get("unit") is int and battle.get_unit(a.unit) != null and battle.get_unit(a.unit).team == _lato() and (_di(a.unit) == chi or liberi().is_empty())   # chiude il turno di uno: i suoi possono non avere piu azioni
	return super(a, chi) if chi != COMPUTER else tocca == COMPUTER and tipo in _online_azioni() and _online_unita_ok(a, 0)


## Ognuno i suoi, nel suo turno: chi ha gia passato aspetta il round dopo.
func _online_unita_ok(a: Dictionary, team: int) -> bool:
	return super(a, team) and (team != _lato() or not _a_ruota() or not fatti.has(a.unit) and _di(a.unit) == tocca)
func _online_passa(a: Dictionary) -> void: await _passa(a.unit)
func _online_passa_rapido(a: Dictionary) -> void:
	if _fatto(a.unit): _chiude_in_fretta()


## Rientro: le stesse mosse di _act, senza guardarle.
func _online_rigioca(a: Dictionary) -> void:
	if a.get("type") in ["end_turn", "pronti"]: _da_capo(); _chiude_in_fretta(a); return
	var u := battle.get_unit(a.get("unit", -1)) as UnitaCarte
	if not _a_ruota() or u == null or u.team != _lato(): super(a); return
	var prima := [u.ap, u.mano.size()]; var era := in_campo; in_campo = u.id; super(a)
	if battle.is_over or not _a_ruota(): return
	if _dopo_azione(u, prima, era): _online_passa_rapido(a)
## Chi rientra a cose finite vede com'e andata.
func _online_replay_registro() -> void:
	await super()
	if in_due and battle.is_over: _finish()
## Anche di chi tocca devono saperlo tutti e due allo stesso modo.
func _online_hash() -> int: return [super(), in_campo, fatti, divisi, divisi_rossi].hash() if in_due else super()


func _comincia(primo: int) -> void:
	var g := game; await super(primo)
	if in_due and g == game and not battle.is_over and _nostra(): await _tocca_a()


## A squadre, sullo stesso computer: chi arriva ha detto di essere pronto.
func _cambio_posto() -> void:
	super()
	if a_squadre: _tocca_a()
func _nomi_comincia(t: int) -> String: return " e ".join(_nomi_squadra(t)) if a_squadre else super(t)


# --- un turno a testa

func _select(id: int) -> void:
	if not _a_ruota() or id < 0: super(id); return
	if fatti.has(id): _annuncia("%s ha già agito in questo round" % NAMES[battle.get_unit(id).role], 24); return
	if _di(id) != tocca: _annuncia("%s lo comanda %s" % [NAMES[battle.get_unit(id).role], "il computer" if _di(id) == COMPUTER else _nome_di(_di(id))], 24, _colore_di(_di(id))); return
	super(id)


func _act(a: Dictionary) -> void:
	var u := battle.get_unit(a.unit) as UnitaCarte if a.has("unit") else null
	if not _a_ruota() or u == null or u.team != _lato() or _online() and not _online_esegui: await super(a); return   # online: la mia mossa, finche non e confermata, non muove il giro
	var g := game; var prima := [u.ap, u.mano.size()]; var era := in_campo; var giro := _giri; in_campo = u.id; await super(a)
	if g != game or battle.is_over or giro != _giri or not _a_ruota(): return
	if _dopo_azione(u, prima, era): await _passa(u.id)


## Chi ha agito e in campo, e tocca ancora a chi lo comanda anche a azioni finite. Vero = e caduto l'ultimo dei suoi, il turno finisce qui.
func _dopo_azione(u: UnitaCarte, prima: Array, era: int) -> bool:
	if u.is_alive():
		if prima == [u.ap, u.mano.size()]: in_campo = era   # azione non valida: niente e cominciato
		return false
	var miei := battle.living(_lato()).filter(func(x: Unit) -> bool: return _di(x.id) == _di(u.id) and not fatti.has(x.id))
	in_campo = -1 if miei.is_empty() else miei[0].id; return miei.is_empty()


## Chi gioca chiude il suo turno, anche con azioni avanzate: tocca all'altro, al quinto o al nemico. Un soldato alla volta si va con SPAZIO: premo_fine().
func end_turn() -> void:
	if not in_due: await _chiude_giro(); return
	var g := game
	if _online_esegui and not _nostra():   # online: ha finito il computer nemico
		await _chiude_giro()
		if g == game and not battle.is_over and not _rete().host: await _tocca_a()
		return
	if not _a_ruota(): await _tutti_insieme({type = "end_turn"}); return
	if not _my_turn(): return
	_ag().suona("fine_turno"); var chi := in_campo
	if chi < 0:
		var miei := liberi(tocca)
		if miei.is_empty() and not liberi().is_empty(): return
		if miei.is_empty(): miei = battle.living(_lato())   # nessuno ha piu azioni, nemmeno gli altri: si chiude e basta
		if miei.is_empty(): return
		chi = miei[0].id
	if _online() and not _online_esegui and not _online_replay:
		busy = true; _rete().invia_intento({type = "passa", unit = chi}); return   # l'altro computer non sa chi ho scelto io
	await _passa(chi)


## Un comando che chiude il giro per tutti e due (PRONTI, o fine turno di giorno). Online passa prima dalla rete.
func _tutti_insieme(a: Dictionary) -> void:
	if in_due and _online() and not _online_esegui: if _my_turn(): busy = true; _rete().invia_intento(a); _refresh()
	if in_due and _online() and not _online_esegui or not _posso_chiudere(): return
	var g := game; _da_capo(); await _chiude_insieme(a)
	if in_due and g == game and not battle.is_over and _nostra(): await _tocca_a()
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
	if g == game and not battle.is_over and _nostra(): await _tocca_a()


## Vero = hanno agito tutti, tocca al nemico.
func _fatto(chi: int) -> bool:
	var di := _di(chi); fatti[chi] = di
	for u in battle.living(_lato()): if _di(u.id) == di: fatti[u.id] = di
	in_campo = -1; selected = -1; in_uso = -1; _giri += 1
	if not liberi().is_empty(): return false
	fatti.clear(); return true
func _da_capo() -> void: fatti.clear(); in_campo = -1; selected = -1; in_uso = -1; _giri += 1


## La cronaca segna anche quale giocatore ha giocato: alla fine c'e la sfida.
func _applica(a: Dictionary) -> Array[Dictionary]:
	if in_due: cronaca.giocatore = tocca if _nostra() and tocca != COMPUTER else -1
	var ev := super(a)
	if a.get("type") == "ordine" and not ev.is_empty(): fatti.erase(a.target); posati.erase(a.target)   # aveva gia agito: con l'azione del Comandante rientra nel giro
	if in_due and not ev.is_empty(): _eredita()
	return ev


# --- il quinto operatore

## Il primo che perde un uomo prende il quinto. Se il computer lo sta muovendo, prima finisce il turno. Se ha gia agito, lo si comanda dal round dopo.
func _eredita() -> void:
	if battle.is_over or in_campo >= 0 and _di(in_campo) == COMPUTER: return
	for t in (2 if a_squadre else 1):
		var d := _divisi_di(t); var e := Eredita.passa(battle, d, COMPUTER, t); if e.is_empty(): continue
		d[e.posto] = e.a; _lascito[t] = "%s PASSA A %s" % [NAMES[battle.get_unit(e.chi).role].to_upper(), nomi[e.a].to_upper()]


## La testa per giocare dalla parte nostra: ogni modalita puo darne una sua.
func _crea_bot() -> Cpu:
	var t := _lato(); var c := CpuSquadra.new(t, make_cpu(t, map.pattuglia).patrol)
	if Ambiente.adatta(map): c.giro.assign(Mappa.GIRO[t])
	elif not map.giri.is_empty(): c.giro.assign(map.giri[t][0])
	return c


## Sceglie come sempre, ma per uno solo: gli altri per un attimo non hanno azioni.
func _mossa_bot(u: Unit) -> Dictionary:
	if not _bot.has(u.team): _bot[u.team] = _crea_bot()
	var azioni := {}
	for x in battle.living(u.team): if x != u: azioni[x] = x.ap; x.ap = 0
	var a: Dictionary = (_bot[u.team] as Cpu).choose(battle)
	for x: Unit in azioni: x.ap = azioni[x]
	return a if a.get("unit", -1) == u.id else {}


## Online lo muove chi ospita, e le sue mosse passano dalla rete come quelle del nemico.
func _gioca_bot() -> void:
	if _online() and (not _rete().host or _online_replay): return
	var g := game; var vivi := liberi(COMPUTER); if vivi.is_empty(): return
	var u := vivi[0]; var giro := _giri; var n := 0; selected = -1; _refresh()
	if u.team == viewer: rig.look(Mappa.at(u.cell))   # a squadre: dove sta il quinto degli altri non si dice
	await _aspetta(0.55)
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
	if not _a_ruota() or not _nostra() or a_squadre and not _online() and viewer != battle.current_team: return   # c'e da cambiare posto: prima SONO PRONTO
	var chi := tocca; var lascito: String = _lascito.get(viewer, "")
	var ora := [battle.round_number, battle.current_team, chi]
	if ora != _tocca_detto or lascito != "":
		if ora != _tocca_detto: _tregua = Time.get_ticks_msec() + TREGUA
		var t := ("TOCCA A " + _nome_di(chi).to_upper()) if chi != COMPUTER else ("IL COMPUTER MUOVE %s" % _nome_bot() if battle.current_team == viewer else "MUOVE IL COMPUTER")
		_tocca_detto = ora; _annuncia(t if lascito == "" else lascito + "\n" + t, 46 if chi != COMPUTER and lascito == "" else 30, Color.TRANSPARENT, 1.5 if lascito == "" else 3.0)
		if vestito != null and lascito == "": _annuncio_tw.kill()   # lo dice gia lo striscione (vestito_hud.gd)
		_lascito.erase(viewer)
	if chi == COMPUTER: await _gioca_bot()
	elif selected < 0: _select_next()


func _nome_bot() -> String: var v := liberi(COMPUTER); return "" if v.is_empty() else NAMES[v[0].role].to_upper()


func _annuncia(t: String, corpo: int, colore := Color.TRANSPARENT, resta := 1.5) -> void:
	if _annuncio_tw != null: _annuncio_tw.kill()
	_annuncio.text = t; _annuncio.add_theme_font_size_override("font_size", corpo); _annuncio.add_theme_color_override("font_color", colore if colore.a > 0 else _colore_di(tocca)); _annuncio.modulate.a = 0.0
	_annuncio_tw = create_tween(); _annuncio_tw.tween_property(_annuncio, "modulate:a", 1.0, 0.15); _annuncio_tw.tween_interval(resta); _annuncio_tw.tween_property(_annuncio, "modulate:a", 0.0, 0.4)


func _build_ui() -> void:
	super()
	_annuncio.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; _annuncio.mouse_filter = Control.MOUSE_FILTER_IGNORE; _annuncio.modulate.a = 0.0
	_annuncio.add_theme_font_override("font", Stile.TITOLI); _annuncio.add_theme_constant_override("outline_size", 14); _annuncio.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	_place(_annuncio, 0.5, 0, Rect2(-450, 186, 900, 64)); ui.move_child(cover, -1)


func _colore_turno() -> Color: return _colore_di(tocca) if _a_ruota() and _nostra() else super()


func _testo_turno() -> Array:
	if not _a_ruota() or not _nostra(): return super()
	return [_nome_di(tocca).to_upper(), modo]


func _sfidanti() -> Array: return nomi if in_due and not a_squadre else super()
func _colori_sfida() -> Array: return COLORI if in_due and not a_squadre else super()
func _tocca_altri() -> Array: return [_nome_di(tocca).to_upper(), _colore_di(tocca)] if _a_ruota() and _nostra() and not _my_turn() else super()


func _scheda(b: Unit) -> Dictionary:
	var d := super(b)
	if in_due and b.team == _lato() and b.is_alive() and fatti.has(b.id): d.merge({azioni = 0, velo = true}, true)
	return d


## Di chi e: il nome nel suo colore, sul ritratto.
func _draw_card(i: int) -> void:
	super(i)
	if not in_due or battle == null or i >= cards.size() or i >= Battle.IN_SQUADRA: return
	var c := cards[i]; var chi := _di(Battle.numero(viewer, i)); var t := (_nome_di(chi) if chi != COMPUTER else "CPU").to_upper(); var corpo := 12 if t.length() < 9 else 10; var l := Stile.largo(Stile.TITOLI, t, corpo); var x := (c.size.x - l) / 2
	c.draw_rect(Rect2(x - 7, 5, l + 14, 17), Color(0.02, 0.03, 0.04, 0.88)); c.draw_rect(Rect2(x - 7, 5, l + 14, 2), _colore_di(chi)); Stile.scrivi(c, Stile.TITOLI, t, Vector2(x, 19), corpo, _colore_di(chi), 3)


func _menu(head: String, sub: String, resume := false, swap := false) -> void:
	if a_squadre and swap: sub = "Tocca a %s. Gli altri non guardino." % " e ".join(_nomi_squadra(1 - viewer))
	elif a_squadre and not resume and battle != null and battle.is_over: sub = "Blu: %s   ·   Rosso: %s\n%s" % [" e ".join(_nomi_squadra(0)), " e ".join(_nomi_squadra(1)), sub]
	elif in_due and (head.begins_with("VINCE IL") or head == "PAREGGIO"):
		sub = "%s\n%s" % [elenco(nomi), sub]
		if head != "PAREGGIO": head = "VITTORIA" if battle.winner == viewer else "SCONFITTA"
	super(head, sub, resume, swap)
	if a_squadre: for n in cover_box.find_children("*", "Button", true, false): if n.text in ["Cambia avversario", "Cambia squadra"]: n.queue_free()   # le due squadre si rifanno dal menu


## "Anna, Luca e Nico".
static func elenco(n: Array) -> String: return str(n[0]) if n.size() == 1 else ", ".join(PackedStringArray(n.slice(0, -1))) + " e " + str(n[-1])
