extends Node
## Audio di gioco: spari reali, passi, radio, colpi, carte, ambiente.
## Campioni CC0/CC-BY in res://assets/audio/effetti/ (crediti: docs/CREDITI-AUDIO.md).
## Bus "Effetti" separato da "Musica", pool limitato per grafica integrata,
## file mancanti tollerati senza crash. Tasto M: effetti muti/riattivati.
const DIR := "res://assets/audio/effetti/"
var CFG := "user://opzioni.cfg" ## sovrascrivibile nei test
const POOL := 12
const RUOLI := ["assalto", "medico", "pesante", "cecchino", "genio"] ## ordine Unit.Role
var volume := 0.75 ## 0..1, dal menu opzioni
var muto := false
var _streams: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _ambiente := AudioStreamPlayer.new()
var _ultimo_hover := -1.0
var _duck_tween: Tween

func _ready() -> void:
	if AudioServer.get_bus_index("Effetti") < 0:
		AudioServer.add_bus()
		var i := AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, "Effetti")
		AudioServer.set_bus_send(i, "Master")
	var cfg := ConfigFile.new()
	if cfg.load(CFG) == OK:
		volume = clampf(float(cfg.get_value("audio", "volume_effetti", 0.75)), 0.0, 1.0)
		muto = bool(cfg.get_value("audio", "effetti_muti", false))
	for k in POOL:
		var p := AudioStreamPlayer.new()
		p.bus = "Effetti"
		add_child(p)
		_players.append(p)
	_ambiente.bus = "Effetti"
	add_child(_ambiente)
	_apply()

func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode == KEY_M:
		set_muto(not muto)

func _apply() -> void:
	var i := AudioServer.get_bus_index("Effetti")
	if i < 0: return
	AudioServer.set_bus_volume_db(i, linear_to_db(maxf(volume, 0.0001)))
	AudioServer.set_bus_mute(i, muto or volume <= 0.001)

func set_volume(v: float) -> void:
	volume = clampf(v, 0.0, 1.0)
	_apply()
	_save()

func set_muto(m: bool) -> void:
	muto = m
	_apply()
	_save()

func _save() -> void:
	var cfg := ConfigFile.new()
	cfg.load(CFG) ## carica-modifica-salva: non cancella le chiavi di Musica
	cfg.set_value("audio", "volume_effetti", volume)
	cfg.set_value("audio", "effetti_muti", muto)
	cfg.save(CFG)

func _stream(nome: String) -> AudioStream:
	if _streams.has(nome): return _streams[nome]
	var path := DIR + nome + ".ogg"
	var s: AudioStream = load(path) if ResourceLoader.exists(path) else null
	if s == null: push_warning("AudioGioco: campione mancante: " + path)
	_streams[nome] = s
	return s

## Suona un effetto. pos/rif: posizione sorgente e punto guardato dalla camera;
## la distanza attenua il volume. Senza posizioni suona pieno (UI/radio).
func suona(nome: String, pos := Vector3.INF, rif := Vector3.INF, extra_db := 0.0) -> bool:
	var s := _stream(nome)
	if s == null: return false
	var p: AudioStreamPlayer = null
	for q in _players:
		if not q.playing: p = q; break
	if p == null: p = _players[0] ## pool pieno: riusa il primo, niente stream infiniti
	p.stream = s
	p.pitch_scale = randf_range(0.94, 1.06)
	var db := extra_db
	if pos != Vector3.INF and rif != Vector3.INF:
		db -= clampf(pos.distance_to(rif) * 0.45, 0.0, 15.0)
	p.volume_db = db
	p.play()
	return true

func suona_ritardato(nome: String, secondi: float, pos := Vector3.INF, rif := Vector3.INF) -> void:
	if secondi <= 0.0:
		suona(nome, pos, rif)
		return
	get_tree().create_timer(secondi).timeout.connect(func() -> void: suona(nome, pos, rif))

## Sparo del ruolo (Unit.Role), variante casuale _1/_2. Tiratore nascosto: attenuato.
func sparo(ruolo: int, pos: Vector3, rif: Vector3, visibile := true, extra_db := 0.0) -> void:
	var nome := "sparo_%s_%d" % [RUOLI[clampi(ruolo, 0, 4)], randi_range(1, 2)]
	suona(nome, pos, rif, extra_db + (0.0 if visibile else -9.0))
	_duck_ambiente()

func passo(pos: Vector3, rif: Vector3) -> void:
	suona("passo_%d" % randi_range(1, 3), pos, rif, -2.0)

func ui_hover() -> void:
	var ora := Time.get_ticks_msec() / 1000.0
	if ora - _ultimo_hover < 0.07: return
	_ultimo_hover = ora
	suona("ui_hover", Vector3.INF, Vector3.INF, -4.0)

func ui_click() -> void:
	suona("ui_click", Vector3.INF, Vector3.INF, -2.0)

## Ambiente magazzino notturno in loop, basso sotto musica ed effetti.
func ambiente_avvia() -> void:
	if _ambiente.playing: return
	var s := _stream("ambiente_magazzino")
	if s == null: return
	var loop := s.duplicate() as AudioStreamOggVorbis
	if loop: loop.loop = true
	_ambiente.stream = loop if loop else s
	_ambiente.volume_db = -10.0
	_ambiente.play()

func ambiente_ferma() -> void:
	_ambiente.stop()

func _duck_ambiente() -> void:
	if not _ambiente.playing: return
	if _duck_tween: _duck_tween.kill()
	_ambiente.volume_db = -18.0
	_duck_tween = create_tween()
	_duck_tween.tween_property(_ambiente, "volume_db", -10.0, 1.2)

## Per i test: quanti campioni attesi sono davvero caricabili.
func campioni_presenti() -> Array[String]:
	var attesi := ["impatto_operatore", "impatto_copertura", "caduta", "passo_1",
		"radio_click", "radio_statica", "selezione", "fine_turno", "vittoria",
		"sconfitta", "dardo", "cura", "rianima", "cassa", "carta", "granata",
		"fumogeno", "drone", "equipaggiamento", "ui_hover", "ui_click",
		"ambiente_magazzino"]
	for r in RUOLI: attesi.append("sparo_" + r + "_1")
	var presenti: Array[String] = []
	for n in attesi:
		if _stream(n) != null: presenti.append(n)
	return presenti
