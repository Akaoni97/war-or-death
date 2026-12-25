extends SceneTree
## godot --headless --path . -s res://tests/prova_casse_armi.gd
## Le armi trovate nelle casse: chi, quante, quali; il cambio gratis; l'ARMA SPECIALE; il computer; i dadi di prima non si toccano.
var bad := 0
const CHI := [Unit.Role.ASSAULT, Unit.Role.MEDIC, Unit.Role.HEAVY, Unit.Role.SNIPER, Unit.Role.ENGINEER]
const CASSA := Vector2i(6, 5)
const FERMO := Vector2i(5, 5)
const P := preload("res://partita/partita_carte.gd")

func ok(n: String, v: bool) -> void:
	print("OK      " if v else "ERRORE  ", n)
	if not v: bad += 1

func tutte() -> Array[String]:
	var v: Array[String] = []
	for r: Array in Carriera.ARMI: v.append_array(r)
	return v

## Campo aperto, chi non serve sta chiuso oltre il muro.
func campo(posti: Dictionary, sd := 7, pool: Array[String] = tutte(), casse := [CASSA]) -> BattagliaArmi:
	var tav := TavolaCarte.new(Vector2i(30, 24)); var us: Array[Unit] = []
	for x in 30: tav.add_wall(Vector2i(x, 11), Vector2i(x, 12))
	for y in range(12, 24): tav.add_wall(Vector2i(14, y), Vector2i(15, y))
	for c: Vector2i in casse: tav.add_crate(c)
	for id in Battle.IN_SQUADRA * 2: us.append(UnitaCarte.new(id, id / 5, CHI[id % 5], posti.get(id, Vector2i(2 + id % 5 * 2 + id / 5 * 16, 20))))
	for u: UnitaCarte in us: u.verso = Vector2i.RIGHT if u.team == 0 else Vector2i.LEFT
	var b := BattagliaArmi.new(tav, us, sd, 0, casse); b.trovabili = pool
	for u: UnitaCarte in b.units: u.mano.clear()
	return b

func un(b: Battle, i: int) -> UnitaCarte: return b.units[i] as UnitaCarte
func uno(ev: Array[Dictionary], t: String) -> Dictionary:
	for e in ev: if e.type == t: return e
	return {}
func passa(b: Battle) -> Array[Dictionary]: return b.apply({type = "end_turn"})
func cerca(b: Battle, chi := 0, c := CASSA) -> Array[Dictionary]: return b.apply({type = "search", unit = chi, to = c})
func scambia(b: Battle, chi := 0) -> Array[Dictionary]: return b.apply({type = "scambia", unit = chi})

## Il primo campo in cui quel soldato trova un'arma.
func con_arma(posti := {0: FERMO}, chi := 0, prima := Callable(), pool: Array[String] = tutte()) -> Array:
	for sd in 200:
		var b := campo(posti, sd, pool)
		if prima.is_valid(): prima.call(b)
		var ev := cerca(b, chi)
		if not uno(ev, "arma_trovata").is_empty(): return [b, ev]
	return []

func _init() -> void: _quante(); _di_chi(); _in_mano(); _cambia(); _speciale(); _come_prima(); _computer(); _partite(); print("ERRORI ", bad); quit(bad)


func _quante() -> void:
	var n := 0; var carte := 0
	for sd in 600:
		var ev := cerca(campo({0: FERMO}, sd))
		if not uno(ev, "arma_trovata").is_empty(): n += 1
		if not uno(ev, "drew").is_empty(): carte += 1
	ok("una cassa su tre da un'arma, le altre una carta (%d e %d su 600)" % [n, carte], n + carte == 600 and absi(n - 6 * BattagliaArmi.TROVA) < 45)
	var solo: Array[String] = ["grillo"]; var vuoto: Array[String] = []; n = 0
	for sd in 60: if not uno(cerca(campo({0: FERMO}, sd, vuoto)), "arma_trovata").is_empty(): n += 1
	ok("niente di sbloccato: solo carte", n == 0)
	var quali := {}
	for sd in 90: var e := uno(cerca(campo({0: FERMO}, sd, solo)), "arma_trovata"); if not e.is_empty(): quali[e.quale] = true
	ok("sbloccato solo il GRILLO: esce solo lui", quali.keys() == ["grillo"])
	n = 0
	for sd in 60:
		var b := campo({0: FERMO}, sd); b.rifornimenti[CASSA] = Carte.Id.MIRA
		if not uno(cerca(b), "arma_trovata").is_empty(): n += 1
	ok("nei rifornimenti solo carte", n == 0)


func _di_chi() -> void:
	var sbagliate := []; var viste := {}
	for v in Libreria.ELENCO:
		var r: Unit.Role = v.ruolo
		for sd in 40:
			var b := campo({}, sd); var u := UnitaCarte.new(0, 0, r, FERMO); u.verso = Vector2i.RIGHT; b.units[0] = u; u.start_turn(); var e := uno(cerca(b), "arma_trovata")
			if e.is_empty(): continue
			viste[e.quale] = true
			if not Armeria.puo(r, e.quale) or e.quale == Armeria.DI_SERIE[r]: sbagliate.append([r, e.quale])
	ok("ognuno trova solo armi che puo portare, mai la sua", sbagliate.is_empty())
	ok("prima o poi escono tutte e %d" % tutte().size(), viste.size() == tutte().size())
	var b := campo({0: FERMO}); un(b, 0).armamento = "istrice"
	ok("non quella che ha gia in mano", "istrice" not in b.armi_per(un(b, 0)) and "volpe" in b.armi_per(un(b, 0)))


func _in_mano() -> void:
	var q := con_arma(); var b: BattagliaArmi = q[0]; var e := uno(q[1], "arma_trovata"); var u := un(b, 0)
	ok("costa l'azione della cassa e basta", u.ap == 1 and u.mano.is_empty() and not b.casse[CASSA])
	ok("la impugna subito, la sua va sulla schiena", u.arma_nome() == e.quale and u.imbracciata() == Armeria.ARMI[e.quale] and u.altra == "mastino" and not e.dietro)
	ok("il nemico non vede: non lo sa", e.seen_by == [0])
	var visto := con_arma({0: FERMO, 5: Vector2i(10, 5)}); ok("il nemico che guarda la vede", uno(visto[1], "arma_trovata").seen_by == [0, 1])
	var n := 0
	for sd in 80:
		var c := campo({0: FERMO}, sd); un(c, 0).altra = "grillo"
		if not uno(cerca(c), "arma_trovata").is_empty(): n += 1
	ok("due armi a testa: poi solo carte", n == 0)
	b._cade(u); u.hp = 0; u.hp = 3; ok("rianimato, le ha ancora", u.altra == "mastino" and u.arma_nome() == e.quale)


func _cambia() -> void:
	var q := con_arma(); var b: BattagliaArmi = q[0]; var u := un(b, 0); var trovata := u.arma_nome()
	ok("chi ne ha una sola non cambia", scambia(b, 1).is_empty())
	var ev := scambia(b); ok("cambia gratis", ev.size() == 1 and ev[0].type == "scambio" and ev[0].quale == "mastino" and u.arma_nome() == "mastino" and u.altra == trovata and u.ap == 1)
	ok("una volta per turno", scambia(b).is_empty()); passa(b); ok("non nel turno nemico", scambia(b).is_empty()); passa(b)
	ok("al turno dopo si, anche senza azioni", (func() -> bool: u.ap = 0; return not scambia(b).is_empty()).call() and u.arma_nome() == trovata)
	ok("richieste storte", b.apply({type = "scambia"}).is_empty() and b.apply({type = "scambia", unit = 99}).is_empty() and b.apply({type = "scambia", unit = "0"}).is_empty())
	u.hp = 0; ok("a terra no", not b.puo_scambiare(u))
	# passo e gittata sono quelli dell'arma in mano
	b = campo({0: FERMO}); u = un(b, 0); u.altra = "grillo"; var prima := b.reachable(u).size(); scambia(b); ok("con la pistola in mano va piu lontano", b.reachable(u).size() > prima and u.gittata() == 5)


func _speciale() -> void:
	var q := con_arma({0: FERMO}, 0, func(b: BattagliaArmi) -> void: un(b, 0).arma = 2); var b: BattagliaArmi = q[0]; var u := un(b, 0); var e := uno(q[1], "arma_trovata")
	ok("con l'ARMA SPECIALE in mano la trovata va sulla schiena", e.dietro and u.altra == e.quale and u.arma_nome() == "mastino" and u.imbracciata().nome == "ARMA SPECIALE")
	ok("e non si cambia finche ha colpi", scambia(b).is_empty()); u.arma = 0; ok("finiti i colpi si", not scambia(b).is_empty() and u.arma_nome() == e.quale)


## Senza armi da trovare tutto va come nelle regole di sotto, dado per dado.
func _come_prima() -> void:
	var diverse := 0
	for sd in 6:
		var due: Array[Battle] = []
		for k in 2:
			var tav := TavolaCarte.new(Vector2i(24, 16)); var us: Array[Unit] = []
			for c: Vector2i in Carte.CASSE: tav.add_crate(c)
			for id in Battle.IN_SQUADRA * 2: us.append(UnitaCarte.new(id, id / 5, CHI[id % 5], P.START[id / 5][id % 5]))
			due.append(BattagliaArmi.new(tav, us, sd) if k == 1 else BattagliaOperatori.new(tav, us, sd))
		for t in 60:
			var a: Dictionary
			seed(t + sd * 100); a = P.crea_cpu(due[0].current_team).choose(due[0])
			if due[0].apply(a) != due[1].apply(a): diverse += 1; break
	ok("senza armi sbloccate i dadi sono quelli di prima", diverse == 0)


func _computer() -> void:
	# un nemico in fondo: il GRILLO non ci arriva, il MASTINO si
	var b := campo({0: Vector2i(2, 5), 5: FERMO + Vector2i(9, 0)}); passa(b); var u := un(b, 5); u.armamento = "grillo"; u.altra = "mastino"; u.ap = 1; un(b, 0).cell = u.cell - Vector2i(6, 0); b._refresh_sight()
	var cpu := P.crea_cpu(1); ok("prende quella che ci arriva", CpuArmi.idea(cpu, b) == {type = "scambia", unit = 5})
	b.apply({type = "scambia", unit = 5}); ok("e poi basta", CpuArmi.idea(cpu, b).is_empty())
	u.scambiato = false; ok("se ha gia la migliore non cambia", CpuArmi.idea(cpu, b).is_empty())
	u.altra = "talpa"; un(b, 0).cell = u.cell - Vector2i(2, 0); b._refresh_sight(); u.role = Unit.Role.ENGINEER; ok("da vicino tira fuori la TALPA", CpuArmi.idea(cpu, b) == {type = "scambia", unit = 5})
	u.has_shot = true; ok("a colpo sparato non serve", CpuArmi.idea(cpu, b).is_empty())


## Partite intere, computer contro computer, in campo aperto: si arriva in fondo e ogni azione vale.
func _partite() -> void:
	var trovate := 0; var scambi := 0; var storte := 0; var finite := 0
	for sd in 6:
		seed(sd); var tav := TavolaCarte.new(Vector2i(24, 16)); var us: Array[Unit] = []
		for c: Vector2i in Carte.CASSE: tav.add_crate(c)
		for id in Battle.IN_SQUADRA * 2: us.append(UnitaCarte.new(id, id / 5, CHI[id % 5], P.START[id / 5][id % 5]))
		var b := BattagliaArmi.new(tav, us, sd); b.trovabili = tutte(); var cpu := [P.crea_cpu(0), P.crea_cpu(1)]; var n := 0
		while not b.is_over and n < 3000:
			var ev := b.apply(cpu[b.current_team].choose(b)); n += 1
			if ev.is_empty(): storte += 1; break
			trovate += int(not uno(ev, "arma_trovata").is_empty()); scambi += int(not uno(ev, "scambio").is_empty())
		finite += int(b.is_over)
	ok("6 partite finite, nessuna mossa storta (%d armi trovate, %d cambi)" % [trovate, scambi], finite == 6 and storte == 0 and trovate > 0)
