extends SceneTree
## IL QUINTO OPERATORE contro i morti: niente fuoco, copre chi ha vicino, cassa dei rifornimenti se e a portata, cadaveri ogni tanto. E i morti che non restano in fila.
const T := Zombie.Tipo
const R := Unit.Role
var m := MappaSupermercatoZombie.new(); var bad := 0
func ok(n: String, v: bool) -> void:
	print("OK      " if v else "ERRORE  ", n)
	if not v: bad += 1
func morto(b: BattagliaMana, t: T, c: Vector2i, vita := 9) -> UnitaZombie:
	var z := b._nuovo(t, c); z.verso = Vector2i(-1, 0); z.max_hp = vita; z.hp = vita; b._refresh_sight(); return z


## Il quinto (un assalto, senza carte e senza mana) in (5, 5), gli altri dove si dice. Niente casse, cosi si vede cosa sceglie.
func campo(altri: Array, da := Vector2i(5, 5), orda := true) -> BattagliaMana:
	var b := BattagliaMana.crea(m, m.tavola(m.board), 7, [R.ASSAULT, R.SCOUT, R.MEDIC, R.HEAVY, R.SNIPER])
	for i in 5: b.units[i].cell = da if i == 0 else altri[i - 1]; b.units[i].verso = Vector2i(1, 0); b.units[i].mano.clear(); b.units[i].ap = 2 if i == 0 else 0
	for c in b.casse: b.casse[c] = false
	b.fase = b.Fase.ORDA if orda else b.Fase.PAUSA; b.ondata = 1; b.in_arrivo.clear(); b.mana = 0; b.corpi.clear(); b._refresh_sight(); return b


## Un turno intero del quinto: tutte le mosse che fa, e ogni casella su cui passa.
func turno(b: BattagliaMana, bot := CpuCompagno.new()) -> Dictionary:
	var out := {mosse = [], caselle = [], rifiutate = 0}; var u := b.units[0]
	for i in 8:
		var a := bot.choose(b)
		if a.get("unit", -1) != 0: break
		if a.type == "move":
			var da := b.reachable(u); var q: Vector2i = a.to
			while q != u.cell: out.caselle.append(q); q = da[q]
		out.mosse.append(a.type)
		if b.apply(a).is_empty(): out.rifiutate += 1; break
		if not u.is_alive() or b.is_over or b.current_team != 0: break
	return out


func vicino(b: BattagliaMana) -> int:
	var d := Cpu.distances(b.board, [b.units[1].cell] as Array[Vector2i]); return d.get(b.units[0].cell, 99)


const LONTANI := [Vector2i(4, 8), Vector2i(4, 9), Vector2i(4, 10), Vector2i(4, 11)]


func _init() -> void:
	m.build_rules(); _pericoli(); _combatte(); _copre(); _roba(); _tappo(); _strettoia(); _fila(); _notti()
	print("ERRORI: ", bad); m.free(); quit(1 if bad else 0)


func _pericoli() -> void:
	var b := campo(LONTANI); b._tav().fuoco[Vector2i(5, 5)] = 5; b._tav().fuoco[Vector2i(6, 5)] = 5; var t := turno(b)
	ok("se sta nel fuoco esce, e non finisce in altro fuoco", b.units[0].cell not in b._tav().fuoco and t.rifiutate == 0)
	b = campo(LONTANI); b.acido[Vector2i(5, 5)] = 5; turno(b); ok("esce anche dall'acido", b.units[0].cell != Vector2i(5, 5) and not b.acido.has(b.units[0].cell))
	b = campo(LONTANI); b.spore[Vector2i(5, 5)] = 5; turno(b); ok("e dalle spore", b.units[0].cell != Vector2i(5, 5) and not b.spore.has(b.units[0].cell))
	b = campo(LONTANI); var strada := Cpu.distances(b.board, [Vector2i(4, 8)] as Array[Vector2i])
	for c: Vector2i in strada: if strada[c] == 2: b._tav().fuoco[c] = 9
	var passa := false
	for i in 4:
		t = turno(b); passa = passa or t.caselle.any(func(c: Vector2i) -> bool: return b._tav().fuoco.has(c)); b.units[0].ap = 2; b.units[0].mosse = 0
	ok("per raggiungere gli altri non attraversa le fiamme", not passa)


func _combatte() -> void:
	var b := campo([Vector2i(5, 7), Vector2i(4, 9), Vector2i(4, 10), Vector2i(4, 11)]); var z := morto(b, T.GONFIO, Vector2i(6, 5), 1); var t := turno(b)
	ok("il gonfio accanto non lo accoltella e non gli spara addosso", "knife" not in t.mosse and (not "shoot" in t.mosse or not b._accanto(b.units[0].cell, z.cell)))
	b = campo(LONTANI); morto(b, T.VAGANTE, Vector2i(6, 5), 1); morto(b, T.VAGANTE, Vector2i(20, 1), 99); ok("un vagante accanto si", turno(b).mosse[0] == "knife")
	b = campo(LONTANI); morto(b, T.VAGANTE, Vector2i(8, 5)); b.casse[b.casse.keys()[0]] = true; ok("con un morto a tiro spara, non va a frugare", "shoot" in turno(b).mosse)


func _copre() -> void:
	var b := campo([Vector2i(12, 5), Vector2i(12, 6), Vector2i(13, 5), Vector2i(13, 6)]); morto(b, T.VAGANTE, Vector2i(20, 1), 99); var prima := vicino(b); var cella := b.units[0].cell
	turno(b); ok("rimasto indietro, torna dal compagno (%d passi, poi %d)" % [prima, vicino(b)], b.units[0].cell != cella and vicino(b) < prima)
	b = campo([Vector2i(5, 7), Vector2i(4, 9), Vector2i(4, 10), Vector2i(4, 11)]); morto(b, T.VAGANTE, Vector2i(20, 1), 99); var t := turno(b)
	ok("se e gia vicino non si allontana, e finisce di guardia", vicino(b) <= CpuCompagno.ACCANTO + 1 and "guard" in t.mosse)


## Fermo in un corridoio tappa la strada agli altri: finisce il turno altrove, ma sempre vicino.
func _strettoia() -> void:
	m.build_rules(); var provate := 0; var tappa := 0; var via := 0
	for c: Vector2i in [Vector2i(9, 3), Vector2i(4, 7), Vector2i(12, 6), Vector2i(12, 8), Vector2i(4, 11), Vector2i(20, 11), Vector2i(23, 12)]:
		var passi := Cpu.distances(m.board, [c] as Array[Vector2i]); var altri: Array = passi.keys().filter(func(q: Vector2i) -> bool: return passi[q] in [3, 4]); if altri.size() < 4: continue
		var b := campo(altri.slice(0, 4), c); morto(b, T.VAGANTE, Vector2i(20, 1), 99); if not CpuCompagno._tappa(b.board, c): continue
		turno(b); provate += 1; tappa += int(CpuCompagno._tappa(b.board, b.units[0].cell)); via += int(vicino(b) > CpuCompagno.ACCANTO + 3)
	ok("partito da una strettoia, non ci resta: %d su %d tappano ancora, %d si allontanano" % [tappa, provate, via], provate >= 4 and tappa <= 1 and via == 0)


func _roba() -> void:
	for lontana in [false, true]:
		var b := campo([Vector2i(5, 6), Vector2i(4, 6), Vector2i(4, 7), Vector2i(4, 5)], Vector2i(5, 5), false); var passi := Cpu.distances(b.board, [Vector2i(5, 5)] as Array[Vector2i]); var c := Vector2i(-1, -1)
		for q: Vector2i in passi: if (passi[q] == 4 if not lontana else passi[q] == 14) and not b._is_occupied(q): c = q; break
		b.casse[c] = true; b.posti[c] = Ondate.CASSA; var bot := CpuCompagno.new(); var preso := false
		for i in 3: preso = preso or "search" in turno(b, bot).mosse; b.units[0].ap = 2; b.units[0].mosse = 0
		ok("la cassa dei rifornimenti %s" % ("lontana la lascia" if lontana else "vicina la va a prendere"), preso != lontana)
	var b := campo([Vector2i(5, 6), Vector2i(4, 6), Vector2i(4, 7), Vector2i(4, 5)], Vector2i(5, 5), false); var bot := CpuCompagno.new(); var volte := 0
	for c in [Vector2i(6, 5), Vector2i(6, 6), Vector2i(5, 4)]: var z := morto(b, T.VAGANTE, c); z.hp = 0; b._muoiono([z], [] as Array[Dictionary])
	for i in 3: volte += turno(b, bot).mosse.count("loot"); b.units[0].ap = 2; b.units[0].mosse = 0
	ok("nello stesso round fruga un cadavere solo (%d, corpi %d)" % [volte, b.corpi.size()], volte == 1)


## Davanti ha altri morti che gli tappano la strada piu corta. Prima restava fermo; adesso gira largo dove si puo.
func _tappo() -> void:
	var piantati := 0; var girano := 0; var meta := Vector2i(5, 5); var passi := Cpu.distances(campo(LONTANI).board, [meta] as Array[Vector2i])
	for c: Vector2i in passi:
		if passi[c] < 5 or passi[c] > 9 or c in LONTANI: continue
		var b := campo(LONTANI); var z := morto(b, T.VAGANTE, c); z.ap = 2; z.meta = meta
		for q: Vector2i in passi: if passi[q] < passi[c] and passi[q] >= passi[c] - 2 and (q - c).length_squared() <= 4 and not b._is_occupied(q): morto(b, T.VAGANTE, q)
		if not CpuInfezione.new(1)._verso(b, z).is_empty() or CpuOndate._giro_largo(b, z) == c: continue
		piantati += 1; var a := CpuOndate.new(1)._verso(b, z); girano += int(a.get("type", "") == "move" and b.reachable(z).has(a.to))
	ok("strada tappata da altri morti: in %d casi stava fermo, in %d adesso gira largo" % [piantati, girano], piantati > 0 and girano == piantati)


## Orde intere: pochi fermi, e i due computer di una partita online devono vederli muovere uguali.
func _fila() -> void:
	var fermi := 0; var turni := 0; var uguali := true
	for s in 2:
		var giri: Array[String] = []
		for volta in 2:
			seed(s * 10 + volta); var b := BattagliaMana.crea(m, m.tavola(m.board), 40 + s, Battle.SQUAD); var testa := CpuOndate.new(40 + s); var noi := CpuSuperstite.new(); var chi := {}; var nota := ""; var k := 0
			while not b.is_over and b.ondata < 5 and k < 900:
				k += 1; var a: Dictionary = (testa if b.current_team == 1 else noi).choose(b)
				if b.current_team == 1:
					nota += str(a)
					if a.type != "end_turn": chi[a.get("unit", -1)] = true
					else:
						for z: UnitaZombie in b.living(1): if not b.dorme(z) and z.meta != BattagliaTattica.NESSUNA: turni += 1; fermi += int(not chi.has(z.id) and not b.living(0).any(func(x: Unit) -> bool: return b._vicina(x.cell, z.cell)))
						chi.clear()
				if b.apply(a).is_empty(): ok("mossa valida %s" % a, false); break
			giri.append(nota)
		uguali = uguali and giri[0] == giri[1]
	ok("i morti non restano in fila: fermi %d su %d" % [fermi, turni], turni > 50 and fermi * 100 <= turni * 8); ok("stesso seme, stesse mosse: online restano uguali sui due computer", uguali)


func _notti() -> void:
	var rif := 0; var turni := 0; var scotta := 0; var ms := 0; var bot: CpuCompagno
	for s in 2:
		seed(s); var mp: Mappa = m if s == 0 else MappaPresidio.new()
		if s == 1: mp.build_rules()
		var b: BattagliaMana = BattagliaPresidio.crea(mp, mp.tavola(mp.board), 60 + s, Battle.SQUAD); var ai := [CpuSuperstite.new(), CpuOndate.new(s)]; bot = CpuCompagno.new(); var k := 0; var t0 := Time.get_ticks_msec()
		while not b.is_over and k < 3000 and Time.get_ticks_msec() - t0 < 8000:
			k += 1; var u := b.units[4] as UnitaCarte
			if b.current_team == 1: b.apply(ai[1].choose(b)); continue
			var suo := u.ap; u.ap = 0; var a: Dictionary = ai[0].choose(b); u.ap = suo
			if a.type != "end_turn": b.apply(a); continue
			for i in 8:
				if not u.is_alive() or b.is_over or b.current_team != 0: break
				for x in b.living(0): if x != u: x.ap = 0
				var t := Time.get_ticks_msec(); a = bot.choose(b); ms = maxi(ms, Time.get_ticks_msec() - t)
				if a.get("unit", -1) != u.id: break
				if b.apply(a).is_empty(): rif += 1; print("  rifiutata ", a); break
			if u.is_alive() and not b.is_over: turni += 1; scotta += int(b._tav().fuoco.has(u.cell) or b.acido.has(u.cell) or b.spore.has(u.cell))
			if not b.is_over and b.current_team == 0: b.apply({type = "end_turn"})
		if s == 1: mp.free()
	ok("due notti sulle due mappe: %d turni, nessuna mossa rifiutata, finiti nel fuoco %d" % [turni, scotta], turni > 10 and rif == 0 and scotta * 50 <= turni); ok("pensa in fretta: al massimo %d ms" % ms, ms < 250)
