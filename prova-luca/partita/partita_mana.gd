extends "res://partita/partita_scossa.gd"
## IL MANA DI SQUADRA nella Sopravvivenza zombie (Luca, 25/12/2026), la schermata: barra, tasto del potere (T), carte da scartare, cane robot.
## Regole: BattagliaMana, numeri: Mana. Barra: BarraMana, tasto SUPER MOSSA: TastoPotere, stemmi: IconePoteri, effetti: PoteriVista.

const P := Mana.Potere
const LUCE := BarraMana.LUCE
const MIEI := ["potere", "mana", "riappare", "cane_va", "cane_morde", "cane_ferito", "cane_via"]
var barra_mana := BarraMana.new()
var potere_btn := TastoPotere.new()
var scarta_btn: Array[Button] = []
var poteri := PoteriVista.new()
var _in_volo: OperatoriVista       # la granata del Granatiere
var mira_potere := false           # il potere scelto aspetta una casella


func _bm() -> BattagliaMana: return battle as BattagliaMana
func _ready() -> void: super(); add_child(poteri)
func start(vs_cpu: bool) -> void: mira_potere = false; poteri.pulisci(); super(vs_cpu); if _bm() != null: barra_mana.mostra(_bm().mana, 0, false, true)


## Prima della notte nasce una partita normale, che col Cinofilo ha due cani in piu: qui servono solo i loro pezzi, che poi vanno via con gli altri.
func _altri_pezzi() -> void:
	for i in range(pieces.size(), battle.units.size()): var p := PedinaCane.new(); add_child(p); p.setup(battle.units[i], map.make_material(Mappa.BLUE, 0.16), Mappa.BLUE); p.visible = false; pieces.append(p)


func _notte(seme: int) -> void: battle = BattagliaMana.crea(map, map.board, seme, squadre[0]); cpu = CpuOndate.new(seme)


# --- comandi

func _annulla() -> void: super(); mira_potere = false
func _q() -> int: return Mana.di(_scelto().role) if _pronto() else -1
func _select(id: int) -> void: mira_potere = false; super(id)
func _scegli_carta(i: int) -> void: mira_potere = false; await super(i)


func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and not ev.echo and not cover.visible:
		if ev.keycode == KEY_ESCAPE and mira_potere: mira_potere = false; _refresh(); return
		if ev.keycode == KEY_T and not _suo_soccorso(): _premi_potere(); return
	super(ev)


func _premi_potere() -> void:
	if _q() < 0: return
	var no := _bm().manca(_scelto()); var voce: Dictionary = Mana.ELENCO[_q()]
	if no == "" and _bm().bersagli_potere(_scelto()).is_empty(): no = _senza_bersagli(_q())
	if no != "": _avvisa("%s: %s" % [voce.nome.to_upper(), no]); return
	var era := mira_potere; _annulla(); in_uso = -1; sopprime = false; _ag().ui_click()
	if _q() in Mana.SUBITO: await _act({type = "potere", unit = selected}); return
	mira_potere = not era; _refresh()


## La granata del potere spinge come le altre.
func _sta_per_scoppiare() -> Dictionary:
	if not mira_potere: return super()
	return {centro = hover, danno = Carte.GRANATA_DANNO} if _q() == P.GRANATA and hover in _bm().bersagli_potere(_scelto()) else {}


static func _senza_bersagli(q: int) -> String:
	match q:
		P.CURA: return "nessuno ne ha bisogno, qui vicino"
		P.CANE: return "ce n'è già uno in giro, o non c'è posto accanto"
		P.SPALLATA: return "nessun morto accanto"
		P.TRAPASSO: return "nessun morto a tiro"
		P.ORDINE: return "nessun compagno entro %d caselle" % Mana.ORDINE_ENTRO
		P.SPARISCI: return "è già sparito"
	return "nessuna casella libera"


func _click(c: Vector2i) -> void:
	if not mira_potere or not _my_turn(): await super(c); return
	mira_potere = false
	if c in _bm().bersagli_potere(_scelto()): await _act({type = "potere", unit = selected, to = c})
	else: _refresh()


func _butta(i: int) -> void:
	if not _pronto() or not _bm().puo_scartare(_scelto()) or i >= _scelto().mano.size(): return
	_annulla(); in_uso = -1; sopprime = false; _ag().suona("carta"); await _act({type = "scarta", unit = selected, card = i})


func _gesto(a: Dictionary) -> void: if a.type not in ["potere", "scarta", "bite_cane"]: super(a)


# --- eventi

func _play(events: Array[Dictionary]) -> void:
	var g := game; var fila: Array[Dictionary] = []
	for e in events:
		if e.type not in MIEI: fila.append(e); continue
		if not fila.is_empty(): await super(fila); fila = [] as Array[Dictionary]
		if g != game: return
		await _del_mana(e)
		if g != game: return
	await super(fila)
	if g == game: _allinea()


func _del_mana(e: Dictionary) -> void:
	var g := game
	match e.type:
		"mana":
			barra_mana.mostra(e.quanto, 0, false); _ag().suona("op_ricarica", Vector3.INF, Vector3.INF, -6.0)
			if e.perche == "scarto": _pop(pieces[e.unit].position, "+%d MANA" % e.piu, LUCE)
			await _aspetta(0.25)
		"riappare":
			var p := pieces[e.unit]; p.velo(false, LUCE); _ag().suona("op_riappare", p.position, rig.goal); if e.perche == "turno": _pop(p.position, "SI VEDE DI NUOVO", IconePoteri.COLORI[P.SPARISCI]); await _aspetta(0.3)
		"potere":
			barra_mana.mostra(_bm().mana, 0, false); var p := pieces[e.unit]; if e.to != p.cell: p.face(e.to - p.cell)
			_pop(p.position + Vector3(0, 0.25, 0), Mana.ELENCO[e.quale].nome.to_upper(), IconePoteri.COLORI[e.quale]); await _potere(e, p)
		"cane_va":
			var d := poteri.cane; if d == null: return
			_ag().suona("op_ringhio", d.position, rig.goal); rig.look(Mappa.at(e.passi[-1]))
			for c: Vector2i in e.passi:
				_ag().suona("op_zampa", d.position, rig.goal, -4.0); await d.step(c, true)
				if g != game or not is_instance_valid(d): return
		"cane_morde":
			var d := poteri.cane; var t := pieces[e.target]; if d == null: return
			if t.cell != d.cell: d.face(t.cell - d.cell)
			rig.look((d.position + t.position) / 2); d.morde(); await _aspetta(PedinaCane.MORSO)
			if g != game: return
			_ag().suona("op_morso", t.position, rig.goal); _preso(e.target, e.damage, 0, (t.position - d.position).normalized()); await _aspetta(0.35)
		"cane_ferito":
			var d := poteri.cane; if d == null: return
			if e.unit >= 0: var z := pieces[e.unit] as PedinaZombie; z.visible = true; z.face(e.to - z.cell); rig.look(d.position); z.morde(); await _aspetta(PedinaZombie.MORSO)
			if g != game: return
			_ag().suona("op_lamiera", d.position, rig.goal); d.accusa(Vector3.ZERO, "leggera", [] as Array[AABB]); effetti.polvere(d.position, 0.5); _pop(d.position, "-%d" % e.damage, ROSSO); await _aspetta(0.4)
		"cane_via":
			_ag().suona("op_spento", Mappa.at(e.to), rig.goal); _pop(Mappa.at(e.to), "CANE DISTRUTTO" if e.rotto else "BATTERIA FINITA", ROSSO if e.rotto else OSSA); poteri.cane_via(e.rotto, effetti); await _aspetta(0.5)


## Il colpo si vede sul morto: numero, sangue, e se era l'ultimo cade.
func _preso(id: int, vita: int, scudo: int, dir: Vector3) -> void:
	var t := pieces[id]; _colpito_da(id, "pesante", dir, vita)
	if t.visible: sangue.colpo(t.position + Vector3(0, 1.0, 0), dir, "leggera", 1.0, vita / 3.0, true, _chi_vede(id)); _pop(t.position, "-%d" % vita, MARCIO)
	if t.hp > 0 and t.hp <= vita: _muore_ora(id)
	t.hp -= vita; scudi[id] -= scudo


func _potere(e: Dictionary, p: Pedina) -> void:
	var g := game; var d := Mappa.at(e.to); var c: Color = IconePoteri.COLORI[e.quale]
	match e.quale:
		P.GRANATA: rig.look(d); await _effetto_carta({id = Carte.Id.GRANATA, to = e.to, unit = e.unit}, p, d)
		P.LANCIA: await _lanciagranate(e, p, d)
		P.TORRETTA: rig.look(d); p.fruga(); _suona("orde_torretta_su", d, 1.0); oggetti.torretta(e.to, e.to - p.cell); await _aspetta(1.0)
		P.CANE: rig.look(d); p.fruga(); _ag().suona("op_accende", d, rig.goal); poteri.metti_cane(e.to, map.make_material(Mappa.BLUE, 0.16), true); effetti.onda(d + Vector3(0, 0.05, 0), c, 1.5, 0.6); await _aspetta(1.0)
		P.CURA: p.fruga(); _ag().suona("orde_adrenalina", p.position, rig.goal, -3.0); effetti.onda(p.position + Vector3(0, 0.08, 0), c, Mana.CURA_ENTRO + 0.5, 0.9); await _aspetta(0.45)
		P.SPALLATA: await _spallata(e, p)
		P.TRAPASSO: await _trapassa(e, p)
		P.SPARISCI: _ag().suona("op_sparisce", p.position, rig.goal); effetti.polvere(p.position, 1.2); p.velo(true, c); await _aspetta(0.7)
		P.ORDINE:
			var t := pieces[e.chi[0]]; rig.look((p.position + t.position) / 2); p.comanda(); _ag().suona("op_ordine", p.position, rig.goal); await _aspetta(0.35)
			if g != game: return
			t.face(p.cell - t.cell); effetti.aura(t.position, c); effetti.onda(t.position + Vector3(0, 0.08, 0), c, 1.4, 0.6); _pop(t.position, "+1 AZIONE", c); await _aspetta(0.5)
			if g == game: t.rest(map.board)
		P.RICHIAMO:
			rig.look((p.position + d) / 2); p.lancia(); await _aspetta(Pedina.RILASCIO)
			if g != game: return
			oggetti.sveglia(e.to, p.position); await _aspetta(0.55)
			if g != game: return
			_suona("mat_scatola", d, -4.0); _suona("orde_sveglia", d, 0.0); effetti.onda(d + Vector3(0, 0.1, 0), GadgetVista.ROSSA, 3.4, 0.9); await _aspetta(0.5)


## Lo prende dalla schiena, spara, e il colpo vola fin li. Lo scoppio e l'evento dopo.
func _lanciagranate(e: Dictionary, p: Pedina, d: Vector3) -> void:
	var g := game
	if _in_volo == null: _in_volo = OperatoriVista.new(); add_child(_in_volo)
	p.lanciagranate(true); p.pose("aim"); rig.look((p.position + d) / 2); await _aspetta(0.34)
	if g != game: return
	var da := p.bocca(); _ag().spara("lancia", p.position, rig.goal); effetti.sparo(da, (d - da).normalized(), 1.5, Vector3.INF); rig.scossa(0.15)
	await _in_volo.vola(da, d + Vector3(0, 0.1, 0), Lanciagranate.Colpo.ESPLOSIVO)
	if g != game: return
	p.lanciagranate(false); p.rest(map.board)


## Prende la rincorsa, e quelli davanti volano tutti insieme.
func _spallata(e: Dictionary, p: Pedina) -> void:
	var g := game; var casa := p.position; var dir := (Mappa.at(e.to) - casa).normalized(); rig.look(casa); var tw := create_tween()
	tw.tween_property(p, "position", casa - dir * 0.22, 0.14).set_ease(Tween.EASE_OUT); tw.tween_property(p, "position", casa + dir * 0.45, 0.10).set_ease(Tween.EASE_IN); await tw.finished
	if g != game: return
	_ag().suona("op_colpo", casa, rig.goal, 2.0); _suona("osso", casa, 0.0); rig.scossa(0.6); effetti.onda(casa + dir * 0.6, IconePoteri.COLORI[P.SPALLATA], 1.8, 0.35); effetti.polvere(casa + dir * 0.7, 1.4); create_tween().tween_property(p, "position", casa, 0.25)
	for v: Dictionary in e.voli: var t := pieces[v.target]; t.visible = true; t.cell = v.to; poteri.vola(t, Mappa.at(v.from), Mappa.at(v.to), dir, v.urto)
	await _aspetta(0.32)
	if g != game: return
	for v: Dictionary in e.voli:
		var dove := Mappa.at(v.to); effetti.polvere(dove, 1.0); _preso(v.target, e.danni[v.target][0], e.danni[v.target][1], dir)
		if v.urto: rig.scossa(0.45); _suona("mat_lamiera", dove, -4.0)
	await _aspetta(0.5)


func _trapassa(e: Dictionary, p: Pedina) -> void:
	var g := game; var fila: Array[Vector2i] = _bm().linea(p.cell, e.to); var fine := Mappa.at(fila[-1]); var dir := (Mappa.at(e.to) - p.position).normalized()
	p.pose("aim_m"); rig.look((p.position + Mappa.at(e.to)) / 2); _ag().armi.imbraccia(p.position, rig.goal); await _aspetta(0.45)
	if g != game: return
	var da := _lampo(p, dir); var a := Vector3(fine.x, da.y, fine.z); _ag().spara(p.suono(), p.position, rig.goal); rig.scossa(0.5); poteri.scia(da, a, IconePoteri.COLORI[P.TRAPASSO]); _proiettile(da, a, dir, "terra", 1.6)
	for id: int in e.chi: effetti.impatto(pieces[id].position + Vector3(0, 0.95, 0), dir, "carne"); _preso(id, e.danni[id][0], e.danni[id][1], dir)
	await _aspetta(0.6)
	if g == game: p.rest(map.board)


func _trovato(e: Dictionary, p: Pedina, seen: bool) -> void:
	if e.cosa != "carica": await super(e, p, seen); return
	conti.trovate += 1; _ag().suona("equipaggiamento", p.position, rig.goal, 2.0); effetti.aura(p.position, LUCE); _pop(p.position, "+1 %s" % Mana.ELENCO[e.quale].corto, IconePoteri.COLORI[e.quale]); await _aspetta(0.5)


func _allinea() -> void:
	super()
	if _bm() == null: return
	var k := _bm().cane
	if k.is_empty():
		if poteri.cane != null: poteri.cane_via(false, effetti)
	elif poteri.cane == null: poteri.metti_cane(k.cell, map.make_material(Mappa.BLUE, 0.16), false)
	elif poteri.cane.cell != k.cell: poteri.cane.cell = k.cell; poteri.cane.position = Mappa.at(k.cell)
	for u: UnitaCarte in battle.units.slice(0, Battle.IN_SQUADRA): pieces[u.id].velo(u.nascosto and u.is_alive(), IconePoteri.COLORI[P.SPARISCI])


# --- interfaccia

const SOPRA := 53.0                # la mano sale: sotto c'e la barra del mana


## Da destra: FINE TURNO, SUPER MOSSA, BENDA e gli altri (scelta di Luca). I tasti delle file sopra si stringono verso destra, accanto alle carte.
func _posto_tasto(da: int) -> Rect2: var r := super(2 if da == 5 else da); r.position.x -= TastoPotere.MISURA.x + 4; return r
func _disponi() -> void:
	super()
	if vestito == null: for b in mano: b.posto.position.y -= SOPRA; b.disponi()

func _build_ui() -> void:
	super(); _place(barra_mana, 1, 1, Rect2(-18 - BarraMana.MISURA.x, -91 - BarraMana.MISURA.y, BarraMana.MISURA.x, BarraMana.MISURA.y)); barra_mana.guardata.connect(_spiega_barra); barra_mana.mouse_exited.connect(_refresh)
	potere_btn.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS; _bottone(potere_btn, Rect2(-262 - TastoPotere.MISURA.x, -86, TastoPotere.MISURA.x, TastoPotere.MISURA.y), _premi_potere, func() -> void: pass, _spiega_potere)
	stato_mano.offset_top -= SOPRA; stato_mano.offset_bottom -= SOPRA
	for i in Carte.MANO_MASSIMA: var b := Button.new(); scarta_btn.append(b); _bottone(b, Rect2(0, 0, 96, 20), _butta.bind(i), _disegna_scarta.bind(i), _spiega_scarta); b.visible = false
	ui.move_child(cover, -1)


func _spiega_barra() -> void: _dice_nota("MANA DI SQUADRA: %d su %d. +%d a round, +%d per ogni carta scartata. Lo usano i poteri di tutti (T)" % [_bm().mana, Mana.MASSIMO, Mana.A_ROUND, Mana.SCARTO])
func _spiega_scarta() -> void: _dice_nota("SCARTA: butta la carta, +%d di mana alla squadra. Non costa azioni" % Mana.SCARTO)


func _spiega_potere() -> void:
	if _q() < 0: return
	var v: Dictionary = Mana.ELENCO[_q()]; _dice_nota("SUPER MOSSA, %s: %s. %d mana, 1 azione, ne ha %d su %d" % [v.nome.to_upper(), v.dice, v.mana, _bm().cariche[selected], v.massimo])


func _disegna_scarta(i: int) -> void:
	var b := scarta_btn[i]; var su := b.is_hovered(); var r := Rect2(Vector2.ZERO, b.size); b.draw_rect(r, Color(LUCE, 0.30) if su else Color(0.03, 0.045, 0.055, 0.9)); b.draw_rect(r, Color(LUCE, 0.9 if su else 0.45), false, 1.0)
	Stile.centro(b, Stile.PIANO, "SCARTA  +%d" % Mana.SCARTO, Vector2(b.size.x / 2, 14), 12, LUCE if not su else Color.WHITE, 2)


func _refresh() -> void:
	if mira_potere and (_q() < 0 or _bm().bersagli_potere(_scelto()).is_empty()): mira_potere = false
	super()
	if _bm() == null: return
	var mio := selected >= 0 and selected < Battle.IN_SQUADRA and battle.get_unit(selected).is_alive() and not cover.visible; var q := Mana.di(_scelto().role) if mio else -1
	barra_mana.visible = not cover.visible; barra_mana.mostra(_bm().mana if not busy else barra_mana.ora, Mana.ELENCO[q].mana if q >= 0 and _my_turn() else 0, mira_potere); potere_btn.visible = not cover.visible; potere_btn.mostra(q, _bm().mana if not busy else barra_mana.ora, _bm().cariche.get(selected, 0) if q >= 0 else 0, q >= 0 and _my_turn() and _bm().manca(_scelto()) == "", mira_potere)
	var butta := mio and _my_turn() and in_uso < 0 and _bm().puo_scartare(_scelto())
	for i in scarta_btn.size():
		var b := scarta_btn[i]; b.visible = butta and mano[i].visible
		if b.visible: b.size = Vector2(100, 20); b.position = Vector2(mano[i].posto.get_center().x - 50, mano[i].posto.end.y + 1); b.queue_redraw()
	if not _pronto() or in_uso >= 0 or sopprime or fase != Fase.NIENTE or passa or posa >= 0: return
	if mira_potere: _segna_potere(q); return
	if _bm()._c_e_il_cane(hover): info.visible = true; info.text = "CANE ROBOT: a fine turno corre dal morto più vicino e morde. %d di vita, batteria per %d round" % [_bm().cane.vita, _bm().cane.dura]


## Dove arriva, e sotto il mouse cosa prende.
func _segna_potere(q: int) -> void:
	var u := _scelto(); var ok := _bm().bersagli_potere(u); var m := {}; for c in ok: m[c] = 2 if q in [P.TORRETTA, P.CANE, P.ORDINE] else (4 if q in [P.SPALLATA, P.TRAPASSO] else 1)
	if hover in ok:
		match q:
			P.GRANATA, P.LANCIA: for c in _bm().area_granata(hover): m[c] = 4
			P.SPALLATA: m = {}; for c in _bm().fronte(u.cell, hover): m[c] = 4
			P.TRAPASSO: m = {}; for c in _bm().linea(u.cell, hover): m[c] = 3
			P.RICHIAMO: m[hover] = 3
	for z in _bm().linea(u.cell, hover) if q == P.TRAPASSO and hover in ok else [] as Array[Vector2i]: if _foe(z) != null: m[z] = 4
	reach = {}; map.set_marks(m); info.visible = true; info.text = "%s: %s. %s Esc annulla" % [Mana.ELENCO[q].nome.to_upper(), Mana.ELENCO[q].dice, "Scegli il compagno." if q == P.ORDINE else ("Scegli il morto." if q in [P.SPALLATA, P.TRAPASSO] else "Scegli la casella.")]


func _draw_over() -> void:
	super()
	if _bm() == null or cover.visible or decisivo.attivo or apertura.attiva or _bm().cane.is_empty() or poteri.cane == null: return
	var s := _su(poteri.cane.position + Vector3(0, poteri.cane.testa() + 0.1, 0)); var n := Mana.CANE_VITA * 9.0; _scritta("CANE  %d" % _bm().cane.dura, s + Vector2(0, -6), PoteriVista.CELESTE, 13)
	over.draw_rect(Rect2(s.x - n / 2 - 1, s.y - 1, n + 1, 6), Color(0, 0, 0, 0.75))
	for k in maxi(0, _bm().cane.vita): over.draw_rect(Rect2(s.x - n / 2 + k * 9, s.y, 8, 4), PoteriVista.CELESTE)


func _scheda(x: Unit) -> Dictionary:
	var d := super(x)
	if _bm() == null or not _bm().cariche.has(x.id) or not x.is_alive() or x.id in _z().salvi: return d
	if (x as UnitaCarte).nascosto: d.nota = "SPARITO"; d.nota_colore = IconePoteri.COLORI[P.SPARISCI]
	elif d.nota == "" and Mana.di(x.role) >= 0: var q := Mana.di(x.role); d.nota = "%s %d/%d" % [Mana.ELENCO[q].corto, _bm().cariche[x.id], Mana.ELENCO[q].massimo]; d.nota_colore = IconePoteri.COLORI[q] if _bm().cariche[x.id] > 0 else Stile.POCA
	return d


func _regole() -> Dictionary:
	var r := super(); r.voci.insert(3, _v_mossa()); return r
func _v_mossa() -> Array: return ["mana", "SUPER MOSSA", "T", "Ognuno la sua: costa mana, 1 azione e una carica. Il mana è di tutti: parte da zero, +%d a round, +%d per ogni carta scartata." % [Mana.A_ROUND, Mana.SCARTO], LUCE]


func _chiave_regole() -> String: return "foglio_orde_mana"
func _saluto() -> String: return "Dieci orde. Avete un round per sistemarvi, e il mana è a zero"
