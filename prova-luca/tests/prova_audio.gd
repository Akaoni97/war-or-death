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
	print("campioni presenti: ", presenti.size(), " ", presenti)
	ok("campioni caricabili (tutti se binari in repo)", presenti.size() >= 60)
	## Le armi hanno le loro prove (prova_armi.gd), gli operatori che parlano anche (prova_voci.gd).
	var dur_max := {"impatto_operatore": 0.45, "impatto_copertura": 0.3}
	for n in dur_max:
		var st: AudioStream = audio._stream(n)
		ok("attacco immediato " + n, st != null and st.get_length() <= dur_max[n])
	## Eventi chiamabili senza crash, anche con posizioni.
	audio.sparo(0, Vector3(3, 0, 8), Vector3(12, 0, 9))
	audio.sparo(3, Vector3(20, 0, 8), Vector3(12, 0, 9), false)
	audio.passo(Vector3(3, 0, 8), Vector3(12, 0, 9))
	for n in ["selezione", "fine_turno", "radio_click", "cassa", "carta",
			"fumogeno", "drone", "cura", "rianima",
			"impatto_operatore", "impatto_copertura", "caduta", "vittoria"]:
		audio.suona(n)
	## Pass realismo: passi per superficie, ambiente per mappa, impatti per materiale.
	audio.imposta_mappa("Citta distrutta")
	ok("mappa citta", audio.mappa == "citta")
	audio.passo(Vector3(3, 0, 8), Vector3(12, 0, 9))
	audio.passo(Vector3(3, 0, 8), Vector3(12, 0, 9), "vetro")
	audio.sparo(0, Vector3(40, 0, 8), Vector3(12, 0, 9), false)
	audio.imposta_mappa("Magazzino")
	audio.sparo(2, Vector3(3, 0, 8), Vector3(12, 0, 9), true)
	audio.impatto("cemento", Vector3(3, 0, 8), Vector3(12, 0, 9))
	audio.impatto("terra", Vector3(3, 0, 8), Vector3(12, 0, 9))
	for n in ["passo_asfalto_1", "passo_erba_1", "ambiente_citta_notte", "mat_bossolo_1"]:
		var st2: AudioStream = audio._stream(n)
		ok("realismo presente " + n, st2 != null and st2.get_length() > 0.0 and st2.get_length() <= 31.0)
	audio.ui_hover()
	audio.ui_click()
	## Pacchetto A audio cinema: campioni nuovi caricabili e corti, alias dei
	## nomi vecchi, strati sui passi, sidechain musica su granata.
	for n in ["ui_radio_hover", "ui_radio_click", "ui_radio_conferma", "ui_radio_vittoria",
			"ui_radio_sconfitta", "impatto_corpo_1", "impatto_corpo_2", "caduta_corpo",
			"urto_copertura", "scivolata_detriti", "equip_movimento_1", "respiro_1"]:
		var st3: AudioStream = audio._stream(n)
		ok("cinema presente " + n, st3 != null and st3.get_length() > 0.0 and st3.get_length() <= 4.0)
	ok("alias vittoria cinema", audio.suona("vittoria"))
	ok("alias caduta cinema", audio.suona("caduta", Vector3(3, 0, 8), Vector3(12, 0, 9)))
	ok("alias impatto corpo cinema", audio.suona("impatto_operatore", Vector3(3, 0, 8), Vector3(12, 0, 9)))
	for k in 8: audio.passo(Vector3(3, 0, 8), Vector3(12, 0, 9), "detriti")
	var musica := AudioServer.get_bus_index("Musica")
	var db_prima := AudioServer.get_bus_volume_db(musica)
	audio.colpo_grosso()
	ok("sidechain abbassa musica", AudioServer.get_bus_volume_db(musica) < db_prima - 5.0)
	await create_timer(1.8).timeout
	ok("sidechain musica risale", is_equal_approx(AudioServer.get_bus_volume_db(musica), db_prima))
	audio.ambiente_avvia()
	await process_frame
	ok("ambiente in loop", audio._ambiente.playing or audio._stream("ambiente_magazzino") == null)
	ok("pioggia tetto in loop", audio._pioggia.playing)
	ok("neon magazzino in loop", audio._neon.playing)
	ok("evento ambientale raro", audio.evento_ambientale() != "")
	audio.imposta_mappa("Cittadina")
	await process_frame
	ok("pioggia asfalto cittadina", audio._pioggia.playing)
	ok("neon spento fuori magazzino", not audio._neon.playing)
	audio.imposta_mappa("Magazzino")
	audio.ambiente_ferma()
	ok("ambiente fermo", not audio._pioggia.playing and not audio._ambiente_attivo)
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
	audio.set_voci("en"); dopo.load(tmp)
	ok("lingua delle voci salvata", dopo.get_value("audio", "voci", "") == "en" and audio.voci.lingua == "en")
	audio.set_voci("it")
	audio.set_muto(false)
	print("PROVA AUDIO: ", "OK" if bad == 0 else "ERRORI %d" % bad)
	quit(bad)
