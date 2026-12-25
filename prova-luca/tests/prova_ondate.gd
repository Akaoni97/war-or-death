extends SceneTree
## SOPRAVVIVENZA A ORDE, le regole: ondate contate, pausa, cassa, pistola, giubbotti, gadget, uscita. Numeri in Ondate.
const T := Zombie.Tipo
const G := Ondate.Gadget
var m := MappaSupermercatoZombie.new(); var bad := 0
func ok(n: String, v: bool) -> void:
	print("OK      " if v else "ERRORE  ", n)
	if not v: bad += 1
func nuova(s := 1) -> BattagliaOndate: return BattagliaOndate.crea(m, m.tavola(m.board), s, Battle.SQUAD)
func di(ev: Array, tipo: String) -> Array: return ev.filter(func(e: Dictionary) -> bool: return e.type == tipo)
func passa(b: BattagliaOndate) -> Array[Dictionary]: return b.apply({type = "end_turn"})
## Fa sparire tutti i morti, e chiede alle regole se l'orda e finita.
func strage(b: BattagliaOndate) -> Array[Dictionary]:
	b.in_arrivo.clear(); b._capi_ora = 0; var ev: Array[Dictionary] = []
	for z in b.living(1): z.hp = 0
	b._refresh_sight(); b._respinta(ev); return ev
func morto(b: BattagliaOndate, t: T, c: Vector2i) -> UnitaZombie: var z := b._nuovo(t, c); z.verso = Vector2i(-1, 0); b._refresh_sight(); return z


## Tre soldati fuori dai piedi, i primi due nelle caselle dette, tutti girati a est.
func campo(b: BattagliaOndate, a: Vector2i, c := Vector2i(4, 7)) -> void:
	var altri := [Vector2i(4, 9), Vector2i(4, 10), Vector2i(4, 11)]
	for i in 5: b.units[i].cell = [a, c][i] if i < 2 else altri[i - 2]; b.units[i].verso = Vector2i(1, 0)
	b._refresh_sight()


func _init() -> void:
	m.build_rules(); _orde(); _cassa(); _pistola(); _giubbotti(); _gadget(); _fine(); _numeri()
	print("ERRORI: ", bad); quit(1 if bad else 0)


func _orde() -> void:
	var b := nuova(); ok("si comincia in pausa, senza un morto in giro", b.fase == b.Fase.PAUSA and b.living(1).is_empty() and b.ondata == 0)
	ok("nella pausa d'inizio non si puo chiudere prima: e gia l'ultimo round", not b.puo_chiudere())
	var ev := passa(b); ok("finito il primo round entra la prima orda, e tutti sanno quanti sono", b.fase == b.Fase.ORDA and b.ondata == 1 and di(ev, "wave").size() == 1 and di(ev, "wave")[0].quanti == Ondate.quanti(1) and b.living(1).size() == Ondate.quanti(1))
	ok("entrano da un lato solo, e vanno dritti verso qualcuno", b.lati.size() == 1 and b.living(1).all(func(z: UnitaZombie) -> bool: return z.meta in b.living(0).map(func(u: Unit) -> Vector2i: return u.cell)))
	passa(b); passa(b); ok("finche ce n'e uno in piedi, non arriva altro", b.fase == b.Fase.ORDA and b.ondata == 1 and b.rimasti() <= Ondate.quanti(1) + 1)
	if b.current_team == 1: passa(b)
	b.units[0].hp = 2; ev = strage(b); ok("cade l'ultimo: orda respinta, pausa, e ognuno riprende fiato", di(ev, "cleared").size() == 1 and b.fase == b.Fase.PAUSA and b.pulite == 1 and b.units[0].hp == 2 + Ondate.RESPIRO)
	ok("il rumore si azzera", b.allarme == 0); var r := b.round_number
	passa(b); ok("il turno dei morti resta vuoto", b.living(1).is_empty() and b.fase == b.Fase.PAUSA); passa(b); ok("un round intero di pausa", b.round_number == r + 1 and b.fase == b.Fase.PAUSA)
	ev = passa(b); ok("poi la seconda", b.ondata == 2 and di(ev, "wave").size() == 1)
	passa(b); strage(b); ok("chi e pronto chiude prima", b.puo_chiudere()); ev = b.apply({type = "pronti"}); ok("e l'orda entra subito", b.ondata == 3 and b.fase == b.Fase.ORDA and di(ev, "wave").size() == 1)
	# morti nel turno loro: la pausa e il round dopo, intero
	b = nuova(2); passa(b); strage(b); ok("se cadono nel turno dei morti la pausa e il round dopo", b.current_team == 1 and b.riposo == Ondate.PAUSA); passa(b); ok("e quel round e libero", b.fase == b.Fase.PAUSA); passa(b); ok("e uno solo", b.fase == b.Fase.ORDA)
	# mandate, cani, boss
	b = nuova(3); b.ondata = 3; passa(b); var dentro := b.living(1).size(); ok("la quarta entra in due volte (%d di %d)" % [dentro, Ondate.quanti(4)], dentro < Ondate.quanti(4) and b.rimasti() == Ondate.quanti(4))
	passa(b); passa(b); ok("e la seconda volta sono tutti dentro", b.in_arrivo.is_empty())
	b = nuova(4); b.ondata = 4; ev = passa(b); ok("alla quinta c'e un boss", b.living(1).filter(func(z: UnitaZombie) -> bool: return z.boss()).size() == 1 and di(ev, "boss").size() == 1 and b.living(1).size() == Ondate.quanti(5))
	b.ondata = 9; strage(b); b.fase = b.Fase.PAUSA; b.riposo = 1; b.ondata = 9; b.current_team = 0; b._capi = Bestiario.BOSS.duplicate(); passa(b); passa(b); passa(b); ok("alla decima tutti e due", b.living(1).filter(func(z: UnitaZombie) -> bool: return z.boss()).size() == 2)
	# rumore
	b = nuova(5); b.ondata = 3; passa(b); passa(b); b.allarme = b.soglia; var prima := b.rimasti(); ev = passa(b); ok("rumore al massimo: entra tutto quello che manca, e due in piu", di(ev, "horde").size() == 1 and b.in_arrivo.is_empty() and b.rimasti() == prima + Ondate.RINFORZI.size() and b.allarme == 0)
	b = nuova(5); b.allarme = b.soglia; b.riposo = 2; ev = passa(b); ok("in pausa il rumore non chiama nessuno subito", b.living(1).is_empty() and di(ev, "horde").is_empty()); passa(b); passa(b); ok("ma l'orda dopo e piu grossa", b.rimasti() == Ondate.quanti(1) + 2)
	# tanti round
	b = nuova(6); passa(b); var fuori := b.living(1)[0]; for z in b.living(1): z.hp = 99; z.max_hp = 99
	for u in b.living(0): u.hp = 999; u.max_hp = 999
	var fila := true
	for i in 90: var c := b.round_number; var t := b.current_team; ev = passa(b); fila = fila and b.current_team != t and b.round_number == c + t and di(ev, "turn")[0].round == b.round_number
	ok("il conto dei round non si ferma a %d, e la partita non finisce a tempo" % BattagliaCarte.ROUND_MASSIMI, fila and not b.is_over and b.round_number > 40 and fuori.is_alive())


func _cassa() -> void:
	var prese := {}; var buone := true
	for s in 12:
		var b := nuova(s); passa(b); passa(b); b.ondata = 1 + s % 5; b.pulite = 0; var ev := strage(b); var e := di(ev, "crate")
		if e.is_empty(): buone = false; continue
		var c: Vector2i = e[0].cell; buone = buone and b.casse[c] and b.posti[c] == Ondate.CASSA and not b.board.is_walkable(c)
		var u := b.units[0] as UnitaCarte; for d in Board.DIRS: if b.board.is_walkable(c + d) and not b.board.has_wall(c, c + d) and not b._is_occupied(c + d): u.cell = c + d; break
		u.ap = 2; ev = b.apply({type = "search", unit = 0, to = c}); buone = buone and di(ev, "found_item").any(func(x: Dictionary) -> bool: return x.cosa == "colpi" and x.quanti == Ondate.CASSA_COLPI) and not b.casse[c]
		for x in di(ev, "found_item"): prese[[b.pulite % 2, x.cosa]] = true
		if b.pulite == 5: ok("dopo un boss la cassa ha tutto", di(ev, "found_item").any(func(x: Dictionary) -> bool: return x.cosa == "arma") and di(ev, "found_item").size() + di(ev, "drew").size() >= 4)
	ok("a ogni pausa una cassa, in un posto libero e raggiungibile, con colpi e benda", buone); ok("a turno un'arma o un giubbotto", prese.has([1, "arma"]) and prese.has([0, "giubbotto"]))


func _pistola() -> void:
	var b := nuova(); ok("si parte tutti con la pistola: stessa gittata, scudo zero, colpi senza fine", b.living(0).all(func(u: UnitaCarte) -> bool: return b.gittata(u) == Ondate.PISTOLA.gittata and u.scudo == 0 and b.carica(u) > 50 and b.colpi[u.id] == 0))
	campo(b, Vector2i(4, 5), Vector2i(4, 7)); b.units[2].cell = Vector2i(4, 12); var z := morto(b, T.BESTIONE, Vector2i(9, 5)); var u := b.units[0] as UnitaCarte
	var p := b.tiro_noto(u, z); ok("spara fino a cinque caselle", not p.is_empty() and p.damage == Ondate.PISTOLA.danno or p.get("damage", 0) == Ondate.PISTOLA.coperto); z.cell = Vector2i(10, 5); b._refresh_sight(); ok("e non a sei", b.tiro_noto(u, z).is_empty())
	z.cell = Vector2i(9, 5); b._refresh_sight(); b.apply({type = "shoot", unit = 0, target = z.id}); ok("sparare non consuma niente", b.carica(u) > 50 and u.has_shot)
	# i colpi vanno all'arma trovata
	b.fianco[0] = {quale = Arsenale.Arma.SILENZIATA, colpi = 3}; var ev: Array[Dictionary] = []; b._prende(u, "colpi", 4, u.cell, ev); ok("i colpi trovati vanno all'arma trovata", b.fianco[0].colpi == 7 and b.colpi[0] == 0)
	var s := b.units[1] as UnitaCarte; b._prende(s, "colpi", 2, s.cell, ev); ok("se non l'ha, li tiene da parte", b.colpi[1] == 2)
	var presto := true
	for i in 60: b.fianco[1] = {}; b.lame[1] = {}; b.pulite = 0; b._arma(s, s.cell, ev); presto = presto and b.fianco[1].is_empty()
	ok("alla prima orda si trovano solo armi da vicino", presto); var visti := {}
	for i in 120: b.fianco[1] = {}; b.lame[1] = {}; b.pulite = 3; b._arma(s, s.cell, ev); if not b.fianco[1].is_empty(): visti[b.fianco[1].quale] = b.fianco[1].colpi
	ok("piu avanti anche quelle da fuoco", visti.size() == 2 and b.colpi[1] == 0)


func _giubbotti() -> void:
	var b := nuova(); campo(b, Vector2i(4, 5)); var u := b.units[0] as UnitaCarte; var ev: Array[Dictionary] = []; b.pulite = 0; b._corazza(u, u.cell, ev)
	ok("alle prime orde il giubbotto e leggero", b.giubbotti[0] == Ondate.Giubbotto.LEGGERO and u.scudo == 2 and b.meno_passo(u) == 0); ev.clear(); b._corazza(u, u.cell, ev); ok("chi ce l'ha nuovo prende una benda", ev[0].cosa == "benda")
	ok("ferma il morso al busto", b._para(u, Ferite.Parte.BUSTO, ev).get("giubbotto", false) and b._para(u, Ferite.Parte.BRACCIA, ev).is_empty())
	b.giubbotti[0] = Ondate.Giubbotto.PESANTE; u.scudo = 4; ok("quello pesante rallenta", b.meno_passo(u) == 1); var vita := u.hp; u.subisci(5); ok("assorbe quattro danni, il quinto passa", u.scudo == 0 and u.hp == vita - 1); ok("sfondato non pesa e non para piu", b.meno_passo(u) == 0 and b._para(u, Ferite.Parte.BUSTO, ev).is_empty())
	var pesanti := 0; b.pulite = 6
	for i in 40: u.scudo = 0; b._corazza(u, u.cell, ev); pesanti += int(b.giubbotti[0] == Ondate.Giubbotto.PESANTE)
	ok("piu avanti se ne trovano di pesanti", pesanti > 8 and pesanti < 32)


func _gadget() -> void:
	var b := nuova(7); passa(b); passa(b); for z in b.living(1): z.hp = 0
	b.in_arrivo.append(T.VAGANTE); campo(b, Vector2i(4, 5)); var u := b.units[0] as UnitaCarte; u.ap = 2; b.gadget[0] = [G.ADRENALINA, G.SVEGLIA]
	ok("chi non ce l'ha non lo usa", b.apply({type = "gadget", unit = 1, quale = G.ADRENALINA}).is_empty() and b.apply({type = "gadget", unit = 0, quale = G.TORRETTA, to = Vector2i(5, 5)}).is_empty())
	u.ap = 0; b.apply({type = "gadget", unit = 0, quale = G.ADRENALINA}); ok("l'adrenalina da un'azione anche a chi le ha finite, e si consuma", u.ap == 1 and b.gadget[0] == [G.SVEGLIA])
	var z := morto(b, T.VAGANTE, Vector2i(9, 5)); var c := Vector2i(8, 7); ok("la sveglia si lancia dove si vede", c in b.usabili(u, G.SVEGLIA) or not b.usabili(u, G.SVEGLIA).is_empty()); c = b.usabili(u, G.SVEGLIA).filter(func(q: Vector2i) -> bool: return (q - u.cell).length() > 3.0)[0]
	b.apply({type = "gadget", unit = 0, quale = G.SVEGLIA, to = c}); ok("suona, e costa un'azione", b.sveglie.has(c) and u.ap == 0); passa(b); var cpu := CpuOndate.new(1); z.ap = 2; var d := (z.cell - c).length(); var a := cpu._pensa(b, z)
	ok("i morti vanno da lei", z.meta == c and (a.is_empty() or a.type != "move" or (a.to - c).length() <= d + 1.0)); z.cell = u.cell + Vector2i(1, 0); b._refresh_sight(); ok("ma chi ti ha gia addosso morde", b.mordibili(z).is_empty() or cpu._pensa(b, z).type == "bite")
	z.hp = 0; for x in b.living(1): x.hp = 0
	var ev: Array[Dictionary] = []
	for i in 6: b.in_arrivo = [T.VAGANTE] as Array[Zombie.Tipo]; b._a_mandata = 0; ev.append_array(passa(b))
	ok("dopo due turni tace", b.sveglie.is_empty() and di(ev, "alarm_out").size() == 1)
	# torretta
	b = nuova(8); passa(b); passa(b); for x in b.living(1): x.hp = 0
	b.in_arrivo = [T.VAGANTE, T.VAGANTE, T.VAGANTE] as Array[Zombie.Tipo]; b._a_mandata = 0; campo(b, Vector2i(4, 5)); u = b.units[0]; u.ap = 2; b.gadget[0] = [G.TORRETTA]; var dove := b.usabili(u, G.TORRETTA); ok("la torretta si mette accanto", not dove.is_empty() and dove.all(func(q: Vector2i) -> bool: return (q - u.cell).length_squared() <= 2))
	c = Vector2i(5, 5) if Vector2i(5, 5) in dove else dove[0]; b.apply({type = "gadget", unit = 0, quale = G.TORRETTA, to = c}); ok("ingombra come una cassa", not b.board.is_walkable(c)); z = morto(b, T.BESTIONE, Vector2i(8, 5)); z.hp = 99; ev = passa(b)
	ok("spara da sola quando tocca ai morti", di(ev, "turret").size() == Ondate.TORRETTA_RAFFICA and b.torrette[c] == Ondate.TORRETTA_COLPI - Ondate.TORRETTA_RAFFICA); ev.clear()
	for i in 6: ev.append_array(passa(b)); z.cell = Vector2i(8, 5)
	ok("finiti i colpi si toglie, e la casella torna libera", b.torrette.is_empty() and di(ev, "turret_out").size() == 1 and b.board.is_walkable(c))
	# trovarli
	var visti := {}; b = nuova(9)
	for i in 200: b.gadget[0] = []; b.units[0].mano.clear(); ev.clear(); b._da_gadget(b.units[0], Vector2i.ZERO, ev); visti[[ev[0].type, ev[0].get("quale", ev[0].get("id"))]] = true
	ok("si trovano tutti: tre nuovi e %d carte" % Ondate.CARTE_UTILI.size(), visti.size() == 3 + Ondate.CARTE_UTILI.size()); b.gadget[0] = [0, 1]; b.units[0].mano.assign([0, 1, 2]); ev.clear(); b._da_gadget(b.units[0], Vector2i.ZERO, ev); ok("a tasche piene, una benda", ev[0].cosa == "benda" and b.gadget[0].size() == 2)


func _fine() -> void:
	var b := nuova(10); passa(b); passa(b); b.ondata = Ondate.QUANTE; var ev := strage(b)
	ok("respinta la decima si apre l'uscita, e basta casse", di(ev, "exit").size() == 1 and b.uscita.size() == Zombie.USCITA_LARGA and b.fase == b.Fase.FUGA and di(ev, "crate").is_empty())
	passa(b); ok("ma i morti continuano a entrare", b.living(1).size() == Ondate.FUGA[0]); passa(b); for z in b.living(1): z.hp = 0
	for u: UnitaCarte in b.living(0).slice(1): u.hp = 0
	var x := b.units[0] as UnitaCarte; x.ap = 2; var porta := Vector2i(-1, -1)
	for c in b.uscita: for d in Board.DIRS: if b.board.is_walkable(c + d) and c + d not in b.uscita and not b.board.has_wall(c, c + d): x.cell = c + d; porta = c
	b._refresh_sight(); ev = b.apply({type = "move", unit = 0, to = porta}); ok("basta che ne esca uno", b.is_over and b.winner == 0)
	b = nuova(11); passa(b); var z := b.living(1)[0] as UnitaZombie; for u: UnitaCarte in b.living(0): u.hp = 0 if u.id > 0 else 1
	z.cell = b.units[0].cell + Vector2i(1, 0); z.ap = 2; b._refresh_sight(); b.apply({type = "bite", unit = z.id, target = 0}); ok("tutti a terra: e finita", not b.units[0].is_alive() and b.is_over and b.winner == 1 or b.units[0].is_alive())


func _numeri() -> void:
	var cresce := true
	for i in range(2, Ondate.QUANTE + 1): cresce = cresce and forza(i) >= forza(i - 1)
	ok("ogni orda pesa almeno quanto quella prima: %s" % [range(1, 11).map(forza)], cresce); var rifiutate := 0; var finite := 0; var orde := []
	for s in 5:
		var b := nuova(100 + s); var c := [CpuSuperstite.new(), CpuOndate.new(s)]; var mosse := 0
		while not b.is_over and mosse < 4000: mosse += 1; if b.apply(c[b.current_team].choose(b)).is_empty(): rifiutate += 1; break
		finite += int(b.is_over); orde.append(b.pulite)
	ok("cinque notti del computer arrivano in fondo, nessuna mossa rifiutata (orde respinte %s)" % [orde], finite == 5 and rifiutate == 0)
## Vita da togliere, piu qualcosa per chi sa fare danni.
func forza(n: int) -> int:
	var o := Ondate.orda(n); var tot: int = o.get("capi", 0) * 9
	for t in o.chi: tot += o.chi[t] * Ondate.peso(t) * (Zombie.TIPI[t].vita + Zombie.TIPI[t].morso)
	return tot
