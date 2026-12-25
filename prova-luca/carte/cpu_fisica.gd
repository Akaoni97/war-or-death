class_name CpuFisica
## Come il computer mette in conto onda d'urto e crolli quando sceglie dove far saltare qualcosa. Usa solo chi la sua squadra vede.


## Quanto vale in piu, o in meno, uno scoppio in `centro` per chi viene spinto. Si somma ai punti di CpuTattica._punti.
static func spinta(b: Battle, team: int, centro: Vector2i, danno: int) -> int:
	var f := b as BattagliaFisica
	if f == null: return 0
	var chi := f.posizioni(team); var p := 0
	var zona := f.area_granata(centro)
	for c in zona:
		if not chi.has(c): continue
		var x := f.units[chi[c]] as UnitaCarte; var resta := x.hp + x.scudo - danno; var e := Urto.esito(f.board, centro, c, chi)
		if resta <= 0 or e.is_empty(): continue
		var male: int = e.danno
		if e.esito in ["libero", "cade"] and (f.board as TavolaCarte).fuoco.has(e.to) and f._vede(team, e.to): male += Carte.MOLOTOV_DANNO
		p += _vale(male, resta, x.team == team)
		if e.esito == "soldato": var y := f.units[e.contro] as UnitaCarte; p += _vale(e.danno, y.hp + y.scudo, y.team == team)
	for o in _alti(f.board, zona): p += schiaccia(f, team, o, centro, danno, zona, chi)
	for c: Vector2i in f.prevista(zona).scossa:
		if chi.has(c): var x := f.units[chi[c]] as UnitaCarte; var vita := x.hp + x.scudo - (danno if c in zona else 0); if vita > 0: p += _vale(Corrente.DANNO, vita, x.team == team)
	return p


## Le cose alte che toccano quelle caselle. Le corsie comprese.
static func _alti(b: Board, zona: Array[Vector2i]) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for c in zona:
		if b.rompibili.has(c) and Crolli.alto(b.rompibili[c]) and b.rompibili[c] not in out: out.append(b.rompibili[c])
		if not b.corsie.is_empty(): for d in Board.DIRS: var o := b.corsia(c, c + d); if not o.is_empty() and Crolli.alto(o) and o not in out: out.append(o)
	return out


## Quanto vale farla cadere, domino compreso. gia: il danno che chi sta in `zona` ha appena preso.
static func schiaccia(f: BattagliaFisica, team: int, o: Dictionary, da: Vector2i, gia := 0, zona: Array[Vector2i] = [], chi := f.posizioni(team)) -> int:
	var p := 0
	for c in Crolli.catena(f.board, o, da):
		for q: Vector2i in c.celle:
			if not chi.has(q): continue
			var x := f.units[chi[q]] as UnitaCarte; var vita := x.hp + x.scudo - (gia if q in zona else 0)
			if vita > 0: p += _vale(Crolli.DANNO, vita, x.team == team)
	return p


## Un tiro che butta giu un riparo alto addosso ai nemici: il crollo c'e anche se il colpo sbaglia.
static func fai_cadere(b: Battle, team: int, tiro: Callable) -> Dictionary:
	var f := b as BattagliaFisica; var a := {}; var meglio := 1
	if f == null: return a
	for x in f.visible_enemies(team):
		for u in f.living(team):
			for o in f.board.ripari(x.cell, u.cell):
				if o.colpi < Carte.RIPARO_REGGE - 1 or not Crolli.alto(o) or tiro.call(b, u, x).is_empty(): continue
				var p := schiaccia(f, team, o, u.cell)
				if p > meglio: meglio = p; a = {type = "shoot", unit = u.id, target = x.id}
	return a


## Sta per cadergli addosso, se un nemico che vede spara ancora un colpo?
static func in_bilico(b: Battle, c: Vector2i, nemici: Array[Unit]) -> bool:
	var f := b as BattagliaFisica
	if f == null or nemici.is_empty(): return false
	for d in Board.DIRS:
		var o: Dictionary = f.board.rompibili.get(c + d, f.board.corsia(c, c + d))
		if not o.is_empty() and o.colpi >= Carte.RIPARO_REGGE - 1 and Crolli.alto(o) and nemici.any(func(n: Unit) -> bool: return c in Crolli.caduta(f.board, o, n.cell).get("celle", [])): return true
	return false


## Fermarsi li costa qualcosa: accanto a quello che brucia, o sulla benzina con un nemico in vista.
static func scomodo(b: Battle, c: Vector2i, nemici: Array[Unit]) -> float:
	var f := b as BattagliaFisica
	if f == null: return 0.0
	return (1.5 if not f.incendi.is_empty() and f.scotta(c) else 0.0) + (1.5 if not nemici.is_empty() and not f.bucati.is_empty() and f.scia_di(c) != BattagliaTattica.NESSUNA else 0.0)


## Accende una scia con sopra un nemico, o vicina al suo barile. Se c'e un compagno che puo accenderla, prima la fa colare.
## punti: CpuTattica._punti. ha_tiro: CpuTattica._ha_tiro.
static func benzina(b: BattagliaTattica, team: int, punti: Callable, ha_tiro: Callable) -> Dictionary:
	var f := b as BattagliaFisica
	if f == null: return {}
	for u: UnitaCarte in f.living(team):
		if u.has_shot or u.ap < 1: continue
		for k in f.bucati:
			if f.bucati[k].is_empty() or _incendia(f, k, f.bucati[k], punti) < (4 if ha_tiro.call(b, u) else 2): continue
			for c: Vector2i in f.bucati[k]: if not f.tiro_scia(u, c).is_empty(): return {type = "barrel", unit = u.id, to = c, come = "scia"}
		for k in f.board.barili:
			var celle := f.bucabile(u, k)
			if celle.is_empty(): continue
			var v := _incendia(f, k, celle, punti)
			if v < 6 or v <= 2 * punti.call(b, f.area_granata(k), Carte.BARILE_DANNO, k): continue   # due colpi da segnare invece di uno
			if f.living(team).any(func(x: UnitaCarte) -> bool: return x != u and x.ap > 0 and not x.has_shot and celle.any(func(c: Vector2i) -> bool: return c != x.cell and f._a_tiro(x, c))): return {type = "barrel", unit = u.id, to = k, come = "buca"}
	return {}


static func _incendia(f: BattagliaFisica, k: Vector2i, celle: Array, punti: Callable) -> int:
	var scia: Array[Vector2i] = []; scia.assign(celle); return punti.call(f, scia, Carte.MOLOTOV_DANNO) + (punti.call(f, f.area_granata(k), Carte.BARILE_DANNO, k) if f.board.barili.has(k) else 0)


static func _vale(danno: int, vita: int, amico: bool) -> int:
	if danno <= 0: return 0
	if amico: return -4 if danno >= vita else -2 * danno
	return 3 if danno >= vita else danno
