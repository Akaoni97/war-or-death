class_name BattagliaColosso
extends BattagliaMana
## BattagliaMana piu il COLOSSO: un corpo di nove caselle, tre mutanti senza gambe che gli crescono addosso e che poi tira. Numeri in Colosso.
##
## La sua casella (`cell`) e il centro. I tre attaccati sono unita vere, ognuna sulla sua casella del corpo: si mirano e si colpiscono come tutti.
## Azioni nuove, 1 azione, solo sue:
##   {type = "incede", unit, to}       una casella, buttando giu quello che c'e: se ha dovuto sfondare il turno finisce li
##   {type = "schianto", unit, target}
## Eventi nuovi:
##   colosso_cresce {unit, chi}   chi = i bozzi appena spuntati    colosso_nasce {unit, chi}   i bozzi sono diventati mutanti
##   colosso_lancia {unit, chi, posto, from, to, target}           colosso_sfonda {unit, celle, bordi: [[a, b]], cose: [[nome, celle]]}
##   colosso_schianto {unit, target, damage, absorbed}, poi un push come quello del bestione

var _centro := NESSUNA            # dove sta: `cell` si sposta un attimo sul bordo quando gli si spara (_di_lui)
var _giro := 0                    # turni dei morti passati dall'ultimo lancio


func colosso() -> UnitaZombie:
	for u in units: if u is UnitaZombie and u.is_alive() and (u as UnitaZombie).tipo == Zombie.Tipo.COLOSSO: return u
	return null


static func attaccato(u: Unit) -> bool: return u is UnitaZombie and (u as UnitaZombie).tipo == Zombie.Tipo.BOZZO
static func grande(u: Unit) -> bool: return u is UnitaZombie and (u as UnitaZombie).tipo == Zombie.Tipo.COLOSSO
func attaccati() -> Array[UnitaZombie]:
	var out: Array[UnitaZombie] = []
	for u in living(1): if attaccato(u): out.append(u)
	return out
func a_terra_mutanti() -> int: return living(1).filter(func(u: UnitaZombie) -> bool: return u.tipo == Zombie.Tipo.MOZZATO).size()
## Chi c'e in quella casella del corpo: un mutante attaccato, o lui.
func di_chi(c: Vector2i) -> UnitaZombie:
	for z in attaccati(): if z.cell == c: return z
	var b := colosso(); return b if b != null and c in _corpo() else null


# --- nove caselle

func _corpo() -> Array[Vector2i]: return Colosso.corpo(_centro)

func _is_occupied(c: Vector2i) -> bool: var b := colosso(); return super(c) or (b != null and c in _corpo())


func _ingombra(c: Vector2i) -> bool: var b := colosso(); return super(c) or (b != null and c in _corpo())


## Gli altri gli girano attorno. La squadra solo se lo vede.
func reachable(unit: Unit) -> Dictionary[Vector2i, Vector2i]:
	var b := colosso()
	if b == null or unit == b or (unit.team == 0 and not _visible[0].has(b.id)): return super(unit)
	var pieni := _corpo().filter(func(c: Vector2i) -> bool: return not board.is_crate(c))
	for c: Vector2i in pieni: board._crates[c] = true
	var out := super(unit)
	for c: Vector2i in pieni: board._crates.erase(c)
	return out


## Si vede tutto intero appena se ne vede un pezzo, e quello che ha addosso con lui.
func _ancora_visto(t: int, e: Unit) -> bool:
	if super(t, e): return true
	if t != 0 or not (grande(e) or attaccato(e)): return false
	var b := colosso(); return b != null and _corpo().any(func(c: Vector2i) -> bool: return _vede(0, c))


## Il pezzo di lui piu vicino a chi spara, fra quelli in vista.
func _di_lui(u: Unit, b: Unit) -> Vector2i:
	var meglio := b.cell; var meno := 1 << 30
	for c in _corpo(): var d := (c - u.cell).length_squared(); if d < meno and board.has_line_of_sight(u.cell, c): meno = d; meglio = c
	return meglio


func tiro_noto(unit: Unit, target: Unit) -> Dictionary:
	if unit == null or not grande(target): return super(unit, target)
	var qui := target.cell; target.cell = _di_lui(unit, target); var p := super(unit, target); target.cell = qui; return p


func motivi_tiro(u: Unit, t: Unit) -> Array:
	if not grande(t): return super(u, t)
	var qui := t.cell; t.cell = _di_lui(u, t); var out := super(u, t); t.cell = qui; return out


func percento_da(u: Unit, da: Vector2i, t: Unit) -> int:
	if not grande(t): return super(u, da, t)
	var qui := t.cell; t.cell = _di_lui(u, t); var n := super(u, da, t); t.cell = qui; return n


func _shoot(unit: Unit, target_id: Variant) -> Array[Dictionary]:
	var t := get_unit(target_id) if target_id is int else null
	if unit == null or not grande(t): return super(unit, target_id)
	var qui := t.cell; t.cell = _di_lui(unit, t); var ev := super(unit, target_id); t.cell = qui; return ev


func _colpo_di_guardia(g: UnitaCarte, t: UnitaCarte, ev: Array[Dictionary], percento := Carte.GUARDIA_PERCENTO, modo := "guardia") -> void:
	if not grande(t): super(g, t, ev, percento, modo); return
	var qui := t.cell; t.cell = _di_lui(g, t); super(g, t, ev, percento, modo); t.cell = qui


func accoltellabili(u: UnitaCarte) -> Array[Unit]:
	var out := super(u); var b := colosso()
	if b != null and b not in out and _puo(u) and u.team == 0 and u.ap >= Coltello.COSTO and not u.accoltellato and _visible[0].has(b.id) and tocca(b, u.cell): out.append(b)
	return out


## Da li gli si arriva addosso, e lui ci arriva.
func tocca(b: Unit, c: Vector2i) -> bool: return _corpo().any(func(q: Vector2i) -> bool: return _vicina(q, c))


## Uno scoppio che lo prende solo di striscio lo prende lo stesso, una volta.
func _esplode(centro: Vector2i) -> Array[Dictionary]:
	var zona := area_granata(centro); var ev := super(centro); var b := colosso()
	if b != null and not is_over and b.cell not in zona and _corpo().any(func(c: Vector2i) -> bool: return c in zona): _contuso(b, Carte.GRANATA_DANNO, "scoppio", ev)
	return ev


func spinta(x: UnitaCarte, centro: Vector2i, chi: Dictionary) -> Dictionary: return {} if attaccato(x) else super(x, centro, chi)


# --- arriva

func rimasti() -> int: return super() - attaccati().size()


func _arriva_il_capo(ev: Array[Dictionary]) -> void:
	if _fermi or _capi.is_empty() or _capi[0] != Zombie.Tipo.COLOSSO: super(ev); return
	var dove := _da_dove()
	if dove == NESSUNA: return
	_capi.pop_front(); var z := _nuovo(Zombie.Tipo.COLOSSO, dove); z.tasche = {}; z.start_turn(); z.ap = 0; z.meta = _il_piu_vicino(z.cell); z.verso = _guarda_a(z, z.meta); _giro = 0
	_abbatte_tutto(z, Colosso.corpo(dove), ev); _svetta(z)
	for x: UnitaCarte in units: if x != z and x.is_alive() and x.cell in Colosso.corpo(dove): _scansa(x, Colosso.corpo(dove), ev)
	ev.append({type = "boss", unit = z.id, tipo = z.tipo, seen_by = [0, 1]}); _rimpiazza(z, ev); ev.append_array(_refresh_sight())


## Dal bordo, dove ci sta intero, lontano dalla squadra ma non dall'altra parte del mondo.
func _da_dove() -> Vector2i:
	var miei: Array[Vector2i] = []; for u in living(0): miei.append(u.cell)
	var s := board.size; var meglio := NESSUNA; var meno := 1 << 30
	for y in range(1, s.y - 1): for x in range(1, s.x - 1):
		var c := Vector2i(x, y)
		if (x > 1 and y > 1 and x < s.x - 2 and y < s.y - 2) or not Colosso.ci_sta(board, c): continue
		var celle := Colosso.corpo(c); var vicino := 999
		for m in miei: vicino = mini(vicino, maxi(absi(m.x - x), absi(m.y - y)))
		if vicino < 3 or celle.any(func(q: Vector2i) -> bool: return units.any(func(u: UnitaCarte) -> bool: return u.cell == q and u.team == 0 and u.a_terra > 0)): continue
		var o := Colosso.ostacoli(_tav(), celle); var v: int = absi(vicino - Zombie.LONTANI) * 10 + (o.bordi.size() + o.pieni.size()) * 4 + (6 if celle.any(func(q: Vector2i) -> bool: return _vede(0, q)) else 0) + _rng.randi_range(0, 9)
		if v < meno: meno = v; meglio = c
	return meglio


static func _guarda_a(z: Unit, c: Vector2i) -> Vector2i: var d := c - z.cell; return Vector2i(signi(d.x), 0) if absi(d.x) >= absi(d.y) and d.x != 0 else Vector2i(0, signi(d.y)) if d.y != 0 else Vector2i.RIGHT


# --- i mutanti: uno per posto, sempre

## I bozzi nuovi dove non c'e nessuno.
func _rimpiazza(b: UnitaZombie, ev: Array[Dictionary]) -> void:
	var presi := attaccati().map(func(z: UnitaZombie) -> int: return z.attacco); var nuovi := []
	for i in Colosso.POSTI:
		if i in presi: continue
		var z := _nuovo(Zombie.Tipo.BOZZO, Colosso.posto(b.cell, b.verso, i)); z.attacco = i; z.maturo = false; z.max_hp = Colosso.BOZZO_VITA; z.hp = z.max_hp; nuovi.append(z.id)
	if not nuovi.is_empty(): ev.append({type = "colosso_cresce", unit = b.id, chi = nuovi, seen_by = _chi_vede(b)})


## Un turno i bozzi diventano mutanti, quello dopo li tira: tutti tranne uno, a caso. Se non ha nessuno a tiro li tiene.
func _ciclo(b: UnitaZombie, ev: Array[Dictionary]) -> void:
	_giro += 1
	if _giro < Colosso.LANCIO:
		var nati := []
		for z in attaccati(): if not z.maturo: z.maturo = true; z.hp += Colosso.MUTANTE_VITA - z.max_hp; z.max_hp = Colosso.MUTANTE_VITA; nati.append(z.id)
		if not nati.is_empty(): ev.append({type = "colosso_nasce", unit = b.id, chi = nati, seen_by = _chi_vede(b)})
		return
	var pronti := attaccati().filter(func(z: UnitaZombie) -> bool: return z.maturo)
	if pronti.size() > 0: pronti.remove_at(_rng.randi_range(0, pronti.size() - 1))
	for z: UnitaZombie in pronti.slice(0, maxi(0, Colosso.A_TERRA_MASSIMI - a_terra_mutanti())): _lancia(b, z, ev)
	_giro = 0; _rimpiazza(b, ev)


func _lancia(b: UnitaZombie, z: UnitaZombie, ev: Array[Dictionary]) -> void:
	var chi := living(0).filter(func(x: Unit) -> bool: return (x.cell - b.cell).length_squared() <= Colosso.GITTATA ** 2 and not _coperta(x))
	if chi.is_empty(): return
	var t: Unit = chi[_rng.randi_range(0, chi.size() - 1)]; var to := NESSUNA
	for c: Vector2i in Cpu.distances(board, [t.cell] as Array[Vector2i]): if c != t.cell and not _is_occupied(c) and not trappole.has(c): to = c; break
	if to == NESSUNA: return
	var da := z.cell; z.tipo = Zombie.Tipo.MOZZATO; z.cell = to; z.inizio = to; z.meta = t.cell; z.ap = 0; z.verso = _guarda_a(z, t.cell)
	ev.append({type = "colosso_lancia", unit = b.id, chi = z.id, posto = z.attacco, from = da, to = to, target = t.id, seen_by = [0, 1]}); z.attacco = -1; ev.append_array(_refresh_sight())


func _tocca_ai_morti(piena: bool, ev: Array[Dictionary]) -> void:
	var b := colosso(); super(piena, ev)
	if b != null and b.is_alive() and not is_over: _ciclo(b, ev)


# --- cosa fa

func _applica(a: Dictionary) -> Array[Dictionary]:
	if not is_over and a.get("type") in ["incede", "schianto"]:
		var z := _ready_unit(a.get("unit")) as UnitaZombie
		if z == null or not grande(z): return []
		return _incede(z, a.get("to")) if a.type == "incede" else _schianta(z, a.get("target"))
	return super(a)


func puo_incedere(b: UnitaZombie, to: Variant) -> bool:
	return b != null and _puo(b) and b.corsi < 1 and to is Vector2i and (to - b.cell).length_squared() == 1 and Colosso.ci_sta(board, to) and not living(0).any(func(x: Unit) -> bool: return x.cell in Colosso.corpo(to)) and (cane.is_empty() or cane.cell not in Colosso.corpo(to))


func _incede(b: UnitaZombie, to: Variant) -> Array[Dictionary]:
	if not puo_incedere(b, to): return []
	var da := b.cell; var celle := Colosso.corpo(to); var ev: Array[Dictionary] = []; var prima := Colosso.corpo(da)
	b.ap -= 1; b.corsi += 1; b.verso = to - da
	if _abbatte_tutto(b, celle, ev): b.ap = 0
	for x: UnitaCarte in units: if x != b and not attaccato(x) and x.cell in celle and x.cell not in prima and (x.is_alive() or x.a_terra > 0): _scansa(x, celle, ev)
	b.cell = to; _svetta(b); for z in attaccati(): z.cell = Colosso.posto(to, b.verso, z.attacco); z.verso = b.verso
	ev.append({type = "step", unit = b.id, from = da, to = to, seen_by = _chi_vede(b)}); ev.append_array(_refresh_sight())
	for c in celle: if c != to and b.is_alive() and trappole.has(c) and trappole[c].team == 0: b.cell = c; _passo(b, da, ev); b.cell = to   # quello che calpesta scoppia, dovunque sia
	if b.is_alive() and not is_over: _passo(b, da, ev)
	return ev


## E alto quattro metri: niente lo ripara, e chi ha addosso con lui.
func _svetta(b: UnitaZombie) -> void:
	_tav().allo_scoperto.clear(); _centro = b.cell if b != null else NESSUNA
	if b != null: for c in _corpo(): _tav().allo_scoperto[c] = true


## Tutto quello che sta li dentro non c'e piu: muri, porte, vetri, scaffali, auto, casse. Vero se c'era qualcosa.
func _abbatte_tutto(b: UnitaZombie, celle: Array[Vector2i], ev: Array[Dictionary]) -> bool:
	var t := _tav(); var o := Colosso.ostacoli(t, celle)
	if o.bordi.is_empty() and o.pieni.is_empty(): return false
	var bordi := []; var cose := []
	for k: Vector3i in o.bordi:
		var l := TavolaCarte.lati(k); var s: Dictionary = t.scaffali.get(k, t.corsie.get(k, {}))
		if s.is_empty():
			bordi.append(l); if not t.finestre.has(k) and not t.porte.has(k): varchi[k] = true
		else:
			cose.append([s.nome, Crolli.caselle(s)])
			for q: Array in s.bordi: var j := t._edge(q[0], q[1]); t.scaffali.erase(j); t.corsie.erase(j); t._walls.erase(j)
		if t.barricate.has(k): t.libera(t.barricate[k])
		t._walls.erase(k); t.finestre.erase(k); t.porte.erase(k); t.feritoie.erase(k)
	for c: Vector2i in o.pieni:
		if t.is_walkable(c): continue   # un pezzo di qualcosa di grosso, gia caduto
		if torrette.has(c): _via_torretta(c, ev); continue
		var r: Dictionary = t.rompibili.get(c, {}); cose.append([t.cose.get(c, ""), r.get("celle", [c])])
		if r.is_empty(): t.togli_barile(c)
		else: t.abbatti(r)
		casse.erase(c); posti.erase(c); mobili.erase(c)
	for id: int in dormono.keys(): if celle.any(func(c: Vector2i) -> bool: return Porte.stanza(zombie(id).cell) == Porte.stanza(c)): dormono.erase(id)
	ev.append({type = "colosso_sfonda", unit = b.id, celle = celle, bordi = bordi, cose = cose, seen_by = [0, 1]}); ev.append_array(_refresh_sight()); return true


## Chi gli sta fra i piedi (un altro morto, un ferito a terra) finisce accanto.
func _scansa(x: UnitaCarte, celle: Array[Vector2i], ev: Array[Dictionary]) -> void:
	var da := x.cell
	for c: Vector2i in Cpu.distances(board, [da] as Array[Vector2i]):
		if c in celle or _is_occupied(c): continue
		var visto := _chi_vede(x); x.cell = c; ev.append({type = "push", unit = x.id, from = da, to = c, esito = "libero", contro = NONE, seen_by = visto}); return


func a_portata(b: UnitaZombie) -> Array[Unit]:
	return [] as Array[Unit] if b == null or not _puo(b) or b.accoltellato else living(0).filter(func(x: Unit) -> bool: return tocca(b, x.cell))


func _schianta(b: UnitaZombie, id: Variant) -> Array[Dictionary]:
	var t := get_unit(id) as UnitaCarte if id is int else null
	if t == null or t not in a_portata(b): return []
	b.ap -= 1; b.accoltellato = true; b.verso = _guarda_a(b, t.cell); for z in attaccati(): z.cell = Colosso.posto(b.cell, b.verso, z.attacco); z.verso = b.verso
	var d := t.subisci(Colosso.SCHIANTO); var ev: Array[Dictionary] = [{type = "colosso_schianto", unit = b.id, target = t.id, damage = d.vita, absorbed = d.scudo, seen_by = [0, 1]}]
	if not t.is_alive(): _muoiono([t], ev); return ev
	_spinge(b, t, Ferite.Parte.BUSTO, true, ev)
	if not is_over: ev.append_array(_refresh_sight())
	return ev


# --- come se ne va

## I bozzi non sono morti da frugare ne da contare. Il Colosso si porta via quelli che ha addosso.
func _cade(x: UnitaCarte) -> void:
	super(x); var z := x as UnitaZombie
	if z == null or z.tipo not in [Zombie.Tipo.COLOSSO, Zombie.Tipo.BOZZO]: return
	if corpi.has(z.cell): corpi[z.cell].erase(z.id); if corpi[z.cell].is_empty(): corpi.erase(z.cell)
	if attaccato(z): abbattuti -= 1


func _muoiono(chi: Array, ev: Array[Dictionary]) -> void:
	if chi.any(grande):
		for z in attaccati(): if z not in chi: z.hp = 0; chi = chi + [z]
		_svetta(null)
	super(chi, ev)
