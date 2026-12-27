extends SceneTree
## Nella Sopravvivenza ogni posto col simbolo si deve poter aprire (Luca, 27/12/2026: "ceste che non me le fa aprire per nessun motivo").
## Supermercato con e senza stanze, e Presidio: ci si arriva a piedi, si apre da tutte le caselle libere accanto, e dopo si sa che e vuoto.
var bad := 0
func ok(n: String, v: bool) -> void:
	print("OK      " if v else "ERRORE  ", n)
	if not v: bad += 1


func _init() -> void: _run()
func _run() -> void:
	await process_frame; Mappa.file = "user://prova_posti_mappa.cfg"
	for q: Array in [["Supermercato", false], ["Supermercato", true], ["Presidio", false]]:
		if q[1]: Sviluppatori._accese[Porte.VOCE] = true
		else: Sviluppatori._accese.erase(Porte.VOCE)
		var m: Mappa = MappaPresidio.new() if q[0] == "Presidio" else MappaSupermercatoZombie.new(); m.build_rules()
		_regole(m, q[0] + (" con le stanze" if q[1] else "")); m.free()
	Sviluppatori._accese.erase(Porte.VOCE)
	for id in ["supermercato", "presidio"]: await _clic(id)
	print("ERRORI %d" % bad); quit(bad)


func _notte(m: Mappa, sd: int) -> BattagliaZombie: return BattagliaPresidio.crea(m, m.tavola(m.board), sd, Battle.SQUAD) as BattagliaZombie


func _regole(m: Mappa, nome: String) -> void:
	var chiusi := {}; var finti := {}; var quanti := 0
	for sd in 6:
		var b := _notte(m, sd); for p: Dictionary in (b.board as TavolaCarte).porte.values(): (b.board as TavolaCarte).apri_porta(p.a, p.b, Porte.Stato.APERTA)   # le stanze chiuse a chiave si aprono prima
		var u: UnitaCarte = b.living(0)[0]; var passi := Cpu.distances(b.board, [u.cell] as Array[Vector2i])
		for x in b.units: if x != u: x.cell = Vector2i(-9, -9)
		var da := {}
		for c: Vector2i in passi: if b.board.is_walkable(c): u.cell = c; u.ap = 2; for x in b.casse_vicine(u): if not da.has(x): da[x] = c
		for c: Vector2i in b.posti:
			quanti += 1
			if not da.has(c): chiusi[c] = b.posti[c]; continue
			u.cell = da[c]; u.ap = 2; u.hp = u.max_hp
			if b.apply({type = "search", unit = u.id, to = c}).is_empty(): chiusi[c] = b.posti[c]
			elif not b.vuote_note[0].has(c): finti[c] = b.posti[c]
	ok("%s: tutti i posti si aprono (%d in 6 notti) %s" % [nome, quanti, chiusi], quanti > 150 and chiusi.is_empty()); ok("%s: svuotato, il simbolo sparisce %s" % [nome, finti], finti.is_empty())


## Come fa chi gioca: ci si mette accanto e si clicca il posto, o si preme C.
func _clic(id: String) -> void:
	CampiZombie.imposta(id); var g: Node = load("res://partita/partita_zombie.tscn").instantiate(); root.add_child(g); await process_frame; g.start(true)
	while g.busy: await process_frame
	var b: BattagliaZombie = g.battle; var u: UnitaCarte = b.living(0)[0]; g._select(u.id); var passi := Cpu.distances(b.board, [u.cell] as Array[Vector2i]); var male := {}; var n := 0; var via := u.cell
	for x in b.units: if x != u: x.cell = Vector2i(-9, -9)
	for c: Vector2i in b.posti:
		for x in range(-1, 2): for y in range(-1, 2):
			var q := c + Vector2i(x, y); if not passi.has(q) or not b.board.is_walkable(q): continue
			u.cell = q; u.ap = 2; if c not in b.casse_vicine(u): continue
			n += 1; g.hover = c; var a: Dictionary = g._azione(c)
			if a.get("type", "") != "search" or a.to != c or g._da_frugare() != c: male[[c, q]] = a
	u.cell = via; ok("%s: col clic e con C si apre quello giusto (%d prove) %s" % [id, n, male], n > 50 and male.is_empty())
	g.queue_free(); await process_frame
