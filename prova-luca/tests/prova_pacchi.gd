extends SceneTree
## Verifica autoload Pacchi (aggiornamenti delta): e' il primo autoload,
## in editor non carica niente e non rompe l'avvio.
func _init() -> void:
	await process_frame
	var pacchi: Node = root.get_node_or_null("Pacchi")
	assert(pacchi != null, "autoload Pacchi assente")
	assert(root.get_child(0) == pacchi, "Pacchi deve essere il primo autoload")
	var script: GDScript = load("res://pacchi.gd")
	assert(script != null, "pacchi.gd non si carica")
	print("PROVA PACCHI OK")
	quit()
