class_name BattagliaTelecamera
extends BattagliaTattica
## La telecamera dell'Esploratore, sopra alle altre regole. I numeri sono in Telecamera.
## Azioni nuove, 1 azione dell'operatore:
##   {type = "camera", unit, to, verso}     la piazza accanto; verso = uno degli otto di Telecamera
##   {type = "camera_take", unit, to}       riprende la propria, da accanto
##   {type = "camera_shot", unit, to}       al posto del tiro: spara a quella nemica
## Eventi nuovi:
##   camera {unit, to, verso}   camera_take {unit, to}   camera_shot {unit, to, hit}   camera_down {to, team}

var camere: Array[Dictionary] = [{}, {}]              # per squadra: {} oppure {cella, verso}
var perse: Array[bool] = [false, false]               # distrutta: non se ne ha un'altra
var camere_note: Array[Vector2i] = [NESSUNA, NESSUNA] # dove ogni squadra sa che c'e quella nemica


func _applica(a: Dictionary) -> Array[Dictionary]:
	if is_over: return []
	var u := _ready_unit(a.get("unit")) as UnitaCarte; var to: Variant = a.get("to")
	match a.get("type"):
		"camera": return _piazza(u, to, a.get("verso"))
		"camera_take": return _riprendi(u, to)
		"camera_shot": return _spara_camera(u, to)
	return super(a)


# --- cosa vede

func camera_vede(t: int, c: Vector2i) -> bool:
	var k := camere[t]
	return not k.is_empty() and Telecamera.inquadra(k.cella, k.verso, c) and board.si_distingue(k.cella, c) and board.has_line_of_sight(k.cella, c)


func _vede(t: int, c: Vector2i) -> bool: return super(t, c) or camera_vede(t, c)


func _refresh_sight() -> Array[Dictionary]:
	var ev := super()
	for t in 2:
		var c: Vector2i = camere[1 - t].get("cella", NESSUNA)
		if camere_note[t] != NESSUNA and camere_note[t] != c and _vede(t, camere_note[t]): camere_note[t] = NESSUNA
		if c != NESSUNA and _vede(t, c): camere_note[t] = c
	return ev


# --- piazzare e riprendere

func ha_camera(u: UnitaCarte) -> bool: return u != null and u.role == Unit.Role.SCOUT and camere[u.team].is_empty() and not perse[u.team]


func _camera_su(c: Vector2i) -> bool: return camere.any(func(k: Dictionary) -> bool: return not k.is_empty() and k.cella == c)


## Una nemica che non si conosce non si puo scartare senza tradirla: ma accanto la si vede sempre.
func posti_camera(u: UnitaCarte) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if not ha_camera(u) or not _puo(u) or u.ap < Telecamera.COSTO: return out
	for c in Carte.area(u.cell, 1, board): if _piazzabile(u, c) and not _camera_su(c) and c != arma_cella: out.append(c)
	return out


func _piazza(u: UnitaCarte, to: Variant, verso: Variant) -> Array[Dictionary]:
	if u == null or not to is Vector2i or not verso is Vector2i or verso not in Telecamera.versi() or to not in posti_camera(u): return []
	u.ap -= Telecamera.COSTO; camere[u.team] = {cella = to, verso = verso}
	var ev: Array[Dictionary] = [{type = "camera", unit = u.id, to = to, verso = verso, seen_by = _chi_vede(u)}]
	ev.append_array(_refresh_sight()); return ev


func riprendibile(u: UnitaCarte) -> Vector2i:
	if not _puo(u) or u.role != Unit.Role.SCOUT or u.ap < Telecamera.COSTO or camere[u.team].is_empty(): return NESSUNA
	var c: Vector2i = camere[u.team].cella; return c if _vicina(u.cell, c) else NESSUNA


func _riprendi(u: UnitaCarte, to: Variant) -> Array[Dictionary]:
	if u == null or not to is Vector2i or to == NESSUNA or to != riprendibile(u): return []
	u.ap -= Telecamera.COSTO; camere[u.team] = {}
	var ev: Array[Dictionary] = [{type = "camera_take", unit = u.id, to = to, seen_by = _chi_vede(u)}]
	ev.append_array(_refresh_sight()); return ev


# --- distruggerla

## Come tiro_barile: vuoto se non si puo.
func tiro_camera(u: UnitaCarte, c: Vector2i) -> Dictionary:
	if not _puo(u) or u.has_shot or c == NESSUNA or camere_note[u.team] != c or not _a_tiro(u, c): return {}
	return {chance = Carte.MIRA_PERCENTO if u.mira else int(u.imbracciata().mira)}


func _spara_camera(u: UnitaCarte, to: Variant) -> Array[Dictionary]:
	if u == null or not to is Vector2i: return []
	var p := tiro_camera(u, to)
	if p.is_empty(): return []
	u.ap -= 1; u.has_shot = true; u.mira = false; u.perforante = false; var t := 1 - u.team
	# ricordata ma gia portata via: il colpo va a vuoto, e ora lo sa
	var c_e: bool = camere[t].get("cella", NESSUNA) == to
	var hit := _rng.randi_range(1, 100) <= int(p.chance) and c_e
	var ev: Array[Dictionary] = [{type = "camera_shot", unit = u.id, to = to, hit = hit, muto = u.imbracciata().muta, seen_by = [0, 1]}]
	if not c_e: camere_note[u.team] = NESSUNA
	if hit: _rompi(t, ev)
	_sparo_sentito(u, ev, ev[0].muto); return ev


func _rompi(t: int, ev: Array[Dictionary]) -> void:
	var c: Vector2i = camere[t].cella; camere[t] = {}; perse[t] = true; camere_note[1 - t] = NESSUNA
	ev.append({type = "camera_down", to = c, team = t, seen_by = [0, 1]}); ev.append_array(_refresh_sight())


## Granate e barili la distruggono, anche la propria.
func _esplode(centro: Vector2i) -> Array[Dictionary]:
	var ev := super(centro); var zona := area_granata(centro)
	for t in 2: if not camere[t].is_empty() and camere[t].cella in zona: _rompi(t, ev)
	return ev


func _non_chiude(c: Vector2i) -> bool: return not _camera_su(c) and super(c)
