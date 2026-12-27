extends SceneTree
## Ospite, Cieco e Sporoso (BattagliaInfezione, CpuInfezione, Bestiario), senza scena. In fondo, qualche notte intera a orde giocata da due computer.
var bad := 0
const T := Zombie.Tipo


func _init() -> void: _run()
func ok(n: String, v: bool) -> void:
	print("OK      " if v else "ERRORE  ", n)
	if not v: bad += 1
func di(ev: Array[Dictionary], t: String) -> Array: return ev.filter(func(e: Dictionary) -> bool: return e.type == t)
func s(b: BattagliaInfezione, i: int) -> UnitaCarte: return b.units[i]


## Campo aperto: cinque soldati in colonna a sinistra che vedono ovunque, nessun morto. turno: 0 dei soldati, 1 dei morti.
func campo(turno := 0, sd := 1, muri := []) -> BattagliaInfezione:
	var t := TavolaZombie.new(Vector2i(24, 18)); for m: Array in muri: t.add_wall(m[0], m[1])
	var us: Array[Unit] = []
	for i in 5: us.append(UnitaCarte.new(i, 0, Unit.Role.ASSAULT, Vector2i(0, 4 + i * 3)))
	var b := BattagliaInfezione.new(t, us, sd, [], {})
	b.units.resize(5); b.mazzi[0].clear(); b._visible = [{}, {}]; b.ricordi = [{}, {}]; b.current_team = turno
	for u: UnitaCarte in b.units: u.verso = Vector2i.ZERO; u.mano.clear(); u.scudo = 0; u.hp = u.max_hp
	b._refresh_sight(); return b


func morto(b: BattagliaInfezione, c: Vector2i, tipo: Zombie.Tipo) -> UnitaZombie: var z := b._nuovo(tipo, c); z.start_turn(); z.verso = Vector2i.ZERO; b._refresh_sight(); return z
func lama(b: BattagliaInfezione, chi: int, z: Unit) -> Array[Dictionary]: return b.apply({type = "knife", unit = chi, target = z.id})


func _ospite() -> void:
	var b := campo(); var z := morto(b, Vector2i(1, 7), T.OSPITE); z.hp = 1; var ev := lama(b, 1, z); var n := b.zombie(b.units.size() - 1); var e: Dictionary = di(ev, "hatch")[0] if not di(ev, "hatch").is_empty() else {}
	ok("ucciso, si rialza subito nello stesso posto con %d di vita" % Bestiario.OSPITE_VITA, e.get("unit") == z.id and e.nuovo == n.id and n.cell == Vector2i(1, 7) and n.hp == Bestiario.OSPITE_VITA and n.max_hp == n.hp and n.aperto and not b.corpi.has(Vector2i(1, 7)))
	ok("si vede succedere, e si chiama ancora Ospite", 0 in e.seen_by and b._visible[0].has(n.id) and n.nome() == "Ospite" and n.dice() != z.dice() and n.persona == z.persona)
	n.hp = 1; ev = lama(b, 2, n); ok("lontano dal coltello non lo prende", ev.is_empty()); s(b, 2).cell = Vector2i(1, 8); ev = lama(b, 2, n); ok("la seconda volta e finita davvero", di(ev, "hatch").is_empty() and not n.is_alive() and b.living(1).is_empty() and b.corpi.has(Vector2i(1, 7)))
	# frusta
	b = campo(1); z = morto(b, Vector2i(2, 7), T.OSPITE); var cpu := CpuInfezione.new(); ok("finche ha la testa morde e basta", b.frustabili(z).is_empty()); z.aperto = true; z.hp = 2; var vita := s(b, 1).hp; var a := cpu.choose(b); ev = b.apply(a)
	ok("da due caselle frusta: %d danno e un taglio, che non infetta" % Bestiario.FRUSTA_DANNO, a.type == "lash" and a.target == 1 and s(b, 1).hp == vita - Bestiario.FRUSTA_DANNO and di(ev, "wound")[0].tipo == Ferite.Tipo.TAGLIO)
	ok("una volta per turno", b.frustabili(z).is_empty() and b.apply({type = "lash", unit = z.id, target = 1}).is_empty())
	b = campo(1); z = morto(b, Vector2i(1, 7), T.OSPITE); z.aperto = true; ok("addosso frusta, non morde piu", b.mordibili(z).is_empty() and cpu.choose(b).type == "lash")
	b = campo(1); z = morto(b, Vector2i(3, 7), T.OSPITE); z.aperto = true; ok("a tre no", b.frustabili(z).is_empty()); a = cpu.choose(b); b.apply(a); ok("prima si avvicina, poi frusta", a.type == "move" and cpu.choose(b).type == "lash")
	b = campo(1, 1, [[Vector2i(0, 7), Vector2i(1, 7)]]); z = morto(b, Vector2i(2, 7), T.OSPITE); z.aperto = true; ok("un muro lo ferma", not b.frustabili(z).any(func(x: Unit) -> bool: return x.id == 1))
	b = campo(1); z = morto(b, Vector2i(2, 7), T.OSPITE); z.aperto = true; s(b, 1).hp = 1; b.vesti[1].clear(); ev = b.apply({type = "lash", unit = z.id, target = 1}); ok("chi muore di frusta non si rialza coi morti", not s(b, 1).is_alive() and not b.infetti.has(1))
	# fuoco
	b = campo(); z = morto(b, Vector2i(5, 7), T.OSPITE); z.hp = 1; b._tav().fuoco[Vector2i(5, 7)] = 3; b.apply({type = "end_turn"}); b.apply({type = "end_turn"}); ok("morto nel fuoco: non esce niente", not z.is_alive() and z.arso and b.living(1).is_empty() and b.corpi.has(Vector2i(5, 7)))
	b = campo(); z = morto(b, Vector2i(1, 7), T.OSPITE); z.hp = 1; b._tav().fuoco[Vector2i(1, 7)] = 3; ev = lama(b, 1, z); ok("e nemmeno se cade dove brucia", di(ev, "hatch").is_empty() and not z.is_alive())
	# il gonfio accanto
	b = campo(); z = morto(b, Vector2i(2, 7), T.OSPITE); z.hp = 1; var g := morto(b, Vector2i(1, 7), T.GONFIO); g.hp = 1; s(b, 1).hp = 5; ev = lama(b, 1, g); ok("preso da uno scoppio si apre dopo, e intero", not z.is_alive() and di(ev, "hatch").size() == 1 and b.living(1).size() == 1 and b.living(1)[0].hp == Bestiario.OSPITE_VITA)
	# vedova
	b = campo(1); z = morto(b, Vector2i(10, 7), T.OSPITE); z.aperto = true; z.max_hp = 2; z.hp = 0; b._cade(z); var v := morto(b, Vector2i(11, 7), T.VEDOVA); ev = b.apply({type = "raise", unit = v.id}); n = b.zombie(di(ev, "risen")[0].nuovo); ok("la Vedova lo richiama com'era: senza testa", n.aperto and n.hp == 2); n.hp = 0; b._cade(n); b._conseguenze([] as Array[Dictionary]); ok("e non si apre un'altra volta", not n.is_alive() and b.living(1).size() == 1)
	b = campo(1); z = morto(b, Vector2i(10, 7), T.OSPITE); z.arso = true; z.hp = 0; b._cade(z); v = morto(b, Vector2i(11, 7), T.VEDOVA); ev = b.apply({type = "raise", unit = v.id}); n = b.zombie(di(ev, "risen")[0].nuovo); ok("richiamato con la testa, ha ancora la sorpresa dentro", not n.aperto and not n.arso)


func _cieco() -> void:
	var cpu := CpuInfezione.new(3); var b := campo(1); var z := morto(b, Vector2i(1, 7), T.CIECO); z.meta = Vector2i(20, 7)
	ok("non vede nessuno, nemmeno addosso", b.vede_chi(z) == null and not b.vede(z, Vector2i(0, 7))); ok("chi sta fermo e zitto non viene morso", b.mordibili(z).is_empty()); var a := cpu.choose(b); b.apply(a); ok("e lui tira dritto", a.type == "move" and z.cell.x > 1)
	# il passo lo tradisce
	b = campo(); z = morto(b, Vector2i(4, 7), T.CIECO); b.apply({type = "move", unit = 1, to = Vector2i(1, 8)}); ok("un passo entro %d caselle e lo ha sentito" % Bestiario.CIECO_PASSI, z.meta == Vector2i(1, 8) and b.sentiti.has(1) and not b.sentiti.has(2))
	b.apply({type = "end_turn"}); var vita := s(b, 1).hp; for i in 4: var q := cpu.choose(b); if q.type != "end_turn": b.apply(q)
	ok("arriva e morde: %d danni" % Zombie.TIPI[T.CIECO].morso, s(b, 1).hp == vita - Zombie.TIPI[T.CIECO].morso); b.apply({type = "end_turn"}); ok("il turno dopo si riparte da capo: di nuovo fermi, di nuovo invisibili", b.sentiti.is_empty())
	b = campo(); z = morto(b, Vector2i(9, 7), T.CIECO); z.meta = Vector2i(-1, -1); b.apply({type = "move", unit = 1, to = Vector2i(1, 7)}); ok("da lontano un passo non lo sente", z.meta == Vector2i(-1, -1))
	b = campo(); z = morto(b, Vector2i(3, 7), T.CIECO); z.meta = Vector2i(-1, -1); b.vesti[1][Ferite.Parte.GAMBE] = 1; b.apply({type = "move", unit = 1, to = Vector2i(1, 7)}); ok("con gli stivali buoni si cammina zitti", z.meta == Vector2i(-1, -1) and not b.sentiti.has(1))
	b = campo(); z = morto(b, Vector2i(6, 7), T.CIECO); var v := morto(b, Vector2i(3, 10), T.VAGANTE); b.colpi[2] = 5; b.apply({type = "shoot", unit = 2, target = v.id}); ok("uno sparo lo chiama", z.meta == Vector2i(0, 10) and b.sentiti.has(2))
	# coltello
	b = campo(); z = morto(b, Vector2i(1, 7), T.CIECO); z.verso = Vector2i.LEFT; ok("il coltello lo prende sempre di sorpresa, anche davanti", b.danno_lama(s(b, 1), z) == Coltello.DANNO + Coltello.SORPRESA); z.verso = Vector2i.RIGHT; ok("ma non due volte", b.danno_lama(s(b, 1), z) == Coltello.DANNO + Coltello.SORPRESA); var ev := lama(b, 1, z)
	ok("chi l'ha colpito pero lo ha sentito, gli altri no", ev[0].spalle and z.hp == 1 and b.sentiti.has(1) and b.sentiti.size() == 1)
	# non passa attraverso
	b = campo(1); z = morto(b, Vector2i(1, 7), T.CIECO); s(b, 0).cell = Vector2i(2, 7); ok("non attraversa chi sta zitto: gira al largo", not b.reachable(z).has(Vector2i(2, 7)) and b.reachable(z).has(Vector2i(3, 6)))
	b = campo(1); z = morto(b, Vector2i(5, 7), T.CIECO); var c := b.a_tentoni(z); ok("senza rumori cerca li attorno, a caso", c != Vector2i(0, 7) and b.living(0).any(func(x: Unit) -> bool: return absi(x.cell.x - c.x) + absi(x.cell.y - c.y) <= Bestiario.CIECO_TENTONI))
	b = campo(1); z = morto(b, Vector2i(10, 7), T.CIECO); var u := morto(b, Vector2i(6, 7), T.URLATORE); b.apply({type = "scream", unit = u.id}); ok("sente anche l'Urlatore", z.meta == b.vede_chi(u).cell)


func _sporoso() -> void:
	var b := campo(); var z := morto(b, Vector2i(1, 7), T.SPOROSO); z.hp = 1; var v := morto(b, Vector2i(5, 9), T.VAGANTE); v.verso = Vector2i.RIGHT; v.meta = Vector2i(-1, -1); var prima: int = b.tiro_noto(s(b, 1), v).chance; var ev := lama(b, 1, z)
	ok("cade e lascia una nube tre per tre", di(ev, "spores").size() == 1 and di(ev, "spores")[0].cells.size() == 9 and b.spore.has(Vector2i(0, 7)) and b.spore.has(Vector2i(2, 8)) and not b.spore.has(Vector2i(3, 7)))
	ok("chi ci sta dentro mira peggio", b.tiro_noto(s(b, 1), v).chance == maxi(5, prima - Bestiario.SPORE_MIRA) and b.meno_mira(s(b, 2)) == 0)
	var al := b.allarme; ev = b.apply({type = "end_turn"}); ok("chi ci finisce il turno tossisce, e lo sentono", di(ev, "cough").size() == 1 and di(ev, "cough")[0].unit == 1 and b.allarme == al + Bestiario.TOSSE_ALLARME and v.meta == Vector2i(0, 7) and b.sentiti.has(1))
	b.apply({type = "end_turn"}); ok("al secondo round c'e ancora", b.spore.size() == 9); b.apply({type = "end_turn"}); b.apply({type = "end_turn"}); ok("poi si dirada", b.spore.is_empty())
	b = campo(); z = morto(b, Vector2i(1, 7), T.SPOROSO); z.hp = 1; lama(b, 1, z); b.apply({type = "move", unit = 1, to = Vector2i(0, 9)}); ok("chi esce in tempo non tossisce", di(b.apply({type = "end_turn"}), "cough").is_empty())
	b = campo(0, 1, [[Vector2i(1, 7), Vector2i(2, 7)], [Vector2i(1, 6), Vector2i(2, 6)], [Vector2i(1, 8), Vector2i(2, 8)]]); z = morto(b, Vector2i(1, 7), T.SPOROSO); z.hp = 1; lama(b, 1, z); ok("i muri la tengono di qua", b.spore.has(Vector2i(0, 7)) and not b.spore.has(Vector2i(2, 7)))
	b = campo(); z = morto(b, Vector2i(1, 7), T.SPOROSO); z.hp = 1; b._tav().fuoco[Vector2i(1, 7)] = 3; ok("col fuoco niente nube", di(lama(b, 1, z), "spores").is_empty() and b.spore.is_empty())
	b = campo(); z = morto(b, Vector2i(1, 7), T.SPOROSO); z.hp = 1; lama(b, 1, z); b._tav().fuoco[Vector2i(1, 8)] = 3; b.apply({type = "look", unit = 0}); b.apply({type = "end_turn"}); ok("e il fuoco mangia quella che c'e", not b.spore.has(Vector2i(1, 8)))


func _notti() -> void:
	var m := MappaSupermercatoZombie.new(); m.build_rules(); var vuote := 0; var finite := 0; var fatto := {}; var sd := 0
	var cosa := ["hatch", "lash", "cieco", "spores", "cough"]; var visti := func() -> bool: return cosa.all(func(k: String) -> bool: return fatto.has(k))
	# la frustata capita in una notte su tre: se dopo quattro manca ancora qualcuno si gioca avanti, fino a dodici
	while sd < 4 or (sd < 12 and not visti.call()):
		var b := BattagliaMana.crea(m, m.tavola(m.board), 960 + sd, Battle.SQUAD); var c := [CpuSuperstite.new(), CpuOndate.new(sd)]; var n := 0
		while not b.is_over and n < 6000:
			n += 1; var ev := b.apply(c[b.current_team].choose(b)); vuote += int(ev.is_empty())
			if ev.is_empty(): break
			for e in ev:
				fatto[e.type] = fatto.get(e.type, 0) + 1
				if e.type == "step" and BattagliaInfezione.cieco(b.units[e.unit]): fatto.cieco = fatto.get("cieco", 0) + 1
		finite += int(b.is_over); sd += 1
	ok("%d notti a orde intere, nessuna mossa rifiutata" % sd, finite == sd and vuote == 0)
	ok("si sono visti tutti e tre all'opera %s" % [cosa.map(func(k: String) -> String: return "%s %d" % [k, fatto.get(k, 0)])], visti.call())
	m.free()


func _run() -> void:
	Presa.spenta = true   # qui si guardano gli effetti di un colpo a segno: i dadi della presa sono in prova_presa.gd
	await process_frame
	_ospite(); _cieco(); _sporoso(); Presa.spenta = false; _notti()
	print("ERRORI: ", bad); quit(1 if bad else 0)
