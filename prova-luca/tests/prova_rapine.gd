extends SceneTree
## godot --headless --path . -s res://tests/prova_rapine.gd
## Il BOTTINO: la fila dei colpi, il covo (soldi, colpi aperti, potenziamenti, spesa, chi cade), i potenziamenti in partita, le mappe del Negozietto e del Supermercato, e partite intere giocate da sole.
var bad := 0
func ok(n: String, v: bool) -> void: bad += int(not v); print("OK      " if v else "ERRORE  ", n)
func pulisci() -> void:
	Armadio.cartella = "user://prova_rapine_covo/"; DirAccess.make_dir_recursive_absolute(Armadio.cartella)
	for f in DirAccess.get_files_at(Armadio.cartella): DirAccess.remove_absolute(Armadio.cartella + f)
## Tornano in tanti, coi sacchi a chi dico io.
func rientro(c: Covo, luogo: String, vivi: Array, sacchi: Array) -> void:
	Estrazione.usa(luogo); c.parte(); c.rientra(range(5).map(func(i: int) -> Dictionary: return {vivo = i in vivi, sacco = i in sacchi, arma = c.fuori[i].arma if c.fuori.size() > i and c.fuori[i] is Dictionary else "", altra = "", roba = []}))


func _init() -> void:
	await process_frame; pulisci(); fila(); covo(); mercato(); doti()
	for r in Rapine.FILA.slice(0, 2): mappa(r)
	partite(); pulisci(); Estrazione.usa("uffici"); print("BOTTINO: %s" % ("TUTTO OK" if bad == 0 else "%d ERRORI" % bad)); quit(mini(bad, 1))


func fila() -> void:
	var f := Rapine.FILA; ok("tre colpi: negozietto, supermercato, banca", f.map(func(r: Dictionary) -> String: return r.id) == ["negozietto", "supercolpo", "banca"])
	ok("sempre piu ricchi e con piu sacchi", f[0].valore < f[1].valore and f[1].valore < f[2].valore and f[0].sacchi < f[1].sacchi and f[1].sacchi < f[2].sacchi)
	ok("quello che dice il foglio e vero: sacchi e guardie", f.all(func(r: Dictionary) -> bool: var d := Rapine.dati(r.luogo); return d.POSTI.values().count(Estrazione.Genere.SACCO) == r.sacchi and r.guardie == "%d guardie" % d.NEMICI.size()))
	ok("al negozietto cinque o sei guardie", Negozietto.NEMICI.size() in [5, 6]); ok("nell'Estrazione restano solo gli Uffici", Estrazione.STORIE.size() == 3 and not Estrazione.STORIE.any(func(s: Dictionary) -> bool: return Rapine.e_un_colpo(Estrazione.dove(s.id))))


func covo() -> void:
	var c := Covo.entra(); ok("la prima volta: qualche soldo, un colpo solo aperto", c.dollari == Covo.INIZIO and c.aperto("negozietto") and not c.aperto("supercolpo") and not c.aperto("banca") and c.prossimo() == "negozietto")
	rientro(c, "negozietto", [0, 1], []); ok("fuori senza sacchi non apre niente", c.dollari == Covo.INIZIO and not Covo.entra().aperto("supercolpo"))
	c.armi["mulo"] = 2; c.posti[0].arma = "mulo"; c.posti[2].arma = "mulo"; c.armi.erase("mulo"); c.livelli[2] = {vita = 2}; rientro(c, "negozietto", [0, 1], [0, 1])
	ok("due sacchi fuori: soldi in cassa e colpo dopo aperto", c.dollari == Covo.INIZIO + 300 and c.ultimo_incasso == 300 and c.aperto("supercolpo") and not c.aperto("banca") and c.prossimo() == "supercolpo")
	ok("chi cade perde la roba, non i potenziamenti", c.posti[2].arma == "" and c.posti[0].arma == "mulo" and c.livelli[2] == {vita = 2}); var d := Covo.entra()
	ok("chiuso e riaperto e tutto li", d.dollari == c.dollari and d.livelli[2] == {vita = 2} and d.colpi == c.colpi); rientro(d, "supercolpo", [3], [3]); ok("al supermercato un sacco vale di piu", d.ultimo_incasso == 300 and d.aperto("banca")); rientro(d, "negozietto", [1], [1])
	ok("un colpo gia fatto si rifa e paga ancora", d.ultimo_incasso == 150 and d.colpi.negozietto == 2); rientro(d, "banca", [], []); ok("se cadono tutti i soldi di casa non si toccano", d.dollari == Covo.INIZIO + 750 and d.ultimo_incasso == 0)
	Estrazione.usa("uffici"); var a := Armadio.apri(); a.soldi = 2; a.salva(); d = Covo.entra(); ok("i sacchi vecchi del Comando passano qui, una volta sola", d.dollari == Covo.INIZIO + 750 + 1200 or d.dollari == Covo.INIZIO + 1200); d.salva(); ok("   e non due", Armadio.apri().soldi == 0 and Covo.entra().dollari == d.dollari)
	ok("si scrivono cosi: %s" % Covo.scritti(12750), Covo.scritti(12750) == "$ 12.750" and Covo.scritti(90) == "$ 90")


func mercato() -> void:
	pulisci(); var c := Covo.entra(); c.dollari = 1000
	ok("i prezzi salgono di livello in livello", Covo.MODIFICHE.values().all(func(m: Dictionary) -> bool: return range(1, m.costi.size()).all(func(i: int) -> bool: return m.costi[i] > m.costi[i - 1])))
	ok("si compra per uno, e gli altri restano com'erano", c.potenzia(1, "mira") and c.dollari == 750 and c.doti(1) == {mira = 5} and c.doti(0).is_empty() and Covo.entra().doti(1) == {mira = 5})
	ok("il secondo livello costa di piu", c.costo(1, "mira") == 450 and c.potenzia(1, "mira") and c.dollari == 300); ok("senza soldi no", not c.potenzia(1, "mira") and c.dollari == 300 and c.livello(1, "mira") == 2)
	c.dollari = 99999; c.potenzia(1, "mira"); ok("c'e un tetto", c.costo(1, "mira") == -1 and not c.potenzia(1, "mira") and c.doti(1).mira == 15); c.dollari = 350
	ok("armi e roba vanno alla rastrelliera e sugli scaffali", c.compra_arma("volpe") and c.compra_roba(Carte.Id.GIUBBOTTO) and c.dollari == 0 and c.armi.volpe == 1 and c.roba[Carte.Id.GIUBBOTTO] == 1); ok("a tasche vuote niente", not c.compra_arma("civetta") and not c.compra_roba(Carte.Id.KIT))
	ok("si vende solo roba che esiste", Covo.ARMI.keys().all(func(n: String) -> bool: return Armeria.ARMI.has(n)) and not c.compra_arma("inventata"))
	ok("da un altro computer: niente numeri gonfiati", Covo.doti_pulite({mira = 900, vita = 2, volo = 3, danno = "9", passo = -4}) == {mira = 15, vita = 2} and Covo.doti_pulite("ciao") == {})


func doti() -> void:
	Estrazione.usa("negozietto"); var m := Rapine.mappa("negozietto"); m.build_rules(); var eq: Array[Dictionary] = []
	for i in 5: eq.append({arma = "", altra = "", roba = [], doti = {vita = 3, passo = 1, danno = 1, azione = 1} if i == 0 else {}})
	var b := BattagliaEstrazione.crea(m.board, m.partenze[0], 3, "negozietto", eq); var u: UnitaEstrazione = b.units[0]; var v: UnitaEstrazione = b.units[1]
	ok("chi li ha comprati entra in campo piu forte, gli altri no", u.hp == v.hp + 3 and u.passo() == v.passo() + 1 and u.doti.danno == 1 and v.doti.is_empty()); m.free()


func mappa(r: Dictionary) -> void:
	Estrazione.usa(r.luogo); var q := Rapine.dati(r.luogo); var m := Rapine.mappa(r.luogo); m.build_rules(); var da: Array[Vector2i] = [m.partenze[0][0]]
	var b := BattagliaEstrazione.crea(m.board, m.partenze[0], 1, r.id) as BattagliaBanca; var chiuso := Cpu.distances(b.board, da); var tutto := Cpu.distances(m.board, da); var n: String = r.titolo + ": "
	ok(n + "si entra da dove si arriva, e le uscite si raggiungono", Estrazione.USCITE.size() >= 3 and Estrazione.USCITE.all(func(u: Dictionary) -> bool: return u.celle.all(func(c: Vector2i) -> bool: return chiuso.has(c))))
	ok(n + "la stanza dei soldi e chiusa finche non la si apre", b.caveau_chiuso() and tutto.keys().any(func(c: Vector2i) -> bool: return q.DENTRO.has_point(c)) and not chiuso.keys().any(func(c: Vector2i) -> bool: return q.DENTRO.has_point(c)))
	ok(n + "ogni mobile si puo frugare", q.POSTI.keys().all(func(c: Vector2i) -> bool: return m.casse_carte.has(c) and Board.DIRS.any(func(d: Vector2i) -> bool: return tutto.has(c + d) and not m.board.has_wall(c, c + d))))
	ok(n + "le guardie che si vedono dai vetri sono lontane, e tutte raggiungibili", b.visible_enemies(0).all(func(u: Unit) -> bool: return m.partenze[0].all(func(c: Vector2i) -> bool: return absi(c.x - u.cell.x) + absi(c.y - u.cell.y) >= 8)) and q.NEMICI.all(func(x: Dictionary) -> bool: return tutto.has(x.cella)))
	ok(n + "ci sono medicine, armi e protezioni", [Estrazione.Genere.CURA, Estrazione.Genere.PROTEZIONE].all(func(g: int) -> bool: return q.POSTI.keys().any(func(c: Vector2i) -> bool: return b.genere_di(c) == g)) and q.POSTI.size() >= 8)
	var dove := {}; for i in 30: dove[(BattagliaEstrazione.crea(m.board, m.partenze[0], i, r.id) as BattagliaBanca).storia.cella] = true
	ok(n + "quello che apre la porta cambia posto (%d)" % dove.size(), dove.size() >= 2); m.free()


func partite() -> void:
	for r in Rapine.FILA.slice(0, 2):
		Estrazione.usa(r.luogo); var m := Rapine.mappa(r.luogo); m.build_rules(); var vinte := 0; var rotte := 0; var soldi := 0; var finite := 0
		for i in 5:
			var b := BattagliaEstrazione.crea(m.board, m.partenze[0], 300 + i, r.id) as BattagliaBanca; var noi := BotBanca.new("tutti"); var loro := CpuEstrazione.new(); var passi := 0
			while not b.is_over and b.round_number < 80 and passi < 4000:
				passi += 1; if b.apply((noi if b.current_team == 0 else loro).choose(b)).is_empty(): rotte += 1; b.apply({type = "end_turn"})
			finite += int(b.is_over); vinte += int(b.sacchi_fuori() > 0); soldi += b.sacchi_fuori() * r.valore
		ok("%s: 5 partite da sole, %d riuscite, %d finite, $ %d" % [r.id, vinte, finite, soldi], rotte == 0 and vinte >= 3); m.free()
