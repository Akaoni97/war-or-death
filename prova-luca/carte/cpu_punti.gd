class_name CpuPunti
## Come il computer usa i punti strategici (BattagliaPunti). Chi e ferito va a curarsi alla cassetta o all'infermeria piu vicina; il resto delle casse lo prende come sempre (CpuCarte).
## Non bara: ai nascondigli non ci va apposta, li fruga solo se ci si trova accanto. Chi li ha gia svuotati lo sa solo se l'ha visto.

const LONTANO := 10            # passi, al massimo, per andare a curarsi
const FERITO := 2              # vita persa da cui ne vale la pena


static func idea(cpu: Cpu, battle: BattagliaCarte, calmo: bool) -> Dictionary:
	var b := battle as BattagliaPunti
	if b == null or b.punti.is_empty(): return {}
	for u: UnitaCarte in b.living(cpu.team):
		if u.ap < 1 or not (calmo or u.has_shot): continue
		for c in b.casse_vicine(u): if b.sparsi.has(c) or b.genere(c) == Punti.ARMERIA: return {type = "search", unit = u.id, to = c}
	if not calmo: return {}
	for u: UnitaCarte in b.living(cpu.team):
		if u.ap < 1 or u is UnitaCane or (u.max_hp - u.hp < FERITO and u.sangue < 1) or u.mano.has(Carte.Id.KIT): continue
		var mete: Array[Vector2i] = []
		for c in b.sparsi: if b.sparsi[c] == Punti.BENDE and not b.vuote_note[cpu.team].has(c): mete.append(c)
		if u.mano.size() < Carte.MANO_MASSIMA: for c in b.casse: if b.genere(c) == Punti.INFERMERIA and not b.vuote_note[cpu.team].has(c): mete.append(c)
		if mete.is_empty(): continue
		var passi := Cpu.distances(b.board, mete); var dove := u.cell
		if passi.get(u.cell, 99) > LONTANO: continue
		for v: Vector2i in b.reachable(u): if passi.get(v, 99) < passi[dove]: dove = v
		if dove != u.cell: return {type = "move", unit = u.id, to = dove}
	return {}
