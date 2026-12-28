extends SceneTree
## La pagina NOVITA: legge VERSIONI.md, segna quelle non lette, cerca, mostra la foto giusta, e il diario finisce davvero nel gioco pubblicato.
var bad := 0
func ok(n: String, v: bool) -> void:
	print("OK      " if v else "ERRORE  ", n)
	if not v: bad += 1
func _init() -> void: _tutte.call_deferred()


func _tutte() -> void:
	Novita.percorso = "user://prova_novita.cfg"; DirAccess.remove_absolute(Novita.percorso); await process_frame
	var l := Novita.leggi("# Versioni\nintro\n\n## v0.03 - 02/01/2026 - la banca - e altro\n- **Uno**: due.\n\nriga\n## v0.02 - 01/01/2026 - bozza\n- tre [x] `file`\n")
	ok("divide il diario", l.size() == 2 and l[0].v == "v0.03" and l[0].giorno == "02/01/2026" and l[0].titolo == "La banca - e altro" and l[0].testo.ends_with("riga"))
	var v := Novita.vesti(l[0].testo + "\n" + l[1].testo, Color.RED); ok("toglie i segni del diario", not "**" in v and not "`" in v and "[color=#ff0000]Uno[/color]" in v and "[lb]x]" in v and not "\n\n" in v)
	var t := Novita.tutte(); ok("il diario vero c'e tutto", t.size() > 160 and t[-1].v == "v0.01"); ok("la prima e la versione del gioco", t[0].v == Carte.VERSIONE)
	ok("ogni versione ha giorno, titolo e testo", t.all(func(d: Dictionary) -> bool: return d.giorno.length() == 10 and d.titolo != "" and d.testo != ""))
	ok("ogni foto c'e", t.all(func(d: Dictionary) -> bool: return Novita.foto(d) == "" or ResourceLoader.exists(Novita.foto(d)))); var con := t.filter(func(d: Dictionary) -> bool: return Novita.foto(d) != "").size(); print("        versioni con foto: ", con)
	ok("la prima volta e nuova solo l'ultima", Novita.nuove() == [t[0].v])
	var f := ConfigFile.new(); f.set_value("novita", "letta", t[3].v); f.save(Novita.percorso); ok("poi quelle uscite dopo l'ultima letta", Novita.nuove() == [t[0].v, t[1].v, t[2].v])
	var targa := TargaNovita.new(); root.add_child(targa); ok("la targa lo dice", targa._nuove)
	var n := Novita.new(); root.add_child(n); await process_frame; n.apri(); await process_frame; targa.aggiorna()
	ok("si apre sull'ultima, con la sua foto se ce l'ha", (n._foto != null) == (Novita.foto(t[0]) != "") and n.visible and n.scelta.v == t[0].v and n.righe.size() == t.size() and n.testo.text != ""); ok("mentre leggi il segno resta, sulla targa no", n._nuove.size() == 3 and not targa._nuove and Novita.nuove().is_empty())
	n.righe[5].pressed.emit(); ok("un clic cambia versione", n.scelta.v == t[5].v)
	n.cerca.text = "BANCA"; n.cerca.text_changed.emit("BANCA"); ok("cerca nel titolo e nel testo", n.righe.size() > 2 and n.righe.size() < t.size() and n.righe.all(func(b: Button) -> bool: var d: Dictionary = b.get_meta("d"); return "banca" in (d.titolo + d.testo).to_lower()))
	n.cerca.text = "zzzz"; n.cerca.text_changed.emit("zzzz"); await process_frame; ok("se non trova niente non si rompe", n.righe.is_empty() and n.scelta.is_empty())
	var e := InputEventKey.new(); e.keycode = KEY_ESCAPE; e.pressed = true; n._input(e); ok("Esc chiude", not n.visible)
	f = ConfigFile.new(); f.load("res://export_presets.cfg"); ok("il diario entra nel gioco pubblicato", "VERSIONI.md" in str(f.get_value("preset.0", "include_filter")))
	targa.free(); n.free(); DirAccess.remove_absolute(Novita.percorso); print("Errori: %d" % bad); quit(1 if bad > 0 else 0)
