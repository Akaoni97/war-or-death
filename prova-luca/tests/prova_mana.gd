extends SceneTree
## IL MANA DI SQUADRA, le regole: barra, cariche, scarto, dieci poteri, cane robot, ricariche. Numeri in Mana.
const T := Zombie.Tipo
const R := Unit.Role
const P := Mana.Potere
var m := MappaSupermercatoZombie.new(); var bad := 0
func ok(n: String, v: bool) -> void:
	print("OK      " if v else "ERRORE  ", n)
	if not v: bad += 1
func di(ev: Array, tipo: String) -> Array: return ev.filter(func(e: Dictionary) -> bool: return e.type == tipo)
func morto(b: BattagliaMana, t: T, c: Vector2i, vita := 0) -> UnitaZombie:
	var z := b._nuovo(t, c); z.verso = Vector2i(-1, 0)
	if vita > 0: z.max_hp = vita; z.hp = vita
	b._refresh_sight(); return z
func passa(b: BattagliaMana) -> Array[Dictionary]: return b.apply({type = "end_turn"})


## In (5, 5) quello col potere da provare, gli altri lontani; girati a est, orda in corso, mana pieno.
func campo(ruolo: int, altri := [Vector2i(4, 8), Vector2i(4, 9), Vector2i(4, 10), Vector2i(4, 11)]) -> BattagliaMana:
	var b := BattagliaMana.crea(m, m.tavola(m.board), 7, [ruolo, R.ASSAULT if ruolo != R.ASSAULT else R.SCOUT, R.MEDIC if ruolo != R.MEDIC else R.SCOUT, R.HEAVY if ruolo != R.HEAVY else R.SCOUT, R.SNIPER if ruolo != R.SNIPER else R.SCOUT])
	for i in 5: b.units[i].cell = Vector2i(5, 5) if i == 0 else altri[i - 1]; b.units[i].verso = Vector2i(1, 0)
	b.fase = b.Fase.ORDA; b.ondata = 1; b.in_arrivo.clear(); b.mana = Mana.MASSIMO; morto(b, T.VAGANTE, Vector2i(20, 1), 99); return b   # uno lontano: senza, l'orda sarebbe respinta


func _init() -> void:
	m.build_rules(); _barra(); _scarto(); _bombe(); _posati(); _persone(); _forza(); _ombra(); _cane(); _cariche(); _partite()
	print("ERRORI: ", bad); quit(1 if bad else 0)


func _barra() -> void:
	ok("ogni ruolo della squadra ha un potere suo", Mana.DI_CHI.size() == Mana.ELENCO.size() and Mana.DI_CHI.values().all(func(q: int) -> bool: return Mana.ELENCO.has(q)))
	ok("nessun potere costa piu di quanto tiene la barra", Mana.ELENCO.values().all(func(v: Dictionary) -> bool: return v.mana <= Mana.MASSIMO and v.cariche > 0 and v.massimo >= v.cariche))
	var b := BattagliaMana.crea(m, m.tavola(m.board), 3, Battle.SQUAD); ok("il primo round il mana e a zero, le cariche piene", b.mana == 0 and b.living(0).all(func(u: Unit) -> bool: return b.cariche[u.id] == Mana.ELENCO[Mana.di(u.role)].cariche))
	ok("a zero nessuno puo niente", b.living(0).all(func(u: UnitaCarte) -> bool: return b.bersagli_potere(u).is_empty() and b.manca(u).begins_with("mancano")))
	var ev := passa(b); ok("nel turno dei morti non sale", b.mana == 0 and di(ev, "mana").is_empty()); ev = passa(b); ok("al round dopo sale di %d" % Mana.A_ROUND, b.mana == Mana.A_ROUND and di(ev, "mana")[0].piu == Mana.A_ROUND and di(ev, "mana")[0].seen_by == [0])
	for u in b.living(0): u.hp = 99
	for i in 14: passa(b)
	ok("non va oltre %d" % Mana.MASSIMO, b.mana == Mana.MASSIMO or b.is_over)


func _scarto() -> void:
	var b := campo(R.ASSAULT); var u := b.units[0] as UnitaCarte; u.mano = [Carte.Id.SCATTO, Carte.Id.GRANATA] as Array[int]; u.ap = 0
	ok("col mana pieno non si scarta", b.apply({type = "scarta", unit = 0, card = 0}).is_empty()); b.mana = 1; var n := b.scarti[0].size(); var ev := b.apply({type = "scarta", unit = 0, card = 0})
	ok("scartare da %d e non costa azioni" % Mana.SCARTO, b.mana == 1 + Mana.SCARTO and u.mano == ([Carte.Id.GRANATA] as Array[int]) and u.ap == 0 and b.scarti[0].size() == n + 1 and ev[0].unit == 0)
	ok("solo carte che ha, solo nel suo turno", b.apply({type = "scarta", unit = 0, card = 1}).is_empty() and b.apply({type = "scarta", unit = 0, card = -1}).is_empty() and b.apply({type = "scarta", unit = 0}).is_empty()); b.current_team = 1; ok("e non in quello dei morti", b.apply({type = "scarta", unit = 0, card = 0}).is_empty())


func _bombe() -> void:
	var b := campo(R.ASSAULT); var u := b.units[0] as UnitaCarte; var a := morto(b, T.VAGANTE, Vector2i(8, 5), 9); var c := morto(b, T.VAGANTE, Vector2i(9, 5), 9)
	var t: Vector2i = b.bersagli_potere(u).filter(func(x: Vector2i) -> bool: return a.cell in b.area_granata(x) and c.cell in b.area_granata(x) and u.cell not in b.area_granata(x))[0]
	var ev := b.apply({type = "potere", unit = 0, to = t}); ok("granata: mana, carica e azione", b.mana == Mana.MASSIMO - 6 and b.cariche[0] == 1 and u.ap == 1); ok("e scoppia su tutti e due", a.hp < 9 and c.hp < 9 and di(ev, "potere")[0].quale == P.GRANATA and di(ev, "boom").size() == 1)
	ok("una seconda si, la terza no: e finito il mana", not b.apply({type = "potere", unit = 0, to = t}).is_empty() and b.mana == 0 and b.apply({type = "potere", unit = 0, to = t}).is_empty())
	b = campo(R.ASSAULT); u = b.units[0]; ok("troppo lontano o fuori mappa non parte", b.apply({type = "potere", unit = 0, to = Vector2i(5 + Carte.LANCIO + 1, 5)}).is_empty() and b.apply({type = "potere", unit = 0, to = Vector2i(-1, -1)}).is_empty() and b.apply({type = "potere", unit = 0}).is_empty() and b.mana == Mana.MASSIMO)
	u.ap = 0; ok("senza azioni no", b.manca(u) == "serve un'azione" and b.apply({type = "potere", unit = 0, to = Vector2i(8, 5)}).is_empty()); u.ap = 2; b.cariche[0] = 0; ok("senza cariche no", b.manca(u).begins_with("cariche") and b.apply({type = "potere", unit = 0, to = Vector2i(8, 5)}).is_empty())
	b = campo(R.GRENADIER); a = morto(b, T.VAGANTE, Vector2i(9, 5), 9); b.apply({type = "potere", unit = 0, to = Vector2i(9, 5)}); ok("lanciagranate: scoppia, e niente fuoco", a.hp == 9 - Carte.GRANATA_DANNO and b._tav().fuoco.is_empty() and b.cariche[0] == 2 and b.mana == Mana.MASSIMO - 4)
	b = campo(R.GRENADIER); u = b.units[0]; ok("arriva piu lontano che a mano, e non oltre", b.bersagli_potere(u).any(func(x: Vector2i) -> bool: return (x - u.cell).length_squared() > Carte.LANCIO ** 2) and b.bersagli_potere(u).all(func(x: Vector2i) -> bool: return (x - u.cell).length_squared() <= Mana.LANCIA_GITTATA ** 2))


func _posati() -> void:
	var b := campo(R.ENGINEER); var u := b.units[0] as UnitaCarte; var c := b.bersagli_potere(u)[0]; b.apply({type = "potere", unit = 0, to = c}); ok("torretta: accanto, carica, e ingombra", b.torrette.get(c, 0) == Ondate.TORRETTA_COLPI and b.board.is_crate(c) and (c - u.cell).length_squared() <= 2)
	var z := morto(b, T.VAGANTE, Vector2i(8, 5), 20); passa(b); ok("a fine turno spara", b.torrette.get(c, 0) < Ondate.TORRETTA_COLPI and z.is_alive())
	b = campo(R.SCOUT); u = b.units[0]; z = morto(b, T.VAGANTE, Vector2i(9, 5), 9); c = b.bersagli_potere(u).filter(func(x: Vector2i) -> bool: return (x - u.cell).length_squared() >= 9)[0]; b.apply({type = "potere", unit = 0, to = c}); ok("radiosveglia: lanciata lontano", b.sveglie.get(c, 0) == Ondate.SVEGLIA_TURNI and b.mana == Mana.MASSIMO - 3)


func _persone() -> void:
	var b := campo(R.MEDIC, [Vector2i(5, 7), Vector2i(4, 5), Vector2i(4, 10), Vector2i(4, 11)]); var u := b.units[0] as UnitaCarte; ok("cura: se stanno tutti bene non parte", b.bersagli_potere(u).is_empty() and b.apply({type = "potere", unit = 0}).is_empty() and b.mana == Mana.MASSIMO)
	for i in 5: b.units[i].hp = 1
	b.units[2].hp = b.units[2].max_hp - 1; var ev := b.apply({type = "potere", unit = 0}); ok("cura chi e entro %d, lui compreso, e mai oltre il massimo" % Mana.CURA_ENTRO, u.hp == 3 and b.units[1].hp == 3 and b.units[2].hp == b.units[2].max_hp and b.units[3].hp == 1 and di(ev, "heal").size() == 3)
	b = campo(R.COMMANDER, [Vector2i(7, 5), Vector2i(4, 9), Vector2i(4, 10), Vector2i(4, 12)]); u = b.units[0]; var x := b.units[1] as UnitaCarte; x.ap = 0; x.has_shot = true; b.apply({type = "potere", unit = 0, to = x.cell}); ok("ordine: un'azione in piu, e puo sparare di nuovo", x.ap == 1 and not x.has_shot and u.ap == 1)
	ok("non a se stesso, ne a chi e lontano", u.cell not in b.bersagli_potere(u) and Vector2i(4, 12) not in b.bersagli_potere(u))


func _forza() -> void:
	var b := campo(R.HEAVY); var u := b.units[0] as UnitaCarte; ok("spallata: senza morti davanti non parte", b.bersagli_potere(u).is_empty()); var z := morto(b, T.VAGANTE, Vector2i(6, 5), 9); var ev := b.apply({type = "potere", unit = 0, to = z.cell}); var v: Dictionary = ev[0].voli[0]
	ok("vola via lontano da chi spinge, e resta stordito", v.to == z.cell and z.soppresso and (z.cell - u.cell).length_squared() > 1 or v.urto); ok("il danno e quello detto, di piu se sbatte", 9 - z.hp == Mana.SPALLATA_DANNO + (Mana.SPALLATA_URTO if v.urto else 0) and ev[0].danni[z.id][0] == 9 - z.hp)
	b = campo(R.HEAVY); u = b.units[0]; var boss := morto(b, Bestiario.BOSS[0], Vector2i(6, 5)); var vita := boss.hp; b.apply({type = "potere", unit = 0, to = Vector2i(6, 5)}); ok("un boss la sente ma non si sposta", boss.cell == Vector2i(6, 5) and boss.hp == vita - Mana.SPALLATA_DANNO)
	b = campo(R.HEAVY); var p := morto(b, T.VAGANTE, Vector2i(6, 5), 9); var q := morto(b, T.VAGANTE, Vector2i(6, 6), 9); b.apply({type = "potere", unit = 0, to = Vector2i(6, 5)}); ok("due insieme, e mai nella stessa casella", p.hp < 9 and (q.hp < 9 or not b._accanto(Vector2i(5, 5), Vector2i(6, 6))) and p.cell != q.cell)
	b = campo(R.SNIPER); u = b.units[0]; var fila: Array = [7, 9, 10].map(func(k: int) -> UnitaZombie: return morto(b, T.VAGANTE, Vector2i(k, 5), 9)); ev = b.apply({type = "potere", unit = 0, to = Vector2i(7, 5)}); var linea := b.linea(Vector2i(5, 5), Vector2i(7, 5))
	ok("trapassa: tutti quelli in fila, %d danni, mai un mancato" % Mana.TRAPASSO_DANNO, fila.all(func(f: UnitaZombie) -> bool: return f.hp == (9 - Mana.TRAPASSO_DANNO if f.cell in linea else 9)) and ev[0].chi.size() >= 2)
	ok("si ferma ai muri", linea.all(func(c: Vector2i) -> bool: return b.board.has_line_of_sight(Vector2i(5, 5), c))); b = campo(R.SNIPER, [Vector2i(6, 5), Vector2i(4, 9), Vector2i(4, 10), Vector2i(4, 11)]); morto(b, T.VAGANTE, Vector2i(8, 5), 2); vita = b.units[1].hp; ev = b.apply({type = "potere", unit = 0, to = Vector2i(8, 5)})
	ok("i compagni in mezzo non si toccano, e chi cade cade", b.units[1].hp == vita and di(ev, "eliminated").size() == 1)


func _ombra() -> void:
	var b := campo(R.SHADOW); var u := b.units[0] as UnitaCarte; var z := morto(b, T.VAGANTE, Vector2i(6, 5), 9); b.current_team = 1; z.start_turn(); ok("prima la morderebbe", u in b.mordibili(z)); b.current_team = 0; b.apply({type = "potere", unit = 0})
	ok("sparita: nessuno la vede ne la morde", u.nascosto and b.vede_chi(z) != u and not b.visible_enemies(1).has(u) and b.bersagli_potere(u).is_empty()); b.current_team = 1; z.start_turn(); ok("accanto non la morde", u not in b.mordibili(z)); ok("e non le passano attraverso", not b.reachable(z).has(u.cell) and not b.board.is_crate(u.cell)); b.current_team = 0
	var vita := u.hp; passa(b); passa(b); ok("il primo round tiene", u.nascosto and u.hp == vita); passa(b); var ev := passa(b); ok("dopo %d round si rivede" % Mana.SPARITA, not u.nascosto and di(ev, "riappare").size() == 1 and u.hp == vita)
	b = campo(R.SHADOW); u = b.units[0]; z = morto(b, T.VAGANTE, Vector2i(6, 5), 9); b.apply({type = "potere", unit = 0}); ev = b.apply({type = "shoot", unit = 0, target = z.id}); ok("se spara si scopre", not u.nascosto and di(ev, "riappare")[0].perche == "attacco" and b.sparita.is_empty())


func _cane() -> void:
	var b := campo(R.HANDLER); var u := b.units[0] as UnitaCarte; var c := b.bersagli_potere(u)[0]; b.apply({type = "potere", unit = 0, to = c}); ok("cane: accanto, uno solo", b.cane.cell == c and b.cane.vita == Mana.CANE_VITA and b.bersagli_potere(u).is_empty()); b.mana = 12
	ok("ingombra, ma la tavola resta com'era", b._is_occupied(c) and not b.reachable(b.units[1]).has(c) and not b.board.is_crate(c)); var z := morto(b, T.VAGANTE, Vector2i(8, 5), 9); var ev := passa(b)
	ok("a fine turno corre e morde", di(ev, "cane_morde").size() == 1 and z.hp == 9 - Mana.CANE_MORSO and b._accanto(b.cane.cell, Vector2i(8, 5)) and b.cane.dura == Mana.CANE_ROUND - 1 and di(ev, "cane_va")[0].passi.size() <= Mana.CANE_PASSO)
	b.cane.cell = Vector2i(9, 9); z.cell = Vector2i(9, 10) if b._accanto(Vector2i(9, 9), Vector2i(9, 10)) else Vector2i(10, 9); for x in b.living(1): x.ap = 0
	z.start_turn(); z.soppresso = false; b.current_team = 1; b._refresh_sight(); var vita: int = b.cane.vita
	if b.cane_mordibile(z): var a := CpuOndate.new(1).choose(b); ok("senza altri accanto se la prendono con lui", a.type == "bite_cane"); ev = b.apply(a); ok("e lui si rompe un po'", di(ev, "cane_ferito").size() == 1 and (b.cane.is_empty() or b.cane.vita < vita) and b.apply(a).is_empty())
	else: ok("caselle di prova libere", false)
	ev = []; if not b.cane.is_empty(): b._ferisce_il_cane(99, -1, ev)
	ok("distrutto: sparisce", b.cane.is_empty() and di(ev, "cane_via")[0].rotto); b = campo(R.HANDLER); b.apply({type = "potere", unit = 0, to = b.bersagli_potere(b.units[0])[0]}); b.cane.dura = 1; ev = passa(b); ok("a batteria finita si spegne", b.cane.is_empty() and not di(ev, "cane_via")[0].rotto)


func _cariche() -> void:
	var b := campo(R.ASSAULT); var u := b.units[0] as UnitaCarte; var ev: Array[Dictionary] = []; for x in b.living(0): b.cariche[x.id] = b.massime(x)
	ok("tutti pieni: niente ricarica", not b._ricarica(u, 1, u.cell, ev) and ev.is_empty()); b.cariche[0] = 1; b.cariche[2] = 0
	b._ricarica(u, 3, u.cell, ev); ok("prima a chi la trova, poi a chi ne ha meno", b.cariche[0] == 3 and b.cariche[2] == 1 and di(ev, "found_item").all(func(e: Dictionary) -> bool: return e.cosa == "carica")); b.cariche[0] = 0; ev = []; b._trova(u, Ondate.CASSA, u.cell, ev)
	ok("i rifornimenti ne danno %d a chi apre" % Mana.NEI_RIFORNIMENTI, b.cariche[0] == Mana.NEI_RIFORNIMENTI)
	for x in b.living(0): b.cariche[x.id] = 0
	b.cariche[3] = b.massime(b.units[3]); ev = []; b._trova(u, Ondate.CASSA, u.cell, ev)
	ok("e a ogni compagno, se non e pieno", b.living(0).all(func(x: UnitaCarte) -> bool: return b.cariche[x.id] == (b.massime(x) if x.id == 3 else Mana.NEI_RIFORNIMENTI)) and di(ev, "found_item").filter(func(e: Dictionary) -> bool: return e.cosa == "carica").size() == 4 * Mana.NEI_RIFORNIMENTI)
	var viste := 0
	for i in 300: b.cariche[0] = 0; ev = []; b._trova(u, "scaffale", u.cell, ev); viste += int(ev.any(func(e: Dictionary) -> bool: return e.get("cosa", "") == "carica"))
	ok("frugando capita di rado (%d su 300)" % viste, viste > 5 and viste < 60)


## Partite intere del computer, con le squadre che hanno tutti e dieci i poteri: nessuna mossa rifiutata, i conti tornano sempre.
func _partite() -> void:
	var squadre := [Battle.SQUAD, [R.ASSAULT, R.MEDIC, R.HANDLER, R.GRENADIER, R.COMMANDER], [R.MEDIC, R.HEAVY, R.SCOUT, R.SHADOW, R.HANDLER]]; var rifiutate := 0; var usati := {}; var conti := true; var finite := 0
	for s in 3:
		var b := BattagliaMana.crea(m, m.tavola(m.board), 40 + s, squadre[s]); var c := [CpuSuperstite.new(), CpuOndate.new(s)]; var k := 0
		while not b.is_over and k < 4000:
			k += 1; var a: Dictionary = c[b.current_team].choose(b)
			if b.apply(a).is_empty(): rifiutate += 1; print("rifiutata ", a); break
			if a.type == "potere": usati[Mana.di(b.units[a.unit].role)] = true
			conti = conti and b.mana >= 0 and b.mana <= Mana.MASSIMO and b.living(0).all(func(x: UnitaCarte) -> bool: return b.cariche[x.id] <= b.massime(x) and b.bende[x.id] <= Scorte.medicine(x.role) and b.cariche_di(x) <= Cariche.MASSIMO) and b.cariche.values().all(func(n: int) -> bool: return n >= 0) and (b.cane.is_empty() or b.board.is_walkable(b.cane.cell))
		finite += int(b.is_over)
	ok("tre notti del computer coi poteri (%d diversi usati)" % usati.size(), finite == 3 and rifiutate == 0 and conti and usati.size() >= 7)
