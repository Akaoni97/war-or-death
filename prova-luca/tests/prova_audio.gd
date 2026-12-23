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
	ok("campioni caricabili (tutti se binari in repo)", presenti.size() >= 100)
	## Regressione 22/12: spari in ritardo per silenzio in testa (0,5-1,35s).
	## Attacco immediato verificato con ffprobe (primo campione >-35dB <10ms);
	## qui si guarda la durata: coi silenzi gli spari duravano 0,55-1,9s.
	var dur_max := {"sparo_assalto_1": 0.7, "sparo_assalto_2": 0.7,
		"sparo_medico_1": 0.5, "sparo_medico_2": 0.5,
		"sparo_genio_1": 0.8, "sparo_genio_2": 0.8,
		"sparo_pesante_1": 1.0, "sparo_pesante_2": 1.0,
		"sparo_cecchino_1": 1.2, "sparo_cecchino_2": 1.2,
		"impatto_operatore": 0.45, "impatto_copertura": 0.3}
	for n in dur_max:
		var st: AudioStream = audio._stream(n)
		ok("attacco immediato " + n, st != null and st.get_length() <= dur_max[n])
	## Eventi chiamabili senza crash, anche con posizioni.
	audio.sparo(0, Vector3(3, 0, 8), Vector3(12, 0, 9))
	audio.sparo(3, Vector3(20, 0, 8), Vector3(12, 0, 9), false)
	audio.passo(Vector3(3, 0, 8), Vector3(12, 0, 9))
	for n in ["selezione", "fine_turno", "radio_click", "cassa", "carta",
			"granata", "fumogeno", "drone", "dardo", "cura", "rianima",
			"impatto_operatore", "impatto_copertura", "caduta", "vittoria"]:
		audio.suona(n)
	## Pass realismo: voci con cooldown, passi per superficie, spari
	## interno/lontano, ambiente per mappa, impatti per materiale.
	ok("voce contatto suona", audio.voce("contatto", 0, Vector3(3, 0, 8), Vector3(12, 0, 9)))
	ok("voce cooldown anti-spam", not audio.voce("contatto", 1, Vector3(3, 0, 8), Vector3(12, 0, 9)))
	audio.imposta_mappa("Citta distrutta")
	ok("mappa citta", audio.mappa == "citta")
	audio.passo(Vector3(3, 0, 8), Vector3(12, 0, 9))
	audio.passo(Vector3(3, 0, 8), Vector3(12, 0, 9), "vetro")
	audio.sparo(0, Vector3(40, 0, 8), Vector3(12, 0, 9), false)
	audio.imposta_mappa("Magazzino")
	audio.sparo(2, Vector3(3, 0, 8), Vector3(12, 0, 9), true)
	audio.impatto("cemento", Vector3(3, 0, 8), Vector3(12, 0, 9))
	audio.impatto("terra", Vector3(3, 0, 8), Vector3(12, 0, 9))
	audio.ricarica(2, Vector3(3, 0, 8), Vector3(12, 0, 9))
	for n in ["voce_giu_m", "voce_andiamo_f", "sparo_assalto_interno", "sparo_cecchino_lontano", "passo_asfalto_1", "passo_erba_1", "ambiente_citta_notte", "bossolo", "ricarica_arma"]:
		var st2: AudioStream = audio._stream(n)
		ok("realismo presente " + n, st2 != null and st2.get_length() > 0.0 and st2.get_length() <= 31.0)
	audio.ui_hover()
	audio.ui_click()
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
	audio.set_muto(false)
	print("PROVA AUDIO: ", "OK" if bad == 0 else "ERRORI %d" % bad)
	quit(bad)
