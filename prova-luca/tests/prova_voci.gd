extends SceneTree
## Gli operatori che parlano (audio/voci.gd): frasi, lingue, chi ha la precedenza, chi non si vede tace.
## Uso: godot --headless --path . -s tests/prova_voci.gd
var bad := 0


func ok(nome: String, cond: bool) -> void: bad += int(not cond); print("OK " if cond else "ERRORE ", nome)


## Prova finche il caso dice si.
func insisti(v: VociOperatori, evento: String, id: int, ruolo: int, mio := true) -> bool:
	for i in 80: if v.di(evento, id, ruolo, mio): return true
	return false


func _init() -> void:
	await process_frame
	var v: VociOperatori = root.get_node("AudioGioco").voci; v.scegli("it"); v.zitti()
	# ogni frase dell'elenco ha il suo campione, e ogni evento una regola
	var quante := {}; var mancano: Array[String] = []; var strani: Array[String] = []; var lunghe: Array[String] = []
	for l: String in Battute.ELENCO: for chi: String in Battute.ELENCO[l]: for e: String in Battute.ELENCO[l][chi]:
		if not VociOperatori.REGOLE.has(e): strani.append(e)
		for k in Battute.ELENCO[l][chi][e].size():
			var f := "%s%s_%s_%s_%d.ogg" % [VociOperatori.DIR, l, chi, e, k + 1]; quante[l] = quante.get(l, 0) + 1
			if not ResourceLoader.exists(f): mancano.append(f); continue
			var d: float = load(f).get_length(); if d < 0.35 or d > 4.2: lunghe.append("%s %.2f" % [f.get_file(), d])
	ok("frasi: %s, mancano %s" % [quante, mancano], mancano.is_empty() and quante.it >= 320 and quante.en >= 100)
	ok("eventi con una regola: %s" % [strani], strani.is_empty()); ok("durata giusta: %s" % [lunghe], lunghe.is_empty())
	# in italiano ogni ruolo sa dire tutto; in inglese a qualcuno manca qualcosa
	for l: String in ["it", "en"]: for r in SuoniArmi.NOMI:
		if r == Unit.Role.DOG: continue   # il cane robot non parla
		var senza: Array = (VociOperatori.REGOLE.keys() if l == "it" else ["scelto", "muove", "contatto", "giu", "ferito", "grave", "guardia", "granata", "ricarica", "inizio"]).filter(func(e: String) -> bool: return not Battute.ELENCO[l][SuoniArmi.NOMI[r]].has(e))
		if l == "it" or not senza.is_empty(): ok("%s %s: manca %s" % [l, SuoniArmi.NOMI[r], senza], senza.size() <= (0 if l == "it" else 2))
	# parla la voce del ruolo, nella lingua scelta
	ok("contatto", v.di("contatto", 0, Unit.Role.ASSAULT) and v.dette[-1].begins_with("it_assalto_contatto_")); ok("non lo ripete subito", not v.di("contatto", 1, Unit.Role.MEDIC))
	v.zitti(); v.dette.clear(); v.scegli("en"); ok("in inglese", v.di("contatto", 0, Unit.Role.HEAVY) and v.dette[-1].begins_with("en_pesante_contatto_"))
	v.scegli("no"); ok("mute", not v.di("giu", 0, Unit.Role.HEAVY) and not v.parla()); v.scegli("it"); ok("lingua sconosciuta: italiano", (func() -> bool: v.scegli("xx"); return v.lingua == "it").call())
	# precedenze: chi conta di piu interrompe, chi conta uguale aspetta, chi conta poco rinuncia
	v.zitti(); v.dette.clear(); insisti(v, "scelto", 0, Unit.Role.ENGINEER); ok("uno parla", v._voce.playing and v.dette.size() == 1)
	ok("un avviso lo interrompe", v.di("giu", 1, Unit.Role.SNIPER) and v.dette[-1].begins_with("it_cecchino_giu_"))
	ok("chi conta poco non lo copre", not insisti(v, "muove", 2, Unit.Role.MEDIC) and v.dette.size() == 2)
	ok("chi risponde aspetta il suo turno", insisti(v, "bravo", 3, Unit.Role.HEAVY) and v.dette.size() == 2 and not v._coda.is_empty())
	v._voce.stop(); v._voce.finished.emit(); for i in 60: v._process(1.0 / 60.0)
	ok("poi parla", v.dette.size() == 3 and v.dette[-1].begins_with("it_pesante_bravo_"))
	v.zitti(); v.dette.clear(); ok("con un'attesa parla dopo", v.di("vittoria", 0, Unit.Role.ASSAULT, true, 0.5) and v.dette.is_empty()); for i in 20: v._process(1.0 / 60.0)
	ok("non ancora", v.dette.is_empty()); for i in 20: v._process(1.0 / 60.0)
	ok("adesso si", v.dette.size() == 1)
	v.zitti(); v.di("ferito", 7, Unit.Role.HEAVY, false); if v.dette[-1].contains("ferito"): ok("gli avversari piu piano e piu gravi", v._voce.volume_db == VociOperatori.NEMICO and v._voce.pitch_scale < 0.98)
	# in partita: chi non si vede tace
	var p: Node3D = load("res://partita/partita_carriera.gd").new(); root.add_child(p); await process_frame; p.start(true); root.get_node("AudioGioco").narratore.zitto(); await process_frame; var nemico := -1
	for x: Pedina in p.pieces: if not x.visible: nemico = x.unit_id
	v.zitti(); v.dette.clear(); ok("un nemico nascosto non parla", nemico >= 0 and not p._parla("contatto", nemico) and v.dette.is_empty()); ok("uno dei miei si", p._parla("contatto", 0) and v.dette[-1].contains("_contatto_"))
	v.zitti(); p.pieces[0].hp = 1; p._lamenta(0, 1); ok("con una vita sola chiede aiuto", v.dette[-1].contains("_grave_"))
	# dopo un colpo parla quello giusto
	var chi := 0; for x: Pedina in p.pieces: if x.unit_id < 5 and ["colpito", "mancato", "sotto_tiro", "ferito"].all(func(e: String) -> bool: return not v.frasi(x.ruolo, e).is_empty()): chi = x.unit_id
	var suo: Pedina = p.pieces[nemico]; var mio: Pedina = p.pieces[chi]; suo.visible = true; mio.visible = true; mio.hp = 5; suo.hp = 5; suo.position.y = mio.position.y
	for c in [["preso il mio", true, nemico, chi, "ferito"], ["preso il suo", true, chi, nemico, "colpito"], ["sbaglia il mio", false, chi, nemico, "mancato"], ["sbaglia il suo", false, nemico, chi, "sotto_tiro"]]:
		var sentite := {}
		for i in 60: v.zitti(); v.dette.clear(); p._dopo_il_colpo({hit = c[1], unit = c[2], target = c[3], damage = 1}, p.pieces[c[2]], p.pieces[c[3]]); if not v.dette.is_empty(): sentite[v.dette[-1].split("_", true, 2)[2].rstrip("_0123456789")] = true
		ok("%s: %s" % [c[0], sentite.keys()], sentite.has(c[4]) and sentite.size() <= (2 if c[4] == "colpito" else 1))
	v.zitti(); v.dette.clear(); for i in 60: p._dopo_il_colpo({hit = false, unit = chi, target = nemico, damage = 0, sopprime = true}, mio, suo)
	ok("mentre copre non dice che ha sbagliato", v.dette.is_empty())
	p.queue_free(); await process_frame; v.zitti(); print("PROVA VOCI: ", "OK" if bad == 0 else "ERRORI %d" % bad); quit(bad)
