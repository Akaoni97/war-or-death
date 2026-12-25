extends SceneTree
## godot --headless --path . -s res://tests/prova_tessere.gd
## Le tessere delle modalita (interfaccia/tessera_modalita.gd) e la carta topografica intorno alle mappe (effetti/sfondo_tavolo.gd).
var bad := 0
func ok(n: String, v: bool) -> void: bad += int(not v); print("OK      " if v else "ERRORE  ", n)
func _init() -> void: _run()
func _run() -> void:
	await process_frame; var premute := [0]; var g := TesseraModalita.griglia(); root.add_child(g); g.size.x = 906
	for m: Array in [["DeathMatch", "deathmatch", "magazzino"], ["Sopravvivenza zombie", "zombie", "supermercato"], ["Cooperativa", "coop", "favela"], ["Incursione", "incursione", "uffici"], ["Estrazione", "tema che non c'e", ""]]:
		g.add_child(TesseraModalita.nuova(m[0], m[1], "una riga", m[2], func() -> void: premute[0] += 1, m[0] == "Incursione"))
	for i in 3: await process_frame
	var t := g.get_children()
	ok("il testo del bottone e il nome della modalita", t.map(func(b: Button) -> String: return b.text) == ["DeathMatch", "Sopravvivenza zombie", "Cooperativa", "Incursione", "Estrazione"])
	ok("tutte della stessa misura, due per riga", t.all(func(b: Button) -> bool: return b.size == t[0].size) and t[0].position.y == t[1].position.y and t[2].position.y > t[0].position.y)
	ok("cinque ci stanno nel pannello di GIOCA", g.size.y <= 512.0 and g.size.x <= 906.0)
	ok("le foto ci sono, senza foto resta il colore", t[0]._foto != null and t[4]._foto == null)
	for b: Button in t: b.pressed.emit()
	ok("si premono tutte, anche quella in preparazione", premute[0] == 5 and t[3].presto and not t[3].disabled)
	t[1].grab_focus(); for i in 3: await process_frame
	ok("quella scelta si accende, le altre no", t[1]._luce > 0.0 and t[0]._luce == 0.0)
	var m := SfondoTavolo.materiale(Vector2i(20, 16)); ok("la carta topografica c'e e conosce la misura della mappa", m.get_shader_parameter("carta") is Texture2D and m.get_shader_parameter("misura") == Vector2(20, 16))
	g.queue_free(); await process_frame; print("PROVA TESSERE: ", "OK" if bad == 0 else "ERRORI %d" % bad); quit(bad)
