extends "res://partita/partita_carriera.gd"
## TURNI CHIARI (Nicholas, 28/12/2026): lui e Luca si perdevano a fine turno. SPAZIO vuol dire "con questo soldato ho finito" e porta al prossimo dei propri.
## Il turno si chiude solo quando non resta nessuno e chi gioca preme ancora: fino ad allora si torna indietro cliccando un soldato che ha azioni.
## Chi e gia a posto lo sa solo questo computer: per le regole e per l'altro giocatore conta la chiusura (end_turn). Il disegno sta in interfaccia/hud/turni_hud.gd.

const FRENO := 700                 # millesimi: finite le azioni si passa da soli al prossimo, e lo SPAZIO premuto per abitudine non deve toccare lui
var posati := {}                   # soldato -> vero: ho finito con lui
var _posati_di := []               # il turno a cui appartengono
var _tregua := 0                   # fino a quando SPAZIO non sente


## Si va un soldato alla volta? In Difendi o Muori di giorno no: si costruisce, e il giorno lo chiude PRONTI.
func _passo_a_passo() -> bool: return battle != null and not battle.is_over
func _questo_turno() -> Array: return [game, battle.round_number, battle.current_team]
## I soldati di chi sta giocando adesso.
func _squadra_mia() -> Array[Unit]: return battle.living(viewer)
## Resta dov'e apposta: non e una mossa in sospeso (partita_soccorso.gd).
func _sta_fermo(_u: Unit) -> bool: return false


func _posato(id: int) -> bool: return posati.has(id) and _posati_di == _questo_turno()
func _da_fare(u: Unit) -> bool: return u.ap > 0 and not _sta_fermo(u) and not _posato(u.id)


## Non resta nessuno da muovere: si aspetta solo che chi gioca chiuda.
func _finito() -> bool: return battle != null and _my_turn() and not _squadra_mia().any(_da_fare)


func _mosse_rimaste() -> int:
	if battle == null or battle.current_team != viewer: return 0
	var n := 0
	for u in _squadra_mia(): if not _sta_fermo(u): n += maxi(u.ap, 0)
	return n


## Il prossimo dei propri dopo quello scelto, o -1.
func _prossimo() -> int:
	var miei := _squadra_mia()
	for k in range(1, Battle.IN_SQUADRA + 1):
		var id := Battle.dopo(viewer, selected, k); var u := battle.get_unit(id)
		if u in miei and _da_fare(u): return id
	return -1


func _select(id: int) -> void:
	if id >= 0: posati.erase(id)   # tornare da lui vuol dire che non era finita
	super(id)


func _select_next() -> void:
	if not _my_turn(): return
	var prima := battle.get_unit(selected) if selected >= 0 else null; var id := _prossimo()
	if prima == null or not prima.is_alive() or prima.ap < 1: _tregua = maxi(_tregua, Time.get_ticks_msec() + FRENO)
	_select(id)
	if id >= 0: rig.look(Mappa.at(battle.get_unit(id).cell))


func _posa(id: int) -> void:
	if _posati_di != _questo_turno(): _posati_di = _questo_turno(); posati.clear()
	posati[id] = true


## SPAZIO e il pulsante in basso a destra.
func premo_fine() -> void:
	if Time.get_ticks_msec() < _tregua: return
	if not _passo_a_passo(): end_turn(); return
	if not _my_turn(): return
	if _finito(): end_turn(); return
	if selected >= 0: _posa(selected); _ag().suona("selezione")
	_select_next()


## MAIUSC + SPAZIO: finito con tutti. Non chiude: lo dice al centro, e si preme ancora.
func finito_tutti() -> void:
	if not _passo_a_passo() or not _my_turn() or _finito(): return
	for u in _squadra_mia(): _posa(u.id)
	_ag().suona("selezione"); _tregua = Time.get_ticks_msec() + FRENO / 2; _select(-1)


func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode == KEY_SPACE and ev.shift_pressed and battle != null and not cover.visible and _passo_a_passo(): finito_tutti(); return
	super(ev)


func _scheda(u: Unit) -> Dictionary:
	var d := super(u)
	if u.team == viewer and u.is_alive() and _posato(u.id): d.merge({velo = true}, true)   # le azioni avanzate si leggono ancora
	return d


## Dopo di me tocca a: il nome, o "" se tocca al nemico.
func _dopo_di_me() -> String: return ""
func _testo_fine() -> Array:
	var id := -1 if _finito() or not _passo_a_passo() else _prossimo()
	if id >= 0 and id != selected: return ["PROSSIMO: " + NAMES[battle.get_unit(id).role].to_upper(), "SPAZIO"]
	var dopo := _dopo_di_me().to_upper(); return ["FINE TURNO" if dopo == "" else ("PASSA AL COMPUTER" if dopo == "COMPUTER" else "PASSA A " + dopo), "SPAZIO"]
