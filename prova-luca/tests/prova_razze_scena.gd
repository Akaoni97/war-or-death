extends SceneTree
## Carrellista, Finto morto e Bruciato nella scena vera: rincorsa, presa alle gambe, scia di fuoco, coltellata ai cadaveri. Alla fine di ogni azione pezzi e regole devono coincidere.
var g: Node; var b: BattagliaRazze; var bad := 0; var scritte: Array[String] = []; var avvisi := ""
const T := Zombie.Tipo
func _init() -> void: _run()
func ok(n: String, v: bool) -> void:
	print("OK      " if v else "ERRORE  ", n)
	if not v: bad += 1
func uguali() -> bool:
	return g.pieces.size() == b.units.size() and g.pieces.all(func(p: Pedina) -> bool:
		var u := b.get_unit(p.unit_id); return maxi(p.hp, 0) == u.hp and g.scudi[p.unit_id] == (u as UnitaCarte).scudo and (not u.is_alive() or (p.cell == u.cell and p.position.distance_to(Mappa.at(u.cell)) < 0.06 and p.visible == (u.team == 0 or u in b.visible_enemies(0)) and p.posa != "morto")))
func di(ev: Array, t: String) -> Array: return ev.filter(func(e: Dictionary) -> bool: return e.type == t)
func morto(t: T, c: Vector2i, verso := Vector2i(-1, 0)) -> UnitaZombie: var z := b._nuovo(t, c); z.verso = verso; g._nuovi(); return z
func pronti(z: UnitaZombie) -> void: b._refresh_sight(); g._allinea(); b.current_team = 1; z.start_turn()
func aspetta(n: int) -> void: for i in n: await process_frame


func fai(a: Dictionary) -> Array[Dictionary]:
	scritte.clear(); var ev: Array[Dictionary] = g._applica(a); g.busy = true; g._gesto(a); await g._play(ev); g.busy = false; g._refresh(); return ev


## Cinque soldati nella corsia della frutta, nessun morto. x: dove stanno; il resto della riga 9 e libero.
func campo(posti := [Vector2i(2, 9), Vector2i(1, 7), Vector2i(1, 11), Vector2i(3, 12), Vector2i(1, 13)]) -> void:
	seed(4); g.start(true); g._letto(); b = g.battle; b.acido.clear(); (b.board as TavolaCarte).fuoco.clear()
	for z in b.living(1): b.units[z.id].hp = 0; g.pieces[z.id].hp = 0; g.pieces[z.id].visible = false
	b.corpi.clear(); g._visti.clear()
	for i in 5: b.units[i].cell = posti[i]; b.units[i].verso = Vector2i(1, 0); g.pieces[i].cell = posti[i]; g.pieces[i].position = Mappa.at(posti[i])
	b._refresh_sight(); g._allinea(); g._select(0)


## Cade davvero, coi suoi eventi.
func abbatti(z: UnitaZombie) -> void:
	var ev: Array[Dictionary] = []; z.hp = 0; g.pieces[z.id].hp = 0; b._muoiono([z], ev); b._da_spezzare.clear(); g.busy = true; await g._play(ev); g.busy = false; await aspetta(40)


func _run() -> void:
	Presa.spenta = true   # qui si guardano gli effetti di un colpo a segno: i dadi della presa sono in prova_presa.gd
	await process_frame; Mappa.file = "user://prova_mappa_razze.cfg"; Impostazioni.percorso = "user://prova_impostazioni_razze.cfg"
	g = load("res://partita/partita_zombie.tscn").instantiate(); g.file = "user://prova_razze_scena.cfg"; DirAccess.remove_absolute(ProjectSettings.globalize_path(g.file)); root.add_child(g)
	await aspetta(3); g.child_entered_tree.connect(func(n: Node) -> void: if n is Label3D: scritte.append(n.text))
	campo(); Engine.time_scale = 12.0; ok("la partita usa le regole delle razze nuove", g.battle is BattagliaRazze and g.cpu is CpuRazze)
	# il carrellista: corpo, mira, corsia
	var z := morto(T.CARRELLISTA, Vector2i(7, 9)); pronti(z); var p := g.pieces[z.id] as PedinaRazza; p._passo(0.0)
	var mano := p.ossa.get_bone_global_pose(Scheletro.FL) * p.ossa.get_bone_rest(Scheletro.FL).affine_inverse() * p.ossa.g[Scheletro.J_POL]
	ok("il carrellista ha il suo carrello, e le mani sulla maniglia", p != null and p.carrello != null and p.carrello.mesh != null and mano.distance_to(p.carrello.transform * PedinaRazza.MANIGLIA) < 0.20)
	ok("lo vedono, e ha qualcuno in linea", p.visible and b.allineati(z).has(Vector2i.LEFT)); var ev := await fai({type = "aim", unit = z.id, dir = Vector2i.LEFT}); var quante: int = b.corsia_di(z).size()
	ok("prende la mira: si mette giu, e a terra c'e la corsia vera", p.umore == PedinaRazza.Umore.MIRA and "PRENDE LA MIRA" in scritte and g.razze._corsie.has(z.id) and g.razze._corsie[z.id][1] == b.corsia_di(z) and quante >= 6 and uguali())
	b.current_team = 0; g._select(1); g.hover = b.corsia_di(z)[2]; g._refresh(); ok("chi ci passa sopra col mouse legge cosa succede", g.info.visible and g.info.text.begins_with("CORSIA DEL CARRELLO")); g.hover = Vector2i(-1, -1); g._refresh(); ok("altrove no", not g.info.text.begins_with("CORSIA DEL CARRELLO"))
	ok("sulla sua targhetta: sta per partire", "STA PER PARTIRE" in g._effetti(z))
	# la rincorsa su uno vivo
	b.current_team = 1; b.units[0].hp = 6; g.pieces[0].hp = 6; (b.units[0] as UnitaCarte).scudo = 0; g.scudi[0] = 0; z.start_turn(); ev = await fai({type = "charge", unit = z.id}); var urto: Dictionary = di(ev, "run_over")[0]
	ok("parte: chi c'era vola via e si rialza dove dicono le regole", b.units[0].cell == urto.to and b.units[0].cell != Vector2i(2, 9) and "CARICA" in scritte and "TRAVOLTO" in scritte and uguali() and g.pieces[0].corpo == null)
	ok("lui sbatte e resta stordito, senza corsia", di(ev, "crash").size() == 1 and "STORDITO" in scritte and p.umore == PedinaRazza.Umore.STORDITO and g.razze._corsie.is_empty() and "STORDITO" in g._effetti(z)); ok("e chi si e preso il colpo si gira a guardarlo", p.visible and b.units[0].verso == z.cell - b.units[0].cell); ok("la spesa e volata davvero", g.effetti.danni != null and g.effetti.danni.rottami.lanciati > 4)
	z.start_turn(); g._allinea(); ok("passato il turno torna a spingere", p.umore == PedinaRazza.Umore.NORMALE)
	# uno che muore, e due morti in mezzo
	campo(); z = morto(T.CARRELLISTA, Vector2i(7, 9)); var v := morto(T.VAGANTE, Vector2i(5, 9)); v.hp = 1; pronti(z); g.pieces[v.id].hp = 1; b.units[0].hp = 1; g.pieces[0].hp = 1; (b.units[0] as UnitaCarte).scudo = 0; g.scudi[0] = 0; z.carica = Vector2i.LEFT; g._allinea(); ev = await fai({type = "charge", unit = z.id})
	ok("travolge un morto e un soldato: cadono tutti e due nella casella giusta", di(ev, "run_over").size() == 2 and not v.is_alive() and not b.units[0].is_alive() and g.pieces[v.id].posa == "morto" and g.pieces[0].posa == "morto" and uguali()); await aspetta(60)
	ok("il corpo resta vicino alla sua casella", g.pieces[0].corpo != null and (g.pieces[0].corpo.busto() * Vector3(1, 0, 1)).length() < 0.95 and ((g.pieces[0].position - Mappa.at(b.units[0].cell)) * Vector3(1, 0, 1)).length() < 0.06)
	campo(); z = morto(T.CARRELLISTA, Vector2i(7, 9)); v = morto(T.GONFIO, Vector2i(5, 9)); pronti(z); z.carica = Vector2i.LEFT; g._allinea(); ev = await fai({type = "charge", unit = z.id}); await aspetta(30)
	ok("investe un gonfio: scoppia dove e caduto, a corsa finita", di(ev, "run_over").size() == 2 and di(ev, "burst").size() == 1 and not v.is_alive() and not g.pieces[v.id].visible and uguali())
	await abbatti(z); ok("quando muore il carrello resta rovesciato accanto a lui", (g.pieces[z.id] as PedinaRazza)._rovescio > 0.9)
	# contro una vetrina, e di guardia, e al buio
	campo(); z = morto(T.CARRELLISTA, Vector2i(7, 9)); pronti(z); var s := b.units[1] as UnitaCarte; z.carica = Vector2i.LEFT; s.guardia = true; var corsia := b.corsia_di(z)
	for c: Vector2i in Cpu.distances(b.board, [Vector2i(1, 9)] as Array[Vector2i]):   # un posto da cui lo vede entrare nella sua zona
		if b._chi_sta(c) not in [null, s] or c in corsia: continue
		s.cell = c; s.verso = Vector2i(1, 0)
		if not b._sorveglia(s, z.cell) and corsia.slice(0, 4).any(func(q: Vector2i) -> bool: return b._sorveglia(s, q)): break
	g.pieces[1].cell = s.cell; g.pieces[1].position = Mappa.at(s.cell); b._refresh_sight(); g._allinea(); ev = await fai({type = "charge", unit = z.id})
	ok("la guardia gli spara mentre passa, e tutto torna lo stesso", not di(ev, "shot").is_empty() and uguali())
	campo(); z = morto(T.CARRELLISTA, Vector2i(7, 9)); pronti(z); z.carica = Vector2i.LEFT; for u: UnitaCarte in b.living(0): u.verso = Vector2i(-1, 0); u.attorno = false
	b._refresh_sight(); g._allinea(); ok("nessuno lo guarda: niente corsia a terra", not g.pieces[z.id].visible and g.razze._corsie.is_empty()); ev = await fai({type = "charge", unit = z.id}); ok("anche se parte senza essere visto, alla fine tutto torna", uguali())
	# il finto morto
	campo(); z = morto(T.FINTO, Vector2i(3, 9)); pronti(z); p = g.pieces[z.id]; ok("finche nessuno lo smaschera ha nome, stemma e faccia di un vagante", z.nome() == "Vagante" and IconeMorti.di(z) == IconeMorti.di(morto(T.VAGANTE, Vector2i(12, 9))))
	await abbatti(z); ok("cade fra i cadaveri, e finge", z.finge and p.finge and p.visible and p.posa == "morto"); for i in 400: if not p.corpo.fermo: await process_frame
	p.cerca = Vector3.INF; var c0 := p.ossa.get_bone_pose_scale(Scheletro.CHS); var largo := 1.0
	for i in 60: p.respira(0.06); largo = maxf(largo, p.ossa.get_bone_pose_scale(Scheletro.CHS).z)
	ok("chi guarda bene vede che respira", p.corpo.fermo and c0.is_finite() and largo > 1.05); b.current_team = 0; for u: UnitaCarte in b.living(0): u.start_turn()
	ev = await fai({type = "loot", unit = 0, to = Vector2i(3, 9)}); var n: UnitaZombie = b.units[-1]
	ok("chi lo fruga si trova preso per le gambe", not di(ev, "grab").is_empty() and "PRESO PER LE GAMBE" in scritte and not p.visible and g.pieces[n.id].visible and n.smascherato and uguali()); ok("adesso ha il suo nome e il suo stemma", n.nome() == Zombie.TIPI[T.FINTO].nome and IconeMorti.di(n) != IconeMorti.di(z))
	# il coltello: su chi finge, su uno morto davvero, e se si aspetta troppo
	campo(); z = morto(T.FINTO, Vector2i(3, 9)); await abbatti(z); b.current_team = 0; for u: UnitaCarte in b.living(0): u.start_turn()
	g._select(0); g._refresh(); ok("accanto a un cadavere il tasto del coltello c'e", g.taglio.visible and g._da_finire() == Vector2i(3, 9)); scritte.clear(); await g._colpisci(null); ok("una coltellata e lo scopre: resta giu, e ha roba addosso", "FINGEVA" in scritte and not z.finge and not (g.pieces[z.id] as PedinaRazza).finge and not z.tasche.is_empty() and uguali())
	ok("quel cadavere adesso e sicuro, e c'e scritto", g._dice_corpo(Vector2i(3, 9), 1) == "MORTO DAVVERO" and g._da_finire() == BattagliaTattica.NESSUNA and not g.taglio.visible)
	campo(); z = morto(T.VAGANTE, Vector2i(3, 9)); await abbatti(z); b.current_team = 0; for u: UnitaCarte in b.living(0): u.start_turn()
	g._select(0); scritte.clear(); await g._colpisci(null); ok("su uno morto davvero lo dice", "MORTO DAVVERO" in scritte and uguali())
	campo(); z = morto(T.FINTO, Vector2i(4, 9)); await abbatti(z); ev = []; b._nuova_orda(ev); g._nuovi(); g.busy = true; await g._play(ev); g.busy = false; ok("con l'orda dopo si alza da solo, davanti a chi guarda", di(ev, "gets_up").size() == 1 and "NON ERA MORTO" in scritte and not g.pieces[z.id].visible and uguali())
	campo(); z = morto(T.FINTO, Vector2i(4, 9)); await abbatti(z); for u: UnitaCarte in b.living(0): u.verso = Vector2i(-1, 0); u.attorno = false
	b._refresh_sight(); ev = []; b._nuova_orda(ev); g._nuovi(); scritte.clear(); g.busy = true; await g._play(ev); g.busy = false; var via: Dictionary = di(ev, "gets_up")[0]
	if 0 not in via.seen_by:
		ok("se nessuno guarda, non si sa: il cadavere sembra ancora li", g.pieces[z.id].visible and not g.pieces[-1].visible and "NON ERA MORTO" not in scritte)
		for u: UnitaCarte in b.living(0): u.verso = Vector2i(1, 0)
		b._refresh_sight(); g._allinea(); ok("chi ci torna trova il posto vuoto", not g.pieces[z.id].visible and "NON C'È PIÙ" in scritte)
	else: ok("se nessuno guarda, non si sa: il cadavere sembra ancora li", false)
	# il bruciato
	campo(); z = morto(T.BRUCIATO, Vector2i(8, 9)); pronti(z); p = g.pieces[z.id]; ok("il bruciato brucia: fiamme, faville e una luce piccola", p._fuoco.size() == PedinaRazza.FUOCHI.size() and p._luce.omni_range < 3.0 and p._faville.emitting)
	var tutto := {ok = true, n = 0}; var spia := func() -> void:
		for c: Vector2i in g.battle.board.fuoco: if g.terreno.cose.has(["fuoco", c]): tutto.n += 1; tutto.ok = tutto.ok and p.position.distance_to(Mappa.at(c)) > 0.45
	process_frame.connect(spia); ev = await fai({type = "move", unit = z.id, to = Vector2i(5, 9)}); process_frame.disconnect(spia); var scia := di(ev, "trail").map(func(e: Dictionary) -> Vector2i: return e.to)
	ok("lascia il fuoco dove e gia passato, mai davanti a se", scia == [Vector2i(8, 9), Vector2i(7, 9), Vector2i(6, 9)] and tutto.ok and tutto.n > 0 and scia.all(func(c: Vector2i) -> bool: return g.terreno.cose.has(["fuoco", c]) and g.razze._bruciate.has(c)) and uguali())
	z.start_turn(); z.cell = Vector2i(3, 9); g.pieces[z.id].cell = z.cell; g.pieces[z.id].position = Mappa.at(z.cell); b._refresh_sight(); g._allinea(); ev = await fai({type = "bite", unit = z.id, target = 0}); ok("chi morde si ritrova il pavimento che brucia", "IL PAVIMENTO BRUCIA" in scritte and g.terreno.cose.has(["fuoco", b.units[0].cell]) and uguali())
	await abbatti(z); await aspetta(60); ok("quando cade si spegne lui, non il pavimento", p._ardore == 0.0 and not p._faville.emitting and g.terreno.cose.has(["fuoco", z.cell]))
	campo(); z = morto(T.BRUCIATO, Vector2i(8, 9)); g._allinea(); b.current_team = 0; scritte.clear(); ev = b.apply({type = "end_turn"}); g._nuovi(); g.busy = true; await g._play(ev); g.busy = false; ok("si consuma da solo, e si legge perche", "SI CONSUMA" in scritte and "-%d" % Bestiario.CONSUMA in scritte and "FUOCO" not in scritte)
	# chi entra e viene colpito nella stessa azione, perche la torretta spara subito, perde la vita una volta sola: se no sembra morto e invece morde
	campo(); var bo := b as BattagliaOndate; var feriti := 0; var caduti := 0; var giusti := true
	for i in 8:
		bo.torrette[Vector2i(5, 9)] = 8; ev = []; z = b._nuovo(T.VAGANTE, Vector2i(8, 9)); bo._sparano_le_torrette(ev); ev.append_array(b._refresh_sight()); g._nuovi(ev); g.busy = true; await g._play(ev); g.busy = false
		giusti = giusti and uguali() and g.pieces[z.id].hp <= z.hp; if not z.is_alive(): caduti += 1; continue
		feriti += int(z.hp < z.max_hp); z.hp = 0; g.pieces[z.id].hp = 0; g.pieces[z.id].visible = false
	ok("appena entrato e gia colpito dalla torretta (%d feriti, %d caduti): la vita la perde una volta sola" % [feriti, caduti], giusti and feriti > 0 and caduti > 0)
	# notti intere: i tre nuovi ci sono, e pezzi e regole coincidono sempre. Le mosse sono contate: cosi e la stessa notte su ogni computer
	for sd in [5, 12]:
		seed(sd); g.start(true); g._letto(); b = g.battle; var bot := CpuSuperstite.new(); var mosse := 0; var diversi := 0; var t0 := Time.get_ticks_msec(); Engine.time_scale = 30.0; var visti := {}
		while not b.is_over and mosse < 400 and Time.get_ticks_msec() - t0 < 80000:
			if g.busy: await process_frame; continue
			var a := bot.choose(b); mosse += 1
			if a.type == "end_turn": await g.end_turn()
			else: g.selected = a.unit; await g._act(a)
			for u in b.units.slice(5): visti[u.tipo] = true
			for i in 3: await process_frame
			if not g.pieces.all(func(q: Pedina) -> bool: var u := b.get_unit(q.unit_id); return maxi(q.hp, 0) == u.hp and (not u.is_alive() or q.cell == u.cell)): diversi += 1; print("diversi dopo ", a)
		ok("notte intera (%d azioni, orda %d, nuovi: %s): pezzi e regole coincidono sempre" % [mosse, (b as BattagliaOndate).ondata, PedinaRazza.SUE.filter(func(t: T) -> bool: return visti.has(t)).size()], diversi == 0 and mosse > 60)
		await aspetta(10)
	print("ERRORI: ", bad); quit(1 if bad else 0)
