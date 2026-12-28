extends SceneTree
## godot --headless --path . -s res://tests/prova_estrazione.gd
## Le regole dell'Estrazione: mappa, bottino, chiave, uscite, nemici che aspettano, armadio, e partite intere giocate da sole.
var bad := 0
var m: MappaEstrazione
var STORIE: Array = Estrazione.STORIE.filter(func(s: Dictionary) -> bool: return Estrazione.dove(s.id) == "uffici")   # quella in Banca ha le sue prove: prova_banca.gd
func ok(n: String, v: bool) -> void: bad += int(not v); print("OK      " if v else "ERRORE  ", n)
func nuova(seme := 1, storia := "codici", equip: Array = []) -> BattagliaEstrazione: return BattagliaEstrazione.crea(m.board, m.partenze[0], seme, storia, equip)
func un(b: Battle, i: int) -> UnitaEstrazione: return b.units[i] as UnitaEstrazione
func tipi(ev: Array[Dictionary]) -> Array: return ev.map(func(e: Dictionary) -> String: return e.type)
func metti(b: BattagliaEstrazione, i: int, c: Vector2i) -> UnitaEstrazione: var u := un(b, i); u.cell = c; u.ap = 2; u.has_shot = false; b._refresh_sight(); return u
func accanto(b: BattagliaEstrazione, c: Vector2i) -> Vector2i:
	for d in Board.DIRS: if b.board.is_walkable(c + d) and not b.board.has_wall(c, c + d) and not b._is_occupied(c + d): return c + d
	return Vector2i(-1, -1)
## Via tutti i nemici, per provare una cosa alla volta.
func senza_nemici(b: BattagliaEstrazione) -> BattagliaEstrazione:
	for u in b.living(1): u.hp = 0
	b._refresh_sight(); return b

func _init() -> void:
	await process_frame
	m = MappaEstrazione.new(); m.build_rules()
	mappa(); bottino(); operatori(); uscire(); nemici(); casa(); partite()
	print("ESTRAZIONE: %s" % ("TUTTO OK" if bad == 0 else "%d ERRORI" % bad)); quit(mini(bad, 1))


func mappa() -> void:
	var uffici := MappaUffici.new(); uffici.build_rules()
	ok("la pianta e quella degli Uffici, muro per muro", m.dimensione == uffici.dimensione and m.board._walls.keys() == uffici.board._walls.keys() and m.board._crates.keys() == uffici.board._crates.keys())
	var b := nuova(); var tutto := Cpu.distances(m.board, [m.partenze[0][0]] as Array[Vector2i]); var fuori := Cpu.distances(b.board, [m.partenze[0][0]] as Array[Vector2i])
	ok("quattro uscite, una per lato, tutte raggiungibili senza sfondare niente", Estrazione.USCITE.size() == 4 and Estrazione.USCITE.all(func(u: Dictionary) -> bool: return u.celle.all(func(c: Vector2i) -> bool: return fuori.has(c) and (c.x in [0, 23] or c.y in [0, 15]))))
	ok("la chiave di ogni storia sta vicino al centro e ci si arriva", STORIE.all(func(s: Dictionary) -> bool: return Vector2(s.cella).distance_to(Vector2(11.5, 7.5)) <= 5.0 and m.board.is_crate(s.cella) and Board.DIRS.any(func(d: Vector2i) -> bool: return fuori.has(s.cella + d))))
	ok("le porte chiuse stanno dove c'era un passaggio", Estrazione.PORTE.all(func(p: Array) -> bool: return not m.board.has_wall(p[0], p[1]) and b.board.has_wall(p[0], p[1]) and fuori.has(p[0]) and not fuori.has(p[1])))
	ok("la mappa di partenza non si sporca giocando", m.board._walls.size() == uffici.board._walls.size())
	var posti := {}
	for n in Estrazione.NEMICI: posti[n.cella] = true
	ok("ogni nemico ha una casella sua, libera, e dalla partenza non se ne vede nessuno", posti.size() == Estrazione.NEMICI.size() and posti.keys().all(func(c: Vector2i) -> bool: return m.board.is_walkable(c)) and b.visible_enemies(0).is_empty())
	for g in ["archivio", "riunioni"]:
		var n := Estrazione.NEMICI.filter(func(x: Dictionary) -> bool: return x.gruppo == g); ok("dietro le porte di «%s» ce ne sono tre o quattro" % g, n.size() in [3, 4] and n.all(func(x: Dictionary) -> bool: return tutto.has(x.cella) and not fuori.has(x.cella)))
	uffici.free()


func bottino() -> void:
	var b := nuova(); var fuori := Cpu.distances(b.board, [m.partenze[0][0]] as Array[Vector2i]); var quarti := [0, 0, 0, 0]
	for c: Vector2i in Estrazione.POSTI:
		var g: int = Estrazione.POSTI[c]; quarti[int(c.x >= 12) + 2 * int(c.y >= 8)] += Estrazione.GENERI[g].pesa
		if m.board.cose.get(c, "") not in Estrazione.ADATTI[g]: ok("%s non puo stare in %s (%s)" % [Estrazione.GENERI[g].nome, m.board.cose.get(c, "niente"), c], false)
		if g == Estrazione.Genere.ARMA and Board.DIRS.any(func(d: Vector2i) -> bool: return m.board.is_walkable(c + d) and not m.board.has_wall(c, c + d) and fuori.has(c + d)): ok("arma lunga a portata di tutti in %s" % c, false)
	ok("ogni cosa sta nel mobile giusto, e le armi lunghe dietro una porta", bad == 0)
	print("        valore nei quattro quarti: ", quarti); ok("la roba e distribuita alla pari", quarti.max() - quarti.min() <= 1)
	for g: int in Estrazione.GENERI:
		var v: Dictionary = Estrazione.GENERI[g]
		for n: String in v.get("armi", []): if not Armadio.si_tiene(n): ok("arma del bottino sconosciuta: " + n, false)
		for id: int in v.get("carte", []): if not Carte.ELENCO.has(id): ok("roba del bottino sconosciuta", false)
	var diversi := {}
	for s in 12: var x := senza_nemici(nuova(s)); var u := metti(x, 0, accanto(x, Vector2i(16, 3))); x.apply({type = "search", unit = 0, to = Vector2i(16, 3)}); diversi[u.armamento] = true
	ok("in un cassetto ci sono sempre pistole, non sempre la stessa", diversi.size() > 1 and diversi.keys().all(func(n: String) -> bool: return n in Estrazione.GENERI[Estrazione.Genere.PISTOLA].armi))
	b = senza_nemici(nuova()); var u := metti(b, 0, accanto(b, Vector2i(0, 11))); ok("il distributore non serve a chi sta bene", Vector2i(0, 11) not in b.casse_vicine(u))
	u.hp = 3; b.apply({type = "search", unit = 0, to = Vector2i(0, 11)}); ok("a chi e ferito da vita subito, una volta sola", u.hp == 3 + Estrazione.SPUNTINO_VITA and Vector2i(0, 11) not in b.casse_vicine(u))
	u = metti(b, 1, accanto(b, Vector2i(10, 11))); u.mano.assign([0, 0, 0]); ok("con le tasche piene non si prende altro", b.casse_vicine(u).is_empty() and b.perche_no(u, Vector2i(10, 11)) != "")


func operatori() -> void:
	var b := nuova(); var nostri := b.living(0)
	ok("cinque operatori, tutti uguali nei numeri e tutti con la pistola di servizio", nostri.size() == 5 and nostri.all(func(u: UnitaEstrazione) -> bool: return u.hp == Estrazione.VITA and u.passo() == nostri[0].passo() and u.gittata() == nostri[0].gittata() and u.armamento == Estrazione.SERVIZIO and u.mano.is_empty() and u.scudo == 0 and u.dardi == 0 and u.colpi == [0, 0, 0]))
	ok("nessuna mossa speciale", nostri.all(func(u: UnitaEstrazione) -> bool: u.ap = 2; return b.posti_camera(u).is_empty() and not b.puo_sparire(u) and b.comandabili(u).is_empty() and b.posti_cane(u).is_empty() and b.medicabili(u).is_empty() and range(3).all(func(k: int) -> bool: return not b.puo_lanciare(u, k))))
	ok("e nessuno trapassa piu degli altri", Estrazione.ASPETTI.all(func(r: int) -> bool: return r not in Passante.RUOLI and r not in [Unit.Role.SHADOW, Unit.Role.HANDLER]))
	b = nuova(1, "codici", [{arma = "mulo", altra = "tasso", roba = [Carte.Id.KIT]}]); var u := un(b, 0); ok("chi si e vestito entra vestito", u.armamento == "mulo" and u.pistola == "tasso" and u.altra == "" and Array(u.mano) == [Carte.Id.KIT] and un(b, 1).armamento == Estrazione.SERVIZIO)
	ok("chi ha il fucile parte coi suoi colpi, gli altri senza", u.caricatore == Estrazione.COLPI and not b.senza_fine(u) and un(b, 1).caricatore == 0 and b.senza_fine(un(b, 1)))
	b._da_arma(un(b, 1), "volpe", Vector2i.ZERO); u = un(b, 1); ok("fucile trovato: in mano, coi suoi colpi, e la pistola di servizio nella fondina", u.armamento == "volpe" and u.pistola == Estrazione.SERVIZIO and u.caricatore == Estrazione.COLPI and b.posto_arma(u))
	var ev := b._da_arma(u, "tasso", Vector2i.ZERO); ok("la pistola va nella fondina al posto di quella, e le armi buone sono due", ev[0].fondina and u.armamento == "volpe" and u.pistola == "tasso" and not b.posto_arma(u) and b.armi_per(u).is_empty())
	u = un(b, 2); b._da_arma(u, "tasso", Vector2i.ZERO); b._da_arma(u, "mulo", Vector2i.ZERO); ok("pistola prima e fucile dopo: stesso risultato", u.armamento == "mulo" and u.pistola == "tasso" and u.altra == "" and BattagliaEstrazione.armi_buone(u) == ["mulo", "tasso"])
	u = un(b, 3); b._da_arma(u, "mulo", Vector2i.ZERO); b._da_arma(u, "volpe", Vector2i.ZERO); ok("due fucili: colpi in comune, mai sopra il massimo", u.armamento == "volpe" and u.altra == "mulo" and u.caricatore == Munizioni.MASSIMO)
	# le tasche: chi parte ha quello che ha preso dall'armadio, con qualunque seme (torretta e adrenalina delle altre modalita non ci si infilano)
	var pieno := range(5).map(func(_i: int) -> Dictionary: return {arma = "", altra = "", roba = [Carte.Id.KIT, Carte.Id.GRANATA]}); var uguali := true
	for seme in 40:
		var x := BattagliaEstrazione.crea(b.board, range(5).map(func(i: int) -> Vector2i: return b.units[i].casa), seme, "custode", pieno)
		for y: UnitaCarte in x.units: uguali = uguali and Array(y.mano) == ([Carte.Id.KIT, Carte.Id.GRANATA] if y.team == 0 else Estrazione.NEMICI[y.id - 5].tasche)
	ok("nelle tasche solo quello che si e portato, con quaranta semi", uguali)
	# casse militari e colpi
	b = senza_nemici(nuova()); var cassa: Vector2i = Vector2i(8, 0); u = metti(b, 0, accanto(b, cassa)); ev = b.apply({type = "search", unit = 0, to = cassa})
	ok("cassa militare: roba e colpi, che si tengono anche senza fucile", "colpi" in tipi(ev) and u.caricatore == Munizioni.CASSA and u.mano.size() == 1)
	b._da_arma(u, "mulo", Vector2i.ZERO); ok("e servono quando se ne trova uno", u.caricatore == mini(Munizioni.MASSIMO, Munizioni.CASSA + Estrazione.COLPI) and u.caricatore > Estrazione.COLPI)
	cassa = Vector2i(15, 0); u.caricatore = 1; u.mano.assign([Carte.Id.KIT, Carte.Id.KIT, Carte.Id.KIT]); metti(b, 0, accanto(b, cassa)); ev = b.apply({type = "search", unit = 0, to = cassa}); ok("a tasche piene solo i colpi", u.caricatore == 1 + Munizioni.CASSA and u.mano.size() == 3 and not b.casse[cassa])
	b = nuova(1, "codici", [{arma = "mulo", altra = "", roba = []}]); u = metti(b, 0, Vector2i(2, 6)); var t := un(b, 5); t.hp = 4; t.cell = Vector2i(2, 7); b._refresh_sight(); u.caricatore = 1; ev = b.apply({type = "shoot", unit = 0, target = 5})
	ok("finito l'ultimo colpo passa alla pistola di servizio, coi numeri di sempre", "a_secco" in tipi(ev) and u.in_pugno and u.imbracciata() == Armeria.ARMI[Estrazione.SERVIZIO])
	var lungo := un(b, 5 + Estrazione.NEMICI.find_custom(func(n: Dictionary) -> bool: return Munizioni.lunga(n.arma))); var prima: int = lungo.imbracciata().mira; lungo.in_pugno = true
	ok("anche i nemici hanno i colpi contati, e la pistola la usano male uguale", lungo.caricatore == Estrazione.COLPI and prima == lungo._arma.mira + Estrazione.NEMICO_MIRA and lungo.imbracciata().nome == "GRILLO" and lungo.imbracciata().mira == Armeria.ARMI.grillo.mira + Estrazione.NEMICO_MIRA)


func uscire() -> void:
	for s in STORIE:
		var b := senza_nemici(nuova(3, s.id)); var via: Vector2i = Estrazione.USCITE[0].celle[0]; metti(b, 0, via)
		var chiusa := b.apply({type = "estrai", unit = 0}).is_empty(); var u := metti(b, 1, accanto(b, s.cella)); var ev := b.apply({type = "search", unit = 1, to = s.cella})
		ok("%s: senza non si esce, trovata apre tutto e costa 1 azione" % s.id, chiusa and "chiave" in tipi(ev) and b.chiave and u.ap == 1 and u.mano.is_empty())
	var b := senza_nemici(nuova(1, "codici", [{arma = "mulo", altra = "", roba = [Carte.Id.GRANATA]}, {arma = "volpe", altra = "", roba = []}])); b.chiave = true
	ok("finire i nemici non chiude la partita", not b.is_over)
	metti(b, 0, Estrazione.USCITE[1].celle[0]); var ev := b.apply({type = "estrai", unit = 0}); ok("esce uno: la partita va avanti, lui non c'e piu", "estratto" in tipi(ev) and not b.is_over and b.living(0).size() == 4 and un(b, 0).hp > 0 and not b._is_occupied(Estrazione.USCITE[1].celle[0]))
	var x := un(b, 1); x.hp = 0; b._cade(x); for i in [2, 3, 4]: un(b, i).hp = 0; b._cade(un(b, i))
	var fine: Array[Dictionary] = []; b._muoiono([un(b, 4)], fine); ok("gli altri cadono: si e vinto lo stesso, ne e uscito uno", b.is_over and b.winner == 0)
	var e := b.esiti(); ok("chi e uscito tiene arma e tasche, chi e caduto niente", e[0].vivo and e[0].arma == "mulo" and Array(e[0].roba) == [Carte.Id.GRANATA] and not e[1].vivo and e[1].arma == "")
	b = senza_nemici(nuova()); for i in 5: un(b, i).hp = 0
	fine = []; b._muoiono([un(b, 0)], fine); ok("se non esce nessuno e persa", b.is_over and b.winner == 1)
	b = senza_nemici(nuova()); for i in 90: b.apply({type = "end_turn"})
	ok("nessun limite di round (%d), e i numeri vanno in fila" % b.round_number, not b.is_over and b.round_number == 46)


func nemici() -> void:
	var b := nuova(); var cpu := CpuEstrazione.new(); var fermi := {}
	for u: UnitaEstrazione in b.living(1): if u.modo != Estrazione.Modo.CACCIATORE: fermi[u.id] = u.cell
	ok("due soli vengono a cercare, gli altri aspettano", fermi.size() == Estrazione.NEMICI.size() - 2 and b.svegli.size() == 2)
	for i in 5: un(b, i).cell = Vector2i(i, 13) if i < 4 else Vector2i(2, 12)   # nascosti nelle scale
	for k in 12:
		b.apply({type = "end_turn"}); var g := 0
		while b.current_team == 1 and g < 60: g += 1; b.apply(cpu.choose(b))
		if b.svegli.size() > 2: break
	ok("chi e appostato non si muove finche nessuno lo disturba", fermi.keys().all(func(id: int) -> bool: return un(b, id).cell == fermi[id] or b.svegli.has(id)))
	b = nuova(); var porta: Array = Estrazione.PORTE[0]; var u := metti(b, 0, porta[0]); var prima := b.svegli.size(); ok("dietro la porta non si vede e non si passa", b.visible_enemies(0).is_empty() and not b.reachable(u).has(porta[1]))
	var ev := b.apply({type = "force", unit = 0, to = porta[1]}); ok("la porta va giu con 1 azione, e chi sta dentro si sveglia tutto insieme", "force" in tipi(ev) and u.ap == 1 and not b.board.has_wall(porta[0], porta[1]) and "sveglia" in tipi(ev) and b.svegli.size() == prima + 3)
	ok("gli altri gruppi no", b.living(1).all(func(x: UnitaEstrazione) -> bool: return b.aspetta(x) == (x.gruppo not in ["archivio", "ronda nord", "ronda sud"])))
	b = nuova(); var i := 0
	for n in Estrazione.NEMICI: if n.modo == Estrazione.Modo.IMBOSCATA: i += int(un(b, 5 + Estrazione.NEMICI.find(n)).guardia)
	ok("nei corridoi le imboscate hanno gia il fucile puntato", i == 2)
	# chi e appostato, sveglio, non insegue fino in fondo
	b = nuova(); for x: UnitaEstrazione in b.living(1): b.svegli[x.id] = true
	var troppo := false
	for k in 8:
		b.apply({type = "end_turn"}); var g := 0
		while b.current_team == 1 and not b.is_over and g < 200: g += 1; b.apply(cpu.choose(b))
		for x: UnitaEstrazione in b.living(1): if x.modo != Estrazione.Modo.CACCIATORE and Cpu.distances(b.board, [x.casa] as Array[Vector2i]).get(x.cell, 99) > Estrazione.GUINZAGLIO: troppo = true
		for q in 5: un(b, q).hp = Estrazione.VITA
	ok("svegli, restano vicino alla loro stanza: niente nuvola", not troppo)


func casa() -> void:
	Armadio.cartella = "user://prova_armadio/"; DirAccess.make_dir_recursive_absolute(Armadio.cartella)
	for f in DirAccess.get_files_at(Armadio.cartella): DirAccess.remove_absolute(Armadio.cartella + f)
	var a := Armadio.apri("Luca"); ok("armadio nuovo: vuoto, cinque posti", a.armi.is_empty() and a.roba.is_empty() and a.posti.size() == 5)
	a.armi = {"mulo": 1, "tasso": 2}; a.roba = {Carte.Id.KIT: 4}; ok("dare un'arma", a.dai_arma(0, "mulo") and a.posti[0].arma == "mulo" and not a.armi.has("mulo") and not a.dai_arma(1, "mulo"))
	ok("la seconda va in seconda, la terza la sostituisce", a.dai_arma(0, "tasso") and a.dai_arma(0, "tasso") and a.posti[0].altra == "tasso" and a.armi == {"tasso": 1})
	ok("tre tasche e basta", a.dai_roba(0, Carte.Id.KIT) and a.dai_roba(0, Carte.Id.KIT) and a.dai_roba(0, Carte.Id.KIT) and not a.dai_roba(0, Carte.Id.KIT) and a.roba[Carte.Id.KIT] == 1)
	ok("togliendo la prima, la seconda passa in mano", a.togli_arma(0, "arma") and a.posti[0].arma == "tasso" and a.posti[0].altra == "" and a.armi == {"tasso": 1, "mulo": 1})
	a.dai_arma(0, "mulo"); a.dai_arma(1, "tasso"); a.salva(); var c := Armadio.apri("Luca"); ok("riaperto e uguale", c.armi == a.armi and c.roba == a.roba and c.posti == a.posti)
	ok("ognuno ha il suo", Armadio.apri("Nicholas").posti[0].arma == "" and Armadio.apri("Nicholas").percorso() != a.percorso())
	var eq := a.parte(); ok("partiti: in casa quella roba non c'e piu", eq[0].arma == "tasso" and eq[0].altra == "mulo" and a.posti.all(func(p: Dictionary) -> bool: return p == Armadio.VUOTO) and Armadio.apri("Luca").fuori.size() == 5)
	var b := senza_nemici(nuova(1, "codici", eq)); b.chiave = true; un(b, 0).mano.append(Carte.Id.GRANATA) if un(b, 0).mano.size() < 3 else null; metti(b, 0, Estrazione.USCITE[0].celle[0]); b.apply({type = "estrai", unit = 0}); un(b, 1).hp = 0
	a.rientra(b.esiti()); c = Armadio.apri("Luca"); ok("torna solo quello di chi e uscito: il fucile dell'altro e perso", c.posti[0].arma == "mulo" and c.posti[0].altra == "tasso" and c.posti[0].roba.size() == 3 and c.posti[1] == Armadio.VUOTO and not c.armi.has("tasso") and c.conti == {spedizioni = 1, usciti = 1, caduti = 4})
	a.rientra(b.esiti()); ok("rientrare due volte non raddoppia niente", a.conti.usciti == 1)
	a.parte(); c = Armadio.apri("Luca"); ok("gioco chiuso a meta: quello di casa torna, una volta sola", c.recupera() and c.posti[0].arma == "mulo" and not c.recupera() and not Armadio.apri("Luca").recupera())
	a = Armadio.apri("Luca"); a.parte(); a.rientra([{vivo = true, arma = Estrazione.SERVIZIO, altra = "tasso", roba = []}]); ok("la pistola di servizio non entra nell'armadio", a.posti[0].arma == "tasso" and a.posti[0].altra == "")
	var f := FileAccess.open(a.percorso(), FileAccess.WRITE); f.store_string("[armadio]\narmi={\"mulo\": -3, \"inventata\": 9, \"grillo\": 2, \"volpe\": 1}\nroba=5\n[operatori]\nposti=[{\"arma\": 7}, 3]\n"); f.close()
	c = Armadio.apri("Luca"); ok("un file rovinato non regala niente e non blocca", c.armi == {"volpe": 1} and c.roba.is_empty() and c.posti[0] == Armadio.VUOTO)


func partite() -> void:
	var conti := {}
	for modo in ["dritto", "fruga", "porte"]:
		var vinte := 0; var salvi := 0; var armi := 0; var rifiutate := 0; var infinite := 0
		for s in 10:
			var b := nuova(s, STORIE[s % 3].id); var bot := BotEstrazione.new(modo != "dritto", modo == "porte"); var cpu := CpuEstrazione.new(); var k := 0
			while not b.is_over and b.round_number < 80 and k < 5000:
				k += 1; if b.apply((bot if b.current_team == 0 else cpu).choose(b)).is_empty(): rifiutate += 1; b.apply({type = "end_turn"})
			infinite += int(not b.is_over); vinte += int(b.winner == 0)
			for e in b.esiti(): if e.vivo: salvi += 1; armi += int(Armadio.si_tiene(e.arma)) + int(Armadio.si_tiene(e.altra))
		print("        %-7s vinte %d/10, usciti %.1f, armi a casa %.1f" % [modo, vinte, salvi / 10.0, armi / 10.0]); conti[modo] = [vinte, armi]
		ok("%s: nessuna mossa rifiutata e nessuna partita senza fine" % modo, rifiutate == 0 and infinite == 0)
	ok("prima mappa facile: andando dritti si esce quasi sempre", conti.dritto[0] >= 8)
	ok("frugare rende", conti.fruga[1] > conti.dritto[1]); ok("le porte sono un rischio vero, non una condanna", conti.porte[0] <= conti.dritto[0] and conti.porte[0] >= 2)
