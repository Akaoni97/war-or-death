extends SceneTree
## Lo smembramento: chi puo perdere un pezzo e quando, il pezzo cade e si ferma sul pavimento, chi si rialza, si spegne dalle impostazioni.
const F := "user://prova_smembra.cfg"
var g: Node; var s: Smembra; var bad := 0
func ok(n: String, v: bool, x: Variant = "") -> void:
	print("OK      " if v else "ERRORE  ", n, "  ", x)
	if not v: bad += 1
func quante(arma: String, zombie: bool, uccide: bool, vicino: bool, spinta := 1.0) -> float:
	var c := RandomNumberGenerator.new(); c.seed = 5; var n := 0
	for i in 400: if not Smembra.cosa(arma, zombie, uccide, vicino, c, spinta).is_empty(): n += 1
	return n / 400.0
func morto(tipo: Zombie.Tipo, c: Vector2i) -> PedinaMorto:
	var p := PedinaMorto.new(); g.add_child(p); var u := UnitaZombie.new(40 + g.get_child_count(), tipo, c); p.setup(u, PedinaZombie.materiale(g.map, Color.WHITE), Color.PURPLE); p.position = Mappa.at(c); p.set_process(false); return p
func _init() -> void: _run()
func _run() -> void:
	await process_frame; DirAccess.remove_absolute(ProjectSettings.globalize_path(F)); Impostazioni.percorso = F
	g = load("res://partita/partita.tscn").instantiate(); g.map = Mappa.new(); root.add_child(g); g.start(true); g.set_process(false); s = g.smembra; s.set_process(false); g.sangue.set_process(false)
	for p in g.pieces: p.visible = false; p.set_process(false)
	# la tabella
	var vivi := 0.0
	for a in ["scoppio", "rosa", "pesante", "ascia", "precisa", "leggera", "carabina", "sfinito"]: vivi += quante(a, false, false, true)
	ok("un operatore ancora vivo non perde mai niente", vivi == 0.0)
	ok("operatori: armi leggere e di precisione mai", quante("leggera", false, true, true) + quante("carabina", false, true, true) + quante("precisa", false, true, true) + quante("sfinito", false, true, true) == 0.0)
	ok("operatori: fucilata solo da vicino", quante("rosa", false, true, true) > 0.35 and quante("rosa", false, true, false) == 0.0)
	ok("operatori: al colpo decisivo piu spesso", quante("scoppio", false, true, true, 0.5) > quante("scoppio", false, true, true))
	ok("zombie: scoppio sempre, armi leggere quasi mai", quante("scoppio", true, true, false) == 1.0 and quante("leggera", true, true, true) < 0.16)
	# un operatore
	var c := Vector2i(12, 7); var r: Pedina = g.pieces[7]; g.battle.units[7].cell = c; r.cell = c; r.position = Mappa.at(c); r.visible = true; var hp := r.hp
	for i in 20: r.hp = 100 - i; s.ferito(r, "scoppio", Vector3.RIGHT, 3, true, 0)
	ok("venti colpi da vivo: intero", s.pezzi.is_empty() and r.ossa.mozzati.is_empty()); r.hp = hp
	r.visible = false; s.stacca(r, Smembra.TESTA, Vector3.RIGHT, 1.0, 0); ok("nemico nascosto: niente", s.pezzi.is_empty()); r.visible = true
	Smembra.attivo = false; s.stacca(r, Smembra.TESTA, Vector3.RIGHT, 1.0, 0); ok("spento: niente", s.pezzi.is_empty()); Smembra.attivo = true
	s.stacca(r, Smembra.BRACCIO_S, Vector3.RIGHT, 0.8, 0); ok("il braccio si stacca una volta sola", s.pezzi.size() == 1 and not Smembra.si_puo(r, Smembra.BRACCIO_S) and not Smembra.si_puo(r, Smembra.MANO_S) and Smembra.si_puo(r, Smembra.BRACCIO_D))
	s.stacca(r, Smembra.BRACCIO_S, Vector3.RIGHT, 0.8, 0); ok("la seconda volta no", s.pezzi.size() == 1)
	r.die(0.4, "scoppio", Vector3.RIGHT, g.sangue.ingombri(r.position), false)
	for i in 300: r._passo(1.0 / 60.0); r.ossa._process(0.0); s._process(1.0 / 60.0)
	var q: Dictionary = s.pezzi[0]; var su: float = g.map.suolo(q.nodo.position) if g.map.has_method("suolo") else 0.0
	ok("il pezzo si ferma sul pavimento, li vicino", q.fermo and q.nodo.position.y - su < 0.35 and q.nodo.position.y - su > -0.02 and q.nodo.position.distance_to(Mappa.at(c)) < 5.0, q.nodo.position)
	ok("il braccio del corpo resta chiuso anche a terra", r.ossa.get_bone_pose_scale(Scheletro.AL).x < 0.01)
	# uno zombie vivo ne perde uno e basta, un boss niente
	s.pulisci(); var z := morto(Zombie.Tipo.VAGANTE, Vector2i(9, 7)); var b := morto(Zombie.Tipo.MACELLAIO, Vector2i(9, 9))
	for i in 60: z.hp = 200 - i; b.hp = 200 - i; s.ferito(z, "rosa", Vector3.RIGHT, 2, true, 0); s.ferito(b, "rosa", Vector3.RIGHT, 2, true, 0)
	ok("zombie vivo: un pezzo solo", s.pezzi.size() == 1 and s.pezzi[0].quale in [Smembra.BRACCIO_S, Smembra.BRACCIO_D, Smembra.MANO_S, Smembra.MANO_D]); ok("boss vivo: intero", b.ossa.mozzati.is_empty())
	# chi si rialza
	s.pulisci(); var da := morto(Zombie.Tipo.VAGANTE, Vector2i(9, 5)); s.stacca(da, Smembra.BRACCIO_D, Vector3.RIGHT, 0.5, 0); s.stacca(da, Smembra.TESTA, Vector3.RIGHT, 0.5, 0); s.stacca(da, Smembra.GAMBA_S, Vector3.RIGHT, 0.5, 0)
	var nuovo := morto(Zombie.Tipo.VAGANTE, Vector2i(9, 5)); s.copia(da, nuovo)
	ok("chi si rialza e senza braccio, ma con testa e gambe", nuovo.ossa.mozzati.has(Scheletro.AR) and not nuovo.ossa.mozzati.has(Scheletro.HEAD) and not nuovo.ossa.mozzati.has(Scheletro.TL) and s.pezzi.size() == 1 and s.pezzi[0].quale == Smembra.BRACCIO_D)
	var cane := morto(Zombie.Tipo.CANE, Vector2i(8, 5)); ok("il cane resta intero", not Smembra.si_puo(cane, Smembra.TESTA) and not Smembra.si_puo(cane, Smembra.GAMBA_S))
	for i in 20: var x := morto(Zombie.Tipo.VAGANTE, Vector2i(9, 6)); s.stacca(x, Smembra.MANO_S, Vector3.RIGHT, 0.5, 0)
	ok("mai troppi pezzi in giro", s.pezzi.size() == Smembra.MASSIMO, s.pezzi.size())
	g.start(true); ok("partita nuova: pulito", s.pezzi.is_empty())
	# l'opzione
	var imp: Impostazioni = root.find_children("*", "Impostazioni", true, false)[0] if not root.find_children("*", "Impostazioni", true, false).is_empty() else null
	if imp != null:
		imp.valori.smembra = false; imp.applica(); ok("si spegne dalle impostazioni", not Smembra.attivo); imp.valori.smembra = true; imp.valori.sangue = false; imp.applica(); ok("senza sangue si spegne anche lui", not Smembra.attivo); imp.valori.sangue = true; imp.applica(); ok("e si riaccende", Smembra.attivo)
	else: ok("impostazioni trovate", false)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(F)); print("FALLITE: %d" % bad if bad > 0 else "TUTTO OK"); quit(1 if bad > 0 else 0)
