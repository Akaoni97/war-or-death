extends SceneTree
## UN PACCHETTO nella scena vera: si legge la storia, si parte dal Supermercato, si finisce, si compra al mercato, si arriva al Presidio e poi alla Casa con la propria roba; si smette e si riprende; chi perde ricomincia da capo. E le due mappe rispettano il limite delle luci.
var g: Node; var bad := 0
func ok(n: String, v: bool) -> void:
	print("OK      " if v else "ERRORE  ", n)
	if not v: bad += 1
func _init() -> void: _run()


func _apri() -> void:
	if g != null: g.queue_free(); await process_frame
	g = load("res://partita/partita_campagna.tscn").instantiate(); g.file = "user://prova_campagna_scena.cfg"; root.add_child(g)
	for i in 3: await process_frame
	seed(7); g.start(true); if g.regole != null and g.regole.visible: g._letto()
	Engine.time_scale = 12.0; for i in 5: await process_frame


func _fermo() -> void:
	var t := Time.get_ticks_msec()
	while g.busy and not g.battle.is_over and Time.get_ticks_msec() - t < 20000: await process_frame


func _run() -> void:
	await process_frame; Presa.spenta = true; Mappa.file = "user://prova_mappa_campagna.cfg"; Impostazioni.percorso = "user://prova_impostazioni_campagna.cfg"; Campagna.FILE = "user://prova_viaggio_scena.cfg"
	for f in [Mappa.file, Campagna.FILE]: DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	Campagna.corrente = {}; ok("senza un viaggio non c'e niente da riprendere", not CampiZombie.elenco().any(func(c: Dictionary) -> bool: return c.id == "ripresa"))
	CampiZombie.imposta("via_di_casa"); ok("scelto il pacchetto, resta scelto", CampiZombie.in_campagna() and CampiZombie.pacchetto() == "via_di_casa"); CampiZombie.imposta("presidio"); ok("dopo una notte online si riparte dal pacchetto", CampiZombie.pacchetto() == "via_di_casa"); CampiZombie.imposta("via_di_casa")
	await _apri(); var b: BattagliaCampagna = g.battle
	ok("prima la storia, sopra a tutto", g.storia.is_visible_in_tree() and g.storia.testo.text == Campagna.tappa(b.viaggio).storia and g.storia.get_parent().layer > g.ui.layer)
	var spazio := InputEventKey.new(); spazio.keycode = KEY_SPACE; spazio.pressed = true; var round_ := b.round_number; Input.parse_input_event(spazio); for i in 3: await process_frame
	ok("Spazio la chiude e non passa il turno", not g.storia.visible and b.current_team == 0 and b.round_number == round_)
	ok("si contano le ondate, non i round", g.round_max == 0)
	ok("si parte dal Supermercato, in cinque, per cinque ondate", g.map is MappaSupermercatoZombie and b.living(0).size() == 5 and b.quante_orde() == 5)
	ok("in salotto si cammina sul legno", MappaCampagna.passi(MappaCasa.PIANTA, Vector3(8.5, 0, 9.5)) == "legno" and MappaCampagna.passi(MappaStrada.PIANTA, Vector3(8.5, 0, 7.5)) == "asfalto")
	# giocano da soli finche entra un'orda
	var io := CpuSuperstite.new(); var k := 0
	while b.living(1).is_empty() and k < 60 and not b.is_over:
		k += 1; await _fermo(); if b.current_team == 0: await g._act(io.choose(b))
		else: await process_frame
	ok("arriva la prima orda", not b.living(1).is_empty() and b.living(1).all(func(z: Unit) -> bool: return g.pieces.size() > z.id))
	await _vinta(b); ok("a mappa finita si va al mercato e il viaggio e salvato", Campagna.corrente.get("al_mercato", false) and Campagna.lasciato().squadra[0].soldi == 90 and Campagna.lasciato().squadra[0].morti == 5)
	var vai: Array = g.cover_box.find_children("*", "Button", true, false).filter(func(n: Button) -> bool: return n.text == "Al mercato" and not n.is_queued_for_deletion()); ok("c'e il tasto del mercato", vai.size() == 1)
	if vai.size() == 1: vai[0].pressed.emit()
	await process_frame; _mercato(g.mercato)
	ok("chi e caduto torna, ma senza niente", Campagna.corrente.squadra[3].caduto and Campagna.corrente.squadra[3].get("armi", []).is_empty())
	# si smette qui, e un altro giorno si riprende dal mercato
	Campagna.salva(Campagna.corrente); ok("nel menu compare RIPRENDI", CampiZombie.elenco().any(func(c: Dictionary) -> bool: return c.id == "ripresa"))
	Campagna.corrente = Campagna.lasciato(); await _apri(); ok("ripresa: si riapre il mercato", g.mercato.visible and g.battle == null)
	Campagna.avanti(Campagna.corrente); await _apri(); b = g.battle; var primo := b.units[0] as UnitaCarte
	ok("poi il Presidio, con la vita e i potenziamenti comprati", g.map is MappaPresidio and b.living(0).all(func(u: Unit) -> bool: return MappaPresidio.COLLINA.has_point(u.cell)) and primo.doti.has("mira") and primo.max_hp == UnitaCarte.VITA[primo.role] + 2 and b.living(0).size() == 5)
	ok("si entra e si esce da dove dice la mappa", b._via == MappaPresidio.USCITA and b.ingressi().all(func(c: Vector2i) -> bool: return MappaPresidio.INGRESSI.any(func(l: Array) -> bool: return c in l)))
	Campagna.avanti(Campagna.corrente); await _apri(); b = g.battle
	ok("in fondo la Casa di campagna, coi suoni suoi", g.map is MappaCasa and root.get_node("AudioGioco").mappa == "casa" and Campagna.ultima(b.viaggio)); _luci("Casa"); ok("l'atmosfera c'e e si spegne", get_nodes_in_group("atmosfera").any(func(n: Node) -> bool: return n is AmbienteCampagna))
	await _fermo(); for u in b.living(0): u.hp = 0
	b.is_over = true; b.winner = 1; g._finish(); for i in 5: await process_frame
	ok("chi perde ricomincia da capo", Campagna.lasciato().is_empty() and Campagna.corrente.is_empty())
	_inglese(); for f in [Mappa.file, Campagna.FILE]: DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	print("ERRORI: ", bad); quit(1 if bad else 0)


## Finita la quinta ondata: fuori in quattro, il quarto e caduto.
func _vinta(b: BattagliaCampagna) -> void:
	await _fermo(); for i in 5: b.soldi[i] = 90; b.morti[i] = 5
	b.pulite = 5; b.ondata = 5
	for i in 5:
		if i != 3 and i not in b.salvi: b.salvi.append(i); b._vita_fuori[i] = 3
		b.units[i].hp = 0
	b.is_over = true; b.winner = 0; g._finish(); for i in 5: await process_frame


func _mercato(m: Mercato) -> void:
	ok("il mercato e aperto, davanti a tutto", m.visible and m.is_visible_in_tree() and m.get_parent().layer > g.ui.layer)
	m.chi = 0; m._compra("mira"); m._compra("vita"); var v := Campagna.corrente
	ok("si compra e si paga", v.squadra[0].doti.has("mira") and v.squadra[0].doti.has("vita") and v.squadra[0].soldi == 90 - Campagna.DOTI.mira.costo - Campagna.DOTI.vita.costo)
	var prima: int = v.squadra[0].soldi; m._compra("azione"); ok("due carte forti allo stesso no, e si legge perche", v.squadra[0].soldi == prima and m.detto != "")
	for i in [1, 2, 4]: m.chi = i; m._compra("mira")
	ok("tre carte forti in tutto: il quarto resta fuori, coi soldi in tasca", v.squadra[2].doti.has("mira") and not v.squadra[4].doti.has("mira") and v.squadra[4].soldi == 90); m._compra("scudo"); ok("ma il giubbotto lo compra", v.squadra[4].scudo == 2)


## Ogni oggetto prende al massimo 8 luci: oltre, Godot ne spegne qualcuna a caso.
func _luci(quale: String) -> void:
	var troppe := []
	for n: GeometryInstance3D in g.map.find_children("*", "GeometryInstance3D", true, false):
		var s: AABB = n.global_transform * n.get_aabb(); var q := 0
		for l: OmniLight3D in g.find_children("*", "OmniLight3D", true, false):
			if l.visible and l.light_energy > 0.0 and l.global_position.distance_to(l.global_position.clamp(s.position, s.end)) < l.omni_range: q += 1
		if q > 8 and s.end.y > 0.05: troppe.append([n.name, q])
	ok("%s: nessun pezzo prende piu di 8 lampade %s" % [quale, troppe.slice(0, 4)], troppe.is_empty())


func _inglese() -> void:
	Lingua.codice = "en"; Lingua._cache.clear()
	for t in ["MERCATO", "CHI COMPRA", "SI PARTE", "mappa 2 di 3", "Ondata pulita: +3 soldi a testa", "Al mercato", "tre mappe, quindici ondate", "CARTE FORTI", "SI ENTRA", Campagna.BLOCCHI[0].nome, Campagna.BLOCCHI[0].desc, Campagna.BLOCCHI[0].fine] + Campagna.BLOCCHI[0].tappe.map(func(q: Dictionary) -> String: return q.storia) + Campagna.BLOCCHI[0].tappe.map(func(q: Dictionary) -> String: return q.dice): ok("in inglese: " + t, Lingua.t(t) != t)
	Lingua.codice = "it"; Lingua._cache.clear()
