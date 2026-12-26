extends SceneTree
## Sopravvivenza zombie: ferite parte per parte, cure, equipaggiamento e armi trovate. Solo regole, senza scena.
var bad := 0
const LONTANO := Vector2i(23, 17)


func _init() -> void: _run()
func ok(n: String, v: bool) -> void:
	print("OK      " if v else "ERRORE  ", n)
	if not v: bad += 1
func di(ev: Array[Dictionary], t: String) -> Array: return ev.filter(func(e: Dictionary) -> bool: return e.type == t)
func s(b: BattagliaZombie, i: int) -> UnitaCarte: return b.units[i]


func campo(sd := 1) -> BattagliaZombie:
	var us: Array[Unit] = []
	for i in 5: us.append(UnitaCarte.new(i, 0, Unit.Role.MEDIC if i == 4 else Unit.Role.ASSAULT, Vector2i(0, i)))
	var b := BattagliaZombie.new(TavolaZombie.new(Vector2i(24, 18)), us, sd, [], {}); b.units.resize(5); b.mazzi[0].clear(); b._visible = [{}, {}]; b.ricordi = [{}, {}]
	for u: UnitaCarte in b.units: u.verso = Vector2i.ZERO; u.mano.clear(); u.scudo = 0
	b._refresh_sight(); return b


func morto(b: BattagliaZombie, c: Vector2i, tipo := Zombie.Tipo.VAGANTE) -> UnitaZombie: var z := b._nuovo(tipo, c); z.start_turn(); b._refresh_sight(); return z
func apre(b: BattagliaZombie, i: int, parte: int, tipo: int) -> void: var ev: Array[Dictionary] = []; b._apre(s(b, i), parte, tipo, ev)


func _ferite() -> void:
	const P := Ferite.Parte; const T := Ferite.Tipo
	var parti := {}; var rotte := 0; var N := 400
	for sd in N:
		var q := campo(sd); q.current_team = 1; var m := morto(q, Vector2i(1, 0), Zombie.Tipo.CORRIDORE if sd % 2 else Zombie.Tipo.VAGANTE); q.apply({type = "bite", unit = m.id, target = 0})
		for p in q.ferite[0]: parti[p] = parti.get(p, 0) + 1; rotte += int(q.ferite[0][p].tipo == T.FRATTURA)
	ok("ogni morso prende una parte del corpo, le braccia piu spesso %s" % parti, parti.size() == 4 and parti[P.BRACCIA] == parti.values().max())
	ok("i corridori a volte travolgono e rompono (%d%%)" % (rotte * 200 / N), absi(rotte * 200 / N - Ferite.TRAVOLGE) < 10)
	var b := campo(); var z := morto(b, Vector2i(4, 0)); var prima: int = b.tiro_noto(s(b, 0), z).chance; apre(b, 0, P.BRACCIA, T.TAGLIO)
	ok("braccia ferite: si mira peggio e si accoltella piu piano", b.tiro_noto(s(b, 0), z).chance == prima - Ferite.MIRA[P.BRACCIA] and b.danno_lama(s(b, 0), z) == Coltello.danno(s(b, 0), z) - Ferite.LAMA)
	var passi := b.reachable(s(b, 1)).size(); apre(b, 1, P.GAMBE, T.MORSO); var meno := b.reachable(s(b, 1)).size(); s(b, 1).cell = Vector2i(0, 1); b.ferite[1].clear(); apre(b, 1, P.GAMBE, T.FRATTURA)
	ok("gambe ferite: meno passi, rotte ancora meno", meno < passi and b.reachable(s(b, 1)).size() < meno and s(b, 1).scatto == 0)
	ok("un osso rotto non sanguina, un morso si", s(b, 1).sangue == 0 and s(b, 0).sangue > 0)
	apre(b, 2, P.BUSTO, T.MORSO); passi = b.reachable(s(b, 2)).size(); s(b, 2).mosse = 1; ok("busto ferito: manca il fiato al secondo scatto", b.reachable(s(b, 2)).size() < passi)
	for i in 6: apre(b, 3, P.TESTA, T.MORSO)
	ok("se una parte e gia presa ne va di mezzo un'altra", b.ferite[3].size() == 4)
	# cure
	b = campo(); b.bende[0] = 3; apre(b, 0, P.BRACCIA, T.TAGLIO); apre(b, 0, P.GAMBE, T.MORSO); b.apply({type = "bandage", unit = 0})
	ok("la benda va prima sul morso, che resta sporco", b.ferite[0][P.GAMBE].chiusa and s(b, 0).sangue > 0)
	b.apply({type = "bandage", unit = 0}); ok("poi sul taglio, che guarisce", not b.ferite[0].has(P.BRACCIA) and s(b, 0).sangue == 0 and b.bende[0] == 1)
	var ev: Array[Dictionary] = []
	for i in Ferite.FEBBRE_DOPO: b.current_team = 1; ev = b.apply({type = "end_turn"}); for m in b.living(1): m.cell = LONTANO
	ok("senza disinfettante sale la febbre, e si ha un'azione in meno", di(ev, "fever").size() == 1 and b.febbre(s(b, 0)) and s(b, 0).ap == 1)
	b.disinfettanti[0] = 1; b.apply({type = "bandage", unit = 0, con = "disinfettante"}); ok("disinfettato, passa tutto", b.ferite[0].is_empty() and b.disinfettanti[0] == 0)
	b = campo(); apre(b, 3, P.BRACCIA, T.MORSO); b.bende[4] = 1; b.apply({type = "bandage", unit = 4, target = 3}); ok("il Medico lo fascia pulito", b.ferite[3].is_empty())
	apre(b, 3, P.GAMBE, T.FRATTURA); b.bende[3] = 1; ok("su un osso rotto la benda non serve", b.apply({type = "bandage", unit = 3}).is_empty() and b.bende[3] == 1)
	b.stecche[2] = 1; b.apply({type = "bandage", unit = 2, target = 3}); ok("la stecca si, anche messa da un compagno", b.ferite[3].is_empty() and b.stecche[2] == 0)
	apre(b, 1, P.GAMBE, T.FRATTURA); s(b, 1).hp = s(b, 1).max_hp; s(b, 1).mano.assign([Carte.Id.KIT]); b.apply({type = "card", unit = 1, card = 0, to = s(b, 1).cell}); ok("il kit medico guarisce anche chi ha la vita piena", b.ferite[1].is_empty())
	b.bende[1] = 0; b.bende[2] = 2; b.apply({type = "give", unit = 2, target = 1, cosa = "benda"}); ok("le bende si passano", b.bende[1] == 1 and b.bende[2] == 1)


func _roba() -> void:
	const P := Ferite.Parte; const A := Arsenale.Arma
	var b := campo(); b.current_team = 1; for p in 4: b.vesti[0][p] = 1
	var z := morto(b, Vector2i(1, 0)); var vita := s(b, 0).hp; var ev := b.apply({type = "bite", unit = z.id, target = 0})
	ok("l'equipaggiamento ferma il morso: meno danno, niente ferita, e si consuma", s(b, 0).hp == vita - 1 and b.ferite[0].is_empty() and b.vesti[0].size() == 3 and di(ev, "para")[0].rotto)
	b = campo(); b.vesti[0][P.GAMBE] = 3; s(b, 0).mosse = 1; ev = b.apply({type = "move", unit = 0, to = Vector2i(3, 0)}); ok("con gli stivali buoni si corre zitti", di(ev, "noise").is_empty() and b.allarme == 0)
	b = campo(); z = morto(b, Vector2i(1, 0)); z.hp = 9; z.max_hp = 9; z.verso = Vector2i.LEFT; b.lame[0] = {quale = A.MAZZA, dura = 1}; ev = b.apply({type = "knife", unit = 0, target = z.id})
	ok("la mazza fa piu male, stordisce, e prima o poi si spacca", 9 - z.hp == Arsenale.ARMI[A.MAZZA].danno and z.soppresso and b.lame[0].is_empty() and di(ev, "spenta").size() == 1)
	b = campo(); z = morto(b, Vector2i(3, 0)); var z2 := morto(b, Vector2i(3, 1)); z.hp = 20; z2.hp = 20; b.fianco[0] = {quale = A.POMPA, colpi = 2}
	ev = b.apply({type = "swap", unit = 0}); ok("cambiare arma e gratis", ev.size() == 1 and s(b, 0).ap == 2 and b.seconda[0])
	var c := b.colpi[0]; b.apply({type = "shoot", unit = 0, target = z.id}); ok("il fucile a pompa prende anche chi gli sta attaccato, e usa i suoi colpi", z2.hp == 20 - 2 and b.colpi[0] == c and b.fianco[0].colpi == 1)
	z.cell = Vector2i(5, 0); s(b, 0).has_shot = false; ok("ma non arriva lontano", b.tiro_noto(s(b, 0), z).is_empty()); b.seconda[0] = false; ok("con la sua si", not b.tiro_noto(s(b, 0), z).is_empty())
	z.cell = Vector2i(3, 0); b.seconda[0] = true; s(b, 0).ap = 2; ev = b.apply({type = "shoot", unit = 0, target = z.id}); ok("finiti i colpi si butta e si torna alla propria", b.fianco[0].is_empty() and not b.seconda[0] and di(ev, "spenta").size() == 1)
	b = campo(); z = morto(b, Vector2i(4, 0)); z.hp = 20; var z3 := morto(b, Vector2i(6, 3)); z3.meta = BattagliaTattica.NESSUNA; z3.verso = Vector2i.RIGHT; b.fianco[0] = {quale = A.SILENZIATA, colpi = 6}; b.apply({type = "swap", unit = 0}); ev = b.apply({type = "shoot", unit = 0, target = z.id})
	ok("la silenziata non la sente nessuno", di(ev, "shot").size() == 1 and b.allarme == 0 and z3.meta == BattagliaTattica.NESSUNA)
	b = campo(); z = morto(b, Vector2i(4, 0)); z.hp = 20; b.apply({type = "shoot", unit = 0, target = z.id}); ok("la sua si", b.allarme > 0)
	b = campo(); var vista := {}
	for i in 60: ev.clear(); b.lame[0] = {}; b.fianco[0] = {}; b._arma(s(b, 0), Vector2i.ZERO, ev); vista[ev[0].quale] = true
	ok("si trovano tutte e cinque le armi", vista.size() == 5)
	ev.clear(); b.lame[0] = {quale = A.ASCIA, dura = 6}; b.fianco[0] = {quale = A.POMPA, colpi = 1}; b._arma(s(b, 0), Vector2i.ZERO, ev); ok("chi le ha gia trova colpi per la sua", b.fianco[0].colpi == 1 + Arsenale.COLPI_IN_PIU and ev[0].vecchia)
	for i in 5: b._veste(s(b, 1), Vector2i.ZERO, ev)
	ok("quattro pezzi, uno per parte", b.vesti[1].size() == 4)
	for k in Zombie.POSTI: if Array(Zombie.POSTI[k].pesi).reduce(func(x: int, y: int) -> int: return x + y) != 100: ok("i pesi di %s fanno 100" % k, false)


func _run() -> void:
	_ferite(); _roba(); print("--- %d errori" % bad); quit(1 if bad else 0)
