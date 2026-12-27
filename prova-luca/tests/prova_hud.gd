extends SceneTree
## L'HUD delle modalita: ognuna il suo tema, tutto dentro lo schermo e niente sopra niente, i tasti si premono, in due c'e il nome, niente scritte dimenticate in italiano. Senza schermo.
var g: Node; var bad := 0
const SCHERMI := [Vector2i(1600, 900), Vector2i(1600, 1200), Vector2i(2100, 900), Vector2i(1600, 1000)]
const MISURE_FOGLIO := [Vector2i(1600, 900), Vector2i(1280, 720), Vector2i(1600, 1200), Vector2i(2100, 900)]


func ok(n: String, v: bool) -> void:
	print("OK      " if v else "ERRORE  ", n)
	if not v: bad += 1
func r(c: Control) -> Rect2: return Rect2(c.global_position, c.size)
func _init() -> void: _run()


func apri(scena: String, due := false) -> void:
	if g != null: g.queue_free(); await process_frame
	seed(5); g = load("res://partita/%s.tscn" % scena).instantiate()
	if "file" in g: g.file = "user://prova_hud_%s.cfg" % scena
	root.add_child(g)
	if due: g.in_due = true; g.nomi.assign(["Nicholas", "Luca"])
	g.start(true)
	if g.has_method("_letto"): g._letto()
	for i in 3: await process_frame
	var t := Time.get_ticks_msec()
	while g.busy and Time.get_ticks_msec() - t < 8000: await process_frame


## Quello che si vede e si preme.
func pezzi() -> Array:
	var v: VestitoHud = g.vestito; var p: Array = [g.title, g.end_btn] + g.cards + v._comandi + v._altri + g.mano.filter(func(c: Control) -> bool: return c.visible)
	if v._morti(): p += [v.rimedi, g.potere_btn, g.barra_mana] + g.rastrelliera.posti + g.tasca.posti + g.scarta_btn
	else: p.append(g.cambio)
	if v.uscite != null: p.append(g.esci)
	if v.giorno != null: p += [v.giorno.vassoio, v.giorno.albero, v.giorno.pronti]
	return p.filter(func(c: Control) -> bool: return c.is_visible_in_tree() and c.modulate.a > 0.0 and (c.get_parent() as CanvasItem == null or c.get_parent().modulate.a > 0.0)).filter(func(c: Control) -> bool: return v.giorno == null or c.get_parent() != v.giorno.vassoio)


func posti(dove: String) -> void:
	for m: Vector2i in SCHERMI:
		root.content_scale_size = m; root.size = m
		for i in 3: await process_frame
		var p := pezzi(); var schermo := Rect2(Vector2.ZERO, m).grow(1); var fuori := p.filter(func(c: Control) -> bool: return not (schermo.encloses(r(c)) or c == g.title)); var urti := []
		for i in p.size(): for j in i: if r(p[i]).grow(-1.5).intersects(r(p[j]).grow(-1.5)): urti.append([p[i], p[j], r(p[i]), r(p[j])])
		ok("%s %s: %d pezzi dentro lo schermo, nessuno sopra un altro %s %s" % [dove, m, p.size(), fuori.map(r), urti], p.size() > 10 and fuori.is_empty() and urti.is_empty())
	root.content_scale_size = SCHERMI[0]; root.size = SCHERMI[0]
	for i in 2: await process_frame


func _estrazione() -> void:
	await apri("partita_estrazione"); var v: VestitoHud = g.vestito; ok("Estrazione: tema est, con le uscite", v != null and v.tema == "est" and v.uscite != null and v.uscite._uscite.size() == 4)
	var b: Battle = g._es(); g._select(0); g.battle.units[0].mano.assign([Carte.Id.KIT, Carte.Id.GRANATA, Carte.Id.PIASTRA]); g._refresh(); await posti("Estrazione, uscite chiuse"); ok("ESCI non c'e finche le uscite sono chiuse", not v.uscite.si_esce())
	ok("ogni comando ha icona, nome e tasto", (v._comandi + v._altri).all(func(x: Button) -> bool: var d: Dictionary = v._voci[x].call(); return ResourceLoader.exists("res://interfaccia/hud/icone/%s.svg" % d.i) and d.has("nome") and d.has("k")))
	b.chiave = true; v._s = {}; for i in 3: await process_frame
	ok("trovata la chiave: lo striscione lo dice", v._s.get("titolo", "") == "USCITE APERTE")
	var c: Vector2i = v.uscite._uscite[0].celle[0]; b.units[0].cell = c; g.pieces[0].cell = c; g._select(0); g._refresh(); await posti("Estrazione, sull'uscita"); ok("sull'uscita compare ESCI, largo e dentro lo schermo", v.uscite.si_esce() and g.esci.modulate.a == 1.0 and g.esci.size.x > 400 and not r(g.esci).intersects(r(g.cambio)) and not r(g.info).intersects(r(g.esci)))
	g.esci.pressed.emit(); var t := Time.get_ticks_msec()
	while (not v.uscite.fuori(0) or g.busy) and Time.get_ticks_msec() - t < 9000: await process_frame
	for i in 2: await process_frame
	ok("chi esce conta fra i fuori", v.uscite.fuori(0) and v.uscite._usciti == 1 and not v.uscite.fuori(1)); await posti("Estrazione, uno fuori")
	Lingua.codice = "en"; Lingua._cache.clear()
	for s in ["USCITE CHIUSE", "USCITE APERTE", "DA TROVARE", "TROVATO", "TROVATI", "FUORI", "OVEST", "SUD", "ESCI", "È FUORI", "ANCONA È FUORI", "1 azione, da qui", "secondo posto", "1 DI 5", "si tiene quello che ha addosso", "arrivateci e uscite: 1 azione a testa"]: ok("in inglese: %s = %s" % [s, Lingua.t(s)], Lingua.t(s) != s)
	Lingua.codice = "it"; Lingua._cache.clear()


## La plancia del DeathMatch: numeri veri, e ogni tasto spento dice il motivo giusto.
func _plancia() -> void:
	await apri("partita"); var p: PlanciaHud = g.vestito.plancia; var b: Battle = g.battle; g._select(1); var u: UnitaCarte = b.units[1]; u.ap = 2; u.mosse = 0; g._refresh()
	var s := p.stato(); ok("plancia: azioni, tiro e mossa %s" % s, s.azioni == 2 and s.si and s.passo == u.passo() + u.scatto and not s.rumore)
	ok("dopo una mossa si puo ancora sparare; con una sola azione no", p.dopo_la_mossa(u) == ["poi puoi ancora sparare", true])
	for k in ["guardia", "reazione"]: b.sbloccate[0][k] = true
	u.sangue = 0; g._refresh(); ok("benda spenta: non sanguina", p.motivo(g.tasti[2]) == ["non sanguina", false]); ok("tasto acceso: nessun motivo", not g.tasti[0].disabled and p.motivo(g.tasti[0]).is_empty())
	u.has_shot = true; g._refresh(); ok("tiro fatto: guardia e sopprimi lo dicono", not p.stato().si and p.motivo(g.tasti[0]) == ["tiro usato", false] and p.motivo(g.tasti[1]) == ["tiro usato", false]); ok("reazione e guardati restano", not g.reagisci.disabled and not g.tasti[3].disabled)
	u.has_shot = false; u.caricatore = 0; g._refresh(); ok("fucile vuoto: senza colpi %s" % p.stato().tiro, p.stato().tiro == "SENZA COLPI" and p.dopo_la_mossa(u) == ["poi ti resta 1 azione", true]); u.caricatore = 3
	u.mosse = Passo.zitte(u.role); g._refresh(); ok("la prossima mossa fa rumore", p.stato().rumore); u.mosse = 0
	b.units[2].reazione = Reazione.RISPONDI; g._refresh(); ok("reazione gia presa da un compagno", p.motivo(g.reagisci) == ["già un altro", false]); b.units[2].reazione = Reazione.NIENTE
	b.sbloccate[0].erase("guardia"); g._refresh(); ok("guardia chiusa: con che livello si apre %s" % [p.motivo(g.tasti[0])], "livello 2" in str(p.motivo(g.tasti[0]))); b.sbloccate[0].guardia = true
	u.ap = 0; g._refresh(); ok("senza azioni ogni tasto dice perche", p.stato().azioni == 0 and [g.tasti[0], g.tasti[1], g.reagisci, g.tasti[3]].all(func(t: Button) -> bool: return p.motivo(t) == ["azioni finite", false])); u.ap = 2
	u.altra = "grillo"; g._refresh()
	for quante in [1, 2, 3]: var l: Array = range(quante).map(func(i: int) -> Rect2: return p.posto_arma(i, quante)); ok("%d armi riempiono la targa" % quante, is_equal_approx(l[-1].end.x, g.cambio.size.x) and l.all(func(q: Rect2) -> bool: return q.size.x > 110))
	ok("la plancia sta sotto i suoi tasti e dentro lo schermo", p.fondo.get_index() < g.cambio.get_index() and (g.vestito._comandi + [g.cambio]).all(func(c: Control) -> bool: return r(p.fondo).encloses(r(c)))); g._select(1); await posti("DeathMatch, tre armi")
	Lingua.codice = "en"; Lingua._cache.clear()
	for t in ["TIRO PRONTO", "TIRO USATO", "SENZA COLPI", "NIENTE TIRO", "IN GUARDIA", "FERMO", "2 AZIONI", "1 AZIONE", "MOSSA 3 CASELLE", "MOSSA 3 · FA RUMORE", "AL POSTO DEL TIRO", "IL TIRO TI RESTA", "gratis", "danno 2 · mira 65% · gittata 4", "danno 2 · 65%", "livello 3", "già attiva", "non sanguina", "tiro usato", "azioni finite", "è in reazione", "è in guardia", "senza colpi", "già fatto", "nessuno a tiro", "già un altro", "VAI QUI", "è l'ultima azione", "poi puoi ancora sparare", "poi ti resta 1 azione", "poi ti restano 2 azioni", "fa rumore: ti sentono", "SPAZIO · alla squadra restano 10 azioni", "SPAZIO · 8 azioni", "SPAZIO · resta 1 azione", "AZIONI FINITE"]: ok("in inglese: %s = %s" % [t, Lingua.t(t)], Lingua.t(t) != t)
	Lingua.codice = "it"; Lingua._cache.clear()


## La stessa plancia nelle altre modalita: il suo materiale, i comandi dentro, i motivi giusti. In Zombie e Difendi o Muori anche i quattro posti delle armi.
func _plance() -> void:
	for tema: String in ["inc", "zombie", "dif", "est"]: ok("%s: il materiale della plancia e lo stile" % tema, ResourceLoader.exists("res://interfaccia/hud/pezzi/%s_plancia.png" % tema) and PlanciaHud.STILE.has(tema))
	await apri("partita_incursione"); var ids: Array = range(g.battle.units.size()).filter(func(i: int) -> bool: return Battle.lato(i) == 0 and g.battle.get_unit(i).is_alive()); g._select(ids[0]); var u: UnitaCarte = g._scelto(); u.altra = "volpe"; g._refresh(); _dentro("Incursione"); await posti("Incursione, tre armi")
	await apri("partita_zombie"); g._select(1); u = g._scelto(); var b: BattagliaBottino = g._bo(); var p: PlanciaHud = g.vestito.plancia; var z: BattagliaZombie = g._z(); var nomi := Armeria.ARMI.keys(); u.ap = 2; u.mosse = 0; g._refresh(); _dentro("Zombie")
	ok("i posti vuoti lo dicono e la pistola e in mano", p._posto(1) == ["vuoto"] and p._posto(0)[2]); ok("Zombie: la mossa e quella delle regole", p.stato().passo == maxi(1, u.passo() + u.scatto - z.meno_passo(u)))
	b.armi[u.id].append({quale = Arsenale.ROSTER + nomi.find("mulo"), colpi = 5}); b.armi[u.id].append({quale = Arsenale.ROSTER + nomi.find("volpe"), colpi = 0}); g._refresh(); var posti_: Array = g.rastrelliera.posti
	ok("le trovate hanno nome e colpi", p._posto(1).slice(0, 2) == ["mulo", 5] and p._posto(2).slice(0, 2) == ["volpe", 0]); ok("quattro posti in fila, quella in mano larga il doppio", posti_[0].size.x > posti_[1].size.x * 2 and is_equal_approx(posti_.map(func(c: Control) -> float: return c.size.x).reduce(func(x: float, y: float) -> float: return x + y), p.largo)); await posti("Zombie, tre armi")
	z.ferite[u.id].clear(); u.sangue = 0; g._refresh(); ok("benda: nessuna ferita", p._senza_cura(u) == "nessuna ferita"); u.sangue = 2; z.bende[u.id] = 0; g._refresh(); ok("benda: senza bende", p._senza_cura(u) == "senza bende"); u.sangue = 0
	u.has_shot = true; g._refresh(); ok("Zombie: tiro fatto", p.motivo(g.tasti[0]) == ["tiro usato", false]); u.has_shot = false; u.ap = 0; g._refresh(); ok("Zombie: senza azioni ogni tasto lo dice", [g.tasti[0], g.tasti[1], g.reagisci, g.tasti[3]].all(func(t: Button) -> bool: return p.motivo(t) == ["azioni finite", false]))
	await apri("partita_difendi"); ok("di giorno la plancia non c'e", not g.vestito.plancia.fondo.visible); await _notte(); g._select(1); g._refresh(); ok("di notte si", g.vestito.plancia.fondo.visible); _dentro("notte")
	Lingua.codice = "en"; Lingua._cache.clear()
	for t in ["nessuna ferita", "senza bende", "senza antidoti", "senza stecche", "nessuno accanto", "niente da dare", "GITT.", "vuoto", "secondo posto"]: ok("in inglese: %s" % t, Lingua.t(t) != t)
	Lingua.codice = "it"; Lingua._cache.clear()


func _dentro(dove: String) -> void:
	var v: VestitoHud = g.vestito; var c: Array = v._comandi + ([g.rastrelliera, g.tasca, v.rimedi] if v._morti() else [g.cambio]); ok("%s: i comandi stanno dentro la plancia" % dove, c.all(func(x: Control) -> bool: return r(v.plancia.fondo).encloses(r(x))))


func _notte() -> void:
	while g.busy: await process_frame
	g.vestito.giorno.pronti.pressed.emit()
	for i in 4: await process_frame
	var t := Time.get_ticks_msec()
	while (g.busy or not g._my_turn()) and Time.get_ticks_msec() - t < 9000: await process_frame


func _run() -> void:
	Impostazioni.percorso = "user://prova_impostazioni_hud.cfg"; Libreria.file = "user://prova_opzioni_hud.cfg"; Mappa.file = "user://prova_mappa_hud.cfg"; await process_frame; Engine.time_scale = 10.0
	await apri("partita_base"); ok("chi non ha un tema tiene l'interfaccia di prima", g.vestito == null and g.help.modulate.a == 1.0)
	for x: Array in [["partita", "dm"], ["partita_coop", "dm"], ["partita_incursione", "inc"], ["partita_zombie", "zombie"], ["partita_difendi", "dif"]]:
		await apri(x[0]); var v: VestitoHud = g.vestito; ok("%s: tema %s" % x, v != null and v.tema == x[1])
		var ids: Array = range(g.battle.units.size()).filter(func(i: int) -> bool: return Battle.lato(i) == 0 and g.battle.get_unit(i).is_alive()); g._select(ids[1]); g.battle.units[ids[1]].mano = [Carte.Id.MIRA, Carte.Id.GRANATA, Carte.Id.SCATTO] as Array[int]; g._refresh()
		await posti(x[0] + (", giorno" if v._di_giorno() else ""))
		if v._di_giorno():
			ok("di giorno il vassoio ha le difese aperte e il pannello di prima e fuori", v.giorno.vassoio.visible and v.giorno.aperte().size() == g._bd().aperte.size() and g.pannello.visible and g.pannello.position.x < -500); var q: int = v.giorno.aperte()[0]; v.giorno.tessere[q].pressed.emit(); ok("un clic sulla tessera la prende in mano", g.in_mano == q); g._annulla()
			for k: int in AlberoDifese.NODI: g._bd().aperte[k] = true
			await posti("vassoio pieno, %d difese" % AlberoDifese.NODI.size()); v.giorno.pronti.pressed.emit()
			for i in 4: await process_frame
			var t := Time.get_ticks_msec()
			while (g.busy or not g._my_turn()) and Time.get_ticks_msec() - t < 9000: await process_frame
			for i in 3: await process_frame
			ok("PRONTI: viene notte, torna tutto e il vassoio va via", g._bd().notte() and not v.giorno.vassoio.visible and g.end_btn.modulate.a == 1.0 and v.accento() == TemaHud.NOTTE); g._select(0); await posti("notte"); g._pronti
		var scelta: int = g.selected; ok("la scheda di chi e scelto e quella grande", g.cards.filter(func(c: Control) -> bool: return c.visible and c.size.x > 200).size() == 1 and g.cards[Battle.posto(scelta)].size.x > 200)
		ok("ogni comando ha icona, nome e tasto", (v._comandi + v._altri).all(func(b: Button) -> bool: var d: Dictionary = v._voci[b].call(); return ResourceLoader.exists("res://interfaccia/hud/icone/%s.svg" % d.i) and d.has("nome") and d.has("k")))
		for b in v._altri: if not b.has_meta("via"): b.visible = true
		v.disponi(); var giusti := v._altri.filter(func(b: Button) -> bool: return not b.has_meta("via") and b.modulate.a > 0); ok("i comandi del momento, anche tutti insieme, stanno nello schermo e in fila", giusti.all(func(b: Button) -> bool: return Rect2(0, 0, 1600, 900).encloses(r(b)) and giusti.all(func(c: Button) -> bool: return c == b or not r(b).intersects(r(c)))))
		g._refresh(); v.striscione("PROVA", "sotto"); for i in 3: await process_frame
		ok("lo striscione non prende i clic", v.mouse_filter == Control.MOUSE_FILTER_IGNORE and not v._s.is_empty())
	await _plancia(); await _plance()
	if ResourceLoader.exists("res://partita/partita_estrazione.tscn"): await _estrazione()   # finche non arriva su main non c'e niente da provare
	for scena in ["partita_zombie", "partita_difendi"]:   # il foglio della prima volta: HO CAPITO usciva dallo schermo e non si chiudeva
		await apri(scena); g.regole.visible = true
		for m in MISURE_FOGLIO:
			root.size = m; for i in 4: await process_frame
			var f: FoglioRegole = g.regole; ok("%s %s: il foglio delle regole sta nello schermo, col suo tasto" % [scena, m], f.capito.text == "HO CAPITO" and root.get_visible_rect().encloses(f.foglio.get_global_rect()) and f.foglio.get_global_rect().encloses(f.capito.get_global_rect()))
		for l in ["en", "it"]:
			Lingua.codice = l; Lingua._cache.clear(); var corpi: Array = g.regole.d.voci.map(func(v: Array) -> int: return FoglioRegole.entra(v[3], g.regole.casella() - Vector2(24, 58))); ok("%s, %s: le caselle si leggono (corpi %s)" % [scena, l, corpi], corpi.min() >= 17)
			if l == "en": for v: Array in g.regole.d.voci + g.regole.d.passi: ok("in inglese: " + v[1], Lingua.t(v[1]) != v[1] and Lingua.t(v[3] if v.size() > 3 else v[2]) != (v[3] if v.size() > 3 else v[2]))
	root.size = Vector2i(1600, 900)
	# in due: il nome sopra ogni scheda e di chi e il turno
	await apri("partita_coop", true); var w: VestitoHud = g.vestito; ok("in due: due schede a testa e una al computer", range(5).map(func(i: int) -> String: return w.schede._di_chi(i)[0]).filter(func(s: String) -> bool: return s == "NICHOLAS").size() == 2 and w.schede._di_chi(4)[0] == "CPU"); ok("in due si legge a chi tocca %s" % [w._di_turno()], "NICHOLAS" in w._di_turno()[0] or "LUCA" in w._di_turno()[0]); await posti("in due")
	# un nemico che si rialza al buio non si vede nel conto
	var x5: Pedina = g.pieces[5]; x5.hp = 0; ok("nemico caduto: uno in meno", w._in_piedi(1) == 4); x5.hp = 3; x5.visible = false; ok("si rialza al buio: non lo si dice", w._in_piedi(1) == 4); x5.visible = true; ok("quando lo si vede torna nel conto", w._in_piedi(1) == 5)
	# inglese
	Lingua.codice = "en"; Lingua._cache.clear()
	for s in ["DAI COLPI", "TOCCA A TE", "TOCCA AI MORTI", "PORTA APERTA", "in piedi", "vuoto", "senza", "COSA COSTRUIAMO?", "MURA", "ALBERO", "nessun progetto", "P · si fa notte", "SPAZIO · azioni finite", "rottami", "energia", "generatore"]: ok("in inglese: " + s, Lingua.t(s) != s)
	Lingua.codice = "it"; Lingua._cache.clear()
	print("FALLITE: ", bad) if bad > 0 else print("HUD: TUTTO OK"); quit(1 if bad > 0 else 0)
