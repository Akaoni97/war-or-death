extends "res://partita/partita_tattica.gd"
## IL GIOCO, con le porte (Porte) se sono accese in Sviluppatori. Regole: carte/battaglia_porte.gd. Modelli: effetti/porte_vista.gd.
## Si apre cliccando la casella di la, o con O. La casella di la gia raggiungibile per un'altra strada resta un passo: li serve O.

const ASSE := Color(0.95, 0.72, 0.42)

var _ante: PorteVista
var _ante_di: Board            # la tavola a cui appartengono


func _bp() -> BattagliaPorte: return battle as BattagliaPorte


func _metti_porte() -> void:
	if Porte.attive() and not _online() and not map is MappaSupermercatoZombie: Porte.sorteggia(map, map.board as TavolaCarte, randi())   # gli zombie hanno le loro: Porte.abita


# --- comandi

## La casella di la da aprire: quella sotto il mouse, se no quella che ha davanti, se no la prima.
func _porta_da_aprire() -> Vector2i:
	if _bp() == null or not _my_turn() or selected < 0 or _scelto() == null or _scelto().team != viewer: return BattagliaTattica.NESSUNA
	var li := _bp().apribili(_scelto())
	if li.is_empty(): return BattagliaTattica.NESSUNA
	if hover in li: return hover
	var davanti: Vector2i = _scelto().cell + _scelto().verso; return davanti if davanti in li else li[0]


func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and not ev.echo and not cover.visible and ev.keycode == KEY_O:
		var to := _porta_da_aprire()
		if to != BattagliaTattica.NESSUNA and not busy: _act(Porte.mossa(_scelto(), to)); return
	super(ev)


func _azione(c: Vector2i) -> Dictionary:
	var a := super(c)
	if not a.is_empty() or _bp() == null or not _my_turn() or selected < 0 or reach.has(c) or _foe(c) != null: return a
	return Porte.mossa(_scelto(), c) if c in _bp().apribili(_scelto()) else a


func _altri_segni(u: UnitaCarte, segni_mappa: Dictionary) -> void:
	super(u, segni_mappa)
	for c in _bp().apribili(u): if not segni_mappa.has(c): segni_mappa[c] = 2


# --- cosa si vede

func _terreno() -> void:
	super()
	if _bp() == null: return
	var t := map.board as TavolaCarte; var nuove := _ante_di != map.board
	if nuove:
		_ante_di = map.board
		if _ante != null: _ante.queue_free(); _ante = null
		if t != null and not t.porte.is_empty(): _ante = PorteVista.new(); map.add_child(_ante); _ante.prepara(map, t)
	if _ante != null: _ante.mostra(_bp().porte_note[viewer], nuove)


func _show_side(instant: bool) -> void:
	super(instant)
	if _ante != null: _ante.mostra(_bp().porte_note[viewer], true)


func _play(events: Array[Dictionary]) -> void:
	if _ante == null: await super(events); return
	var g := game; var resto: Array[Dictionary] = []; _ante.ferme = events.any(func(e: Dictionary) -> bool: return e.type == "battente")
	for e in events:
		if e.type != "battente":
			resto.append(e); if e.type == "shot": _vetro_colpito(e)
			continue
		if not resto.is_empty(): await super(resto); resto = []
		if g != game: return
		if viewer in e.seen_by: await _si_spalanca(e)
		if g != game: return
	_ante.ferme = false
	if not resto.is_empty() or events.is_empty(): await super(resto)
	elif g == game: _terreno(); _fog()


func _si_spalanca(e: Dictionary) -> void:
	var g := game; var k := map.board._edge(e.from, e.to); var d := _ante.centro(k); var p: Pedina = pieces[e.unit] if e.unit >= 0 else null; var su := p != null and p.visible
	if e.stato == _ante.stato(k): return
	if e.unit >= 0: rig.look(d)
	if su: p.face(e.to - e.from)
	if e.stato == Porte.Stato.APERTA:
		if su: p.fruga(); await _aspetta(0.30)
		if g != game: return
		_ante.apri(k, e.stato, Mappa.at(e.from)); suoni.suona("mat_crepa", d, -14.0, 0.8); await _aspetta(0.55); return
	if e.calcio:
		if su and p.has_method("rompi"): p.call("rompi"); await _aspetta(GestiZombie.CALCIO)
		elif su: p.fruga(); await _aspetta(0.3)
		if g != game: return
	_ante.apri(k, e.stato, Mappa.at(e.from)); suoni.suona("mat_crepa", d, 2.0 if e.calcio else -4.0); suoni.suona("mat_asse_1", d); _ag().suona_ritardato("mat_asse_3", 0.35, d, rig.goal)
	if Porte.trasparente(map.board.porte[k].tipo): suoni.suona("mat_vetro", d, -4.0)
	effetti.polvere(Mappa.at(e.to), 1.4)
	if e.calcio: rig.scossa(0.6); _pop(d, "PORTA SFONDATA", ASSE); await _aspetta(0.5)


func _vetro_colpito(e: Dictionary) -> void:
	if viewer in e.seen_by and e.get("target", -1) >= 0: for d in _ante.colpo(pieces[e.unit].position, pieces[e.target].position): suoni.suona("mat_vetro", d, -6.0)


func _refresh() -> void:
	super(); var b := _bp(); var u := _scelto()
	if b == null or _ante == null or u == null or u.team != viewer or not _my_turn() or in_uso >= 0 or sopprime: return
	var p := (map.board as TavolaCarte).porta_chiusa(u.cell, hover)
	if not p.is_empty(): info.visible = true; info.text = _dice_battente(u, hover, p)


func _dice_battente(u: UnitaCarte, c: Vector2i, p: Dictionary) -> String:
	var come := "" if _azione(c).get("type", "") == "apre" else " (O)"; var qui := c in _bp().apribili(u)
	if p.stato == Porte.Stato.CHIAVE: return "PORTA A CHIAVE: " + ("SFONDALA%s, 2 azioni. La sentono tutti" % come if qui else "servono 2 azioni per sfondarla, o una granata")
	return "APRI LA PORTA%s: 1 azione, in silenzio" % come if qui else "PORTA CHIUSA: serve 1 azione per aprirla"


func _draw_over() -> void:
	super()
	if _ante == null or _bp() == null or cover.visible or decisivo.attivo or apertura.attiva or busy: return
	var u := _scelto()
	if u == null or u.team != viewer or not _my_turn(): return
	for d in Board.DIRS:
		var p := (map.board as TavolaCarte).porta_chiusa(u.cell, u.cell + d)
		if p.is_empty(): continue
		var qui := _ante.centro(map.board._edge(u.cell, u.cell + d)) + Vector3(0, 0.75, 0)
		if not rig.cam.is_position_behind(qui): _scritta(("A CHIAVE  •  O, 1 azione" if _bp().costo_porta(u, p.stato) == 1 else "A CHIAVE  •  O, 2 azioni") if p.stato == Porte.Stato.CHIAVE else "APRI  •  O", rig.cam.unproject_position(qui), ASSE if u.ap >= _bp().costo_porta(u, p.stato) else Color(0.6, 0.58, 0.54), 13)
