class_name CpuIncursione
extends CpuSquadra
## Il computer nell'Incursione: quando aprire la porta, come, e cosa ci tira dentro. Il resto e il carattere di sempre (CpuSquadra).
## Sa solo quello che sa la sua squadra: se la porta e stata aperta in silenzio e non l'ha vista, per lui e ancora chiusa.

const PESI := {Incursione.SALTA: 45, Incursione.CALCIO: 35, Incursione.PIANO: 20}   # come entra, a caso a ogni manche
const PRESTO := [2, 4]         # fra che round apre chi attacca
const TARDI := [4, 7]          # e chi preferisce difendere
const LARGO := 1.6             # finche la porta e chiusa sta lontano dalle caselle che ci danno contro: di li entra lo scoppio
const SPAZZATA := 0.7          # e allo scoperto non resta dove si vede da chi apre
const FUMA := 0.6              # in quante manche copre l'entrata col fumogeno

var modo := ""
var quando := 0
var _fuma := false
var _in_vista := {}            # caselle allo scoperto che si vedono da dietro la porta, quando e aperta
var _coperta := -9             # round dell'ultimo fumogeno sulla porta


func _parti(b: BattagliaTattica) -> void:
	var r: Array = TARDI if _c("difende", 0.0) > 0 else PRESTO
	quando = randi_range(r[0], r[1]); _fuma = randf() < FUMA; var n := randi_range(1, 100)
	for m: String in PESI: n -= PESI[m]; if modo == "" and n <= 0: modo = m
	# la strada per la difesa si conta a porta aperta
	var vera := b.board; b.board = _aperta(b); super(b)
	var occhio: Vector2i = MappaIncursione.PORTA[1 - _mia(b)]
	for x in b.board.size.x: for y in b.board.size.y:
		var c := Vector2i(x, y)
		if _di_la(c, occhio) or not b.board.is_walkable(c): continue
		if b.board.has_line_of_sight(occhio, c) and not b.board.is_covered(c, occhio): _in_vista[c] = true
	b.board = vera


## Chi difende tiene il posto solo finche aspetta: a porta aperta, o quando tocca a lui aprirla, avanza come gli altri. Se no due manche su tre finivano a tempo.
func _turno(b: BattagliaTattica) -> void:
	if _c("difende", 0.0) > 0 and (_ora(b) or not _in(b).porta_nota[team]): carattere = carattere.duplicate(); carattere.difende = 0.0; _posti.clear()
	super(b)


static func _aperta(b: Battle) -> TavolaCarte: var t := TavolaCarte.da(b.board); t._walls.erase(t._edge(MappaIncursione.PORTA[0], MappaIncursione.PORTA[1])); return t


func _idee() -> Array: var i := super(); i.push_front(_fumo); i.push_front(_porta); return i


func _in(b: Battle) -> BattagliaIncursione: return b as BattagliaIncursione
func _mia(b: Battle) -> int: return 0 if _lato_porta(b) else 1
func _lato_porta(b: Battle) -> bool: var v := b.living(team); return v.is_empty() or v[0].cell.x < MappaIncursione.PORTA[1].x


## Ormai e ora: il round scelto, o il nemico ha gia aperto.
func _ora(b: Battle) -> bool: return b.round_number >= quando


func _porta(b: BattagliaTattica) -> Dictionary:
	var i := _in(b)
	if i == null or not i.porta_nota[team] or not _ora(b): return {}
	var qui: Vector2i = MappaIncursione.PORTA[_mia(b)]
	if modo == Incursione.SALTA:
		for u: UnitaCarte in b.living(team):
			var pos := u.mano.find(Carte.Id.GRANATA)
			if pos < 0 or u.ap < 1: continue
			for c: Vector2i in [qui, qui + Vector2i(-1 if qui == MappaIncursione.PORTA[0] else 1, 0)]:
				if c in b.bersagli(u, Carte.Id.GRANATA) and not b.living(team).any(func(x: Unit) -> bool: return x.cell in b.area_granata(c)): return {type = "card", unit = u.id, card = pos, to = c}
		if b.round_number < quando + 2: return {}
	for u: UnitaCarte in b.living(team):
		var to := i.porta_davanti(u)
		if to != BattagliaTattica.NESSUNA: return {type = "porta", unit = u.id, to = to, modo = Incursione.PIANO if modo == Incursione.PIANO else Incursione.CALCIO}
	# uno solo ci va, il piu vicino: gli altri restano al largo
	var chi: Unit = null; var passi := Cpu.distances(b.board, [qui] as Array[Vector2i])
	for u in b.living(team): if u.ap > 0 and (chi == null or passi.get(u.cell, LONTANO) < passi.get(chi.cell, LONTANO)): chi = u
	if chi == null: return {}
	var dove := chi.cell
	for c: Vector2i in b.reachable(chi): if passi.get(c, LONTANO) < passi.get(dove, LONTANO): dove = c
	return {type = "move", unit = chi.id, to = dove} if dove != chi.cell else {}


## A porta aperta: fumo sulla soglia dalla parte del nemico, prima di passarci.
func _fumo(b: BattagliaTattica) -> Dictionary:
	var i := _in(b)
	if i == null or i.porta_nota[team] or not _fuma or b.round_number < _coperta + Carte.FUMO_ROUND + 1: return {}
	var di_la: Vector2i = MappaIncursione.PORTA[1 - _mia(b)]
	if (b.board as TavolaCarte).fumo.has(di_la) or b.living(team).any(func(u: Unit) -> bool: return _di_la(u.cell, di_la)): return {}
	if b.visible_enemies(team).is_empty() and _last_seen.is_empty() or b.living(team).any(func(u: Unit) -> bool: return _ha_tiro(b, u)): return {}
	for u: UnitaCarte in b.living(team):
		var pos := u.mano.find(Carte.Id.FUMOGENO)
		if pos >= 0 and u.ap > 0 and di_la in b.bersagli(u, Carte.Id.FUMOGENO): _coperta = b.round_number; return {type = "card", unit = u.id, card = pos, to = di_la}
	return {}


static func _di_la(c: Vector2i, soglia: Vector2i) -> bool: return (c.x >= MappaIncursione.PORTA[1].x) == (soglia == MappaIncursione.PORTA[1])


## Finche la crede chiusa nessuno sosta davanti alla porta.
func _value(b: Battle, u: Unit, c: Vector2i, foes: Array[Unit], walk: Dictionary, ap_left: int) -> float:
	var v := super(b, u, c, foes, walk, ap_left); var i := _in(b)
	if i != null and i.porta_nota[team]:
		var d: Vector2i = (c - MappaIncursione.PORTA[_mia(b)]).abs()
		if maxi(d.x, d.y) <= 1: v -= LARGO
		elif _in_vista.has(c): v -= SPAZZATA
	return v


## Chi aspetta tiene la porta sotto tiro.
func _prima_di_finire(b: BattagliaTattica) -> Dictionary:
	var a := super(b); var i := _in(b)
	if not a.is_empty() or i == null: return a
	var qui: Vector2i = MappaIncursione.PORTA[_mia(b)]
	for u: UnitaCarte in b.living(team): if b.puo_guardia(u) and not u.guardia and b._sorveglia(u, qui): return {type = "guard", unit = u.id}
	return {}
