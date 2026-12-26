extends SceneTree
## Caselle di movimento a scelta: la Base resta quella di sempre, ogni mappa ascolta le scelte, il pannello si apre, sceglie, salva e si chiude da solo.
const F := "user://prova_caselle.cfg"
var bad := 0
func ok(n: String, v: bool) -> void:
	print("OK      " if v else "ERRORE  ", n)
	if not v: bad += 1
func click(c: Control) -> void:
	var p := c.get_global_rect().get_center(); var m := InputEventMouseMotion.new(); m.position = p; m.global_position = p; root.push_input(m, true); await process_frame
	for d in [true, false]: var b := InputEventMouseButton.new(); b.button_index = MOUSE_BUTTON_LEFT; b.pressed = d; b.position = p; b.global_position = p; root.push_input(b, true); await process_frame
func esc() -> void: var e := InputEventKey.new(); e.keycode = KEY_ESCAPE; e.pressed = true; root.push_input(e, true); await process_frame
func stili(m: Node) -> Array: return m.get_meta("caselle_mat").map(func(x: ShaderMaterial) -> int: return x.get_shader_parameter("casella_stile"))
func _init() -> void: _run()
func _run() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(F)); Impostazioni.percorso = F; await process_frame
	var g: Node = load("res://partita/partita.tscn").instantiate(); root.add_child(g); for i in 3: await process_frame
	var s: Impostazioni = g.impostazioni; g.start(true); while g.busy: await process_frame
	g._select(g.battle.units.filter(func(u: Unit) -> bool: return u.team == 0)[0].id); g._refresh()
	ok("si parte dalla Base", s.valori.caselle == 0 and s.valori.caselle_colore == 0 and s.valori.caselle_forza == 1)
	ok("Base: disegna il pavimento, come prima", not stili(g.map).is_empty() and stili(g.map).all(func(x: int) -> bool: return x == -1))
	ok("la mappa sa dove sta il soldato scelto", g.map.get_meta("caselle_mat")[0].get_shader_parameter("casella_qui") == Vector2(g.battle.get_unit(g.selected).cell))
	s.apri(); await process_frame; await click(s._voci.caselle); ok("si apre da Impostazioni", s.caselle.visible)
	var dentro: bool = s.caselle.fine.get_global_rect().end.y <= root.get_visible_rect().size.y and s._voci.fine.get_global_rect().end.y <= root.get_visible_rect().size.y; ok("ci sta nello schermo", dentro)
	for i in Caselle.STILI.size():
		await click(s.caselle.stili[i]); ok("stile " + Caselle.STILI[i], s.valori.caselle == i and stili(g.map).all(func(x: int) -> bool: return x == (-1 if i == 0 else i)) and s.caselle.stili[i].button_pressed)
	for i in Caselle.COLORI.size(): await click(s.caselle.colori[i])
	ok("colore", s.valori.caselle_colore == Caselle.COLORI.size() - 1 and Caselle.colore == s.valori.caselle_colore)
	await click(s.caselle.forze[2]); ok("forza", s.valori.caselle_forza == 2)
	await click(s.caselle.stili[0]); ok("Base con un altro colore: si vede", stili(g.map).all(func(x: int) -> bool: return x == 0))
	await click(s.caselle.stili[1]); await esc(); ok("Esc chiude solo questo pannello", not s.caselle.visible and s.visible)
	var due := Impostazioni.new(); root.add_child(due); ok("le scelte restano salvate", due.valori.caselle == 1 and due.valori.caselle_colore == Caselle.COLORI.size() - 1 and due.valori.caselle_forza == 2); due.free()
	await click(s._voci.caselle); await click(s.caselle.base); ok("Rimetti la Base", s.valori.caselle == 0 and s.valori.caselle_colore == 0 and s.valori.caselle_forza == 1 and s.caselle.base.disabled and stili(g.map).all(func(x: int) -> bool: return x == -1))
	await click(s.caselle.fine); ok("Indietro torna a Impostazioni", not s.caselle.visible and s.visible); g.free(); await process_frame
	var f := ConfigFile.new(); f.set_value("grafica", "caselle", 99); f.set_value("grafica", "caselle_colore", -4); f.set_value("grafica", "caselle_forza", "boh"); f.save(F)
	var rotto := Impostazioni.new(); root.add_child(rotto); ok("un file rovinato non rompe niente", rotto.valori.caselle == Caselle.STILI.size() - 1 and rotto.valori.caselle_colore == 0 and rotto.valori.caselle_forza == 1); rotto.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(F))
	# tutte le mappe hanno un pavimento che ascolta
	Caselle.stile = 1
	for m: Mappa in [Mappa.new(), MappaPresidio.new(), MappaTavola.new(), MappaSupermercato.new(), MappaUffici.new(), MappaFavela.new(), MappaTrincee.new(), MappaOspedale.new(), MappaIncursione.new(), MappaAvamposto.new(), MappaSupermercatoZombie.new()]:
		m.build_rules(); root.add_child(m); m.build_view(); m.set_marks({}); var nome: String = m.get_script().get_global_name()
		ok(nome + ": il pavimento cambia", not stili(m).is_empty() and stili(m).all(func(x: int) -> bool: return x == 1)); m.free()
	for t: String in Caselle.STILI + Caselle.COLORI.map(func(x: Array) -> String: return x[0]) + Caselle.FORZE.map(func(x: Array) -> String: return x[0]) + ["CASELLE DI MOVIMENTO", "Rimetti la Base", "Caselle di movimento: stile e colore", "Dove può andare il soldato scelto. Vale solo su questo computer.", "Colore", "Forza", "Caselle"]:
		if t not in LinguaEN.EN: ok("in inglese: " + t, false)
	print("ERRORI: %d" % bad if bad > 0 else "TUTTO OK"); quit(1 if bad > 0 else 0)
