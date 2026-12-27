extends SceneTree
## Il roster delle armi (carte/armeria.gd): numeri, chi porta cosa, scelta ricordata, regole in partita, silenziate, computer e online.
## I suoni e le ricariche li prova prova_armi.gd. Uso: godot --headless --path . -s tests/prova_armeria.gd
const P := preload("res://partita/partita_carte.gd")
const R := Unit.Role
## Marchi e modelli veri: non devono comparire in nessuna scritta delle armi.
const MARCHI := ["BERETTA", "GLOCK", "COLT", "BENELLI", "REMINGTON", "WINCHESTER", "MOSSBERG", "WALTHER", "RUGER", "SMITH", "WESSON", "SIG", "SAUER", "HECKLER", "KOCH", "UZI", "KALASHNIKOV", "FRANCHI", "TIKKA", "SAVAGE", "BARRETT", "BERGARA", "STEYR", "TAVOR", "MAUSER", "LUGER", "THOMPSON", "AK", "M4", "M16", "AR15", "MP5", "SPAS", "PPSH", "SKS", "AUG", "FAMAS", "SCAR", "GALIL", "VECTOR"]
var bad := 0


func ok(nome: String, cond: bool) -> void: bad += int(not cond); print("OK " if cond else "ERRORE ", nome)


## Due soldati uno davanti all'altro su un campo vuoto, gli altri lontani: spara il primo dei blu, prende il primo dei rossi.
func duello(ruolo: int, arma: String, lontano: int, riparo := false) -> BattagliaTelecamera:
	var t := TavolaCarte.new(Vector2i(30, 24)); if riparo: t.add_crate(Vector2i(4 + lontano, 5))
	var blu: Array = [ruolo] + Libreria.ELENCO.map(func(v: Dictionary) -> int: return v.ruolo).filter(func(r: int) -> bool: return r != ruolo).slice(0, 4)
	var b: BattagliaDeathmatch = P.crea(t, 7, [[Vector2i(5, 5), Vector2i(0, 20), Vector2i(1, 20), Vector2i(2, 20), Vector2i(3, 20)], [Vector2i(5 + lontano, 5), Vector2i(26, 22), Vector2i(27, 22), Vector2i(28, 22), Vector2i(29, 22)]], [], [blu, Battle.SQUAD])
	b.units[0].armamento = arma; b.units[0].ap = 2; b.units[0].has_shot = false; b._visible[0][5] = true; b.cadute = 1; return b   # cadute: con la prima cassa speciale gia aperta il rumore conta


## Il tiro all'ultima casella della gittata, dove tutte le armi finiscono fra 50 e 65 (carte/tiro.gd). Dietro una cassetta la distanza pesa meta.
func in_fondo(mira: int, cassetta := false) -> int:
	var cala := mira + 15 - clampi(mira - 15, 50, 65); return mira - 5 - snappedi(roundi(cala * 0.5), 5) if cassetta else mira + 15 - cala


func _init() -> void:
	await process_frame
	Libreria.file = "user://prova_armeria.cfg"; Mappa.file = "user://prova_armeria_mappa.cfg"
	for f in [Libreria.file, Mappa.file]: DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	# il roster
	var nomi: Array = Armeria.ARMI.keys(); ok("ventitre armi, sei famiglie, una sola nascosta: " + ", ".join(nomi), nomi.size() == 23 and nomi.filter(Armeria.nascosta).map(func(n: Variant) -> String: return str(n)) == [Punti.ORO] and range(Armeria.CLASSI.size()).all(func(c: int) -> bool: return nomi.any(func(n: String) -> bool: return Armeria.ARMI[n].classe == c)))
	var scritte := " ".join(nomi.map(func(n: String) -> String: return "%s %s" % [Armeria.ARMI[n].nome, Armeria.ARMI[n].dice])).to_upper(); var parole := scritte.replace(".", " ").replace(",", " ").replace(":", " ").split(" ", false)
	ok("nessun marchio e nessun modello vero nelle scritte", MARCHI.all(func(m: String) -> bool: return not m in parole))
	for r: int in Armeria.DI_SERIE:
		if r == R.DOG: continue   # il cane robot non spara: ha una riga solo perche ogni soldato ne vuole una
		var a: Dictionary = Armeria.arma("", r); ok("%s senza scelta gioca come prima: %s" % [Libreria.NOMI[r], a.nome], a.gittata == Unit.REACH[r] and a.passo == 0 and a.mira == Battle.HIT_CHANCE and a.danno == Battle.DAMAGE and a.coperto == Battle.DAMAGE_COVERED and not a.muta and r in a.chi and a.chi.all(func(x: int) -> bool: return Armeria.DI_SERIE[x] == Armeria.DI_SERIE[r]))
		ok("%s: %d armi fra cui scegliere, prima la sua" % [Libreria.NOMI[r], Armeria.di(r).size()], Armeria.di(r).size() >= 7 and Armeria.di(r)[0] == Armeria.DI_SERIE[r] and Armeria.di(r).all(func(n: String) -> bool: return Armeria.puo(r, n)))
		var uscite := {}; for d in 200: uscite[Armeria.a_caso(r, d)] = true
		ok("%s: il computer le pesca tutte, solo permesse" % Libreria.NOMI[r], uscite.size() == Armeria.di(r).size() and uscite.keys().all(func(n: String) -> bool: return Armeria.puo(r, n)))
	for n: String in nomi:
		var a: Dictionary = Armeria.ARMI[n]; var m := ArmaInMano.modello(n) if ResourceLoader.exists("res://operatori/armi/a_%s_m.res" % n) else null
		ok("%s: modello, punti, immagine, gesto, ferita" % n, m != null and m.get_meta("punti").size() == 14 and SceltaArma.immagine(n) != null and Corpo.MODI.has(a.ferita) and not Ricarica.di(a.gesto, m.get_meta("punti")).mani.is_empty())
		# ogni arma deve avere un perche: rispetto a quella di serie guadagna qualcosa e paga qualcosa
		for r: int in a.chi.filter(func(x: int) -> bool: return Armeria.DI_SERIE[x] != n): var s := Armeria.scarti(n, r); ok("%s in mano al %s: qualcosa in piu e qualcosa in meno %s" % [n, Libreria.NOMI[r], s.map(func(x: Array) -> String: return x[0])], s.any(func(x: Array) -> bool: return x[1]) and s.any(func(x: Array) -> bool: return not x[1]))
	# la scelta resta, e quella sbagliata non passa
	Libreria.armi = {}; Libreria.impugna(R.SNIPER, "nibbio"); Libreria.impugna(R.MEDIC, "nibbio"); Libreria.impugna(R.HEAVY, "molosso"); Libreria.armi = {}; Libreria.ricorda_armi()
	ok("scelta ricordata, il Medico non porta il fucile del Cecchino", Libreria.armi == {R.SNIPER: "nibbio", R.HEAVY: "molosso"})
	var c := ConfigFile.new(); c.load(Libreria.file); c.set_value("squadra", "armi", {"Cecchino": "bazooka", "Fantasma": "grillo", "Assalto": "volpe"}); c.save(Libreria.file); Libreria.ricorda_armi(); ok("file rovinato: resta solo cio che esiste", Libreria.armi == {R.ASSAULT: "volpe"})
	c.set_value("squadra", "armi", "volpe"); c.save(Libreria.file); Libreria.ricorda_armi(); ok("file sbagliato: di serie", Libreria.armi.is_empty())
	Libreria.sorteggio = false; ok("senza sorteggio l'avversario ha le armi di serie", Libreria.armamenti([Battle.SQUAD, Battle.SQUAD])[1].all(func(n: String) -> bool: return n == ""))
	# le regole leggono i numeri dell'arma
	for n: String in nomi:
		var a: Dictionary = Armeria.ARMI[n]; var r: int = a.chi[0]
		var b := duello(r, n, a.gittata); var u: UnitaCarte = b.units[0]; var t: Unit = b.units[5]; var p := b.preview_shot(u, t)
		var q := duello(r, n, a.gittata, true); var p2 := q.preview_shot(q.units[0], q.units[5])
		var l := duello(r, n, a.gittata + 1)
		ok("%s: %d%%, danno %d, dietro un riparo %d, fino a %d caselle" % [n, a.mira, a.danno, a.coperto, a.gittata], p.get("chance") == in_fondo(a.mira) and p.get("damage") == a.danno and p2.get("chance") == in_fondo(a.mira, true) and p2.get("damage") == a.coperto and l.preview_shot(l.units[0], l.units[5]).is_empty() and u.passo() == maxi(1, Unit.MOVE[r] + a.passo))
		u.cell = Vector2i(14, 12); u.ap = 1; ok("%s: %d caselle a movimento" % [n, u.passo()], b.vie_calme(u).keys().map(func(x: Vector2i) -> int: return absi(x.x - 14) + absi(x.y - 12)).max() == u.passo())
		ok("%s: di corsa al massimo %d" % [n, u.passo() + Andatura.slancio(u)], b.reachable(u).keys().map(func(x: Vector2i) -> int: return absi(x.x - 14) + absi(x.y - 12)).max() == u.passo() + Andatura.slancio(u))
		var e := duello(r, n, a.gittata); var ev: Array[Dictionary] = e.apply({type = "shoot", unit = 0, target = 5}); var spari := ev.filter(func(x: Dictionary) -> bool: return x.type == "shot")
		ok("%s: %s" % [n, "non la sente nessuno" if a.muta else "fa rumore"], spari.size() == 1 and e.allarme == (0 if a.muta else Allarme.SPARO))
	var g1 := duello(R.ASSAULT, "raganella", 3); ok("guardia e reazione seguono la mira", g1.units[0].mano_ferma(Carte.GUARDIA_PERCENTO) == 65 and duello(R.ASSAULT, "cinghiale", 3).units[0].mano_ferma(Reazione.PERCENTO) == 20)
	var g2 := duello(R.ASSAULT, "cinghiale", 3, true); (g2.units[0] as UnitaCarte).perforante = true; ok("PERFORANTE: il danno pieno di quell'arma", g2.preview_shot(g2.units[0], g2.units[5]).damage == 3)
	# l'arma speciale: 3 danni con qualunque arma, mira e gittata mai peggio di quella che si ha in mano, e solo finche ha colpi
	for w: Array in [["mastino", R.ASSAULT, 6, 75, 3, 2], ["talpa", R.ENGINEER, 6, 90, 3, 2], ["civetta", R.SNIPER, 10, 75, 3, 2], ["nibbio", R.SNIPER, 10, 75, 3, 2], ["locusta", R.ASSAULT, 6, 95, 3, 2]]:
		var d := duello(w[1], w[0], w[2]); var du: UnitaCarte = d.units[0]; du.arma = 1; var dp := d.preview_shot(du, d.units[5]); var dr := duello(w[1], w[0], w[2], true); (dr.units[0] as UnitaCarte).arma = 1; var rp := dr.preview_shot(dr.units[0], dr.units[5])
		d.apply({type = "shoot", unit = 0, target = 5})
		ok("arma speciale con %s sulle spalle: %d%%, danno %d e %d, %d caselle, si sente; poi torna la sua" % [w[0], w[3], w[4], w[5], w[2]], dp.get("chance") == in_fondo(w[3]) and dp.get("damage") == w[4] and rp.get("damage") == w[5] and d.allarme == Allarme.SPARO and du.arma == 0 and du.imbracciata() == Armeria.ARMI[w[0]])
	for n: String in nomi: var z := duello(Armeria.ARMI[n].chi[0], n, 2); if z.bersagli(z.units[0], Carte.Id.MIRA).is_empty(): ok("MIRA STABILE serve con ogni arma, da quando il riparo toglie mira: " + n, false)
	# il computer gioca con qualunque arma
	var m2 := Mappa.new(); m2.build_rules(); var finite := 0
	for k in 4:
		var schiere := [Libreria.a_caso(), Libreria.a_caso()]; var b := P.crea(TavolaCarte.da(m2.board), 700 + k, m2.partenze, Carte.CASSE, schiere); var cpu := [P.crea_cpu(0, m2.pattuglia), P.crea_cpu(1, m2.pattuglia)]; var passi := 0
		for u in b.units: u.armamento = Armeria.a_caso(u.role, k * 31 + u.id * 7)
		while not b.is_over and passi < 6000:
			passi += 1
			if b.apply(cpu[b.current_team].choose(b)).is_empty(): break
		finite += int(b.is_over)
	m2.free(); ok("4 partite del computer con armi a caso, tutte finite", finite == 4)
	# in partita: in mano a ognuno c'e la sua, e si legge
	Libreria.blu = [R.MEDIC, R.ASSAULT, R.ENGINEER, R.HEAVY, R.SNIPER]; Libreria.armi = {R.ASSAULT: "istrice", R.SNIPER: "nibbio", R.MEDIC: "civetta"}; Libreria.sorteggio = true; Sorteggio.attivo = false; seed(11)
	var g: Node = load("res://partita/partita.tscn").instantiate(); g.map = Mappa.new(); root.add_child(g); await process_frame; g.start(false)
	var volute := ["furetto", "istrice", "mulo", "orso", "nibbio"]
	ok("la pistola scelta sta nella fondina", g.battle.units[0].pistola == "civetta" and g.pieces[0].addosso.nome == "civetta")
	ok("ognuno con la sua arma, le regole e il modello", range(5).all(func(i: int) -> bool: return g.battle.units[i].arma_nome() == volute[i] and g.pieces[i].arma.nome == volute[i] and g.pieces[i].arma.mesh == ArmaInMano.modello(volute[i])))
	ok("l'avversario ha armi permesse", range(5, 10).all(func(i: int) -> bool: return Armeria.puo(g.battle.units[i].role, g.battle.units[i].arma_nome()) and g.pieces[i].arma.nome == g.battle.units[i].arma_nome()))
	g.viewer = g.battle.current_team; var mio: int = Battle.numero(g.viewer, 1); g._select(mio); g.hover = Vector2i(-1, -1); g._refresh(); var in_mano: Dictionary = g._sue(g.battle.units[mio])[0]; ok("si legge nella plancia: " + in_mano.voce.nome, g.vestito.plancia.stato().size() > 0 and g.cambio.visible and in_mano.voce.nome == g.battle.units[mio].imbracciata().nome and g.info.text == "")   # dalla v0.145 il nome non sta piu nella scritta
	var suo: Unit = g.battle.units[Battle.numero(1 - g.viewer, 4)]; g.battle._visible[g.viewer][suo.id] = true; g.hover = suo.cell; g._refresh(); ok("e si legge quella del nemico che si vede: " + g.info.text, suo.imbracciata().nome in g.info.text)
	# online: le armi viaggiano con le squadre e i due computer se ne accorgono se non sono uguali
	var prima: int = g._online_hash(); var era: String = g.battle.units[1].armamento; g.battle.units[1].armamento = "volpe"; var dopo: int = g._online_hash(); g.battle.units[1].armamento = era; ok("il controllo online vede un'arma diversa", prima != dopo and g._online_hash() == prima)
	var rete: Node = root.get_node_or_null("ReteOnline")
	if rete != null:
		var c0: Dictionary = rete.config; var m0: String = rete.modo; rete.modo = "coop"; var attiva: bool = rete.attivo; rete.attivo = true; rete.avviata = true; rete.config = {"armi": [["civetta", "volpe", "", "nibbio", "nibbio"], []], "squadre": [Libreria.blu, Battle.SQUAD]}; g.squadre = [Libreria.blu, Battle.SQUAD]; var v: Array = g._online_armi(); rete.modo = "deathmatch"; var pari: Array = g._online_armi(); rete.modo = m0; rete.config = c0; rete.attivo = attiva; rete.avviata = false
		ok("DeathMatch online: armi di serie per tutti e due", pari == [["", "", "", "", ""], ["", "", "", "", ""]])
		ok("in cooperativa online valgono quelle di chi crea la stanza, le vietate tornano di serie: %s" % [v], v == [["civetta", "volpe", "", "", "nibbio"], ["", "", "", "", ""]])
	var sq := SelezioneSquadra.new(); root.add_child(sq); await process_frame; Libreria.scegli([R.MEDIC, R.ASSAULT, R.ENGINEER, R.HEAVY, R.SNIPER]); Carriera.sbloccate(); Libreria.impugna(R.SNIPER, "nibbio")
	sq.apri("DEATHMATCH  ·  tu contro il computer"); Libreria.armi = {R.SNIPER: "nibbio"}; var sua: String = sq._arma(R.SNIPER).nome
	sq.apri("DEATHMATCH ONLINE  ·  uno contro l'altro"); Libreria.armi = {R.SNIPER: "nibbio"}; sq._apri_armi(4); ok("la scelta della squadra online mostra le armi di serie e non apre l'ARMERIA", sua == "NIBBIO" and sq._arma(R.SNIPER).nome == "AIRONE" and not sq.armeria.visible and "armi di serie" in sq._testo.text)
	sq.queue_free()
	g.queue_free(); await process_frame
	await _quadro()
	for f in [Libreria.file, Mappa.file]: DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	print("PROVA ARMERIA: ", "OK" if bad == 0 else "ERRORI %d" % bad); quit(bad)


## La vetrina dell'ARMERIA: con ogni arma testa e bocca della canna stanno nel quadro, a riposo, mentre ricarica e mentre spara.
func _quadro() -> void:
	Libreria.armi = {}; var v := SceltaArma.new(); root.add_child(v); await process_frame; var fuori: Array[String] = []; var peggio := 0.0; var cam := v._cam
	for r: int in Libreria.ELENCO.map(func(x: Dictionary) -> int: return x.ruolo):
		v.apri(r); await process_frame; var s := v.soldato
		for n: String in Armeria.di(r):
			v._sceglie(n)
			for i in 90:   # 45 di ricarica, 25 di riposo mentre gira, 20 che punta
				if i == 45 and s._gesto != null: s._gesto.custom_step(9.0)
				if i >= 45 and i < 70: v._ora = (i - 45) * 0.56
				if i == 70: s.pose("aim"); v._spara = true
				if s._gesto != null and s._gesto.is_valid(): s._gesto.custom_step(1.0 / 24.0)
				s._passo(1.0 / 24.0)
				for k in (3 if i >= 45 and i < 70 else 1): v._process(1.0 / 24.0)
				if i < 8 or (i >= 70 and i < 76): continue   # la camera si sta spostando
				var testa: Vector3 = s.ossa.global_transform * s.ossa.get_bone_global_pose(Scheletro.HEAD).origin
				for q: Vector3 in [s.bocca(), testa + Vector3(0.13, 0.1, 0), testa + Vector3(-0.13, 0.1, 0)]:
					var w: Vector3 = cam.get_camera_transform().affine_inverse() * q; var bordo := absf(w.x) / (-w.z * tan(deg_to_rad(cam.fov / 2.0)) * v._vetrina.size.x / v._vetrina.size.y); peggio = maxf(peggio, bordo)
					if bordo > 0.98 and not n in fuori: fuori.append(n)
			v._spara = false; s.pose("ready")
	ok("ARMERIA: testa e canna sempre nel quadro (al massimo %.2f del bordo) %s" % [peggio, fuori], fuori.is_empty()); v.queue_free(); await process_frame
