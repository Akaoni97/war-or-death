class_name CpuCarte
extends Cpu
## BOZZA. La CPU attuale che, quando conviene, gioca una carta. Guarda solo la propria mano.

func choose(battle: Battle) -> Dictionary:
	if not battle.is_over and battle.current_team == team:
		var c := _carta(battle as BattagliaCarte)
		if not c.is_empty(): return c
	return super(battle)


func _shot(danno: int, f: Unit) -> float:
	var x := f as UnitaCarte
	return Battle.HIT_CHANCE / 100.0 * (danno + (3.0 if danno >= x.hp + x.scudo else 0.0)) + (x.max_hp - x.hp) * 0.15


func _carta(b: BattagliaCarte) -> Dictionary:
	var nemici := b.visible_enemies(team)
	for pos in b.mani[team].size():
		var id: int = b.mani[team][pos]
		for u: UnitaCarte in b.living(team):
			var ok := b.bersagli(u, id)
			if ok.is_empty(): continue
			var tiri := nemici.map(func(f: Unit) -> Dictionary: return b.preview_shot(u, f)).filter(func(p: Dictionary) -> bool: return not p.is_empty())
			var minacciato := nemici.any(func(f: Unit) -> bool: return b.board.has_line_of_sight(u.cell, f.cell))
			var dove := Vector2i(-1, -1)
			match id:
				Carte.Id.MIRA: if u.ap >= 2 and not tiri.is_empty(): dove = u.cell
				Carte.Id.PERFORANTE: if u.ap >= 2 and not tiri.is_empty() and tiri.all(func(p: Dictionary) -> bool: return p.damage == 1): dove = u.cell
				Carte.Id.SCATTO: if nemici.is_empty() and u.ap >= 2: dove = u.cell
				Carte.Id.PIASTRA, Carte.Id.GIUBBOTTO: if minacciato and u.has_shot: dove = u.cell
				Carte.Id.KIT: for x: UnitaCarte in b.living(team): if x.cell in ok and x.max_hp - x.hp >= Carte.KIT_VITA: dove = x.cell
				Carte.Id.FUMOGENO: if minacciato and u.has_shot and u.hp <= 2: dove = u.cell
				Carte.Id.DRONE: if nemici.is_empty() and not _last_seen.is_empty(): dove = _last_seen.values()[0]
				Carte.Id.GRANATA:
					var migliore := 0
					for c in ok:
						var zona := b.area_granata(c); var punti := 0
						for f: UnitaCarte in nemici: if f.cell in zona: punti += 5 if f.hp + f.scudo <= Carte.GRANATA_DANNO else 2
						for x in b.living(team): if x.cell in zona: punti -= 4
						if punti > maxi(migliore, 2): migliore = punti; dove = c
			if dove in ok: return {type = "card", unit = u.id, card = pos, to = dove}
	return {}
