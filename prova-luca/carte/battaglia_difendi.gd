class_name BattagliaDifendi
extends BattagliaMana
## DIFENDI O MUORI: BattagliaMana (orde, gadget, poteri) con la preparazione tower defense.
## Azioni nuove: {type = "difesa", unit, quale, to} solo in preparazione (Fase.PAUSA), gratis di azioni.
## Eventi nuovi: difesa {quale,to,rottami,energia} trappola {quale,to} generatore {vita,damage}
##   generatore_giu {} rottami {quanto,piu} colpo_difesa {unit,quale,to,vita,damage} difesa_giu {quale,to,spente}
## I morti hanno {type = "abbatte", unit, to}: 1 azione, una manata alla difesa accanto (Assedio).

var rottami := Difendi.ROTTAMI_INIZIO
var energia := Difendi.ENERGIA_INIZIO
var generatore := Vector2i(-1, -1)
var generatore_vita := Difendi.GENERATORE_VITA
var difese: Dictionary[Vector2i, Dictionary] = {}   # casella -> {tipo, vita}
var _morsi := Vector2i(-1, 0)   # round, e quanto ha gia perso il generatore in quel turno


func _init(b: TavolaCarte, us: Array[Unit], sd: int, casse_mappa: Array, altri_posti: Dictionary) -> void:
	super(b, us, sd, casse_mappa, altri_posti)
	riposo = 99   # preparazione vera: l'orda parte solo col PRONTI


static func crea(m: Mappa, tavola: TavolaCarte, sd: int, ruoli: Array) -> BattagliaDifendi:
	var b := BattagliaDifendi.new(tavola, squadra(m, tavola, ruoli), sd, m.casse_carte, Bottino.dove(m))
	if m is MappaAvamposto: b.generatore = (m as MappaAvamposto).GENERATORE
	return b


func guardia_larga() -> bool: return false   # la guardia che spara anche a chi era gia a tiro e della Sopravvivenza: qui decide Nicholas (SOSPESI 73)
func vaganti_piu() -> int: return 0   # le orde qui restano quelle di Nicholas
func preparazione() -> bool: return fase == Fase.PAUSA and not is_over
func generatore_vivo() -> bool: return generatore_vita > 0
func puo_chiudere() -> bool: return preparazione() and current_team == 0


## Dove si puo piazzare adesso quella difesa: intorno alla base, casella libera.
func dove_difesa(q: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if not preparazione() or current_team != 0 or q not in Difendi.DIFESE: return out
	var v := Difendi.voce(q)
	if rottami < v.rottami or energia < v.energia: return out
	var strette := Cantiere.strette(board, generatore, _ingressi() + living(0).map(func(u: Unit) -> Vector2i: return u.cell))
	for y in board.size.y: for x in board.size.x:
		var c := Vector2i(x, y)
		if c == generatore or difese.has(c) or torrette.has(c) or sveglie.has(c): continue
		if _is_occupied(c) or posti.has(c) or corpi.has(c): continue
		var libera := board.is_walkable(c) and not board.is_crate(c)
		if q in Difendi.TERRA:
			if libera: out.append(c)   # a terra, ci si passa sopra: e il punto
		elif libera and not strette.has(c): out.append(c)
	return out


## Le caselle da cui entrano i morti: restano sempre libere e collegate al generatore.
func _ingressi() -> Array: return MappaAvamposto.BRECCHE.map(func(x: Array) -> Vector2i: return x[1])


func _di_tipo(quali: Array) -> Array: return difese.keys().filter(func(c: Vector2i) -> bool: return difese[c].tipo in quali)
func ripetitori() -> Array: return _di_tipo([Difendi.Difesa.RIPETITORE])
func utenze() -> Array: return _di_tipo(Difendi.ELETTRICHE)
## Le difese che chiudono la casella, con la vita che resta: sono quelle che i morti prendono a manate.
func chiuse() -> Dictionary:
	var out := {}
	for c in difese: if difese[c].tipo not in Difendi.TERRA: out[c] = difese[c].vita
	return out


func chiuse_per(_z: UnitaZombie) -> Dictionary: return chiuse()


func _abbatte(z: UnitaZombie, to: Variant) -> Array[Dictionary]:
	if z == null or z.accoltellato or not to is Vector2i or to not in Assedio.accanto(board, z.cell, chiuse_per(z)): return []
	z.ap -= 1; var ev: Array[Dictionary] = []; _colpita(to, Assedio.manata(z), z.id, ev); return ev


func _colpita(c: Vector2i, danno: int, chi: int, ev: Array[Dictionary]) -> void:
	var d := difese[c]; d.vita = maxi(0, d.vita - danno)
	ev.append({type = "colpo_difesa", unit = chi, quale = d.tipo, to = c, vita = d.vita, damage = danno, seen_by = [0, 1]})
	if d.vita < 1: _cade_difesa(c, ev)


## Giu: la casella si riapre. Se era un ripetitore, chi resta senza corrente si ferma subito.
func _cade_difesa(c: Vector2i, ev: Array[Dictionary]) -> void:
	var q: int = difese[c].tipo; var prima := rete()
	difese.erase(c); torrette.erase(c); (board as TavolaCarte)._crates.erase(c)
	var ora := rete(); var spente := utenze().filter(func(u: Vector2i) -> bool: return prima.has(u) and not ora.has(u)).size()
	ev.append({type = "difesa_giu", quale = q, to = c, spente = spente, seen_by = [0, 1]}); ev.append_array(_refresh_sight())


func rete() -> Dictionary[Vector2i, Vector2i]: return ReteCorrente.rete(generatore, generatore_vivo(), ripetitori(), utenze())


## Senza corrente le torrette dell'Avamposto non sparano. Quelle dei gadget e del mana vanno a batteria.
func _sparano_le_torrette(ev: Array[Dictionary]) -> void:
	var accese := rete(); var ferme: Dictionary[Vector2i, int] = {}
	for c: Vector2i in torrette.keys():
		if difese.has(c) and not accese.has(c): ferme[c] = torrette[c]; torrette.erase(c)
	super(ev)
	for c in _di_tipo([Difendi.Difesa.TORRETTA]):
		if not torrette.has(c) and not ferme.has(c): difese.erase(c)   # finiti i colpi: se n'e andata con la sua casella
	for c in ferme: torrette[c] = ferme[c]


func _applica(a: Dictionary) -> Array[Dictionary]:
	if a.get("type") == "difesa": return _piazza_difesa(a.get("quale"), a.get("to"))
	if a.get("type") == "abbatte": return _abbatte(_ready_unit(a.get("unit")) as UnitaZombie, a.get("to")) if not is_over else [] as Array[Dictionary]
	var ev := super(a)
	_trappole(ev)
	return ev


func _piazza_difesa(q: Variant, to: Variant) -> Array[Dictionary]:
	if not q is int or not to is Vector2i or to not in dove_difesa(q): return []
	var v := Difendi.voce(q); rottami -= v.rottami; energia -= v.energia
	difese[to] = {tipo = q, vita = v.vita}
	if q == Difendi.Difesa.TORRETTA:
		torrette[to] = Difendi.TORRETTA_COLPI; board.add_crate(to)
	elif q not in Difendi.TERRA:
		board.add_crate(to)
	return [{type = "difesa", quale = q, to = to, rottami = rottami, energia = energia, seen_by = [0, 1]}]


## I morti abbattuti lasciano rottami, chiunque li abbatta; l'orda respinta paga e ricarica. Si guarda a mossa finita: "cleared" arriva per ultimo.
func apply(a: Dictionary) -> Array[Dictionary]:
	var ev := super(a); _incassa(ev); return ev


func _incassa(ev: Array[Dictionary]) -> void:
	var caduti := ev.filter(func(e: Dictionary) -> bool: return e.type == "eliminated" and units[e.unit].team == 1).size()
	if caduti > 0:
		rottami += caduti * Difendi.ROTTAMI_MORTO
		ev.append({type = "rottami", quanto = rottami, piu = caduti * Difendi.ROTTAMI_MORTO, seen_by = [0]})
	for e in ev.duplicate():
		if e.type == "cleared":
			rottami += Difendi.premio_orda(e.numero)
			if generatore_vivo(): energia = mini(Difendi.ENERGIA_MASSIMA, energia + Difendi.ENERGIA_ORDA)
			riposo = 99   # preparazione lunga quanto serve, poi PRONTI
			ev.append({type = "rottami", quanto = rottami, piu = Difendi.premio_orda(e.numero), orda = true, seen_by = [0]})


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
	return generatore if punta_generatore(z) else super(z)


func punta_generatore(z: UnitaZombie) -> bool: return generatore_vivo() and generatore != Vector2i(-1, -1) and (z.boss() or z.tipo in [Zombie.Tipo.BESTIONE, Zombie.Tipo.CORAZZATO] or z.id % 2 == 0)


## Trappole e generatore, dopo ogni azione: filo, mine, recinzione, morsi al generatore.
func _trappole(ev: Array[Dictionary]) -> void:
	if is_over: return
	var accese := rete()
	for z: UnitaZombie in living(1).duplicate():
		if not z.is_alive(): continue
		for c: Vector2i in difese.keys():
			if not difese.has(c) or not z.is_alive(): continue
			var q: int = difese[c].tipo
			if z.cell == c and q != Difendi.Difesa.MINA: _calpesta(z, ev)   # chi ci e finito sopra senza camminare: spinto, o appena entrato
			elif q == Difendi.Difesa.MINA and maxi(absi(z.cell.x - c.x), absi(z.cell.y - c.y)) <= Difendi.MINA_RAGGIO:
				difese.erase(c)
				ev.append({type = "trappola", quale = q, to = c, target = z.id, seen_by = [0, 1]})
				for x: UnitaZombie in living(1).duplicate():
					if maxi(absi(x.cell.x - c.x), absi(x.cell.y - c.y)) <= Difendi.MINA_RAGGIO: _ferisci(x, Difendi.MINA_DANNO, ev)
			elif q == Difendi.Difesa.RECINZIONE and accese.has(c) and energia >= Difendi.RECINZIONE_ENERGIA and maxi(absi(z.cell.x - c.x), absi(z.cell.y - c.y)) <= 1 and z.cell != c and _tocca_a(difese[c], z):
				energia -= Difendi.RECINZIONE_ENERGIA
				_ferisci(z, Difendi.RECINZIONE_DANNO, ev); z.ap = 0
				ev.append({type = "trappola", quale = q, to = c, target = z.id, seen_by = [0, 1]})
	_generatore_sotto_attacco(ev)


## Una volta a turno per morto: vero, e se lo segna.
func _tocca_a(d: Dictionary, z: UnitaZombie) -> bool:
	if not d.has("presi"): d.presi = {}
	if d.presi.get(z.id, -1) == round_number: return false
	d.presi[z.id] = round_number; return true


## Di qui solo il filo; le altre trappole in BattagliaFortezza.
func _calpesta(_z: UnitaZombie, _ev: Array[Dictionary]) -> bool: return true


func _ferisci(z: UnitaCarte, danno: int, ev: Array[Dictionary]) -> void:
	var d := z.subisci(danno)
	ev.append({type = "hurt", unit = z.id, damage = d.vita, seen_by = [0, 1]})
	if not z.is_alive(): _muoiono([z], ev)


func _generatore_sotto_attacco(ev: Array[Dictionary]) -> void:
	if not generatore_vivo() or generatore == Vector2i(-1, -1) or current_team != 1: return
	var addosso := 0
	for z: UnitaZombie in living(1):
		if maxi(absi(z.cell.x - generatore.x), absi(z.cell.y - generatore.y)) <= 1: addosso += 1
	if addosso == 0: return
	if _morsi.x != round_number: _morsi = Vector2i(round_number, 0)
	var danno := mini(addosso, Difendi.GENERATORE_MASSIMO) * Difendi.GENERATORE_DANNO - _morsi.y   # si passa di qui a ogni mossa: il conto e a turno
	if danno < 1: return
	_morsi.y += danno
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
	var accese := rete()
	for c: Vector2i in difese:
		if difese[c].tipo != Difendi.Difesa.FARO or not accese.has(c): continue
		for z: UnitaZombie in living(1):
			if (z.cell - c).length() <= Difendi.FARO_RAGGIO and not _visible[0].has(z.id):
				_visible[0][z.id] = true
				ev.append({type = "spotted", unit = z.id, cell = z.cell, seen_by = [0]})
	return ev
