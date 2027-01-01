extends "res://partita/partita_vetri.gd"
## INCURSIONE (idea di Luca, 25/12/2026), la partita contro il computer. Regole: carte/battaglia_incursione.gd. Numeri: carte/incursione.gd. Stanze: mappe/mappa_incursione.gd.
## Sotto c'e il gioco di sempre: qui ci sono la porta e le manche. Una partita sono piu manche: ognuna rifa battaglia e pezzi, vite e carte tornano intere.

const LEGNO := Color(0.95, 0.70, 0.36)
const PROPRI_I := ["porta", "porta_vista"]

var porta := PortaVista.new()
var cartello := CartelloManche.new()
var punteggio := Control.new()
var piano_btn := Button.new()
var calcio_btn := Button.new()
var vinte: Array = [0, 0]
var nulle := 0
var comincia_lui := -1                       # chi ha cominciato l'ultima manche; -1 = la prima deve ancora partire
var _schiere: Array = []                     # le due squadre, le stesse per tutta la partita
var _finita := -1                            # manche gia contata
var _case: Array = []                        # partenze e giri del computer con le stanze al loro posto
var _ronde: Array = []


func _in() -> BattagliaIncursione: return battle as BattagliaIncursione


func _init() -> void:
	modo = "Incursione"; map.free(); map = MappaIncursione.new(); _case = map.partenze; _ronde = map.pattuglia; scelta_squadra.quanti = Incursione.posti()


## Il covo 18x9 non passa da Ambiente.adatta del Magazzino. Registra le superfici
## prima che la scena base colleghi sangue e suoni. La porta resta di PortaVista.
func _atmosfera() -> void:
	if effetti.danni == null and map is MappaIncursione:
		effetti.danni = Danni.new()
		map.add_child(effetti.danni)
		effetti.danni.prepara(map)
		effetti.danni.rottami.gente = func() -> Array: return pieces
	super()


func _ready() -> void: add_child(porta); porta.prepara(Mappa.at(MappaIncursione.PORTA[0]), Mappa.at(MappaIncursione.PORTA[1])); super()


# --- le manche

## Partita nuova: si riparte da zero a zero.
func start(_vs_cpu: bool) -> void:
	vinte = [0, 0]; nulle = 0; comincia_lui = -1
	var loro := Libreria.a_caso() if Libreria.sorteggio else Battle.schiera()
	_schiere = [Libreria.mia(Incursione.posti()).duplicate(), loro.slice(0, Incursione.posti())]
	if _online(): _schiere = super._online_squadre()   # le ha decise chi ospita
	for s: Array in _schiere: while s.size() < Battle.IN_SQUADRA: s.append(Unit.Role.ASSAULT)      # il posto in panchina
	await _manche()
	if _online(): await _online_replay_registro()


func _annuncia_modo() -> void: if vinte == [0, 0] and nulle == 0: super()   # una volta sola, non a ogni manche
func _online_squadre() -> Array: return _schiere   # le stesse a ogni manche


## A ogni manche si cambia stanza.
func _scambiate() -> bool: return (vinte[0] + vinte[1] + nulle) % 2 == 1
func _quale() -> int: return vinte[0] + vinte[1] + 1


func _manche() -> void: _prepara_manche(); await _chi_comincia(Sorteggio.attivo and not _online())


func _prepara_manche() -> void:
	var storia := cronaca if comincia_lui >= 0 else null; cartello.visible = false
	map.partenze = [_case[1], _case[0]] if _scambiate() else _case; map.pattuglia = [_ronde[1], _ronde[0]] if _scambiate() else _ronde
	# la partita normale prepara la scena, poi si rifanno battaglia e pezzi
	var radio := Sorteggio.attivo; Sorteggio.attivo = false; super.start(true); Sorteggio.attivo = radio; busy = true
	for p in pieces: p.queue_free()
	pieces.clear(); scudi.clear(); _indietro.clear()
	battle = BattagliaIncursione.crea(tavola_pulita, hash([_online_seme(), vinte, nulle]) if _online() else randi(), map.partenze, map.casse_carte, squadre); map.board = battle.board; _arma_tutti(); round_max = Incursione.ROUND
	cpu = CpuIncursione.new(1, Array(map.pattuglia[1], TYPE_VECTOR2I, "", null), _nemico()); for t in 2: _b().sbloccate[t] = _aperte()
	var mats := [map.make_material(Mappa.BLUE, 0.16), map.make_material(Mappa.RED, 0.30, true)]
	for u in battle.units.slice(0, Battle.IN_SQUADRA * 2):
		var p := _nuova_pedina(); add_child(p); p.setup(u, mats[u.team], [Mappa.BLUE, Mappa.RED][u.team]); p.rest(map.board); p.espelle.connect(_bossoli.bind(p)); pieces.append(p)
	_ag().armi.carica(pieces.map(func(p: Pedina) -> String: return p.voce.suono)); cronaca = storia if storia != null else Cronaca.new()
	_altri_pezzi(); while cronaca.soldati.size() < battle.units.size(): cronaca.soldati.append(Cronaca.VOCI.duplicate())
	for u: UnitaCarte in battle.units: pieces[u.id].hp = u.hp; scudi.append(u.scudo)
	porta.chiudi(); terreno.pulisci(); punteggio.queue_redraw(); selected = -1; _show_side(true)


# --- online (in due): le stanze, i dadi e chi comincia sono di chi ospita; si cambia manche insieme

func _prepara_da_se() -> bool: return true
func _online_azioni() -> Array: return super() + ["porta"]
func _online_hash() -> int: return [super(), vinte, nulle, _in().porta_giu if _in() != null else {}].hash()
func _nemico() -> String: return str(_online_config().get("avversario", Avversari.SERIE)) if _online() else Avversari.scelto()
func _aperte() -> Dictionary:
	if not _online(): return Carriera.sbloccate()
	var out := {}; for id in _online_config().get("sbloccate", []): out[str(id)] = true
	return out


func _altra_manche() -> void:
	if _online(): cartello.visible = false; _rete().invia_intento({type = "manche"})
	else: await _manche()
func _online_valida(a: Dictionary, chi: int) -> bool:
	if a.get("type") == "manche": return battle != null and battle.is_over and vinte.max() < Incursione.VITTORIE and Giocatori.e_persona(chi)
	return super(a, chi)
func _online_esegui_azione(a: Dictionary) -> void:
	if a.get("type") != "manche": await super(a); return
	if _finita != game: _segna_manche()
	await _manche()
func _online_rigioca(a: Dictionary) -> void:
	if a.get("type") != "manche": super(a); return
	if _finita != game: _segna_manche()
	_prepara_manche(); comincia_lui = _primo_online(); Inizio.applica(_b(), map.nome, comincia_lui); busy = true
func _primo_online() -> int:
	if comincia_lui < 0: return int(_online_config().get("primo", 0))
	return 1 - comincia_lui if vinte.min() < Incursione.VITTORIE - 1 else absi(hash([_online_seme(), "bella", nulle])) % 2


## La prima e la bella si sorteggiano; in mezzo comincia chi non ha cominciato.
func _chi_comincia(radio: bool) -> void:
	var g := game; var primo := 1 - comincia_lui if comincia_lui >= 0 else 0
	if radio and (comincia_lui < 0 or vinte.min() == Incursione.VITTORIE - 1):
		busy = true; _refresh(); sorteggio.apri(true, _parti(), Inizio.spiega(map.nome), "Manche %d" % _quale()); primo = await sorteggio.deciso
		if g != game: return
	if _online(): primo = _primo_online()
	comincia_lui = primo; await _comincia(primo)
	if g != game: return
	rig.look(Vector3(4.5 if not _scambiate() else map.dimensione.x - 4.5, 0, map.dimensione.y / 2.0))   # tutta la propria stanza, con la porta
	if _quale() == 1 and nulle == 0: _avvisa("Fate fuori tutta l'altra squadra. La porta si apre piano, a calci o con una granata")


func _finish() -> void:
	if _finita == game: return
	_segna_manche(); var w := battle.winner
	punteggio.queue_redraw()
	if vinte.max() >= Incursione.VITTORIE: await super(); return
	busy = true; selected = -1; _refresh(); _ag().suona("radio_statica" if w < 0 else ("vittoria" if w == viewer else "sconfitta"))
	for p in pieces: if p.visible and p.hp > 0 and Battle.lato(p.unit_id) == w: p.esulta()
	var g := game; await _aspetta(1.5)
	if g != game: return
	cartello.mostra("MANCHE NULLA" if w < 0 else "MANCHE AL " + TEAM[w], _come(w), "Si cambia stanza: vite e carte tornano intere", vinte, Stile.CHIARO if w < 0 else Stile.SQUADRA[w])


func _segna_manche() -> void:
	_finita = game
	if battle.winner < 0: nulle += 1
	else: vinte[battle.winner] += 1


func _come(w: int) -> String:
	if not battle.living(0).is_empty() and not battle.living(1).is_empty(): return "Tempo scaduto, vita rimasta: blu %d, rosso %d" % [battle.total_hp(0), battle.total_hp(1)]
	return "Tutti a terra da tutte e due le parti" if w < 0 else "Squadra %s eliminata al round %d" % ["rossa" if w == 0 else "blu", battle.round_number]


# --- comandi

## La casella dietro la porta, se chi e scelto la puo aprire adesso.
func _porta_qui() -> Vector2i: return _in().porta_davanti(_scelto()) if _in() != null and _posso() and _in().porta_nota[viewer] else BattagliaTattica.NESSUNA


func _apro(come: String) -> void:
	var to := _porta_qui()
	if to != BattagliaTattica.NESSUNA: _agisci({type = "porta", unit = selected, to = to, modo = come})


func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and not ev.echo and not cover.visible and _porta_qui() != BattagliaTattica.NESSUNA:
		if ev.keycode == KEY_Z: _apro(Incursione.PIANO); return
		if ev.keycode == KEY_X: _apro(Incursione.CALCIO); return
	super(ev)


func _gesto(a: Dictionary) -> void: if a.type != "porta": super(a)


# --- cosa succede

func _play(events: Array[Dictionary]) -> void:
	var g := game; var resto: Array[Dictionary] = []
	for e in events:
		if e.type not in PROPRI_I: resto.append(e); continue
		if not resto.is_empty(): await super(resto); resto = []
		if g != game: return
		if viewer in e.seen_by: await _si_apre(e)
		if g != game: return
	if not resto.is_empty() or events.is_empty(): await super(resto)
	elif g == game: _versi(); _fog(); _ricorda(); _terreno()


func _si_apre(e: Dictionary) -> void:
	var g := game; var d := porta.position + Vector3(0, 0.6, 0)
	if e.type == "porta_vista": porta.apri(_in().porta_giu.modo, Mappa.at(_in().porta_giu.da), true); _rumore_di("mat_crepa", d, -8.0); _pop(d, "LA PORTA È APERTA", GIALLO); _avvisa("La porta è aperta: qualcuno è già entrato, o sta per farlo"); await _aspetta(0.6); return
	var da := Mappa.at(e.from); var p: Pedina = pieces[e.unit] if e.unit >= 0 else null; var su := p != null and p.visible; rig.look(porta.position)
	if su: p.face(e.to - e.from)
	match e.modo:
		Incursione.PIANO:
			if su: p.fruga(); await _aspetta(0.35)
			if g != game: return
			porta.apri(e.modo, da); _rumore_di("mat_crepa", d, -12.0); _pop(d, "APERTA PIANO", VERDE); await _aspetta(0.7)
		Incursione.CALCIO:
			if su: (p as PedinaSuperstite).rompi(); await _aspetta(GestiZombie.CALCIO)
			if g != game: return
			porta.apri(e.modo, da); _rumore_di("mat_crepa", d, 2.0); _rumore_di("mat_asse_1", d); _ag().suona_ritardato("mat_asse_3", 0.4, d, rig.goal); effetti.polvere(Mappa.at(e.to), 1.4); rig.scossa(0.6); _pop(d, "PORTA SFONDATA", LEGNO); await _aspetta(0.5)
		Incursione.SALTA:
			porta.apri(e.modo, da); _rumore_di("mat_squarcio", d); _rumore_di("mat_asse_1", d); _ag().suona_ritardato("mat_asse_3", 0.3, d, rig.goal); effetti.polvere(Mappa.at(e.to), 2.0); effetti.polvere(da, 1.2); rig.scossa(0.8); _pop(d, "LA PORTA SALTA", ROSSO); await _aspetta(0.35)
	if g != game: return
	for id: int in e.colpiti:
		if e.modo == Incursione.CALCIO and pieces[id].visible: _pop(pieces[id].position + Vector3(0, 0.4, 0), "PORTA ADDOSSO: -1 AZIONE", GIALLO)
	_fog(); await _aspetta(0.25)


## Nella cassa c'e solo quello che puo uscire.
func _possibili(_id: int) -> Array: return Incursione.BOTTINO
func _armi_possibili() -> Array: return []


# --- cosa si vede

## La porta ha il suo modello: niente assi incrociate.
func _altre_cose(v: Dictionary) -> void:
	super(v)
	for k: Array in v.keys(): if k[0] == "barricata": v.erase(k)


func _build_ui() -> void:
	super(); barra.visible = false; for i in range(Incursione.posti(), cards.size()): cards[i].visible = false
	var r := _posto_tasto(4); r.position.y -= 124; _bottone(piano_btn, r, _apro.bind(Incursione.PIANO), func() -> void: _targa(piano_btn, "PIANO", "Z", VERDE, false), _spiega_porta.bind(Incursione.PIANO))
	r = _posto_tasto(3); r.position.y -= 124; _bottone(calcio_btn, r, _apro.bind(Incursione.CALCIO), func() -> void: _targa(calcio_btn, "CALCIO", "X", LEGNO, false), _spiega_porta.bind(Incursione.CALCIO))
	piano_btn.visible = false; calcio_btn.visible = false
	punteggio.mouse_filter = Control.MOUSE_FILTER_IGNORE; punteggio.draw.connect(_disegna_punteggio); _place(punteggio, 0.5, 0, Rect2(-194, 74, 388, 30))
	ui.add_child(cartello); cartello.avanti.connect(_altra_manche); ui.move_child(cover, -1)


func _spiega_porta(come: String) -> void: _ag().ui_hover(); info.visible = true; info.text = _dice_porta(come)


func _dice_porta(come: String) -> String:
	if come == Incursione.PIANO: return "APRI PIANO, %d azione: in silenzio. Se non la guardano, non lo sanno" % Incursione.COSTO
	return "CALCIO, %d azione: fa rumore, e chi sta attaccato dietro ha un'azione in meno" % Incursione.COSTO


func _refresh() -> void:
	super(); var b := _in(); punteggio.offset_top = title.offset_bottom - 2.0; punteggio.offset_bottom = punteggio.offset_top + 30.0   # attaccato sotto la barra del turno
	if b == null: return
	var davanti := _porta_qui() != BattagliaTattica.NESSUNA; var libero := davanti and not cover.visible and not _scelta_aperta and tipo_scelto < 0
	for t: Button in [piano_btn, calcio_btn]: t.visible = libero; t.queue_redraw()
	if not _posso() or not b.porta_nota[viewer] or sopprime or fase != Fase.NIENTE or mette_cane or ordina or tipo_scelto >= 0: return
	if in_uso >= 0:
		if _scelto().mano[in_uso] == Carte.Id.GRANATA and hover in _bersagli() and MappaIncursione.PORTA.any(func(c: Vector2i) -> bool: return c in b.area_granata(hover)): info.visible = true; info.text = "LA PORTA SALTA: %d danni anche a chi sta attaccato dietro" % Incursione.SCOPPIO
	elif hover in MappaIncursione.PORTA and (davanti and hover == _porta_qui() or not davanti and not reach.has(hover) and _foe(hover) == null and _mine(hover) < 0):
		info.visible = true; info.text = "PORTA CHIUSA: PIANO (Z) in silenzio, CALCIO (X) stordisce chi sta dietro, oppure una granata" if davanti else "PORTA CHIUSA: mettiti davanti per aprirla piano o a calci. Una granata la fa saltare"


func _draw_over() -> void:
	super()
	if _in() == null or cover.visible or cartello.visible or decisivo.attivo or apertura.attiva or not _in().porta_nota[viewer]: return
	var d := porta.position + Vector3(0, PortaVista.ALTA + 0.25, 0)
	if not rig.cam.is_position_behind(d) and not pieces.any(func(p: Pedina) -> bool: return p.visible and p.cell in MappaIncursione.PORTA):   # il nome di chi ci sta davanti conta di piu
		_scritta("PORTA CHIUSA", rig.cam.unproject_position(d), LEGNO, 13)


func _disegna_punteggio() -> void:
	if battle == null: return
	Stile.fascia(punteggio, Rect2(Vector2.ZERO, punteggio.size), Color(LEGNO, 0.5), 10.0); var m := punteggio.size / 2
	Stile.centro(punteggio, Stile.TITOLI, "MANCHE %d" % _quale() if not battle.is_over else "%d - %d" % vinte, m + Vector2(0, 6), 16, Stile.CHIARO)
	for t in 2: var k: float = [-1.0, 1.0][t]; CartelloManche.tacche(punteggio, m + Vector2(k * 86, 0), vinte[t], Stile.SQUADRA[t], 6.0); Stile.centro(punteggio, Stile.TITOLI, TEAM[t], m + Vector2(k * 146, 5), 14, Stile.SQUADRA[t])


func _dati_turno() -> Dictionary: var d := super(); d.coda = d.coda.slice(0, Incursione.posti()); return d


func _riepilogo() -> void:
	super(); for c in cover_box.get_children(): if c is Riepilogo: c.posti = Incursione.posti()


func _menu(head: String, sub: String, resume := false, swap := false) -> void:
	super(head, "Manche: blu %d, rosso %d" % vinte if battle != null and battle.is_over and not resume else sub, resume, swap)


## Qui la mappa e sempre quella.
func _button(t: String, f: Callable) -> void: if not t.begins_with("Mappa: ") and not t.begins_with("Cambia mappa"): super(t, f)
