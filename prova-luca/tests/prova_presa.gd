extends SceneTree
## La presa dei morti (carte/presa.gd): contatto, graffio o morso, afferrati, divincolarsi. Solo regole, senza scena.
var bad := 0
const LONTANO := Vector2i(23, 17)
const T := Zombie.Tipo


func _init() -> void: _run()
func ok(n: String, v: bool) -> void:
	print("OK      " if v else "ERRORE  ", n)
	if not v: bad += 1
func di(ev: Array[Dictionary], t: String) -> Array: return ev.filter(func(e: Dictionary) -> bool: return e.type == t)
func s(b: BattagliaZombie, i: int) -> UnitaCarte: return b.units[i]


func campo(sd := 1, orda := false) -> BattagliaZombie:
	var us: Array[Unit] = []
	for i in 5: us.append(UnitaCarte.new(i, 0, Unit.Role.ASSAULT, Vector2i(0, 3 * i + 1)))
	var tav := TavolaZombie.new(Vector2i(24, 18)); var b: BattagliaZombie = BattagliaOrda.new(tav, us, sd, [], {}) if orda else BattagliaZombie.new(tav, us, sd, [], {})
	b.units.resize(5); b.mazzi[0].clear(); b._visible = [{}, {}]; b.ricordi = [{}, {}]
	for u: UnitaCarte in b.units: u.verso = Vector2i.ZERO; u.mano.clear(); u.scudo = 0; u.max_hp = 90; u.hp = 90
	b.current_team = 1; b._refresh_sight(); return b


func morto(b: BattagliaZombie, c: Vector2i, tipo := T.VAGANTE) -> UnitaZombie: var z := b._nuovo(tipo, c); z.start_turn(); b._refresh_sight(); return z
func morde(b: BattagliaZombie, z: UnitaZombie, chi := 0) -> Array[Dictionary]: return b.apply({type = "bite", unit = z.id, target = chi})
## Un altro turno dei morti, senza che ne entrino di nuovi a dare fastidio.
func giro(b: BattagliaZombie) -> void:
	b.current_team = 1; b._allenta()
	for z in b.living(1): z.start_turn()


func _contatto() -> void:
	var b := campo(); var z := morto(b, Vector2i(3, 1)); b.apply({type = "move", unit = z.id, to = Vector2i(1, 1)})
	ok("il vagante che arriva dritto e lanciato, e prende una volta su due", z.corsi == 2 and z.curve == 0 and Presa.lanciato(z) and b.contatto(z, s(b, 0)) == Presa.LANCIATO[T.VAGANTE])
	b = campo(); z = morto(b, Vector2i(2, 1)); b.apply({type = "move", unit = z.id, to = Vector2i(1, 1)}); ok("di una casella sola arriva corto, e sbaglia meno", not Presa.lanciato(z) and b.contatto(z, s(b, 0)) == Presa.LANCIATO[T.VAGANTE] + Presa.CORTO)
	b = campo(); z = morto(b, Vector2i(2, 2)); b.apply({type = "move", unit = z.id, to = Vector2i(1, 1)}); ok("e girando perde la rincorsa", z.curve == 1 and not Presa.lanciato(z))
	z.scomposto = true; ok("ferito mentre arriva, prende meno", b.contatto(z, s(b, 0)) == Presa.LANCIATO[T.VAGANTE] + Presa.CORTO + Presa.FERITO)
	giro(b); ok("chi e gia addosso quasi non sbaglia", b.contatto(z, s(b, 0)) == Presa.ADDOSSO and not z.scomposto)
	z.hp = 0; b = campo(); z = morto(b, Vector2i(3, 1), T.CORRIDORE); b.apply({type = "move", unit = z.id, to = Vector2i(1, 1)}); var solo := b.contatto(z, s(b, 0)); morto(b, Vector2i(0, 0)); morto(b, Vector2i(0, 2))
	ok("in branco prendono di piu", b.contatto(z, s(b, 0)) == solo + 2 * Presa.IN_BRANCO)
	var fuori := 0
	for t: T in T.values():
		z.tipo = t
		for c in [0, 1, 5]:
			for g in 2:
				z.corsi = c; z.curve = g; z.scomposto = g == 1
				for a in 8: var p := Presa.contatto(z, a % 2 == 0, a); fuori += int(p < Presa.MINIMO or p > Presa.MASSIMO)
	ok("mai sotto il minimo, mai sopra il massimo", fuori == 0)


func _dadi() -> void:
	var N := 1500; var presi := 0; var veri := [0, 0, 0]; var colpi := [0, 0, 0]; var intatti := true; var graffi_puliti := true; var travolti := 0; var corsi := 0
	for sd in N:
		var b := campo(sd); var z := morto(b, Vector2i(1, 1)); z.inizio = LONTANO; z.corsi = 2
		for k in 3:
			var vita := s(b, 0).hp; var ferite: int = b.ferite[0].size(); var ev := morde(b, z); var m := di(ev, "bite")
			if k == 0: presi += int(not m.is_empty())
			if m.is_empty(): intatti = intatti and di(ev, "lunge").size() == 1 and s(b, 0).hp == vita and b.ferite[0].size() == ferite
			else:
				var g: int = b.presa[0] - 1; colpi[g] += 1; veri[g] += int(m[0].vero)
				if not m[0].vero: graffi_puliti = graffi_puliti and s(b, 0).hp == vita - 2 and b.ferite[0].size() == ferite
			giro(b)
		b = campo(sd); z = morto(b, Vector2i(1, 1), T.CORRIDORE); z.inizio = LONTANO; z.corsi = 2 if sd % 2 else 1
		var r := di(morde(b, z), "bite")
		if not r.is_empty() and not r[0].vero:
			if sd % 2: corsi += 1; travolti += int(r[0].travolge)
			elif r[0].travolge: graffi_puliti = false
	ok("lanciato prende %d%%" % (presi * 100 / N), absi(presi * 100 / N - 50) <= 4)
	ok("chi manca non fa niente", intatti); ok("il graffio toglie vita e non infetta; senza rincorsa il corridore non travolge", graffi_puliti)
	for g in 3: var p: int = veri[g] * 100 / colpi[g]; ok("presa %d: morso vero %d%%" % [g + 1, p], absi(p - Presa.MORSO[g + 1]) <= 5)
	ok("il corridore lanciato travolge (%d%% dei graffi)" % (travolti * 100 / corsi), absi(travolti * 100 / corsi - Ferite.TRAVOLGE) <= 8)


## Attacca finche non lo prende.
func _prende(b: BattagliaZombie, z: UnitaZombie) -> void:
	for i in 40:
		z.ap = 2; z.accoltellato = false; z.inizio = z.cell
		if not di(morde(b, z), "bite").is_empty(): return


func _tenuti() -> void:
	var b := campo(); var z := morto(b, Vector2i(1, 1)); var y := morto(b, Vector2i(0, 0)); var u := s(b, 0); var libero := campo(); libero.current_team = 0
	_prende(b, z); _prende(b, y); ok("due morti nello stesso turno: la presa sale una volta sola", b.presa[0] == 1 and not b.afferrato(u))
	giro(b); _prende(b, y); ok("il turno dopo sale, e si e afferrati, chiunque morda", b.presa[0] == 2 and b.afferrato(u))
	b.current_team = 0; u.start_turn(); b.ferite[0].clear(); ok("afferrati si fanno %d caselle in meno e non si corre" % Presa.FRENO, b.passo_di(u) == maxi(1, u.passo() - Presa.FRENO) and b.corsa_di(u) == 0 and b.reachable(u).size() < libero.reachable(s(libero, 0)).size())
	ok("chi non e tenuto non si divincola", b.apply({type = "wrest", unit = 1}).is_empty())
	var ap := u.ap; var ev := b.apply({type = "wrest", unit = 0}); ok("ci si divincola con 1 azione, sempre", di(ev, "wrest").size() == 1 and u.ap == ap - 1 and not b.presa.has(0) and not b.afferrato(u) and b.passo_di(u) == u.passo())
	b.presa[0] = 3; z.soppresso = true; y.hp = 0; ok("se chi ti tiene e stordito o morto, si va", not b.afferrato(u)); z.soppresso = false
	z.cell = Vector2i(2, 1); b._allenta(); ok("staccati di poco: la presa cala di uno", b.presa[0] == 2)
	z.cell = Vector2i(3, 1); b._allenta(); ok("a tre caselle sparisce", not b.presa.has(0))
	# chi para compra tempo
	b = campo(); z = morto(b, Vector2i(1, 1)); for p in 4: b.vesti[0][p] = 3
	_prende(b, z); ok("il colpo parato non stringe e non morde", not b.presa.has(0) and b.ferite[0].is_empty())
	Presa.spenta = true; b = campo(3, true); z = morto(b, Vector2i(1, 1), T.BESTIONE); _prende(b, z); ok("spenta, non stringe nessuno", b.presa.is_empty()); Presa.spenta = false
	# il computer
	b = campo(); z = morto(b, Vector2i(1, 2)); s(b, 1).cell = Vector2i(0, 3); s(b, 1).hp = 1; b.presa[0] = 1; b._refresh_sight(); ok("i morti insistono su chi tengono gia", CpuZombie.new(1).choose(b).get("target", -1) == 0)
	# pugno
	b = campo(3, true); z = morto(b, Vector2i(1, 1), T.BESTIONE); _prende(b, z); ok("il pugno del bestione stringe ma non infetta", b.presa.get(0, 0) == 1 and b.ferite[0].values().all(func(f: Dictionary) -> bool: return f.tipo != Ferite.Tipo.MORSO))


func _run() -> void:
	_contatto(); _dadi(); _tenuti(); print("--- %d errori" % bad); quit(1 if bad else 0)
