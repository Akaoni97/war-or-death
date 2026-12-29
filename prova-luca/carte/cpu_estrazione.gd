class_name CpuEstrazione
extends CpuTattica
## I nemici dell'Estrazione. Ognuno ragiona per se: niente nuvola che arriva tutta insieme.
##   Chi aspetta non fa niente finche qualcosa non lo sveglia (BattagliaEstrazione._ascoltano).
##   Chi era appostato, sveglio, combatte ma non si allontana dalla sua stanza (Estrazione.GUINZAGLIO).
##   I cacciatori girano per la loro strada e vanno dove hanno visto o sentito qualcuno.
## Sanno solo quello che la loro squadra vede o sente. Non frugano e non usano oggetti: quello che hanno in tasca si trova addosso a loro.

const MEGLIO := 0.05
var _tappe := {}                 # cacciatore -> a che tappa della ronda e


func _init() -> void: super(1, [Vector2i(12, 7)] as Array[Vector2i])


func choose(battle: Battle) -> Dictionary:
	var b := battle as BattagliaEstrazione
	if b.is_over or b.current_team != team: return {type = "end_turn"}
	for id: int in b.avvistati[team]: _last_seen[id] = b.avvistati[team][id]
	b.avvistati[team].clear()
	for c: Vector2i in b.rumori[team]: _last_seen[b.rumori[team][c]] = c
	for id: int in _last_seen.keys(): if not b.units[id].is_alive() or (not b._visible[team].has(id) and b._vede(team, _last_seen[id])): _last_seen.erase(id)
	for u: UnitaEstrazione in b.living(team):
		if u.ap < 1 or b.aspetta(u): continue
		var a := _pensa(b, u)
		if not a.is_empty(): return a
	return {type = "end_turn"}


func _pensa(b: BattagliaEstrazione, u: UnitaEstrazione) -> Dictionary:
	var nemici := b.visible_enemies(team)
	for x: UnitaCarte in b.accoltellabili(u): if u.has_shot or u.ap == 1 or Coltello.danno(u, x) >= x.hp: return {type = "knife", unit = u.id, target = x.id}
	var voto := MEGLIO; var out := {}
	if not u.has_shot:
		for f in nemici:
			var p := _tiro(b, u, f)
			if not p.is_empty() and _shot(p.damage, f, p.chance) + 0.4 > voto: voto = _shot(p.damage, f, p.chance) + 0.4; out = {type = "shoot", unit = u.id, target = f.id}
	var mete := _mete(b, u, nemici)
	if not mete.is_empty():
		var passi := _passi(b, mete); var qui := _value(b, u, u.cell, nemici, passi, u.ap); var casa := _da_casa(b, u)
		for c: Vector2i in b.vie_calme(u):
			if c == u.cell or (u.modo != Estrazione.Modo.CACCIATORE and casa.get(c, LONTANO) > Estrazione.GUINZAGLIO): continue
			var v := _value(b, u, c, nemici, passi, u.ap - 1) - qui
			if v > voto: voto = v; out = {type = "move", unit = u.id, to = c}
	if not out.is_empty(): return out
	if u.sangue > 0: return {type = "bandage", unit = u.id}
	if b.puo_guardia(u) and not u.guardia and not _last_seen.is_empty(): return {type = "guard", unit = u.id}
	return {}


## Dove vuole arrivare: chi vede, dove ha visto l'ultima volta, e solo i cacciatori vanno in giro.
func _mete(b: BattagliaEstrazione, u: UnitaEstrazione, nemici: Array[Unit]) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for f in nemici: out.append(f.cell)
	if out.is_empty(): out.assign(_last_seen.values())
	if out.is_empty() and u.modo == Estrazione.Modo.CACCIATORE:
		var ronda: Array = Estrazione.RONDE.get(u.gruppo, Rapine.qui.RINFORZI_VIA); var k: int = _tappe.get(u.id, 0)
		if (u.cell - ronda[k]).length_squared() <= 4: k = (k + 1) % ronda.size(); _tappe[u.id] = k
		out.append(ronda[k])
	return out


func _da_casa(b: BattagliaEstrazione, u: UnitaEstrazione) -> Dictionary: return Cpu.distances(b.board, [u.casa] as Array[Vector2i])
