class_name BotBanca
extends BotEstrazione
## Non e una prova: e chi gioca le partite di prova dei colpi del Bottino al posto della persona. Combinazione, caveau, sacchi, uscita piu vicina.
## "uno": al primo sacco se ne vanno tutti. "tutti": uno a testa e via. "breccia": niente combinazione, dal retro. "cassa": solo il sacco che sta fuori dalla porta chiusa (Negozietto), e via.

var modo := "tutti"


func _init(come := "tutti") -> void: super(false, true); modo = come


func _pensa(b: BattagliaEstrazione, u: UnitaEstrazione) -> Dictionary:
	var k := b as BattagliaBanca
	if k.puo_estrarre(u) and (u.sacco or modo in ["uno", "cassa"] or k.sacchi_dentro() == 0): return {type = "estrai", unit = u.id}
	if b.visible_enemies(0).is_empty():
		for c in k.sfondabili(u): if k.e_caveau(u.cell, c) or (modo == "breccia" and k.e_breccia(u.cell, c)): return {type = "force", unit = u.id, to = c}
	return super(b, u)


func _davanti() -> Array[Vector2i]: var out: Array[Vector2i] = []; out.assign(Rapine.qui.CAVEAU.map(func(x: Array) -> Vector2i: return x[0])); return out
func _dove(b: BattagliaEstrazione, u: UnitaEstrazione, nemici: Array[Unit]) -> Array[Vector2i]:
	var k := b as BattagliaBanca; var out: Array[Vector2i] = []
	for f in nemici: out.append(f.cell)
	if not out.is_empty() and not u.sacco: return out
	out.clear()
	for c in k.a_terra_sacchi: if not u.sacco and not b._is_occupied(c): out.append(c)
	if not out.is_empty(): return out
	if u.sacco or (k.sirena and (modo in ["uno", "cassa"] or k.sacchi_dentro() == 0)):
		for e in Estrazione.USCITE: for c in e.celle: if not b._is_occupied(c): out.append(c)
		return out
	if modo != "cassa" and k.caveau_chiuso() and k.breccia_chiusa():
		if modo == "breccia": return [Rapine.qui.BRECCIA[0][0]] as Array[Vector2i]
		if k.chiave: return _davanti()
		for d in Board.DIRS: if b.board.is_walkable(b.storia.cella + d) and not b.board.has_wall(b.storia.cella, b.storia.cella + d): out.append(b.storia.cella + d)
		return out
	for c in b.casse: if b.casse[c] and b.genere_di(c) == Estrazione.Genere.SACCO and (modo != "cassa" or not (Rapine.qui.DENTRO as Rect2i).has_point(c)): for d in Board.DIRS: if b.board.is_walkable(c + d) and not b.board.has_wall(c, c + d) and not b._is_occupied(c + d): out.append(c + d)
	return out
