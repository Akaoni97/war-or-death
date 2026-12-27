extends SceneTree
## Il suono dei materiali: ogni urto vero suona, il materiale e quello giusto, mai troppi insieme, e le voci e gli spari non vengono tagliati. Senza schermo.
var bad := 0
func ok(n: String, v: bool) -> void:
	print("OK      " if v else "ERRORE  ", n)
	if not v: bad += 1
func _init() -> void: _run()
func _run() -> void:
	await process_frame; Impostazioni.percorso = "user://prova_impostazioni.cfg"
	var ag: Node = root.get_node("AudioGioco"); var manca := []
	for n: String in SuoniMateriali.VARIANTI: for i in SuoniMateriali.VARIANTI[n]: if ag._stream("%s_%d" % [n, i + 1]) == null: manca.append(n)
	for n in ["mat_coperchio_gira", "mat_squarcio", "mat_trema", "mat_vetro", "mat_vampata", "mat_filo", "mat_scintilla", "mat_fuoco", "mat_generatore", "mat_claymore"]: if ag._stream(n) == null: manca.append(n)
	ok("tutti i campioni ci sono %s" % [manca], manca.is_empty())
	var g: Node = load("res://partita/partita.tscn").instantiate(); g.map = Mappa.new(); root.add_child(g); g.start(false); await process_frame
	var s: SuoniMateriali = g.suoni; var d: Danni = g.effetti.danni; var r: Rottami = d.rottami; ok("collegati alla partita", s != null and d.colpito.get_connections().any(func(c: Dictionary) -> bool: return c.callable.get_object() == s)); ok("il bossolo finto tace", ag.bossoli_veri)
	g.rig.goal = Vector3(10.5, 0, 6.5)
	for f: String in Rottami.FORME:   # ogni forma lasciata cadere da un metro suona
		s.suonati.clear(); r.pulisci(); var m: float = SuoniMateriali.GRANDE[f]; r.lancia(f, Vector3(0.022, 0.058, 0.022) if f == "bossolo" else (Vector3(m, 0.025, m) if f == "coperchio" else Vector3(m, 0.03, m * 0.4)), Color.WHITE, Transform3D(Basis(Vector3.RIGHT, 0.4), Vector3(10.5, 1.0, 6.5)), Vector3.ZERO, Vector3(2, 0, 3)); await create_timer(1.3).timeout
		ok("%s che cade: %d suoni" % [f, s.suonati.get("mat_" + ("lamiera" if f == "piastra" else f), 0)], s.suonati.get("mat_" + ("lamiera" if f == "piastra" else f), 0) in range(1, 14))
	s.suonati.clear(); await create_timer(4.0).timeout; s.suonati.clear(); await create_timer(0.8).timeout; ok("a terra ferma non suona", s.suonati.keys().filter(func(k: String) -> bool: return k != "mat_scintilla").is_empty())
	# il materiale colpito davvero
	s.suonati.clear(); d.colpo(Vector3(10.5, 1, 7.5), Vector3(10.6, 0.05, 2.7), Vector3(0, 0, -1), false, 1.0); ok("colpo sul muro", s.suonati.has("mat_colpo_muro")); d.colpo(Vector3(13.5, 1, 12), Vector3(13.5, -0.2, 9.6), Vector3(0, 0, -1), false, 1.0); ok("colpo sulla cassa: legno", s.suonati.has("mat_colpo_legno"))
	d.rovina([Vector2i(13, 9)], 1, Vector3(13.5, 0, 12))
	ok("la cassa che cede si sente", s.suonati.get("mat_crepa", 0) == 1)
	# mai piu lettori del previsto, e i lettori degli spari restano liberi
	# il barile sta fuori dalla vista della squadra, e nella nebbia i pezzi tacciono (Danni._udibile): qui si guarda tutta la mappa
	g.map._fog_goal.fill(1.0)
	await create_timer(1.5).timeout; s.suonati.clear(); var b: Node3D = g.map.barili_vista[Vector2i(16, 13)]; g.rig.goal = b.position; b.visible = false; ag.sparo(0, b.position, b.position, true, 4, 0.1); d.scoppio(b.position); await create_timer(0.3).timeout
	ok("lo sparo non viene tagliato", ag.armi._lettori.any(func(p: AudioStreamPlayer) -> bool: return p.playing and "raffica_assalto" in p.stream.resource_path)); await create_timer(1.6).timeout
	var attivi: int = s._liberi.filter(func(p: AudioStreamPlayer) -> bool: return p.playing).size(); var nomi := s.suonati.keys(); print("barile: ", s.suonati)
	ok("il barile: squarcio, lamiere e coperchi (%d voci insieme)" % attivi, "mat_squarcio" in nomi and "mat_lamiera" in nomi and "mat_coperchio" in nomi and s.suonati.get("mat_sasso", 0) <= 14 and s._liberi.size() == SuoniMateriali.LETTORI)
	ok("lontano non si sente", not s.suona("mat_sasso", b.position + Vector3(60, 0, 0), -18.0)); b.visible = true
	# fuoco e generatore
	g.rig.goal = Ambiente.SCARICO; await create_timer(0.8).timeout; ok("vicino al generatore si sente", s._giri.has("mat_generatore") and s._giri.mat_generatore.playing and s._giri.mat_generatore.volume_db > -20.0)
	g.rig.goal = Vector3(22, 0, 3); await create_timer(1.8).timeout; ok("lontano tace", not s._giri.mat_generatore.playing); s.fiamme = [Vector2i(21, 3)]; await create_timer(0.8).timeout; ok("la molotov crepita", s._giri.mat_fuoco.playing and s._giri.mat_fuoco.volume_db > -20.0)
	s.fiamme = []; await create_timer(2.0).timeout; ok("spento il fuoco, silenzio", not s._giri.mat_fuoco.playing)
	g.queue_free(); await process_frame; await process_frame; ok("uscendo il bossolo torna quello di prima", not ag.bossoli_veri)
	print("ERRORI %d" % bad); quit(bad)
