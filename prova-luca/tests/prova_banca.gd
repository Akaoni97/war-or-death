extends SceneTree
## godot --headless --path . -s res://tests/prova_banca.gd
## Le regole del colpo in BANCA: pianta, combinazione, caveau, breccia, sacchi, allarme, rinforzi, soldi al Covo, e partite intere giocate da sole.
var bad := 0
var m: MappaBanca
func ok(n: String, v: bool) -> void: bad += int(not v); print("OK      " if v else "ERRORE  ", n)
func nuova(seme := 1, equip: Array = []) -> BattagliaBanca: return BattagliaEstrazione.crea(m.board, m.partenze[0], seme, "banca", equip) as BattagliaBanca
func un(b: Battle, i: int) -> UnitaEstrazione: return b.units[i] as UnitaEstrazione
func tipi(ev: Array[Dictionary]) -> Array: return ev.map(func(e: Dictionary) -> String: return e.type)
func metti(b: BattagliaBanca, i: int, c: Vector2i) -> UnitaEstrazione: var u := un(b, i); u.cell = c; u.ap = 2; u.has_shot = false; b._refresh_sight(); return u
func pulita(seme := 1) -> BattagliaBanca:
	var b := nuova(seme)
	for u in b.living(1): u.hp = 0
	b._refresh_sight(); return b
func vicina(b: BattagliaBanca, c: Vector2i) -> Vector2i:
	for d in Board.DIRS: if b.board.is_walkable(c + d) and not b.board.has_wall(c, c + d) and not b._is_occupied(c + d): return c + d
	return Vector2i(-1, -1)
## Fino al prossimo turno nostro, senza che nessuno faccia niente.
func giro(b: BattagliaBanca) -> Array[Dictionary]:
	var ev: Array[Dictionary] = []
	for k in 2: ev.append_array(b.apply({type = "end_turn"}))
	return ev

func _init() -> void:
	await process_frame
	Estrazione.usa("banca"); m = MappaBanca.new(); m.build_rules()
	mappa(); caveau(); breccia(); sacchi(); rinforzi(); casa(); partite()
	Estrazione.usa("uffici"); m.free(); print("BANCA: %s" % ("TUTTO OK" if bad == 0 else "%d ERRORI" % bad)); quit(mini(bad, 1))


func mappa() -> void:
	var b := nuova(); var da: Array[Vector2i] = [m.partenze[0][0]]; var fuori := Cpu.distances(b.board, da); var tutto := Cpu.distances(m.board, da)
	ok("si gioca su un tavolo 24x18 con tre piani", m.dimensione == Vector2i(24, 18) and [0, 1, 2].all(func(k: int) -> bool: return m.board.quote.values().has([1, 2, 4][k])))
	ok("quattro uscite raggiungibili senza sfondare niente", Estrazione.USCITE.size() == 4 and Estrazione.USCITE.all(func(u: Dictionary) -> bool: return u.celle.all(func(c: Vector2i) -> bool: return fuori.has(c) and (c.x in [0, 23] or c.y in [0, 17]))))
	ok("il caveau e chiuso da ogni parte finche non lo si apre", Banca.POSTI.keys().filter(func(c: Vector2i) -> bool: return Banca.DENTRO.has_point(c)).size() == 5 and range(16, 22).all(func(x: int) -> bool: return range(9, 14).all(func(y: int) -> bool: return not fuori.has(Vector2i(x, y)))))
	ok("e aperto ci si arriva, dalla porta e dalla breccia", tutto.has(Vector2i(18, 11)) and tutto.has(Vector2i(21, 11)) and not m.board.has_wall(Vector2i(15, 10), Vector2i(16, 10)))
	ok("la porta e larga due caselle", Banca.CAVEAU.size() == 2)
	ok("ogni posto si puo frugare: qualcuno ci sta accanto", Banca.POSTI.keys().all(func(c: Vector2i) -> bool: return Board.DIRS.any(func(d: Vector2i) -> bool: return tutto.has(c + d) and not m.board.has_wall(c, c + d))))
	ok("ogni mobile sta su un modello adatto", Banca.POSTI.keys().all(func(c: Vector2i) -> bool: return m.casse_carte.has(c)))
	var posti := {}
	for n in Banca.NEMICI: posti[n.cella] = true
	ok("ogni nemico ha una casella sua, e dalla partenza non se ne vede nessuno", posti.size() == Banca.NEMICI.size() and posti.keys().all(func(c: Vector2i) -> bool: return m.board.is_walkable(c) and tutto.has(c)) and b.visible_enemies(0).is_empty())
	var dove := {}
	for i in 60: dove[nuova(i).storia.cella] = true
	ok("la combinazione cambia posto, e ci si arriva sempre", dove.size() == 4 and dove.keys().all(func(c: Vector2i) -> bool: return Board.DIRS.any(func(d: Vector2i) -> bool: return tutto.has(c + d))) and nuova(9).storia.cella == nuova(9).storia.cella)


func caveau() -> void:
	var b := pulita(); var u := metti(b, 0, Vector2i(15, 10))
	ok("senza combinazione la porta non si apre", Vector2i(16, 10) not in b.sfondabili(u) and b.apply({type = "force", unit = 0, to = Vector2i(16, 10)}).is_empty() and u.ap == 2)
	ok("e nemmeno con le bombe", b._tiene(Banca.CAVEAU) and not b._tiene(Banca.BRECCIA))
	metti(b, 1, vicina(b, b.storia.cella)); b.apply({type = "search", unit = 1, to = b.storia.cella})
	ok("la combinazione non apre le uscite", b.chiave and not b.aperte() and not b.sirena); u = metti(b, 0, Vector2i(15, 10))
	var ev := b.apply({type = "force", unit = 0, to = Vector2i(16, 10)}); ok("con la combinazione si apre tutta, 1 azione, senza allarme", tipi(ev).has("caveau") and u.ap == 1 and not b.board.has_wall(Vector2i(15, 11), Vector2i(16, 11)) and not b.sirena)
	ok("la mappa di partenza non si sporca", not m.board.has_wall(Vector2i(15, 10), Vector2i(16, 10)))


func breccia() -> void:
	var b := pulita(); var u := metti(b, 0, Vector2i(22, 11)); u.ap = 1
	ok("la breccia chiede un turno intero", Vector2i(21, 11) not in b.sfondabili(u)); u.ap = 2
	var ev := tipi(b.apply({type = "force", unit = 0, to = Vector2i(21, 11)})); ok("si entra senza combinazione, ma suona subito", ev.has("breccia") and ev.has("sirena") and u.ap == 0 and b.sirena and b.aperte() and not b.breccia_chiusa() and b.caveau_chiuso())
	ok("e i rinforzi arrivano un turno prima", b.prossimi().fra == Banca.ONDATE[0].dopo - Banca.FRETTA)


func sacchi() -> void:
	var b := pulita(); b._tav().libera(Banca.CAVEAU); b.chiave = true; var u := metti(b, 0, Vector2i(17, 10)); var passo := u.passo(); ok("cinque sacchi, uscite chiuse", b.sacchi_dentro() == 5 and not b.aperte())
	u.mano.assign([Carte.Id.KIT, Carte.Id.KIT, Carte.Id.KIT]); ok("con le tasche piene non si prende: " + b.perche_no(u, Vector2i(17, 9)), b.apply({type = "search", unit = 0, to = Vector2i(17, 9)}).is_empty() and not b.sirena); u.mano.clear()
	var ev := tipi(b.apply({type = "search", unit = 0, to = Vector2i(17, 9)})); ok("il primo sacco fa suonare l'allarme e apre le uscite", ev.has("sacco") and ev.has("sirena") and u.sacco and b.aperte() and b.sacchi_dentro() == 4)
	ok("chi lo porta ha un passo e una tasca in meno", u.passo() == passo - 1 and u.tasche() == Estrazione.TASCHE - 1)
	u = metti(b, 0, Vector2i(19, 10)); ok("uno a testa", b.apply({type = "search", unit = 0, to = Vector2i(19, 9)}).is_empty())
	var v := metti(b, 1, Vector2i(18, 12)); ev = tipi(b.apply({type = "search", unit = 1, to = Vector2i(17, 13)})) if v.cell.distance_to(Vector2i(17, 13)) < 1.1 else []; v = metti(b, 1, Vector2i(17, 12)); ev = tipi(b.apply({type = "search", unit = 1, to = Vector2i(17, 13)})); ok("il secondo non fa ripartire l'allarme", v.sacco and not ev.has("sirena"))
	u = metti(b, 0, Vector2i(12, 11)); u.hp = 0; b._cade(u); metti(b, 2, Vector2i(12, 13)); ev = tipi(b.apply({type = "move", unit = 2, to = Vector2i(12, 12)})); ok("chi cade lo lascia a terra", ev.has("sacco_giu") and b.a_terra_sacchi == ({Vector2i(12, 11): 1} as Dictionary[Vector2i, int]) and not u.sacco)
	metti(b, 2, Vector2i(12, 12)); ev = tipi(b.apply({type = "move", unit = 2, to = Vector2i(12, 11)})); ok("e un compagno lo riprende passandoci sopra", ev.has("sacco") and un(b, 2).sacco and b.a_terra_sacchi.is_empty())
	metti(b, 2, Banca.USCITE[0].celle[0]); b.apply({type = "estrai", unit = 2}); ok("si esce col sacco", un(b, 2).uscito and b.sacchi_fuori() == 1); ok("e il conto lo sa", b.esiti()[2].sacco and not b.esiti()[0].sacco)


func rinforzi() -> void:
	var b := pulita(4); var n := b.units.size(); ok("i rinforzi non sono in campo finche non suona", b.living(1).is_empty() and b.prossimi().is_empty()); for k in 7: giro(b)
	ok("senza allarme non arriva nessuno", b.living(1).is_empty())
	b = pulita(4); b._suona(); var quando := []; var lati := {}
	for k in 7:
		for e in giro(b): if e.type == "rinforzi": quando.append([b.suona_da, e.chi.size()]); lati[e.lato] = true; ok("arrivano dal bordo, ognuno nella sua casella (%s)" % e.lato, e.chi.all(func(i: int) -> bool: return b.units[i].cell.x == 0 or b.units[i].cell.y in [0, 17]))
	ok("tre ondate quando devono %s, da tre lati diversi" % [quando], str(quando) == str(Banca.ONDATE.map(func(o: Dictionary) -> Array: return [o.dopo, o.quanti])) and lati.size() == 3 and b.units.size() == n)


func casa() -> void:
	Armadio.cartella = "user://prova_banca_armadio/"; DirAccess.make_dir_recursive_absolute(Armadio.cartella)
	for f in DirAccess.get_files_at(Armadio.cartella): DirAccess.remove_absolute(Armadio.cartella + f)
	var a := Covo.entra(); a.parte(); var e := []
	for i in 5: e.append({vivo = i < 3, sacco = i in [0, 1], arma = "", altra = "", roba = []})
	a.rientra(e); ok("due sacchi al Covo, e restano salvati", a.dollari == Covo.INIZIO + 1200 and a.ultimo_incasso == 1200 and Covo.entra().dollari == a.dollari and Covo.entra().colpi.get("banca") == 1)
	a = Covo.entra(); a.parte(); for x: Dictionary in e: x.sacco = false
	a.rientra(e); ok("la volta dopo, senza sacchi, quelli di prima ci sono ancora", Covo.entra().dollari == Covo.INIZIO + 1200 and a.ultimo_incasso == 0 and Covo.entra().colpi.get("banca") == 1)


func partite() -> void:
	var fuori := 0; var presi := 0; var rotte := 0; var turni := 0; var quante := 6
	for i in quante:
		var b := nuova(100 + i); var noi := BotBanca.new(["tutti", "uno", "breccia"][i % 3]); var loro := CpuEstrazione.new(); var passi := 0
		while not b.is_over and b.round_number < 80 and passi < 5000:
			passi += 1; if b.apply((noi if b.current_team == 0 else loro).choose(b)).is_empty(): rotte += 1; b.apply({type = "end_turn"})
		turni += b.round_number; fuori += b.usciti().size(); presi += b.sacchi_fuori(); ok("partita %d finita al turno %d, fuori %d, sacchi %d" % [i, b.round_number, b.usciti().size(), b.sacchi_fuori()], b.is_over)
	ok("nessuna mossa rifiutata, e qualcuno porta a casa i soldi (%d fuori, %d sacchi)" % [fuori, presi], rotte == 0 and fuori > 0 and presi > 0)
