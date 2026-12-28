class_name BattagliaZaino
extends BattagliaTelecamera
## Lo zaino da raccogliere, sotto a Zombie, Difendi o Muori ed Estrazione. Numeri in Zaino. Nelle altre modalita `_metti_zaini` non viene chiamata e non cambia niente.
## Azione nuova, Zaino.COSTO azioni:
##   {type = "borsa", unit, to}      raccoglie uno zaino da terra, con quello che c'e dentro
## La roba dello zaino si usa come le carte: {type = "card", unit, card = Zaino.DA + casella, to}, e costa lo stesso.
## Cibo e cure ci finiscono da soli. Eventi nuovi:
##   zaino_trovato {unit, to}   zaino_a_terra {unit, to}   zaino_preso {unit, to}

var borse: Dictionary[Vector2i, Array] = {}        # casella -> zaini a terra, ognuno con la sua roba
var borse_note: Dictionary[Vector2i, bool] = {}    # quelli che la squadra ha visto
var zaini_in: Dictionary[Vector2i, bool] = {}      # dove si fruga e c'e dentro uno zaino: lo sa solo chi apre
var zaini_fuori := 0                               # quanti ne mancano ancora, da trovare addosso ai morti
var _dado_z := RandomNumberGenerator.new()


## Uno in un mobile, preferendo gli armadietti; gli altri addosso a qualcuno.
func _metti_zaini(sd: int, armadietti: Array, altri: Array) -> void:
	_dado_z.seed = hash([sd, "zaini"]); zaini_fuori = Zaino.QUANTI
	var dove := armadietti if not armadietti.is_empty() else altri
	if dove.is_empty(): return
	zaini_in[dove[_dado_z.randi_range(0, dove.size() - 1)]] = true; zaini_fuori -= 1


func borse_vicine(u: UnitaCarte) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if u == null or u.team != 0 or not _puo(u) or u.ha_zaino or u.ap < Zaino.COSTO: return out
	for c in borse: if borse_note.has(c) and _vicina(u.cell, c) and (c == u.cell or not _is_occupied(c)): out.append(c)
	return out


func apply(a: Dictionary) -> Array[Dictionary]:
	var ev := super(a)
	if ev.is_empty(): return ev
	_cerca_zaino(ev)
	for u: UnitaCarte in units: if u.ha_zaino: _riponi(u)
	for c in borse: if not borse_note.has(c) and _vede(0, c): borse_note[c] = true
	return ev


func _applica(a: Dictionary) -> Array[Dictionary]:
	if a.get("type") == "borsa": return [] if is_over else _prendi_borsa(_ready_unit(a.get("unit")) as UnitaCarte, a.get("to"))
	return super(a)


func _prendi_borsa(u: UnitaCarte, to: Variant) -> Array[Dictionary]:
	if u == null or not to is Vector2i or to not in borse_vicine(u): return []
	u.ap -= Zaino.COSTO; u.ha_zaino = true; u.zaino.assign(borse[to].pop_back())
	if borse[to].is_empty(): borse.erase(to); borse_note.erase(to)
	return [{type = "zaino_preso", unit = u.id, to = to, seen_by = _chi_vede(u)}]


## Chi ha appena frugato ha trovato anche uno zaino? Chi ne ha gia uno lo lascia ai suoi piedi, per un compagno.
func _cerca_zaino(ev: Array[Dictionary]) -> void:
	for e: Dictionary in ev.duplicate():
		var c := false
		if e.type == "search" and zaini_in.has(e.to): zaini_in.erase(e.to); c = true
		elif e.type == "loot" and e.has("corpo") and zaini_fuori > 0 and _dado_z.randi_range(1, 100) <= Zaino.ADDOSSO: zaini_fuori -= 1; c = true
		if not c: continue
		var u := units[e.unit] as UnitaCarte
		ev.append({type = "zaino_trovato", unit = u.id, to = e.to, seen_by = _chi_vede(u)})
		if u.ha_zaino or not u.is_alive(): _posa_borsa(u.cell, []); ev.append({type = "zaino_a_terra", unit = u.id, to = u.cell, seen_by = [0]})
		else: u.ha_zaino = true


func _posa_borsa(c: Vector2i, roba: Array) -> void:
	if not borse.has(c): borse[c] = []
	borse[c].append(roba)
	if _vede(0, c): borse_note[c] = true


func _riponi(u: UnitaCarte) -> void:
	for i in range(u.mano.size() - 1, -1, -1): if Zaino.entra(u, u.mano[i]): u.zaino.append(u.mano.pop_at(i))


func _cade(x: UnitaCarte) -> void:
	if x.ha_zaino: _posa_borsa(x.cell, x.zaino.duplicate()); x.zaino.clear(); x.ha_zaino = false; if x.team == 0: borse_note[x.cell] = true
	super(x)
