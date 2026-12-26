class_name CpuMunizioni
## Come il computer usa i colpi contati (BattagliaMunizioni). Spara di pistola quando fa quasi lo stesso, e i colpi del fucile li tiene per quando servono. A secco va a cercarne.
## Non bara: le casse gia vuote le sa solo se le ha viste.

const RISPARMIO := 0.25        # quanto puo valere meno il tiro di pistola, e lo fa lo stesso
const MEGLIO := 0.1            # sotto a questa differenza non cambia: niente avanti e indietro
const LONTANO := 10            # passi, al massimo, per andare a prenderne
const POCHI := 1               # da qui in giu li cerca


static func idea(cpu: CpuTattica, b: BattagliaMunizioni) -> Dictionary:
	for u: UnitaCarte in b.living(cpu.team):
		if u.ap < 1 or u.has_shot: continue   # a colpo sparato non serve piu
		var v := b.prendibili(u)
		if v.is_empty(): continue
		var prima := [u.armamento, u.altra, u.in_pugno]; var meglio := _vale(cpu, b, u) + MEGLIO; var quale := ""
		for q in v:
			BattagliaMunizioni.impugna(u, q); var k := _vale(cpu, b, u); u.armamento = prima[0]; u.altra = prima[1]; u.in_pugno = prima[2]
			if k > meglio: meglio = k; quale = q
		if quale != "": return {type = "scambia", unit = u.id, quale = quale}
	return {}


static func _vale(cpu: CpuTattica, b: BattagliaMunizioni, u: UnitaCarte) -> float:
	var tiro := CpuArmi.tiro(cpu, b, u); return tiro + (RISPARMIO if u.in_pugno else 0.0) if tiro > 0.0 else (0.0 if u.in_pugno else CpuArmi.di_suo(u))   # senza nemici in vista, fucile in mano


static func serve(b: BattagliaCarte, u: UnitaCarte) -> bool: return b is BattagliaMunizioni and u.caricatore <= POCHI and (b as BattagliaMunizioni).ha_posto(u)


## Chi e rimasto a secco va alla cassa piu vicina che non sa vuota.
static func cerca(cpu: Cpu, battle: BattagliaCarte) -> Dictionary:
	var b := battle as BattagliaMunizioni
	if b == null: return {}
	for u: UnitaCarte in b.living(cpu.team):
		if u.ap < 1 or u.caricatore > 0 or not b.ha_posto(u): continue
		var mete: Array[Vector2i] = []
		for c in b.casse: if not b.vuote_note[cpu.team].has(c): mete.append(c)
		if mete.is_empty(): return {}
		var passi := Cpu.distances(b.board, mete); var dove := u.cell
		if passi.get(u.cell, 99) > LONTANO: continue
		for v: Vector2i in b.reachable(u): if passi.get(v, 99) < passi[dove]: dove = v
		if dove != u.cell: return {type = "move", unit = u.id, to = dove}
	return {}
