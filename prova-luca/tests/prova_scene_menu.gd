extends SceneTree
## Le scene dietro al menu (interfaccia/scene_menu.gd): strade percorribili, tiri possibili, nemici nascosti finche non entrano in vista, buio tra una e l'altra.
## Uso: godot --headless --path . -s res://tests/prova_scene_menu.gd
var errori := 0


func ok(cosa: String, vero: bool) -> void:
	if not vero: errori += 1; print("ERRORE ", cosa)
	else: print("ok  ", cosa)


func _init() -> void:
	await process_frame
	var m := Mappa.new(); m.build_rules(); var b := m.board
	for s in SceneMenu.SCENE: _controlla(b, s)
	m.free()
	await _dal_vivo()
	print("VERIFICA SCENE DEL MENU ", "OK" if errori == 0 else "FALLITA: %d errori" % errori); quit(errori)


## Sulla carta: ripete i passi con le sole caselle.
func _controlla(b: Board, s: Dictionary) -> void:
	var celle := []; var vivi := range(6); var guai := []
	for d in s.da: celle.append(d[0])
	for i in 6: if not b.is_walkable(celle[i]) or celle.count(celle[i]) > 1: guai.append("%d parte da un posto occupato" % i)
	for i in 3:
		for k in range(3, 6): if Vista.guarda(celle[i], s.da[i][1], celle[k]) and b.has_line_of_sight(celle[i], celle[k]): guai.append("il nemico %d si vede da subito" % k)
	var passi := []
	for p: Array in s.passi:
		if p[0] == "insieme": passi.append_array(p.slice(1))
		else: passi.append(p)
	for p: Array in passi:
		match p[0]:
			"vai":
				var vie := SceneMenu.strade(b, celle, p[1], vivi)
				for i: int in p[1]:
					if i not in vivi: guai.append("%d cammina da morto" % i)
					if vie[i].is_empty() and celle[i] != p[1][i]: guai.append("%d non arriva a %s" % [i, p[1][i]])
					celle[i] = p[1][i]
				for i: int in vivi: for k: int in vivi: if i < k and celle[i] == celle[k]: guai.append("%d e %d sulla stessa casella" % [i, k])
			"spara":
				if p[1] not in vivi or p[2] not in vivi: guai.append("tiro %d -> %d tra morti" % [p[1], p[2]])
				elif not b.has_line_of_sight(celle[p[1]], celle[p[2]]): guai.append("tiro %d -> %d attraverso un muro" % [p[1], p[2]])
			"granata":
				if not b.has_line_of_sight(celle[p[1]], p[2]): guai.append("granata contro un muro")
				for i: int in p[3]: vivi.erase(i)
		if p[0] == "spara" and p[3] == "abbatte": vivi.erase(p[2])
	ok("%s: %s" % [s.nome, "tutto percorribile" if guai.is_empty() else ", ".join(guai)], guai.is_empty())


## Davvero, a tempo accelerato: un giro intero.
func _dal_vivo() -> void:
	var v := MenuVivo.new(); root.add_child(v); var s: SceneMenu = v.scene
	ok("tre operatori e tre nemici", s.blu.size() == 3 and s.rossi.size() == 3)
	ok("all'inizio i nemici non si vedono", s.rossi.all(func(p: Pedina) -> bool: return not p.visible))
	var viste := {}; var bui := [0]; var sbagli := []; var nemici := {}; var luce := [0.0, 9.0]; var da := [0, 0, 0, 0, 0, 0]
	s.cominciata.connect(func(q: Dictionary) -> void: viste[q.nome] = true)
	s.al_buio.connect(func() -> void:
		bui[0] += 1
		if s.tutti.any(func(p: Pedina) -> bool: return p.visible): sbagli.append("qualcuno si vede al buio"))
	Engine.time_scale = 6.0; var fine := Time.get_ticks_msec() + 45000
	while bui[0] < SceneMenu.SCENE.size() and Time.get_ticks_msec() < fine:
		await process_frame
		luce[0] = maxf(luce[0], v._aria.tonemap_exposure); luce[1] = minf(luce[1], v._aria.tonemap_exposure)
		for i in range(3, 6):
			var p := s.tutti[i]; var visto := range(3).any(func(k: int) -> bool: return s.vivi[k] and s.vede(s.tutti[k].cell, s.tutti[k].verso, p.cell))
			if p.visible: nemici[SceneMenu.SCENE[s.scena].nome] = true
			da[i] = da[i] + 1 if p.visible and s.vivi[i] and not visto and range(3).any(func(k: int) -> bool: return s.vivi[k]) else 0
			if da[i] > 2: sbagli.append("nemico %d visto attraverso un muro in %s" % [i, SceneMenu.SCENE[s.scena].nome])   # un fotogramma di ritardo e normale
	Engine.time_scale = 1.0
	ok("un giro intero: %s" % [viste.keys()], bui[0] == SceneMenu.SCENE.size() and viste.size() >= SceneMenu.SCENE.size() - 1)
	ok("in ogni scena i nemici compaiono", nemici.size() == SceneMenu.SCENE.size())
	ok("la luce scende al buio e risale: %.2f - %.2f" % [luce[1], luce[0]], luce[0] > 1.3 and luce[1] < 0.8)
	ok("nessuno si vede quando non deve %s" % [sbagli.slice(0, 3)], sbagli.is_empty())
	v.queue_free(); await process_frame; await process_frame
