class_name CpuCompagno
extends CpuSuperstite
## Il quinto operatore, guidato dal computer, quando si gioca in due contro i morti (Nicholas e Luca, 26/12/2026).
## Fa quello che farebbe un compagno: soccorre, spara, fruga vicino agli altri. In Difendi o Muori non si allontana dal generatore.

const CASA := 5                # passi dal generatore oltre i quali torna indietro


func _pensa(b: BattagliaZombie, u: UnitaCarte) -> Dictionary:
	var d := b as BattagliaDifendi
	if d == null or not d.notte() or not d.uscita.is_empty() or not d.visible_enemies(team).is_empty(): return super(b, u)
	var mete: Array[Vector2i] = []
	for v in Board.DIRS: if d.board.is_walkable(d.generatore + v): mete.append(d.generatore + v)
	var passi := distances(d.board, mete); var qui: int = passi.get(u.cell, 999)
	if qui <= CASA: var a := super(b, u); return a if a.get("type", "") != "move" or passi.get(a.to, 999) <= CASA else {}
	var meglio := u.cell
	for c: Vector2i in d.reachable(u): if passi.get(c, 999) < passi.get(meglio, 999): meglio = c
	return {} if meglio == u.cell else {type = "move", unit = u.id, to = meglio}
