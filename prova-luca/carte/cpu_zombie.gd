class_name CpuZombie
extends Cpu
## La testa dei morti: poca. Ognuno pensa per se: morde chi ha accanto, va verso chi vede o verso l'ultimo rumore, se no ciondola.
## Se una barricata gli chiude la strada, la butta giu. Una vetrina e una porta come un'altra: la spacca a manate e la scavalca, se fa prima (TavolaZombie).

var _caso := RandomNumberGenerator.new()    # suo: non sposta i dadi della partita


func _init(sd := 0) -> void: super(1, [] as Array[Vector2i]); _caso.seed = sd


func choose(battle: Battle) -> Dictionary:
	var b := battle as BattagliaZombie
	if b.is_over or b.current_team != team: return {type = "end_turn"}
	for z: UnitaZombie in b.living(team):
		if z.ap < 1 or z.fermo or b.dorme(z): continue
		var a := _pensa(b, z)
		if not a.is_empty(): return a
		z.fermo = true
	return {type = "end_turn"}


func _pensa(b: BattagliaZombie, z: UnitaZombie) -> Dictionary:
	var preda := b.vede_chi(z)
	if preda != null: z.meta = preda.cell
	var vicini := b.mordibili(z)
	if not vicini.is_empty():
		vicini.sort_custom(func(x: Unit, y: Unit) -> bool: var p: int = b.presa.get(x.id, 0); var q: int = b.presa.get(y.id, 0); return p > q if p != q else x.hp < y.hp)   # prima chi tengono gia
		return {type = "bite", unit = z.id, target = vicini[0].id}
	if z.accoltellato: return {}                 # ha morso: resta attaccato
	if z.tipo == Zombie.Tipo.URLATORE and preda != null:
		return {} if z.has_shot else {type = "scream", unit = z.id}   # chi ha urlato resta li a guardare
	if z.meta != BattagliaTattica.NESSUNA and preda == null and maxi(absi(z.meta.x - z.cell.x), absi(z.meta.y - z.cell.y)) <= 1: z.meta = BattagliaTattica.NESSUNA
	return _ciondola(b, z) if z.meta == BattagliaTattica.NESSUNA else _verso(b, z)


func _verso(b: BattagliaZombie, z: UnitaZombie) -> Dictionary:
	var tav := b.board as TavolaCarte; var tz := b._tz(); var mira: Array[Vector2i] = [z.meta]
	var passi := distances(tav, mira) if tz == null else tz.passi_dei_morti(mira); var qui: int = passi.get(z.cell, 999)
	if tz != null and qui < 999:
		var vetro := finestra(b, z, passi)
		if not vetro.is_empty(): return vetro
	if qui == 999 and not tav.barricate.is_empty():   # la strada e sbarrata: verso le assi, e giu
		var assi := b.sfondabili(z)
		if not assi.is_empty(): return {type = "force", unit = z.id, to = assi[0]}
		var mete: Array[Vector2i] = []
		for k in tav.barricate: for bordo in tav.barricate[k]: mete.append(bordo[0]); mete.append(bordo[1])
		passi = distances(b.board, mete); qui = passi.get(z.cell, 999)
	var meglio := z.cell; var meno := 1 << 30   # basta un passo piu vicino, anche se la meta e in capo alla mappa: altrimenti resta fermo per sempre
	for c: Vector2i in b.reachable(z):
		var v: int = passi.get(c, 999) * 10 + (c - z.meta).length_squared() / 40
		if v < meno and passi.get(c, 999) < qui: meno = v; meglio = c
	return {} if meglio == z.cell else {type = "move", unit = z.id, to = meglio}


## La strada piu corta passa da una finestra che ha accanto? Cosa farle, se si.
static func finestra(b: BattagliaZombie, u: UnitaCarte, passi: Dictionary) -> Dictionary:
	var f := b.finestre_vicine(u); var qui: int = passi.get(u.cell, 999)
	for c in b.apribili(u): if passi.get(c, 999) + 1 + Porte.PESO[b._tav().porta_chiusa(u.cell, c).stato] <= qui: return Porte.mossa(u, c)   # e una porta chiusa e come una finestra
	for c in f:
		if passi.get(c, 999) + 1 + Finestre.PESO[f[c]] > qui: continue
		if not Finestre.aperta(f[c]): return {type = "smash", unit = u.id, to = c}
		if c in b.scavalcabili(u): return {type = "climb", unit = u.id, to = c}
	return {}


## Senza un motivo si muovono poco e a caso, e una volta sola.
func _ciondola(b: BattagliaZombie, z: UnitaZombie) -> Dictionary:
	z.fermo = true
	if z.ap < 2 or _caso.randf() < 0.4: return {}
	var c := b.reachable(z).keys(); c.erase(z.cell)
	return {} if c.is_empty() else {type = "move", unit = z.id, to = c[_caso.randi_range(0, c.size() - 1)]}
