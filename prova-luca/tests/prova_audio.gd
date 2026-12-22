extends SceneTree
## Test audio di gioco: autoload, bus Effetti, campioni caricabili,
## eventi chiamabili, volume salvato senza cancellare le chiavi di Musica.
## Uso: godot --headless --path . -s tests/prova_audio.gd
var bad := 0

func ok(nome: String, cond: bool) -> void:
	if cond:
		print("OK ", nome)
	else:
		bad += 1
		print("ERRORE ", nome)

func _init() -> void:
	await process_frame
	var audio: Node = root.get_node_or_null("AudioGioco")
	ok("autoload AudioGioco", audio != null)
	if audio == null:
		quit(1)
		return
	ok("bus Effetti", AudioServer.get_bus_index("Effetti") >= 0)
	ok("bus Musica separato", AudioServer.get_bus_index("Musica") >= 0)
	var presenti: Array = audio.campioni_presenti()
	print("campioni presenti: ", presenti.size(), "/27 ", presenti)
	ok("campioni caricabili (tutti se binari in repo)", presenti.size() >= 20)
	## Eventi chiamabili senza crash, anche con posizioni.
	audio.sparo(0, Vector3(3, 0, 8), Vector3(12, 0, 9))
	audio.sparo(3, Vector3(20, 0, 8), Vector3(12, 0, 9), false)
	audio.passo(Vector3(3, 0, 8), Vector3(12, 0, 9))
	for n in ["selezione", "fine_turno", "radio_click", "cassa", "carta",
			"granata", "fumogeno", "drone", "dardo", "cura", "rianima",
			"impatto_operatore", "impatto_copertura", "caduta", "vittoria"]:
		audio.suona(n)
	audio.ui_hover()
	audio.ui_click()
	audio.ambiente_avvia()
	await process_frame
	ok("ambiente in loop", audio._ambiente.playing or audio._stream("ambiente_magazzino") == null)
	audio.ambiente_ferma()
	## Volume salvato in cfg temporaneo, chiavi Musica intatte.
	var tmp := "user://prova_audio_opzioni.cfg"
	var prima := ConfigFile.new()
	prima.set_value("audio", "volume_musica", 0.42)
	prima.save(tmp)
	audio.CFG = tmp
	audio.set_volume(0.33)
	audio.set_muto(true)
	var dopo := ConfigFile.new()
	ok("cfg riletta", dopo.load(tmp) == OK)
	ok("volume effetti salvato", is_equal_approx(float(dopo.get_value("audio", "volume_effetti", -1)), 0.33))
	ok("muto effetti salvato", bool(dopo.get_value("audio", "effetti_muti", false)))
	ok("chiavi musica intatte", is_equal_approx(float(dopo.get_value("audio", "volume_musica", -1)), 0.42))
	audio.set_muto(false)
	print("PROVA AUDIO: ", "OK" if bad == 0 else "ERRORI %d" % bad)
	quit(bad)
