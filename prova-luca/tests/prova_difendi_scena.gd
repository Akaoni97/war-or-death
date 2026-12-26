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
	ok("la partita usa le regole Difendi o Muori all'Avamposto", g.battle is BattagliaDifendi and g.map is MappaAvamposto and g.cpu is CpuDifendi)
	if g.regole.visible: g._letto()
	g.start(true); Engine.time_scale = 12.0
	for i in 5: await process_frame
	var b: BattagliaDifendi = g.battle
	ok("si comincia in preparazione col pannello aperto", b.preparazione() and g.pannello.visible and g._testo_turno()[1].begins_with("preparazione"))
	g._scegli_difesa(Difendi.Difesa.BARRICATA)
	ok("scelta la barricata, la mappa mostra dove va", g.in_mano == Difendi.Difesa.BARRICATA)
	var dove: Vector2i = b.dove_difesa(Difendi.Difesa.BARRICATA)[0]
	await g._click(dove)
	ok("il clic la piazza e si vede", b.difese.has(dove) and g.in_mano == -1)
	g._scegli_difesa(Difendi.Difesa.TORRETTA)
	await g._click(b.dove_difesa(Difendi.Difesa.TORRETTA)[0])
	ok("anche la torretta, coi suoi colpi", b.torrette.size() == 1)
	g._pronti()
	for i in 4: await process_frame
	while g.busy and not b.is_over: await process_frame
	ok("PRONTI: la prima orda entra all'Avamposto", b.ondata == 1 and b.fase == b.Fase.ORDA and b.living(1).size() > 0)
	ok("i grossi puntano il generatore", b.living(1).any(func(z: UnitaZombie) -> bool: return b._meta_di(z) == b.generatore))
	print("ERRORI: ", bad); quit(1 if bad else 0)
