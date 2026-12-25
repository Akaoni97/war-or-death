class_name CpuVetri
## Come il computer usa vetri, torretta e adrenalina (BattagliaVetri). Due idee in piu per CpuTattica: sa solo quello che sa la sua squadra.

const VALE_ROMPERE := 9        # passi risparmiati perche valga la pena spaccare un vetro: sono due azioni
const VALE_SALTARE := 5        # o scavalcarne uno gia rotto
const ATTESA := 8              # caselle dall'ultima traccia entro cui una torretta serve anche senza vedere nessuno


## Prima di combattere.
static func idea(cpu: CpuTattica, battle: BattagliaTattica) -> Dictionary:
	var b := battle as BattagliaVetri
	if b == null: return {}
	var nemici := b.visible_enemies(cpu.team)
	for u: UnitaCarte in b.living(cpu.team):
		var tira := cpu._ha_tiro(b, u)
		if not b.torrette.is_empty() and not tira:
			for c in b.disinnescabili(u): if b.torrette.has(c): return {type = "disarm", unit = u.id, to = c}
			for c in b.torrette: if not b.tiro_torretta(u, c).is_empty(): return {type = "turret_shot", unit = u.id, to = c}
		if u.ap < 1 or nemici.is_empty(): continue
		var pos := u.mano.find(Carte.Id.ADRENALINA)   # con l'ultima azione, quando c'e da combattere
		if pos >= 0 and u.ap == 1 and (tira or u.has_shot) and not b.bersagli(u, Carte.Id.ADRENALINA).is_empty(): return {type = "card", unit = u.id, card = pos, to = u.cell}
		pos = u.mano.find(Carte.Id.TORRETTA)
		if pos < 0 or (tira and u.ap < 2): continue
		var dove := BattagliaTattica.NESSUNA; var quanti := 0
		for c in b.bersagli(u, Carte.Id.TORRETTA):
			var n := nemici.filter(func(f: Unit) -> bool: return (f.cell - c).length_squared() <= Carte.TORRETTA_GITTATA ** 2 and b.board.has_line_of_sight(c, f.cell)).size()
			if n > quanti: quanti = n; dove = c
		if quanti > 0: return {type = "card", unit = u.id, card = pos, to = dove}
	return {}


## Con l'azione che avanza: la torretta verso l'ultima traccia, o la strada piu corta passando da una finestra.
static func prima_di_finire(cpu: CpuTattica, battle: BattagliaTattica) -> Dictionary:
	var b := battle as BattagliaVetri
	if b == null: return {}
	var passi := {}
	for u: UnitaCarte in b.living(cpu.team):
		if u.ap < 1: continue
		var pos := u.mano.find(Carte.Id.TORRETTA); var qui := cpu._vicino(b, u.cell)
		if pos >= 0 and qui <= ATTESA: for c in b.bersagli(u, Carte.Id.TORRETTA): if cpu._vicino(b, c) < qui: return {type = "card", unit = u.id, card = pos, to = c}
		var f := b.finestre_vicine(u)
		if f.is_empty(): continue
		if passi.is_empty():
			var mete: Array[Vector2i] = []; mete.assign(b.visible_enemies(cpu.team).map(func(x: Unit) -> Vector2i: return x.cell) + cpu._last_seen.values())
			if mete.is_empty(): mete.append(cpu.patrol[cpu._leg])
			passi = cpu._passi(b, mete)
		for c in f:
			var meno: int = passi.get(u.cell, CpuTattica.LONTANO) - passi.get(c, CpuTattica.LONTANO)
			if meno < (VALE_SALTARE if Finestre.aperta(f[c]) else VALE_ROMPERE): continue
			if not Finestre.aperta(f[c]): return {type = "smash", unit = u.id, to = c}
			if f[c] == Finestre.Stato.SCHEGGE and (u.ap > 1 or u.hp <= Carte.SANGUE_TURNI): return {type = "clear", unit = u.id, to = c}
			if c in b.scavalcabili(u): return {type = "climb", unit = u.id, to = c}
	return {}
