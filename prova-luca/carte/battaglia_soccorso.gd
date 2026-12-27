class_name BattagliaSoccorso
extends BattagliaTelecamera
## Il punto di stabilizzazione del Medico tattico, sotto a tutte le modalita. Numeri in Soccorso. Senza di lui non cambia niente.
## Azioni nuove:
##   {type = "inginocchia", unit}   apre il kit e resta li
##   {type = "rialza", unit}        lo chiude e torna un soldato come gli altri
## Finche e in ginocchio non fa altro: non si muove, non spara, non sta di guardia, non usa carte.
## Eventi nuovi:
##   inginocchia {unit, ritardo}   rialza {unit}   interrotto {unit}
##   stabilizza {unit, chi, quanto}   a inizio turno: chi = chi ha ripreso vita. Se non cura ancora: chi vuoto, ritardo = turni che mancano

var soccorsi: Dictionary[int, Dictionary] = {}     # chi e in ginocchio -> {cella, ritardo}


# --- com'e adesso

func in_soccorso(u: Unit) -> bool: return u != null and soccorsi.has(u.id) and u.is_alive()


## Turni di squadra che mancano alla prima cura, oltre a quello che sta per cominciare.
func ritardo_di(u: Unit) -> int: return soccorsi[u.id].ritardo if in_soccorso(u) else 0


func puo_soccorrere(u: UnitaCarte) -> bool: return Soccorso.suo(u) and not in_soccorso(u) and _puo(u) and u.ap >= Soccorso.COSTO and not _bloccato(u)
func puo_rialzarsi(u: UnitaCarte) -> bool: return in_soccorso(u) and super._puo(u) and u.ap >= Soccorso.COSTO


## Qualcuno lo tiene: gli zombie (BattagliaZombie).
func _bloccato(_u: Unit) -> bool: return false


## Le caselle del punto: le otto attorno, ma non dietro un muro.
func punto(c: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for y in range(-1, 2): for x in range(-1, 2):
		var q := c + Vector2i(x, y)
		if q != c and board.in_bounds(q) and board.is_walkable(q) and _accanto(c, q): out.append(q)
	return out


## Chi e nel punto. Lui no, e il cane robot nemmeno: non ha vita da ricucire.
func nel_punto(u: Unit, da := NESSUNA) -> Array[Unit]:
	var c := u.cell if da == NESSUNA else da
	return living(u.team).filter(func(x: Unit) -> bool: return x != u and x is UnitaCarte and not x is UnitaCane and _accanto(c, x.cell))


func da_curare(u: Unit) -> Array[Unit]: return nel_punto(u).filter(func(x: UnitaCarte) -> bool: return x.hp < x.max_hp)


# --- mani occupate

func _puo(u: UnitaCarte) -> bool: return super(u) and not in_soccorso(u)
func _ready_unit(id: Variant) -> Unit: var u := super(id); return null if in_soccorso(u) else u
func preview_shot(unit: Unit, target: Unit) -> Dictionary: return {} if in_soccorso(unit) else super(unit, target)


func bersagli(u: UnitaCarte, id: int) -> Array[Vector2i]:
	if in_soccorso(u): return []
	return super(u, id)


func puo_girarsi(u: UnitaCarte) -> bool: return not in_soccorso(u) and super(u)
func puo_guardarsi(u: UnitaCarte) -> bool: return not in_soccorso(u) and super(u)


func disinnescabili(u: UnitaCarte) -> Array[Vector2i]:
	if in_soccorso(u): return []
	return super(u)


func reachable(unit: Unit) -> Dictionary[Vector2i, Vector2i]:
	if in_soccorso(unit): return {unit.cell: unit.cell}
	return super(unit)


func _applica(a: Dictionary) -> Array[Dictionary]:
	if is_over: return []
	var u: UnitaCarte = get_unit(a.unit) as UnitaCarte if a.get("unit") is int else null
	match a.get("type"):
		"inginocchia": return _inginocchia(u)
		"rialza": return _in_piedi(u)
	if in_soccorso(u): return []
	return super(a)


func _inginocchia(u: UnitaCarte) -> Array[Dictionary]:
	if not puo_soccorrere(u): return []
	var tardi := Soccorso.RITARDO if Soccorso.trafelato(u) else 0
	u.ap -= Soccorso.COSTO; u.guardia = false; u.reazione = 0; u.attorno = false; soccorsi[u.id] = {cella = u.cell, ritardo = tardi}
	var ev: Array[Dictionary] = [{type = "inginocchia", unit = u.id, ritardo = tardi, seen_by = _chi_vede(u)}]
	_si_sente(u, ev); ev.append_array(_refresh_sight()); return ev


func _in_piedi(u: UnitaCarte) -> Array[Dictionary]:
	if not puo_rialzarsi(u): return []
	u.ap -= Soccorso.COSTO; soccorsi.erase(u.id); return [{type = "rialza", unit = u.id, seen_by = _chi_vede(u)}]


## Forbici, bende, voci: chi e vicino capisce dove sono.
func _si_sente(u: UnitaCarte, ev: Array[Dictionary]) -> void:
	var t := 1 - u.team; var sentito := not _visible[t].has(u.id) and living(t).any(func(x: Unit) -> bool: return (x.cell - u.cell).length_squared() <= Carte.RUMORE_RAGGIO ** 2)
	if sentito: rumori[t][u.cell] = u.id
	ev.append({type = "noise", unit = u.id, cell = u.cell, seen_by = [0, 1] if sentito else [u.team]})


# --- si interrompe: spinto, afferrato, preso da uno scoppio, dal fuoco o da uno stordente

func apply(a: Dictionary) -> Array[Dictionary]:
	var ev := super(a); _interrompi(ev); return ev


func _interrompi(ev: Array[Dictionary]) -> void:
	for id: int in soccorsi.keys():
		var u := get_unit(id)
		if not u.is_alive(): soccorsi.erase(id); continue
		if u.cell == soccorsi[id].cella and not _bloccato(u) and not ev.any(_lo_prende.bind(id)): continue
		soccorsi.erase(id); ev.append({type = "interrotto", unit = id, seen_by = _chi_vede(u)})


static func _lo_prende(e: Dictionary, id: int) -> bool:
	match e.type:
		"hurt": return e.unit == id and not e.has("trapassa") and e.get("causa", "") not in Soccorso.NON_INTERROMPE
		"push": return e.get("target", e.unit) == id
		"stordito": return id in e.chi
	return false


# --- a inizio turno

func _end_turn() -> Array[Dictionary]:
	var ev := super()
	if is_over: return ev
	_interrompi(ev)   # chi brucia non cura nessuno
	for id: int in soccorsi:
		var u := get_unit(id) as UnitaCarte
		if u.team != current_team: continue
		if soccorsi[id].ritardo > 0:
			soccorsi[id].ritardo -= 1; ev.append({type = "stabilizza", unit = id, chi = [], quanto = 0, ritardo = soccorsi[id].ritardo + 1, seen_by = [u.team]}); continue
		var chi: Array[int] = []
		for x: UnitaCarte in da_curare(u): x.hp = mini(x.max_hp, x.hp + Soccorso.VITA); chi.append(x.id)
		if chi.is_empty(): continue
		ev.append({type = "stabilizza", unit = id, chi = chi, quanto = Soccorso.VITA, ritardo = 0, seen_by = [0, 1]}); _si_sente(u, ev)
	return ev
