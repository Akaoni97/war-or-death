extends SceneTree
## godot --headless --path . -s res://tests/prova_andatura.gd
## Il passo vero (carte/andatura.gd): caselle, slancio, fiato, mira, rumore, guardia, ferite, computer. Senza schermo.
const A := Andatura.Passo_
const F := Andatura.Fiato
const R := Unit.Role
var bad := 0
func ok(n: String, v: bool) -> void:
	print("OK      " if v else "ERRORE  ", n)
	if not v: bad += 1


## Campo aperto: u e il numero 0, in (15, 12); il nemico 5 dove serve. Gli altri oltre il muro in basso.
func campo(ruolo := R.ASSAULT, nemico := Vector2i(28, 20)) -> BattagliaPotenziata:
	var t := TavolaCarte.new(Vector2i(30, 24)); var us: Array[Unit] = []
	for x in 30: t.add_wall(Vector2i(x, 21), Vector2i(x, 22))
	for s in 2: for i in 5: us.append(UnitaCarte.new(s * 5 + i, s, ruolo if s == 0 and i == 0 else Battle.SQUAD[i], Vector2i(2 + i * 2 + s * 14, 23)))
	us[0].cell = Vector2i(15, 12); us[5].cell = nemico
	var b := BattagliaPotenziata.new(t, us, 7, 0, [])
	for u: UnitaCarte in b.units: u.mano.clear()
	return b
func va(b: Battle, c: Vector2i) -> Array[Dictionary]: return b.apply({type = "move", unit = 0, to = c})
func io(b: Battle) -> UnitaCarte: return b.units[0] as UnitaCarte
func giro(b: Battle) -> void: b.apply({type = "end_turn"}); b.apply({type = "end_turn"})
func rumore(ev: Array[Dictionary]) -> bool: return ev.any(func(e: Dictionary) -> bool: return e.type == "noise")


func _strade() -> void:
	var b := campo(); var u := io(b); var qui := u.cell; var vie := b.reachable(u); var come := b.andature(u, vie)
	ok("passo 3: cauto fino a 2, normale a 3, corsa a 4 e 5", [1, 2, 3, 4, 5].map(func(n: int) -> int: return come[qui + Vector2i(n, 0)]) == [A.CAUTO, A.CAUTO, A.NORMALE, A.CORSA, A.CORSA] and not vie.has(qui + Vector2i(6, 0)))
	ok("dritto si corre in tutte e quattro le direzioni", Board.DIRS.all(func(d: Vector2i) -> bool: return vie.has(qui + d * 5)))
	var peggio := 0; var lunga := 0
	for c in vie: var q := Andatura.curve_di(vie, c); if q[0] > 3: peggio = maxi(peggio, q[1]); if q[1] == 1: lunga = maxi(lunga, q[0])
	ok("con una curva una casella in meno, con due non si corre", peggio == 1 and lunga == 4)
	for c in vie: if Board.path_to(c, vie).size() != Andatura.curve_di(vie, c)[0]: ok("strada spezzata %s" % c, false)
	b.board.add_wall(qui + Vector2i(3, 0), qui + Vector2i(4, 0)); ok("un muro ferma la corsa", not b.reachable(u).has(qui + Vector2i(4, 0)))
	b = campo(); u = io(b); b.board.quote[qui + Vector2i(4, 0)] = 1; ok("in salita non si corre", not b.reachable(u).has(qui + Vector2i(4, 0)))
	b = campo(R.HEAVY); u = io(b); vie = b.reachable(u); ok("il Pesante prende meno slancio", vie.has(qui + Vector2i(u.passo() + 1, 0)) and not vie.has(qui + Vector2i(u.passo() + 2, 0)))
	b = campo(); u = io(b); u.giubbotto = 2; ok("col giubbotto pure", not b.reachable(u).has(qui + Vector2i(5, 0)))
	u.giubbotto = 0; u.fiato = F.SFIANCATO; ok("sfiancato non corre", not b.reachable(u).has(qui + Vector2i(4, 0)) and b.reachable(u).has(qui + Vector2i(3, 0)))
	ok("troppo lontano: rifiutata", va(b, qui + Vector2i(5, 0)).is_empty() and u.ap == 2)
	u.fiato = 0; ok("strade calme: niente corsa", not b.vie_calme(u).has(qui + Vector2i(4, 0))); u.scatto = 3; ok("ma con Scatto in corpo si", b.vie_calme(u).has(qui + Vector2i(6, 0)))


func _mira() -> void:
	for caso in [[2, 10, F.FRESCO, false], [3, 0, F.FRESCO, false], [5, -15, F.AFFANNATO, true]]:
		var b := campo(R.ASSAULT, Vector2i(15 + caso[0], 7)); var u := io(b); var t := b.units[5]; var arrivo := u.cell + Vector2i(caso[0], 0); var prima := b.percento_da(u, arrivo, t); var ev := va(b, arrivo); var p := b.tiro_noto(u, t)
		ok("%d caselle: mira %+d, fiato %s" % [caso[0], caso[1], Andatura.FIATI[u.fiato]], Andatura.mira(u) == caso[1] and u.fiato == caso[2] and rumore(ev) == caso[3])
		ok("  quello promesso prima di muovere e quello vero (%d%%)" % prima, p.get("chance", -1) == prima and u.cell == arrivo)
		var somma: int = b.motivi_tiro(u, t).reduce(func(n: int, m: Array) -> int: return n + m[1], u.imbracciata().mira); ok("  i motivi fanno il conto (%d)" % somma, clampi(somma, Tiro.MINIMO, Tiro.MASSIMO) == p.chance)
		ok("  guardia %s" % ("no, ha corso" if caso[3] else "si puo"), b.puo_guardia(u) != caso[3])
	var h := campo(R.HEAVY); var u := io(h); va(h, u.cell + Vector2i(u.passo(), 0)); ok("Pesante, tutte le caselle: la mira balla", Andatura.mira(u) == Andatura.PESANTE)
	h = campo(R.HEAVY); u = io(h); va(h, u.cell + Vector2i(u.passo() - 1, 0)); ok("Pesante, una in meno: arriva mirato", Andatura.mira(u) == 10)
	var s := campo(); u = io(s); u.scatto = 3; va(s, u.cell + Vector2i(6, 0)); ok("Scatto e Bibita: si trema", u.trema and Andatura.mira(u) == -25)
	s = campo(); u = io(s); u.scatto = 3; va(s, u.cell + Vector2i(3, 0)); ok("se quelle caselle non servono non si trema", not u.trema and Andatura.mira(u) == 0)
	# chi ha corso e esposto per tutto il turno dell'altro
	s = campo(R.ASSAULT, Vector2i(20, 7)); u = io(s); var fermo := campo(R.ASSAULT, Vector2i(20, 7)); io(fermo).cell = Vector2i(20, 12); va(s, Vector2i(20, 12)); s.apply({type = "end_turn"}); fermo.apply({type = "end_turn"})
	var con: Dictionary = s.tiro_noto(s.units[5], u); var senza: Dictionary = fermo.tiro_noto(fermo.units[5], io(fermo)); ok("chi ha corso si prende meglio: %s contro %s" % [con.get("chance"), senza.get("chance")], not con.is_empty() and con.chance == mini(Tiro.MASSIMO, senza.chance + Andatura.ESPOSTO))
	s.apply({type = "end_turn"}); ok("al suo turno passa", Andatura.esposto(u) == 0)


func _fiato() -> void:
	var b := campo(); var u := io(b); va(b, Vector2i(18, 12)); va(b, Vector2i(15, 12)); ok("due passi pieni nello stesso turno: affannato", u.fiato == F.AFFANNATO)
	giro(b); ok("il fiatone resta al turno dopo", u.fiato == F.AFFANNATO); giro(b); ok("un turno fermo: fresco", u.fiato == F.FRESCO)
	va(b, Vector2i(20, 12)); va(b, Vector2i(15, 12)); ok("due corse: sfiancato", u.fiato == F.SFIANCATO); giro(b)
	ok("sfiancato si sente anche al primo passo pieno", rumore(va(b, Vector2i(18, 12)))); giro(b); ok("un passo pieno non fa riprendere fiato", u.fiato == F.SFIANCATO)
	ok("cauto non si sente nemmeno sfiancato", not rumore(va(b, Vector2i(16, 12))) and not rumore(va(b, Vector2i(14, 12)))); giro(b); ok("andando cauti si scende di un gradino", u.fiato == F.AFFANNATO)
	va(b, Vector2i(15, 12)); giro(b); ok("e di un altro", u.fiato == F.FRESCO)
	va(b, Vector2i(18, 12)); va(b, Vector2i(16, 12)); ok("un passo pieno e uno cauto non costano fiato", u.fiato == F.FRESCO)


func _morti() -> void:
	var m := MappaSupermercatoZombie.new(); m.build_rules(); var b := BattagliaMana.crea(m, m.tavola(m.board), 5, Battle.SQUAD); var u := b.units[0] as UnitaCarte
	var z := UnitaZombie.new(50, Zombie.Tipo.CORRIDORE, Vector2i.ZERO); ok("i morti non hanno fiato ne andatura", not Andatura.vale(z) and Andatura.mira(z) == 0 and not Andatura.vale(UnitaCane.new(9, 0, Vector2i.ZERO)))
	ok("negli zombie si corre", b.corsa_di(u) == Andatura.slancio(u) and b.fatica_di(u) == 1); var ev: Array[Dictionary] = []
	b._apre(u, Ferite.Parte.BUSTO, Ferite.Tipo.MORSO, ev); ok("col busto ferito la fatica e doppia", b.fatica_di(u) == 2 and Andatura.dopo(u, A.CORSA, 2) == F.SFIANCATO)
	b._apre(u, Ferite.Parte.GAMBE, Ferite.Tipo.MORSO, ev); ok("con la gamba ferita non si corre", b.corsa_di(u) == 0); m.free()


func _computer() -> void:
	var P := load("res://partita/partita_tattica.gd"); var m := Mappa.new(); m.build_rules(); var q := {1: 0, 2: 0, 3: 0}; var giuste := true
	for s in 3:
		seed(s); var b: BattagliaPotenziata = P.crea(TavolaCarte.da(m.board), s, m.partenze, Carte.CASSE); var ai := [P.crea_cpu(0, m.pattuglia), P.crea_cpu(1, m.pattuglia)]; var k := 0
		while not b.is_over and k < 400:
			k += 1; var a: Dictionary = ai[b.current_team].choose(b)
			if b.apply(a).is_empty(): giuste = false; break
			if a.type == "move" and Andatura.vale(b.units[a.unit]): q[(b.units[a.unit] as UnitaCarte).andatura] += 1
	ok("il computer usa tutte e tre le andature %s" % q, q.values().all(func(n: int) -> bool: return n > 0) and giuste); m.free()


func _run() -> void:
	_strade(); _mira(); _fiato(); _morti(); _computer(); print("ERRORI ", bad); quit(bad)
func _init() -> void: _run()
