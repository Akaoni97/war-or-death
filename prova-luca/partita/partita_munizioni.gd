extends "res://partita/partita_armi.gd"
## IL GIOCO, coi colpi contati (richiesta di Luca, 26/12/2026). Regole: carte/battaglia_munizioni.gd, numeri: carte/munizioni.gd.
## Qui si vede: i proiettili accesi e spenti sopra ogni operatore (interfaccia/colpi_vista.gd), la targa con tutte le armi che ha, la pistola nella fondina, "A SECCO" e i colpi trovati.

const SUOI := ["colpi", "a_secco"]
const SPENTA := Color(0.45, 0.42, 0.36)
var _solo_colpi := false       # la cassa aperta a mano piena: dentro si prendono solo quelli
var _fermi := {}               # operatore -> armi e colpi di prima della mossa: targa e strisce non svelano cosa c'e nella cassa


func _mu() -> BattagliaMunizioni: return battle as BattagliaMunizioni


func _arma_tutti() -> void: super(); if _mu() != null: _mu().in_fondina()
func _altri_pezzi() -> void: super(); FotoArma.prepara([Munizioni.PISTOLA] as Array[String]); _allinea()
func _indosso(u: UnitaCarte) -> String: return _mu().addosso(u) if _mu() != null else super(u)


# --- cosa succede

func _applica(a: Dictionary) -> Array[Dictionary]:
	_fermi.clear(); if _mu() != null: for u: UnitaCarte in _mu().units: if not u is UnitaCane: _fermi[u.id] = _stato(u)
	var ev := super(a); _solo_colpi = false
	for e in ev:
		if e.type in SUOI: _indietro[e.unit] = true
		elif e.type == "ricarica": for q: Array in e.chi: _indietro[q[0]] = true
	if a.get("type") == "search" and not _con_carta and ev.any(func(e: Dictionary) -> bool: return e.type == "colpi"): _solo_colpi = true; _con_carta = true   # non era vuota
	return ev


func _apri_cassa(e: Dictionary) -> void:
	var g := game; await super(e)
	if g == game and _solo_colpi: apertura.chiudi()


func _play(events: Array[Dictionary]) -> void:
	var g := game; var resto: Array[Dictionary] = []
	for e in events:
		if e.type not in SUOI: resto.append(e); continue
		if not resto.is_empty(): await super(resto); resto = []
		if g != game: return
		if e.type == "colpi": await _trova_colpi(e)
		else: await _a_secco(e)
		if g != game: return
		_indietro.erase(e.unit); _allinea(); _refresh()
	if not resto.is_empty() or events.is_empty(): await super(resto)
	elif g == game: _versi(); _fog(); _ricorda()


## La cassa speciale da colpi a tutti: chi era a secco riprende il fucile.
func _si_ricarica(e: Dictionary, d: Vector3) -> void:
	var g := game; await super(e, d)
	if g != game: return
	for q: Array in e.chi:
		var p := pieces[q[0]]; var u := battle.get_unit(q[0]) as UnitaCarte; _indietro.erase(u.id)
		if p.visible and u.is_alive() and not u is UnitaCane and p.arma.nome != u.arma_nome(): p.scambia(u.arma_nome(), _indosso(u))
	_allinea(); _refresh()


func _trova_colpi(e: Dictionary) -> void:
	var p := pieces[e.unit]; var u := battle.get_unit(e.unit) as UnitaCarte
	if viewer not in e.seen_by or not p.visible: return
	_ag().armi.imbraccia(p.position, rig.goal)
	if p.arma.nome != u.arma_nome(): p.scambia(u.arma_nome(), _indosso(u)); await _aspetta(CAMBIA)
	_pop(p.position, "+%d COLP%s" % [e.amount, "O" if e.amount == 1 else "I"], ColpiVista.OTTONE); await _aspetta(0.3)


func _a_secco(e: Dictionary) -> void:
	var p := pieces[e.unit]; var u := battle.get_unit(e.unit) as UnitaCarte
	if viewer not in e.seen_by or not p.visible or not u.is_alive(): return
	_pop(p.position, "A SECCO", AMBRA if Battle.lato(e.unit) == viewer else VERDE); p.scambia(u.arma_nome(), _indosso(u)); _ag().armi.imbraccia(p.position, rig.goal); await _aspetta(CAMBIA)


## Una pistola va nella fondina: il fucile resta in mano.
func _nota_trovata(e: Dictionary, u: UnitaCarte, sua: String) -> String:
	if e.get("fondina", false): return "Nella fondina, al posto di quella di servizio. N la tira fuori: non finisce mai i colpi."
	return super(e, u, sua) if u.arma > 0 else "In mano a %s, con %d colpi in più. %s resta sulla schiena: N cambia arma, gratis." % [NAMES[u.role].to_upper(), Munizioni.FUCILE, Armeria.ARMI[sua].nome]
func _con_cosa(e: Dictionary, u: UnitaCarte) -> String: return "" if e.get("fondina", false) else super(e, u)


# --- comandi

## Le armi che ha: prima quella in mano, poi le altre nell'ordine in cui le passa N.
func _sue(u: UnitaCarte) -> Array[Dictionary]:
	var out: Array[Dictionary] = []; var b := _mu(); var ora := b.in_mano_ora(u); var posto := {fucile = Armeria.nome_di(u.armamento, u.role), altra = u.altra, fondina = Munizioni.modello(u.pistola)}
	if not b.ha_fucile(u): posto.erase("fondina")
	for q: String in [ora] + (["fucile", "altra", "fondina"] as Array).filter(func(k: String) -> bool: return k != ora):
		if posto.get(q, "") == "": continue
		var corta: bool = q == "fondina" or not Munizioni.lunga(posto[q]); out.append({q = q, quale = posto[q], corta = corta, voce = Munizioni.pistola(u.pistola) if q == "fondina" else Armeria.ARMI[posto[q]]})
	return out


func _stato(u: UnitaCarte) -> Dictionary: return {sue = _sue(u), colpi = u.caricatore, fucile = _mu().ha_fucile(u), infinita = _mu().senza_fine(u), speciale = u.arma}
## Quello che si puo far vedere adesso.
func _vedi(u: UnitaCarte) -> Dictionary: return _fermi[u.id] if _indietro.has(u.id) and _fermi.has(u.id) else _stato(u)


## Il pezzo di targa che tocca a ognuna: a sinistra quella in mano, il resto alle altre.
func _posto_arma(i: int, quante: int) -> Rect2:
	if vestito != null: return vestito.plancia.posto_arma(i, quante)
	var s := cambio.size; var primo := s.x * (0.5 if quante < 3 else 0.42)
	if i == 0: return Rect2(0, 0, primo, s.y)
	var l := (s.x - primo) / maxi(1, quante - 1); return Rect2(primo + l * (i - 1), 0, l, s.y)


func _sotto_il_mouse(sue: Array[Dictionary]) -> int:
	if not cambio.is_hovered(): return -1
	for i in sue.size(): if _posto_arma(i, sue.size()).has_point(cambio.get_local_mouse_position()): return i
	return -1


## Dal tasto N la prossima; dalla targa quella cliccata.
func _cambia_arma(quale := "") -> void:
	if not _puo_cambiare(): return
	if quale == "": quale = _mu().prossima(_scelto())
	if quale not in _mu().prendibili(_scelto()): return
	_annulla(); in_uso = -1; sopprime = false; _scelta_aperta = false; await _act({type = "scambia", unit = selected, quale = quale})


func _clic_targa() -> void:
	if _mu() == null or _scelto() == null: return
	var sue := _sue(_scelto()); var i := _sotto_il_mouse(sue)
	if i > 0: await _cambia_arma(sue[i].q)


# --- interfaccia

func _build_ui() -> void:
	super(); info.offset_top -= 22; info.offset_bottom -= 22   # sotto ci stanno i colpi
	cambio.mouse_filter = Control.MOUSE_FILTER_STOP; cambio.gui_input.connect(func(ev: InputEvent) -> void: if ev is InputEventMouseMotion: _spiega_cambio(); cambio.queue_redraw())


func _premuta_targa() -> void: _clic_targa()
func _disponi() -> void: super(); in_mostra.position.y -= 12 if vestito == null else 0   # il suggerimento e salito


## Sopra ogni riquadro: i colpi del fucile e, a destra, cosa ha in mano.
func _draw_card(i: int) -> void:
	super(i)
	var u := battle.get_unit(Battle.numero(viewer, i)) as UnitaCarte if _mu() != null else null
	if u == null or not u.is_alive() or not cards[i].visible: return
	var c := cards[i]; var v := _vedi(u); ColpiVista.striscia(c, c.size.x, v.fucile and v.colpi < 1)
	if v.fucile: ColpiVista.fila(c, Vector2(5, -16), v.colpi, Munizioni.FUCILE, 1.0, 0.5 if v.infinita or v.speciale > 0 else 1.0)
	var x := c.size.x - 24
	if v.speciale > 0: var t := "SPEC. %d" % v.speciale; Stile.scrivi(c, Stile.TITOLI, t, Vector2(c.size.x - 6 - Stile.largo(Stile.TITOLI, t, 12), -11), 12, Stile.ORO, 3); return
	if v.infinita: ColpiVista.infinito(c, Vector2(c.size.x - 14, -15.5), 0.9); x -= 18
	FotoArma.disegna(c, v.sue[0].quale, Vector2(x, -15.5), Vector2(38, 17))


func _disegna_cambio() -> void:
	var u := _scelto(); var b := cambio
	if u == null or _mu() == null: return
	var ora := _vedi(u); var sue: Array[Dictionary] = ora.sue; var n: int = ora.colpi; var si := not b.disabled; var sopra := _sotto_il_mouse(sue); var c := AMBRA if si else SPENTA; var puo: Array = _mu().prendibili(u) if si else []; var dopo := _mu().prossima(u) if si else ""
	Stile.fascia(b, Rect2(Vector2.ZERO, b.size), c, 12.0, Stile.FONDO.lerp(Color(AMBRA, 1), 0.03))
	for i in sue.size():
		var a := sue[i]; var r := _posto_arma(i, sue.size()); var m := r.get_center(); var viva: bool = i == 0 or a.q in puo; var luce := 1.0 if i == 0 or (viva and i == sopra) else (0.78 if viva else 0.45)
		if i == 0 or (viva and i == sopra): b.draw_rect(r.grow_individual(-6, -5, -6, -5), Color(AMBRA, 0.10 if i == 0 else 0.20))
		if i > 0: b.draw_line(Vector2(r.position.x, 10), Vector2(r.position.x, b.size.y - 10), Color(c, 0.35), 1.0)
		FotoArma.disegna(b, a.quale, Vector2(m.x, 20), Vector2(minf(112, r.size.x - 22), 30), 0.0, Color(luce, luce, luce))
		var scritto := Stile.CHIARO if i == 0 else (Stile.CHIARO.darkened(0.12) if viva else Stile.GRIGIO.darkened(0.25))
		Stile.centro(b, Stile.PIANO, a.voce.nome + ("  ·  SPECIALE x%d" % ora.speciale if i == 0 and ora.speciale > 0 else ""), Vector2(m.x, 45), 12, scritto, 3)
		if a.corta: ColpiVista.infinito(b, Vector2(m.x, 56), 0.95, Color(ColpiVista.OTTONE * luce, 1))
		else: ColpiVista.fila(b, Vector2(m.x - ColpiVista.lunga(n, Munizioni.FUCILE) / 2, 55.5), n, Munizioni.FUCILE, 1.0, luce)
		if a.q == dopo and i > 0: var q := Rect2(r.end.x - 25, 7, 18, 18); b.draw_rect(q, Color(0.02, 0.025, 0.03)); b.draw_rect(q, c, false, 1.5); Stile.centro(b, Stile.PIANO, "N", q.get_center() + Vector2(0, 5), 13, c, 0)


func _spiega_cambio() -> void: if _scelto() != null and _mu() != null and not _indietro.has(selected): _dice_arma(maxi(0, _sotto_il_mouse(_sue(_scelto()))))


## i: come in _sue.
func _dice_arma(i: int) -> void:
	info.visible = true; var u := _scelto(); var sue := _sue(u); var a: Dictionary = sue[i]; var v: Dictionary = a.voce; var t := "%s: danno %d, ai ripari %d, mira %d%%, gittata %d" % [v.nome, v.danno, v.coperto, v.mira, v.gittata]
	t += "   ·   colpi senza fine" if a.corta else "   ·   %d colp%s" % [u.caricatore, "o" if u.caricatore == 1 else "i"]
	if i == 0: info.text = "IN MANO, " + t; return
	if a.q in _mu().prendibili(u): t = "PRENDI " + t + ", gratis"
	elif u.arma > 0: t += "   ·   ora ha l'ARMA SPECIALE"
	elif not a.corta and u.caricatore < 1: t += ": cercane nelle casse"
	elif a.q == "altra" and u.scambiato: t += "   ·   già cambiato in questo turno"
	info.text = t


## A mano piena una cassa serve lo stesso, se mancano colpi.
func _solo_per_i_colpi(u: UnitaCarte, c: Vector2i) -> bool: return _mu() != null and u.mano.size() >= Carte.MANO_MASSIMA and _mu().ha_posto(u) and not _mu()._ci_sta_lo_stesso(u, c)


func _cosa_cerca(u: UnitaCarte) -> String: return super(u).replace("una carta", "una carta e %d colpi" % mini(Munizioni.CASSA, Munizioni.MASSIMO - u.caricatore)) if _mu() != null and _mu().ha_posto(u) else super(u)


func _refresh() -> void:
	super(); var u := _scelto()
	if _mu() == null: return
	cambio.visible = u != null and u.team == viewer and u.is_alive() and not u is UnitaCane; cambio.queue_redraw()
	if u == null or in_uso >= 0 or not _my_turn(): return
	if _mu().casse.has(hover) and not _mu().vuote_note[viewer].has(hover) and _solo_per_i_colpi(u, hover): info.text = ("CERCA, 1 azione: " if _azione(hover).get("type", "") == "search" else "Vai accanto: ") + "la mano è piena, prende solo i colpi (%d)" % mini(_mu().quanti_colpi(hover), Munizioni.MASSIMO - u.caricatore)
	elif _foe(hover) != null and not _mu().senza_fine(u) and u.arma < 1 and info.text.begins_with("SPARA A ") and u.caricatore == 1: info.text += "   ·   ULTIMO COLPO"
