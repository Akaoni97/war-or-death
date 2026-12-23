extends SceneTree
## godot --headless --path . -s res://tests/prova_mappa_tavola.gd
## Terza mappa tavola tecnica 60x60 (150x150 m): geometria, simmetria,
## collegamento, casse, linee di tiro, partite CPU contro CPU.
var bad := 0

func ok(n: String, v: bool) -> void:
	print("OK      " if v else "ERRORE  ", n)
	if not v: bad += 1

func _init() -> void:
	var m := MappaTavola.new(); m.build_rules()
	var b := m.board
	ok("tavola 60x60 = 150x150 m", b.size == Vector2i(60, 60) and m.dimensione == Vector2i(60, 60))
	var libere := true
	for t in 2:
		for c: Vector2i in m.partenze[t]:
			if not b.is_walkable(c): libere = false
	ok("partenze libere", libere)
	var vista := false
	for a: Vector2i in m.partenze[0]:
		for c: Vector2i in m.partenze[1]:
			if b.has_line_of_sight(a, c): vista = true
	ok("alla partenza nessuno in vista", not vista)
	ok("partenze specchiate", m.partenze[0].all(func(c): return m._specchio(c) in m.partenze[1]))
	var casse_ok := m.casse_carte.size() == 12
	for c: Vector2i in m.casse_carte:
		if not b.is_crate(c): casse_ok = false
		if not Board.DIRS.any(func(d): return b.is_walkable(c + d) and not b.has_wall(c, c + d)): casse_ok = false
		if m._specchio(c) not in m.casse_carte: casse_ok = false
	ok("12 casse carte raggiungibili e specchiate", casse_ok)
	var dist := Cpu.distances(b, [m.partenze[0][0]])
	var scollegate := 0
	for y in b.size.y:
		for x in b.size.x:
			var c := Vector2i(x, y)
			if b.is_walkable(c) and not dist.has(c): scollegate += 1
	ok("mappa tutta collegata (%d caselle scollegate)" % scollegate, scollegate == 0)
	var sim := true
	for y in b.size.y:
		for x in b.size.x:
			var c := Vector2i(x, y); var s := m._specchio(c)
			if b.is_crate(c) != b.is_crate(s): sim = false
			for d in [Vector2i.RIGHT, Vector2i.DOWN]:
				if b.in_bounds(c + d) and b.has_wall(c, c + d) != b.has_wall(s, s - d): sim = false
	ok("simmetria rotazionale muri e oggetti", sim)
	# linee di tiro massime su righe e colonne del viale: tavola 40-50 m = 16-20 caselle
	var max_tiro := 0
	for x in [28, 29, 30, 31, 15, 44]:
		for y in 60:
			for y2 in range(y + 1, 60):
				if b.has_line_of_sight(Vector2i(x, y), Vector2i(x, y2)): max_tiro = maxi(max_tiro, y2 - y)
	for y in [15, 44, 29, 30]:
		for x in 60:
			for x2 in range(x + 1, 60):
				if b.has_line_of_sight(Vector2i(x, y), Vector2i(x2, y)): max_tiro = maxi(max_tiro, x2 - x)
	print("linea di tiro massima su viale/secondarie/piazza: %d caselle = %.0f m" % [max_tiro, max_tiro * 2.5])
	ok("linee di tiro interrotte (<= 20 caselle)", max_tiro <= 20)
	# standard visivo Magazzino (regola 13): decorazioni istanziate, board invariata
	var casse_prima := 0; var muri_prima := 0
	for y in b.size.y:
		for x in b.size.x:
			var c := Vector2i(x, y)
			if b.is_crate(c): casse_prima += 1
			for d in [Vector2i.RIGHT, Vector2i.DOWN]:
				if b.in_bounds(c + d) and b.has_wall(c, c + d): muri_prima += 1
	m.build_view()
	var decor: Node = null; var multimesh := 0
	for figlio in m.get_children():
		if figlio is DecorazioniCittadina: decor = figlio
	if decor != null:
		for nipote in decor.get_children():
			if nipote is MultiMeshInstance3D: multimesh += 1
	ok("decorazioni standard Magazzino presenti (%s istanze)" % (decor.totale if decor else 0),
		decor != null and decor.totale > 300)
	ok("decorazioni istanziate MultiMesh (%d draw call decorazioni)" % multimesh, multimesh > 0 and multimesh < 220)
	var casse_dopo := 0; var muri_dopo := 0
	for y in b.size.y:
		for x in b.size.x:
			var c := Vector2i(x, y)
			if b.is_crate(c): casse_dopo += 1
			for d in [Vector2i.RIGHT, Vector2i.DOWN]:
				if b.in_bounds(c + d) and b.has_wall(c, c + d): muri_dopo += 1
	ok("solo grafica: caselle e muri invariati dopo build_view",
		casse_prima == casse_dopo and muri_prima == muri_dopo)
	# partite CPU contro CPU con carte sulla cittadina
	var P: GDScript = load("res://partita/partita_carte.gd")
	var wins := {-1: 0, 0: 0, 1: 0}; var rounds: Array[int] = []; var lenta := 0
	for g in 12:
		var bt: BattagliaCarte = P.crea(TavolaCarte.da(b), g, m.partenze, m.casse_carte)
		var ai := [P.crea_cpu(0, m.pattuglia), P.crea_cpu(1, m.pattuglia)]
		var n := 0
		while not bt.is_over and n < 12000:
			n += 1; var t0 := Time.get_ticks_usec()
			var a: Dictionary = ai[bt.current_team].choose(bt)
			lenta = maxi(lenta, Time.get_ticks_usec() - t0)
			if bt.apply(a).is_empty():
				ok("azione CPU valida %s" % a, false); break
		if not bt.is_over: ok("partita tavola %d finisce" % g, false)
		wins[bt.winner] += 1; rounds.append(bt.round_number)
	rounds.sort()
	print("12 partite tavola | vittorie %s | round min %d medio %.1f max %d | scelta CPU piu lenta %.0f ms" % [
		wins, rounds[0], rounds.reduce(func(x, y): return x + y) / 12.0, rounds[-1], lenta / 1000.0])
	ok("scelta CPU sotto i 450 ms", lenta < 450000)
	print("ERRORI ", bad); m.free(); quit(bad)
