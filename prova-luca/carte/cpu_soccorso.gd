class_name CpuSoccorso
## Come il computer usa il Medico tattico (BattagliaSoccorso). Prudente (Luca): col nemico in vista non si inginocchia mai, e se spunta mentre cura si rialza.

const SERVE := 2               # vita che manca, sommata, a chi gli sta attaccato: per meno non apre il kit
const CORRE_FERITI := 2        # quanto deve mancare a un compagno perche lui gli vada vicino


static func suo(b: Battle, team: int) -> UnitaCarte:
	for u in b.living(team): if Soccorso.suo(u): return u as UnitaCarte
	return null


static func _manca(b: BattagliaSoccorso, u: UnitaCarte) -> int:
	var n := 0
	for x: UnitaCarte in b.da_curare(u): n += x.max_hp - x.hp
	return n


## Prima di tutto il resto: spunta qualcuno, o ha finito, e si rialza.
static func si_rialza(battle: Battle, team: int) -> Dictionary:
	var b := battle as BattagliaSoccorso; var u := suo(b, team) if b != null else null
	if u == null or not b.puo_rialzarsi(u): return {}
	return {type = "rialza", unit = u.id} if not b.visible_enemies(team).is_empty() or _manca(b, u) < 1 else {}


## Per ultimo, quando gli altri hanno gia fatto la loro mossa: chi gli e vicino adesso lo sara anche al prossimo turno.
static func si_inginocchia(battle: Battle, team: int) -> Dictionary:
	var b := battle as BattagliaSoccorso; var u := suo(b, team) if b != null else null
	if u == null or not b.puo_soccorrere(u) or not b.visible_enemies(team).is_empty() or u.sangue > 0 or b._tav().fuoco.has(u.cell): return {}
	if _manca(b, u) >= SERVE: return {type = "inginocchia", unit = u.id}
	if u.ap < 2: return {}
	# nessuno accanto: con due azioni va da chi sta peggio
	var vie := b.vie_calme(u); var meglio := u.cell; var quanto := CORRE_FERITI - 1
	for c: Vector2i in vie:
		if c == u.cell or b._tav().fuoco.has(c): continue
		var n := 0
		for x: UnitaCarte in b.nel_punto(u, c): n += x.max_hp - x.hp
		if n > quanto: quanto = n; meglio = c
	return {} if meglio == u.cell else {type = "move", unit = u.id, to = meglio}
