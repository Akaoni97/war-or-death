class_name Passante
## Due regole dello sparo scelte da Luca (23/12/2026). I numeri sono tutti qui.
##
## COLPO PASSANTE: Assalto, Pesante e Cecchino, se centrano in pieno un nemico, feriscono anche quello
## attaccato dietro di lui. In pieno = ne copertura ne giubbotto. Chi spara, il primo e il secondo devono
## stare in fila, dritta o diagonale. Un muro in mezzo ferma il colpo. Non colpisce i compagni.
##
## ALLE SPALLE: chi spara a uno che non lo vede fa 1 danno in piu. Il giubbotto lo tiene comunque a 1.

const RUOLI: Array[Unit.Role] = [Unit.Role.ASSAULT, Unit.Role.HEAVY, Unit.Role.SNIPER]
const DANNO := 1               # a quello dietro. 0 = regola spenta
const ALLE_SPALLE := 1         # danno in piu se il bersaglio non ti vede. 0 = regola spenta


## La casella subito dietro il bersaglio, se i tre sono in fila. Altrimenti il bersaglio stesso.
static func dietro(da: Vector2i, bersaglio: Vector2i) -> Vector2i:
	var d := bersaglio - da
	return bersaglio + d.sign() if d.x == 0 or d.y == 0 or absi(d.x) == absi(d.y) else bersaglio


## Il nemico dietro che un colpo pieno prenderebbe, oppure null.
static func secondo(b: BattagliaCarte, u: Unit, t: Unit) -> UnitaCarte:
	if DANNO < 1 or u.role not in RUOLI: return null
	var c := dietro(u.cell, t.cell)
	if c == t.cell or absi(b.board.quota(c) - b.board.quota(t.cell)) > 1 or not b.board.has_line_of_sight(t.cell, c): return null
	for x: UnitaCarte in b.living(t.team): if x != t and x.cell == c: return x
	return null


static func alle_spalle(b: BattagliaCarte, u: Unit, t: Unit) -> int: return 0 if b.vede(t, u.cell) else ALLE_SPALLE
