class_name CpuSquadra
extends CpuTelecamera
## Il computer con il carattere di una squadra speciale (carte/avversari.gd).
## Sa solo quello che sa la sua squadra, come CpuTattica: cambia quanto pesa ogni cosa e dove va ciascuno.

const PAZIENZA := 12           # round senza vedere nessuno prima che chi difende si faccia avanti
const AIUTA := 7               # con il nemico piu lontano di cosi, chi difende lascia il posto e va dove si combatte
const TANTO := 1.0              # danno pieno alla mira di serie: di peggio non si cerca
const VEDETTA := [0.05, 0.1, 0.4, 0.5, 0.6]   # quanto vale tenere d'occhio la strada da dietro un riparo, per taglia (Tiro.Riparo)
const FRETTA := 0.2             # quanto pesa in piu ogni passo dal nemico per chi va addosso
const POSTO_RAGGIO := 4        # quanto lontano dal centro della difesa puo stare un posto

var squadra := ""              # id in Avversari
var carattere := {}
var _fatto := -1               # turno gia preparato
var _esitanti := {}            # soldati che in questo turno sprecano la seconda azione
var _larghi: Array[int] = []   # chi passa di fianco
var _strada: Array[Vector2i] = []   # dalla partenza al nemico
var _posti := {}               # soldato -> dove difende
var _avanti := 0               # di quanti passi la difesa si e fatta avanti
var _campi := {}               # passi gia contati in questa scelta
var _rischio := {}             # casella -> danni possibili al prossimo turno nemico
var _rischio_di := []
var _sotto := {}               # nemico -> quanti compagni possono colpirlo in questo turno
var _centro := Vector2.ZERO


func _init(cpu_team: int, patrol_points: Array[Vector2i], id := Avversari.SERIE) -> void:
	super(cpu_team, patrol_points); squadra = id; carattere = Avversari.voce(id).carattere


func _c(chiave: String, serie: Variant) -> Variant: return carattere.get(chiave, serie)


func choose(battle: Battle) -> Dictionary:
	if battle.is_over or battle.current_team != team: return super(battle)
	var b := battle as BattagliaTattica
	if _strada.is_empty(): _parti(b)
	if _fatto != b.round_number: _fatto = b.round_number; _turno(b)
	_campi.clear(); _guarda(b)
	# chi esita, con un'azione sola, per questa scelta non c'e
	var fermi := b.living(team).filter(func(u: Unit) -> bool: return u.ap == 1 and _esitanti.has(u.id))
	for u: Unit in fermi: u.ap = 0
	var a := super(battle)
	for u: Unit in fermi: u.ap = 1
	return a


func _idee() -> Array:
	var senza: Array = _c("senza", []) + ["_aggira"]
	var out := super().filter(func(i: Callable) -> bool: return i.get_method() not in senza)
	if carattere.has("granate"): out.push_front(_lancia)
	if _c("difende", 0.0) > 0: out.push_front(_mina)
	return out


# --- piani

func _parti(b: BattagliaTattica) -> void:
	var qui: Array[Vector2i] = [b.living(team)[0].cell]; var passi := Cpu.distances(b.board, qui); var c := patrol[-1]
	if not passi.has(c): _strada = qui; return
	_strada = [c]
	while passi[c] > 0:
		for d in Board.DIRS:
			var n: Vector2i = c + d
			if passi.get(n, LONTANO * 9) == passi[c] - 1 and not b.board.has_wall(c, n): c = n; break
		_strada.push_front(c)
	# di fianco vanno i piu veloci, mai il medico
	var veloci := b.living(team).filter(func(u: Unit) -> bool: return u.role != Unit.Role.MEDIC)
	veloci.sort_custom(func(x: Unit, y: Unit) -> bool: return x.passo() > y.passo() if x.passo() != y.passo() else x.id < y.id)
	for u: Unit in veloci.slice(0, _c("fianco", 0)): _larghi.append(u.id)


func _turno(b: BattagliaTattica) -> void:
	_esitanti.clear()
	for u in b.living(team): if randf() < _c("esita", 0.0): _esitanti[u.id] = true
	if _c("difende", 0.0) > 0:
		var calmo := b.visible_enemies(team).is_empty() and _last_seen.is_empty()
		if calmo and b.round_number > PAZIENZA: _avanti += 2
		if _posti.is_empty() or _avanti > 0: _piazza_difesa(b)


## Quello che serve a pesare le caselle, una volta per scelta.
func _guarda(b: BattagliaTattica) -> void:
	var vivi := b.living(team); _centro = Vector2.ZERO
	for u in vivi: _centro += Vector2(u.cell) / vivi.size()
	_sotto.clear(); var nemici := b.visible_enemies(team)
	if carattere.has("concentra"):
		for f in nemici: _sotto[f.id] = 0
		for u in vivi:
			if u.ap < 1 or u.has_shot: continue
			var da: Array = [u.cell] + (b.reachable(u).keys() if u.ap > 1 else [])
			for f in nemici: if da.any(func(c: Vector2i) -> bool: return b.board.a_gittata(c, f.cell, u.gittata()) and b.board.has_line_of_sight(c, f.cell)): _sotto[f.id] += 1
	if carattere.has("minaccia"):
		var ora := nemici.map(func(f: Unit) -> Array: return [f.id, f.cell])
		if ora != _rischio_di: _rischio_di = ora; _conta_rischio(b, nemici)


## Dove possono colpire i nemici in vista dopo un movimento, e quanto male fanno: allo scoperto e al riparo, con l'arma che hanno.
func _conta_rischio(b: BattagliaTattica, nemici: Array[Unit]) -> void:
	_rischio.clear()
	for f in nemici:
		var sua := f.imbracciata(); var fr: int = sua.gittata + (0 if b.board.quote.is_empty() else Quota.GITTATA); var suo := {}; var da: Array[Vector2i] = [f.cell]; var visti := {f.cell: 0}; var i := 0
		while i < da.size():
			var c := da[i]; i += 1
			if visti[c] >= f.passo(): continue
			for d in Board.DIRS: if not visti.has(c + d) and b.board.is_walkable(c + d) and not b.board.has_wall(c, c + d): visti[c + d] = visti[c] + 1; da.append(c + d)
		for p in da:
			for y in range(-fr, fr + 1): for x in range(-fr, fr + 1):
				var c := p + Vector2i(x, y)
				if c == p or not b.board.a_gittata(p, c, sua.gittata) or suo.get(c, 0.0) >= sua.danno * TANTO or not b.board.is_walkable(c) or not b.board.has_line_of_sight(p, c): continue
				suo[c] = maxf(suo.get(c, 0.0), (sua.coperto if b.board.is_covered(c, p) else sua.danno) * Tiro.percento(b.board, p, c, sua, sua.gittata) / float(Battle.HIT_CHANCE))
		for c in suo: _rischio[c] = _rischio.get(c, 0) + suo[c]


## Posti al riparo che guardano la strada, lontani uno dall'altro.
func _piazza_difesa(b: BattagliaTattica) -> void:
	_posti.clear(); var k := mini(roundi(_strada.size() * float(_c("difende", 0.0))) + _avanti, _strada.size() - 1)
	var perno: Array[Vector2i] = [_strada[k]]; var passi := Cpu.distances(b.board, perno); var davanti := _strada.slice(k + 1, k + 9); var presi: Array[Vector2i] = []
	var voti := {}
	for c: Vector2i in passi:
		if passi[c] > POSTO_RAGGIO: continue
		var v: float = -0.35 * passi[c]
		for s: Vector2i in davanti: if s != c and b.board.has_line_of_sight(c, s): v += VEDETTA[Tiro.riparo(b.board, c, s)]
		voti[c] = v
	for u in b.living(team):
		var meglio := -INF; var dove := perno[0]
		for c: Vector2i in voti:
			var v: float = voti[c] - 0.04 * (u.cell - c).length()
			for p in presi: if (p - c).length_squared() <= 2: v -= 1.5
			if c not in presi and v > meglio: meglio = v; dove = c
		presi.append(dove); _posti[u.id] = dove


# --- quanto vale una casella

## Tiene il suo posto finche non si vede nessuno o il nemico e nei paraggi; se si combatte altrove, corre ad aiutare. Chi scatta attacca appena vede.
func _al_posto(u: Unit, foes: Array[Unit]) -> bool: return _posti.has(u.id) and (foes.is_empty() or not _c("scatta", false) and foes.any(func(f: Unit) -> bool: return (f.cell - u.cell).length_squared() <= AIUTA * AIUTA))


func _passi_di(b: Battle, u: Unit, foes: Array[Unit], walk: Dictionary) -> Dictionary:
	if _al_posto(u, foes):
		if not _campi.has(u.id): var meta: Array[Vector2i] = [_posti[u.id]]; _campi[u.id] = Cpu.distances(b.board, meta)
		return _campi[u.id]
	if u.id in _larghi and not (foes.is_empty() and _last_seen.is_empty()):
		if not _campi.has("largo"): _campi["largo"] = _passi_larghi(b, foes, walk)
		return _campi["largo"]
	return walk


## Come walk, ma le caselle in vista del nemico, o di dove lo si e visto l'ultima volta, costano di piu.
func _passi_larghi(b: Battle, foes: Array[Unit], walk: Dictionary) -> Dictionary:
	var caro := {}
	var occhi: Array = foes.map(func(f: Unit) -> Vector2i: return f.cell) if not foes.is_empty() else _last_seen.values()
	for o: Vector2i in occhi: for y in range(-7, 8): for x in range(-7, 8):
		var c := o + Vector2i(x, y)
		if b.board.is_walkable(c) and b.board.has_line_of_sight(o, c): caro[c] = _c("largo", 1)
	var out := {}; var pila: Array[Array] = [[]]
	for c: Vector2i in walk: if walk[c] == 0: pila[0].append(c); out[c] = 0
	var k := 0
	while k < pila.size():
		for c: Vector2i in pila[k]:
			if out[c] < k: continue
			for d in Board.DIRS:
				var n := c + d
				if not b.board.is_walkable(n) or b.board.has_wall(c, n): continue
				var costo: int = k + 1 + caro.get(n, 0)
				if costo >= out.get(n, 1 << 30): continue
				out[n] = costo
				while pila.size() <= costo: pila.append([])
				pila[costo].append(n)
		k += 1
	return out


func _value(b: Battle, u: Unit, c: Vector2i, foes: Array[Unit], walk: Dictionary, ap_left: int) -> float:
	if _c("passo", false) and foes.is_empty() and (u as UnitaCarte).mosse > 0 and c != u.cell: return -LONTANO
	var campo := _passi_di(b, u, foes, walk); var v := super(b, u, c, foes, campo, ap_left); var fermo := _fermo(u, foes); var passi := float(campo.get(c, 60))
	# il computer di sempre si ferma a qualche passo: chi difende va fino al suo posto, chi assalta fino al nemico
	if _al_posto(u, foes) or (_c("addosso", false) and not foes.is_empty()): v -= (maxf(passi, 1.0) - maxf(passi, fermo)) * 0.2
	if _c("addosso", false) and not foes.is_empty(): v -= passi * FRETTA   # con le armi lunghe si tira da lontano: a chi assalta non basta
	if not _rischio.is_empty(): v -= _c("minaccia", 0.0) * _rischio.get(c, 0)
	if _c("mestiere", false) and ap_left > 0: v += _mestiere(b as BattagliaTattica, u as UnitaCarte, c, foes)
	if _c("gruppo", 0.0) > 0: v -= _c("gruppo", 0.0) * maxf(Vector2(c).distance_to(_centro) - 1.5, 0)
	return v


## Quello che da quella casella si guadagna in piu del tiro semplice: alle spalle, incrociato, o di coltello.
func _mestiere(b: BattagliaTattica, u: UnitaCarte, c: Vector2i, foes: Array[Unit]) -> float:
	var semplice := 0.0; var vero := 0.0; var qui := u.cell; var balla := Andatura.mira(u); var mia := u.imbracciata(); u.cell = c
	for f in foes:
		if not b.board.a_gittata(c, f.cell, u.gittata()): continue
		if not u.has_shot and b.board.has_line_of_sight(c, f.cell):
			semplice = maxf(semplice, _shot(mia.coperto if b.board.is_covered(f.cell, c) else mia.danno, f, clampi(Tiro.percento(b.board, c, f.cell, mia, u.gittata()) + balla, Tiro.MINIMO, Tiro.MASSIMO))); var p := _tiro(b, u, f)
			if not p.is_empty(): vero = maxf(vero, _shot(p.damage, f, p.chance))
		if not u.accoltellato and b._accanto(c, f.cell): vero = maxf(vero, _shot(b.lama_piena(u, f), f) * 100.0 / Battle.HIT_CHANCE)
	u.cell = qui; return (vero - semplice) * 0.9


func _shot(danno: int, f: Unit, mira := Battle.HIT_CHANCE) -> float:
	var v := super(danno, f, mira)
	if _sotto.has(f.id): var x := f as UnitaCarte; v += _c("concentra", 0.0) * minf(_sotto[f.id] * 1.5 / (x.hp + x.scudo), 1.5)
	return v


# --- idee in piu

## Granata e molotov anche su un nemico solo, invece di tenerle per il mucchio.
func _lancia(b: BattagliaTattica) -> Dictionary:
	if b.visible_enemies(team).is_empty(): return {}
	var migliore: int = _c("granate", 3) - 1; var a := {}
	for u: UnitaCarte in b.living(team):
		for pos in u.mano.size():
			var id: int = u.mano[pos]
			if id != Carte.Id.GRANATA and id != Carte.Id.MOLOTOV: continue
			for c in b.bersagli(u, id):
				var p := _punti(b, b.area_granata(c) if id == Carte.Id.GRANATA else b.caselle_fuoco(c), Carte.GRANATA_DANNO if id == Carte.Id.GRANATA else Carte.MOLOTOV_DANNO, c if id == Carte.Id.GRANATA else BattagliaTattica.NESSUNA)
				if p > migliore: migliore = p; a = {type = "card", unit = u.id, card = pos, to = c}
	return a


## Chi difende, arrivato al suo posto, mette le trappole verso la strada senza aspettare di vedere qualcuno.
func _mina(b: BattagliaTattica) -> Dictionary:
	if not b.visible_enemies(team).is_empty(): return {}
	for u: UnitaCarte in b.living(team):
		if u.ap < 1 or (u.cell - _posti.get(u.id, u.cell)).length_squared() > 2: continue
		for pos in u.mano.size():
			if u.mano[pos] != Carte.Id.CLAYMORE: continue   # il filo no: chi difende un posto resta li, e salterebbe col nemico
			var fine: Array[Vector2i] = [_strada[-1]]; var passi := Cpu.distances(b.board, fine); var dove := u.cell
			for c in b.bersagli(u, u.mano[pos]): if passi.get(c, LONTANO) < passi.get(dove, LONTANO): dove = c
			if dove != u.cell: return {type = "card", unit = u.id, card = pos, to = dove}
	return {}


func _prima_di_finire(b: BattagliaTattica) -> Dictionary:
	var a := super(b)
	if not a.is_empty(): return a
	# al posto o a fine passo: di guardia anche senza aver visto nessuno
	if _c("passo", false) or not _posti.is_empty():
		for u: UnitaCarte in b.living(team): if b.puo_guardia(u) and not u.guardia and (u.mosse > 0 or _posti.has(u.id)): return {type = "guard", unit = u.id}
	return {}
