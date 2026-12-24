extends SceneTree
## Canzoni per mappa (Nicholas, 24/12/2026): menu Iron Gates, in partita
## canzone della mappa in loop e bassa, fade incrociato anche cambiando
## mappa, ritorno al menu. Uso: godot --headless --path . -s res://tests/prova_canzoni_mappe.gd
func _init() -> void:
	await process_frame
	var musica: Node = root.get_node_or_null("Musica")
	assert(musica != null, "autoload Musica assente")
	assert(musica.CANZONE_MENU == "res://audio/Before_the_Iron_Gates.mp3", "menu Iron Gates")
	assert(musica.canzone_per_mappa("magazzino") == "res://audio/Before_the_First_Shell_Falls.mp3", "Magazzino First Shell")
	assert(musica.canzone_per_mappa("favela") == "res://audio/Siege_of_the_Hilltop.mp3", "Favela Siege")
	assert(musica.canzone_per_mappa("uffici") == "res://audio/Unattended_Terminal.mp3", "Uffici Terminal")
	assert(musica.canzone_per_mappa("supermercato") == "res://audio/Lights_Off_at_Aisle_Nine.mp3", "Supermercato Lights")
	assert(musica.canzone_per_mappa("trincee") == musica.CANZONE_MAGAZZINO, "Trincee fallback Magazzino dichiarato")
	assert(musica.canzone_per_mappa("ospedale") == musica.CANZONE_MAGAZZINO, "Ospedale fallback Magazzino dichiarato")
	var file_vecchio: String = Mappa.file
	Mappa.file = "user://prova_canzoni_mappe.cfg"
	Mappa.imposta_scelta("favela")
	musica.in_partita(0.2)
	await create_timer(0.4).timeout
	assert(musica.mappa_corrente == "favela", "mappa corrente Favela")
	## Prima dell'upload browser degli mp3 vale il fallback Magazzino.
	assert(musica.canzone_partita_corrente in ["res://audio/Siege_of_the_Hilltop.mp3", musica.CANZONE_MAGAZZINO], "canzone Favela o fallback")
	assert(musica.player.stream_paused and musica._gain <= -39.0, "menu sfumato e fermo in partita")
	assert(musica.player_partita.stream != null and musica.player_partita.playing, "canzone mappa in riproduzione")
	assert(musica.player_partita.stream.loop, "canzone mappa in loop")
	assert(musica._gain_partita > -20.0 and musica._gain_partita < musica.GAIN_MENU, "canzone mappa bassa sotto effetti/voci")
	Mappa.imposta_scelta("supermercato")
	musica.in_partita(0.2)
	await create_timer(0.4).timeout
	assert(musica.mappa_corrente == "supermercato", "cambio mappa Supermercato")
	assert(musica.canzone_partita_corrente in ["res://audio/Lights_Off_at_Aisle_Nine.mp3", musica.CANZONE_MAGAZZINO], "canzone Supermercato o fallback")
	assert(musica.player_partita.playing and musica._gain_partita > -20.0, "nuova canzone entrata col fade")
	musica.in_menu(0.2)
	await create_timer(0.4).timeout
	assert(musica.player.playing and not musica.player.stream_paused and musica._gain > -10.0, "Iron Gates ripresa nel menu")
	assert(musica.player_partita.stream_paused and musica._gain_partita <= -39.0, "canzone mappa sfumata al ritorno")
	Mappa.file = file_vecchio
	print("PROVA CANZONI MAPPE OK")
	quit(0)
