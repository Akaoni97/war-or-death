extends Node
## Canzone del menu principale: "Before the Iron Gates", passata da
## Nicholas il 24/12/2026. Suona in loop nel menu e nelle scelte prima
## della partita; all'inizio partita sfuma e si ferma, al ritorno nel
## menu riprende. Volume e muto salvati nelle opzioni utente.
const CANZONE_MENU := "res://audio/Before_the_Iron_Gates.mp3"
const TRACK := CANZONE_MENU
const CFG := "user://opzioni.cfg"
var player := AudioStreamPlayer.new()
var volume := 0.7 ## 0..1, dal menu opzioni
var muto := false
var pending := -1 ## -1 nessuna, 1 vs CPU, 0 due giocatori (dal menu alla partita)
var nomi: Array[String] = [] ## i due giocatori della cooperativa
var _gain := 0.0 ## guadagno corrente in dB sopra il volume scelto (fade/duck)
var _tween: Tween

func _ready() -> void:
	if AudioServer.get_bus_index("Musica") < 0:
		AudioServer.add_bus()
		var i := AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, "Musica")
		AudioServer.set_bus_send(i, "Master")
	var cfg := ConfigFile.new()
	if cfg.load(CFG) == OK:
		volume = clampf(float(cfg.get_value("audio", "volume_musica", 0.7)), 0.0, 1.0)
		muto = bool(cfg.get_value("audio", "muto", false))
		if bool(cfg.get_value("video", "schermo_intero", false)):
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	if ResourceLoader.exists(TRACK):
		var stream: AudioStreamMP3 = load(TRACK).duplicate()
		stream.loop = true
		player.stream = stream
	else:
		push_warning("Musica: file non ancora in repo: " + TRACK)
	player.bus = "Musica"
	add_child(player)
	_gain = -40.0
	_apply()
	if player.stream: player.play()
	in_menu(2.5) ## fade-in dolce all'avvio

func _apply() -> void:
	var db := linear_to_db(maxf(volume, 0.0001)) + _gain
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Musica"), db)
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Musica"), muto or volume <= 0.001)

func _fade(to_db: float, seconds: float) -> void:
	if _tween: _tween.kill()
	_tween = create_tween()
	_tween.tween_method(func(v: float) -> void: _gain = v; _apply(), _gain, to_db, seconds)

## Menu, scelte pre-partita e fine partita: canzone piena (rispetto al
## volume scelto). Se era ferma per la partita, riprende da dov'era.
func in_menu(seconds := 1.2) -> void:
	if player.stream and not player.playing: player.play()
	player.stream_paused = false
	_fade(-6.0, seconds)

## Inizio partita: la canzone del menu sfuma fino al silenzio e si ferma.
## Restano ambiente, effetti e voci; niente musica sotto la tattica.
func in_partita() -> void:
	_fade(-40.0, 1.5)
	if _tween: _tween.tween_callback(func() -> void: player.stream_paused = true)

func set_volume(v: float) -> void:
	volume = clampf(v, 0.0, 1.0)
	_apply()
	_save()

func set_muto(m: bool) -> void:
	muto = m
	_apply()
	_save()

func set_schermo_intero(full: bool) -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if full else DisplayServer.WINDOW_MODE_WINDOWED)
	_save()

func schermo_intero() -> bool:
	return DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN

func _save() -> void:
	var cfg := ConfigFile.new()
	cfg.load(CFG) ## carica-modifica-salva: non cancella volume_effetti di AudioGioco
	cfg.set_value("audio", "volume_musica", volume)
	cfg.set_value("audio", "muto", muto)
	cfg.set_value("video", "schermo_intero", schermo_intero())
	cfg.save(CFG)

func vai_partita(vs_cpu: bool) -> void:
	pending = 1 if vs_cpu else 0
	get_tree().change_scene_to_file("res://partita/partita.tscn")

func vai_coop(due: Array[String]) -> void:
	nomi = due
	pending = 1
	get_tree().change_scene_to_file("res://partita/partita_coop.tscn")

func vai_online() -> void:
	var rete := get_node_or_null("/root/ReteOnline")
	if rete == null: return
	nomi = rete.nomi.duplicate()
	if rete.config.has("mappa"): Mappa.imposta_scelta(str(rete.config.mappa))
	pending = 1
	get_tree().change_scene_to_file("res://partita/partita_coop.tscn" if rete.modo == "coop" else "res://partita/partita.tscn")


func torna_menu() -> void:
	var rete := get_node_or_null("/root/ReteOnline")
	if rete != null: rete.chiudi()
	pending = -1
	in_menu()
	get_tree().change_scene_to_file("res://interfaccia/menu.tscn")
