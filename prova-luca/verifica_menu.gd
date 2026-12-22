extends SceneTree
## Verifica menu+musica: scena menu si costruisce, autoload Musica suona in loop,
## partita parte da pending. Uso: godot --headless --path . -s verifica_menu.gd
func _init() -> void:
	await process_frame
	var musica: Node = root.get_node_or_null("Musica")
	assert(musica != null, "autoload Musica assente")
	assert(musica.player.stream == null or musica.player.playing, "musica non in riproduzione")
	assert(musica.player.stream == null or musica.player.stream.loop, "loop musica spento")
	assert(AudioServer.get_bus_index("Musica") >= 0, "bus Musica assente")
	var menu: Node = load("res://menu.tscn").instantiate()
	root.add_child(menu)
	await process_frame
	await process_frame
	var buttons := 0
	for n in menu.find_children("*", "Button", true, false):
		buttons += 1
	assert(buttons >= 8, "voci menu mancanti: %d" % buttons)
	var bozza := false
	for n in menu.find_children("*", "Button", true, false):
		if "BOZZA CARTE" in n.text: bozza = true
	assert(bozza, "voce BOZZA CARTE assente dal menu")
	menu.queue_free()
	musica.pending = 1
	var partita: Node = load("res://prototipo.tscn").instantiate()
	root.add_child(partita)
	await process_frame
	await process_frame
	assert(partita.battle != null, "partita non partita da pending")
	assert(musica.pending == -1, "pending non consumato")
	print("VERIFICA MENU OK: voci=", buttons, " volume=", musica.volume)
	quit(0)
