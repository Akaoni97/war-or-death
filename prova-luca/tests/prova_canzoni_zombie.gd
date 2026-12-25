extends SceneTree
## Canzoni Zombie (Nicholas, 25/12/2026): in Sopravvivenza Zombie girano
## alternate Under the Weight of Concrete e Cold Steel Corridors, fade
## incrociato a fine brano, basse sotto effetti/voci; fuori Zombie torna la
## canzone della mappa. Uso: godot --headless --path . -s res://tests/prova_canzoni_zombie.gd
func _init() -> void:
	await process_frame
	var musica: Node = root.get_node_or_null("Musica")
	assert(musica != null, "autoload Musica assente")
	assert(musica.CANZONI_ZOMBIE == ["res://audio/Under_the_Weight_of_Concrete.mp3", "res://audio/Cold_Steel_Corridors.mp3"], "due canzoni Zombie")
	assert(musica.TITOLI_ZOMBIE == ["Under the Weight of Concrete", "Cold Steel Corridors"], "titoli Zombie")
	musica.modalita_zombie = true
	musica._zombie_indice = 0
	musica.in_partita(0.2)
	await create_timer(0.4).timeout
	## Prima dell'upload browser degli mp3 vale il fallback Magazzino.
	assert(musica.canzone_partita_corrente in [musica.CANZONI_ZOMBIE[0], musica.CANZONE_MAGAZZINO], "prima canzone Zombie o fallback")
	assert(musica.player_partita.stream != null and musica.player_partita.playing, "canzone Zombie in riproduzione")
	if musica.canzone_partita_corrente == musica.CANZONI_ZOMBIE[0]:
		assert(not musica.player_partita.stream.loop, "Zombie senza loop: deve alternare")
	assert(musica._gain_partita > -20.0 and musica._gain_partita < musica.GAIN_MENU, "canzone Zombie bassa sotto effetti/voci")
	## Fine brano: entra l'altra, col fade.
	musica._canzone_finita(musica.player_partita)
	await create_timer(0.4).timeout
	assert(musica._zombie_indice == 1, "rotazione avanzata")
	assert(musica.canzone_partita_corrente in [musica.CANZONI_ZOMBIE[1], musica.CANZONE_MAGAZZINO], "seconda canzone Zombie o fallback")
	assert(musica.player_partita.playing, "seconda canzone entrata")
	## E poi torna la prima: rotazione, non stop.
	musica._canzone_finita(musica.player_partita)
	await create_timer(0.4).timeout
	assert(musica._zombie_indice == 0, "rotazione tornata alla prima")
	## Ritorno menu: rotazione spenta, Iron Gates riprende.
	musica.in_menu(0.2)
	await create_timer(0.4).timeout
	assert(not musica.modalita_zombie, "fuori Zombie la rotazione si spegne")
	assert(musica.player.playing and not musica.player.stream_paused, "Iron Gates ripresa nel menu")
	print("PROVA CANZONI ZOMBIE OK")
	quit(0)
