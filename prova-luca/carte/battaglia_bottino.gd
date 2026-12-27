class_name BattagliaBottino
extends BattagliaOndate
## BattagliaOndate col bottino che ha un senso (Luca, 25/12/2026): ogni posto ha la sua roba, le armi da fuoco stanno nelle casse militari,
## e quella trovata va nell'equipaggiamento: per usarla la si prende in mano, e costa. Numeri in Bottino.
##
## Azioni cambiate:
##   {type = "swap", unit, posto}   posto: -1 la pistola, 0 e 1 le armi trovate. Senza posto: la migliore, o la pistola se ne ha gia una in mano. Bottino.CAMBIO azioni
## `armi` e cio che porta; `fianco` (BattagliaZombie) e quella delle due in mano, o l'ultima usata: e lo stesso oggetto, i colpi si contano una volta sola.

var armi: Dictionary[int, Array] = {}       # soldato -> [{quale, colpi}]
var _posto := ""                            # dove sta frugando


func _init(b: TavolaCarte, us: Array[Unit], sd: int, casse_mappa: Array, altri_posti: Dictionary) -> void:
	for u in us: if u.team == 0: armi[u.id] = []
	super(b, us, sd, casse_mappa, altri_posti); _semina()


static func crea(m: Mappa, tavola: TavolaCarte, sd: int, ruoli: Array) -> BattagliaBottino:
	return BattagliaBottino.new(tavola, squadra(m, tavola, ruoli), sd, m.casse_carte, Bottino.dove(m))


## I soldati al loro posto, senza la roba di BattagliaZombie.
static func squadra(m: Mappa, tavola: TavolaCarte, ruoli: Array) -> Array[Unit]:
	var us: Array[Unit] = []
	for u: UnitaCarte in BattagliaZombie.crea(m, tavola, 0, ruoli).units.slice(0, IN_SQUADRA): var n := UnitaCarte.new(u.id, 0, u.role, u.cell); n.verso = u.verso; us.append(n)
	return us


# --- le casse militari sulla mappa

func _semina() -> void:
	var miei: Array[Vector2i] = []; for u in living(0): miei.append(u.cell)
	var passi := Cpu.distances(board, miei); var buone: Array[Vector2i] = []; var messe: Array[Vector2i] = []
	for c in posti: if posti[c] == Bottino.MILITARE: messe.append(c)   # l'armeria, sempre li
	for c: Vector2i in passi: if passi[c] >= Bottino.CASSE_DISTA and _ci_sta(c): buone.append(c)
	while messe.size() < Bottino.CASSE and not buone.is_empty():
		var c: Vector2i = buone.pop_at(_rng.randi_range(0, buone.size() - 1))
		if messe.any(func(x: Vector2i) -> bool: return (x - c).length_squared() < Bottino.CASSE_TRA ** 2) or not _non_chiude(c): continue
		messe.append(c); board.add_crate(c); casse[c] = true; posti[c] = Bottino.MILITARE


## Non sul bordo, dove entrano i morti e si apre l'uscita; non davanti a una porta o a una finestra; non dove si fruga gia.
func _ci_sta(c: Vector2i) -> bool:
	if c.x < 1 or c.y < 1 or c.x > board.size.x - 2 or c.y > board.size.y - 2 or posti.has(c) or _is_occupied(c) or not board.is_walkable(c): return false
	for d in Board.DIRS:
		if _tz() != null and _tz().finestra(c, c + d) >= 0: return false
		if not board.has_wall(c, c + d) and _varco(c, d): return false
	return true


## Tra c e la casella accanto c'e una porta: il muro continua da tutte e due le parti.
func _varco(c: Vector2i, d: Vector2i) -> bool:
	var lato := Vector2i(d.y, d.x); return board.has_wall(c + lato, c + lato + d) and board.has_wall(c - lato, c - lato + d)


func _scaffale(c: Vector2i) -> bool: return super(c) or posti.get(c, "") == Bottino.FARMACIA and not mobili.has(c)


# --- cosa si trova

func _trova(u: UnitaCarte, posto_: String, to: Vector2i, ev: Array[Dictionary]) -> void:
	_posto = posto_
	match posto_:
		Bottino.MILITARE: _cassa_militare(u, to, ev)
		Bottino.FARMACIA: _farmaco(u, to, ev)
		Bottino.VESTIARIO: _corazza(u, to, ev); _altro_pezzo(u, to, ev)
		Bottino.CAPO: pistole[u.id] = Punti.ORO; _impugna(u); _trovata(u, Arsenale.dal_roster(Punti.ORO), false, 1, to, ev)
		_:
			match Bottino.GENERI.get(posto_, ""):
				Punti.CIBO: _da_mangiare(u, to, ev)
				Punti.ATTREZZI: _attrezzi(u, to, ev)
				_: super(u, posto_, to, ev)
	_posto = ""


## Una carta sola, se ci sta. Da mangiare, a chi e ferito, ci sta sempre: lo mangia subito.
func _carta_o(u: UnitaCarte, id: int, altro: String, to: Vector2i, ev: Array[Dictionary]) -> void:
	if id == Carte.Id.RAZIONE and u.hp < u.max_hp or u.mano.size() < Carte.MANO_MASSIMA and Scorte.ci_sta(u, id): ev.append_array(_trova_carta(u, id))
	elif altro != "": _prende(u, altro, 1, to, ev)


func _farmaco(u: UnitaCarte, to: Vector2i, ev: Array[Dictionary]) -> void:
	var k := Bottino.pesca(Bottino.FARMACI, _rng.randi_range(1, 100))
	if Bottino.CARTE_DI.has(k): _carta_o(u, Bottino.CARTE_DI[k], "benda", to, ev)
	else: _prende(u, k, Bottino.FARMACI_QUANTI[k], to, ev)


func _da_mangiare(u: UnitaCarte, to: Vector2i, ev: Array[Dictionary]) -> void:
	var k := Bottino.pesca(Bottino.CIBO, _rng.randi_range(1, 100)); var prima := ev.size()
	if k != "niente": _carta_o(u, Bottino.CARTE_DI[k], "", to, ev)
	if ev.size() == prima: _niente(u, to, ev)


func _attrezzi(u: UnitaCarte, to: Vector2i, ev: Array[Dictionary]) -> void:
	var k := Bottino.pesca(Bottino.ATTREZZI, _rng.randi_range(1, 100))
	match k:
		"niente": _niente(u, to, ev)
		"ferro": _ferro(u, to, ev)
		"colpi": _prende(u, "colpi", Zombie.COLPI_TROVATI, to, ev)
		"stecca": _prende(u, "stecca", 1, to, ev)
		_: _carta_o(u, Bottino.CARTE_DI[k], "colpi", to, ev)


func _niente(u: UnitaCarte, to: Vector2i, ev: Array[Dictionary]) -> void: ev.append({type = "found_item", unit = u.id, cosa = "niente", quanti = 0, to = to, seen_by = [0]})


## Un'arma, oppure un bel po' di colpi per quella che ha. A volte anche una carta da tiro.
func _cassa_militare(u: UnitaCarte, to: Vector2i, ev: Array[Dictionary]) -> void:
	if armi[u.id].is_empty() or _rng.randi_range(1, 100) > Bottino.SOLO_COLPI: _arma_da_fuoco(u, pulite + 1 + Bottino.GRADO, to, ev)
	else: _munizioni(u, Bottino.MUNIZIONI, to, ev)
	if _rng.randi_range(1, 100) <= Bottino.TIRO: _carta_o(u, Bottino.DA_TIRO[_rng.randi_range(0, Bottino.DA_TIRO.size() - 1)], "", to, ev)


func _munizioni(u: UnitaCarte, n: int, to: Vector2i, ev: Array[Dictionary]) -> void:
	if armi[u.id].is_empty(): _prende(u, "colpi", n, to, ev)
	else: fianco[u.id].colpi += n; _trovata(u, fianco[u.id].quale, true, n, to, ev)


## Negli armadietti, oltre al giubbotto: una protezione per braccia o gambe, un elmetto o gli scarponi.
func _altro_pezzo(u: UnitaCarte, to: Vector2i, ev: Array[Dictionary]) -> void:
	if _rng.randi_range(1, 100) > Bottino.ALTRO_PEZZO: return
	match _rng.randi_range(0, 2):
		0: _veste(u, to, ev)
		1: _carta_o(u, Carte.Id.ELMETTO, "", to, ev)
		2: if not u.scarponi and not u.mano.has(Carte.Id.SCARPONI): _carta_o(u, Carte.Id.SCARPONI, "", to, ev)


# --- il nastro: qui i ferri reggono di piu, e il giubbotto si rattoppa

func _da_nuovo(quale: int) -> int: return Arsenale.ARMI[quale].dura
func _scudo_da_riparare(u: UnitaCarte) -> int:
	var manca: int = Ondate.GIUBBOTTI[giubbotti[u.id]].punti - u.scudo if giubbotti.get(u.id, 0) > 0 else 0
	return manca if manca > 0 else super(u)


## Fuori dalle casse si trovano solo ferri. Le casse della pausa contano come militari, ma senza anticipo.
func _arma(u: UnitaCarte, to: Vector2i, ev: Array[Dictionary]) -> void:
	if _posto in ["", Ondate.CASSA]: _arma_da_fuoco(u, pulite + 1, to, ev)
	else: _ferro(u, to, ev)


## Chi ne ha gia uno consumato lo cambia con uno nuovo; se non c'e niente da guadagnare, colpi.
func _ferro(u: UnitaCarte, to: Vector2i, ev: Array[Dictionary]) -> void:
	var ha := lame[u.id]
	if not ha.is_empty() and (ha.dura < 1 or ha.dura >= Arsenale.ARMI[ha.quale].dura): _prende(u, "colpi", Zombie.COLPI_TROVATI, to, ev); return
	var l := Arsenale.pesca(_rng.randi_range(0, 9999), Arsenale.di(true)); lame[u.id] = {quale = l, dura = Arsenale.ARMI[l].dura}; _trovata(u, l, false, 1, to, ev)


static func grado(a: Dictionary) -> int: return Ondate.DA_ORDA.get(Arsenale.nome_roster(a.quale), 0)


## Una che il suo ruolo sa usare e che non ha. Va nell'equipaggiamento, non in mano. A posti pieni caccia la piu vecchia tra quelle che non impugna, e ne tiene i colpi.
## Una pistola migliore prende il posto della pistola: e lo stesso posto, non c'e niente da scegliere.
func _arma_da_fuoco(u: UnitaCarte, n: int, to: Vector2i, ev: Array[Dictionary]) -> void:
	var sue := armi[u.id]; var via := _da_lasciare(u); var minimo := grado(sue[via]) if via >= 0 else 0
	var fuoco := Ondate.trovabili(u.role, n, "", false).filter(func(a: String) -> bool: return Ondate.DA_ORDA[a] > minimo and not sue.any(func(x: Dictionary) -> bool: return Arsenale.nome_roster(x.quale) == a))
	var corte: Array[String] = []; if pistole[u.id] != Punti.ORO: corte = Ondate.trovabili(u.role, n, pistole[u.id], true)   # meglio di quella d'oro non c'e niente
	if fuoco.is_empty() and corte.is_empty():   # niente di meglio
		_munizioni(u, Ondate.COLPI_DOPPIONE, to, ev); return
	if fuoco.is_empty():
		var p: String = corte[_rng.randi_range(0, corte.size() - 1)]; pistole[u.id] = p; _impugna(u); _trovata(u, Arsenale.dal_roster(p), false, 1, to, ev); return
	var q := Arsenale.dal_roster(fuoco[_rng.randi_range(0, fuoco.size() - 1)]); var nuova := {quale = q, colpi = Munizioni.in_zombie(u.role) + colpi[u.id]}; colpi[u.id] = 0
	if via >= 0:
		var vecchia: Dictionary = sue[via]; nuova.colpi += vecchia.colpi; sue[via] = nuova
		if is_same(fianco[u.id], vecchia): fianco[u.id] = nuova
	else: sue.append(nuova)
	if fianco[u.id].is_empty(): fianco[u.id] = nuova
	_trovata(u, q, false, 1, to, ev)


## Quale delle due lascerebbe per una nuova. -1 = c'e ancora posto.
func _da_lasciare(u: UnitaCarte) -> int:
	var sue := armi[u.id]
	if sue.size() < Bottino.ARMI: return -1
	var peggio := -1
	for i in sue.size(): if i != posto_in_mano(u) and (peggio < 0 or grado(sue[i]) < grado(sue[peggio])): peggio = i
	return peggio


# --- in mano

## Quale posto dell'equipaggiamento impugna: -1 la pistola.
func posto_in_mano(u: UnitaCarte) -> int:
	if seconda.get(u.id, false): for i in armi[u.id].size(): if is_same(armi[u.id][i], fianco[u.id]): return i
	return -1


## Cosa puo prendere in mano adesso: posti di `armi`, o -1.
func impugnabili(u: UnitaCarte) -> Array[int]:
	var out: Array[int] = []
	if not _puo(u) or u.team != 0 or u.ap < Bottino.CAMBIO: return out
	var ora := posto_in_mano(u)
	for i in armi[u.id].size(): if i != ora and armi[u.id][i].colpi > 0: out.append(i)
	if ora >= 0: out.append(-1)
	return out


func puo_cambiare(u: UnitaCarte) -> bool: return not impugnabili(u).is_empty()


## Senza dire quale: dalla pistola alla migliore, da una trovata alla pistola.
func quella_giusta(u: UnitaCarte) -> int:
	if posto_in_mano(u) >= 0: return -1
	var meglio := -1
	for i in impugnabili(u): if i >= 0 and (meglio < 0 or grado(armi[u.id][i]) > grado(armi[u.id][meglio])): meglio = i
	return meglio


func _applica(a: Dictionary) -> Array[Dictionary]:
	if a.get("type") == "swap" and not is_over: return _imbraccia(get_unit(a.get("unit")) as UnitaCarte, a.get("posto"))
	return super(a)


func _imbraccia(u: UnitaCarte, posto_: Variant) -> Array[Dictionary]:
	if u == null or not puo_cambiare(u): return []
	var i: int = posto_ if posto_ is int else quella_giusta(u)
	if i not in impugnabili(u): return []
	u.ap -= Bottino.CAMBIO; seconda[u.id] = i >= 0
	if i >= 0: fianco[u.id] = armi[u.id][i]
	_impugna(u); return [{type = "swap", unit = u.id, quale = fianco[u.id].quale if i >= 0 else -1, posto = i, seen_by = [0]}]
