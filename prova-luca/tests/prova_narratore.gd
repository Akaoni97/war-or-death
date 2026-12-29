extends SceneTree
## Il narratore (audio/narratore.gd): ogni frase c'e nelle due lingue, dice la modalita giusta, gli operatori lo aspettano, si spegne.
## Uso: godot --headless --path . -s tests/prova_narratore.gd
var bad := 0


func ok(nome: String, cond: bool) -> void: bad += int(not cond); print("OK " if cond else "ERRORE ", nome)


func _init() -> void:
	await process_frame
	var ag := root.get_node("AudioGioco"); var n: Narratore = ag.narratore; var v: VociOperatori = ag.voci; var era := Lingua.codice; Lingua.codice = "it"; Narratore.attivo = true
	var male: Array[String] = []
	for l in ["it", "en"]: for f: String in Narratore.FRASI:
		var p := "%s%s_%s.ogg" % [Narratore.DIR, l, f]; var d: float = load(p).get_length() if ResourceLoader.exists(p) else 0.0
		if d < 0.8 or d > 4.5: male.append("%s_%s %.1f" % [l, f, d])
	ok("ogni frase ha la sua voce, in italiano e in inglese: %s" % [male], male.is_empty()); ok("una frase per ogni orda", Ondate.QUANTE == Narratore.ORDE + 1)
	# ogni modalita dice il suo nome. Il Bottino tace: la sua frase non e ancora registrata
	for c in [["partita", "deathmatch"], ["partita_coop", "deathmatch"], ["partita_zombie", "zombie"], ["partita_difendi", "difendi"], ["partita_incursione", "incursione"], ["partita_estrazione", "estrazione"], ["partita_banca", ""]]:
		var g: Node3D = load("res://partita/%s.tscn" % c[0]).instantiate(); root.add_child(g); n.zitto(); n.dette.clear(); g.start(true); for i in 8: n._process(0.1)
		ok("%s: %s" % [c[0], n.dette], n.dette == Array([c[1]] if c[1] != "" else [], TYPE_STRING, "", null)); g.queue_free(); await process_frame
	# mentre parla, gli operatori aspettano; poi parlano
	n.zitto(); v.scegli("it"); v.zitti(); v.dette.clear(); n.di("zombie", 0.3); ok("prima di parlare tiene gia il posto", n.parla())
	ok("un avviso si mette in coda", v.di("giu", 0, Unit.Role.HEAVY) and v.dette.is_empty()); for i in 200: v._process(1.0 / 60.0)
	ok("aspetta anche tre secondi", v.dette.is_empty()); n.zitto(); for i in 30: v._process(1.0 / 60.0)
	ok("poi tocca all'operatore", v.dette.size() == 1)
	n.dette.clear(); n.orda(3, false); n.di("vittoria"); for i in 20: n._process(0.1)
	ok("la vittoria cancella l'orda che stava per dire", n.dette == Array(["vittoria"], TYPE_STRING, "", null))
	n.dette.clear(); n.orda(4, false); for i in 5: n._process(0.1)
	n.orda(10, true); for i in 5: n._process(0.1)
	ok("orda 4, poi l'ultima", n.dette == Array(["orda_4", "ultima"], TYPE_STRING, "", null))
	Lingua.codice = "en"; n.di("vittoria"); ok("in inglese", n._voce.stream.resource_path.ends_with("en_vittoria.ogg")); Lingua.codice = "it"
	# spento tace, e gli operatori non lo aspettano
	n.zitto(); n.dette.clear(); Narratore.scegli(false); ok("spento tace", not n.di("zombie") and not n.parla() and n.dette.is_empty()); Narratore.scegli(true)
	# in partita: l'ultimo dei miei
	var p: Node3D = load("res://partita/partita.tscn").instantiate(); p.map = Mappa.new(); root.add_child(p); p.start(true); n.zitto(); n.dette.clear()
	for i in [0, 1, 2]: p.battle.units[i].hp = 0
	p._commenta(2); for i in 6: n._process(0.1)
	ok("in due non dice niente", n.dette.is_empty()); p.battle.units[3].hp = 0; p._commenta(3); for i in 6: n._process(0.1)
	ok("ne resta uno: %s" % [n.dette], n.dette == Array(["ultimo"], TYPE_STRING, "", null))
	n.dette.clear(); p._annuncia_fine(2); for i in 7: n._process(0.1)
	ok("sconfitta", n.dette == Array(["sconfitta"], TYPE_STRING, "", null))
	Lingua.codice = era; p.queue_free(); await process_frame; n.zitto(); v.zitti(); print("PROVA NARRATORE: ", "OK" if bad == 0 else "ERRORI %d" % bad); quit(bad)
