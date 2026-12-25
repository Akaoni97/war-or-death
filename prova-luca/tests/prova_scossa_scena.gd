extends SceneTree
## L'ONDA D'URTO nella Sopravvivenza zombie, nella scena vera: frecce prima di lanciare, volo, spiegazione, e alla fine pezzi e regole coincidono.
const T := Zombie.Tipo
const R := Unit.Role
var g: Node; var b: BattagliaMana; var bad := 0; var scritte: Array[String] = []
func _init() -> void: _run()
func ok(n: String, v: bool) -> void:
	print("OK      " if v else "ERRORE  ", n)
	if not v: bad += 1
func foto(nome: String) -> void:
	if OS.get_cmdline_user_args().is_empty(): return
	for i in 12: await process_frame
	await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0] + "/scossa_%s.png" % nome)
func uguali() -> bool:
	var male: Array = g.pieces.filter(func(p: Pedina) -> bool: var u := b.get_unit(p.unit_id); return maxi(p.hp, 0) != u.hp or u.is_alive() and (p.cell != u.cell or p.position.distance_to(Mappa.at(u.cell)) > 0.1))
	for p: Pedina in male: print("   diverso: ", p.unit_id, " vita ", p.hp, "/", b.get_unit(p.unit_id).hp, " casella ", p.cell, "/", b.get_unit(p.unit_id).cell)
	return male.is_empty() and b.cane.is_empty() == (g.poteri.cane == null)
func morto(t: T, c: Vector2i, vita := 9) -> UnitaZombie:
	var z := b._nuovo(t, c); z.verso = Vector2i(-1, 0); z.max_hp = vita; z.hp = vita; g._nuovi(); b._refresh_sight(); g._allinea(); return z
func campo() -> void:
	seed(4); Libreria.blu = [R.ASSAULT, R.MEDIC, R.HEAVY, R.SNIPER, R.SCOUT]; g.start(true); g._letto(); b = g.battle
	for i in 5: var c := Vector2i(5, 5) if i == 0 else Vector2i(4, 7 + i); b.units[i].cell = c; b.units[i].verso = Vector2i(1, 0); g.pieces[i].cell = c; g.pieces[i].position = Mappa.at(c)
	b.fase = b.Fase.ORDA; b.ondata = 1; b.in_arrivo.clear(); b.mana = Mana.MASSIMO; morto(T.VAGANTE, Vector2i(20, 1), 99); g._select(0); scritte.clear()


## Un punto a tiro con intorno almeno una casella dove si vola via liberi e che si vedono: la mappa puo cambiare, la prova no.
func _posto() -> Array:
	for c: Vector2i in Carte.area(Vector2i(5, 5), Carte.LANCIO, b.board):
		if (c - Vector2i(5, 5)).length_squared() not in range(9, Carte.LANCIO ** 2 + 1) or not b.board.is_walkable(c) or b._is_occupied(c) or not b.board.has_line_of_sight(Vector2i(5, 5), c): continue
		var via: Array[Vector2i] = []
		for q in b.area_granata(c): if q != c and b.vede(b.units[0], q) and b.board.is_walkable(q) and not b._is_occupied(q) and Urto.esito(b.board, c, q, b.posizioni()).get("esito", "") == "libero": via.append(q)
		if via.size() >= 3: return [c, via]
	return []


func _run() -> void:
	await process_frame; Libreria.file = "user://prova_opzioni_scossa.cfg"; Mappa.file = "user://prova_mappa_scossa.cfg"; Impostazioni.percorso = "user://prova_impostazioni_scossa.cfg"
	if not OS.get_cmdline_user_args().is_empty(): root.size = Vector2i(1600, 900)
	g = load("res://partita/partita_zombie.tscn").instantiate(); g.file = "user://prova_scossa_scena.cfg"; DirAccess.remove_absolute(ProjectSettings.globalize_path(g.file)); root.add_child(g)
	for i in 3: await process_frame
	g.child_entered_tree.connect(func(n: Node) -> void: if n is Label3D: scritte.append(n.text))
	# la granata dalla mano
	campo(); var dove := _posto(); ok("c'e un posto per provare", not dove.is_empty()); var c: Vector2i = dove[0]; var via: Array = dove[1]
	var z := morto(T.VAGANTE, via[0]); var x := morto(T.BESTIONE, via[1], 30)
	b.units[0].mano = [Carte.Id.GRANATA] as Array[int]; g._refresh(); g._scegli_carta(0); g.hover = c; g._refresh()
	ok("prima di lanciare: la freccia per chi vola, niente per il bestione", g.spinte.size() == 1 and g.spinte[0].id == z.id and g.spinte[0].esito.esito == "libero"); g.rig.look(Mappa.at(c)); await foto("freccia")
	Engine.time_scale = 1.0 if not OS.get_cmdline_user_args().is_empty() else 12.0
	var era := z.cell; await g._click(c); ok("lanciata: vola, e i conti tornano", z.cell == era + (era - c).sign() and x.cell == via[1] and uguali()); ok("la prima volta lo spiega", g._detto("scossa_spiegata")); await foto("dopo")
	Engine.time_scale = 12.0; ok("a lancio fatto le frecce spariscono", g.spinte.is_empty())
	# il potere dell'Assaltatore
	campo(); z = morto(T.CORRIDORE, via[0]); g._premi_potere(); g.hover = c; g._refresh(); ok("anche col potere si vede la freccia", g.mira_potere and g.spinte.size() == 1)
	era = z.cell; await g._click(c); ok("e il volo", z.cell != era and uguali())
	# contro il cane robot
	campo(); z = morto(T.VAGANTE, via[0]); var oltre: Vector2i = via[0] + (via[0] - c).sign(); b.cane = {cell = oltre, vita = Mana.CANE_VITA, dura = 3, di = 4}; g.poteri.metti_cane(oltre, g.map.make_material(Mappa.BLUE, 0.16), false)
	b.units[0].mano = [Carte.Id.GRANATA] as Array[int]; g._refresh(); g._scegli_carta(0); g.hover = c; g._refresh(); ok("la freccia dice che sbatte", g.spinte.size() == 1 and g.spinte[0].esito.danno == Urto.CONTRO); await g._click(c); ok("sbatte sul cane: resta li, e lo si legge", z.cell == via[0] and uguali() and "UNO ADDOSSO ALL'ALTRO" in scritte)
	# il carrellista che aveva preso la mira
	campo(); z = morto(T.CARRELLISTA, via[0]); z.carica = Vector2i(-1, 0); g._allinea(); var p := g.pieces[z.id] as PedinaRazza; ok("il carrellista prende la mira", p.umore == PedinaRazza.Umore.MIRA)
	b.units[0].mano = [Carte.Id.GRANATA] as Array[int]; g._refresh(); g._scegli_carta(0); await g._click(c); ok("spinto via la tiene, dalla casella nuova", z.cell != via[0] and p.cell == z.cell and p.umore == PedinaRazza.Umore.MIRA and g._br().corsia_di(z) == b.rincorsa(z.cell, z.carica) and uguali())
	print("ERRORI: ", bad); quit(1 if bad else 0)
