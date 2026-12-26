extends SceneTree
## DIFENDI O MUORI nella scena vera: preparazione, piazzamento, PRONTI, orda.
var g: Node; var bad := 0
func ok(n: String, v: bool) -> void:
	print("OK      " if v else "ERRORE  ", n)
	if not v: bad += 1
func _init() -> void: _run()
func _run() -> void:
	await process_frame
	Mappa.file = "user://prova_mappa_difendi.cfg"; Impostazioni.percorso = "user://prova_impostazioni_difendi.cfg"
	g = load("res://partita/partita_difendi.tscn").instantiate()
	g.file = "user://prova_difendi_scena.cfg"; DirAccess.remove_absolute(ProjectSettings.globalize_path(g.file))
	root.add_child(g)
	for i in 3: await process_frame
	seed(7); g.start(true)
	ok("la partita usa le regole Difendi o Muori all'Avamposto", g.battle is BattagliaFortezza and g.map is MappaAvamposto and g.cpu is CpuDifendi)
	if g.regole.visible: g._letto()
	g.start(true); Engine.time_scale = 12.0
	for i in 5: await process_frame
	var b: BattagliaFortezza = g.battle
	ok("si comincia in preparazione col pannello aperto", b.preparazione() and g.pannello.visible and g._testo_turno()[1].begins_with("giorno"))
	g._scegli_difesa(Difendi.Difesa.BARRICATA)
	ok("scelta la barricata, la mappa mostra dove va", g.in_mano == Difendi.Difesa.BARRICATA)
	var dove: Vector2i = b.dove_difesa(Difendi.Difesa.BARRICATA)[0]
	await g._click(dove)
	ok("il clic la piazza e si vede", b.difese.has(dove) and g.in_mano == -1)
	g._scegli_difesa(Difendi.Difesa.TORRETTA)
	await g._click(b.dove_difesa(Difendi.Difesa.TORRETTA)[0])
	ok("anche la torretta, coi suoi colpi", b.torrette.size() == 1)
	b.progetti = 2; b.pulite = 2; g._refresh(); g._apri_albero()
	ok("l'albero si apre sopra a tutto e propone qualcosa da sbloccare", g.albero.visible and g.albero.manca(g.albero.scelto) == "")
	g.albero._premi(Difendi.Difesa.CANCELLO); g.albero._chiedi()
	for i in 30: await process_frame
	ok("SBLOCCA apre la difesa e spende il progetto", b.aperte.has(Difendi.Difesa.CANCELLO) and b.progetti == 1 and g.pannello._tessere[Difendi.Difesa.CANCELLO].visible)
	ok("ogni difesa ha la foto, il modello e la carta dentro lo schermo", AlberoDifese.NODI.keys().all(func(q: int) -> bool: return FotoDifesa.di(q) != null and Rect2(0, 0, 1920, 1080).encloses(SchermataAlbero.carta(q)) and DifeseVista.MACERIE.has(q)))
	g.albero.chiudi(); ok("e si richiude", not g.albero.visible)
	b.rottami = 900; b.pulite = 0; var u: Unit = b.living(0)[0]
	for q: int in AlberoDifese.NODI: b.aperte[q] = true
	for q: int in AlberoDifese.NODI:
		b.energia = 30; var li := b.dove_difesa(q).filter(func(c: Vector2i) -> bool: return b._raggio(c, u.cell) > 2)
		if not li.is_empty(): await g._act({type = "difesa", unit = 0, quale = q, to = li[li.size() / 2]})
	ok("tutte le ventuno si vedono sulla mappa", AlberoDifese.NODI.keys().all(func(q: int) -> bool: return b.quante(q) > 0) and b.difese.keys().all(func(c: Vector2i) -> bool: return g.vista_difese._viste.has(c)))
	u.cell = Vector2i(14, 14); g.pieces[u.id].cell = u.cell; g.pieces[u.id].position = Mappa.at(u.cell); for c in b.difese.keys(): if b._raggio(c, u.cell) <= 1: b._cade_difesa(c, [] as Array[Dictionary])
	var porta: Vector2i = Board.DIRS.map(func(v: Vector2i) -> Vector2i: return u.cell + v).filter(func(c: Vector2i) -> bool: return b._accanto(u.cell, c) and c in b.dove_difesa(Difendi.Difesa.CANCELLO))[0]
	await g._act({type = "difesa", unit = 0, quale = Difendi.Difesa.CANCELLO, to = porta}); g.selected = u.id; g._refresh()
	await g._click(porta); ok("clic sul cancello accanto: compare APRI", g._aperta() and g._voci[0].nome == "APRI")
	await g._scegli(0); ok("e si apre", b.difese[porta].aperto and b.board.is_walkable(porta))
	var su: Vector2i = Board.DIRS.map(func(v: Vector2i) -> Vector2i: return u.cell + v).filter(func(c: Vector2i) -> bool: return b._accanto(u.cell, c) and b.board.is_walkable(c) and c != porta and not b._is_occupied(c) and not b.difese.has(c))[0]
	b.difese[su] = {tipo = Difendi.Difesa.TORRE, vita = 10}; b.board.add_crate(su); b.board.vedette[su] = true; u.ap = 2; await g._act({type = "usa_difesa", unit = u.id, to = su})
	for i in 40: await process_frame
	ok("chi sale sulla torre sta in alto", u.cell == su and g.pieces[u.id].position.y > Mappa.at(su).y + 1.1)
	g._pronti()
	for i in 4: await process_frame
	while g.busy and not b.is_over: await process_frame
	ok("PRONTI: la prima orda entra all'Avamposto", b.ondata == 1 and b.fase == b.Fase.ORDA and b.living(1).size() > 0)
	ok("i grossi puntano il generatore", b.living(1).any(func(z: UnitaZombie) -> bool: return b._meta_di(z) == b.generatore))
	print("ERRORI: ", bad); quit(1 if bad else 0)
