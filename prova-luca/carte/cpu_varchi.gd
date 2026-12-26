class_name CpuVarchi
## Come il computer usa la C4 e l'ascia (BattagliaVarchi). Idee in piu per CpuTelecamera: sa solo quello che sa la sua squadra.

const GUADAGNO := 7            # passi risparmiati perche valga la pena aprire un muro
const LONTANO := 99


static func idea(cpu: CpuTattica, battle: BattagliaTattica) -> Dictionary:
	var b := battle as BattagliaVarchi
	if b == null: return {}
	for f: Callable in [_toglie, _salta, _si_sposta, _mette, _spacca]:
		var a: Dictionary = f.call(cpu, b)
		if not a.is_empty(): return a
	return {}


## Una carica nemica che vede e che puo toccare: la stacca, se non ha un tiro.
static func _toglie(cpu: CpuTattica, b: BattagliaVarchi) -> Dictionary:
	if b.c4_poste.is_empty(): return {}
	for u: UnitaCarte in b.living(cpu.team):
		if cpu._ha_tiro(b, u) and u.role != Unit.Role.ENGINEER: continue
		for c in b.disinnescabili(u): if not b.carica_da_togliere(u, c).is_empty(): return {type = "disarm", unit = u.id, to = c}
	return {}


## Mai con un compagno attaccato. Con un nemico in vista a ridosso, subito; se no quando la strada nuova serve ancora.
static func _salta(cpu: CpuTattica, b: BattagliaVarchi) -> Dictionary:
	for u: UnitaCarte in b.living(cpu.team):
		if not b.puo_far_saltare(u): continue
		var mie := b.mie_cariche(u)
		for i in mie.size():
			var presi := b.presi_da(mie[i])
			if presi.any(func(x: Unit) -> bool: return x.team == cpu.team): continue
			var visto := presi.any(func(x: Unit) -> bool: return x in b.visible_enemies(cpu.team))
			if visto or not cpu._ha_tiro(b, u) and _accorcia(cpu, b, mie[i].a, mie[i].b) >= GUADAGNO: return {type = "salta", unit = u.id, quale = i}
	return {}


## Chi sta attaccato a una carica dei suoi si leva di mezzo.
static func _si_sposta(cpu: CpuTattica, b: BattagliaVarchi) -> Dictionary:
	for x in b.c4_poste:
		if x.squadra != cpu.team or not b.get_unit(x.di).is_alive(): continue
		for u: UnitaCarte in b.presi_da(x):
			if u.team != cpu.team or u.ap < 1 or cpu._ha_tiro(b, u): continue
			var dove := u.cell; var meno := LONTANO
			for c: Vector2i in b.reachable(u):
				if c == x.a or c == x.b or cpu._fuoco(b, c): continue
				var d := absi(c.x - x.a.x) + absi(c.y - x.a.y); if d < meno: meno = d; dove = c
			if dove != u.cell: return {type = "move", unit = u.id, to = dove}
	return {}


static func _mette(cpu: CpuTattica, b: BattagliaVarchi) -> Dictionary:
	if not b.visible_enemies(cpu.team).is_empty(): return {}
	for u: UnitaCarte in b.living(cpu.team):
		if not b.mie_cariche(u).is_empty(): continue
		var dove := b.minabili(u); var meglio := GUADAGNO - 1; var a := {}
		for c in dove:
			var g := _accorcia(cpu, b, u.cell, c)
			if g > meglio: meglio = g; a = {type = "c4", unit = u.id, to = c}
		if not a.is_empty(): return a
	return {}


## Con l'ascia in mano e un mobile di legno sulla strada.
static func _spacca(cpu: CpuTattica, b: BattagliaVarchi) -> Dictionary:
	if not b.visible_enemies(cpu.team).is_empty(): return {}
	for u: UnitaCarte in b.living(cpu.team):
		for c in b.spaccabili(u):
			var con := _strada(cpu, b); var meno := LONTANO
			for d in Board.DIRS: if not b.board.has_wall(c, c + d): meno = mini(meno, con.get(c + d, LONTANO))
			if con.get(u.cell, LONTANO) - meno - 2 >= GUADAGNO: return {type = "spacca", unit = u.id, to = c}
	return {}


## Quanti passi si risparmiano verso il nemico passando dal muro fra `a` e `b`. Se di la c'e un mobile, che salta con lui, si conta da oltre.
static func _accorcia(cpu: CpuTattica, b: BattagliaVarchi, a: Vector2i, c: Vector2i) -> int:
	var con := _strada(cpu, b)
	return absi(con.get(a, LONTANO) - con.get(c, LONTANO)) - 1 if con.has(a) and con.has(c) else 0


static func _strada(cpu: CpuTattica, b: BattagliaVarchi) -> Dictionary:
	var mete: Array[Vector2i] = []; mete.assign(b.visible_enemies(cpu.team).map(func(f: Unit) -> Vector2i: return f.cell) + cpu._last_seen.values())
	if mete.is_empty(): mete.append(cpu.patrol[cpu._leg])
	return Cpu.distances(b.board, mete)
