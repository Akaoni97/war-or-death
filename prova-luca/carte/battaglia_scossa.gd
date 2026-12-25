class_name BattagliaScossa
extends BattagliaBottino
## L'ONDA D'URTO nella Sopravvivenza zombie (Luca, 25/12/2026): granate e barili spingono di una casella chi resta in piedi, vivi e morti.
## Le regole e i numeri sono quelli del DeathMatch (Urto). In piu: i grossi non si spostano (BattagliaRazze._grosso), il cane robot conta come uno in mezzo, il carrellista spostato perde la mira.
## Lo scoppio del gonfio non passa di qui (BattagliaOrda._fa_bum): fa male ma non spinge.
## Evento: push {unit, from, to, esito, contro}, come in BattagliaFisica. Il push del bestione ha `target` e non ha `esito`.
## hurt porta `urto` = l'esito della spinta.


## Chi sta dove. Con una squadra: solo quello che lei sa.
func posizioni(per := NONE) -> Dictionary:
	var out := {}
	for u in units: if u.is_alive() and (per == NONE or u.team == per or _visible[per].has(u.id)): out[u.cell] = u.id
	return out


## Cosa succede a `x` con uno scoppio in `centro` (vedi Urto.esito). Vuoto = non si muove. La usa anche l'anteprima.
func spinta(x: UnitaCarte, centro: Vector2i, chi: Dictionary) -> Dictionary:
	if _grosso(x): return {}
	var p := Urto.esito(board, centro, x.cell, chi)
	if p.get("esito", "") in ["libero", "cade"] and _ingombra(p.to): p.esito = "soldato"; p.contro = NONE; p.danno = Urto.CONTRO; p.to = x.cell + (x.cell - centro).sign()
	return p


## Qualcosa che sta in mezzo e non e un'unita: il cane robot (BattagliaMana).
func _ingombra(_c: Vector2i) -> bool: return false
func _urtato(_c: Vector2i, _da: Unit, _ev: Array[Dictionary]) -> void: pass


func _esplode(centro: Vector2i) -> Array[Dictionary]:
	var zona := area_granata(centro); var ev := super(centro); var chi: Array = units.filter(func(x: Unit) -> bool: return x.is_alive() and x.cell in zona)
	for x: UnitaCarte in chi: if not is_over and x.is_alive() and x.cell in zona: _sbalza(x, centro, ev)
	return ev


func _sbalza(x: UnitaCarte, centro: Vector2i, ev: Array[Dictionary]) -> void:
	var p := spinta(x, centro, posizioni())
	if p.is_empty(): return
	var da := x.cell; var vola: bool = p.esito in ["libero", "cade"]; var visto := _chi_vede(x)
	ev.append({type = "push", unit = x.id, from = da, to = p.to if vola else da, esito = p.esito, contro = p.get("contro", NONE), seen_by = visto})
	if vola:
		x.cell = p.to; x.guardia = false; x.reazione = 0; x.attorno = false; if x is UnitaZombie: (x as UnitaZombie).carica = Vector2i.ZERO
		var vista := _refresh_sight()
		for t in _chi_vede(x): if t not in visto: visto.append(t)
		ev.append_array(vista)
	if p.danno > 0: _contuso(x, p.danno, p.esito, ev)
	match p.esito:
		"riparo": if board.rompibili.has(p.to): var o: Dictionary = board.rompibili[p.to]; o.colpi += 1; ev.append(_cede(o, centro, o.colpi >= Carte.RIPARO_REGGE))
		"soldato":
			if is_over: return
			if p.contro == NONE: _urtato(p.to, x, ev)
			else: _contuso(units[p.contro], p.danno, "soldato", ev)
		"libero", "cade": if x.is_alive() and not is_over: _atterra(x, da, ev)


## Sbatte. Chi muore cosi e morto di uno scoppio: il finto morto non finge.
func _contuso(x: UnitaCarte, danno: int, esito: String, ev: Array[Dictionary]) -> void:
	_sul_serio([x], true); var d := x.subisci(danno); ev.append({type = "hurt", unit = x.id, damage = d.vita, absorbed = d.scudo, urto = esito, seen_by = _chi_vede(x)})
	if not x.is_alive(): _muoiono([x], ev)
	_sul_serio([x], false)


## Trappole, fuoco e acido lo prendono come se ci fosse entrato. Le guardie no: non e un passo suo.
func _atterra(x: UnitaCarte, da: Vector2i, ev: Array[Dictionary]) -> void:
	var guardie := living(1 - x.team).filter(func(g: UnitaCarte) -> bool: return g.guardia)
	for g: UnitaCarte in guardie: g.guardia = false
	_passo(x, da, ev)
	for g: UnitaCarte in guardie: g.guardia = g.is_alive()
