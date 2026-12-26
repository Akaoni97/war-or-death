extends SceneTree
## godot --headless --path . -s res://tests/prova_ferri.gd
## Il ferro del mestiere (Arsenale.DI_SERIE): chi ce l'ha, in ogni modalita e uguale per le due squadre, e la leva del piede di porco su porte e barricate.
const QUA := Vector2i(3, 4)
const LA := Vector2i(4, 4)
const R := Unit.Role
const A := Arsenale.Arma
var bad := 0


func ok(n: String, v: bool) -> void: bad += int(not v); print("OK      " if v else "ERRORE  ", n)
func s(b: Battle, i: int) -> UnitaCarte: return b.units[i] as UnitaCarte
func _init() -> void: _run.call_deferred()


## Un muro tra x 3 e 4, e a y 4 una porta a chiave o una barricata. Lo 0 ci sta attaccato, il 5 e lontano.
func campo(porta: bool, ferro: int, nemico := Vector2i(20, 20)) -> BattagliaVetri:
	var t := TavolaCarte.new(Vector2i(26, 22)); var us: Array[Unit] = []
	for y in 22: if y != 4: t.add_wall(Vector2i(3, y), Vector2i(4, y))
	for x in 26: t.add_wall(Vector2i(x, 13), Vector2i(x, 14))   # i nemici stanno di la: sentono e non vedono
	if porta: t.metti_porta(QUA, LA, Porte.Tipo.LEGNO, Porte.Stato.CHIAVE)
	for i in 10: us.append(UnitaCarte.new(i, i / 5, R.MEDIC, QUA if i == 0 else (nemico if i == 5 else Vector2i(1 + i / 5 * 15, (6 if i < 5 else 10) + i))))
	for u: UnitaCarte in us: u.verso = Vector2i.ZERO; u.scudo = 0
	var b := BattagliaVetri.new(t, us, 1, 0, [], {})
	for u: UnitaCarte in b.units: u.mano.clear()
	if ferro >= 0: b.lame[0] = {quale = ferro, dura = Arsenale.IN_PARTITA[ferro].dura}
	if not porta: s(b, 0).mano.assign([Carte.Id.BARRICATA]); ok("la barricata si mette", not b.apply({type = "card", unit = 0, card = 0, to = LA}).is_empty())
	b._refresh_sight(); return b


func _leva() -> void:
	for f: int in [-1, A.ASCIA, A.PIEDE]:
		var costo := 1 if f == A.PIEDE else 2; var nome: String = "coltello" if f < 0 else Arsenale.ARMI[f].nome
		var b := campo(true, f); var u := s(b, 0); u.ap = 1; ok("%s, porta a chiave con 1 azione: %s" % [nome, costo == 1], b.apribili(u).has(LA) == (costo == 1))
		u.ap = 2; var ev := b.apply(Porte.mossa(u, LA)); ok("%s: %d azioni, va giu e fa rumore" % [nome, costo], u.ap == 2 - costo and ev[0].stato == Porte.Stato.GIU and ev[0].calcio and b.rumori[1].has(QUA) and not b.board.has_wall(QUA, LA))
		b = campo(false, f); u = s(b, 0); u.ap = 1; ok("%s, barricata con 1 azione: %s" % [nome, costo == 1], b.sfondabili(u).has(LA) == (costo == 1))
		u.ap = 2; ok("%s: %d azioni e si passa" % [nome, costo], not b.apply({type = "force", unit = 0, to = LA}).is_empty() and u.ap == 2 - costo and b.sfondabili(u).is_empty())
	var p := campo(true, A.PIEDE); p._tav().metti_porta(QUA, LA, Porte.Tipo.LEGNO, Porte.Stato.ACCOSTATA); ok("accostata: sempre 1", p.costo_porta(s(p, 0), Porte.Stato.ACCOSTATA) == 1)


## Il computer conta il danno del ferro che ha in mano: con 4 di vita davanti e l'ascia usa quella, col coltello no.
func _computer() -> void:
	for f: int in [-1, A.ASCIA]:
		var b := campo(true, f, Vector2i(3, 5)); var x := s(b, 5); x.hp = 4; x.scudo = 0; x.verso = Vector2i.UP; s(b, 0).ap = 2; b._refresh_sight()
		var a: Dictionary = CpuTattica.new(0, [Vector2i(9, 9)])._coltello(b); ok("il computer col ferro %d %s" % [f, "affonda" if f >= 0 else "aspetta"], a.is_empty() == (f < 0))


func _run() -> void:
	Libreria.file = "user://prova_ferri_lib.cfg"; Impostazioni.percorso = "user://prova_ferri_imp.cfg"; Mappa.file = "user://prova_ferri_mappa.cfg"; await process_frame
	_leva(); _computer()
	for r: int in Arsenale.DI_SERIE: ok("%s: e nella libreria, e il ferro e da vicino" % Unit.Role.keys()[r], not Libreria.voce(r).is_empty() and Arsenale.ARMI[Arsenale.DI_SERIE[r]].vicino)
	ok("l'Ombra tiene il coltello, che e il suo mestiere", Arsenale.di_serie(R.SHADOW).is_empty()); ok("chi irrompe ha il piede di porco", Arsenale.di_serie(R.BREACHER) == {quale = A.PIEDE, dura = 0})
	# in ogni modalita: solo il ruolo conta, e per tutte e due le squadre
	Libreria.sorteggio = false
	for scena: String in ["partita", "partita_incursione", "partita_zombie", "partita_difendi"]:
		var quattro := scena == "partita_incursione"; var mia := [R.BREACHER, R.SCOUT, R.SHADOW, R.HEAVY] + ([] if quattro else [R.ASSAULT]); Libreria.scegli(mia); Libreria.sorteggio = false
		var g: Node = load("res://partita/%s.tscn" % scena).instantiate(); root.add_child(g); await process_frame; g.start(true); for i in 3: await process_frame
		var b: Battle = g.battle; var lame: Dictionary = b.get("lame"); var morti := b is BattagliaZombie; var giusti := true; var con := [0, 0]
		for u in b.units:
			if not u is UnitaCarte or u is UnitaCane or (morti and u.team == 1) or Battle.posto(u.id) >= Battle.IN_SQUADRA or not u.is_alive(): continue   # nell'Incursione il quinto sta in panchina
			giusti = giusti and lame.get(u.id, {}) == Arsenale.di_serie(u.role, morti); con[u.team] += int(not lame.get(u.id, {}).is_empty())
		ok("%s: ognuno ha il ferro del suo mestiere %s" % [scena, con], giusti and con[0] == mia.size() - 1 and (morti or con[1] > 0))
		if morti: ok("i morti niente", b.living(1).all(func(z: Unit) -> bool: return lame.get(z.id, {}).is_empty()))
		g.queue_free(); await process_frame
	print("PROVA FERRI: ", "OK" if bad == 0 else "ERRORI %d" % bad); quit(bad)
