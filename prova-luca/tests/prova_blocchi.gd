extends SceneTree
## Cose che bloccavano il gioco (segnalate da Luca, 25/12/2026).
## 1. Memoria: le foto delle mappe scritte come testo in uno script costavano 2 GB a ogni avvio.
## 2. Cambio scena: un'azione a meta proseguiva fuori dall'albero e dava SCRIPT ERROR. Lanciando il gioco da Godot, il debugger
##    si ferma li e la finestra non risponde piu. Qui basta passare di scena: crea_build.sh ferma la build se compare un SCRIPT ERROR.
const MASSIMO := 700        # MB di picco fino al menu aperto. Con le foto nello script erano oltre 2000
const RIGA := 4000          # caratteri: oltre non e codice, sono dati, e vanno in un file loro
const SCRIPT_MAX := 200000  # byte, lo stesso discorso per il file intero
var bad := 0


func ok(s: String, v: bool) -> void:
	if not v: bad += 1
	print(("OK      " if v else "ERRORE  ") + s)


func _init() -> void: _run()


func _grossi(cartella: String) -> Array[String]:
	var out: Array[String] = []
	for d in DirAccess.get_directories_at(cartella): if not d.begins_with("."): out.append_array(_grossi(cartella.path_join(d)))
	for f in DirAccess.get_files_at(cartella):
		if f.get_extension() != "gd": continue
		var t := FileAccess.get_file_as_string(cartella.path_join(f))
		if t.length() > SCRIPT_MAX or Array(t.split("\n")).any(func(r: String) -> bool: return r.length() > RIGA): out.append(f)
	return out


func _run() -> void:
	await process_frame
	Impostazioni.percorso = "user://prova_impostazioni.cfg"; Mappa.file = "user://prova_blocchi.cfg"; Mappa.imposta_scelta("magazzino")
	var grossi := _grossi("res://"); ok("nessuno script pieno di dati %s" % [grossi], grossi.is_empty())
	var m := root.get_node("/root/Musica"); m.torna_menu(); await _aspetta_scena()
	var picco := OS.get_static_memory_peak_usage() / 1048576; ok("menu aperto con %d MB di picco" % picco, picco < MASSIMO)
	# si esce in momenti diversi, sempre con qualcosa a meta; le partite passano il turno da sole
	Engine.time_scale = 3.0; seed(11)
	for giro in 6:
		await _lascia_correre(0.3 + 0.35 * giro)
		match giro % 3:
			0: m.vai_partita(true)
			1: m.vai_coop(["A", "B"] as Array[String])
			2: m.vai_zombie()
		await _aspetta_scena(); var g: Node = current_scene; ok("partita %d cominciata" % (giro + 1), g != null and g.get("battle") != null)
		await _lascia_correre(1.0 + 0.4 * giro)
		if giro == 3: g._cambia_mappa(); await _aspetta_scena(); ok("cambio mappa a meta azione", current_scene != null and not is_instance_valid(g)); await _lascia_correre(1.0)
		m.torna_menu(); await _aspetta_scena()
	ok("sei partite lasciate a meta, il menu c'e", current_scene != null and current_scene.scene_file_path.ends_with("menu.tscn"))
	print("ERRORI %d" % bad); quit(bad)


## Il cambio di scena finisce qualche fotogramma dopo la richiesta.
func _aspetta_scena() -> void: for i in 6: await process_frame


func _lascia_correre(secondi: float) -> void:
	var fine := Time.get_ticks_msec() + int(secondi * 1000)
	while Time.get_ticks_msec() < fine:
		await process_frame
		var g := current_scene
		if g != null and g.get("battle") != null and not g.battle.is_over and not g.busy and g.battle.current_team == 0: g.end_turn()
