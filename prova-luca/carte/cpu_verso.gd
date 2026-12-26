class_name CpuVerso
## Da che parte guarda chi si muove col computer: verso il nemico piu vicino che la squadra vede o ricorda, se da li c'e la linea libera.
## Non sa altro. Se non sa di nessuno, arriva guardando dove cammina, come sempre.

static func scegli(b: BattagliaTattica, a: Dictionary) -> Dictionary:
	if not Vista.ATTIVA or a.get("type") != "move" or a.has("verso"): return a
	var t: int = b.current_team; var celle: Array[Vector2i] = []
	for f in b.visible_enemies(t): celle.append(f.cell)
	if celle.is_empty(): for r: Dictionary in b.ricordi[t].values(): celle.append(r.cella)
	var meglio := Vector2i.ZERO; var meno := INF
	for c in celle:
		var d: Vector2i = c - a.to
		if d == Vector2i.ZERO or d.length_squared() >= meno or not b.board.has_line_of_sight(a.to, c): continue
		meno = d.length_squared(); meglio = Vector2i(signi(d.x), 0) if absi(d.x) >= absi(d.y) else Vector2i(0, signi(d.y))
	return a if meglio == Vector2i.ZERO else a.merged({verso = meglio})
