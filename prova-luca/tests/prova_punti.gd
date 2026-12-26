extends SceneTree
## godot --headless --path . -s res://tests/prova_punti.gd
## I punti strategici: ci sono in ogni mappa, alla pari per le due squadre, danno quello che dicono, e senza di loro si gioca come prima.
const P := preload("res://partita/partita_carte.gd")
const M := [Unit.Role.ASSAULT, Unit.Role.MEDIC, Unit.Role.HEAVY, Unit.Role.SNIPER, Unit.Role.ENGINEER]
const CASSA := Vector2i(6, 5)
const FERMO := Vector2i(5, 5)
var bad := 0


func ok(n: String, v: bool) -> void: bad += int(not v); print("OK      " if v else "ERRORE  ", n)
func un(b: Battle, i: int) -> UnitaCarte: return b.units[i] as UnitaCarte
func uno(ev: Array[Dictionary], t: String) -> Dictionary:
	for e in ev: if e.type == t: return e
	return {}
func cerca(b: Battle, chi := 0, c := CASSA) -> Array[Dictionary]: return b.apply({type = "search", unit = chi, to = c})
func tutte() -> Array[String]:
	var v: Array[String] = []
	for r: Array in Carriera.ARMI: v.append_array(r)
	return v
func casse(m: Mappa) -> Array: return m.casse_carte if not m.casse_carte.is_empty() else Carte.CASSE
static func mappe() -> Array[Mappa]: return [Mappa.new(), MappaSupermercato.new(), MappaUffici.new(), MappaFavela.new(), MappaTrincee.new(), MappaOspedale.new()]


## Campo aperto con un mobile solo, di quel genere. Chi non serve sta chiuso oltre il muro.
func campo(genere: String, sd := 7, pool := tutte()) -> BattagliaPunti:
	var tav := TavolaCarte.new(Vector2i(30, 24)); var us: Array[Unit] = []
	for x in 30: tav.add_wall(Vector2i(x, 11), Vector2i(x, 12))
	for y in range(12, 24): tav.add_wall(Vector2i(14, y), Vector2i(15, y))
	tav.add_crate(CASSA)
	for id in Battle.IN_SQUADRA * 2: us.append(UnitaCarte.new(id, id / 5, M[id % 5], FERMO if id == 0 else Vector2i(2 + id % 5 * 2 + id / 5 * 16, 20)))
	for u: UnitaCarte in us: u.verso = Vector2i.RIGHT if u.team == 0 else Vector2i.LEFT
	var p := {casse = {}, bende = [], nascosti = [], motivi = {}}; var c: Array = []
	match genere:
		Punti.BENDE: p.bende = [CASSA]
		Punti.NASCOSTO: p.nascosti = [[CASSA]]
		_: p.casse[CASSA] = genere; c = [CASSA]
	var b := BattagliaPunti.new(tav, us, sd, 0, c, p); b.trovabili.assign(pool)
	for u: UnitaCarte in b.units: u.mano.clear()
	return b


func _init() -> void: await process_frame; _mappe(); _casse_(); _bende(); _nascosto(); _come_prima(); _computer(); _zombie(); print("PROVA PUNTI: ", "OK" if bad == 0 else "ERRORI %d" % bad); quit(bad)


func _mappe() -> void:
	for m in mappe():
		m.build_rules(); var p := Punti.di(m); ok("%s ha i suoi punti" % m.nome, not p.is_empty())
		if p.is_empty(): m.free(); continue
		var b := P.crea(TavolaCarte.da(m.board), 3, m.partenze, casse(m), [Battle.SQUAD, Battle.SQUAD], p) as BattagliaPunti; var tav := b.board as TavolaCarte; var passi := []
		for t in 2:
			var via: Array[Vector2i] = []; for u in b.units: if u.team == t: via.append(u.cell)
			passi.append(Cpu.distances(b.board, via))
		var arriva := func(c: Vector2i, t: int) -> int:
			var n := 99
			for x in range(-1, 2): for y in range(-1, 2):
				var v := c + Vector2i(x, y); if v != c and passi[t].has(v) and not tav.is_crate(v) and tav.muri_liberi(v, c): n = mini(n, passi[t][v])
			return n
		var generi := {}; for c in p.casse: generi[p.casse[c]] = generi.get(p.casse[c], 0) + 1
		ok("%s: infermeria, armeria e vestiario, una per parte almeno, e restano casse miste %s" % [m.nome, generi], [Punti.INFERMERIA, Punti.ARMERIA, Punti.VESTIARIO].all(func(g: String) -> bool: return generi.get(g, 0) >= 2 and generi[g] % 2 == 0) and p.casse.size() < casse(m).size() and p.casse.keys().all(func(c: Vector2i) -> bool: return c in casse(m)))
		var fuori: Array = p.bende.duplicate(); for n in p.nascosti: fuori.append_array(n)
		ok("%s: cassette e nascondigli su un mobile vero, uno diverso ciascuno, non su una cassa" % m.nome, fuori.all(func(c: Vector2i) -> bool: return tav.is_crate(c) and c not in casse(m) and fuori.count(c) == 1))
		ok("%s: ci si arriva da tutte e due le parti" % m.nome, (fuori + p.casse.keys()).all(func(c: Vector2i) -> bool: return arriva.call(c, 0) < 99 and arriva.call(c, 1) < 99))
		ok("%s: due nascondigli possibili, con la loro frase" % m.nome, p.nascosti.size() >= 2 and p.nascosti.all(func(n: Array) -> bool: return n.size() == 2 and p.motivi.get(n[0], "") != "" and p.motivi.get(n[1], "") != ""))
		# alla pari: i passi per arrivare al punto piu comodo di ogni genere
		var gruppi := {}; for c in p.casse: gruppi[p.casse[c]] = gruppi.get(p.casse[c], []) + [c]
		gruppi[Punti.BENDE] = p.bende; for i in p.nascosti.size(): gruppi["nascosto %d" % i] = p.nascosti[i]
		for g: String in gruppi:
			var d := range(2).map(func(t: int) -> int: return gruppi[g].map(func(c: Vector2i) -> int: return arriva.call(c, t)).min())
			ok("%s, %s: %d passi il blu, %d il rosso" % [m.nome, g, d[0], d[1]], absi(d[0] - d[1]) <= 4)
		m.free()
	var o := Punti.di(MappaOspedale.new()); var t := Punti.di(MappaTrincee.new()); var s := Punti.di(MappaSupermercato.new())
	ok("in proporzione: l'ospedale ha piu cure, le trincee piu armi", o.casse.values().count(Punti.INFERMERIA) > s.casse.values().count(Punti.INFERMERIA) and o.bende.size() > s.bende.size() and t.casse.values().count(Punti.ARMERIA) > s.casse.values().count(Punti.ARMERIA))


func _casse_() -> void:
	var kit := {}; var vesti := {}; var armi := {}
	for sd in 60:
		var b := campo(Punti.INFERMERIA, sd); cerca(b); var k: int = un(b, 0).mano[0]; kit[k] = kit.get(k, 0) + 1
		b = campo(Punti.VESTIARIO, sd); cerca(b); vesti[un(b, 0).mano[0]] = true
		b = campo(Punti.ARMERIA, sd); var e := uno(cerca(b), "arma_trovata"); armi[e.get("quale", "")] = true
	ok("infermeria: sempre un kit, quello chirurgico piu di rado %s" % kit, kit.size() == 2 and kit.get(Carte.Id.KIT, 0) > kit.get(Carte.Id.CHIRURGICO, 0) and kit.get(Carte.Id.CHIRURGICO, 0) > 0)
	ok("vestiario: solo roba da mettersi, tutta", vesti.size() == Punti.VESTI.size() and vesti.keys().all(func(k: int) -> bool: return k in Punti.VESTI))
	ok("armeria: sempre un'arma, mai una pistola, tutte quelle dell'Assalto %s" % [armi.keys()], armi.keys().all(func(n: String) -> bool: return Armeria.puo(Unit.Role.ASSAULT, n) and Armeria.ARMI[n].classe != Armeria.Classe.PISTOLA) and armi.size() == Armeria.di(Unit.Role.ASSAULT).filter(func(n: String) -> bool: return Armeria.ARMI[n].classe != Armeria.Classe.PISTOLA).size() - 1)
	var b := campo(Punti.ARMERIA, 7, [] as Array[String]); cerca(b); ok("niente di sbloccato: una carta d'attacco", un(b, 0).mano.size() == 1 and un(b, 0).mano[0] in Punti.ATTACCO)
	b = campo(Punti.ARMERIA); un(b, 0).altra = "volpe"; cerca(b); ok("chi ha gia due armi: una carta d'attacco", un(b, 0).mano.size() == 1 and un(b, 0).mano[0] in Punti.ATTACCO)
	b = campo(Punti.ARMERIA); un(b, 0).mano.assign([0, 0, 0]); ok("a mano piena l'arma si prende lo stesso", CASSA in b.casse_vicine(un(b, 0)) and not uno(cerca(b), "arma_trovata").is_empty())
	b = campo(Punti.INFERMERIA); un(b, 0).mano.assign([0, 0, 0]); var senza := cerca(b); ok("a mano piena il Kit no: solo i colpi", uno(senza, "drew").is_empty() and not uno(senza, "colpi").is_empty() and un(b, 0).mano.size() == 3)
	b = campo(Punti.INFERMERIA); cerca(b); un(b, 0).ap = 2; ok("una volta sola, e chi l'ha vista lo sa", cerca(b).is_empty() and b.vuote_note[0].has(CASSA) and not b.vuote_note[1].has(CASSA))
	b = campo(Punti.INFERMERIA); b.rifornimenti[CASSA] = Carte.Id.MIRA; cerca(b); ok("un rifornimento caduto li resta un rifornimento", un(b, 0).mano == ([Carte.Id.MIRA] as Array[int]) and b.genere(CASSA) == "")


func _bende() -> void:
	var b := campo(Punti.BENDE); var u := un(b, 0)
	ok("chi sta bene non le apre", b.casse_vicine(u).is_empty() and cerca(b).is_empty() and u.ap == 2)
	u.hp -= 2; u.sangue = 3; u.mano.assign([0, 0, 0]); var h := u.hp; var e := uno(cerca(b), "bende")
	ok("ferito: +%d vita, il sangue si ferma, 1 azione, anche a mano piena" % Punti.BENDE_VITA, u.hp == h + Punti.BENDE_VITA and e.get("amount") == Punti.BENDE_VITA and u.sangue == 0 and u.ap == 1 and u.mano.size() == 3)
	ok("finite: una volta sola", b.casse_vicine(u).is_empty() and b.vuote_note[0].has(CASSA))
	b = campo(Punti.BENDE); un(b, 0).sangue = 2; ok("a vita piena ma col sangue che cola servono", uno(cerca(b), "bende").get("amount", -1) == 0 and un(b, 0).sangue == 0)
	b = campo(Punti.BENDE); ok("le vedono tutti sulla mappa", b.noto(0, CASSA) and b.noto(1, CASSA))


func _nascosto() -> void:
	var b := campo(Punti.NASCOSTO); var u := un(b, 0)
	ok("lo scopre chi ci passa accanto, l'altra squadra no", b.noto(0, CASSA) and not b.noto(1, CASSA))
	var e := uno(cerca(b), "arma_trovata"); ok("dentro c'e la pistola d'oro: va nella fondina, il fucile resta in mano", e.get("quale") == Punti.ORO and u.pistola == Punti.ORO and u.arma_nome() == "mastino" and u.altra == "" and u.ap == 1)
	b = campo(Punti.NASCOSTO); un(b, 0).pistola = Punti.ORO; ok("a chi ne ha gia una d'oro non serve", b.casse_vicine(un(b, 0)).is_empty())
	b = campo(Punti.NASCOSTO, 7, [] as Array[String]); ok("c'e anche per chi non ha sbloccato niente", uno(cerca(b), "arma_trovata").get("quale") == Punti.ORO)
	ok("la pistola d'oro non si sceglie, non si sblocca, non sta nelle altre casse", Armeria.nascosta(Punti.ORO) and Armeria.ARMI.keys()[-1] == Punti.ORO and Libreria.NOMI.keys().all(func(r: int) -> bool: return Punti.ORO not in Armeria.di(r)) and Punti.ORO not in tutte() and not Ondate.DA_ORDA.has(Punti.ORO))
	var m := MappaUffici.new(); m.build_rules(); var usciti := {}
	for sd in 30:
		var q := P.crea(TavolaCarte.da(m.board), sd, m.partenze, casse(m), [Battle.SQUAD, Battle.SQUAD], Punti.di(m)) as BattagliaPunti; var dove := q.sparsi.keys().filter(func(c: Vector2i) -> bool: return q.sparsi[c] == Punti.NASCOSTO); usciti[str(dove)] = dove.size()
	ok("il posto cambia da una partita all'altra, uno per parte %s" % [usciti], usciti.size() == 2 and usciti.values().all(func(n: int) -> bool: return n == 2)); m.free()


## Con la tabella vuota i dadi e la partita sono quelli di BattagliaArmi.
func _come_prima() -> void:
	var m := MappaUffici.new(); m.build_rules(); var fatte := []
	for quale in 2:
		var us: Array[Unit] = []; seed(4)
		for id in Battle.IN_SQUADRA * 2: us.append(UnitaCarte.new(id, Battle.lato(id), Battle.SQUAD[Battle.posto(id)], m.partenze[Battle.lato(id)][Battle.posto(id)]))
		Vista.schiera(us); var tav := TavolaCarte.da(m.board); var b: BattagliaArmi = BattagliaMunizioni.new(tav, us, 11, 0, casse(m)) if quale == 0 else BattagliaPunti.new(tav, us, 11, 0, casse(m)); b.trovabili = tutte()
		var ai := [P.crea_cpu(0, m.pattuglia), P.crea_cpu(1, m.pattuglia)]; var storia := []
		for k in 400:
			if b.is_over: break
			var a: Dictionary = ai[b.current_team].choose(b); storia.append(str(a)); b.apply(a)
		fatte.append(storia)
	ok("senza punti la partita e identica (%d mosse)" % fatte[0].size(), fatte[0] == fatte[1] and fatte[0].size() > 40); m.free()


func _computer() -> void:
	var tav := TavolaCarte.new(Vector2i(30, 24)); var us: Array[Unit] = []
	for x in 30: tav.add_wall(Vector2i(x, 11), Vector2i(x, 12))
	for y in range(12, 24): tav.add_wall(Vector2i(14, y), Vector2i(15, y))
	tav.add_crate(CASSA); tav.add_crate(Vector2i(20, 5))
	for id in 10: us.append(UnitaCarte.new(id, id / 5, M[id % 5], Vector2i(12, 5) if id == 5 else Vector2i(2 + id % 5 * 2 + id / 5 * 16, 20)))
	var b := BattagliaPunti.new(tav, us, 3, 1, [], {casse = {}, bende = [CASSA], nascosti = [[Vector2i(20, 5)]], motivi = {}}); var u := un(b, 5); u.mano.clear(); var cpu := P.crea_cpu(1)
	ok("il computer sano non ci va, e non sa del nascondiglio", CpuPunti.idea(cpu, b, true).is_empty() and not b.noto(1, Vector2i(20, 5)))
	u.hp -= 2; var fatto := false
	for k in 6:
		var a := CpuPunti.idea(cpu, b, true)
		if a.is_empty(): break
		b.apply(a); fatto = fatto or a.type == "search"
		if u.ap < 1: u.ap = 2
	ok("ferito: ci va e si cura", fatto and u.hp == u.max_hp - 1)
	# partite intere: finiscono tutte, e i punti si usano. Al vestiario il computer passa in una partita su quindici: si gioca finche li ha usati tutti e tre, al massimo dieci giri di mappe.
	var usati := {}; var n := 0; var giocate := 0; var sale := mappe(); var servono := [Punti.INFERMERIA, Punti.ARMERIA, Punti.VESTIARIO]
	for m in sale: m.build_rules()
	for g in 10:
		if g >= 2 and servono.all(func(x: String) -> bool: return usati.get(x, 0) > 0): break
		for m in sale:
			seed(g); var q := P.crea(TavolaCarte.da(m.board), 500 + g, m.partenze, casse(m), [Battle.SQUAD, Battle.SQUAD], Punti.di(m)) as BattagliaPunti; q.trovabili = tutte(); Inizio.applica(q, m.nome, g % 2)
			var ai := [P.crea_cpu(0, m.pattuglia), P.crea_cpu(1, m.pattuglia)]; var k := 0
			while not q.is_over and k < 3000:
				var a: Dictionary = ai[q.current_team].choose(q); k += 1
				if a.type == "search": usati[q.genere(a.to)] = usati.get(q.genere(a.to), 0) + 1
				if q.apply(a).is_empty() and a.type != "end_turn": ok("%s: mossa rifiutata %s" % [m.nome, a], false); break
			n += int(q.is_over); giocate += 1
	for m in sale: m.free()
	ok("%d partite del computer finiscono, aperti %s" % [giocate, usati], n == giocate and giocate >= 12 and servono.all(func(x: String) -> bool: return usati.get(x, 0) > 0))


## Nella sopravvivenza zombie: armeria, vestiario e scrivania del capo sono sempre li.
func _zombie() -> void:
	var m := MappaSupermercatoZombie.new(); m.build_rules(); var fisse: Array = Bottino.FISSI[m.nome].keys(); var a_caso := {}; var sempre := true; var spazio := true
	var nuova := func(sd: int) -> BattagliaMana: return BattagliaMana.crea(m, m.tavola(m.board), sd, Battle.SQUAD)
	for sd in 20:
		var b: BattagliaMana = nuova.call(sd); sempre = sempre and fisse.all(func(c: Vector2i) -> bool: return b.posti[c] == Bottino.FISSI[m.nome][c] and b.casse[c] and b.board.is_crate(c)); var mil: Array = b.posti.keys().filter(func(c: Vector2i) -> bool: return b.posti[c] == Bottino.MILITARE)
		spazio = spazio and mil.size() == Bottino.CASSE; for c in mil: if c not in fisse: a_caso[c] = true
	ok("zombie: armeria, vestiario e scrivania del capo ogni notte allo stesso posto, le altre casse militari no (%d posti)" % a_caso.size(), sempre and spazio and a_caso.size() > 20)
	var b: BattagliaMana = nuova.call(3); var u := un(b, 0); var ev: Array[Dictionary] = []
	b._trova(u, Bottino.CAPO, u.cell, ev); ok("zombie: sotto la scrivania del capo la pistola d'oro, subito in mano al posto della pistola", b.pistole[0] == Punti.ORO and u.arma_nome() == Punti.ORO and Arsenale.nome_roster(ev[0].quale) == Punti.ORO)
	b.pulite = 9; var resta := true
	for i in 60: ev.clear(); b._arma_da_fuoco(u, 10, u.cell, ev); resta = resta and b.pistole[0] == Punti.ORO
	ok("zombie: nessuna pistola comune prende il suo posto", resta); b.pulite = 0; ev.clear(); u.scudo = 0; b.giubbotti[0] = 0
	b._trova(u, Bottino.VESTIARIO, u.cell, ev); ok("zombie: negli armadietti un giubbotto", b.giubbotti[0] > 0 and u.scudo > 0); var prima: int = b.bende[0]; ev.clear(); b._trova(u, Bottino.VESTIARIO, u.cell, ev); ok("zombie: chi ne ha gia uno buono prende una benda", b.bende[0] == prima + 1)
	ok("zombie: ogni posto ha un nome", Zombie.POSTI.keys().all(func(p: String) -> bool: return Bottino.nome(p) != "") and Bottino.NOMI.keys().all(func(p: String) -> bool: return p in Bottino.SICURI)); m.free()
