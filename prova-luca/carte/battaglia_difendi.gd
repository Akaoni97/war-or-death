class_name BattagliaDifendi
extends BattagliaMana
## DIFENDI O MUORI: BattagliaMana (orde, gadget, poteri) con la preparazione tower defense.
## Azioni nuove: {type = "difesa", unit, quale, to} solo in preparazione (Fase.PAUSA), gratis di azioni.
## Eventi nuovi: difesa {quale,to,rottami,energia} trappola {quale,to} generatore {vita,damage}
##   generatore_giu {} rottami {quanto,piu} difesa_giu {quale,to}

var rottami := Difendi.ROTTAMI_INIZIO
var energia := Difendi.ENERGIA_INIZIO
var generatore := Vector2i(-1, -1)
var generatore_vita := Difendi.GENERATORE_VITA
var difese: Dictionary[Vector2i, Dictionary] = {}   # casella -> {tipo, vita}
var _morti_contati := 0


func _init(b: TavolaCarte, us: Array[Unit], sd: int, casse_mappa: Array, altri_posti: Dictionary) -> void:
	super(b, us, sd, casse_mappa, altri_posti)
	riposo = 99   # preparazione vera: l'orda parte solo col PRONTI


static func crea(m: Mappa, tavola: TavolaCarte, sd: int, ruoli: Array) -> BattagliaDifendi:
	var b := BattagliaDifendi.new(tavola, squadra(m, tavola, ruoli), sd, m.casse_carte, Bottino.dove(m))
	if m is MappaAvamposto: b.generatore = (m as MappaAvamposto).GENERATORE
	return b


func preparazione() -> bool: return fase == Fase.PAUSA and not is_over
func generatore_vivo() -> bool: return generatore_vita > 0
func puo_chiudere() -> bool: return preparazione() and current_team == 0


## Dove si puo piazzare adesso quella difesa: intorno alla base, casella libera.
func dove_difesa(q: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if not preparazione() or current_team != 0 or q not in Difendi.DIFESE: return out
	var v := Difendi.voce(q)
	if rottami < v.rottami or energia < v.energia: return out
	if q in [Difendi.Difesa.TORRETTA, Difendi.Difesa.FARO, Difendi.Difesa.RECINZIONE] and not generatore_vivo(): return out
	for y in board.size.y: for x in board.size.x:
		var c := Vector2i(x, y)
		if c == generatore or difese.has(c) or torrette.has(c) or sveglie.has(c): continue
		if generatore != Vector2i(-1, -1) and (c - generatore).length() > Difendi.RAGGIO_BASE: continue
		if _is_occupied(c) or posti.has(c) or corpi.has(c): continue
		var libera := board.is_walkable(c) and not board.is_crate(c)
		if q == Difendi.Difesa.FILO or q == Difendi.Difesa.MINA:
			if libera: out.append(c)   # a terra, ci si passa sopra: e il punto
		elif libera and _non_chiude(c): out.append(c)
	return out


func _applica(a: Dictionary) -> Array[Dictionary]:
	if a.get("type") == "difesa": return _piazza_difesa(a.get("quale"), a.get("to"))
	var prima := living(1).size()
	var ev := super(a)
	_conta_morti(prima, ev)
	_trappole(ev)
	return ev


func _piazza_difesa(q: Variant, to: Variant) -> Array[Dictionary]:
	if not q is int or not to is Vector2i or to not in dove_difesa(q): return []
	var v := Difendi.voce(q); rottami -= v.rottami; energia -= v.energia
	difese[to] = {tipo = q, vita = v.vita}
	if q == Difendi.Difesa.TORRETTA:
		torrette[to] = Difendi.TORRETTA_COLPI; board.add_crate(to)
	elif q not in [Difendi.Difesa.FILO, Difendi.Difesa.MINA]:
		board.add_crate(to)
	return [{type = "difesa", quale = q, to = to, rottami = rottami, energia = energia, seen_by = [0, 1]}]


## I morti abbattuti lasciano rottami; l'orda respinta paga e ricarica.
func _conta_morti(prima: int, ev: Array[Dictionary]) -> void:
	var caduti := maxi(0, prima - living(1).size())
	if caduti > 0 and fase == Fase.ORDA:
		rottami += caduti * Difendi.ROTTAMI_MORTO
		ev.append({type = "rottami", quanto = rottami, piu = caduti * Difendi.ROTTAMI_MORTO, seen_by = [0]})
	for e in ev:
		if e.type == "cleared":
			rottami += Difendi.premio_orda(e.numero)
			if generatore_vivo(): energia = mini(Difendi.ENERGIA_MASSIMA, energia + Difendi.ENERGIA_ORDA)
			riposo = 99   # preparazione lunga quanto serve, poi PRONTI
			ev.append({type = "rottami", quanto = rottami, piu = Difendi.premio_orda(e.numero), seen_by = [0]})


## Le torrette restano tra le orde: la pausa delle orde le smonta, qui si rimontano.
func _respinta(ev: Array[Dictionary]) -> void:
	var tenute := torrette.duplicate()
	super(ev)
	for c: Vector2i in tenute:
		if difese.has(c) and difese[c].tipo == Difendi.Difesa.TORRETTA:
			torrette[c] = tenute[c]; board.add_crate(c)
	for i in range(ev.size() - 1, -1, -1):
		if ev[i].type == "turret_out" and difese.has(ev[i].to): ev.remove_at(i)


## Meta dei morti: i grossi e uno su due vanno dritti al generatore, gli altri alla squadra.
func _meta_di(z: UnitaZombie) -> Vector2i:
	if generatore_vivo() and generatore != Vector2i(-1, -1) and (z.boss() or z.tipo in [Zombie.Tipo.BESTIONE, Zombie.Tipo.CORAZZATO] or z.id % 2 == 0):
		return generatore
	return super(z)


## Trappole e generatore, dopo ogni azione: filo, mine, recinzione, morsi al generatore.
func _trappole(ev: Array[Dictionary]) -> void:
	if is_over: return
	for z: UnitaZombie in living(1).duplicate():
		if not z.is_alive(): continue
		for c: Vector2i in difese.keys():
			if not difese.has(c) or not z.is_alive(): continue
			var q: int = difese[c].tipo
			if q == Difendi.Difesa.FILO and z.cell == c:
				_ferisci(z, Difendi.FILO_DANNO, ev); z.ap = maxi(0, z.ap - 1)
				ev.append({type = "trappola", quale = q, to = c, target = z.id, seen_by = [0, 1]})
			elif q == Difendi.Difesa.MINA and maxi(absi(z.cell.x - c.x), absi(z.cell.y - c.y)) <= Difendi.MINA_RAGGIO:
				difese.erase(c)
				ev.append({type = "trappola", quale = q, to = c, target = z.id, seen_by = [0, 1]})
				for x: UnitaZombie in living(1).duplicate():
					if maxi(absi(x.cell.x - c.x), absi(x.cell.y - c.y)) <= Difendi.MINA_RAGGIO: _ferisci(x, Difendi.MINA_DANNO, ev)
			elif q == Difendi.Difesa.RECINZIONE and generatore_vivo() and energia >= Difendi.RECINZIONE_ENERGIA and maxi(absi(z.cell.x - c.x), absi(z.cell.y - c.y)) <= 1 and z.cell != c:
				energia -= Difendi.RECINZIONE_ENERGIA
				_ferisci(z, Difendi.RECINZIONE_DANNO, ev); z.ap = 0
				ev.append({type = "trappola", quale = q, to = c, target = z.id, seen_by = [0, 1]})
	_generatore_sotto_attacco(ev)


func _ferisci(z: UnitaZombie, danno: int, ev: Array[Dictionary]) -> void:
	var d := z.subisci(danno)
	ev.append({type = "hurt", unit = z.id, damage = d.vita, seen_by = [0, 1]})
	if not z.is_alive(): _muoiono([z], ev)


func _generatore_sotto_attacco(ev: Array[Dictionary]) -> void:
	if not generatore_vivo() or generatore == Vector2i(-1, -1) or current_team != 1: return
	var addosso := 0
	for z: UnitaZombie in living(1):
		if maxi(absi(z.cell.x - generatore.x), absi(z.cell.y - generatore.y)) <= 1: addosso += 1
	if addosso == 0: return
	var danno := mini(addosso, Difendi.GENERATORE_MASSIMO) * Difendi.GENERATORE_DANNO
	generatore_vita = maxi(0, generatore_vita - danno)
	ev.append({type = "generatore", vita = generatore_vita, damage = danno, to = generatore, seen_by = [0, 1]})
	if generatore_vita <= 0:
		energia = 0
		ev.append({type = "generatore_giu", to = generatore, seen_by = [0, 1]})
		ev.append(_finish(1))


## Generatore giu = avamposto caduto: qui la notte finisce subito.
func _finish(t: int) -> Dictionary:
	if not generatore_vivo():
		is_over = true; winner = 1
		return {type = "over", winner = winner, seen_by = [0, 1]}
	return super(t)


## Il faro rivela: i morti nel suo raggio si vedono anche nel buio.
func _refresh_sight() -> Array[Dictionary]:
	var ev := super()
	for c: Vector2i in difese:
		if difese[c].tipo != Difendi.Difesa.FARO or not generatore_vivo(): continue
		for z: UnitaZombie in living(1):
			if (z.cell - c).length() <= Difendi.FARO_RAGGIO and not _visible[0].has(z.id):
				_visible[0][z.id] = true
				ev.append({type = "spotted", unit = z.id, cell = z.cell, seen_by = [0]})
	return ev
