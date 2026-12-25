class_name CpuOperatori
## Come il computer usa gli operatori nuovi. Un'idea sola in piu per CpuTelecamera: sa solo quello che sa la sua squadra.

const ENTRO := 12              # passi fino alla cassa speciale perche valga la strada


static func idea(cpu: CpuTattica, battle: BattagliaTattica) -> Dictionary:
	var b := battle as BattagliaOperatori
	if b == null: return {}
	for f: Callable in [_colpo, _lancia, _cane, _cassa]:
		var a: Dictionary = f.call(cpu, b)
		if not a.is_empty(): return a
	return {}


static func _colpo(cpu: CpuTattica, b: BattagliaOperatori) -> Dictionary:
	for u: UnitaCarte in b.living(cpu.team):
		var pos := u.mano.find(Carte.Id.COLPO)
		if pos >= 0 and not b.bersagli(u, Carte.Id.COLPO).is_empty(): return {type = "card", unit = u.id, card = pos, to = u.cell}
	return {}


## Vale la pena se ne prende due, o uno che finisce, o se tanto un tiro non ce l'ha.
static func _lancia(cpu: CpuTattica, b: BattagliaOperatori) -> Dictionary:
	var u := b.granatiere(cpu.team); var nemici := b.visible_enemies(cpu.team)
	if u == null or nemici.is_empty(): return {}
	var meglio := {}; var punti := 3 if cpu._ha_tiro(b, u) else 1; var visti := {}
	for f in nemici: for c in Carte.area(f.cell, 1, b.board): if not visti.has(c) and b.arriva(u, c): visti[c] = true
	for tipo in 3:
		if not b.puo_lanciare(u, tipo): continue
		for c: Vector2i in visti:
			var p := 0
			match tipo:
				Lanciagranate.Colpo.ESPLOSIVO: p = cpu._punti(b, b.area_granata(c), Carte.GRANATA_DANNO, c)
				Lanciagranate.Colpo.INCENDIARIO: p = cpu._punti(b, b.caselle_fuoco(c), Carte.MOLOTOV_DANNO)
				Lanciagranate.Colpo.STORDENTE:
					var zona := b.area_granata(c)
					for f: UnitaCarte in nemici: if f.cell in zona and not f.soppresso: p += 2
					for x in b.living(cpu.team): if x.cell in zona: p -= 3
			if p > punti: punti = p; meglio = {type = "lancia", unit = u.id, to = c, tipo = tipo}
	return meglio


## Appena incontra qualcuno, o con l'azione che avanza. Verso il nemico.
static func _cane(cpu: CpuTattica, b: BattagliaOperatori) -> Dictionary:
	var u := b.cinofilo(cpu.team)
	if u == null: return {}
	var posti := b.posti_cane(u)
	if posti.is_empty() or (u.ap > 1 and b.visible_enemies(cpu.team).is_empty()): return {}
	var dove := posti[0]
	for c in posti: if cpu._vicino(b, c) < cpu._vicino(b, dove): dove = c
	return {type = "cane", unit = u.id, to = dove}


static func _cassa(cpu: CpuTattica, b: BattagliaOperatori) -> Dictionary:
	if b.speciale == BattagliaTattica.NESSUNA or b.ricariche(cpu.team).is_empty(): return {}
	for u: UnitaCarte in b.living(cpu.team): if b.puo_ricaricare(u) and (u.has_shot or not cpu._ha_tiro(b, u)): return {type = "ricarica", unit = u.id, to = b.speciale}
	if not b.visible_enemies(cpu.team).is_empty(): return {}
	var meta: Array[Vector2i] = [b.speciale]; var passi := Cpu.distances(b.board, meta); var chi: UnitaCarte = null
	for u: UnitaCarte in b.living(cpu.team): if not u is UnitaCane and passi.get(u.cell, 99) <= ENTRO and (chi == null or passi[u.cell] < passi[chi.cell]): chi = u
	if chi == null or chi.ap < 1: return {}
	var dove := chi.cell
	for c: Vector2i in b.reachable(chi): if not cpu._fuoco(b, c) and passi.get(c, 99) < passi[dove]: dove = c
	return {type = "move", unit = chi.id, to = dove} if dove != chi.cell else {}
