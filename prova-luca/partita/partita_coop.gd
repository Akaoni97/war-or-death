extends "res://partita/partita_vetri.gd"
## COOPERATIVA LOCALE (Nicholas, 22/12/2026): due giocatori, una squadra, stesso PC, contro il computer.
## Si gioca a ruota, un soldato a testa: chi tocca sceglie un soldato che non ha ancora agito, lo usa e passa.
## Il computer gioca quando hanno agito tutti. A ogni round comincia l'altro, cosi si va in pari anche con un numero dispari di soldati.
## Qui c'e solo di chi e il turno: carte, tiri e movimenti sono quelli di DeathMatch.

const COLORI := [Color(0.42, 0.70, 1.0), Color(0.80, 0.58, 1.0)]
var nomi: Array[String] = ["Giocatore 1", "Giocatore 2"]
var tocca := 0           # quale dei due giocatori
var in_campo := -1       # il soldato che sta agendo: finche non passa non si cambia
var fatti := {}          # soldato -> giocatore che lo ha usato in questo round
var _annuncio := Label.new()
var _annuncio_tw: Tween


func _init() -> void: modo = "Cooperativa"


func start(_vs_cpu: bool) -> void:
	var m := get_node_or_null("/root/Musica")
	if m != null and m.nomi.size() == 2: nomi = m.nomi
	tocca = 0; in_campo = -1; fatti.clear()
	super(true)
	if not busy: _tocca_a()


## Soldati che in questo round possono ancora agire.
func liberi() -> Array[Unit]:
	return battle.living(viewer).filter(func(u: Unit) -> bool: return u.ap > 0 and not fatti.has(u.id))


## Finita l'intercettazione (e il turno del nemico, se comincia lui) tocca al primo giocatore.
func _online_tocca() -> int: return tocca
func _online_tocca_a_me() -> bool:
	var rete := _rete()
	return rete == null or not rete.attivo or tocca == rete.giocatore
## Uno alla volta: chi e gia in campo finisce, chi ha gia agito aspetta il round dopo.
func _online_unita_ok(a: Dictionary, team: int) -> bool: return super(a, team) and (team != viewer or not fatti.has(a.unit) and in_campo in [-1, a.unit])
func _online_passa(a: Dictionary) -> void: await _passa(a.unit)
func _online_passa_rapido(a: Dictionary) -> void: if _fatto(a.unit): _applica({type = "end_turn"})
## Rientro: le stesse mosse di _act, senza guardarle.
func _online_rigioca(a: Dictionary) -> void:
	var u := battle.get_unit(a.get("unit", -1)) as UnitaCarte
	if u == null or u.team != viewer: super(a); return
	var prima := [u.ap, u.mano.size()]; var era := in_campo; in_campo = u.id; super(a)
	if not u.is_alive() or u.ap < 1: _online_passa_rapido(a)
	elif prima == [u.ap, u.mano.size()]: in_campo = era
## Anche di chi tocca devono saperlo tutti e due allo stesso modo.
func _online_hash() -> int: return [super(), tocca, in_campo, fatti].hash()


func _comincia(primo: int) -> void:
	var g := game; await super(primo)
	if g == game and not battle.is_over and battle.current_team == viewer: _tocca_a()


# --- a ruota

func _select(id: int) -> void:
	if id >= 0 and in_campo >= 0 and id != in_campo:
		_annuncia("%s sta usando %s: finisci o premi PASSA" % [nomi[tocca], NAMES[battle.get_unit(in_campo).role]], 24); return
	if fatti.has(id): _annuncia("%s ha già agito in questo round" % NAMES[battle.get_unit(id).role], 24); return
	super(id)


func _select_next() -> void:
	if not _my_turn(): return
	if in_campo >= 0: _select(in_campo); return
	var ids := liberi().map(func(u: Unit) -> int: return u.id)
	for k in range(1, Battle.IN_SQUADRA + 1):
		var id := Battle.dopo(viewer, selected, k)
		if id in ids: _select(id); rig.look(Mappa.at(battle.get_unit(id).cell)); return
	_select(-1)


func _act(a: Dictionary) -> void:
	var g := game; var u := battle.get_unit(a.unit) as UnitaCarte; var prima := [u.ap, u.mano.size()]; var era := in_campo
	if u.team != viewer or _online() and not _online_esegui: await super(a); return   # online: le mosse del computer, e la mia finche non e confermata, non muovono il giro
	in_campo = u.id; await super(a)
	if g != game or battle.is_over: return
	if not u.is_alive() or u.ap < 1: await _passa(u.id)
	elif prima == [u.ap, u.mano.size()]: in_campo = era   # azione non valida: niente e cominciato


## PASSA (o Spazio): il soldato scelto ha finito, anche con azioni avanzate.
func end_turn() -> void:
	if _online_esegui and battle.current_team != viewer:   # online: ha finito il computer
		var g := game; await super()
		if g == game and not battle.is_over and not _rete().host: _tocca_a()
		return
	if not _my_turn(): return
	if selected < 0 and in_campo < 0: _select_next(); return
	_ag().suona("fine_turno")
	if _online() and not _online_esegui and not _online_replay:
		busy = true; _rete().invia_intento({type = "passa", unit = in_campo if in_campo >= 0 else selected}); return   # l'altro computer non sa chi ho scelto io
	await _passa(in_campo if in_campo >= 0 else selected)


func _passa(chi: int) -> void:
	if not _fatto(chi): _tocca_a(); _select_next(); _refresh(); return
	var g := game; await super.end_turn()
	if g == game and not battle.is_over and battle.current_team == viewer: _tocca_a()


## Vero = hanno agito tutti, tocca al computer.
func _fatto(chi: int) -> bool:
	fatti[chi] = tocca; in_campo = -1; selected = -1; in_uso = -1
	if not liberi().is_empty(): tocca = 1 - tocca; return false
	tocca = battle.round_number % 2; fatti.clear(); return true


## La cronaca segna anche quale dei due ha giocato: alla fine c'e la sfida.
func _applica(a: Dictionary) -> Array[Dictionary]:
	cronaca.giocatore = tocca; var ev := super(a)
	if a.type == "ordine" and not ev.is_empty(): fatti.erase(a.target)   # aveva gia agito: con l'azione del Comandante rientra nel giro
	return ev


# --- interfaccia

func _tocca_a() -> void: _annuncia("TOCCA A " + nomi[tocca].to_upper(), 46)


func _annuncia(t: String, corpo: int) -> void:
	if _annuncio_tw != null: _annuncio_tw.kill()
	_annuncio.text = t; _annuncio.add_theme_font_size_override("font_size", corpo); _annuncio.add_theme_color_override("font_color", COLORI[tocca]); _annuncio.modulate.a = 0.0
	_annuncio_tw = create_tween(); _annuncio_tw.tween_property(_annuncio, "modulate:a", 1.0, 0.15); _annuncio_tw.tween_interval(1.5); _annuncio_tw.tween_property(_annuncio, "modulate:a", 0.0, 0.4)


func _build_ui() -> void:
	super()
	_annuncio.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; _annuncio.mouse_filter = Control.MOUSE_FILTER_IGNORE; _annuncio.modulate.a = 0.0
	_annuncio.add_theme_font_override("font", Stile.TITOLI); _annuncio.add_theme_constant_override("outline_size", 14); _annuncio.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	_place(_annuncio, 0.5, 0, Rect2(-450, 78, 900, 64)); ui.move_child(cover, -1)


func _colore_turno() -> Color: return COLORI[tocca] if battle != null and battle.current_team == viewer else super()


func _testo_turno() -> Array:
	if battle.current_team != viewer: return super()
	return [nomi[tocca].to_upper(), "%s, soldato %d di %d" % [modo, mini(fatti.size() + 1, Battle.IN_SQUADRA), fatti.size() + liberi().size()]]


func _sfidanti() -> Array: return nomi
func _colori_sfida() -> Array: return COLORI


func _testo_fine() -> Array: return ["PASSA", "SPAZIO"]


func _finito() -> bool: return false   # a soldato finito si passa da soli


func _scheda(b: Unit) -> Dictionary:
	var d := super(b)
	if b.team == viewer and b.is_alive() and fatti.has(b.id): d.merge({azioni = 0, velo = true, nota = nomi[fatti[b.id]], nota_colore = COLORI[fatti[b.id]]}, true)
	return d


func _menu(head: String, sub: String, resume := false, swap := false) -> void:
	if head.begins_with("VINCE IL") or head == "PAREGGIO":
		sub = "%s e %s\n%s" % [nomi[0], nomi[1], sub]
		if head != "PAREGGIO": head = "VITTORIA" if battle.winner == viewer else "SCONFITTA"
	super(head, sub, resume, swap)
