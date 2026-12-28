extends SceneTree
## PRESIDIO nella scena vera: si sceglie, si gioca, si sale sulla passerella, si esce dalla metropolitana. Scelto il Supermercato, tutto come prima.
var g: Node; var bad := 0
func ok(n: String, v: bool) -> void:
	print("OK      " if v else "ERRORE  ", n)
	if not v: bad += 1
func _init() -> void: _run()


func _apri() -> void:
	g = load("res://partita/partita_zombie.tscn").instantiate(); g.file = "user://prova_presidio_scena.cfg"; DirAccess.remove_absolute(ProjectSettings.globalize_path(g.file)); root.add_child(g)
	for i in 3: await process_frame
	seed(7); g.start(true); if g.regole.visible: g._letto()
	Engine.time_scale = 12.0; for i in 5: await process_frame


func _fermo() -> void: while g.busy and not g.battle.is_over: await process_frame


func _run() -> void:
	await process_frame
	Mappa.file = "user://prova_mappa_presidio.cfg"; Impostazioni.percorso = "user://prova_impostazioni_presidio.cfg"; DirAccess.remove_absolute(ProjectSettings.globalize_path(Mappa.file))
	ok("senza scegliere c'e il Supermercato di sempre", CampiZombie.scelto() == "supermercato"); CampiZombie.imposta("nonesiste"); ok("una mappa che non esiste non si salva", CampiZombie.scelto() == "supermercato")
	await _apri(); ok("Supermercato: mappa e regole di sempre", g.map is MappaSupermercatoZombie and g.battle is BattagliaMana and not g.battle is BattagliaPresidio); g.queue_free(); await process_frame
	await _menu()
	ok("scelto il Presidio resta scelto, e la mappa del DeathMatch non cambia", CampiZombie.scelto() == "presidio" and Mappa.scelta() == "magazzino")
	await _apri(); var b: BattagliaMana = g.battle
	ok("al Presidio con le sue regole", g.map is MappaPresidio and b is BattagliaPresidio and g.cpu is CpuOndate and get_nodes_in_group("atmosfera").any(func(n: Node) -> bool: return n is AmbientePresidio))
	ok("i suoni sono i suoi", not root.has_node("AudioGioco") or root.get_node("AudioGioco").mappa == "presidio")
	_luci()
	_atmosfera()
	ok("finestre e vetri ci sono", g.map.vetrate != null and not g.map.finestre.is_empty())
	await _fermo(); var u: Unit = b.living(0)[0]; u.cell = Vector2i(13, 2); g.pieces[u.id].cell = u.cell; g.pieces[u.id].position = Mappa.at(u.cell); u.ap = 2
	var ev: Array = b.apply({type = "move", unit = u.id, to = Vector2i(15, 2)}); ok("dal tetto si cammina sulla passerella", not ev.is_empty() and u.cell == Vector2i(15, 2)); await g._play(ev)
	ok("e la pedina sta in alto", absf(g.pieces[u.id].position.y - MappaPresidio.H3) < 0.1)
	# giocano da soli finche entra un'orda
	var io := CpuSuperstite.new(); var k := 0
	while b.living(1).is_empty() and k < 60 and not b.is_over:
		k += 1; await _fermo(); if b.current_team == 0: await g._act(io.choose(b))
		else: await process_frame
	ok("arriva la prima orda, dagli ingressi", not b.living(1).is_empty())
	ok("ogni morto ha la sua pedina, alla sua altezza", b.living(1).all(func(z: Unit) -> bool: return g.pieces.size() > z.id and absf(g.pieces[z.id].position.y - Mappa.at(z.cell).y) < 0.7))
	await _fermo(); b._fermi = false; var fuori: Array[Dictionary] = []; b._apri(fuori); await g._play(fuori); ok("l'uscita si accende in fondo alla metropolitana", g._porta != null and b.uscita == MappaPresidio.USCITA)
	print("ERRORI: ", bad); quit(1 if bad else 0)


## Ogni oggetto prende al massimo 8 luci: oltre, Godot ne spegne qualcuna a caso.
func _luci() -> void:
	var troppe := []
	for n: GeometryInstance3D in g.map.find_children("*", "GeometryInstance3D", true, false):
		var s: AABB = n.global_transform * n.get_aabb(); var q := 0
		for l: OmniLight3D in g.find_children("*", "OmniLight3D", true, false):
			if l.visible and l.light_energy > 0.0 and l.global_position.distance_to(l.global_position.clamp(s.position, s.end)) < l.omni_range: q += 1
		if q > 8 and s.end.y > 0.05: troppe.append([n.name, q])
	ok("nessun pezzo della mappa prende piu di 8 lampade %s" % [troppe.slice(0, 4)], troppe.is_empty())


## La notte di pioggia: si specchiano le luci, l'incendio non tocca nessuno, e spenta l'Atmosfera restano solo le cose ferme.
func _atmosfera() -> void:
	var a: AmbientePresidio = get_nodes_in_group("atmosfera").filter(func(n: Node) -> bool: return n is AmbientePresidio)[0]
	ok("l'asfalto ha le sue dieci luci da specchiare", MappaPresidio.SPECCHI.size() == 10 and g.map.floor_mat.get_shader_parameter("specchi").size() == 10 and g.map.floor_mat.get_shader_parameter("specchi_tinta").size() == 10)
	ok("l'auto che brucia sta su una casella chiusa", g.battle.board.is_crate(Vector2i(int(AmbientePresidio.ROGO.x), int(AmbientePresidio.ROGO.z))))
	var luna: float = a._luna_forza; a.lampo(); a._process(0.2); var forte: float = a._luna.light_energy; for i in 40: a._process(0.1)
	ok("il lampo schiarisce e poi torna tutto com'era", forte > luna * 1.5 and is_equal_approx(a._luna.light_energy, luna))
	var prima := Ambiente.attiva; a.lampo(); a._process(0.2); Ambiente.attiva = false; a.aggiorna(); ok("Atmosfera spenta: niente pioggia, la luna e quella di sempre, i dettagli restano", not a.visible and is_equal_approx(a._luna.light_energy, luna) and g.map.has_node("RilieviPresidio"))
	Ambiente.attiva = prima; a.aggiorna()


func _menu() -> void:
	var m: Node = load("res://interfaccia/menu.tscn").instantiate(); root.add_child(m); for i in 4: await process_frame
	m._show_zombie(); m._chiedi_quanti("zombie", m._titolo_modo()); m.giocatori.visible = false; m._quanti("solo")
	ok("dopo in quanti si e, si sceglie il pacchetto e non la mappa", m.notte.visible and m.notte.carte.map(func(c: Control) -> bool: return c.visible) == [false, false, true])
	var primo: Mappa = m.notte._crea("via_di_casa"); ok("il pacchetto parte dal supermercato", primo is MappaSupermercatoZombie); primo.free()
	m.notte.visible = false; m._quanti("crea"); ok("online si sceglie ancora la notte", m.notte.visible and m.notte.carte.map(func(c: Control) -> bool: return c.visible) == [true, true, false])
	m.notte.mostra(1); for i in 30: await process_frame
	ok("la mappa si vede in 3D, con la sua pianta", m.notte._pronte.has("presidio") and m.notte._pronte.presidio.get_meta("mappa") is MappaPresidio and m.notte._numeri[0].text == "28×20")
	ok("ogni mappa ha la sua foto", CampiZombie.TUTTE.all(func(d: Dictionary) -> bool: return m.notte._foto(d.id) != null))
	m.notte._scegli("presidio"); ok("poi la squadra, col nome della mappa", m.squadra.visible and "Presidio" in m.squadra._modo.text)
	m.squadra.visible = false; m._torna_da_squadra(); ok("indietro si torna alla mappa", m.notte.visible)
	ok("online la mappa viaggia con la stanza", m._config_online_base("coop").campo == "presidio"); m.queue_free(); for i in 3: await process_frame
