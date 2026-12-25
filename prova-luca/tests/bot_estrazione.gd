class_name BotEstrazione
extends CpuTattica
## Non e una prova: e chi gioca le partite di prova dell'Estrazione al posto della persona. Va alla chiave e poi all'uscita, combatte se vede qualcuno.
## avido: prima fruga tutto quello che trova aperto; con le porte apre anche le stanze chiuse. Gioca peggio di una persona: serve per confrontare, non per dire quanto e difficile.

var avido := false
var porte := false


func _init(fruga := false, sfonda := false) -> void: super(0, [Vector2i(12, 7)] as Array[Vector2i]); avido = fruga; porte = sfonda


func choose(battle: Battle) -> Dictionary:
	var b := battle as BattagliaEstrazione
	if b.is_over or b.current_team != 0: return {type = "end_turn"}
	for u: UnitaEstrazione in b.living(0):
		if u.ap < 1: continue
		var a := _pensa(b, u)
		if not a.is_empty(): return a
	return {type = "end_turn"}


func _pensa(b: BattagliaEstrazione, u: UnitaEstrazione) -> Dictionary:
	var nemici := b.visible_enemies(0)
	if b.puo_estrarre(u): return {type = "estrai", unit = u.id}
	for x: UnitaCarte in b.accoltellabili(u): return {type = "knife", unit = u.id, target = x.id}
	var kit := u.mano.find(Carte.Id.KIT)
	if kit >= 0 and u.max_hp - u.hp >= 2: return {type = "card", unit = u.id, card = kit, to = u.cell}
	for id: int in [Carte.Id.PIASTRA, Carte.Id.GIUBBOTTO]: if u.mano.has(id) and not nemici.is_empty() and not b.bersagli(u, id).is_empty(): return {type = "card", unit = u.id, card = u.mano.find(id), to = u.cell}
	if u.sangue > 0 and u.hp <= 3: return {type = "bandage", unit = u.id}
	var voto := 0.05; var out := {}
	if not u.has_shot:
		for f in nemici: var p := _tiro(b, u, f); if not p.is_empty() and _shot(p.damage, f, p.chance) + 0.4 > voto: voto = _shot(p.damage, f, p.chance) + 0.4; out = {type = "shoot", unit = u.id, target = f.id}
	if nemici.is_empty():
		for c in b.casse_vicine(u): return {type = "search", unit = u.id, to = c}
		if porte: for c in b.sfondabili(u): return {type = "force", unit = u.id, to = c}
	var passi := _passi(b, _dove(b, u, nemici)); var qui := _value(b, u, u.cell, nemici, passi, u.ap) if not nemici.is_empty() else -float(passi.get(u.cell, 99))
	for c: Vector2i in b.reachable(u):
		if c == u.cell: continue
		var v := (_value(b, u, c, nemici, passi, u.ap - 1) if not nemici.is_empty() else -float(passi.get(c, 99))) - qui
		if v > voto: voto = v; out = {type = "move", unit = u.id, to = c}
	if out.is_empty() and b.puo_guardia(u) and not u.guardia: return {type = "guard", unit = u.id}
	return out


func _dove(b: BattagliaEstrazione, u: UnitaEstrazione, nemici: Array[Unit]) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for f in nemici: out.append(f.cell)
	if not out.is_empty(): return out
	if avido and b.round_number < 40:   # poi basta: si va via
		for c in b.casse:
			if b.casse[c] and c != b.storia.cella and b.perche_no(u, c) == "": for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]: if b.board.is_walkable(c + d) and not b.board.has_wall(c, c + d) and (porte or not _chiusa(b, c + d)): out.append(c + d)
		if not out.is_empty(): return out
	if not b.chiave: for d in Board.DIRS: if b.board.is_walkable(b.storia.cella + d): out.append(b.storia.cella + d)
	if b.chiave: for e in Estrazione.USCITE: for c in e.celle: if not b._is_occupied(c): out.append(c)
	return out


## Dietro una porta ancora chiusa?
func _chiusa(b: BattagliaEstrazione, c: Vector2i) -> bool: return not Cpu.distances(b.board, [Vector2i(2, 6)] as Array[Vector2i]).has(c)
