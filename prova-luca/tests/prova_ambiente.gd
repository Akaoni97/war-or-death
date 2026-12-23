extends SceneTree
## Magazzino vivo: solo immagini. Regole uguali, niente lampi veloci, si spegne dalle impostazioni. Senza schermo.
var bad := 0
func ok(n: String, v: bool) -> void:
	print("OK      " if v else "ERRORE  ", n)
	if not v: bad += 1
func _init() -> void: _run()
func _run() -> void:
	await process_frame; Impostazioni.percorso = "user://prova_impostazioni.cfg"; Ambiente.attiva = true
	var solo := Mappa.new(); solo.build_rules(); var m := Mappa.new(); m.build_rules(); root.add_child(m); m.build_view();
	var luci := m.find_children("*", "OmniLight3D", true, false); var com_era := luci.map(func(l: Light3D) -> float: return l.light_energy)
	var a := Ambiente.new(); root.add_child(a); a.prepara(m)
	ok("trova tutte le luci della mappa (%d di 6)" % a._luci.size(), a._luci.size() == 6)
	var uguali := true
	for x in 24: for y in 18: uguali = uguali and m.board.is_walkable(Vector2i(x, y)) == solo.board.is_walkable(Vector2i(x, y))
	ok("le caselle non cambiano", uguali)
	var disegni := a.find_children("*", "GeometryInstance3D", true, false); ok("pochi disegni in piu (%d) e nessuna ombra" % disegni.size(), disegni.size() <= 19 and disegni.all(func(n: GeometryInstance3D) -> bool: return n.cast_shadow == 0) and not a._fuoco.shadow_enabled)
	var det: Dettagli = m.find_children("*", "Dettagli", true, false)[0]; var arr := det.mesh.surface_get_arrays(0); var vv: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]; var nn: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]; var ii: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var dritti := true; var dentro := true; var liberi := true
	for i in range(0, ii.size(), 3):
		var su := (vv[ii[i + 2]] - vv[ii[i]]).cross(vv[ii[i + 1]] - vv[ii[i]]).dot(nn[ii[i]])
		if su <= 0.0: dritti = false; print("  storto: ", vv[ii[i]], " ", su)
	for v in vv: if v.x < 0 or v.x > 24 or v.z < 0 or v.z > 18 or v.y < 0 or v.y > Mappa.WALL_H: dentro = false; print("  fuori: ", v)
	ok("dettagli: un solo oggetto, tutti girati dalla parte giusta, dentro la mappa", det.mesh.get_surface_count() == 1 and dritti and dentro)
	for d in Dettagli.AI_MURI:   # ogni cartello deve avere il muro dietro, da un capo all'altro
		var fianco: Vector3 = Vector3.UP.cross(d[2]) * (d[3].x / 2 - 0.05)
		for e in [-1, 1]:
			var q: Vector3 = d[1] + fianco * e; var da := Vector2i(floori(q.x + d[2].x * 0.5), floori(q.z + d[2].z * 0.5)); var di := Vector2i(floori(q.x - d[2].x * 0.5), floori(q.z - d[2].z * 0.5))
			if not m.walls.any(func(w: Array) -> bool: return (w[0] == da and w[1] == di) or (w[0] == di and w[1] == da)): liberi = false; print("  senza muro: ", d[0], " ", q)
	ok("dettagli: ogni cartello ha il suo muro dietro", liberi)
	var strada := true   # il muletto e il furgone non passano attraverso le cose
	var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]; var col: PackedColorArray = arr[Mesh.ARRAY_COLOR]
	for i in range(0, ii.size(), 3):
		var tre := [ii[i], ii[i + 1], ii[i + 2]]
		if not tre.all(func(k: int) -> bool: return nn[k].y > 0.5 and uv[k].y < 0.25 and uv[k].x > 0.49 and uv[k].x < 0.76): continue
		for k in tre:
			var c := Vector2i(floori(vv[k].x), floori(vv[k].z))
			if col[k].a > 0.5 and not m.board.is_walkable(c): strada = false; print("  gomme sotto un oggetto: ", c)
	ok("dettagli: i segni di gomme passano solo dove si puo passare", strada)
	a._tra = 0.0; var minimo := 9.0; var l: Light3D = a._luci.guasta[0]
	for i in 60: a._process(1.0 / 30.0); minimo = minf(minimo, l.light_energy)
	ok("la lampada cede e si riprende", a.guasti == 1 and minimo < 0.8 and l.light_energy > 2.9 and a._tra > 5.0)
	var cali := 0; var giu := false
	for i in 200:
		var f := Ambiente.tremolio(i * 0.01)
		if f < 0.5 and not giu: cali += 1; giu = true
		elif f > 0.8: giu = false
	ok("mai piu di tre lampi al secondo (%d cali in tutto)" % cali, cali == 2)
	var imp := Impostazioni.new(); root.add_child(imp); await process_frame; imp.cambia("atmosfera", false)
	ok("spenta: tutto torna com'era", not a.visible and not a.is_processing() and luci.map(func(x: Light3D) -> float: return x.light_energy) == com_era)
	var altra := Impostazioni.new(); root.add_child(altra); ok("la scelta resta salvata", altra.valori.atmosfera == false); altra.cambia("atmosfera", true); ok("riaccesa", a.visible and a.is_processing() and a._luci.calda0[0].light_energy > 3.0)
	ok("la citta non cambia", not Ambiente.adatta(MappaCitta.new()) and not Ambiente.adatta(MappaSupermercato.new()) and Ambiente.adatta(m))
	var t := Time.get_ticks_usec(); for i in 1000: a._process(0.001)
	print("costo sul processore: %.0f microsecondi a fotogramma" % ((Time.get_ticks_usec() - t) / 1000.0)); print("ERRORI %d" % bad); quit(bad)
