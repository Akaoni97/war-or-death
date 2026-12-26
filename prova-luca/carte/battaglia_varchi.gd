class_name BattagliaVarchi
extends BattagliaPorte
## La C4 del Guastatore (Cariche) e l'ascia contro i mobili di legno (Legno), sotto a tutte le modalita. Senza Guastatore e senza ascia non cambia niente.
## Azioni nuove, 1 azione l'una:
##   {type = "c4", unit, to}         la attacca al muro tra se e la casella `to`
##   {type = "salta", unit, quale}   fa saltare la sua carica numero `quale` (mie_cariche), da qualunque distanza
##   {type = "disarm", unit, to}     toglie una carica nemica che si vede, da accanto (la stessa azione delle trappole)
##   {type = "spacca", unit, to}     fa a pezzi il mobile di legno accanto. L'ascia non si consuma
## Eventi nuovi:
##   c4 {unit, from, to}   varco {unit, from, to}   ascia {unit, to}   disarm con c4 = true

var c4: Dictionary[int, int] = {}            # Guastatore -> quante gliene restano
var c4_poste: Array[Dictionary] = []         # {di, squadra, a, b, nota}: sta sulla faccia del muro dalla parte di `a`. nota = il nemico l'ha vista
var varchi: Dictionary[Vector3i, bool] = {}  # i muri che non ci sono piu


func _applica(a: Dictionary) -> Array[Dictionary]:
	if is_over: return []
	match a.get("type"):
		"c4": return _attacca(_ready_unit(a.get("unit")) as UnitaCarte, a.get("to"))
		"salta": return _fa_saltare(_ready_unit(a.get("unit")) as UnitaCarte, a.get("quale"))
		"spacca": return _spacca(_ready_unit(a.get("unit")) as UnitaCarte, a.get("to"))
	return super(a)


# --- la C4

func cariche_di(u: Unit) -> int: return 0 if u == null or u.role != Unit.Role.BREACHER else c4.get(u.id, mini(Cariche.QUANTE, Cariche.MASSIMO))


## Le caselle di la dei muri che puo minare adesso.
func minabili(u: UnitaCarte) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if cariche_di(u) < 1 or not _puo(u) or u.ap < Cariche.COSTO: return out
	for d in Board.DIRS:
		var c := u.cell + d
		if Cariche.sfondabile(_tav(), u.cell, c) and _sul_muro(u.cell, c).all(func(x: Dictionary) -> bool: return x.squadra != u.team): out.append(c)
	return out


func _sul_muro(a: Vector2i, b: Vector2i) -> Array[Dictionary]: return c4_poste.filter(func(x: Dictionary) -> bool: return x.a == a and x.b == b or x.a == b and x.b == a)


func _attacca(u: UnitaCarte, to: Variant) -> Array[Dictionary]:
	if u == null or not to is Vector2i or to not in minabili(u): return []
	u.ap -= Cariche.COSTO; c4[u.id] = cariche_di(u) - 1; c4_poste.append({di = u.id, squadra = u.team, a = u.cell, b = to, nota = false})
	var ev: Array[Dictionary] = [{type = "c4", unit = u.id, from = u.cell, to = to, seen_by = _chi_vede(u)}]
	_guarda_cariche(); return ev


## Le sue gia attaccate, nell'ordine in cui le ha messe.
func mie_cariche(u: Unit) -> Array[Dictionary]: return c4_poste.filter(func(x: Dictionary) -> bool: return u != null and x.di == u.id)


func puo_far_saltare(u: UnitaCarte) -> bool: return _puo(u) and u.ap >= Cariche.SCATTO and not mie_cariche(u).is_empty()


## Chi ci va di mezzo.
func presi_da(x: Dictionary) -> Array[Unit]: return units.filter(func(y: Unit) -> bool: return y.is_alive() and (y.cell == x.a or y.cell == x.b))


func _fa_saltare(u: UnitaCarte, quale: Variant) -> Array[Dictionary]:
	if not puo_far_saltare(u) or not quale is int or quale < 0 or quale >= mie_cariche(u).size(): return []
	u.ap -= Cariche.SCATTO
	return _salta(mie_cariche(u)[quale], u)


## Via il muro, i mobili attaccati, e danno a chi ci stava appoggiato.
func _salta(x: Dictionary, u: UnitaCarte) -> Array[Dictionary]:
	var t := _tav(); var k := t._edge(x.a, x.b); var morti := []
	var ev: Array[Dictionary] = [{type = "varco", unit = u.id, from = x.a, to = x.b, seen_by = [0, 1]}]
	for y in _sul_muro(x.a, x.b): c4_poste.erase(y)   # anche quella che l'altro aveva messo sulla stessa parete
	t._walls.erase(k); t.feritoie.erase(k); varchi[k] = true
	for c: Vector2i in [x.a, x.b]: if t.rompibili.has(c): ev.append(_cede(t.rompibili[c], x.b if c == x.a else x.a, true))
	for y: UnitaCarte in presi_da(x):
		var visto := _chi_vede(y); var d := y.subisci(Cariche.DANNO)
		ev.append({type = "hurt", unit = y.id, damage = d.vita, absorbed = d.scudo, seen_by = visto})
		if not y.is_alive(): morti.append(y)
	_muro_giu(x)
	if morti.is_empty(): ev.append_array(_refresh_sight())
	else: _muoiono(morti, ev)
	return ev


## Per chi deve sapere che un muro non c'e piu (BattagliaZombie).
func _muro_giu(_x: Dictionary) -> void: pass


## Le cariche nemiche che conosce: sulla faccia che guarda la casella dove sta, o quella accanto. Per chi ci sta davanti si indica il muro.
func disinnescabili(u: UnitaCarte) -> Array[Vector2i]:
	var out := super(u)
	if c4_poste.is_empty() or u == null or is_over or not u.is_alive() or u.team != current_team or (u.ap < Cariche.COSTO_TOGLIERE and u.role != Unit.Role.ENGINEER): return out
	for x in c4_poste: if x.squadra != u.team and x.nota and _vicina(u.cell, x.a): var c := _dove_tocca(u, x); if c not in out: out.append(c)
	return out


func _dove_tocca(u: Unit, x: Dictionary) -> Vector2i: return x.b if u.cell == x.a else x.a


func carica_da_togliere(u: UnitaCarte, to: Vector2i) -> Dictionary:
	if u == null or trappole_note[u.team].has(to): return {}
	for x in c4_poste: if x.squadra != u.team and x.nota and _vicina(u.cell, x.a) and _dove_tocca(u, x) == to: return x
	return {}


func _disinnesca(id: Variant, to: Variant) -> Array[Dictionary]:
	var u: UnitaCarte = get_unit(id) as UnitaCarte if id is int else null
	var x := carica_da_togliere(u, to) if to is Vector2i else {}
	if x.is_empty() or to not in disinnescabili(u): return super(id, to)
	if u.role != Unit.Role.ENGINEER: u.ap -= Cariche.COSTO_TOGLIERE
	c4_poste.erase(x)
	return [{type = "disarm", unit = u.id, to = to, c4 = true, seen_by = _chi_vede(u)}]


func _refresh_sight() -> Array[Dictionary]: var ev := super(); _guarda_cariche(); return ev
func _guarda_cariche() -> void: for x in c4_poste: if not x.nota and _vede(1 - x.squadra, x.a): x.nota = true


# --- l'ascia

## Ha in mano l'ascia? Lo sa ogni modalita (BattagliaVetri, BattagliaZombie).
func ha_ascia(_u: Unit) -> bool: return false


## I mobili di legno accanto che puo fare a pezzi adesso, per casella.
func spaccabili(u: UnitaCarte) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if u == null or not _puo(u) or u.ap < Legno.COSTO or not ha_ascia(u): return out
	for d in Board.DIRS: var c := u.cell + d; if board.rompibili.has(c) and Legno.di_legno(board.rompibili[c].nome) and _accanto(u.cell, c): out.append(c)
	return out


func _spacca(u: UnitaCarte, to: Variant) -> Array[Dictionary]:
	if u == null or not to is Vector2i or to not in spaccabili(u): return []
	u.ap -= Legno.COSTO; _gira(u, to); var nemico := 1 - u.team; var o: Dictionary = board.rompibili[to]; o.colpi += 1
	var ev: Array[Dictionary] = [{type = "ascia", unit = u.id, to = to, seen_by = _chi_vede(u)}, _cede(o, u.cell, true)]
	if not _visible[nemico].has(u.id): rumori[nemico][u.cell] = u.id; ev.append({type = "noise", unit = u.id, cell = u.cell, seen_by = [nemico]})
	ev.append_array(_refresh_sight()); return ev
