extends SceneTree
## Apertura SCEGLI LA SQUADRA: non deve inchiodarsi (bug Nicholas 28/12/2026,
## foto Difendi o Muori). Le placche operatore in cache devono sostituire il
## disegno diretto da migliaia di tratti, il 3D del menu dietro deve spegnersi
## e il diorama squadra non deve ridisegnarsi a ogni fotogramma.

var bad := 0

func ok(n: String, v: bool) -> void:
	print("OK      " if v else "ERRORE  ", n)
	if not v: bad += 1

func _init() -> void: _run()

func _run() -> void:
	await process_frame
	Libreria.file = "user://prova_squadra_apertura.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Libreria.file))
	var menu: Node = load("res://interfaccia/menu.tscn").instantiate()
	root.add_child(menu)
	await process_frame
	await process_frame
	var s: SelezioneSquadra = menu.squadra
	for modo in [["DIFENDI O MUORI  ·  Avamposto", true], ["SOPRAVVIVENZA ZOMBIE  ·  Supermercato", false], ["DEATHMATCH", true]]:
		var t0 := Time.get_ticks_msec()
		s.apri(modo[0], modo[1])
		var sincrono := Time.get_ticks_msec() - t0
		for i in 12: await process_frame
		var pronte := 0
		for chiave in Stile._placche:
			if Stile._placche[chiave].pronta: pronte += 1
		print("PROFILO ", modo[0], " apri ms=", sincrono, " placche pronte=", pronte, "/", Stile._placche.size(),
			" draw=", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		ok(modo[0] + ": aperta, piena, pronta", s.visible and s.piena() and not s.inizia.disabled)
		ok(modo[0] + ": apertura sincrona sotto 2 secondi", sincrono < 2000)
		ok(modo[0] + ": placche in cache pronte", pronte >= Libreria.ELENCO.size())
		ok(modo[0] + ": 3D menu spento e diorama non sempre acceso", root.disable_3d and not menu.vivo.visible
			and s._scena.render_target_update_mode != SubViewport.UPDATE_ALWAYS
			and s._scena.msaa_3d == Viewport.MSAA_DISABLED)
		s.btn_indietro.pressed.emit()
		await process_frame
		await process_frame
		ok(modo[0] + ": INDIETRO chiude e riaccende il menu", not s.visible and not root.disable_3d
			and s._scena.render_target_update_mode == SubViewport.UPDATE_DISABLED)
	# la pagina risponde: tolgo e rimetto un operatore
	s.apri("DIFENDI O MUORI  ·  Avamposto")
	for i in 6: await process_frame
	var prima: Array = s.squadra.duplicate()
	s.posti[0].pressed.emit()
	await process_frame
	ok("click posto: esce", s.squadra[0] == -1 and s.inizia.disabled)
	s.griglia[0].pressed.emit()
	await process_frame
	ok("click roster: rientra", s.squadra[0] == Libreria.ELENCO[0].ruolo)
	s.squadra = prima
	s._mostra(-1)
	await process_frame
	ok("squadra ripristinata", s.piena() and not s.inizia.disabled)
	s.btn_indietro.pressed.emit()
	await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Libreria.file))
	print("ERRORI ", bad)
	quit(bad)
