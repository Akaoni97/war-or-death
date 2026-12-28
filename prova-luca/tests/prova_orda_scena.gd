extends SceneTree
## I mostri della SOPRAVVIVENZA ZOMBIE nella scena vera: corpi, stemmi, mestieri, boss. Alla fine di ogni azione pezzi e regole devono coincidere.
var g: Node; var b: BattagliaOrda; var bad := 0; var scritte: Array[String] = []
const T := Zombie.Tipo
func _init() -> void: _run()
func ok(n: String, v: bool) -> void:
	print("OK      " if v else "ERRORE  ", n)
	if not v: bad += 1
func uguali() -> bool:
	return g.pieces.size() == b.units.size() and g.pieces.all(func(p: Pedina) -> bool:
		var u := b.get_unit(p.unit_id); return maxi(p.hp, 0) == u.hp and (not u.is_alive() or (p.cell == u.cell and p.visible == (u.team == 0 or u in b.visible_enemies(0)))))
func a_posto(p: Pedina) -> bool: return p.position.distance_to(Mappa.at(p.cell)) < 0.05
func morto(t: T, c: Vector2i) -> UnitaZombie: var z := b._nuovo(t, c); z.verso = Vector2i(-1, 0); g._nuovi(); return z
func pronti(z: UnitaZombie) -> void: b._refresh_sight(); g._allinea(); b.current_team = 1; z.start_turn()


## Come nel turno dei morti: gesto, regole, eventi.
func fai(a: Dictionary) -> Array[Dictionary]:
	scritte.clear(); var ev: Array[Dictionary] = g._applica(a); g.busy = true; g._gesto(a); await g._play(ev); g.busy = false; return ev


## Cinque soldati nei posti di sempre, nessun morto.
func campo() -> void:
	seed(4); g.start(true); g._letto(); b = g.battle; b.acido.clear()
	for z in b.living(1): b.units[z.id].hp = 0; g.pieces[z.id].hp = 0; g.pieces[z.id].visible = false
	var posti := [Vector2i(5, 5), Vector2i(4, 5), Vector2i(4, 7), Vector2i(5, 8), Vector2i(5, 7)]
	for i in 5: b.units[i].cell = posti[i]; b.units[i].verso = Vector2i(1, 0); g.pieces[i].cell = posti[i]; g.pieces[i].position = Mappa.at(posti[i])


func _run() -> void:
	Presa.spenta = true   # qui si guardano gli effetti di un colpo a segno: i dadi della presa sono in prova_presa.gd
	await process_frame; Mappa.file = "user://prova_mappa_orda.cfg"; Impostazioni.percorso = "user://prova_impostazioni_orda.cfg"
	g = Node3D.new(); g.set_script(load("res://partita/partita_orda.gd")); g.file = "user://prova_orda_scena.cfg"; DirAccess.remove_absolute(ProjectSettings.globalize_path(g.file)); root.add_child(g)
	for i in 3: await process_frame
	g.child_entered_tree.connect(func(n: Node) -> void: if n is Label3D: scritte.append(n.text))
	campo(); Engine.time_scale = 12.0
	ok("la partita usa le regole dell'orda", g.battle is BattagliaOrda and g.cpu is CpuOrda)
	# corpi e stemmi
	var libere: Array = Cpu.distances(b.board, [Vector2i(8, 6)] as Array[Vector2i]).keys().filter(func(c: Vector2i) -> bool: return not b._is_occupied(c)); var viola := true; var stemmi := {}
	for t: T in T.values().slice(0, T.COLOSSO):   # il Colosso e i suoi: prova_colosso_scena
		var z := morto(t, libere[t]); var p := g.pieces[z.id] as PedinaMorto; stemmi[IconeMorti.di(z)] = true
		viola = viola and p != null and p.razza == t and p.fig.mesh != null and p.colore().b > 0.7 and p.colore().r > p.colore().g and p.fig.material_overlay == null and p.ring.material_override.albedo_color.get_luminance() < 0.4 and p.ring.get_child_count() == 0
	ok("diciassette razze, ognuna col suo corpo, tutte col cerchiolino viola e senza neon", viola and T.size() == 20); var finto := b._nuovo(T.FINTO, libere[26]); var vero := b._nuovo(T.VAGANTE, libere[27]); var inf := b._nuovo(T.VAGANTE, libere[25]); inf.era = 2; stemmi[IconeMorti.di(inf)] = true
	ok("ognuna col suo stemma, e uno per chi era dei nostri. Il finto morto ha quello del vagante finche finge", stemmi.size() == 17 and not stemmi.has(null) and IconeMorti.di(finto) == IconeMorti.di(vero)); g._nuovi()
	ok("chi era dei nostri tiene la sua divisa", g.pieces[-1].infetto and g.pieces[-1].ruolo == 2)
	ok("il cane sta a quattro zampe", g.pieces.any(func(p: Pedina) -> bool: return p is PedinaMorto and p.razza == T.CANE and p.ossa is ScheletroCane))
	b._refresh_sight(); g._allinea(); g._refresh(); await process_frame; g._presenta_razze(); ok("la prima volta che si vedono esce la scheda, e in alto la vita del boss", not g.avviso._dette.is_empty() and (g.avviso.capo_in_vista != null) == b.visible_enemies(0).any(func(u: UnitaZombie) -> bool: return u.boss()))
	for i in 20: await process_frame   # disegna nomi, stemmi e schede
	# vomito
	campo(); var z := morto(T.VOMITATORE, Vector2i(8, 5)); pronti(z); b.vesti[0] = {2: 2}; var ev := await fai({type = "vomit", unit = z.id, target = 0})
	ok("vomito: toglie vita, scioglie la giacca, e l'acido a terra e quello delle regole", ev[0].type == "vomit" and b.vesti[0].is_empty() and uguali() and not b.acido.is_empty() and g.orda._pozze.keys().all(func(c: Vector2i) -> bool: return b.acido.has(c)) and g.orda._pozze.size() == b.acido.size())
	ok("sul danno si legge ACIDO, non FUOCO", "ACIDO" in scritte and "FUOCO" not in scritte)
	ok("l'acido dice acido, lo scoppio scoppio", g._causa({causa = "acido", damage = 1, absorbed = 0}) == "ACIDO -1" and g._causa({causa = "scoppio", damage = 1, absorbed = 1}) == "SCOPPIO -2" and g._causa({causa = "sangue", damage = 1, absorbed = 0}) == "EMORRAGIA -1")
	b.acido.clear(); g.busy = true; await g._play([] as Array[Dictionary]); g.busy = false; ok("e quando finisce sparisce", g.orda._pozze.is_empty())
	# gancio
	campo(); z = morto(T.MACELLAIO, Vector2i(9, 5)); pronti(z); ev = await fai({type = "hook", unit = z.id, target = 0})
	ok("gancio: il soldato arriva accanto al macellaio", ev[0].type == "hook" and uguali() and a_posto(g.pieces[0]) and (b.units[0].cell - z.cell).length() < 1.5)
	# pugno
	campo(); z = morto(T.BESTIONE, Vector2i(6, 5)); pronti(z); ev = await fai({type = "bite", unit = z.id, target = 0})
	ok("pugno: vola via, e il pezzo e dove dicono le regole", ev.any(func(e: Dictionary) -> bool: return e.type == "push") and uguali() and a_posto(g.pieces[0])); ok("pugno e mannaia hanno la loro voce", g._voce_morso({unit = z.id, modo = "pugno"}) == "morti_pugno" and g._voce_morso({unit = z.id, modo = "mannaia"}) == "morti_mannaia")
	# scoppio
	campo(); b.units[0].cell = Vector2i(6, 5); g.pieces[0].cell = Vector2i(6, 5); g.pieces[0].position = Mappa.at(Vector2i(6, 5)); z = morto(T.GONFIO, Vector2i(7, 5)); var vicino := morto(T.CORRIDORE, Vector2i(8, 5)); pronti(z); ev = await fai({type = "burst", unit = z.id})
	ok("il gonfio scoppia: di lui non resta niente, e chi era attorno paga", ev.any(func(e: Dictionary) -> bool: return e.type == "burst") and not g.pieces[z.id].visible and not b.corpi.has(z.cell) and not vicino.is_alive() and uguali())
	ok("e SCOPPIO, non FUOCO", "SCOPPIO" in scritte and "FUOCO" not in scritte)
	# vedova, su un vagante e un cane abbattuti
	campo(); var x := morto(T.VAGANTE, Vector2i(7, 4)); var y := morto(T.CANE, Vector2i(8, 6)); z = morto(T.VEDOVA, Vector2i(9, 5)); pronti(z); ev = []; x.hp = 0; y.hp = 0; b._da_spezzare.clear(); b._muoiono([x, y], ev); b._da_spezzare.clear(); g.busy = true; await g._play(ev)
	var c: PedinaMorto = g.pieces[y.id]; for i in 20: await process_frame
	ok("il cane cade su un fianco", c.posa == "morto" and c.corpo == null and c.ossa.get_bone_global_pose(Scheletro.PEL).origin.y < 0.2); var quanti := b.units.size(); ev = await fai({type = "raise", unit = z.id})
	ok("la vedova li rialza: pezzi nuovi al posto dei cadaveri", b.units.size() == quanti + 2 and uguali() and not g.pieces[x.id].visible and not g.pieces[y.id].visible)
	# spezzato in due
	campo(); x = morto(T.VAGANTE, Vector2i(7, 5)); pronti(x); ev = []; x.hp = 0; b._muoiono([x], ev); b._da_spezzare = [x] as Array[UnitaZombie]; b._conseguenze(ev); g._nuovi(); g.busy = true; await g._play(ev); g.busy = false
	ok("tagliato in due, continua strisciando", b.units[-1].tipo == T.STRISCIANTE and g.pieces[-1].razza == T.STRISCIANTE and g.pieces[-1].ossa.get_bone_pose_scale(Scheletro.TL).x < 0.01 and uguali())
	# il boss
	campo(); ev = []; b.round_number = Bestiario.BOSS_ROUND[0]; b._arriva_il_capo(ev); g._nuovi(); g.busy = true; g._play(ev); await process_frame
	ok("quando entra un boss si sa chi e", g.avviso._capo != null and g.avviso._capo.boss() and g.avviso._capo.max_hp == 6)
	for i in 400: await process_frame
	g.busy = false; ok("il conto dei boss abbattuti parte da zero", g._numeri()[2] == ["BOSS ABBATTUTI", 0]); b.units[-1].hp = 0; ok("e sale", g._numeri()[2][1] == 1)
	# due notti intere
	for s in [21, 34]:
		seed(s); g.start(true); b = g.battle; var bot := CpuSuperstite.new(); var mosse := 0; var diversi := 0; var t0 := Time.get_ticks_msec(); Engine.time_scale = 30.0
		while not b.is_over and Time.get_ticks_msec() - t0 < 40000:
			if g.busy: await process_frame; continue
			var a := bot.choose(b); mosse += 1
			if a.type == "end_turn": await g.end_turn()
			else: g.selected = a.unit; await g._act(a)
			if not uguali(): diversi += 1; print("diversi dopo ", a)
		var razze := {}
		for u in b.units.slice(5): razze[u.tipo] = true
		ok("notte intera (%d azioni, round %d, %d razze): finisce, e pezzi e regole coincidono sempre" % [mosse, b.round_number, razze.size()], b.is_over and diversi == 0 and razze.size() >= 4)
		for i in 10: await process_frame
	print("ERRORI: ", bad); quit(1 if bad else 0)
