class_name CpuArmi
## Come il computer usa la seconda arma (BattagliaArmi): prima di muoversi e di sparare prende in mano quella che adesso serve di piu. Un'idea sola in piu per CpuTattica: sa solo quello che sa la sua squadra.

const MEGLIO := 0.3            # quanto deve valere in piu perche cambi


static func idea(cpu: CpuTattica, battle: BattagliaTattica) -> Dictionary:
	var b := battle as BattagliaArmi
	if b == null: return {}
	if b is BattagliaMunizioni: return CpuMunizioni.idea(cpu, b)
	for u: UnitaCarte in b.living(cpu.team):
		if u.ap < 1 or u.has_shot or not b.puo_scambiare(u): continue   # a colpo sparato non serve piu
		var in_mano := u.armamento; var ora := vale(cpu, b, u); u.armamento = u.altra; var dopo := vale(cpu, b, u); u.armamento = in_mano
		if dopo > ora + MEGLIO: return {type = "scambia", unit = u.id}
	return {}


## Il tiro migliore da dove puo arrivare e sparare in questo turno. Se non ne ha nessuno, quanto e buona per andare incontro al nemico.
static func vale(cpu: CpuTattica, b: BattagliaArmi, u: UnitaCarte) -> float: var v := tiro(cpu, b, u); return v if v > 0.0 else di_suo(u)


static func tiro(cpu: CpuTattica, b: BattagliaArmi, u: UnitaCarte) -> float:
	var a := u.imbracciata(); var v := 0.0; var nemici := b.visible_enemies(cpu.team)
	if nemici.is_empty(): return v
	for c: Vector2i in [u.cell] + (b.reachable(u).keys() if u.ap > 1 else []):
		for f in nemici:
			if b.board.a_gittata(c, f.cell, u.gittata()) and b.board.has_line_of_sight(c, f.cell): v = maxf(v, cpu._shot(a.coperto if b.board.is_covered(f.cell, c) else a.danno, f, Tiro.percento(b.board, c, f.cell, a, a.gittata)))
	return v


static func di_suo(u: UnitaCarte) -> float: var a := u.imbracciata(); return 0.2 * (a.mira / 100.0 * a.danno + 0.4 * a.coperto + 0.12 * a.gittata + 0.4 * a.passo)
