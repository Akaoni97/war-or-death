extends SceneTree
## godot --headless --path . -s res://tests/prova_legno.gd
## L'ascia contro i mobili di legno (BattagliaVarchi, Legno), nel DeathMatch e negli zombie, e scelta prima della partita al posto del coltello.
const QUA := Vector2i(3, 4)
const LA := Vector2i(4, 4)
const ASCIA := Arsenale.Arma.ASCIA
var bad := 0


func ok(n: String, v: bool) -> void: bad += int(not v); print("OK      " if v else "ERRORE  ", n)
func s(b: Battle, i: int) -> UnitaCarte: return b.units[i] as UnitaCarte
func di(ev: Array[Dictionary], t: String) -> Array: return ev.filter(func(e: Dictionary) -> bool: return e.type == t)


## Un mobile da due caselle davanti allo 0, il 5 dietro.
func campo(nome := "p_tavolo_m", ferro := ASCIA) -> BattagliaVetri:
	var t := TavolaCarte.new(Vector2i(26, 22)); var us: Array[Unit] = []; var o := {celle = [LA, LA + Vector2i.DOWN] as Array[Vector2i], nome = nome, colpi = 0}
	for c: Vector2i in o.celle: t.add_crate(c, nome); t.rompibili[c] = o
	for i in 10: us.append(UnitaCarte.new(i, i / 5, Unit.Role.ASSAULT, QUA if i == 0 else (Vector2i(20, 4) if i == 5 else Vector2i(1 + i % 5 * 2 + i / 5 * 13, 19))))
	for u: UnitaCarte in us: u.verso = Vector2i.ZERO; u.scudo = 0
	var b := BattagliaVetri.new(t, us, 1, 0, [], {})
	for u: UnitaCarte in b.units: u.mano.clear()
	if ferro >= 0: b.lame[0] = {quale = ferro, dura = Arsenale.IN_PARTITA[ferro].dura}
	b._refresh_sight(); return b


func _init() -> void:
	await process_frame; _regole(); _modelli(); _zombie(); _computer()
	print("PROVA LEGNO: ", "OK" if bad == 0 else "ERRORI %d" % bad); quit(bad)


func _regole() -> void:
	var b := campo(); var u := s(b, 0); var ev := b.apply({type = "spacca", unit = 0, to = LA})
	ok("un colpo e il tavolo non c'e piu, tutto intero", ev[0].type == "ascia" and di(ev, "cover").size() == 1 and ev[1].giu and b.board.is_walkable(LA) and b.board.is_walkable(LA + Vector2i.DOWN) and b.board.rompibili.is_empty())
	ok("costa 1 azione, e il tiro resta", u.ap == 1 and not u.has_shot); ok("ora si passa", b.reachable(u).has(LA))
	ok("e il riparo non c'e piu per nessuno", not b.board.is_covered(LA + Vector2i.RIGHT, QUA)); ok("l'ascia non si consuma", b.lame[0].dura == Arsenale.IN_PARTITA[ASCIA].dura)
	ok("fa rumore", b.allarme == Legno.ALLARME and (b._visible[1].has(0) or b.rumori[1].has(QUA)))
	for x: Array in [["col coltello no", -1, "p_tavolo_m"], ["con la mazza no", Arsenale.Arma.MAZZA, "p_tavolo_m"], ["il ferro non si spacca", ASCIA, "p_vending_m"]]:
		b = campo(x[2], x[1]); ok(x[0], b.spaccabili(s(b, 0)).is_empty() and b.apply({type = "spacca", unit = 0, to = LA}).is_empty() and s(b, 0).ap == 2)
	b = campo(); u = s(b, 0); u.cell = Vector2i(1, 4); ok("da lontano no", b.apply({type = "spacca", unit = 0, to = LA}).is_empty())
	b = campo(); b.board.add_wall(QUA, LA); ok("attraverso un muro no", b.spaccabili(s(b, 0)).is_empty())
	b = campo(); s(b, 0).ap = 0; ok("senza azioni no", b.apply({type = "spacca", unit = 0, to = LA}).is_empty())
	b = campo(); for x: Variant in [null, "x", 7, Vector2i(-3, 0)]: ok("bersaglio storto: %s" % x, b.apply({type = "spacca", unit = 0, to = x}).is_empty())


## Ogni nome dell'elenco e un modello vero, e le mappe ne hanno.
func _modelli() -> void:
	ok("i mobili di legno esistono tutti", Legno.COSE.all(func(n: String) -> bool: return ResourceLoader.exists("res://mappe/modelli/%s.res" % n)))
	for m: Mappa in [Mappa.new(), MappaFavela.new(), MappaUffici.new(), MappaSupermercato.new(), MappaAvamposto.new(), MappaPresidio.new(), MappaTrincee.new(), MappaOspedale.new(), MappaCitta.new(), MappaIncursione.new(), MappaSupermercatoZombie.new()]:
		m.build_rules(); var visti := {}; for c in m.board.rompibili: if Legno.di_legno(m.board.rompibili[c].nome): visti[m.board.rompibili[c].celle[0]] = true
		ok("%s: %d cose di legno" % [m.nome, visti.size()], not visti.is_empty() or m.board.rompibili.is_empty()); m.free()   # nella Citta distrutta non si rompe niente


func _zombie() -> void:
	var m := MappaSupermercatoZombie.new(); m.build_rules(); var b := BattagliaMana.crea(m, m.tavola(m.board), 3, Battle.SQUAD); var u := s(b, 0); var fatto := false
	for c in b.board.rompibili:
		if not Legno.di_legno(b.board.rompibili[c].nome) or fatto: continue
		for d in Board.DIRS:
			var q := c + d
			if fatto or not b.board.is_walkable(q) or b._is_occupied(q) or b.board.has_wall(q, c): continue
			u.cell = q; u.ap = 2; b.lame[0] = {}; if not b.spaccabili(u).is_empty(): ok("senza ascia no", false)
			b.lame[0] = {quale = ASCIA, dura = 6}; var era := b.allarme; var ev := b.apply({type = "spacca", unit = 0, to = c}); fatto = true
			ok("negli zombie uguale", not ev.is_empty() and b.board.is_walkable(c) and b.lame[0].dura == 6 and u.ap == 1); ok("e la sentono", b.allarme == era + Legno.ALLARME and b.ultimo_rumore != BattagliaTattica.NESSUNA)
	ok("un mobile di legno c'era", fatto); m.free()


func _computer() -> void:
	var b := campo(); for y in 22: if y != 4 and y != 21: b.board.add_wall(Vector2i(3, y), Vector2i(4, y))
	for y in 22: b.board.add_wall(Vector2i(14, y), Vector2i(15, y))
	for i in 5: s(b, i).cell = Vector2i(24, i * 2); s(b, 5 + i).cell = Vector2i(0, 10 + i)
	s(b, 5).cell = QUA; b.lame[5] = {quale = ASCIA, dura = 2}; b._refresh_sight(); b.apply({type = "end_turn"})
	var cpu := CpuTelecamera.new(1, [Vector2i(12, 4)] as Array[Vector2i]); var a := CpuVarchi.idea(cpu, b); ok("il computer si apre la strada: %s" % a, a.get("type") == "spacca" and not b.apply(a).is_empty())
