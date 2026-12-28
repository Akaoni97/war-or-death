extends SceneTree
## Verifica dell'intro militare di avvio prima del menu principale:
## - in headless non blocca i test (da_mostrare() == false)
## - avanza, resta opaca fino all'apertura a otturatore, poi si apre ed emette finita
## - saltandola con salta() si chiude subito (~0.32 s) ed emette finita
## Uso: godot --headless --path . -s res://tests/prova_intro.gd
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

	# 1. In headless non deve bloccare il menu.
	IntroAvvio.gia_vista = false
	ok("in headless l'intro si salta in automatico", not IntroAvvio.da_mostrare())

	# 2. Ciclo completo dell'intro: opaca fino all'otturatore (6.0 s), poi si apre ed emette finita (7.4 s).
	var intro1 := IntroAvvio.new()
	var chiusa1 := [false]
	intro1.finita.connect(func() -> void: chiusa1[0] = true)
	root.add_child(intro1); await _giri(2)
	ok("all'avvio l'intro e visibile e opaca", intro1.visible and intro1.opaca())
	ok("aprire l'intro segna gia_vista per la sessione", IntroAvvio.gia_vista)
	intro1._avanza(3.5)
	ok("durante il titolo l'intro e ancora opaca", intro1.opaca() and not chiusa1[0])
	intro1._avanza(2.9)
	ok("durante l'apertura a otturatore non e piu opaca", not intro1.opaca() and not chiusa1[0])
	intro1._avanza(1.2)
	ok("a fine durata emette finita e si nasconde", chiusa1[0] and not intro1.visible)
	await _giri(2)

	# 3. Salto rapido: salta() taglia in ~0.32 s ed emette finita.
	var intro2 := IntroAvvio.new()
	var chiusa2 := [false]
	intro2.finita.connect(func() -> void: chiusa2[0] = true)
	root.add_child(intro2); await _giri(2)
	intro2._avanza(0.5)
	intro2.salta()
	intro2._avanza(0.16)
	ok("dopo salta() inizia subito a sfumare", not intro2.opaca() and not chiusa2[0])
	intro2._avanza(0.20)
	ok("dopo ~0.32 s dal salto si chiude ed emette finita", chiusa2[0] and not intro2.visible)
	await _giri(2)

	# 4. Primo avvio: finche la lingua non e scelta l'intro aspetta e non si salta.
	var scelta := Lingua.scelta_fatta; Lingua.scelta_fatta = false
	var intro3 := IntroAvvio.new(); root.add_child(intro3); await _giri(5)
	var tasto := InputEventKey.new(); tasto.keycode = KEY_ENTER; tasto.pressed = true; intro3._input(tasto)
	ok("con la scelta della lingua davanti l'intro sta ferma", intro3._t == 0.0 and not intro3._saltata)
	Lingua.scelta_fatta = true; await _giri(5)
	ok("scelta la lingua, l'intro parte", intro3._t > 0.0)
	intro3._t = 0.1; intro3._input(tasto); ok("un doppio clic sulla lingua non la salta", not intro3._saltata)
	intro3._t = 0.5; intro3._input(tasto); ok("e adesso un tasto la salta", intro3._saltata)
	Lingua.scelta_fatta = scelta; intro3.queue_free(); await _giri(2)

	# 5. Le scritte nuove in inglese.
	Lingua.codice = "en"; Lingua._cache.clear()
	for c: Array in [["CANALE TATTICO 47.9 MHz", "TACTICAL CHANNEL 47.9 MHz"], ["SETTORE 04 // MAGAZZINO", "SECTOR 04 // WAREHOUSE"], ["SQUADRA: 5 OPERATORI ATTIVI", "SQUAD: 5 OPERATORS ACTIVE"], ["CONTATTO CONFERMATO", "CONTACT CONFIRMED"], ["STATO: SCANSIONE", "STATUS: SCANNING"], ["STATO: ALLERTA", "STATUS: ALERT"]]:
		ok("inglese: " + c[1], Lingua.t(c[0]) == c[1] and Lingua.t("> " + c[1]) == "> " + c[1])
	Lingua.codice = "it"; Lingua._cache.clear()

	print("PROVA INTRO: %d ok, %d no" % [bene, male])
	quit(1 if male > 0 else 0)
