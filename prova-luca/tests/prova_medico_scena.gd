extends "res://tests/prova_operatori_scena.gd"
## Il kit del Medico tattico in una partita vera: tasto T, cura a inizio turno, interruzione, e chi non lo vede. Argomento facoltativo: cartella per le immagini.
const TAT := 0
const ASS := 1
func kit() -> KitCampo: return g.pieces[TAT].kit


func _run() -> void:
	var a := OS.get_cmdline_user_args(); if not a.is_empty(): out = a[0]; DirAccess.make_dir_recursive_absolute(out)
	Engine.time_scale = 4.0 if out == "" else 1.0
	Carriera.attiva = false; Sorteggio.attivo = false; Mappa.file = "user://prova_med_mappa.cfg"; Libreria.file = "user://prova_med.cfg"; load("res://partita/partita_tattica.gd").file = "user://prova_med_b.cfg"
	var R := Unit.Role; Libreria.blu = [R.FIELD_MEDIC, R.ASSAULT, R.RESCUER, R.MEDIC, R.HEAVY]; Mappa.imposta_scelta("supermercato")
	g = load("res://partita/partita.tscn").instantiate(); root.add_child(g); await process_frame; g.start(false); await process_frame; var o := campo(); ok("c'e uno spazio aperto", o.x >= 0)
	await prepara({TAT: o + Vector2i(1, 1), ASS: o + Vector2i(2, 1), 2: o + Vector2i(4, 2), 3: o + Vector2i(4, 0)}); un(ASS).hp = 3; g.pieces[ASS].hp = 3
	g._select(TAT); g._refresh(); await guarda(o + Vector2i(1, 1)); await snap("1_prima"); ok("in piedi non c'e nessun kit", not kit().aperto() and not g.soccorso_btn.disabled)
	await g._premi_soccorso(); ok("T: in ginocchio, kit a terra", kit().aperto() and g.pieces[TAT].in_ginocchio and not g.pieces[TAT]._dorso.visible and un(TAT).ap == 1); await snap("2_aperto")
	b().apply({type = "end_turn"}); var ev := b().apply({type = "end_turn"}); g.busy = true; await g._play(ev); g.busy = false; g._refresh()
	ok("a inizio turno cura, e il kit resta aperto", un(ASS).hp == 4 and g.pieces[ASS].hp == 4 and kit().aperto()); await snap("3_cura")
	g._select(TAT); await g._premi_soccorso(); for i in 40: await process_frame
	ok("T di nuovo: in piedi, cassetta sulla schiena", not g.pieces[TAT].in_ginocchio and not kit().aperto() and g.pieces[TAT]._dorso.visible); await snap("4_in_piedi")
	un(TAT).ap = 2; g._select(TAT); await g._premi_soccorso(); ev = b()._esplode(un(TAT).cell + Vector2i(0, 1)); un(ASS).ap = 2; ev.append_array(b().apply({type = "look", unit = ASS})); g.busy = true; await g._play(ev); g.busy = false; for i in 40: await process_frame
	ok("uno scoppio: cura interrotta, kit via", not kit().aperto() and not b().in_soccorso(un(TAT)))
	print("--- ", "TUTTO OK" if bad == 0 else "%d ERRORI" % bad); quit(bad)
