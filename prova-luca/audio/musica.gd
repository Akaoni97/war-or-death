extends Node
## Canzoni di Nicholas (24/12/2026): menu "Before the Iron Gates" fino a
## inizio partita; in partita ogni mappa la sua, in loop e bassa sotto
## effetti e voci, con fade incrociato menu->mappa, mappa->mappa e ritorno.
## Magazzino "Before the First Shell Falls"; Favela "Siege of the Hilltop";
## Uffici "Unattended Terminal"; Supermercato "Lights Off at Aisle Nine".
## Trincee e Ospedale non hanno ancora una canzone assegnata: fallback Magazzino.
## Sopravvivenza Zombie e Difendi o Muori: quattro canzoni sue in rotazione
## (Nicholas, 25 e 28/12/2026), "Under the Weight of Concrete", "Cold Steel
## Corridors", "The Unending Hall" e "Where the Iron Breathes", con fade
## incrociato a fine brano invece del loop sulla stessa. Provenienza e
## dichiarazione sulle licenze: docs/LICENZE-AUDIO.md.
const CANZONE_MENU := "res://audio/Before_the_Iron_Gates.mp3"
const TRACK := CANZONE_MENU
const CANZONE_MAGAZZINO := "res://audio/Before_the_First_Shell_Falls.mp3"
const CANZONI_MAPPA := {
	"magazzino": CANZONE_MAGAZZINO,
	"favela": "res://audio/Siege_of_the_Hilltop.mp3",
	"uffici": "res://audio/Unattended_Terminal.mp3",
	"supermercato": "res://audio/Lights_Off_at_Aisle_Nine.mp3",
	"banca": "res://audio/Unattended_Terminal.mp3",
	"negozietto": "res://audio/Siege_of_the_Hilltop.mp3",
	"supercolpo": "res://audio/Lights_Off_at_Aisle_Nine.mp3",
}
const TITOLI_MAPPA := {
	"magazzino": "Before the First Shell Falls",
	"favela": "Siege of the Hilltop",
	"uffici": "Unattended Terminal",
	"supermercato": "Lights Off at Aisle Nine",
}
const CANZONI_ZOMBIE := [
	"res://audio/Under_the_Weight_of_Concrete.mp3",
	"res://audio/Cold_Steel_Corridors.mp3",
	"res://audio/The_Unending_Hall.mp3",
	"res://audio/Where_the_Iron_Breathes.mp3",
]
const TITOLI_ZOMBIE := ["Under the Weight of Concrete", "Cold Steel Corridors", "The Unending Hall", "Where the Iron Breathes"]
const GAIN_MENU := -6.0 ## rispetto al volume scelto nelle opzioni
const GAIN_PARTITA := -14.0 ## bassa: sopra devono stare spari, passi e voci
const CFG := "user://opzioni.cfg"
var player := AudioStreamPlayer.new() ## canzone menu
var player_partita := AudioStreamPlayer.new() ## canzone mappa attiva
var volume := 0.7 ## 0..1, dal menu opzioni
var muto := false
var pending := -1 ## -1 nessuna, 1 vs CPU, 0 due giocatori (dal menu alla partita)
var nomi: Array[String] = [] ## i giocatori, quando sono piu d'uno
var divisi: Array = [] ## chi comanda ogni posto della squadra (Giocatori: 0, 1, 2 o COMPUTER)
var a_squadre := false ## DeathMatch fra persone, in tre o in quattro
var lati: Array = [] ## a squadre: giocatore -> squadra
var divisi_rossi: Array = [] ## a squadre: come divisi, per i rossi
var rossi: Array = [] ## a squadre sullo stesso computer: gli operatori scelti dai rossi
var in_due := false ## la prossima partita si gioca in due: qualunque modalita
var mappa_corrente := ""
var mappa_fissa := "" ## la modalita gioca sempre qui (Estrazione), qualunque mappa sia scelta nel menu
var modalita_zombie := false ## la prossima partita e Zombie o Difendi o Muori
var _zombie_indice := 0 ## quale delle quattro canzoni Zombie sta girando
var canzone_partita_corrente := ""
var _gain := -40.0 ## guadagno menu in dB sopra il volume scelto
var _gain_partita := -40.0 ## guadagno canzone mappa attiva
var _player_partita_alt := AudioStreamPlayer.new() ## per il fade mappa->mappa
var _gain_partita_alt := -40.0
var _tween: Tween
var _tween_partita: Tween
var _tween_partita_alt: Tween

static func canzone_per_mappa(id_mappa: String) -> String:
	return str(CANZONI_MAPPA.get(id_mappa, CANZONE_MAGAZZINO))

static func titolo_per_mappa(id_mappa: String) -> String:
	return str(TITOLI_MAPPA.get(id_mappa, TITOLI_MAPPA["magazzino"]))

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
	player.stream = _carica_loop(CANZONE_MENU)
	for p in [player, player_partita, _player_partita_alt]:
		p.bus = "Musica"
		add_child(p)
		p.finished.connect(_canzone_finita.bind(p))
	_apply()
	if player.stream: player.play()
	in_menu(2.5) ## fade-in dolce all'avvio

func _carica_loop(path: String, loop := true) -> AudioStream:
	if not ResourceLoader.exists(path):
		push_warning("Musica: file non ancora in repo: " + path)
		return null
	var stream: AudioStream = load(path).duplicate()
	if stream is AudioStreamMP3: stream.loop = loop
	return stream

func _apply() -> void:
	var bus := AudioServer.get_bus_index("Musica")
	AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(volume, 0.0001)))
	AudioServer.set_bus_mute(bus, muto or volume <= 0.001)
	player.volume_db = _gain
	player_partita.volume_db = _gain_partita
	_player_partita_alt.volume_db = _gain_partita_alt

func _fade_menu(to_db: float, seconds: float) -> Tween:
	if _tween: _tween.kill()
	_tween = create_tween()
	_tween.tween_method(func(v: float) -> void: _gain = v; _apply(), _gain, to_db, seconds)
	return _tween

func _fade_partita(to_db: float, seconds: float) -> Tween:
	if _tween_partita: _tween_partita.kill()
	_tween_partita = create_tween()
	_tween_partita.tween_method(func(v: float) -> void: _gain_partita = v; _apply(), _gain_partita, to_db, seconds)
	return _tween_partita

func _fade_partita_alt(to_db: float, seconds: float) -> Tween:
	if _tween_partita_alt: _tween_partita_alt.kill()
	_tween_partita_alt = create_tween()
	_tween_partita_alt.tween_method(func(v: float) -> void: _gain_partita_alt = v; _apply(), _gain_partita_alt, to_db, seconds)
	return _tween_partita_alt

## Menu, scelte pre-partita e fine partita: Iron Gates piena rispetto al
## volume scelto, canzone mappa sfuma via. Il menu riprende da dov'era.
func in_menu(seconds := 1.2) -> void:
	modalita_zombie = false; mappa_fissa = ""
	if player.stream and not player.playing: player.play()
	player.stream_paused = false
	_fade_menu(GAIN_MENU, seconds)
	var attiva := player_partita
	var t := _fade_partita(-40.0, seconds)
	t.tween_callback(func() -> void: attiva.stream_paused = true)
	var alt := _player_partita_alt
	var ta := _fade_partita_alt(-40.0, seconds)
	ta.tween_callback(func() -> void: alt.stream_paused = true)

## Inizio partita (e cambio mappa da pausa, che ricarica la scena):
## Iron Gates sfuma e si ferma, entra bassa la canzone della mappa scelta.
func in_partita(seconds := 1.5) -> void:
	mappa_corrente = mappa_fissa if mappa_fissa != "" else Mappa.scelta()
	var path := canzone_per_mappa(mappa_corrente)
	if modalita_zombie:
		## Zombie/Difendi: le quattro canzoni di Nicholas girano in rotazione, non la mappa.
		path = str(CANZONI_ZOMBIE[_zombie_indice % CANZONI_ZOMBIE.size()])
	if not ResourceLoader.exists(path): path = CANZONE_MAGAZZINO ## mp3 non ancora caricati
	var t := _fade_menu(-40.0, seconds)
	t.tween_callback(func() -> void: player.stream_paused = true)
	if path == canzone_partita_corrente and player_partita.stream:
		player_partita.stream_paused = false
		if not player_partita.playing: player_partita.play()
		_fade_partita(GAIN_PARTITA, seconds)
		var alt0 := _player_partita_alt
		_fade_partita_alt(-40.0, seconds).tween_callback(func() -> void: alt0.stream_paused = true)
		return
	## Scambia attivo/alternativo: la nuova entra mentre la vecchia esce.
	var vecchio := player_partita
	var vecchio_gain := _gain_partita
	player_partita = _player_partita_alt
	_player_partita_alt = vecchio
	_gain_partita_alt = vecchio_gain
	_gain_partita = -40.0
	if _tween_partita: _tween_partita.kill()
	if _tween_partita_alt: _tween_partita_alt.kill()
	canzone_partita_corrente = path
	player_partita.stream = _carica_loop(path, not modalita_zombie)
	player_partita.stream_paused = false
	_apply()
	if player_partita.stream: player_partita.play()
	_fade_partita(GAIN_PARTITA, seconds)
	var alt := _player_partita_alt
	_fade_partita_alt(-40.0, seconds).tween_callback(func() -> void: alt.stream_paused = true)

## Fine brano Zombie/Difendi: entra la prossima canzone col fade incrociato.
## Le canzoni mappa e menu hanno loop=true e non arrivano mai qui.
func _canzone_finita(p: AudioStreamPlayer) -> void:
	if not modalita_zombie or p != player_partita: return
	_zombie_indice = (_zombie_indice + 1) % CANZONI_ZOMBIE.size()
	in_partita(2.5)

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

## Tutti i cambi di scena passano di qui. La vecchia si butta subito e intera: change_scene_to_file da solo la stacca
## e la cancella piu tardi, e in mezzo un'azione a meta (await) riprendeva fuori dall'albero e dava SCRIPT ERROR.
## Con il gioco lanciato da Godot il debugger si fermava li e la finestra restava bloccata.
func cambia_scena(percorso: String) -> void: _cambia.call_deferred(percorso)

func _cambia(percorso: String) -> void:
	var vecchia := get_tree().current_scene
	if vecchia != null: vecchia.free()
	get_tree().change_scene_to_file(percorso)

## In tre o in quattro, uno contro due o due contro due, sullo stesso computer.
func vai_squadre(chi: Array[String]) -> void:
	modalita_zombie = false; nomi = chi; in_due = true; a_squadre = true; lati = Giocatori.lati_soliti(chi.size()); Giocatori.imposta(chi.size(), true)
	pending = 0
	cambia_scena("res://partita/partita_coop.tscn")

func vai_partita(vs_cpu: bool) -> void:
	in_due = false; a_squadre = false; Giocatori.imposta()
	modalita_zombie = false
	pending = 1 if vs_cpu else 0
	cambia_scena("res://partita/partita.tscn")

func vai_coop(due: Array[String]) -> void:
	modalita_zombie = false
	nomi = due; in_due = true; a_squadre = false
	pending = 1
	cambia_scena("res://partita/partita_coop.tscn")

func vai_zombie() -> void:
	modalita_zombie = true
	pending = 1
	var rete := get_node_or_null("/root/ReteOnline"); var online: bool = rete != null and rete.attivo
	cambia_scena("res://partita/partita_%s.tscn" % ("campagna" if CampiZombie.in_campagna() and not online else "zombie"))


## Difendi o Muori: stesse canzoni zombie in rotazione, scena sua.
func vai_difendi() -> void:
	modalita_zombie = true
	pending = 1
	cambia_scena("res://partita/partita_difendi.tscn")

## Incursione: due stanze, una porta, al meglio di tre manche.
func vai_incursione() -> void:
	modalita_zombie = false
	pending = 1
	cambia_scena("res://partita/partita_incursione.tscn")

## Estrazione: l'equipaggiamento e gia partito dall'armadio (interfaccia/preparazione_estrazione.gd).
func vai_estrazione() -> void:
	modalita_zombie = false
	pending = 1
	cambia_scena("res://partita/partita_%s.tscn" % ("banca" if Rapine.e_un_colpo(str(load("res://partita/partita_estrazione.gd").prossima.get("storia", ""))) else "estrazione"))

func vai_online() -> void:
	modalita_zombie = false
	var rete := get_node_or_null("/root/ReteOnline")
	if rete == null: return
	nomi = rete.nomi.duplicate(); Porte.spente = true
	if rete.config.has("mappa"): Mappa.imposta_scelta(str(rete.config.mappa))
	if rete.config.has("campo"): CampiZombie.imposta(str(rete.config.campo))   # la mappa della notte la sceglie chi ospita
	a_squadre = rete.modo == "deathmatch" and rete.quanti > 2; in_due = rete.modo == "coop" or a_squadre
	lati = rete.config.get("lati", []); Giocatori.imposta(rete.quanti if in_due else 1, a_squadre)
	if rete.modo == "coop":   # in due si gioca ogni modalita: la sceglie chi ospita
		match str(rete.config.get("gioco", "")):
			"zombie": vai_zombie(); return
			"difendi": vai_difendi(); return
			"incursione": vai_incursione(); return
			"estrazione", "bottino": load("res://partita/partita_estrazione.gd").prossima = {storia = str(rete.config.get("storia", ""))}; vai_estrazione(); return   # la missione la sceglie chi ospita, e con lei la mappa
	pending = 1 if rete.modo == "coop" else 0   # in DeathMatch di la c'e una persona, non il computer
	cambia_scena("res://partita/partita_coop.tscn" if in_due else "res://partita/partita.tscn")


## Online, a partita finita: si torna al menu ma nella stanza, che resta aperta.
var in_stanza := false
func torna_stanza() -> void:
	var rete := get_node_or_null("/root/ReteOnline")
	if rete == null or not rete.attivo or rete.chiusa: torna_menu(); return
	rete.torna_in_stanza(); if not rete.host and rete.connesso: rete.imposta_pronto(false)   # chi ospita risponde con la stanza di adesso: intanto puo aver cambiato gioco
	in_stanza = true; pending = -1; in_due = false; a_squadre = false; Giocatori.imposta(); Porte.spente = false
	in_menu(); cambia_scena("res://interfaccia/menu.tscn")


func torna_menu() -> void:
	var rete := get_node_or_null("/root/ReteOnline")
	if rete != null: rete.chiudi()
	pending = -1; in_due = false; a_squadre = false; Giocatori.imposta(); Porte.spente = false
	in_menu()
	cambia_scena("res://interfaccia/menu.tscn")
