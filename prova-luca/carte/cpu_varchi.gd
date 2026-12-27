class_name CpuVarchi
## Come il computer usa la C4 e l'ascia (BattagliaVarchi). Idee in piu per CpuTelecamera: sa solo quello che sa la sua squadra.

const GUADAGNO := 7            # passi risparmiati perche valga la pena aprire un muro
const LONTANO := 99
const DIETRO := 50             # il muro dietro cui sa che c'e un nemico: prima di tutti gli altri
const TIRO := 9                # un varco da cui poi si puo sparare a un nemico che adesso e coperto


static func idea(cpu: CpuTattica, battle: BattagliaTattica) -> Dictionary:
	var b := battle as BattagliaVarchi
	if b == null: return {}
	for f: Callable in [_toglie, _salta, _si_sposta, _mette, _ci_va, _spacca]:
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
			if visto or not cpu._ha_tiro(b, u) and _vale(cpu, b, _strada(cpu, b), u, mie[i].a, mie[i].b) >= GUADAGNO: return {type = "salta", unit = u.id, quale = i}
	return {}


## Chi sta attaccato a una carica dei suoi si leva di mezzo.
static func _si_sposta(cpu: CpuTattica, b: BattagliaVarchi) -> Dictionary:
	for x in b.c4_poste:
		if x.squadra != cpu.team or not b.get_unit(x.di).is_alive(): continue
		for u: UnitaCarte in b.presi_da(x):
			if u.team != cpu.team or u.ap < 1 or cpu._ha_tiro(b, u): continue
			var dove := u.cell; var meno := LONTANO
			for c: Vector2i in b.vie_calme(u):
				if c == x.a or c == x.b or cpu._fuoco(b, c): continue
				var d := absi(c.x - x.a.x) + absi(c.y - x.a.y); if d < meno: meno = d; dove = c
			if dove != u.cell: return {type = "move", unit = u.id, to = dove}
	return {}


## Attaccata al muro che accorcia di piu, o a quello dietro cui si ricorda un nemico.
static func _mette(cpu: CpuTattica, b: BattagliaVarchi) -> Dictionary:
	for u: UnitaCarte in b.living(cpu.team):
		if not b.mie_cariche(u).is_empty() or cpu._ha_tiro(b, u): continue
		var dove := b.minabili(u)
		if dove.is_empty(): continue
		var con := _strada(cpu, b); var meglio := GUADAGNO - 1; var a := {}
		for c in dove:
			var g := _vale(cpu, b, con, u, u.cell, c)
			if g > meglio: meglio = g; a = {type = "c4", unit = u.id, to = c}
		if not a.is_empty(): return a
	return {}


## Il Guastatore si cerca il muro: fra le caselle a cui arriva con una mossa, quella da cui un varco fa risparmiare di piu.
static func _ci_va(cpu: CpuTattica, b: BattagliaVarchi) -> Dictionary:
	for u: UnitaCarte in b.living(cpu.team):
		if b.cariche_di(u) < 1 or u.ap < 1 or not b.mie_cariche(u).is_empty() or cpu._ha_tiro(b, u): continue
		var con := _strada(cpu, b); var qui: Array[Vector2i] = [u.cell]; var passi := Cpu.distances(b.board, qui); var meglio := GUADAGNO - 1; var dove := u.cell
		for q: Vector2i in b.vie_calme(u):
			if cpu._fuoco(b, q): continue
			for d in Board.DIRS:
				if not Cariche.sfondabile(b._tav(), q, q + d): continue
				var g := maxi(con.get(u.cell, 0) - passi.get(q, LONTANO) - con.get(q + d, LONTANO) - 1, _nemico(cpu, b, u, q, q + d) - passi.get(q, 0))
				if g > meglio: meglio = g; dove = q
		if dove != u.cell: return {type = "move", unit = u.id, to = dove}
	return {}


## Con l'ascia in mano e un mobile di legno sulla strada.
static func _spacca(cpu: CpuTattica, b: BattagliaVarchi) -> Dictionary:
	for u: UnitaCarte in b.living(cpu.team):
		if b.spaccabili(u).is_empty() or cpu._ha_tiro(b, u): continue
		for c in b.spaccabili(u):
			var con := _strada(cpu, b); var meno := LONTANO
			for d in Board.DIRS: if not b.board.has_wall(c, c + d): meno = mini(meno, con.get(c + d, LONTANO))
			if con.get(u.cell, LONTANO) - meno - 2 >= GUADAGNO: return {type = "spacca", unit = u.id, to = c}
	return {}


## Quanto vale un varco fra `a` e `c`: un nemico attaccato di la, uno a cui poi si spara, o i passi risparmiati.
static func _vale(cpu: CpuTattica, b: BattagliaVarchi, con: Dictionary, u: UnitaCarte, a: Vector2i, c: Vector2i) -> int: return maxi(_nemico(cpu, b, u, a, c), _passi(con, a, c))


static func _nemico(cpu: CpuTattica, b: BattagliaVarchi, u: UnitaCarte, a: Vector2i, c: Vector2i) -> int:
	var dove := _dove(cpu, b)
	if c in dove: return DIETRO
	var t := b._tav(); var k := t._edge(a, c); var lungo: int = Armeria.arma(u.armamento, u.role).gittata; var chiusi := dove.filter(func(f: Vector2i) -> bool: return (f - a).length() <= lungo and not t.has_line_of_sight(a, f))
	if chiusi.is_empty(): return 0
	var muro: Variant = t._walls[k]; t._walls.erase(k); var si := chiusi.any(func(f: Vector2i) -> bool: return t.has_line_of_sight(a, f)); t._walls[k] = muro
	return TIRO if si else 0


## Le caselle dei nemici che la squadra vede o ricorda.
static func _dove(cpu: CpuTattica, b: BattagliaVarchi) -> Array[Vector2i]:
	var out: Array[Vector2i] = []; out.assign(b.visible_enemies(cpu.team).map(func(f: Unit) -> Vector2i: return f.cell) + cpu._last_seen.values()); return out


static func _passi(con: Dictionary, a: Vector2i, c: Vector2i) -> int: return absi(con[a] - con[c]) - 1 if con.has(a) and con.has(c) else 0


static func _strada(cpu: CpuTattica, b: BattagliaVarchi) -> Dictionary:
	var mete := _dove(cpu, b)
	if mete.is_empty(): mete.append(cpu.patrol[cpu._leg])
	return Cpu.distances(b.board, mete)
