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
	var disegni := a.find_children("*", "GeometryInstance3D", true, false); ok("pochi disegni in piu (%d) e nessuna ombra" % disegni.size(), disegni.size() <= 16 and disegni.all(func(n: GeometryInstance3D) -> bool: return n.cast_shadow == 0) and not a._fuoco.shadow_enabled)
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
	ok("la citta non cambia", not Ambiente.adatta(MappaCitta.new()) and Ambiente.adatta(m))
	seed(7); var atteso := randi(); seed(7); var b := Ambiente.new(); root.add_child(b); b.prepara(m); ok("non consuma i numeri a caso del gioco", randi() == atteso)
	var t := Time.get_ticks_usec(); for i in 1000: a._process(0.001)
	print("costo sul processore: %.0f microsecondi a fotogramma" % ((Time.get_ticks_usec() - t) / 1000.0)); print("ERRORI %d" % bad); quit(bad)
