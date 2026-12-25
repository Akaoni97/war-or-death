extends SceneTree
## La percentuale sul bersaglio nelle partite vere: DeathMatch, cooperativa e zombie. Si legge cosa verrebbe scritto (PercentoTiro.voci) e si controlla che sia il numero con cui si tira.
var bad := 0; var g: Node; var b: Battle
func _init() -> void: _run()
func ok(n: String, v: bool) -> void:
	print("OK      " if v else "ERRORE  ", n)
	if not v: bad += 1

## Mette un soldato e un nemico a `d` caselle, in vista, allo scoperto, e il resto fuori dai piedi.
func scontro(io: int, lui: int, d: int) -> bool:
	var bd := b.board
	for x in bd.size.x: for y in bd.size.y:
		var c := Vector2i(x, y); var q := c + Vector2i(d, 0)
		if not bd.is_walkable(c) or not bd.is_walkable(q) or b._is_occupied(c) or b._is_occupied(q) or not bd.has_line_of_sight(c, q) or bd.is_covered(q, c) or bd.is_covered(c, q): continue
		b.units[io].cell = c; b.units[lui].cell = q; b.units[io].ap = 2; b.units[io].has_shot = false; b.units[io].set("attorno", true)
		for i: int in [io, lui]: g.pieces[i].cell = b.units[i].cell; g.pieces[i].position = Mappa.at(b.units[i].cell)
		b._refresh_sight()
		if b.visible_enemies(b.units[io].team).has(b.units[lui]): g.pieces[lui].visible = true; return true
	return false
func _libera() -> Vector2i:
	for x in b.board.size.x: for y in b.board.size.y: if b.board.is_walkable(Vector2i(x, y)) and not b._is_occupied(Vector2i(x, y)): return Vector2i(x, y)
	return Vector2i.ZERO
func voce(id: int) -> Dictionary:
	for v in PercentoTiro.voci(g): if v.id == id: return v
	return {}

func prova(nome: String, scena: String, avvia: Callable) -> void:
	g = load(scena).instantiate(); if g.get("file") != null: g.file = "user://prova_tiro_scena.cfg"; DirAccess.remove_absolute(ProjectSettings.globalize_path(g.file))
	root.add_child(g); for i in 3: await process_frame
	avvia.call(); if g.has_method("_letto"): g._letto()
	for i in 4: await process_frame
	b = g.battle; g.cover.hide(); g.busy = false
	if b.living(1 - g.viewer).is_empty(): b._nuovo(Zombie.Tipo.VAGANTE, _libera()); g._nuovi()   # prima che cominci la prima orda
	var io: int = b.living(g.viewer)[0].id; var nemici := b.living(1 - g.viewer); if nemici.is_empty(): ok(nome + ": nessun nemico in campo", false); return
	var lui: int = nemici[0].id
	ok(nome + ": si trova un posto per lo scontro", scontro(io, lui, 3)); g.selected = io; g.hover = Vector2i(-1, -1); g._refresh()
	var vero: int = b.call("tiro_noto", b.units[io], b.units[lui]).get("chance", -1)
	ok("%s: col soldato scelto il numero sta sul nemico (%d)" % [nome, vero], vero > 0 and voce(lui).get("n") == vero and not voce(lui).has("motivi"))
	g.hover = b.units[lui].cell; g._refresh(); var v := voce(lui); var n: int = b.arma_in_mano(b.units[io]).mira
	for m: Array in v.get("motivi", []): n += m[1]
	ok("%s: col puntatore sopra ci sono i motivi, e fanno quel numero %s" % [nome, v.get("motivi")], v.has("motivi") and clampi(n, Tiro.MINIMO, Tiro.MASSIMO) == vero)
	ok(nome + ": sotto si legge lo stesso numero", "%d%%" % vero in g.info.text)
	g.hover = Vector2i(-1, -1)
	for c: Vector2i in g.reach: if c != b.units[io].cell and b.board.has_line_of_sight(c, b.units[lui].cell) and b.board.a_gittata(c, b.units[lui].cell, b.gittata(b.units[io])): g.hover = c; break
	v = voce(lui); ok("%s: su una casella dice quanto lo prendi da li (%s) e quanto ti prende lui (%s)" % [nome, v.get("da_li"), v.get("prende")], v.get("da_li") == b.percento_da(b.units[io], g.hover, b.units[lui]) and (v.get("prende") == -1) == (b.units[lui] is UnitaZombie))
	g.busy = true; ok(nome + ": mentre succede qualcosa non c'e niente", PercentoTiro.voci(g).is_empty()); g.busy = false
	ok(nome + ": il disegno e attaccato", g.over.draw.get_connections().any(func(x: Dictionary) -> bool: return "disegna" in str(x.callable)))
	g.queue_free(); for i in 3: await process_frame

func _run() -> void:
	await process_frame; seed(5); Mappa.file = "user://prova_mappa_tiro.cfg"; Impostazioni.percorso = "user://prova_impostazioni_tiro.cfg"; Mappa.imposta_scelta("magazzino")
	await prova("DeathMatch", "res://partita/partita.tscn", func() -> void: g.start(false))
	await prova("Cooperativa", "res://partita/partita_coop.tscn", func() -> void: g.start(false))
	await prova("Zombie", "res://partita/partita_zombie.tscn", func() -> void: g.start(true))
	print("ERRORI ", bad); quit(bad)
