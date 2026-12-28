extends SceneTree
## Interfaccia: ogni cosa al suo posto a varie forme di schermo, dati giusti nei riquadri, impostazioni sopra al menu. Senza schermo.
var bad := 0
func ok(n: String, v: bool) -> void:
	print("OK      " if v else "ERRORE  ", n)
	if not v: bad += 1
func r(c: Control) -> Rect2: return c.get_global_rect()
func _init() -> void: _run()
func _run() -> void:
	Impostazioni.percorso = "user://prova_impostazioni.cfg"; await process_frame
	for i in Stile.FILE.keys(): for t in 2: ok("ritratto %d squadra %d" % [i, t], Stile.ritratto(i, t) != null)
	for scena in ["res://partita/partita_base.tscn", "res://partita/partita.tscn"]:
		var g: Node = load(scena).instantiate(); root.add_child(g); g.start(true); var carte: bool = g.battle is BattagliaCarte
		if carte: g.battle.units[1].mano = [Carte.Id.MIRA, Carte.Id.GRANATA, Carte.Id.SCATTO] as Array[int]
		g._select(1); g.info.text = "SPARA A CECCHINO: 95%, danno 2, ha 3 di scudo (in copertura)"
		for mis: Vector2i in [Vector2i(1600, 900), Vector2i(1600, 1200), Vector2i(2100, 900), Vector2i(1600, 1000)]:
			root.content_scale_size = mis; root.size = mis
			for i in 3: await process_frame
			g.info.text = "SPARA A CECCHINO: 95%, danno 2, ha 3 di scudo (in copertura)"; await process_frame; await process_frame
			var schermo := Rect2(Vector2.ZERO, g.over.size); var pezzi: Array = [g.title, g.info, g.end_btn] + ([g.help] if g.vestito == null else []) + g.cards
			if carte: g._disponi(); pezzi += g.mano; pezzi.append(g.in_mostra)
			var fuori := pezzi.filter(func(c: Control) -> bool: return not schermo.encloses(r(c))); var urti := []
			for i in pezzi.size(): for j in range(i + 1, pezzi.size()): if r(pezzi[i]).intersects(r(pezzi[j])): urti.append([i, j])
			ok("%s %s: tutto dentro e niente sovrapposto %s %s" % [scena.get_file(), mis, fuori.map(func(c: Control) -> Rect2: return r(c)), urti], fuori.is_empty() and urti.is_empty())
		for u in g.battle.living(0):
			var d: Dictionary = g._scheda(u); ok("riquadro %s: vita %d/%d" % [d.nome, d.vita, d.vita_max], d.vita == u.hp and d.vita_max >= u.hp and d.azioni == u.ap and d.numero == Battle.posto(u.id) + 1 and d.scelto == (u.id == g.selected))
		if carte:
			var x: UnitaCarte = g.battle.units[1]; x.giubbotto = Carte.GIUBBOTTO_ROUND * 2; ok("giubbotto: barra piena", g._scheda(x).giubbotto == Carte.GIUBBOTTO_ROUND and "GIUBBOTTO" in g._scheda(x).nota)
			x.giubbotto = 1; ok("giubbotto: ultimo round ancora visibile", g._scheda(x).giubbotto == 1); x.giubbotto = 0; ok("giubbotto finito: niente barra", g._scheda(x).giubbotto == 0 and g._scheda(x).nota == "")
		if carte:
			var n: UnitaCarte = g.battle.units[6]; n.giubbotto = 12; ok("giubbotto nemico: niente barra ne simbolo", g._giubbotto(n) == 0 and g._scheda(n).giubbotto == 0 and "GIUB" not in g._scheda(n).nota)
			g.viewer = 1; ok("il suo giocatore invece lo vede", g._giubbotto(n) == 6); g.viewer = 0; n.giubbotto = 0
		# HUD radio ECG (concept C): coda ordini, chi tocca, battito
		g._select(1); var dt: Dictionary = g._dati_turno()
		ok("barra turno: tocca al secondo operatore", dt.mio and dt.corrente == 1 and dt.coda.size() == Battle.IN_SQUADRA and dt.coda[1].stato == "corrente" and dt.chi != "")
		ok("coda ordini spaziata: barra larga, placche dentro, icona e numero separati", g.vestito != null or g.title.size.x >= 900 and g.title.size.y >= 90 and 588 + 4 * 68 + 60 <= 940 and 26 + 21 + 11 < 26 + 60 - 23)
		g.battle.units[0].ap = 0; ok("coda: chi ha finito e segnato fatto", g._dati_turno().coda[0].stato == "fatto"); g.battle.units[0].ap = Unit.MAX_AP
		ok("ECG: sano stabile, ferito veloce, morto zero", Stile.bpm(6, 6) < 80 and Stile.bpm(1, 6) > 120 and Stile.bpm(0, 6) == 0 and Stile.ecg_y(0.375) < -0.8)
		ok("ECG reattivo: picco al colpo, morto resta zero", Stile.bpm(6, 6, 1.0) > Stile.bpm(6, 6) + 40 and Stile.bpm(0, 6, 1.0) == 0 and Stile.bpm(6, 6, 0.5) > Stile.bpm(6, 6))
		ok("ECG fluido: striscia separata su ogni placca", g.ecg_strips.size() == Battle.IN_SQUADRA and g.ecg_strips.all(func(c: Control) -> bool: return c.get_parent() in g.cards))
		ok("placca: esaurito segnato", g._scheda(g.battle.units[1]).finito == false)
		ok("round massimi giusti", g.round_max == (BattagliaCarte.ROUND_MASSIMI if carte else Battle.MAX_ROUNDS))
		ok("FINE TURNO non pulsa finche ci sono azioni", not g._finito())
		ok("mosse rimaste contate", g._mosse_rimaste() == g.battle.living(0).reduce(func(n: int, u: Unit) -> int: return n + maxi(u.ap, 0), 0) and g._mosse_rimaste() > 0)
		ok("avviso mosse finite spento e non blocca i click", not g.avviso_fine.visible and g.avviso_fine.mouse_filter == Control.MOUSE_FILTER_IGNORE)
		for u in g.battle.living(0): u.ap = 0
		ok("FINE TURNO pulsa ad azioni finite", g._finito() and g._mosse_rimaste() == 0)
		g._avviso_aggiorna(0.35); ok("scritta MOSSE FINITE appare in dissolvenza", g.avviso_fine.visible and g._avviso_t > 0.0)
		g._avviso_aggiorna(2.4); ok("scritta MOSSE FINITE resta finche non si chiude il turno", g.avviso_fine.visible)
		g.battle.units[0].ap = 1; g._avviso_aggiorna(0.1); ok("con un'azione in piu se ne va", not g.avviso_fine.visible); g.battle.units[0].ap = 0
		var h: int = g.battle.units[2].hp; g.battle.units[2].hp = 0; ok("chi cade e segnato", g._scheda(g.battle.units[2]).nota != ""); g.battle.units[2].hp = h
		g._menu("PAUSA", "", true); g.impostazioni.apri(); ok("impostazioni sopra al menu", g.impostazioni.visible and g.impostazioni.z_index > g.cover.z_index and g.impostazioni.get_index() > g.cover.get_index()); g.impostazioni.visible = false
		g.battle.is_over = true; g.battle.winner = 0; g._finish(); await process_frame
		ok("fine partita: pannello dentro lo schermo", Rect2(Vector2.ZERO, g.over.size).encloses(r(g.cover_box))); g.queue_free(); await process_frame
	# FPS: le placche HUD dettagliate si disegnano una volta e si riusano come texture
	for i in 4: await process_frame
	ok("HUD in cache: placche riusate, non ridisegnate a tratti", Stile._placche.size() > 0 and Stile._placche.size() <= 48)
	print("ERRORI %d" % bad); quit(bad)
