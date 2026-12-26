class_name CpuPorte
extends CpuTattica
## La CPU con le porte: accostate contano come passi in piu, non come muri. Le apre quando la strada passa di li e il giro attorno e piu lungo.


func _passi(battle: Battle, goals: Array[Vector2i]) -> Dictionary:
	var out := super(battle, goals); var t := battle.board as TavolaCarte
	if t.porte.is_empty(): return out
	var senza := _spalancate(t, goals)
	for c: Vector2i in senza: out[c] = mini(out.get(c, LONTANO), senza[c] + Porte.PESO[Porte.Stato.ACCOSTATA])
	return out


static func _spalancate(t: TavolaCarte, goals: Array[Vector2i]) -> Dictionary:
	var aperta := Board.new(t.size); aperta._crates = t._crates; aperta._walls = t._walls.duplicate()
	for k in t.porte: if Porte.chiusa(t.porte[k].stato): aperta._walls.erase(k)
	return Cpu.distances(aperta, goals)


func _prima_di_finire(b: BattagliaTattica) -> Dictionary:
	var a := _maniglia(b as BattagliaPorte)
	return super(b) if a.is_empty() else a


## Chi ha un nemico a tiro non si mette a girare maniglie.
func _maniglia(b: BattagliaPorte) -> Dictionary:
	if b == null or b._tav().porte.is_empty(): return {}
	var mete: Array[Vector2i] = []; mete.assign(b.visible_enemies(team).map(func(f: Unit) -> Vector2i: return f.cell) + _last_seen.values())
	if mete.is_empty(): mete.append(patrol[_leg])
	var con := {}; var senza := {}
	for u: UnitaCarte in b.living(team):
		var li := b.apribili(u)
		if li.is_empty() or _ha_tiro(b, u): continue
		if senza.is_empty(): con = Cpu.distances(b.board, mete); senza = _spalancate(b._tav(), mete)
		for c in li: if senza.get(c, LONTANO) + 1 + Porte.PESO[b._tav().porta_chiusa(u.cell, c).stato] <= con.get(u.cell, LONTANO): return Porte.mossa(u, c)
	return {}
