extends SceneTree
## godot --headless --path . -s res://tests/prova_passo.gd
## Passi silenziosi per ruolo (carte/passo.gd) e casse che cadono fino al loro piano, non sotto terra (partita_carte.gd, partita_ondate.gd).
var bad := 0
const R := Unit.Role
const FELPATI := [R.SNIPER, R.SCOUT, R.SHADOW]
func ok(n: String, v: bool) -> void:
	print("OK      " if v else "ERRORE  ", n)
	if not v: bad += 1
func rumori(ev: Array[Dictionary]) -> int: return ev.filter(func(e: Dictionary) -> bool: return e.type == "noise").size()
func _init() -> void: _run()


## Quante mosse a passo pieno fa quel ruolo prima di farsi sentire, nello stesso turno.
func zitte(r: int, squadra := 0) -> int:
	var tav := TavolaCarte.new(Vector2i(30, 24)); var us: Array[Unit] = []
	for t in 2: for i in 5: us.append(UnitaCarte.new(t * 5 + i, t, r if t == squadra and i == 0 else Battle.SQUAD[i], Vector2i(4 + i * 2, 4 + t * 4)))
	var b := BattagliaTattica.new(tav, us, 7, 0, [])
	if squadra == 1: b.apply({type = "end_turn"})
	var u: UnitaCarte = b.units[squadra * 5]
	u.cell = Vector2i(15, 14)
	for n in 4:
		u.ap = 2; u.fiato = 0   # il fiato corto ha la sua prova (prova_andatura.gd)
		if rumori(b.apply({type = "move", unit = u.id, to = u.cell + (Vector2i(0, -1) if n % 2 == 0 else Vector2i(0, 1)) * u.passo()})) > 0: return n
	return 4


func _passi() -> void:
	for r in FELPATI: ok("%s: due mosse zitte, la terza si sente" % Libreria.NOMI[r], zitte(r) == 2)
	for v in Libreria.ELENCO: if v.ruolo not in FELPATI: ok("%s: la seconda si sente" % v.nome, zitte(v.ruolo) == 1)
	ok("vale anche per gli avversari", zitte(R.SCOUT, 1) == 2 and zitte(R.HEAVY, 1) == 1)
	for v in Libreria.ELENCO: ok("%s: la scheda lo dice solo a chi ce l'ha" % v.nome, Libreria.speciali(v.ruolo).any(func(s: String) -> bool: return s.begins_with("Passo felpato")) == (v.ruolo in FELPATI))
	var z := UnitaZombie.new(9, Zombie.Tipo.CORRIDORE, Vector2i.ZERO); z.mosse = 2; ok("i morti che corrono si sentono come prima", Passo.si_sente(z))


## Una casella alta, libera, dove una cassa puo cadere.
func _alta(b: Battle) -> Vector2i:
	for y in b.board.size.y: for x in b.board.size.x:
		var c := Vector2i(x, y); if Mappa.at(c).y > 0.5 and b.board.is_walkable(c) and not b._is_occupied(c): return c
	return Vector2i(-1, -1)


func _apri(scena: String, mappa: Mappa = null) -> Node:
	var g: Node = load(scena).instantiate(); if mappa != null: g.map = mappa
	if "file" in g: g.file = "user://prova_passo.cfg"
	root.add_child(g)
	for i in 3: await process_frame
	seed(7); g.start(true); Engine.time_scale = 10.0; return g


func _cade(g: Node, c: Vector2i, dove: String) -> void:
	g._arrivi(); await create_timer(1.2).timeout; await process_frame
	ok("%s: la cassa si posa sul suo piano (%.2f, il piano e a %.2f)" % [dove, g.rifornite[c].position.y, Mappa.at(c).y], absf(g.rifornite[c].position.y - Mappa.at(c).y) < 0.02)
	Engine.time_scale = 1.0; g.queue_free(); await process_frame


func _run() -> void:
	await process_frame; Mappa.file = "user://prova_mappa_passo.cfg"; Impostazioni.percorso = "user://prova_impostazioni_passo.cfg"
	CampiZombie.imposta("presidio"); var g := await _apri("res://partita/partita_zombie.tscn"); var c := _alta(g.battle); ok("Presidio: c'e una casella alta", c.x >= 0)
	g.battle.board.add_crate(c); g.battle.casse[c] = true; g.battle.posti[c] = Ondate.CASSA; await _cade(g, c, "Presidio")
	g = await _apri("res://partita/partita.tscn", MappaOspedale.new()); c = _alta(g.battle); ok("Ospedale: c'e una casella alta", c.x >= 0)
	g.battle.rifornimenti[c] = Carte.Id.PIASTRA; await _cade(g, c, "Ospedale, DeathMatch")
	_passi(); print("ERRORI ", bad); quit(bad)
