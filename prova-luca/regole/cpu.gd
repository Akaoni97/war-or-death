class_name Cpu
extends RefCounted
## Avversario. Nasce da CpuPlayer di Kael (scripts/view/cpu_player.gd), con una differenza:
## misura le distanze a piedi, porte comprese, perche su questa mappa in linea d'aria si finisce contro i muri.
## Rispetta la nebbia: ragiona solo sui nemici in vista o su dove li ha visti l'ultima volta.
const FERMO := 4.0
const FERMO_CIECO := 2.0
const PAURA := 0.4             # quanto pesa il danno che ci si aspetta stando su una casella
var team: int
var patrol: Array[Vector2i]
var _last_seen := {}
var _leg := 0

func _init(cpu_team: int, patrol_points: Array[Vector2i]) -> void:
	team = cpu_team; patrol = patrol_points

func choose(battle: Battle) -> Dictionary:
	var best := {type = "end_turn"}
	if battle.is_over or battle.current_team != team: return best
	var foes := battle.visible_enemies(team)
	for f in foes: _last_seen[f.id] = f.cell
	var goals: Array[Vector2i] = []
	for f in foes: goals.append(f.cell)
	if goals.is_empty():
		for id: int in _last_seen.keys():
			var c: Vector2i = _last_seen[id]
			# Se la casella e in vista e vuota, la traccia e fredda.
			if not battle.get_unit(id).is_alive() or battle.living(team).any(func(u: Unit) -> bool: return battle.vede(u, c)): _last_seen.erase(id)
			else: goals.append(c)
	if goals.is_empty():
		if battle.living(team).any(func(u: Unit) -> bool: return (u.cell - patrol[_leg]).length_squared() <= 9): _leg = (_leg + 1) % patrol.size()
		goals.append(patrol[_leg])
	var walk := _passi(battle, goals)
	var best_score := 0.05
	for u in battle.living(team):
		if u.ap < 1: continue
		if not u.has_shot:
			for f in foes:
				var pv := _tiro(battle, u, f)
				if not pv.is_empty() and _shot(pv.damage, f, pv.chance) + 0.4 > best_score: best_score = _shot(pv.damage, f, pv.chance) + 0.4; best = {type = "shoot", unit = u.id, target = f.id}
		var here := _value(battle, u, u.cell, foes, walk, u.ap)
		var vie := battle.reachable(u); var tk := battle as BattagliaPotenziata if Andatura.vale(u) else null
		if tk != null: tk.impara(u as UnitaCarte, vie)
		for c: Vector2i in vie:
			if c == u.cell: continue
			var gain := _value(battle, u, c, foes, walk, u.ap - 1) - here
			if tk != null and gain > best_score: gain -= Andatura.prezzo(u as UnitaCarte, tk.andatura_per(u as UnitaCarte, c), tk.fatica_di(u as UnitaCarte), foes.any(func(f: Unit) -> bool: return battle.board.has_line_of_sight(c, f.cell)))
			if gain > best_score: best_score = gain; best = {type = "move", unit = u.id, to = c}
	return best

## A quanti passi dal nemico smette di avvicinarsi. Non e la gittata: con le armi lunghe si fermerebbe dietro un muro ad aspettare.
## Se non vede nessuno va fino in fondo a cercare.
func _fermo(u: Unit, foes: Array[Unit]) -> float: return minf(u.gittata() - 1.0, FERMO if not foes.is_empty() else FERMO_CIECO)

func _value(b: Battle, u: Unit, c: Vector2i, foes: Array[Unit], walk: Dictionary, ap_left: int) -> float:
	var reach := u.gittata(); var mia := u.imbracciata()
	var v := -maxf(float(walk.get(c, 60)), _fermo(u, foes)) * 0.2; var shot := 0.0; var balla := (b as BattagliaPotenziata).mira_da(u, c) if b is BattagliaPotenziata else 0
	for f in foes:
		var sees := b.board.has_line_of_sight(c, f.cell); var sua := f.imbracciata()
		if sees and b.board.a_gittata(c, f.cell, reach) and ap_left > 0 and not u.has_shot: shot = maxf(shot, _shot(mia.coperto if b.board.is_covered(f.cell, c) else mia.danno, f, clampi(Tiro.percento(b.board, c, f.cell, mia, reach) + balla, Tiro.MINIMO, Tiro.MASSIMO)))
		if sees and b.board.a_gittata(f.cell, c, sua.gittata): v -= PAURA * (sua.coperto if b.board.is_covered(c, f.cell) else sua.danno) * Tiro.percento(b.board, f.cell, c, sua, sua.gittata) / 100.0
	return v + shot * 0.9

## Il tiro come lo conosce il computer: le regole con segreti lo cambiano (vedi CpuCarte).
func _tiro(battle: Battle, u: Unit, f: Unit) -> Dictionary: return battle.preview_shot(u, f)

func _shot(damage: int, f: Unit, mira := Battle.HIT_CHANCE) -> float:
	return mira / 100.0 * (damage + (3.0 if damage >= f.hp else 0.0)) + (Unit.MAX_HP - f.hp) * 0.15

func _passi(battle: Battle, goals: Array[Vector2i]) -> Dictionary: return distances(battle.board, goals)

## Passi a piedi da ogni casella alla meta piu vicina.
static func distances(board: Board, goals: Array[Vector2i]) -> Dictionary:
	var out := {}; var line: Array[Vector2i] = []
	for g in goals: out[g] = 0; line.append(g)
	var i := 0; var muri := board._walls; var casse := board._crates; var campo := Rect2i(Vector2i.ZERO, board.size)
	while i < line.size():   # e il conto piu ripetuto del computer: qui niente chiamate a Board, stesse regole di is_walkable e has_wall
		var c := line[i]; i += 1; var passi: int = out[c] + 1
		for k in 4:
			var n := c + Board.DIRS[k]
			if out.has(n) or not campo.has_point(n) or casse.has(n): continue
			if muri.has(Vector3i(n.x if k == 0 else c.x, n.y if k == 2 else c.y, k / 2)): continue
			out[n] = passi; line.append(n)
	return out
