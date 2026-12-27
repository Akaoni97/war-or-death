extends SceneTree
## FPS del menu: il diorama 3D dietro si spegne quando una schermata piena lo
## copre (scelta mappa, avversario, squadra, nomi, giocatori, stanza, impostazioni)
## e si riaccende quando si torna al menu. Spento non avanza e non si disegna.
## Uso: godot --headless --path . -s res://tests/prova_fps_menu.gd
var bene := 0
var male := 0


func ok(t: String, si: bool) -> void:
	if si: bene += 1
	else: male += 1; push_error("NO: " + t)
	print("  ok  " if si else "  NO  ", t)


func _init() -> void: _run()


func _giri(n: int) -> void: for i in n: await process_frame


func _run() -> void:
	await process_frame
	var menu: Node = load("res://interfaccia/menu.tscn").instantiate(); root.add_child(menu); await _giri(4)
	var vivo: MenuVivo = menu.vivo; var radio: RadioMenu = menu.radio
	ok("al menu il diorama e la radio sono accesi", radio.visible and vivo.visible)
	var t0 := vivo._t; await _giri(4)
	ok("al menu il diorama avanza", vivo._t > t0)

	# 1. Scelta mappa: schermata piena, la radio si nasconde e il diorama si spegne.
	menu._apri_selezione("deathmatch"); await _giri(4)
	ok("con la scelta mappa la radio sparisce", menu.selezione.visible and not radio.visible)
	ok("con la scelta mappa il diorama si spegne", not vivo.visible)
	var fermo := vivo._t; await create_timer(0.2).timeout; await _giri(2)
	ok("spento il diorama non avanza", not vivo.visible and is_equal_approx(vivo._t, fermo))

	# 2. Scelta avversario: la radio torna visibile ma la schermata la copre lo stesso.
	menu.selezione.visible = false; menu.selezione.scelta.emit("magazzino"); await _giri(4)
	ok("con l'avversario la schermata e aperta", menu.avversario.visible)
	ok("con l'avversario il diorama resta spento anche se la radio e accesa", not vivo.visible)

	# 3. Scelta squadra: e' la schermata piu pesante, ha gia il suo Magazzino 3D.
	menu._apri_squadra("DEATHMATCH  ·  tu contro il computer", true); await _giri(4)
	ok("con la scelta squadra la schermata e aperta", menu.squadra.visible)
	ok("con la scelta squadra il diorama e spento", not vivo.visible)
	fermo = vivo._t; await create_timer(0.2).timeout; await _giri(2)
	ok("in scelta squadra il diorama non avanza", is_equal_approx(vivo._t, fermo))

	# 4. Indietro dalla squadra: si torna all'avversario, il diorama resta spento.
	menu.squadra._indietro(); await _giri(4)
	ok("indietro dalla squadra si torna all'avversario", menu.avversario.visible and not menu.squadra.visible)
	ok("dall'avversario il diorama resta spento", not vivo.visible)

	# 5. Indietro dall'avversario: si torna alla mappa, ancora spento.
	menu.avversario._indietro(); await _giri(4)
	ok("indietro dall'avversario si torna alla mappa", menu.selezione.visible and not menu.avversario.visible)
	ok("sulla mappa il diorama resta spento", not vivo.visible)

	# 6. Indietro dalla mappa: si torna al menu, il diorama si riaccende e riparte.
	menu.selezione._indietro(); await _giri(4)
	ok("indietro dalla mappa si torna al menu", not menu.selezione.visible and radio.visible)
	ok("tornati al menu il diorama si riaccende", vivo.visible)
	t0 = vivo._t; await create_timer(0.12).timeout; await _giri(2)
	ok("tornati al menu il diorama riavanza", vivo._t > t0)

	# 6. Impostazioni: schermata piena e opaca, il diorama si spegne e si riaccende.
	menu.impostazioni.apri(); await _giri(4)
	ok("con le impostazioni aperte il diorama si spegne", menu.impostazioni.visible and not vivo.visible)
	menu.impostazioni.visible = false; await _giri(4)
	ok("chiuse le impostazioni il diorama si riaccende", not menu.impostazioni.visible and vivo.visible)

	# 7. Le due micro-guardie: esposizione e luce d'ambiente si riscrivono solo se cambiano.
	menu.panel.visible = false
	await create_timer(1.0).timeout   # lascia finire la dissolvenza iniziale della scena
	vivo.scene.oscuro = 0.42; await _giri(3)
	ok("se il buio cambia l'esposizione del diorama si aggiorna", is_equal_approx(vivo._aria.tonemap_exposure, lerpf(MenuVivo.ACCESO, MenuVivo.SPENTO, 0.42)))
	vivo.scene.oscuro = 1.0; await _giri(3)
	ok("se la stanza si abbassa la luce d'ambiente della radio si aggiorna", is_equal_approx(radio._aria.ambient_light_energy, 0.55 * 0.6))
	vivo.scene.oscuro = 0.0; await _giri(3)
	ok("tornata la scena accesa la luce d'ambiente torna su", is_equal_approx(radio._aria.ambient_light_energy, 0.55))

	# 8. Un diorama da solo, senza radio vicina (per esempio in una prova), resta acceso.
	var solo := MenuVivo.new(); root.add_child(solo); await _giri(4)
	t0 = solo._t; await _giri(3)
	ok("senza radio il diorama resta acceso e avanza", solo.visible and solo._t > t0)
	solo.queue_free(); await _giri(2)

	print("PROVA FPS MENU: %d ok, %d no" % [bene, male])
	menu.queue_free(); await _giri(2)
	quit(1 if male > 0 else 0)
