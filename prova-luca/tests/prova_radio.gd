extends SceneTree
## Radio del menu in 3D: tasti veri sotto i pulsanti, manopole, levetta, microfono e sintonia che cambia la scena dietro.
## Uso: godot --headless --path . -s res://tests/prova_radio.gd

const OPZIONI := "user://opzioni.cfg"
var errori := 0


func ok(nome: String, cond: bool) -> void:
	if not cond: errori += 1
	print("OK   " if cond else "ERRORE ", nome)


func _init() -> void:
	await process_frame
	var prima := FileAccess.get_file_as_bytes(OPZIONI) if FileAccess.file_exists(OPZIONI) else PackedByteArray()   # le opzioni di chi prova si rimettono alla fine
	var musica: Node = root.get_node("Musica"); var audio: Node = root.get_node("AudioGioco")
	var menu: Node = load("res://interfaccia/menu.tscn").instantiate(); root.add_child(menu)
	for i in 4: await process_frame
	var r: RadioMenu = menu.radio
	ok("sette tasti coi loro nomi", r.placche.map(func(b: Button) -> String: return b.text) == ["DeathMatch", "Sopravvivenza zombie", "Cooperativa", "Come si gioca", "Opzioni", "Crediti", "Esci"])
	for misura in [Vector2i(1600, 900), Vector2i(1280, 720), Vector2i(1920, 1200), Vector2i(2560, 1080)]:
		root.size = misura; for i in 3: await process_frame
		var dentro := true; var sopra := -1.0; var tutto := r.get_global_rect()
		for b in r.placche: var q := b.get_global_rect(); dentro = dentro and tutto.encloses(q) and q.position.y >= sopra - 2.0 and q.size.y > 24.0; sopra = q.end.y
		for k: String in r.zone: dentro = dentro and tutto.grow(2.0).encloses((r.zone[k] as Control).get_global_rect())
		ok("pulsanti sopra i tasti a %s" % misura, dentro)
	for i in 7: r.placche[i].grab_focus(); await process_frame; if r.scelto() != i: ok("tasto scelto %d" % i, false)
	await create_timer(0.4).timeout; ok("la spia del tasto scelto si accende", r._tasti[6].fuoco > 0.8 and r._tasti[0].fuoco < 0.2)
	musica.set_volume(0.5); r.ruota("musica", 0.2); ok("manopola MUSICA", absf(musica.volume - 0.7) < 0.03)
	audio.set_volume(0.5); r.ruota("effetti", -0.2); ok("manopola EFFETTI", absf(audio.volume - 0.3) < 0.03)
	musica.set_muto(false); r.leva(); var spenta: bool = musica.muto; r.leva(); ok("levetta spegne e riaccende la musica", spenta and not musica.muto)
	r.chiama(); await process_frame; ok("microfono", r._mostra >= 0.0)
	var canali := []; r.sintonizzata.connect(func(c: int) -> void: canali.append(c)); r._canale = 0; r.freq = RadioMenu.CANALI[0]
	for i in 200: r.ruota("sintonia", 0.04); if not canali.is_empty(): break
	await process_frame; ok("la sintonia trova un altro canale", canali.size() == 1 and canali[0] != 0)
	ok("i canali sono le scene del menu", RadioMenu.CANALI.size() == menu.vivo.scene.SCENE.size() and RadioMenu.NOMI.size() == RadioMenu.CANALI.size())
	var scene: Node = menu.vivo.scene; var voluta: int = (scene.scena + 2) % 4; scene.chiedi(voluta); var t := Time.get_ticks_msec()
	while scene.scena != voluta and Time.get_ticks_msec() - t < 15000: await process_frame
	ok("la scena dietro cambia (%.1f s)" % ((Time.get_ticks_msec() - t) / 1000.0), scene.scena == voluta)
	menu._apri_selezione("deathmatch"); ok("con la scelta mappa la radio si nasconde", not r.visible); menu.selezione._indietro(); ok("e poi torna", r.visible)
	menu.queue_free(); await process_frame
	if prima.is_empty(): DirAccess.remove_absolute(ProjectSettings.globalize_path(OPZIONI))
	else: FileAccess.open(OPZIONI, FileAccess.WRITE).store_buffer(prima)
	print("VERIFICA RADIO OK" if errori == 0 else "RADIO: %d errori" % errori); quit(0 if errori == 0 else 1)
