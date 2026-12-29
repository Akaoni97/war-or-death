extends SceneTree
## Pacchetto zombie, si salva a ogni ondata: nella scena vera si gioca finche entra un'ondata, si chiude il gioco, si riprende dal menu e tutto e come prima, regole e pezzi. Poi si va avanti. Anche in due e con l'uscita aperta.
var g: Node; var bad := 0
func ok(n: String, v: bool) -> void:
	print("OK      " if v else "ERRORE  ", n)
	if not v: bad += 1
func _init() -> void: _run()


func _apri() -> void:
	if g != null: g.queue_free(); await process_frame
	g = load("res://partita/partita_campagna.tscn").instantiate(); g.file = "user://prova_ripresa_scena.cfg"; root.add_child(g)
	for i in 3: await process_frame
	g.start(true); if g.regole != null and g.regole.visible: g._letto()
	Engine.time_scale = 12.0; for i in 5: await process_frame


func _fermo() -> void:
	var t := Time.get_ticks_msec()
	while g.busy and not g.battle.is_over and Time.get_ticks_msec() - t < 20000: await process_frame


## Quello che si vede: ogni pezzo in piedi, dov'e, se si vede, con quanta vita.
func _scena() -> Array: return g.pieces.filter(func(p: Pedina) -> bool: return p.hp > 0).map(func(p: Pedina) -> Array: return [p.unit_id, p.cell, p.visible, p.hp, g.scudi[p.unit_id]])
func _regole() -> int: return var_to_bytes(Fotografia.scatta(g.battle)).hex_encode().hash()


## Un giro intero: la squadra fa qualche mossa, poi i morti.
func _giro(io: Cpu) -> void:
	await _fermo(); var r: int = g.battle.round_number; var k := 0
	while not g.battle.is_over and g.battle.round_number == r and k < 40:
		k += 1; await _fermo()
		for u: UnitaCarte in g.battle.living(0): u.hp = u.max_hp
		var a := io.choose(g.battle)
		if a.type == "end_turn" or k > 12: await g._chiude_giro()
		else: await g._act(a)


func _chiudi_e_riprendi() -> void:
	await _fermo(); Campagna.corrente = {}; Campagna.corrente = Campagna.lasciato(); await _apri(); await _fermo(); for i in 5: await process_frame


func _run() -> void:
	await process_frame; Presa.spenta = true; Lingua.codice = "it"; Mappa.file = "user://prova_ripresa_mappa.cfg"; Impostazioni.percorso = "user://prova_ripresa_imp.cfg"; Campagna.FILE = "user://prova_ripresa_viaggio.cfg"
	for f in [Mappa.file, Campagna.FILE]: DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	var v := Campagna.nuovo("via_di_casa", Battle.SQUAD, 21); v.tappa = 2; Campagna.salva(v); Campagna.corrente = Campagna.lasciato(); seed(21); await _apri(); g.storia.visible = false
	var io := CpuSuperstite.new(); var giri := 0; ok("prima della prima ondata il file e quello di inizio mappa", not Campagna.lasciato().has("in_corso"))
	while g.battle.ondata < 1 and giri < 8: giri += 1; await _giro(io)
	await _fermo(); var l := Campagna.lasciato(); ok("comincia l'ondata e la partita e salvata", l.has("in_corso") and l.in_corso.ondata == 1 and not l.in_corso.fuga)
	ok("nel menu si legge a che punto e", CampiZombie.elenco().any(func(c: Dictionary) -> bool: return c.id == "ripresa" and c.desc.contains("la casa di campagna, ondata 1 di 5")))
	var regole := _regole(); var scena := _scena(); var conti: Dictionary = g.conti.duplicate(); await _chiudi_e_riprendi()
	ok("si riprende: le regole sono le stesse", _regole() == regole); ok("e i pezzi in campo anche %s" % [[scena, _scena()] if scena != _scena() else ""], scena == _scena())
	ok("niente storia, tocca alla squadra, qualcuno e scelto", not g.storia.visible and g._my_turn() and not g.busy and g.selected >= 0 and g.conti == conti)
	ok("se si chiude ancora si torna allo stesso punto", Campagna.lasciato().has("in_corso"))
	# si va avanti fino alla seconda, e si riprende da quella
	giri = 0
	while g.battle.ondata < 2 and not g.battle.is_over and giri < 25:
		giri += 1; await _giro(io); if giri > 3 and g.battle.ondata < 2: for z in g.battle.living(1): z.hp = 1
	await _fermo(); ok("si gioca ancora, e la seconda ondata ha il suo salvataggio (dopo %d giri)" % giri, not g.battle.is_over and Campagna.lasciato().get("in_corso", {}).get("ondata", 0) == 2)
	# un riparo buttato giu resta giu, e l'uscita aperta si riapre
	var b: BattagliaCampagna = g.battle; var t: TavolaCarte = b.board; var o: Dictionary = {}
	for c in t.rompibili: if t.rompibili[c].celle.size() == 1: o = t.rompibili[c]; break
	var dove: Vector2i = o.celle[0]; t.abbatti(o); var ev := {type = "cover", to = dove, celle = o.celle, nome = o.nome, colpi = o.colpi, giu = true, da = dove, seen_by = [0, 1]}; g._giu.append(ev); g._rimetti_giu(ev)
	for z in b.living(1): z.hp = 0
	b.ondata = 5; b.pulite = 5; b.fase = BattagliaOndate.Fase.FUGA; b.in_arrivo.clear(); b._capi.clear(); var e2: Array[Dictionary] = []; b._fermi = false; b._apri(e2); b._fermi = true; await g._play(e2); g._fotografa()
	regole = _regole(); var rotti: int = g.effetti.danni.ripari.values().filter(func(r: Dictionary) -> bool: return r.stadio == 3).size(); await _chiudi_e_riprendi()
	ok("con l'uscita aperta: si riprende con l'uscita segnata", _regole() == regole and g._porta != null and not g._z().uscita.is_empty() and Campagna.punto(Campagna.lasciato()) == "la casa di campagna, l'uscita è aperta")
	ok("quello che era caduto resta a terra (%d)" % rotti, not t.rompibili.has(dove) and not g.battle.board.rompibili.has(dove) and rotti > 0 and g.effetti.danni.ripari.values().filter(func(r: Dictionary) -> bool: return r.stadio == 3).size() == rotti)
	# un salvataggio rovinato non blocca niente
	l = Campagna.lasciato(); l.in_corso.foto.dati = PackedByteArray([1, 2, 3]); Campagna.salva(l); await _chiudi_e_riprendi(); ok("salvataggio rovinato: si rifa la mappa, dall'inizio", g.battle.ondata == 0 and g.storia.visible and g.battle.viaggio.tappa == 2)
	l.in_corso.erase("foto"); Campagna.salva(l); await _chiudi_e_riprendi(); ok("anche se manca del tutto", g.battle.ondata == 0 and g.battle.living(0).size() == 5)
	# chi perde perde: il salvataggio se ne va
	await _fermo(); for u in g.battle.living(0): u.hp = 0
	g.battle.is_over = true; g.battle.winner = 1; g._finish(); for i in 5: await process_frame
	ok("chi perde ricomincia da capo, senza riprese", Campagna.lasciato().is_empty())
	# in due sullo stesso PC: chi ha chi, anche se il quinto e passato di mano, e ricomincia il primo
	var m := root.get_node("Musica"); m.in_due = true; m.nomi.assign(["Luca", "Nicholas"]); m.divisi = [1, 0, 2, 0, 1]; v = Campagna.nuovo("via_di_casa", Battle.SQUAD, 5); Campagna.corrente = v; await _apri(); g.storia.visible = false; await _fermo()
	g.divisi[2] = 0; giri = 0
	while g.battle.ondata < 1 and giri < 8: giri += 1; await _fermo(); g._da_capo(); await g._chiude_giro(); await g._tocca_a()
	await _fermo(); regole = _regole(); await _chiudi_e_riprendi()
	ok("in due: stesse regole, il quinto resta a chi l'aveva, tocca al primo", g.in_due and _regole() == regole and g.battle.ondata == 1 and g.divisi == [1, 0, 0, 0, 1] and g.tocca == 0 and g.selected in [1, 2, 3] and m.divisi == [1, 0, 2, 0, 1]); m.in_due = false
	Lingua.codice = "en"; Lingua._cache.clear()
	for x in ["%s, ondata %d di %d", "%s, l'uscita è aperta", "partita salvata", "partita ripresa"]: ok("in inglese: " + x, Lingua.t(x) != x)
	Lingua.codice = "it"; Lingua._cache.clear(); for f in [Mappa.file, Campagna.FILE]: DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	print("ERRORI: ", bad); quit(1 if bad else 0)
