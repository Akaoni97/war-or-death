extends SceneTree
## godot --headless --path . -s res://tests/prova_porte.gd
## Le porte in prova (Porte, Sviluppatori): tavola, aprire, sfondare, scoppi, sorteggio, stanze del Supermercato, computer. E spente non cambia niente.
const P := preload("res://partita/partita_tattica.gd")
const QUA := Vector2i(3, 4)
const LA := Vector2i(4, 4)
const T := Porte.Tipo
const S := Porte.Stato
var bad := 0


func ok(n: String, v: bool) -> void: bad += int(not v); print("OK      " if v else "ERRORE  ", n)
func s(b: Battle, i: int) -> UnitaCarte: return b.units[i] as UnitaCarte
func di(ev: Array[Dictionary], t: String) -> Array: return ev.filter(func(e: Dictionary) -> bool: return e.type == t)


func _init() -> void:
	await process_frame; _interruttore(); _tavola(); _aprire(); _calci(); _scoppio(); _sa_e_non_sa(); _sorteggio(); _stanze(); _dormono(); _niente_davanti(); _computer()
	print("PROVA PORTE: ", "OK" if bad == 0 else "ERRORI %d" % bad); quit(bad)


## Un muro da cima a fondo tra x 3 e 4 con una porta a y 4. Lo 0 ci sta attaccato, il 5 e di la.
func campo(stato := S.ACCOSTATA, tipo := T.LEGNO, nemico := Vector2i(7, 4)) -> BattagliaVetri:
	var t := TavolaCarte.new(Vector2i(26, 22)); var us: Array[Unit] = []
	for y in 16: if y != 4: t.add_wall(Vector2i(3, y), Vector2i(4, y))
	for x in 26: t.add_wall(Vector2i(x, 15), Vector2i(x, 16))
	for y in range(16, 22): t.add_wall(Vector2i(12, y), Vector2i(13, y))
	t.metti_porta(QUA, LA, tipo, stato)
	for i in 10: us.append(UnitaCarte.new(i, i / 5, Unit.Role.ASSAULT, QUA if i == 0 else (nemico if i == 5 else Vector2i(1 + i % 5 * 2 + i / 5 * 13, 19))))
	for u: UnitaCarte in us: u.verso = Vector2i.ZERO; u.scudo = 0; u.mira = true
	var b := BattagliaVetri.new(t, us, 1, 0, [], {})
	for u: UnitaCarte in b.units: u.mano.clear()
	b._refresh_sight(); return b


func _interruttore() -> void:
	ok("spente di base", not Porte.attive())
	Sviluppatori.percorso = "user://prova_sviluppatori_%d.cfg" % OS.get_process_id(); Sviluppatori.carica(); ok("senza file restano spente", not Porte.attive())
	Sviluppatori.imposta("porte", true); Sviluppatori._accese.clear(); Sviluppatori.carica(); ok("accese, si ricordano", Porte.attive())
	Sviluppatori.imposta("porte", false); Sviluppatori._accese.clear(); Sviluppatori.carica(); ok("spente, si ricordano", not Porte.attive())
	var f := FileAccess.open(Sviluppatori.percorso, FileAccess.WRITE); f.store_string("[prove]\nporte=\"si\"\n"); f.close(); Sviluppatori.carica(); ok("un file rovinato vale spento", not Porte.attive())
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Sviluppatori.percorso)); Sviluppatori.percorso = "user://nessuno.cfg"


func _tavola() -> void:
	for stato in [S.ACCOSTATA, S.CHIAVE]:
		var t := campo(stato)._tav(); ok("chiusa ferma passo e vista", t.has_wall(QUA, LA) and not t.has_line_of_sight(QUA, Vector2i(6, 4)))
	var v := campo(S.ACCOSTATA, T.OBLO)._tav(); ok("dall'oblo si vede, non si passa", v.has_line_of_sight(QUA, Vector2i(6, 4)) and v.has_wall(QUA, LA))
	var a := campo(S.APERTA)._tav(); ok("aperta non c'e", a.has_line_of_sight(QUA, Vector2i(6, 4)) and not a.has_wall(QUA, LA) and a.porta_chiusa(QUA, LA).is_empty())
	var c := TavolaCarte.da(v); c.apri_porta(QUA, LA, S.APERTA); ok("la copia non tocca l'originale", v.has_wall(QUA, LA) and v.porte[v._edge(QUA, LA)].stato == S.ACCOSTATA)


func _aprire() -> void:
	var b := campo(); var u := s(b, 0); var prima := u.ap; ok("la vede accanto", b.apribili(u).size() == 1 and b.apribili(u)[0] == LA and b.apribili(s(b, 1)).is_empty())
	var ev := b.apply(Porte.mossa(u, LA)); var e: Dictionary = di(ev, "battente")[0]
	ok("accostata: 1 azione", prima - u.ap == 1 and e.stato == S.APERTA and not e.calcio); ok("in silenzio", di(ev, "noise").is_empty() and b.rumori[1].is_empty())
	ok("adesso si vede e si passa", s(b, 5) in b.visible_enemies(0) and b.reachable(u).has(LA)); ok("due volte no", b.apply(Porte.mossa(u, LA)).is_empty())
	b = campo(S.ACCOSTATA, T.LEGNO, Vector2i(7, 19)); ev = b.apply(Porte.mossa(s(b, 0), LA)); ok("chi non la guarda non lo sa", di(ev, "battente")[0].seen_by == [0] and b.porte_note[1][b.board._edge(QUA, LA)] == S.ACCOSTATA)
	b = campo(); ok("da lontano, a muro o a vuoto no", b.apply(Porte.mossa(s(b, 1), LA)).is_empty() and b.apply(Porte.mossa(s(b, 0), Vector2i(3, 5))).is_empty() and b.apply({type = "apre", unit = 0}).is_empty() and b.apply(Porte.mossa(s(b, 5), QUA)).is_empty())
	b = campo(S.ACCOSTATA, T.VETRO); u = s(b, 0); var f := s(b, 5); ok("dal vetro si spara", not b.tiro_noto(u, f).is_empty()); var hp := f.hp; b.apply({type = "shoot", unit = 0, target = 5}); ok("e si prende", f.hp < hp)


func _calci() -> void:
	var b := campo(S.CHIAVE); var u := s(b, 0); u.ap = 1; ok("a chiave con 1 azione no", b.apribili(u).is_empty() and b.apply(Porte.mossa(u, LA)).is_empty())
	u.ap = 2; var ev := b.apply(Porte.mossa(u, LA)); var e: Dictionary = di(ev, "battente")[0]
	ok("a calci: 2 azioni, giu, la sentono tutti", u.ap == 0 and e.calcio and e.stato == S.GIU and 1 in e.seen_by); ok("non e un muro", not b.board.has_wall(QUA, LA))
	b = campo(S.CHIAVE, T.LEGNO, Vector2i(7, 9)); s(b, 0).ap = 2; ev = b.apply(Porte.mossa(s(b, 0), LA)); ok("chi non vede sente da dove", di(ev, "noise").size() == 1 and b.rumori[1].has(QUA))


func _scoppio() -> void:
	for stato in [S.APERTA, S.ACCOSTATA, S.CHIAVE]:
		var b := campo(stato); s(b, 0).cell = Vector2i(1, 9); b._refresh_sight(); var ev := b._esplode(Vector2i(2, 4)); ok("una granata butta giu la porta (%d)" % stato, di(ev, "battente").size() == 1 and not b.board.has_wall(QUA, LA) and b.porte_note[1][b.board._edge(QUA, LA)] == S.GIU)
	var b := campo(S.CHIAVE); b._esplode(Vector2i(1, 9)); ok("lontana no", b.board.has_wall(QUA, LA))


func _sa_e_non_sa() -> void:
	var b := campo(S.ACCOSTATA, T.LEGNO, Vector2i(7, 19)); var k := b.board._edge(QUA, LA); b.apply(Porte.mossa(s(b, 0), LA)); ok("lo sa chi l'ha aperta", b.porte_note[0][k] == S.APERTA and b.porte_note[1][k] == S.ACCOSTATA)
	s(b, 5).cell = Vector2i(6, 4); b._refresh_sight(); ok("l'altra squadra lo impara guardandola", b.porte_note[1][k] == S.APERTA)


func _mappa(quale: String) -> Mappa: var m: Mappa = {"Uffici": MappaUffici, "Ospedale": MappaOspedale, "Supermercato": MappaSupermercato, "Trincee": MappaTrincee}[quale].new(); m.build_rules(); return m


func _sorteggio() -> void:
	for nome: String in Porte.MAPPE:
		var m := _mappa(nome); var varchi := Porte.varchi(m, TavolaCarte.da(m.board)).size(); var tot := 0; var chiuse := 0; var pari := true; var strada := true; var chiavi := 0; var diverse := {}; var poche := false; const N := 200
		for sd in N:
			var t := TavolaCarte.da(m.board); Porte.sorteggia(m, t, sd); tot += t.porte.size(); poche = poche or t.porte.size() < Porte.ALMENO; diverse[str(t.porte)] = true
			for k in t.porte:
				var p := t.porte[k]; chiuse += int(Porte.chiusa(p.stato)); chiavi += int(p.stato == S.CHIAVE); var o: Dictionary = t.porte.get(t._edge(m.dimensione - Vector2i.ONE - p.a, m.dimensione - Vector2i.ONE - p.b), {}); pari = pari and not o.is_empty() and o.stato == p.stato and o.tipo == p.tipo
			strada = strada and Cpu.distances(t, [m.partenze[0][0]] as Array[Vector2i]).has(m.partenze[1][0])
		ok("%s: %d varchi, %.1f porte, %d%% chiuse, mai a chiave" % [nome, varchi, float(tot) / N, 100 * chiuse / tot], varchi >= 6 and chiavi == 0 and 100 * chiuse / tot in range(12, 36) and tot > N * varchi * 0.4)
		ok("%s: uguali per le due squadre, sempre una strada aperta e almeno due porte, ogni partita diversa" % nome, pari and strada and not poche and diverse.size() > 15); m.free()
	var tr := _mappa("Trincee"); var t := TavolaCarte.da(tr.board); Porte.sorteggia(tr, t, 1); ok("le altre mappe no", t.porte.is_empty()); tr.free()


func _super(acceso: bool) -> MappaSupermercatoZombie: Sviluppatori.imposta("porte", acceso, false); var m := MappaSupermercatoZombie.new(); m.build_rules(); Sviluppatori.imposta("porte", false, false); return m


func _stanze() -> void:
	var v := _super(false); var b := BattagliaMana.crea(v, v.tavola(v.board), 5, Battle.SQUAD); ok("spente: il Supermercato e quello di prima", b._tav().porte.is_empty() and b.dormono.is_empty() and v.dove_si_fruga() == Bottino.dove(v)); v.free()
	var m := _super(true); var stati := {}; var morti := 0; var fuori := true; var dentro := true; var libere := true; var scorte := true; var isolate := true; const N := 60
	for sd in N:
		var t := m.tavola(m.board); var x := BattagliaMana.crea(m, t, sd, Battle.SQUAD); var miei: Array[Vector2i] = []; miei.assign(x.living(0).map(func(u: Unit) -> Vector2i: return u.cell)); var passi := Cpu.distances(x.board, miei)
		morti += x.dormono.size()
		for i in Porte.STANZE.size():
			var st: Dictionary = Porte.STANZE[i]; var p: Dictionary = t.porte[t._edge(st.porta[0], st.porta[1])]; stati[p.stato] = stati.get(p.stato, 0) + 1
			var si_entra := passi.has(st.porta[0]); isolate = isolate and si_entra == not Porte.chiusa(p.stato)
			var q := {}; for c in Cpu.distances(x.board, [st.porta[0]] as Array[Vector2i]): q[c] = true
			for c: Vector2i in m.ROBA:   # tutto il bottino della stanza si raggiunge da dentro
				if Porte.stanza(c) == i: libere = libere and x.posti.has(c) and Board.DIRS.any(func(d: Vector2i) -> bool: return q.has(c + d) and not x.board.has_wall(c, c + d))
		for c in x.posti: if Porte.stanza(c) >= 0: scorte = scorte and m.ROBA.has(c)
		for id in x.dormono: dentro = dentro and Porte.stanza(x.zombie(id).cell) >= 0
		for c in x.ingressi(): fuori = fuori and Porte.stanza(c) < 0
	ok("quattro stanze: la porta e l'unico ingresso", isolate); ok("ogni cosa da frugare si raggiunge da dentro", libere); ok("nelle stanze solo la loro roba, niente casse a caso", scorte); ok("i morti in attesa stanno dentro, gli altri entrano da fuori", dentro and fuori)
	ok("ogni notte aperte, accostate e a chiave (%s), %.1f morti in attesa a notte" % [stati, float(morti) / N], stati.size() == 3 and morti > N and morti < N * 6 and stati.values().all(func(n: int) -> bool: return n >= N))
	for p in m.pezzi(): for c in p[0][0]: libere = libere and Porte.stanza(c) < 0
	ok("nessuna corsia dentro le stanze", libere); var senza := []
	for c in m.board.cose: if not Tiro.COSE.has(m.board.cose[c]): senza.append(m.board.cose[c])
	ok("ogni mobile ha la sua taglia di riparo %s" % [senza], senza.is_empty()); m.free()


func _con_morti(m: MappaSupermercatoZombie, stato: int, vetro := -1) -> BattagliaMana:
	for sd in 400:
		var b := BattagliaMana.crea(m, m.tavola(m.board), sd, Battle.SQUAD)
		for s_ in Porte.STANZE: var p: Dictionary = b._tav().porte[b.board._edge(s_.porta[0], s_.porta[1])]; if p.stato == stato and (vetro < 0 or int(Porte.trasparente(p.tipo)) == vetro) and b.dormono.values().has(b.board._edge(s_.porta[0], s_.porta[1])): b.set_meta("stanza", s_); return b
	return null


func _dormono() -> void:
	var m := _super(true); var b := _con_morti(m, S.CHIAVE, 0); var st: Dictionary = b.get_meta("stanza"); var k := b.board._edge(st.porta[0], st.porta[1]); var chi := b.dormono.keys().filter(func(i: int) -> bool: return b.dormono[i] == k); var c := CpuOndate.new(1)
	ok("due dietro la porta", chi.size() == Porte.MORTI); ok("non contano nell'orda", b.rimasti() == b.living(1).size() - b.dormono.size() + b.in_arrivo.size() + (b.rimasti() - b.svegli() - b.in_arrivo.size()) and b.svegli() == b.living(1).size() - b.dormono.size())
	var dove := chi.map(func(i: int) -> Vector2i: return b.zombie(i).cell); b._ascoltano([{type = "boom", unit = 0, to = st.porta[1], cells = [], seen_by = [0, 1]}] as Array[Dictionary])
	for g in 2: while b.current_team == 1 or g == 0 and b.current_team == 0: if b.apply({type = "end_turn"} if b.current_team == 0 else c.choose(b)).is_empty(): break
	ok("il rumore non li sveglia", chi.map(func(i: int) -> Vector2i: return b.zombie(i).cell) == dove)
	b = _con_morti(m, S.CHIAVE, 0); st = b.get_meta("stanza"); k = b.board._edge(st.porta[0], st.porta[1]); chi = b.dormono.keys().filter(func(i: int) -> bool: return b.dormono[i] == k)
	var u := s(b, 0); u.cell = st.porta[1]; u.ap = 2; var prima := b.allarme; var ev := b.apply(Porte.mossa(u, st.porta[0]))
	ok("sfondata: si svegliano e sanno dov'e", not di(ev, "battente").is_empty() and chi.all(func(i: int) -> bool: return not b.dormono.has(i) and b.zombie(i).meta == u.cell)); ok("e l'allarme sale", b.allarme - prima == Porte.ALLARME)
	b = _con_morti(m, S.ACCOSTATA); var z := b.zombie(b.dormono.keys()[0]); z.hp -= 1; ok("feriti si svegliano", not b.dorme(z)); m.free()


## Il nemico sta di la di un muro con una porta sola: il computer la apre, a chiave o no, e non fa mosse rifiutate.
func _computer() -> void:
	var u := MappaUffici.new(); var giro := u.pattuglia; u.free()
	for stato in [S.ACCOSTATA, S.CHIAVE]:
		var b := campo(stato, T.LEGNO, Vector2i(9, 4)); var c := P.crea_cpu(0, giro); c._last_seen[5] = Vector2i(9, 4); var aperta := false
		for n in 60:
			if b.is_over or b.current_team != 0: break
			var a := c.choose(b); if b.apply(a).is_empty(): print("rifiutata ", a); bad += 1; break
			aperta = aperta or a.type == "apre"
		ok("il computer apre la porta (%d)" % stato, aperta)


func _niente_davanti() -> void:
	var m := _super(true); var libera := true
	for sd in 40: var b := BattagliaMana.crea(m, m.tavola(m.board), sd, Battle.SQUAD); for p in b._tav().porte.values(): libera = libera and not b.board.is_crate(p.a) and not b.board.is_crate(p.b) and not b._non_chiude(p.a) and not b._non_chiude(p.b)
	ok("davanti alle porte non cadono casse", libera); m.free()
