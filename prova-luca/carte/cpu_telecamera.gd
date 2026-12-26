class_name CpuTelecamera
extends CpuPorte
## La CPU con la telecamera: la piazza avanzando, prima di incontrare qualcuno, e spara a quella nemica se non ha di meglio.

const VALE := 18               # caselle in piu da vedere perche valga un'azione
var _provato := {}             # soldato -> casella dove ha gia fatto i conti


func _idee() -> Array:
	var i := super(); i.insert(i.find(_arma), _camera); i.insert(i.find(_barile), _operatori); i.insert(i.find(_barile), _muri); return i


func _operatori(b: BattagliaTattica) -> Dictionary: return CpuOperatori.idea(self, b)
func _muri(b: BattagliaTattica) -> Dictionary: return CpuVarchi.idea(self, b)


## Con l'ultima azione del turno, a strada fatta: prima si muove, poi la lascia dove si e fermato.
func _camera(b: BattagliaTattica) -> Dictionary:
	var t := b as BattagliaTelecamera
	if t == null or not t.visible_enemies(team).is_empty(): return {}
	for u: UnitaCarte in t.living(team):
		if u.ap != 1 or not t.ha_camera(u): continue
		var a := _piazza(t, u)
		if not a.is_empty(): return a
	return {}


func _prima_di_finire(b: BattagliaTattica) -> Dictionary:
	var t := b as BattagliaTelecamera
	if t != null:
		for u: UnitaCarte in t.living(team):
			if not t.tiro_camera(u, t.camere_note[team]).is_empty(): return {type = "camera_shot", unit = u.id, to = t.camere_note[team]}
			var a := _piazza(t, u)
			if not a.is_empty(): return a
	return super(b)


## Nel Magazzino ci si incontra subito: la mette gia al primo round. Sulle mappe grandi aspetta di essersi avvicinato.
## Conta le caselle che nessun compagno sta gia guardando, e prende posto e verso che ne scoprono di piu.
func _piazza(b: BattagliaTelecamera, u: UnitaCarte) -> Dictionary:
	if b.round_number < b.board.size.x / 24 or not b.ha_camera(u) or _provato.get(u.id) == u.cell: return {}
	var posti := b.posti_camera(u)
	if posti.is_empty(): return {}
	_provato[u.id] = u.cell
	var intorno := Carte.area(u.cell, Telecamera.RAGGIO + 1, b.board).filter(func(c: Vector2i) -> bool: return b.board.is_walkable(c) and not b._vede(team, c))
	var meglio := {}; var punti := VALE - 1
	for p in posti:
		var liberi := intorno.filter(func(c: Vector2i) -> bool: return (c - p).length_squared() <= Telecamera.RAGGIO ** 2 and b.board.has_line_of_sight(p, c))
		for v in Telecamera.versi():
			var n := liberi.filter(func(c: Vector2i) -> bool: return Telecamera.inquadra(p, v, c)).size()
			if n > punti: punti = n; meglio = {type = "camera", unit = u.id, to = p, verso = v}
	return meglio
