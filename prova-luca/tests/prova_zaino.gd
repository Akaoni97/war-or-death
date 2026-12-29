extends SceneTree
## Lo zaino da raccogliere (Luca, 28/12/2026): dove si trova, cosa tiene, come si usa, cosa succede a chi cade, il computer. Numeri in Zaino.
var bad := 0
const I := Carte.Id
func ok(n: String, v: bool) -> void:
	print("OK      " if v else "ERRORE  ", n)
	if not v: bad += 1
func di(ev: Array, tipo: String) -> Array: return ev.filter(func(e: Dictionary) -> bool: return e.type == tipo)
func lista(a: Array) -> Array[int]: var o: Array[int] = []; o.assign(a); return o


func zombie(s := 1) -> BattagliaMana: var m := MappaSupermercatoZombie.new(); m.build_rules(); return BattagliaMana.crea(m, m.tavola(m.board), s, Battle.SQUAD)


func _init() -> void:
	_numeri(); _dove(); _uso(); _cade(); _estrazione(); _computer()
	print("ERRORI: ", bad); quit(1 if bad else 0)


func _numeri() -> void:
	var u := UnitaCarte.new(0, 0, Unit.Role.ASSAULT, Vector2i.ZERO)
	ok("senza zaino non ci entra niente", not Zaino.entra(u, I.KIT)); u.ha_zaino = true; ok("con lo zaino si", Zaino.entra(u, I.KIT)); ok("una granata no", not Zaino.entra(u, I.GRANATA))
	u.zaino = lista([I.KIT, I.KIT, I.BIBITA, I.NASTRO]); ok("due uguali stanno nella stessa casella", Zaino.caselle(u.zaino).size() == 3)
	u.zaino = lista([I.KIT, I.KIT, I.BIBITA, I.NASTRO, I.RAZIONE]); ok("a quattro caselle piene non entra una cosa nuova", not Zaino.entra(u, I.PASTIGLIE)); ok("ma una uguale si", Zaino.entra(u, I.BIBITA)); ok("un terzo kit no", not Zaino.entra(u, I.KIT))
	u.zaino = lista([I.RAZIONE]); u.mano = lista([I.RAZIONE]); ok("il limite delle razioni conta mano e zaino insieme", not Scorte.ci_sta(u, I.RAZIONE))
	u.mano = lista([I.GRANATA, I.MIRA]); ok("posizioni", u.posizioni() == lista([0, 1, Zaino.DA]) and u.carta(Zaino.DA) == I.RAZIONE and u.carta(2) == -1 and u.carta(Zaino.DA + 1) == -1 and u.carta(-1) == -1 and u.trova(I.RAZIONE) == Zaino.DA)


func _dove() -> void:
	for caso in [["Supermercato", zombie], ["Presidio", func(s: int) -> BattagliaZombie: var m := MappaPresidio.new(); m.build_rules(); return BattagliaPresidio.crea(m, m.tavola(m.board), s, Battle.SQUAD)], ["Avamposto", func(s: int) -> BattagliaZombie: var m := MappaAvamposto.new(); m.build_rules(); return BattagliaFortezza.crea(m, m.tavola(m.board), s, Battle.SQUAD)]]:
		var posti := {}; var giusti := true
		for s in range(1, 9):
			var b: BattagliaZombie = caso[1].call(s); giusti = giusti and b.zaini_in.size() + b.zaini_fuori == Zaino.QUANTI and b.zaini_in.keys().all(func(c: Vector2i) -> bool: return b.casse.get(c, false))
			for c in b.zaini_in: posti[c] = b.posti[c]
		ok("%s: due a partita, in un posto che si apre %s" % [caso[0], posti], giusti)
	var b := zombie(); var c: Vector2i = b.zaini_in.keys()[0]; ok("al Supermercato sta negli armadietti", b.posti[c] == Bottino.VESTIARIO)
	var u := b.units[0] as UnitaCarte; _accanto(b, u, c); u.ap = 2; u.mano = lista([I.KIT, I.GRANATA])
	var ev := b.apply({type = "search", unit = 0, to = c}); ok("aprendolo lo trova", di(ev, "zaino_trovato").size() == 1 and u.ha_zaino and b.zaini_in.is_empty())
	ok("il kit passa da solo nello zaino, la granata resta in mano", u.mano == lista([I.GRANATA]) and u.zaino == lista([I.KIT]))
	var d := BattagliaDeathmatch; ok("il DeathMatch non ne ha", d != null and not FileAccess.get_file_as_string("res://carte/battaglia_deathmatch.gd").contains("_metti_zaini"))
	# addosso ai morti: escono tutti, prima o poi, e mai uno in piu
	var n := 0
	for i in 200:
		var x := b.units[0] as UnitaCarte; var e: Array[Dictionary] = [{type = "loot", unit = 0, to = x.cell, corpo = 9, seen_by = [0]}]; b._cerca_zaino(e); n += di(e, "zaino_trovato").size()
	ok("frugando i morti si trova l'altro, e poi basta", n == 1 and b.zaini_fuori == 0); ok("chi ne ha gia uno lo lascia ai suoi piedi", b.borse.has(u.cell) and b.borse_note.has(u.cell))


func _accanto(b: Battle, u: UnitaCarte, c: Vector2i) -> void:
	u.cell = c
	if not b.board.is_walkable(c): for d in Board.DIRS: if b.board.is_walkable(c + d) and not b.board.has_wall(c, c + d) and not b._is_occupied(c + d): u.cell = c + d; break


func _uso() -> void:
	var b := zombie(); var u := b.units[0] as UnitaCarte; u.ha_zaino = true; u.mano = lista([I.GRANATA, I.MIRA, I.MOLOTOV]); u.zaino = lista([I.KIT, I.KIT, I.RAZIONE]); u.hp = 1; u.ap = 2
	ok("una casella che non c'e: niente", b.apply({type = "card", unit = 0, card = Zaino.DA + 3, to = u.cell}).is_empty() and u.ap == 2)
	var ev := b.apply({type = "card", unit = 0, card = Zaino.DA, to = u.cell}); ok("il kit si usa dallo zaino con la mano piena", di(ev, "card").size() == 1 and u.hp > 1 and u.zaino.count(I.KIT) == 1 and u.mano.size() == 3)
	ok("e costa come sempre", u.ap == 2 - Carte.ELENCO[I.KIT].costo)
	var e2: Array[Dictionary] = []; u.zaino.clear(); u.hp = u.max_hp; b._carta_o(u, I.KIT, "benda", u.cell, e2); ok("a mano piena il kit trovato non va perso", di(e2, "drew").size() == 1); b._riponi(u); ok("e finisce nello zaino", u.zaino == lista([I.KIT]) and u.mano.size() == 3)
	u.ha_zaino = false; u.zaino.clear(); e2.clear(); b._carta_o(u, I.KIT, "benda", u.cell, e2); ok("senza zaino, a mano piena, come prima: una benda", di(e2, "drew").is_empty() and di(e2, "found_item").size() == 1)


func _cade() -> void:
	var b := zombie(); var u := b.units[0] as UnitaCarte; var x := b.units[1] as UnitaCarte; u.ha_zaino = true; u.zaino = lista([I.KIT, I.BIBITA]); u.mano = lista([I.GRANATA]); var qui := u.cell
	u.hp = 0; b._cade(u); ok("chi cade lascia lo zaino a terra", not u.ha_zaino and u.zaino.is_empty() and b.borse[qui] == [[I.KIT, I.BIBITA]]); ok("le altre carte restano a parte, come prima", b.zaini[qui] == [I.GRANATA])
	for d in Board.DIRS: if b.board.is_walkable(qui + d) and b._vicina(qui + d, qui) and not b._is_occupied(qui + d): x.cell = qui + d; break
	x.ap = 1; ok("un compagno accanto lo vede", qui in b.borse_vicine(x)); var ev := b.apply({type = "borsa", unit = 1, to = qui}); ok("e lo prende con un'azione, pieno", di(ev, "zaino_preso").size() == 1 and x.ha_zaino and x.ap == 0 and x.zaino == lista([I.KIT, I.BIBITA]) and b.borse.is_empty())
	x.ap = 1; b._posa_borsa(x.cell, []); ok("uno a testa", b.borse_vicine(x).is_empty() and b.apply({type = "borsa", unit = 1, to = x.cell}).is_empty())


func _estrazione() -> void:
	for st: Dictionary in Estrazione.STORIE + Rapine.FILA:
		var s: String = st.id; var luogo := Estrazione.dove(s); var m: Mappa = Rapine.mappa(luogo) if Rapine.e_un_colpo(luogo) else load("res://mappe/mappa_estrazione.gd").new(); m.build_rules(); Estrazione.usa(luogo)
		var via := BattagliaZombie.partenza(m.board); var b := BattagliaEstrazione.crea(m.board, via, 5, s); var loro := b.living(1).filter(func(u: UnitaCarte) -> bool: return u.ha_zaino)
		ok("%s: uno negli armadietti, uno in spalla a un nemico" % s, b.zaini_in.size() == 1 and loro.size() == 1 and b.genere_di(b.zaini_in.keys()[0]) == Estrazione.Genere.PROTEZIONE)
		var u := b.units[0] as UnitaCarte; u.ha_zaino = true; u.mano = lista([I.GRANATA, I.MIRA, I.PIASTRA]); var cura := b.casse.keys().filter(func(c: Vector2i) -> bool: return b.genere_di(c) == Estrazione.Genere.CURA)
		ok("  a tasche piene il pronto soccorso si apre lo stesso", b.perche_no(u, cura[0]) == ""); u.ha_zaino = false; ok("  senza zaino no", b.perche_no(u, cura[0]) != "")
		u.ha_zaino = true; u.zaino = lista([I.KIT]); (u as UnitaEstrazione).uscito = true; ok("  chi esce porta fuori anche lo zaino", b.esiti()[0].zaino == [I.KIT])


func _computer() -> void:
	var b := zombie(); var u := b.units[0] as UnitaCarte; u.ap = 2; b._posa_borsa(u.cell, [I.KIT]); b.borse_note[u.cell] = true
	for z in b.units: if z.team == 1: z.cell = Vector2i(0, 0); z.hp = 0
	b._refresh_sight(); var a := CpuSuperstite.new()._pensa(b, u); ok("il computer raccoglie lo zaino che ha ai piedi: %s" % a, a.get("type") == "borsa")
	b.apply({type = "borsa", unit = 0, to = u.cell}); u.sangue = 2; u.hp = 2; b.ferite[0] = {}; b.bende[0] = 0; for x in b.units: if x.team == 0: b.bende[x.id] = 0
	a = CpuSuperstite.new()._pensa(b, u); ok("e usa il kit che c'e dentro: %s" % a, a.get("type") == "card" and a.get("card") == Zaino.DA)
