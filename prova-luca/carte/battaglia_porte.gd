class_name BattagliaPorte
extends BattagliaTattica
## Le porte (Porte), sotto a tutte le modalita. Senza porte in tavola non cambia niente.
## Azione nuova: {type = "apre", unit, to}   to = la casella di la. Accostata: 1 azione e nessuno sente. A chiave: 2 azioni a calci, 1 col piede di porco, e la sentono tutti
## Evento nuovo: battente {unit, from, to, stato, calcio}   unit = -1 se l'ha buttata giu uno scoppio

var porte_note: Array[Dictionary] = [{}, {}]   # per squadra: bordo -> lo stato che ha visto l'ultima volta


func _applica(a: Dictionary) -> Array[Dictionary]:
	if a.get("type") == "apre" and not is_over: return _apre_porta(_ready_unit(a.get("unit")) as UnitaCarte, a.get("to"))
	return super(a)


func costo_porta(u: Unit, stato: int) -> int: return Arsenale.FORZA if stato == Porte.Stato.CHIAVE and ha_piede(u) else Porte.COSTO[stato]


## Le caselle oltre le porte chiuse che ha accanto e che puo aprire adesso.
func apribili(u: UnitaCarte) -> Array[Vector2i]:
	var out: Array[Vector2i] = []; var t := _tav()
	if t == null or t.porte.is_empty() or not _puo(u): return out
	for d in Board.DIRS: var p := t.porta_chiusa(u.cell, u.cell + d); if not p.is_empty() and u.ap >= costo_porta(u, p.stato): out.append(u.cell + d)
	return out


func _apre_porta(u: UnitaCarte, to: Variant) -> Array[Dictionary]:
	if u == null or not to is Vector2i or to not in apribili(u): return []
	var p := _tav().porta_chiusa(u.cell, to); var calcio: bool = p.stato == Porte.Stato.CHIAVE; var visto := [0, 1]
	if not calcio: visto = visto.filter(func(t: int) -> bool: return t == u.team or _vede(t, p.a) or _vede(t, p.b))
	u.ap -= costo_porta(u, p.stato); _gira(u, to); _spalanca(p, Porte.Stato.GIU if calcio else Porte.Stato.APERTA)
	var vista := _refresh_sight(); var nemico := 1 - u.team
	for t in [0, 1]: if t not in visto and (_vede(t, p.a) or _vede(t, p.b)): visto.append(t)
	var ev: Array[Dictionary] = [{type = "battente", unit = u.id, from = u.cell, to = to, stato = p.stato, calcio = calcio, seen_by = visto}]
	if calcio and not _visible[nemico].has(u.id): rumori[nemico][u.cell] = u.id; ev.append({type = "noise", unit = u.id, cell = u.cell, seen_by = [nemico]})
	ev.append_array(vista); return ev


## Per chi deve sapere che una porta non c'e piu (BattagliaZombie).
func _spalanca(p: Dictionary, stato: Porte.Stato) -> void: _tav().apri_porta(p.a, p.b, stato)


## Uno scoppio si porta via le porte che tocca, aperte o chiuse.
func _esplode(centro: Vector2i) -> Array[Dictionary]:
	var t := _tav()
	if t.porte.is_empty(): return super(centro)
	var zona := area_granata(centro); var ev := super(centro); var giu := false
	for p: Dictionary in t.porte.values():
		if p.stato == Porte.Stato.GIU or not (p.a in zona or p.b in zona): continue
		var a: Vector2i = p.a; var b: Vector2i = p.b
		if (a - centro).length_squared() > (b - centro).length_squared(): a = p.b; b = p.a
		_spalanca(p, Porte.Stato.GIU); giu = true; ev.append({type = "battente", unit = -1, from = a, to = b, stato = Porte.Stato.GIU, calcio = false, seen_by = [0, 1]})
	if giu: for n in porte_note: for k in t.porte: if t.porte[k].stato == Porte.Stato.GIU: n[k] = Porte.Stato.GIU
	if giu and not is_over: ev.append_array(_refresh_sight())
	return ev


func _refresh_sight() -> Array[Dictionary]:
	var ev := super(); var t := _tav()
	if t != null and not t.porte.is_empty(): _guarda_porte(t)
	return ev


## All'inizio si sa com'e ogni porta. Poi cambia solo per chi la vede; una sfondata la sentono tutti.
func _guarda_porte(t: TavolaCarte) -> void:
	for squadra in 2:
		for k in t.porte:
			var p := t.porte[k]
			if not porte_note[squadra].has(k) or p.stato == Porte.Stato.GIU or _vede(squadra, p.a) or _vede(squadra, p.b): porte_note[squadra][k] = p.stato


## Davanti a una porta non si posa niente che resti: ne casse cadute dal cielo ne torrette, o la stanza diventa una tomba.
func _non_chiude(c: Vector2i) -> bool: return super(c) and not (_tav() != null and _tav().porte.values().any(func(p: Dictionary) -> bool: return c == p.a or c == p.b))
