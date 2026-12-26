extends SceneTree
## Lingua IT/EN: dizionario completo, testi composti e con numeri, nodi tradotti, scelta ricordata.
## Uso: godot --headless --path . -s res://tests/prova_lingua.gd
func _init() -> void:
	await process_frame
	var lingua: Node = root.get_node_or_null("LinguaScelta")
	assert(lingua != null, "autoload Lingua assente")
	assert(LinguaEN.EN.size() >= 2000, "dizionario piccolo: %d" % LinguaEN.EN.size())
	for k: String in LinguaEN.EN:
		assert(not LinguaEN.EN[k].is_empty(), "traduzione vuota per: " + k)
		assert(k.count("%") == LinguaEN.EN[k].count("%"), "segnaposto diversi: " + k)
	lingua.imposta("it")
	assert(lingua.t("TUO TURNO") == "TUO TURNO", "in italiano il testo resta com'e")
	lingua.imposta("en")
	assert(lingua.t("TUO TURNO") != "TUO TURNO", "TUO TURNO non tradotto")
	assert(lingua.t("MOSSE FINITE — FINE TURNO") != "MOSSE FINITE — FINE TURNO", "fine turno non tradotta")
	assert("3" in lingua.t("ORDA 3/10") and "10" in lingua.t("ORDA 3/10"), "numeri persi: " + lingua.t("ORDA 3/10"))
	assert(not "A TERRA" in lingua.t("MEDICO A TERRA"), "composto non tradotto: " + lingua.t("MEDICO A TERRA"))
	assert(lingua.t("GIOCA") == "PLAY", "GIOCA: " + lingua.t("GIOCA"))
	# Nodi: etichetta e bottone si traducono, e tornano in italiano.
	var l := Label.new(); l.text = "TUO TURNO"; root.add_child(l)
	var b := Button.new(); b.text = "GIOCA"; root.add_child(b)
	lingua._traduci_nodi()
	assert(l.text != "TUO TURNO" and b.text == "PLAY", "nodi non tradotti: %s / %s" % [l.text, b.text])
	lingua.imposta("it")
	assert(l.text == "TUO TURNO" and b.text == "GIOCA", "nodi non tornati in italiano: %s / %s" % [l.text, b.text])
	l.queue_free(); b.queue_free()
	# La scelta resta scritta sul computer di chi gioca.
	var f := ConfigFile.new()
	assert(f.load(lingua.CFG) == OK and f.get_value("lingua", "codice", "") == "it", "scelta lingua non salvata")
	print("PROVA LINGUA OK voci=%d" % LinguaEN.EN.size())
	quit(0)
