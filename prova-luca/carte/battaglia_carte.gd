class_name BattagliaCarte
extends Battle
## Carte (idea di Luca, 21/12/2026; mani per operatore e rifornimenti: Nicholas, 22/12/2026).
## Regole attuali piu carte, vita per ruolo, scudo e limite a 30 round.
## Azioni nuove, 1 azione dell'operatore ciascuna (le carte: vedi Carte):
##   {type = "card", unit = id, card = posizione nella sua mano, to = Vector2i}
##   {type = "search", unit = id, to = cella della cassa}    da accanto
##   {type = "dart", unit = id medico, target = id}          cura da lontano
##   {type = "revive", unit = id medico, target = id}        da accanto
## Eventi nuovi:
##   card  {unit, id, to}                carta giocata
##   hurt  {unit, damage, absorbed}      danno da granata
##   heal  {unit, amount}
##   search {unit, to}
##   dart   {unit, target, amount}
##   revive {unit, target, hp}
##   drew  {team, unit, id}              carta trovata (la vede solo la sua squadra)
##   supply {cells}                      casse di rifornimento arrivate, le vedono tutti

const ROUND_MASSIMI := 30

var mazzi: Array[Array] = [[], []]
var scarti: Array[Array] = [[], []]
var casse: Dictionary[Vector2i, bool] = {}                  # cella -> ancora piena
var rifornimenti: Dictionary[Vector2i, int] = {}            # casse arrivate in partita -> carta dentro
var vuote_note: Array[Dictionary] = [{}, {}]                # casse che ogni squadra sa vuote
var _droni: Array[Array] = [[], []]
var _posti: Dictionary[Vector2i, int] = {}                     # dove possono arrivare i rifornimenti


func _init(b: TavolaCarte, us: Array[Unit], sd: int, first := 0, casse_mappa: Array = Carte.CASSE) -> void:
	super(b, us, sd, first)
	for c in casse_mappa: casse[c] = true
	for t in 2:
		for id: int in Carte.comuni():
			for k in Carte.COPIE: mazzi[t].append(id)
		_aggiunte(t)
		_mescola(mazzi[t])
	for k in Carte.MANO_INIZIALE: for u: UnitaCarte in units: _pesca(u)
	_posti = _posti_equi()


## Carte in piu per quella squadra, prima di mescolare (BattagliaOperatori).
func _aggiunte(_t: int) -> void: pass


func apply(a: Dictionary) -> Array[Dictionary]:
	if is_over: return []
	match a.get("type"):
		"card": return _gioca(a.get("unit"), a.get("card"), a.get("to"))
		"search": return _cerca(_ready_unit(a.get("unit")) as UnitaCarte, a.get("to"))
		"dart": return _dardo(_ready_unit(a.get("unit")) as UnitaCarte, a.get("target"))
		"revive": return _rianima(_ready_unit(a.get("unit")) as UnitaCarte, a.get("target"))
	return super(a)


# --- casse e medico

func _puo(u: UnitaCarte) -> bool: return u != null and not is_over and u.is_alive() and u.team == current_team and u.ap > 0


func _accanto(a: Vector2i, b: Vector2i) -> bool:
	var d := (a - b).abs(); return maxi(d.x, d.y) == 1 and (board as TavolaCarte).muri_liberi(a, b)


## Casse che l'operatore puo aprire adesso.
func casse_vicine(u: UnitaCarte) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if not _puo(u) or u.mano.size() >= Carte.MANO_MASSIMA: return out
	for c in casse: if casse[c] and (c == u.cell or _accanto(u.cell, c)) and not units.any(func(x: Unit) -> bool: return x != u and x.is_alive() and x.cell == c): out.append(c)   # se la cassa e distrutta, la carta e tra i rottami
	return out


func curabili(u: UnitaCarte) -> Array[Unit]:
	if not _puo(u) or u.dardi < 1: return []
	return living(u.team).filter(func(x: UnitaCarte) -> bool: return x != u and x.hp < x.max_hp and (x.cell - u.cell).length_squared() <= Carte.DARDO_GITTATA ** 2 and board.has_line_of_sight(u.cell, x.cell))


## Operatori a terra ancora salvabili. Senza medico in piedi non si salva nessuno.
func a_terra(t: int) -> Array[Unit]:
	if not living(t).any(Soccorso.rianima): return []
	return units.filter(func(x: UnitaCarte) -> bool: return x.team == t and not x.is_alive() and x.a_terra > 0)


func rianimabili(u: UnitaCarte) -> Array[Unit]:
	if not _puo(u) or not Soccorso.rianima(u): return []
	return a_terra(u.team).filter(func(x: Unit) -> bool: return _accanto(u.cell, x.cell) and not _is_occupied(x.cell))


func _cerca(u: UnitaCarte, to: Variant) -> Array[Dictionary]:
	if u == null or not to is Vector2i or to not in casse_vicine(u): return []
	u.ap -= 1; casse[to] = false
	var ev: Array[Dictionary] = [{type = "search", unit = u.id, to = to, seen_by = _chi_vede(u)}]
	if rifornimenti.has(to):
		var id: int = rifornimenti[to] if Scorte.ci_sta(u, rifornimenti[to]) else Carte.Id.PIASTRA   # ne ha gia quante ne porta
		u.mano.append(id); ev.append({type = "drew", team = u.team, unit = u.id, id = id, seen_by = [u.team]})
	else: ev.append_array(_dentro(u, to))
	ev.append_array(_refresh_sight()); return ev


## Cosa c'e in una cassa della mappa: una carta. A volte un'arma (BattagliaArmi).
func _dentro(u: UnitaCarte, _to: Vector2i) -> Array[Dictionary]: return _pesca(u)


## Passi di vantaggio del rosso (positivo) o del blu (negativo) per arrivare a una casella dalla partenza.
func _posti_equi() -> Dictionary[Vector2i, int]:
	var da: Array[Dictionary] = []
	for t in 2:
		var via: Array[Vector2i] = []; for u in units: if u.team == t: via.append(u.cell)
		da.append(Cpu.distances(board, via))
	var out: Dictionary[Vector2i, int] = {}
	for c: Vector2i in da[0]: if da[1].has(c) and absi(da[0][c] - da[1][c]) <= Carte.RIFORNIMENTO_SCARTO: out[c] = da[0][c] - da[1][c]
	return out


## Una cassa qui non chiude passaggi: chi le sta attorno si raggiunge ancora girandole accanto.
func _non_chiude(c: Vector2i) -> bool: return _largo(c)


## Una cosa messa li lascia comunque la strada per girarle intorno.
func _largo(c: Vector2i) -> bool:
	if not board.is_walkable(c): return false
	var lati: Array[Vector2i] = []
	for d in Board.DIRS: if board.is_walkable(c + d) and not board.has_wall(c, c + d): lati.append(c + d)
	if lati.size() < 3: return false
	var giro: Array[Vector2i] = [lati[0]]; var i := 0
	while i < giro.size():
		for d in Board.DIRS:
			var n := giro[i] + d; var q := (n - c).abs()
			if n != c and maxi(q.x, q.y) == 1 and n not in giro and board.is_walkable(n) and not board.has_wall(giro[i], n): giro.append(n)
		i += 1
	return lati.all(func(n: Vector2i) -> bool: return n in giro)


## Quelle che il computer va a prendere anche da lontano.
func contese() -> Array: return rifornimenti.keys()
## Nel DeathMatch non arrivano piu (BattagliaDeathmatch).
func _rifornisci_a_tempo() -> Array[Dictionary]: return _rifornisci()


## Due casse lontane tra loro e, sommate, alla pari per le due squadre.
func _rifornisci() -> Array[Dictionary]:
	var liberi: Array = _posti.keys().filter(func(c: Vector2i) -> bool: return _non_chiude(c) and not units.any(func(u: UnitaCarte) -> bool: return u.cell == c and (u.is_alive() or u.a_terra > 0)))
	var coppie := []
	for i in liberi.size(): for j in i:
		if (liberi[i] - liberi[j]).length() >= Carte.RIFORNIMENTO_LONTANE and absi(_posti[liberi[i]] + _posti[liberi[j]]) <= 1: coppie.append([liberi[i], liberi[j]])
	if coppie.is_empty(): return []
	var nuove: Array = coppie[_rng.randi_range(0, coppie.size() - 1)]
	for c: Vector2i in nuove:
		board.add_crate(c); casse[c] = true
		rifornimenti[c] = Carte.RIFORNIMENTO_CARTE[_rng.randi_range(0, Carte.RIFORNIMENTO_CARTE.size() - 1)]
	return [{type = "supply", cells = nuove, seen_by = [0, 1]}]


func _dardo(u: UnitaCarte, id: Variant) -> Array[Dictionary]:
	if u == null or not id is int: return []
	var x := get_unit(id) as UnitaCarte
	if x == null or x not in curabili(u): return []
	u.ap -= 1; u.dardi -= 1; var cura := mini(Carte.DARDO_VITA, x.max_hp - x.hp); x.hp += cura
	return [{type = "dart", unit = u.id, target = x.id, amount = cura, seen_by = _chi_vede(x)}]


func _rianima(u: UnitaCarte, id: Variant) -> Array[Dictionary]:
	if u == null or not id is int: return []
	var x := get_unit(id) as UnitaCarte
	if x == null or x not in rianimabili(u): return []
	u.ap -= 1; x.hp = Carte.RIANIMA_VITA; x.ap = 0; x.a_terra = 0
	var vista := _refresh_sight()
	var ev: Array[Dictionary] = [{type = "revive", unit = u.id, target = x.id, hp = x.hp, seen_by = _chi_vede(x)}]
	ev.append_array(vista); return ev


func _chi_vede(u: Unit) -> Array: return [u.team, 1 - u.team] if _visible[1 - u.team].has(u.id) else [u.team]


## Se cade nel turno della propria squadra (granata amica) quel turno non conta. Un medico lo salva solo un altro medico in piedi.
func _cade(x: UnitaCarte) -> void:
	scarti[x.team].append_array(x.mano); x.mano.clear()
	x.scudo = 0; x.spegni(); x.perforante = false; x.scatto = 0; x.giubbotto = 0
	x.a_terra = 0 if Soccorso.rianima(x) and not living(x.team).any(Soccorso.rianima) else Carte.A_TERRA_TURNI + (1 if x.team == current_team else 0)


# --- carte

## Caselle su cui l'operatore puo giocare quella carta. Vuoto = non si puo.
func bersagli(u: UnitaCarte, id: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if u == null or is_over or not u.is_alive() or u.team != current_team or u.ap < maxi(1, Carte.ELENCO[id].costo): return out
	match id:
		Carte.Id.MIRA: if not u.mira and not (u.has_shot and u.ap < 2): out.append(u.cell)
		Carte.Id.PERFORANTE: if not u.perforante and not (u.has_shot and u.ap < 2): out.append(u.cell)
		Carte.Id.SCATTO: if u.scatto == 0: out.append(u.cell)
		Carte.Id.PIASTRA: out.append(u.cell)
		Carte.Id.GIUBBOTTO: if u.giubbotto == 0: out.append(u.cell)
		Carte.Id.KIT:
			for x: UnitaCarte in living(u.team):
				var d := (x.cell - u.cell).abs()
				if maxi(d.x, d.y) <= 1 and x.hp < x.max_hp and (board as TavolaCarte).muri_liberi(u.cell, x.cell): out.append(x.cell)
		Carte.Id.DRONE:
			for y in board.size.y: for x in board.size.x: out.append(Vector2i(x, y))
		_:
			for c in Carte.area(u.cell, Carte.LANCIO, board):
				if (c - u.cell).length_squared() <= Carte.LANCIO ** 2 and board.has_line_of_sight(u.cell, c): out.append(c)
	return out


## Chi sta nell'area ma dietro un muro rispetto al centro e salvo.
func area_granata(centro: Vector2i) -> Array[Vector2i]:
	return Carte.area(centro, Carte.RAGGIO_AREA, board).filter(func(c: Vector2i) -> bool: return (board as TavolaCarte).muri_liberi(centro, c))


func _gioca(unit_id: Variant, pos: Variant, to: Variant) -> Array[Dictionary]:
	var u := _ready_unit(unit_id) as UnitaCarte
	if u == null or not pos is int or not to is Vector2i or pos < 0 or pos >= u.mano.size(): return []
	var id: int = u.mano[pos]
	if to not in bersagli(u, id): return []
	u.mano.remove_at(pos); scarti[u.team].append(id); u.ap -= Carte.ELENCO[id].costo
	var nemico := 1 - u.team
	var visto: Array = [u.team]
	if (_visible[nemico].has(u.id) and id != Carte.Id.GIUBBOTTO) or id == Carte.Id.GRANATA or id == Carte.Id.FUMOGENO: visto.append(nemico)
	var ev: Array[Dictionary] = [{type = "card", unit = u.id, id = id, to = to, seen_by = visto}]
	match id:
		Carte.Id.MIRA: u.mira = Carte.MIRA_PIU
		Carte.Id.PERFORANTE: u.perforante = true
		Carte.Id.SCATTO: u.scatto = Carte.SCATTO_CASELLE
		Carte.Id.PIASTRA: u.scudo += Carte.PIASTRA_SCUDO
		Carte.Id.GIUBBOTTO: u.giubbotto = Carte.GIUBBOTTO_ROUND * 2
		Carte.Id.KIT:
			for x: UnitaCarte in living(u.team):
				if x.cell != to: continue
				var cura := mini(Carte.KIT_VITA, x.max_hp - x.hp); x.hp += cura
				ev.append({type = "heal", unit = x.id, amount = cura, seen_by = [0, 1] if _visible[nemico].has(x.id) else [u.team]})
		Carte.Id.FUMOGENO:
			for c in Carte.area(to, Carte.RAGGIO_AREA, board): (board as TavolaCarte).fumo[c] = maxi((board as TavolaCarte).fumo.get(c, 0), 2 * (Carte.FUMO_ROUND_GENIO if u.role == Unit.Role.ENGINEER else Carte.FUMO_ROUND))
			ev.append_array(_refresh_sight())
		Carte.Id.DRONE: _droni[u.team].append(to); ev.append_array(_refresh_sight())
		Carte.Id.GRANATA: ev.append_array(_esplode(to))
	return ev


func _esplode(centro: Vector2i) -> Array[Dictionary]:
	var ev: Array[Dictionary] = []; var zona := area_granata(centro); var morti: Array[Unit] = []
	for x: UnitaCarte in units:
		if not x.is_alive() or x.cell not in zona: continue
		var visto := [x.team]
		if _visible[1 - x.team].has(x.id): visto.append(1 - x.team)
		var d := x.subisci(Carte.GRANATA_DANNO)
		ev.append({type = "hurt", unit = x.id, damage = d.vita, absorbed = d.scudo, seen_by = visto})
		if not x.is_alive(): _cade(x); morti.append(x)
	for x in morti: ev.append({type = "eliminated", unit = x.id, seen_by = [0, 1]})
	if not morti.is_empty(): ev.append_array(_refresh_sight())
	var a := living(0).is_empty(); var b := living(1).is_empty()
	if a or b: ev.append(_finish(NONE if a and b else (1 if a else 0)))
	return ev


func _pesca(u: UnitaCarte) -> Array[Dictionary]:
	var t := u.team
	if not u.is_alive() or u.mano.size() >= Carte.MANO_MASSIMA: return []
	if mazzi[t].is_empty(): mazzi[t] = scarti[t]; scarti[t] = []; _mescola(mazzi[t])
	if mazzi[t].is_empty(): return []
	var quale := mazzi[t].size() - 1   # la prima che puo portare (Scorte): le altre restano nel mazzo
	while quale >= 0 and not Scorte.ci_sta(u, mazzi[t][quale]): quale -= 1
	if quale < 0: return []
	var id: int = mazzi[t].pop_at(quale); u.mano.append(id)
	return [{type = "drew", team = t, unit = u.id, id = id, seen_by = [t]}]


## Carte in mano a tutta la squadra: l'avversario sa quante, non quali.
func in_mano(t: int) -> int:
	var n := 0
	for u: UnitaCarte in units: if u.team == t: n += u.mano.size()
	return n


func _mescola(m: Array) -> void:
	for i in range(m.size() - 1, 0, -1):
		var j := _rng.randi_range(0, i); var x: int = m[i]; m[i] = m[j]; m[j] = x


# --- regole attuali, con gli effetti sopra

func reachable(unit: Unit) -> Dictionary[Vector2i, Vector2i]:
	var blocked: Dictionary[Vector2i, bool] = {}
	for other in living(unit.team) + visible_enemies(unit.team):
		if other != unit: blocked[other.cell] = true
	# il medico non calpesta chi deve rianimare
	if Soccorso.rianima(unit): for x in a_terra(unit.team): blocked[x.cell] = true
	for c in _evita(unit): blocked[c] = true
	var u := unit as UnitaCarte; var passi := passo_di(u) + u.scatto
	return Andatura.raggio(board, u.cell, passi, corsa_di(u), blocked) if Andatura.vale(u) else board.reachable(u.cell, passi, blocked)


# --- passo vero (Andatura): cosa ci mettono le regole di ogni modalita

## Il suo passo pieno adesso, senza le caselle di Scatto e Bibita.
func passo_di(u: UnitaCarte) -> int: return u.passo()
## Caselle in piu correndo dritto, e quanto fiato gli costa ogni sforzo.
func corsa_di(u: UnitaCarte) -> int: return Andatura.slancio(u)
func fatica_di(_u: UnitaCarte) -> int: return 1


## Con che andatura arriverebbe in ognuna delle caselle dove puo andare. `vie`: quello che ha detto reachable().
func andature(u: UnitaCarte, vie: Dictionary[Vector2i, Vector2i]) -> Dictionary:
	var out := {}; var passo := passo_di(u); var passi := {u.cell: 0}
	for c in vie:
		var fila: Array[Vector2i] = []; var q := c
		while not passi.has(q): fila.append(q); q = vie[q]
		for i in range(fila.size() - 1, -1, -1): passi[fila[i]] = passi[vie[fila[i]]] + 1
		out[c] = Andatura.quale(passi[c], passo)
	return out


## Quanto gli cambia la mira se ci va: le caselle oltre il passo sono di Scatto e Bibita, se ne ha.
func mira_arrivo(u: UnitaCarte, andatura: int) -> int: return Andatura.conto(u, andatura, Andatura.dopo(u, andatura, fatica_di(u)), andatura == Andatura.Passo_.CORSA and u.scatto > 0)


## Le caselle dove va chi non ha fretta: senza correre, a meno che abbia appena bevuto o giocato Scatto. Per il computer.
func vie_calme(u: Unit) -> Dictionary[Vector2i, Vector2i]:
	var vie := reachable(u)
	if not Andatura.vale(u) or (u as UnitaCarte).scatto > 0: return vie
	var come := andature(u as UnitaCarte, vie)
	for c: Vector2i in come: if come[c] == Andatura.Passo_.CORSA: vie.erase(c)
	return vie


## Altre caselle su cui non si passa: le trappole che la squadra conosce (BattagliaTattica).
func _evita(_unit: Unit) -> Array: return []


func preview_shot(unit: Unit, target: Unit) -> Dictionary:
	var p := tiro_noto(unit, target)
	if not p.is_empty() and (target as UnitaCarte).giubbotto > 0 and not (unit as UnitaCarte).perforante: p.damage = DAMAGE_COVERED
	return p


## Quello che chi spara puo sapere: il giubbotto dell'avversario e segreto.
func tiro_noto(unit: Unit, target: Unit) -> Dictionary:
	var p := super.preview_shot(unit, target)
	if p.is_empty(): return p
	var u := unit as UnitaCarte
	if u.perforante: p.damage = u.imbracciata().danno
	return p


func _move(unit: Unit, to: Variant) -> Array[Dictionary]:
	if unit == null: return []
	var prima := unit.ap; var ev := super(unit, to)
	if unit.ap != prima: (unit as UnitaCarte).scatto = 0
	return ev


func _shoot(unit: Unit, target_id: Variant) -> Array[Dictionary]:
	if unit == null or not target_id is int: return []
	var t := get_unit(target_id) as UnitaCarte; var p := preview_shot(unit, t)
	if p.is_empty(): return []
	var u := unit as UnitaCarte; u.ap -= 1; u.has_shot = true; u.mira = false; u.perforante = false
	var hit := _rng.randi_range(1, 100) <= int(p.chance)
	var d := t.subisci(p.damage) if hit else {vita = 0, scudo = 0}
	var ev: Array[Dictionary] = [{type = "shot", unit = u.id, target = t.id, hit = hit, damage = d.vita, absorbed = d.scudo, seen_by = [0, 1]}]
	if not t.is_alive():
		_cade(t)
		ev.append({type = "eliminated", unit = t.id, seen_by = [0, 1]}); ev.append_array(_refresh_sight())
		if living(t.team).is_empty(): ev.append(_finish(u.team))
	return ev


func _end_turn() -> Array[Dictionary]:
	if current_team != _first_team:
		if round_number == ROUND_MASSIMI:
			var saldo := total_hp(0) - total_hp(1)
			return [_finish(NONE if saldo == 0 else (0 if saldo > 0 else 1))]
		round_number += 1
	_droni[current_team].clear(); (board as TavolaCarte).passa_turno()
	for u: UnitaCarte in units:
		u.giubbotto = maxi(0, u.giubbotto - 1)
		if u.team == current_team: u.a_terra = maxi(0, u.a_terra - 1)
	current_team = 1 - current_team; _start_team_turn()
	var ev: Array[Dictionary] = [{type = "turn", team = current_team, round = round_number, seen_by = [0, 1]}]
	ev.append_array(_refresh_sight())
	if current_team == _first_team and (round_number - 1) % Carte.RIFORNIMENTO_OGNI == 0: ev.append_array(_rifornisci_a_tempo())
	return ev


## Nemico gia scoperto che resta in vista anche se nessuno lo guarda (battaglia_tattica.gd).
func _ancora_visto(_t: int, _e: Unit) -> bool: return false


## La squadra vede quella casella? Con i suoi soldati; la telecamera si aggiunge in battaglia_telecamera.gd.
func _vede(t: int, c: Vector2i) -> bool: return living(t).any(func(u: Unit) -> bool: return vede(u, c))


## Chi sta li davanti e non si vede lo stesso (l'Ombra, BattagliaOperatori). Il drone lo trova comunque.
func _sfugge(_t: int, _e: Unit) -> bool: return false


## Come in Battle, ma vede anche il drone.
func _refresh_sight() -> Array[Dictionary]:
	var ev: Array[Dictionary] = []
	for t in 2:
		var ora := {}
		for e in living(1 - t):
			if not _sfugge(t, e) and (_vede(t, e.cell) or _ancora_visto(t, e)) or _droni[t].any(func(c: Vector2i) -> bool: return maxi(absi(c.x - e.cell.x), absi(c.y - e.cell.y)) <= Carte.DRONE_RAGGIO): ora[e.id] = true
		for id: int in ora: if not _visible[t].has(id): ev.append({type = "spotted", unit = id, cell = units[id].cell, seen_by = [t]})
		for id: int in _visible[t]: if not ora.has(id) and units[id].is_alive(): ev.append({type = "lost", unit = id, seen_by = [t]})
		_visible[t] = ora
		for c in casse: if not casse[c] and _vede(t, c): vuote_note[t][c] = true
	return ev
