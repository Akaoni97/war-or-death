extends SceneTree
## DIFENDI O MUORI: l'albero di sblocco e le tredici difese nuove (docs/proposta-regole-difese.md).
const D := Difendi.Difesa
var m := MappaAvamposto.new(); var bad := 0
func ok(n: String, v: bool) -> void:
	print("OK      " if v else "ERRORE  ", n)
	if not v: bad += 1
func di(ev: Array, tipo: String) -> Array: return ev.filter(func(e: Dictionary) -> bool: return e.type == tipo)
## Partita con tutto aperto e tanti rottami.
func nuova(s := 1) -> BattagliaFortezza:
	var b := BattagliaFortezza.crea(m, m.tavola(m.board), s, Battle.SQUAD); b.rottami = 5000; b.energia = 30
	for q: int in AlberoDifese.NODI: b.aperte[q] = true
	return b
func metti(b: BattagliaFortezza, q: int, c: Vector2i) -> bool: return not b.apply({type = "difesa", unit = 0, quale = q, to = c}).is_empty()
func notte(b: BattagliaFortezza) -> void: b.fase = b.Fase.ORDA; b.ondata = 1; b.lati = [0]; b.current_team = 0; for u in b.living(0): u.ap = 2
func morto(b: BattagliaFortezza, t: Zombie.Tipo, c: Vector2i, vita := 50) -> UnitaZombie:
	var z := b._nuovo(t, c); z.cell = c; z.hp = vita; z.max_hp = vita; z.ap = 2; return z
func usa(b: BattagliaFortezza, u: Unit, c: Vector2i, dove := Vector2i.ZERO) -> Array: return b.apply({type = "usa_difesa", unit = u.id, to = c, dove = dove})


func _init() -> void:
	m.build_rules(); _albero(); _terra(); _muri(); _scoppi(); _comandi(); _da_sole(); _alba()
	print("ERRORI: ", bad); quit(1 if bad else 0)


func _albero() -> void:
	var N := AlberoDifese.NODI
	ok("ogni difesa ha il suo posto nell'albero, e nessuno e doppio", N.size() == Difendi.DIFESE.size() and Difendi.DIFESE.keys().all(func(q: int) -> bool: return N.has(q)) and N.values().map(func(n: Dictionary) -> Vector2i: return n.posto).all(func(p: Vector2i) -> bool: return N.values().filter(func(n: Dictionary) -> bool: return n.posto == p).size() == 1 and p.y < AlberoDifese.RIGHE))
	ok("colonna e giorno vanno d'accordo, e si cresce verso destra", N.keys().all(func(q: int) -> bool: return AlberoDifese.COLONNE[N[q].posto.x] == N[q].giorno and (N[q].dopo < 0 or (N[N[q].dopo].posto.x < N[q].posto.x and N[N[q].dopo].giorno <= N[q].giorno and N[N[q].dopo].ramo == N[q].ramo))))
	var b := BattagliaFortezza.crea(m, m.tavola(m.board), 1, Battle.SQUAD)
	ok("si comincia con le dieci del primo giorno e niente progetti", b.aperte.size() == 10 and b.progetti == 0 and b.dove_difesa(D.CAVALLO).is_empty() and not b.dove_difesa(D.CHIODI).is_empty())
	ok("senza progetti non si apre niente", b.apply({type = "sblocca", quale = D.CAVALLO}).is_empty())
	b.progetti = 9; ok("prima del suo giorno neanche", b.apply({type = "sblocca", quale = D.CAVALLO}).is_empty() and "giorno 3" in b.si_sblocca(D.CAVALLO))
	b.pulite = 2; ok("il riccio vuole prima il cavallo", b.apply({type = "sblocca", quale = D.RICCIO}).is_empty() and "Cavallo" in b.si_sblocca(D.RICCIO))
	var ev := b.apply({type = "sblocca", quale = D.CAVALLO}); ok("al suo giorno si apre e costa un progetto", di(ev, "sbloccata").size() == 1 and b.progetti == 8 and not b.dove_difesa(D.CAVALLO).is_empty() and b.si_sblocca(D.RICCIO) == "")
	ok("due volte no", b.apply({type = "sblocca", quale = D.CAVALLO}).is_empty())
	b.fase = b.Fase.ORDA; ok("di notte no", b.apply({type = "sblocca", quale = D.RICCIO}).is_empty())
	var tutto := 0; for q in N: tutto += N[q].costo
	ok("non basta per aprire tutto: si sceglie", tutto > (Difendi.ORDE - 1) * AlberoDifese.A_ORDA)


func _terra() -> void:
	var b := nuova(); var c := Vector2i(14, 14); var a := c + Vector2i.LEFT; var o := c + Vector2i.RIGHT
	ok("chiodi a terra: ci si passa sopra", metti(b, D.CHIODI, c) and b.board.is_walkable(c)); notte(b); b.current_team = 1
	var z := morto(b, Zombie.Tipo.CORRIDORE, a); var ev := b.apply({type = "move", unit = z.id, to = o + Vector2i.RIGHT})
	ok("feriscono anche chi ci passa senza fermarsi", z.hp == 49 and di(ev, "trappola").size() == 1 and z.cell == o + Vector2i.RIGHT and b.difese[c].vita == 2)
	b.apply({type = "move", unit = z.id, to = a}); ok("una volta a turno", z.hp == 49)
	for i in 2: var x := morto(b, Zombie.Tipo.CORRIDORE, a if i == 0 else o); if i == 0: z.cell = Vector2i(2, 11)
	for x: UnitaZombie in b.living(1): if x != z: b.apply({type = "move", unit = x.id, to = c}); x.cell = Vector2i(3, 9 + x.id % 3)
	ok("dopo tre morti sono da buttare", not b.difese.has(c))
	b = nuova(); ok("la fossa solo sulla terra: niente casa", b.dove_difesa(D.FOSSA).all(func(q: Vector2i) -> bool: return not MappaAvamposto.CASA.has_point(q) and m.board.quota(q) == MappaAvamposto.TERRA) and metti(b, D.FOSSA, c)); notte(b); b.current_team = 1
	z = morto(b, Zombie.Tipo.CORRIDORE, a); b.apply({type = "move", unit = z.id, to = o + Vector2i.RIGHT})
	ok("chi ci cade si ferma, 3 danni e niente piu azioni", z.cell == c and z.hp == 47 and z.ap == 0)
	b = nuova(); metti(b, D.RECINZIONE, Vector2i(18, 11)); notte(b); b.current_team = 1; z = morto(b, Zombie.Tipo.VAGANTE, Vector2i(19, 11)); b.energia = 30; ev = [] as Array[Dictionary]
	var ev2: Array[Dictionary] = []; for i in 5: b._trappole(ev2)
	ok("la recinzione scarica una volta a turno per morto", b.energia == 28 and z.hp == 48)


func _muri() -> void:
	var b := nuova(); var c := Vector2i(14, 14); var a := c + Vector2i.LEFT; metti(b, D.CAVALLO, c); notte(b); b.current_team = 1; var z := morto(b, Zombie.Tipo.VAGANTE, a)
	b.apply({type = "abbatte", unit = z.id, to = c}); ok("il cavallo punge chi lo colpisce", z.hp == 49 and b.difese[c].vita == 5)
	b = nuova(); notte(b); b.current_team = 1; for x in b.living(0): x.cell = Vector2i(3 + x.id % 2, 2 + x.id)
	z = morto(b, Zombie.Tipo.VAGANTE, Vector2i(17, 5)); if not b.punta_generatore(z): z = morto(b, Zombie.Tipo.VAGANTE, Vector2i(17, 5))
	for i in 12: z.ap = 2; z.meta = Vector2i(4, 2); var p := CpuDifendi.new(1)._pensa(b, z); if not p.is_empty(): b.apply(p)
	ok("chi punta il generatore ci arriva, anche se intravede un soldato", b._raggio(z.cell, b.generatore) <= 1)
	b = nuova(); metti(b, D.RICCIO, c); notte(b); b.current_team = 1; z = morto(b, Zombie.Tipo.VAGANTE, a); var g := morto(b, Zombie.Tipo.BESTIONE, c + Vector2i.RIGHT)
	ok("il riccio non lo smuovono", b.apply({type = "abbatte", unit = z.id, to = c}).is_empty()); ok("i grossi si", not b.apply({type = "abbatte", unit = g.id, to = c}).is_empty() and b.difese[c].vita == 7)
	b = nuova(); metti(b, D.CANCELLO, c); notte(b); var u := b.living(0)[0]; u.cell = a
	ok("il cancello chiuso ferma", not b.board.is_walkable(c) and b.chiuse().has(c)); var ev := usa(b, u, c)
	ok("si apre da accanto, 1 azione", ev.size() > 0 and ev[0].aperto and b.board.is_walkable(c) and u.ap == 1 and not b.chiuse().has(c))
	var amico := b.living(0)[1]; amico.cell = c; ok("con qualcuno in mezzo non si chiude", usa(b, u, c).is_empty()); amico.cell = Vector2i(16, 9)
	ok("e si richiude", not usa(b, u, c).is_empty() and not b.board.is_walkable(c))
	b = nuova(); metti(b, D.TORRE, c); notte(b); u = b.living(0)[0]; u.cell = a; var g0 := b.board.a_gittata(c, c + Vector2i(0, -6), 5)
	usa(b, u, c); ok("sulla torre: ci sta sopra, e arriva una casella piu lontano", u.cell == c and g0 and not b.board.a_gittata(a, a + Vector2i(0, -6), 5) and b.su_torre(u))
	z = morto(b, Zombie.Tipo.VAGANTE, a); b.current_team = 1; ok("non lo mordono, buttano giu la torre", b.mordibili(z).is_empty() and CpuDifendi.new(1)._pensa(b, z) == {type = "abbatte", unit = z.id, to = c})
	b.current_team = 0; ok("scende camminando", b.reachable(u).size() > 3); b.current_team = 1; b.difese[c].vita = 1; var hp := u.hp; b.apply({type = "abbatte", unit = z.id, to = c})
	ok("se crolla si fa male", u.hp == hp - Difendi.TORRE_CROLLO and not b.su_torre(u) and b.board.is_walkable(c))


func _scoppi() -> void:
	var c := Vector2i(14, 14); var b := nuova(); metti(b, D.BARILE, c); metti(b, D.BARRICATA, c + Vector2i(1, -1)); metti(b, D.BARILE, c + Vector2i(-2, 0)); notte(b); var u := b.living(0)[0]; u.cell = c + Vector2i(0, -1); var hp := u.hp
	var z := morto(b, Zombie.Tipo.VAGANTE, c + Vector2i(2, 0)); var ev: Array[Dictionary] = []; b._scoppia(c, ev)
	ok("il barile fa male a tutti e a due caselle", z.hp == 47 and u.hp == hp - 3 and not b.difese.has(c) and not b.board.barili.has(c))
	ok("ammacca le difese e fa saltare l'altro barile", di(ev, "boom").size() == 2 and b.difese[c + Vector2i(1, -1)].vita == 3 and not b.difese.has(c + Vector2i(-2, 0)))
	b = nuova(); metti(b, D.CARICA, c); ok("di giorno la carica non si tocca", b.usabile(b.living(0)[0], c) != ""); notte(b); z = morto(b, Zombie.Tipo.VAGANTE, c); u = b.living(0)[0]
	ev = []; b._trappole(ev); ok("la carica non scatta da sola", b.difese.has(c) and z.hp == 50)
	usa(b, u, c); ok("la fa saltare un soldato da lontano", z.hp == 45 and not b.difese.has(c) and u.ap == 1)
	ok("al massimo due cariche", metti_quante(D.CARICA) == 2 and metti_quante(D.MORTAIO) == 1)


func metti_quante(q: int) -> int:
	var b := nuova(); var n := 0
	for i in 4: b.energia = 30; var dove := b.dove_difesa(q); if not dove.is_empty() and metti(b, q, dove[i * 9]): n += 1
	return n


func _comandi() -> void:
	var c := Vector2i(15, 12); var b := nuova(); metti(b, D.MUNIZIONI, c); notte(b); var u := b.living(0)[0] as UnitaCarte; u.cell = Vector2i(2, 11); ok("la cassa munizioni solo da accanto", usa(b, u, c).is_empty()); u.cell = c + Vector2i.LEFT
	var prima := b.colpi[u.id]; usa(b, u, c); ok("da i colpi, una volta a notte", b.colpi[u.id] == prima + 3 and b.usabile(u, c) != "" and u.ap == 1)
	b = nuova(); metti(b, D.SIRENA, c); notte(b); u = b.living(0)[0]; var z := morto(b, Zombie.Tipo.VAGANTE, Vector2i(12, 16)); var w := morto(b, Zombie.Tipo.VAGANTE, Vector2i(14, 14))
	var caccia := w if b.punta_generatore(z) else z; var altro := z if caccia == w else w; var grosso := morto(b, Zombie.Tipo.BESTIONE, Vector2i(13, 15))
	ok("la sirena suona da lontano", not usa(b, u, c).is_empty() and b.sente(caccia) and not b.sente(altro) and not b.sente(grosso) and caccia.meta == c); ok("una volta a notte", b.usabile(u, c) != "")
	for i in 4: b._end_turn()
	ok("e dopo due turni smette", b.sirena.is_empty())
	b = nuova(); metti(b, D.MORTAIO, c); notte(b); u = b.living(0)[0]; u.cell = c + Vector2i.LEFT; var dove := b.bersagli_mortaio(c); var a: Vector2i = dove.filter(func(q: Vector2i) -> bool: return b.board.is_walkable(q) and not b._is_occupied(q))[0]
	ok("il mortaio: fra 4 e 12 caselle, e solo dove si vede", dove.all(func(q: Vector2i) -> bool: return (q - c).length() >= 4 and (q - c).length() <= 12)); ok("sotto no", usa(b, u, c, c + Vector2i(1, 0)).is_empty())
	z = morto(b, Zombie.Tipo.VAGANTE, a); usa(b, u, c, a); ok("la bomba parte e per ora non succede niente", z.hp == 50 and b.in_volo.size() == 1 and b.difese[c].scorte == 5 and b.usabile(u, c) != "")
	z.cell = a; b.current_team = 1; var ev := b._end_turn(); ok("cade al turno dopo", di(ev, "bomba").size() == 1 and (z.cell != a or z.hp <= 47) and b.in_volo.is_empty())


func _da_sole() -> void:
	var b := nuova(); var c := Vector2i(16, 12); ok("il lanciafiamme vicino al generatore", metti(b, D.LANCIAFIAMME, c) and b.rete().has(c)); notte(b); for u in b.living(0): u.cell = Vector2i(2 + u.id, 11)
	var z := morto(b, Zombie.Tipo.VAGANTE, c + Vector2i(0, -1)); var w := morto(b, Zombie.Tipo.VAGANTE, c + Vector2i(0, -2)); var ev: Array[Dictionary] = []; b._sparano_le_torrette(ev)
	ok("brucia tutta la fila e lascia il fuoco", z.hp == 48 and w.hp == 48 and b._tav().fuoco.has(z.cell) and b.difese[c].scorte == 5 and di(ev, "fiammata").size() == 1)
	b.living(0)[0].cell = c + Vector2i(0, -3); ev = []; b._fiammata(c, ev); ok("se c'e uno dei vostri non spara", ev.is_empty()); b.living(0)[0].cell = Vector2i(2, 11)
	b.difese[c].scorte = 1; ev = []; b._fiammata(c, ev); ok("finite le fiammate se ne va", not b.difese.has(c) and b.board.is_walkable(c) and di(ev, "scorte_finite").size() == 1)
	b.generatore_vita = 0; ok("senza corrente resta fermo", b.rete().is_empty())


func _alba() -> void:
	var b := nuova(1); metti(b, D.BANCO, Vector2i(15, 12)); metti(b, D.BARRICATA, Vector2i(14, 12)); metti(b, D.BARRICATA, Vector2i(3, 11)); b.apply({type = "pronti"}); b.difese[Vector2i(14, 12)].vita = 2; b.difese[Vector2i(3, 11)].vita = 2
	b.in_arrivo.clear(); b._capi_ora = 0; b.energia = 3; var r := b.rottami; var vivi := b.living(1); for x in vivi.slice(1): x.hp = 0
	var z := vivi[0] as UnitaZombie; z.hp = 1; z.cell = Vector2i(12, 15); b.current_team = 0; metti_carica(b, z.cell); var u := b.living(0)[0]; u.ap = 2; var ev := usa(b, u, z.cell)
	ok("l'ultimo morto dell'orda, anche con una trappola: alba, premio, morto e corrente", di(ev, "cleared").size() == 1 and b.preparazione() and b.rottami == r + Difendi.premio_orda(1) + Difendi.ROTTAMI_MORTO and b.energia == 3 + Difendi.ENERGIA_ORDA)
	ok("e un progetto", b.progetti == 1 and di(ev, "progetto").size() == 1)
	ok("il banco ripara chi gli sta vicino e basta", b.difese[Vector2i(14, 12)].vita == 6 and b.difese[Vector2i(3, 11)].vita == 2 and di(ev, "riparate").size() == 1)
func metti_carica(b: BattagliaFortezza, c: Vector2i) -> void: b.difese[c] = {tipo = D.CARICA, vita = 0}
