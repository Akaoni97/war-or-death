extends SceneTree
## L'ONDA D'URTO nella Sopravvivenza zombie, le regole (BattagliaScossa). Le stesse del DeathMatch, provate in prova_fisica.gd; qui quello che cambia coi morti.
const T := Zombie.Tipo
const R := Unit.Role
const C := Vector2i(10, 9)       # dove scoppia
const EST := Vector2i(11, 9)
var bad := 0
func ok(n: String, v: bool) -> void:
	print("OK      " if v else "ERRORE  ", n)
	if not v: bad += 1
func di(ev: Array, tipo: String) -> Array: return ev.filter(func(e: Dictionary) -> bool: return e.type == tipo)
func spinta(ev: Array, x: Unit) -> Dictionary: var p := ev.filter(func(e: Dictionary) -> bool: return e.type == "push" and e.unit == x.id); return p[0] if p.size() == 1 else {}


## Campo aperto: i nostri lontani, uno zombie lontanissimo che tiene viva l'orda.
func campo(prepara := Callable()) -> BattagliaMana:
	var t := TavolaZombie.new(Vector2i(24, 18))
	if prepara.is_valid(): prepara.call(t)
	var us: Array[Unit] = []
	for i in 5: var u := UnitaCarte.new(i, 0, [R.ASSAULT, R.MEDIC, R.HEAVY, R.SNIPER, R.SCOUT][i], Vector2i(i * 2, 0)); u.verso = Vector2i(0, 1); us.append(u)
	var b := BattagliaMana.new(t, us, 7, [], {}); b.fase = b.Fase.ORDA; b.ondata = 1; b.in_arrivo.clear(); b.mana = Mana.MASSIMO; morto(b, T.VAGANTE, Vector2i(23, 17), 99); return b


func morto(b: BattagliaMana, t: T, c: Vector2i, vita := 9) -> UnitaZombie: var z := b._nuovo(t, c); z.max_hp = vita; z.hp = vita; z.verso = Vector2i(-1, 0); b._refresh_sight(); return z


## Una granata vera, dalla mano del primo: passa per apply come in partita.
func bum(b: BattagliaMana, dove := C) -> Array[Dictionary]:
	var u := b.units[0] as UnitaCarte; u.cell = dove + Vector2i(0, -4); u.verso = Vector2i(0, 1); u.ap = 2; u.mano = [Carte.Id.GRANATA] as Array[int]; b._refresh_sight()
	return b.apply({type = "card", unit = 0, card = 0, to = dove})


func _init() -> void:
	_volano(); _grossi(); _nuovi(); _sbattono(); _cane(); _finiscono(); _muoiono(); _barile_e_gonfio(); _anteprima(); _partite()
	print("ERRORI: ", bad); quit(1 if bad else 0)


func _volano() -> void:
	var b := campo(); var z := morto(b, T.VAGANTE, EST); var o := morto(b, T.CORRIDORE, Vector2i(9, 8)); var centro := morto(b, T.VAGANTE, C); var ev := bum(b); var p := spinta(ev, z)
	ok("la granata parte", di(ev, "card").size() + di(ev, "play").size() > 0 or not ev.is_empty())
	ok("il morto vola di una casella", z.cell == Vector2i(12, 9) and p.esito == "libero" and p.from == EST and p.to == z.cell); ok("perde solo i danni della granata", z.hp == 9 - Carte.GRANATA_DANNO)
	ok("di traverso uguale", o.cell == Vector2i(8, 7)); ok("chi sta al centro resta li", centro.cell == C and spinta(ev, centro).is_empty())
	b = campo(); var u := b.units[1] as UnitaCarte; u.cell = Vector2i(9, 9); u.guardia = true; ev = bum(b); ok("anche i nostri, e perdono la guardia", u.cell == Vector2i(8, 9) and not u.guardia and spinta(ev, u).esito == "libero")
	b = campo(); z = morto(b, T.CORRIDORE, EST, Carte.GRANATA_DANNO); ev = bum(b); ok("chi muore cade dove sta", not z.is_alive() and spinta(ev, z).is_empty() and b.corpi[EST] == [z.id])


func _grossi() -> void:
	for t: T in T.values():
		var b := campo(); var z := morto(b, t, EST, 30); var ev := bum(b); var fermo := BattagliaRazze._grosso(z)
		ok("%s %s" % [z.nome(), "resta dov'e" if fermo else "vola"], fermo == (z.boss() or t == T.BESTIONE) and (z.cell == EST) == fermo and spinta(ev, z).is_empty() == fermo and z.hp < 30)


## I tre di Nicholas: il carrellista si rifa la corsia dalla casella nuova, il finto morto sbattuto non finge, il bruciato lascia fuoco dove stava.
func _nuovi() -> void:
	var muro := func(t: TavolaZombie) -> void: t.add_wall(EST, Vector2i(12, 9))
	var b := campo(); var z := morto(b, T.CARRELLISTA, EST); z.carica = Vector2i(-1, 0); bum(b); ok("il carrellista spinto tiene la mira e riparte dalla casella nuova", z.cell == Vector2i(12, 9) and z.carica == Vector2i(-1, 0) and b.corsia_di(z).size() > 0 and b.corsia_di(z)[0] == EST)
	b = campo(muro); z = morto(b, T.CARRELLISTA, EST); z.carica = Vector2i(-1, 0); bum(b); ok("se il muro lo tiene li non cambia niente", z.cell == EST and z.carica == Vector2i(-1, 0))
	b = campo(muro); z = morto(b, T.FINTO, EST, Carte.GRANATA_DANNO + Urto.CONTRO); bum(b); ok("il finto morto ucciso dalla botta non finge", not z.is_alive() and not z.finge and z.finito)
	b = campo(muro); z = morto(b, T.FINTO, EST); bum(b); ok("se resta vivo potra fingere ancora", z.is_alive() and not z.finito)
	b = campo(); z = morto(b, T.BRUCIATO, EST); var ev := bum(b); ok("il bruciato lascia fuoco dove stava", b._tav().fuoco.has(EST) and di(ev, "trail").size() == 1 and z.cell == Vector2i(12, 9))
	b = campo(func(t: TavolaZombie) -> void: t.add_crate(Vector2i(13, 9)); t.barili[Vector2i(13, 9)] = true); z = morto(b, T.BRUCIATO, EST); ev = bum(b); ok("spinto addosso a un barile lo fa saltare, e torna indietro", di(ev, "boom").size() == 1 and not b.board.barili.has(Vector2i(13, 9)) and di(ev, "push").size() == 2 and z.cell == EST)


func _sbattono() -> void:
	var b := campo(func(t: TavolaZombie) -> void: t.add_wall(EST, Vector2i(12, 9))); var z := morto(b, T.VAGANTE, EST); var ev := bum(b); var h := di(ev, "hurt").filter(func(e: Dictionary) -> bool: return e.unit == z.id and e.get("urto", "") == "muro")
	ok("contro il muro: fermo e un danno in piu", z.cell == EST and z.hp == 9 - Carte.GRANATA_DANNO - Urto.CONTRO and h.size() == 1)
	b = campo(func(t: TavolaZombie) -> void: t.add_crate(Vector2i(12, 9))); z = morto(b, T.VAGANTE, EST); ev = bum(b); ok("contro uno scaffale uguale", z.cell == EST and spinta(ev, z).esito == "riparo" and z.hp == 9 - Carte.GRANATA_DANNO - Urto.CONTRO)
	b = campo(); z = morto(b, T.VAGANTE, EST); var x := morto(b, T.VAGANTE, Vector2i(12, 9)); ev = bum(b); ok("uno addosso all'altro: uno a testa", z.cell == EST and z.hp == 9 - Carte.GRANATA_DANNO - Urto.CONTRO and x.hp == 9 - Urto.CONTRO and spinta(ev, z).contro == x.id)
	b = campo(); z = morto(b, T.VAGANTE, EST); var g := morto(b, T.BESTIONE, Vector2i(12, 9), 30); ev = bum(b); ok("contro un bestione: si fanno male tutti e due, nessuno si sposta", z.cell == EST and g.cell == Vector2i(12, 9) and g.hp == 30 - Urto.CONTRO)


func _cane() -> void:
	var b := campo(); b.cane = {cell = Vector2i(12, 9), vita = Mana.CANE_VITA, dura = 3, di = 4}; var z := morto(b, T.VAGANTE, EST); var ev := bum(b)
	ok("contro il cane robot: non gli finisce sopra", z.cell == EST and spinta(ev, z).esito == "soldato" and z.hp == 9 - Carte.GRANATA_DANNO - Urto.CONTRO); ok("e il cane prende la botta", (b.cane.is_empty() or b.cane.vita == Mana.CANE_VITA - Urto.CONTRO) and di(ev, "cane_ferito").size() == 1)
	b = campo(); b.cane = {cell = Vector2i(12, 9), vita = 1, dura = 3, di = 4}; morto(b, T.VAGANTE, EST); ev = bum(b); ok("se era all'ultimo si rompe", b.cane.is_empty() and di(ev, "cane_via").size() == 1)


func _finiscono() -> void:
	var b := campo(); b.acido[Vector2i(8, 9)] = 4; var u := b.units[2] as UnitaCarte; u.cell = Vector2i(9, 9); u.hp = u.max_hp; u.scudo = 0; bum(b); ok("chi finisce nell'acido si brucia", u.cell == Vector2i(8, 9) and u.hp == u.max_hp - Carte.GRANATA_DANNO - Bestiario.ACIDO_DANNO)
	b = campo(); u = b.units[2]; u.cell = Vector2i(9, 9); b.fase = b.Fase.FUGA; b.uscita = [Vector2i(8, 9)] as Array[Vector2i]; bum(b); ok("chi finisce sull'uscita e salvo", u.id in b.salvi)
	b = campo(); var z := morto(b, T.VAGANTE, EST); u = b.units[1]; u.cell = Vector2i(12, 12); u.verso = Vector2i(0, -1); u.guardia = true; b._refresh_sight(); var ev := bum(b); ok("chi e di guardia non spara a chi vola, e resta di guardia", di(ev, "shot").is_empty() and di(ev, "shot_muto").is_empty() and u.guardia and z.cell == Vector2i(12, 9))


func _muoiono() -> void:
	var b := campo(func(t: TavolaZombie) -> void: t.add_wall(EST, Vector2i(12, 9))); var z := morto(b, T.CORRIDORE, EST, Carte.GRANATA_DANNO + Urto.CONTRO); var prima := b.abbattuti; bum(b); ok("morto per la botta: conta una volta sola", not z.is_alive() and b.abbattuti == prima + 1 and b.corpi[EST].count(z.id) <= 1)
	b = campo(); z = morto(b, T.GONFIO, EST); var x := morto(b, T.VAGANTE, Vector2i(12, 9)); z.hp = Carte.GRANATA_DANNO + Urto.CONTRO; var ev := bum(b); ok("il gonfio che sbatte scoppia, e chi gli sta accanto lo sente", di(ev, "burst").size() == 1 and x.hp == 9 - Urto.CONTRO - Bestiario.SCOPPIO)


func _barile_e_gonfio() -> void:
	var b := campo(func(t: TavolaZombie) -> void: t.add_crate(C); t.barili[C] = true); var z := morto(b, T.VAGANTE, EST); var ev: Array[Dictionary] = []; b._scoppia(C, ev); ok("spinge anche il barile", z.cell == Vector2i(12, 9) and spinta(ev, z).esito == "libero")
	b = campo(); var g := morto(b, T.GONFIO, C); z = morto(b, T.VAGANTE, EST); ev = [] as Array[Dictionary]; g.hp = 0; b._fa_bum(g, ev); ok("il gonfio no: fa male e basta", z.cell == EST and di(ev, "push").is_empty() and z.hp == 9 - Bestiario.SCOPPIO)


## Quello che l'anteprima promette, chi sta li, lo fa davvero.
func _anteprima() -> void:
	var male := 0; var viste := 0
	for sd in 40:
		var r := RandomNumberGenerator.new(); r.seed = sd
		var b := campo(func(t: TavolaZombie) -> void: for i in 3: t.add_crate(C + Vector2i(r.randi_range(-2, 2), 2 if i else -2))); var z := morto(b, T.values()[r.randi_range(0, 3)], C + [Vector2i(1, 0), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(0, 1)][sd % 4], 20)
		var p := b.spinta(z, C, b.posizioni()); var ev := bum(b); var e := spinta(ev, z); viste += int(not e.is_empty())
		if p.is_empty() != e.is_empty() or not p.is_empty() and (p.esito != e.esito or z.cell != (p.to if p.esito in ["libero", "cade"] else e.from)): male += 1
	ok("anteprima e fatti coincidono (%d spinte)" % viste, male == 0 and viste > 20)


## Partite vere col computer: finiscono, e mai due nella stessa casella.
func _partite() -> void:
	var m := MappaSupermercatoZombie.new(); m.build_rules(); var spinte := 0; var doppi := 0; var ferme := 0; var t0 := Time.get_ticks_msec(); var n := 0
	for s in range(60, 66):
		if Time.get_ticks_msec() - t0 > 40000: break
		n += 1; var b := BattagliaMana.crea(m, m.tavola(m.board), s, [R.ASSAULT, R.GRENADIER, R.HEAVY, R.MEDIC, R.SCOUT]); var c := [CpuSuperstite.new(), CpuOndate.new(s)]; var mosse := 0
		while not b.is_over and mosse < 4000:
			mosse += 1; var ev := b.apply(c[b.current_team].choose(b))
			if ev.is_empty(): break
			spinte += ev.filter(func(e: Dictionary) -> bool: return e.type == "push" and e.has("esito")).size(); var qui := {}
			for u in b.units: if u.is_alive(): doppi += int(qui.has(u.cell)); qui[u.cell] = true
		ferme += int(not b.is_over)
	ok("%d partite finite, %d spinte" % [n, spinte], ferme == 0 and spinte > 0); ok("mai due nella stessa casella", doppi == 0)
