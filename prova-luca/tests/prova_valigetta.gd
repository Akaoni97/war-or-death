extends SceneTree
## La valigetta delle armi in tutte le modalita: si apre e si chiude (I, clic, da sola), dentro c'e quello che l'operatore ha addosso, i clic arrivano ai comandi di sempre, e nella plancia le armi non ci sono piu. godot --headless --path . -s res://tests/prova_valigetta.gd
var bad := 0
var g: Node
var v: ValigettaHud


func ok(s: String, si: bool) -> void:
	print("  ok  " if si else "ERRORE  ", s)
	if not si: bad += 1


func fr(n: int) -> void: for i in n: await process_frame
func _init() -> void: _tutto.call_deferred()


func _tutto() -> void:
	await process_frame; Sorteggio.attivo = false; Presa.spenta = true
	for s: String in ["partita", "partita_incursione", "partita_estrazione", "partita_zombie", "partita_difendi"]: await _modalita(s)
	Lingua.codice = "en"; Lingua._cache.clear()
	for s in ["VALIGETTA", "CHIUDI  I", "IN MANO", "AI RIPARI", "DANNO", "MIRA", "GITTATA", "COLPI", "1 azione", "gratis", "ora no", "valigetta"]: ok("in inglese: %s = %s" % [s, Lingua.t(s)], Lingua.t(s) != s)
	Lingua.codice = "it"; Lingua._cache.clear(); print("FALLITE: ", bad); quit(1 if bad else 0)


func apri(s: String) -> void:
	if g != null: g.queue_free(); await fr(2)
	seed(4); Engine.time_scale = 12.0; g = load("res://partita/%s.tscn" % s).instantiate(); root.add_child(g); current_scene = g; g.cpu = null if s == "partita" else g.cpu; g.start(true)
	if g.has_method("_letto"): g._letto()
	await fermo()
	if g.vestito._morti() and g.vestito._di_giorno():
		ok("%s: di giorno la valigetta non c'e" % s, not g.vestito.valigia.visible); g.vestito.giorno.pronti.pressed.emit(); await fr(4); await fermo()
	v = g.vestito.valigia


func fermo() -> void:
	var t := Time.get_ticks_msec(); await fr(3)
	while g.busy and Time.get_ticks_msec() - t < 12000: await process_frame
	await fr(2)


func tasto() -> void:
	var e := InputEventKey.new(); e.keycode = KEY_I; e.pressed = true; root.push_input(e); await fr(1)


func fino(si: bool) -> void:
	var t := Time.get_ticks_msec()
	while v._t != float(si) and Time.get_ticks_msec() - t < 6000: await process_frame
	await fr(2)


func _modalita(s: String) -> void:
	await apri(s); var morti: bool = g.vestito._morti(); var io: int = g.battle.living(g.viewer)[0].id; g._select(io); var u: UnitaCarte = g._scelto(); u.ap = 2
	if morti: var b: BattagliaOndate = g._bw(); var nomi := Armeria.ARMI.keys(); b.armi[u.id].append({quale = Arsenale.ROSTER + nomi.find("mulo"), colpi = 5}); b.bende[u.id] = 2; b.gadget[u.id].append(1)
	else: u.altra = "volpe"
	g._refresh(); await fr(3); var d := v.dentro(); var posti := d.map(func(x: Dictionary) -> String: return x.posto); var soli := {}; for p in posti: soli[p] = true
	ok("%s: chiusa, con la targa accanto; dentro %s" % [s, d.map(func(x: Dictionary) -> String: return x.posto + " " + x.arma)], v.visible and not v.aperta and v._targa.visible and d.size() >= 2 and d[0].mano and soli.size() == posti.size())
	ok("%s: i nomi sono quelli delle regole" % s, d[0].arma == u.arma_nome() if morti else d.size() == g._sue(u).size() and d[0].arma == g._sue(u)[0].quale)
	ok("%s: chiusa non si preme niente dentro" % s, (g.rastrelliera.posti if morti else [g.cambio]).all(func(c: Control) -> bool: return c.mouse_filter == Control.MOUSE_FILTER_IGNORE and c.modulate.a == 0.0))
	await tasto(); ok("%s: con I si apre" % s, v.aperta); await fino(true); var fin := Rect2(Vector2.ZERO, root.get_visible_rect().size); var tutta := Rect2(v._figura.position, v._figura.size)
	ok("%s: aperta sta nello schermo, fuori da mosse, ritratti e fila dei turni" % s, fin.encloses(tutta) and not tutta.intersects(Rect2(g.vestito.plancia.fondo.position, g.vestito.plancia.fondo.size)) and g.cards.all(func(c: Control) -> bool: return not c.visible or not tutta.grow(-1).intersects(Rect2(c.position, c.size))) and (tutta.end.x <= g.vestito.turni.sinistra() or tutta.position.y >= g.vestito.turni.fondo()))
	var campi: Array = d.map(func(x: Dictionary) -> Rect2: return v.scena.riquadro(x.posto)) + [v.scena.riquadro("lama")]; var urti := 0
	for i in campi.size(): for j in i: if campi[i].grow(-1).intersects(campi[j].grow(-1)): urti += 1
	ok("%s: gli scomparti sono separati e dentro la valigetta" % s, urti == 0 and campi.all(func(c: Rect2) -> bool: return Rect2(Vector2.ZERO, tutta.size).encloses(c) and c.size.x > 60 and c.size.y > 28)); if urti > 0 or campi.any(func(c: Rect2) -> bool: return c.size.y <= 28): print(campi, tutta)
	ok("%s: i numeri ci sono tutti" % s, d.all(func(x: Dictionary) -> bool: return v.numeri(x).size() == 5))
	# si prende un'altra arma: la valigetta resta aperta, e quella di prima torna nel suo scomparto
	var altra: Dictionary = d.filter(func(x: Dictionary) -> bool: return x.viva)[0]; var prima: Dictionary = d[0]
	if morti: ok("%s: il pulsante sta sopra al suo scomparto" % s, g.rastrelliera.posti[altra.tasto].size.is_equal_approx(v.scena.riquadro(altra.posto).size) and g.rastrelliera.posti[altra.tasto].mouse_filter == Control.MOUSE_FILTER_STOP); g.rastrelliera.posti[altra.tasto].pressed.emit()
	else: ok("%s: la targa del cambio sa dov'e" % s, g._posto_arma(altra.tasto, d.size()) == v.scena.riquadro(altra.posto) and g._posto_arma(0, d.size()).size.x > 100); await g._cambia_arma(altra.q)
	await fermo(); d = v.dentro(); ok("%s: presa %s, e %s torna al suo posto" % [s, altra.arma, prima.arma], v.aperta and d[0].arma == altra.arma and d[0].posto == altra.posto and d.any(func(x: Dictionary) -> bool: return x.arma == prima.arma and x.posto == prima.posto))
	if d[0].arma != altra.arma: print(d, u.armamento, ' ', u.altra, ' ', u.in_pugno, ' ', g.info.text)
	ok("%s: cambiare arma costa come prima" % s, u.ap == (2 - Bottino.CAMBIO if morti else 2))
	# un altro operatore: resta aperta. Se spara o si muove si chiude da sola
	if g.battle.living(g.viewer).size() > 1: g._select(g.battle.living(g.viewer)[1].id); await fr(3); ok("%s: scelto un altro, resta aperta con la sua roba" % s, v.aperta and v._firma[2] == g.selected); g._select(io); await fr(3)
	if morti: g.vestito.rimedi.gui_input.emit(_clic()); await fr(3); ok("%s: un clic sui rimedi fa vedere le ferite, accanto" % s, not g.zaino._chiuso and g.zaino.position.x >= v._figura.position.x + v._figura.size.x)
	u.has_shot = not u.has_shot; await fr(2); ok("%s: dopo il tiro si chiude" % s, not v.aperta); await fino(false); ok("%s: chiusa, la targa torna" % s, v._targa.visible and v._targa.modulate.a == 1.0 and not v._chiudi.visible)
	v._targa.pressed.emit(); await fino(true); ok("%s: anche con un clic" % s, v.aperta and v._chiudi.visible); v._chiudi.pressed.emit(); await fr(2); ok("%s: CHIUDI la chiude" % s, not v.aperta)
	await tasto(); await fino(true); g.in_mostra.visible = true; await fr(2); ok("%s: una carta giocata la chiude, sta nello stesso posto" % s, not v.aperta); g.in_mostra.visible = false; await fr(2)
	g.cover.visible = true; await fr(2); ok("%s: sotto a una pagina non c'e" % s, not v.visible); g.cover.visible = false


func _clic() -> InputEventMouseButton: var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_LEFT; e.pressed = true; return e
