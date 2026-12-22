extends SceneTree
## godot --headless --path . -s res://tests/prova_regole.gd
func _init() -> void:
	var G := load("res://partita/partita.gd"); var m := Mappa.new(); m.build_rules(); var bad := 0; var free := []
	for y in 18: for x in 24: if m.board.is_walkable(Vector2i(x, y)): free.append(Vector2i(x, y))
	var walk := Cpu.distances(m.board, [Vector2i(3, 8)] as Array[Vector2i])
	for c in free: if not walk.has(c): bad += 1; print("ERRORE casella irraggiungibile ", c)
	for t in 2: for c in G.START[t]:
		if not m.board.is_walkable(c): bad += 1; print("ERRORE partenza occupata ", c)
		for e in G.START[1 - t]: if m.board.has_line_of_sight(c, e): bad += 1; print("ERRORE squadre a vista in partenza ", c, e)
	var wins := {-1: 0, 0: 0, 1: 0}; var rounds := 0; var first := 0; var shots := 0; var worst := 0
	for g in 24:
		var b: Battle = G.make_battle(m.board, g); var ai := [G.make_cpu(0), G.make_cpu(1)]; var n := 0; var seen := 0
		while not b.is_over and n < 2000:
			n += 1; var t0 := Time.get_ticks_usec(); var a: Dictionary = ai[b.current_team].choose(b); worst = maxi(worst, Time.get_ticks_usec() - t0); var ev := b.apply(a)
			if ev.is_empty(): bad += 1; print("ERRORE azione rifiutata ", a); break
			if a.type == "shoot": shots += 1; if seen == 0: seen = b.round_number
		if not b.is_over: bad += 1; print("ERRORE partita infinita ", g)
		wins[b.winner] += 1; rounds += b.round_number; first += seen
	print("caselle libere %d | vittorie %s | round medi %.1f | primo sparo al round %.1f | spari per partita %.1f | scelta CPU piu lenta %.1f ms" % [free.size(), wins, rounds / 24.0, first / 24.0, shots / 24.0, worst / 1000.0]); print("ERRORI ", bad); m.free(); quit(bad)
