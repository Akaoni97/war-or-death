class_name CpuCarte
extends Cpu
## La CPU attuale che, quando conviene, gioca una carta. Guarda solo le carte dei suoi e non sa chi ha il giubbotto.

## Passi, al massimo, per andare a prendere una cassa contesa: di piu e si fa sparare per una carta. Nelle mappe a piani la strada porta anche in alto, e allora ne vale la pena.
const LONTANO_CASSA := 5
const LONTANO_PIANI := 10

func choose(battle: Battle) -> Dictionary:
	if not battle.is_over and battle.current_team == team:
		var b := battle as BattagliaCarte
		for idea: Callable in _idee():
			var a: Dictionary = idea.call(b)
			if not a.is_empty(): return a
	return super(battle)


## In ordine: la prima che dice qualcosa vince.
func _idee() -> Array: return [_medico, _carta, _casse]


func _medico(b: BattagliaCarte) -> Dictionary:
	for u: UnitaCarte in b.living(team):
		if u.role != Unit.Role.MEDIC or u.ap < 1: continue
		for x in b.rianimabili(u): return {type = "revive", unit = u.id, target = x.id}
		if u.ap >= 2:
			var vie := b.vie_calme(u)
			for x in b.a_terra(team):
				if not b._is_occupied(x.cell): for c: Vector2i in vie: if c != u.cell and b._accanto(c, x.cell): return {type = "move", unit = u.id, to = c}
		for x: UnitaCarte in b.curabili(u): if x.max_hp - x.hp >= Carte.DARDO_VITA + 1: return {type = "dart", unit = u.id, target = x.id}
	return {}


## Cerca se e gia accanto; ci va solo se non vede nemici e ci arriva con un'azione.
func _casse(b: BattagliaCarte) -> Dictionary:
	var calmo := b.visible_enemies(team).is_empty(); var p := CpuPunti.idea(self, b, calmo)
	if not p.is_empty(): return p
	for u: UnitaCarte in b.living(team):
		if u.ap < 1 or not (calmo or u.has_shot) or (u.mano.size() >= Carte.MANO_MASSIMA and not CpuMunizioni.serve(b, u)): continue
		for c in b.casse_vicine(u): return {type = "search", unit = u.id, to = c}
		if not calmo or u.ap < 2: continue
		var vie := b.vie_calme(u)
		for c in b.casse: if not b.vuote_note[team].has(c) and not b.living(team).any(func(x: Unit) -> bool: return x.cell == c): for v: Vector2i in vie: if v != u.cell and b._accanto(v, c): return {type = "move", unit = u.id, to = v}
	if not calmo: return {}
	var m := CpuMunizioni.cerca(self, b); return m if not m.is_empty() else _rifornimento(b)


## Il piu vicino va a prendere il rifornimento (o la cassa contesa, nel DeathMatch), se non e troppo lontano.
func _rifornimento(b: BattagliaCarte) -> Dictionary:
	var chi: UnitaCarte = null; var passi := {}; var lontano := LONTANO_CASSA if b.board.quote.is_empty() else LONTANO_PIANI
	for c: Vector2i in b.contese():
		if b.vuote_note[team].has(c): continue
		var meta: Array[Vector2i] = [c]; var p := Cpu.distances(b.board, meta)
		for u: UnitaCarte in b.living(team): if not u is UnitaCane and (u.mano.size() < Carte.MANO_MASSIMA or CpuMunizioni.serve(b, u)) and p.get(u.cell, 99) <= lontano and (chi == null or p[u.cell] < passi[chi.cell]): chi = u; passi = p
	if chi == null or chi.ap < 1: return {}
	var dove := chi.cell
	for v: Vector2i in b.vie_calme(chi): if passi.get(v, 99) < passi[dove]: dove = v
	return {type = "move", unit = chi.id, to = dove} if dove != chi.cell else {}


## Il giubbotto avversario e segreto anche per il computer.
func _tiro(b: Battle, u: Unit, f: Unit) -> Dictionary: return (b as BattagliaCarte).tiro_noto(u, f)


func _shot(danno: int, f: Unit, mira := Battle.HIT_CHANCE) -> float:
	var x := f as UnitaCarte
	return mini(mira, 100) / 100.0 * (danno + (3.0 if danno >= x.hp + x.scudo else 0.0)) + (x.max_hp - x.hp) * 0.15


func _carta(b: BattagliaCarte) -> Dictionary:
	var nemici := b.visible_enemies(team)
	for u: UnitaCarte in b.living(team):
		for pos in u.mano.size():
			var id: int = u.mano[pos]
			var ok := b.bersagli(u, id)
			if ok.is_empty(): continue
			var tiri := nemici.map(func(f: Unit) -> Dictionary: return _tiro(b, u, f)).filter(func(p: Dictionary) -> bool: return not p.is_empty())
			var minacciato := nemici.any(func(f: Unit) -> bool: return b.board.has_line_of_sight(u.cell, f.cell))
			var dove := Vector2i(-1, -1)
			match id:
				Carte.Id.PERFORANTE: if u.ap >= 2 and not tiri.is_empty() and tiri.all(func(p: Dictionary) -> bool: return p.damage < u.imbracciata().danno): dove = u.cell
				Carte.Id.SCATTO: if nemici.is_empty() and u.ap >= 2: dove = u.cell
				Carte.Id.PIASTRA, Carte.Id.GIUBBOTTO: if minacciato and u.has_shot: dove = u.cell
				Carte.Id.KIT: for x: UnitaCarte in b.living(team): if x.cell in ok and x.max_hp - x.hp >= Carte.KIT_VITA: dove = x.cell
				Carte.Id.FUMOGENO: if minacciato and u.has_shot and u.hp <= 2: dove = u.cell
				Carte.Id.DRONE: if nemici.is_empty() and not _last_seen.is_empty(): dove = _last_seen.values()[0]
				Carte.Id.GRANATA:
					var migliore := 0
					for c in ok:
						var zona := b.area_granata(c); var punti := CpuFisica.spinta(b, team, c, Carte.GRANATA_DANNO)
						for f: UnitaCarte in nemici: if f.cell in zona: punti += 5 if f.hp + f.scudo <= Carte.GRANATA_DANNO else 2
						for x in b.living(team): if x.cell in zona: punti -= 4
						if punti > maxi(migliore, 2): migliore = punti; dove = c
			if id == Carte.Id.MIRA or id >= Carte.Id.MIRA_FINE: dove = Potenziamenti.dove(b as BattagliaPotenziata, u, id, tiri, nemici)
			if dove in ok: return {type = "card", unit = u.id, card = pos, to = dove}
	return {}
