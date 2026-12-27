extends "res://partita/partita_fisica.gd"
## IL GIOCO, con gli operatori nuovi: il cane robot del Cinofilo, il lanciagranate del Granatiere, l'Ombra che sparisce, il Comandante che da ordini, la cassa speciale. Regole: carte/battaglia_operatori.gd.
## Un tasto solo (T), dove sta la TELECAMERA: cambia con il soldato scelto. Col lanciagranate T passa al tipo di colpo dopo.

const MIEI := ["cane", "morso", "lancia", "stordito", "colpo", "scorta", "cassa_speciale", "ricarica", "sparisce", "riappare", "ordine"]
const AMBRA := Color(1.0, 0.72, 0.26)
const PUNTA := 0.34            # da quando prende il lanciagranate a quando spara
const TARGHE := ["SCOPPIO", "FUOCO", "STORDISCI"]
const CHI_USA := [Unit.Role.HANDLER, Unit.Role.GRENADIER, Unit.Role.SHADOW, Unit.Role.COMMANDER]
const BUIO := Color(0.62, 0.66, 0.86)   # l'Ombra
const TRADITA := {turno = "DI NUOVO VISIBILE", attacco = "SCOPERTA", ferita = "SCOPERTA"}
var vista := OperatoriVista.new()
var speciale := Button.new()
var tipi: Array[Button] = []
var mette_cane := false        # sta scegliendo dove metterlo a terra
var ordina := false            # il Comandante sta scegliendo a chi dare l'azione
var tipo_scelto := -1          # colpo in canna mentre si mira
var _cassa_nota := BattagliaTattica.NESSUNA   # quella che chi guarda ha gia visto arrivare
var _detto := false            # la cassa si spiega una volta a partita


func _o() -> BattagliaOperatori: return battle as BattagliaOperatori
func _cane(id: int) -> bool: return pieces[id] is PedinaCane


func _ready() -> void: add_child(vista); super(); vista.materiale = map.mats[0]


func start(vs_cpu: bool) -> void: _cassa_nota = BattagliaTattica.NESSUNA; _detto = false; super(vs_cpu)


## I due cani nascono con gli altri pezzi, spenti e nascosti.
func _altri_pezzi() -> void:
	for t in 2: var u := _o().cinofilo(t); cronaca.cinofili[t] = u.id if u != null else -1
	for i in range(pieces.size(), battle.units.size()):
		var u := battle.units[i]; var c: Color = [Mappa.BLUE, Mappa.RED][u.team]; var p := PedinaCane.new(); add_child(p)
		p.setup(u, map.make_material(c, [0.16, 0.30][u.team], u.team == 1), c); p.visible = false; pieces.append(p)


# --- comandi

func _annulla() -> void: super(); mette_cane = false; ordina = false; tipo_scelto = -1


func _mio_speciale() -> bool: return _o() != null and _scelto() != null and _scelto().team == viewer and _scelto().role in CHI_USA


func _lanciabili() -> Array[int]:
	var out: Array[int] = []
	if _o() != null and _my_turn() and _scelto() != null: for k in 3: if _o().puo_lanciare(_scelto(), k): out.append(k)
	return out


func _puo_speciale() -> bool: var u := _scelto(); return _mio_speciale() and _my_turn() and (not _lanciabili().is_empty() or not _o().posti_cane(u).is_empty() or _o().puo_sparire(u) or not _o().comandabili(u).is_empty())


func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and not ev.echo and not cover.visible:
		if ev.keycode == KEY_ESCAPE and (mette_cane or ordina or tipo_scelto >= 0): _annulla(); _refresh(); return
		if ev.keycode == KEY_T and _mio_speciale(): _usa_speciale(); return
	super(ev)


func _usa_speciale() -> void:
	if not _puo_speciale(): return
	var era := tipo_scelto; var stava := mette_cane or ordina; _annulla(); in_uso = -1; sopprime = false; _scelta_aperta = false; _ag().ui_click()
	if _scelto().role == Unit.Role.HANDLER: mette_cane = not stava
	elif _scelto().role == Unit.Role.COMMANDER: ordina = not stava
	elif _scelto().role == Unit.Role.SHADOW: await _act({type = "sparisce", unit = selected}); return
	else:
		var ok := _lanciabili(); var dopo := ok.filter(func(k: int) -> bool: return k > era)
		tipo_scelto = dopo[0] if not dopo.is_empty() else ok[0]
	_refresh()


func _scegli_tipo(k: int) -> void:
	if k not in _lanciabili(): return
	_ag().ui_click(); tipo_scelto = k; _refresh()


func _click(c: Vector2i) -> void:
	if not _my_turn() or (not mette_cane and not ordina and tipo_scelto < 0): await super(c); return
	var u := _scelto(); var k := tipo_scelto; var cane := mette_cane; var a_chi := _comandato(c); _annulla()
	if a_chi >= 0: await _act({type = "ordine", unit = u.id, target = a_chi}); return
	if cane and c in _o().posti_cane(u): await _act({type = "cane", unit = u.id, to = c})
	elif k >= 0 and _o().arriva(u, c): await _act({type = "lancia", unit = u.id, to = c, tipo = k})
	else: _refresh()


func _comandato(c: Vector2i) -> int:
	if ordina: for x in _o().comandabili(_scelto()): if x.cell == c: return x.id
	return -1


func _azione(c: Vector2i) -> Dictionary:
	var a := super(c)
	if a.is_empty() and _o() != null and _my_turn() and selected >= 0 and c == _o().speciale and _o().puo_ricaricare(_scelto()): return {type = "ricarica", unit = selected, to = c}
	return a


func _gesto(a: Dictionary) -> void:
	super(a)
	if a.type in ["cane", "ricarica"]: pieces[a.unit].face(a.to - pieces[a.unit].cell); pieces[a.unit].fruga()
	if a.type == "ordine": pieces[a.unit].comanda()


## Il cane fa da solo: non si sceglie, e non ha niente da dire.
func _mine(c: Vector2i) -> int: var id := super(c); return id if id < 0 or not _cane(id) else -1


func _vicino(dove: Vector3, lato: int, fuori := -1) -> int:
	var o := -1; var m := INF
	for p in pieces:
		if not p is PedinaCane and Battle.lato(p.unit_id) == lato and p.unit_id != fuori and p.hp > 0 and p.visible and p.position.distance_to(dove) < m: m = p.position.distance_to(dove); o = p.unit_id
	return o


## Un morso puo chiudere la partita: si vede prima del riepilogo.
func _chiude(ev: Array[Dictionary]) -> void:
	var g := game
	if ev.any(func(e: Dictionary) -> bool: return e.type == "morso"): busy = true; await _play(ev)
	if g == game: _finish()


# --- cosa si vede

func _play(events: Array[Dictionary]) -> void:
	var g := game; var resto: Array[Dictionary] = []; var corre: Pedina = null
	for e in events:
		var passo: bool = e.type == "step" and _cane(e.unit)
		if not passo and e.type not in MIEI: resto.append(e); continue
		if not resto.is_empty(): await super(resto); resto = []
		if g != game: return
		if passo: corre = pieces[e.unit]; await _trotta(e, corre)
		else: await _nuovo_operatore(e, viewer in e.seen_by)
		if g != game: return
		_terreno(); over.queue_redraw()
	if corre != null: corre.rest(map.board)
	if not resto.is_empty() or events.is_empty(): await super(resto)
	elif g == game: _versi(); _fog(); _ricorda()
	if g == game: _veli()


func _trotta(e: Dictionary, p: Pedina) -> void:
	if viewer not in e.seen_by or not p.visible: p.step(e.to, false)
	else: rig.look(Mappa.at(e.to)); _ag().suona("op_zampa", p.position, rig.goal, -4.0, 0.12); await p.step(e.to, true)
	if Battle.lato(p.unit_id) == viewer: _fog()


func _nuovo_operatore(e: Dictionary, seen: bool) -> void:
	var d := Mappa.at(e.to) if e.has("to") else Vector3.ZERO; var g := game
	match e.type:
		"cane":
			var p := pieces[e.chi] as PedinaCane; var u := battle.get_unit(e.chi) as UnitaCarte
			p.hp = u.max_hp; scudi[e.chi] = 0; p.cell = e.to; p.position = d; p.face(e.to - pieces[e.unit].cell)
			if not seen: p.visible = false; return
			rig.look(d); await _aspetta(0.45); if g != game: return
			p.accendi(); _ag().suona("op_accende", d, rig.goal); effetti.polvere(d, 0.6); effetti.onda(d, AMBRA, 1.0, 0.4); _pop(d, "CANE ROBOT", AMBRA); _fog(); await _aspetta(0.85)
		"morso": await _morde(e)
		"lancia": await _spara_granata(e, d)
		"stordito":
			rig.look(d); _ag().suona("op_stordente", d, rig.goal); vista.lampo(d, effetti); rig.scossa(0.6)
			for id: int in e.chi: if pieces[id].visible: pieces[id].accusa(((pieces[id].position - d) * Vector3(1, 0, 1)).normalized(), "leggera", sangue.ingombri(pieces[id].position)); _pop(pieces[id].position, "STORDITO", Lanciagranate.COLORI[Lanciagranate.Colpo.STORDENTE])
			_fog(); await _aspetta(0.7)
		"colpo":
			if seen: _ag().suona("op_colpo", pieces[e.unit].position, rig.goal); _pop(pieces[e.unit].position, "+1 " + Lanciagranate.NOMI[e.tipo], Lanciagranate.COLORI[e.tipo]); await _aspetta(0.6)
		"scorta":
			if seen: _ag().suona("op_colpo", pieces[e.unit].position, rig.goal); _pop(pieces[e.unit].position, {dardo = "+1 DARDO", c4 = "+1 C4"}[e.cosa], OperatoriVista.LUCE); await _aspetta(0.6)
		"cassa_speciale":
			_cassa_nota = e.to; _terreno(); rig.look(d); _ag().suona("op_cassa", d, rig.goal); effetti.polvere(d, 1.7); rig.scossa(0.4); _pop(d, "CASSA SPECIALE", OperatoriVista.LUCE)
			_avvisa("Cassa speciale: chi arriva primo ricarica tutta la squadra" if not _detto else "È arrivata un'altra cassa speciale"); _detto = true; _fog(); await _aspetta(1.0)
		"ricarica": await _si_ricarica(e, d)
		"sparisce", "riappare": await _svanisce(e, seen)
		"ordine": await _da_ordine(e, seen)


## Chi e sparito si vede velato: i compagni sempre, il nemico solo se gli sta accanto.
func _veli() -> void:
	for p in pieces: if not p is PedinaCane: p.velo((battle.units[p.unit_id] as UnitaCarte).nascosto and p.hp > 0, Stile.SQUADRA[battle.units[p.unit_id].team])


func _svanisce(e: Dictionary, seen: bool) -> void:
	var p := pieces[e.unit]; var va: bool = e.type == "sparisce"
	if not seen: return
	if not va and battle.units[e.unit].is_alive() and not p.visible: _fog()
	if not p.visible: return
	rig.look(p.position); _ag().suona("op_" + e.type, p.position, rig.goal); effetti.polvere(p.position, 1.3 if va else 0.8); effetti.onda(p.position, BUIO, 1.2 if va else 0.8, 0.45)
	p.velo(va, Stile.SQUADRA[Battle.lato(e.unit)]); _pop(p.position, "SPARITA" if va else TRADITA[e.perche], BUIO)
	if va and Battle.lato(e.unit) != viewer: p.visible = false; _avvisa("L'Ombra nemica è sparita: si vede solo da accanto")
	await _aspetta(0.6 if va or e.perche != "turno" else 0.25)


func _da_ordine(e: Dictionary, seen: bool) -> void:
	var x := pieces[e.target]; var p := pieces[e.unit]
	if not seen: return
	if p.visible: rig.look((p.position + x.position) / 2); _ag().suona("op_ordine", p.position, rig.goal)
	await _aspetta(0.35)
	if x.visible: effetti.aura(x.position, AMBRA); _pop(x.position, "+%d AZIONE" % Comando.DA, AMBRA)
	await _aspetta(0.5)


func _morde(e: Dictionary) -> void:
	var a := pieces[e.unit] as PedinaCane; var x := pieces[e.target]; var g := game; var dir := ((x.position - a.position) * Vector3(1, 0, 1)).normalized(); var su := x.visible
	a.face(x.cell - a.cell); rig.look((a.position + x.position) / 2 if a.visible else x.position); a.morde(); _autore = e.unit
	_ag().suona("op_ringhio", a.position, rig.goal); await _aspetta(PedinaCane.MORSO)
	if g != game: return
	if not e.hit: _ag().suona("op_vuoto", x.position, rig.goal); _pop(x.position, "MANCATO", Color(0.85, 0.88, 0.9)); await _aspetta(0.45); return
	_ag().suona("op_morso", x.position, rig.goal); rig.scossa(0.3)
	if su: _colpito_da(e.target, "leggera", dir if a.visible else Vector3.ZERO, e.damage)
	if su and e.damage > 0: sangue.colpo(x.position + Vector3(0, 0.6, 0), dir if a.visible else Vector3.ZERO, "leggera", 1.0, e.damage / 3.0, true, _chi_vede(e.target)); sangue.ferite[e.target] = 1.0
	if x.hp > 0 and x.hp <= e.damage: _muore_ora(e.target)
	x.hp -= e.damage; scudi[e.target] -= e.absorbed; _lamenta(e.target, e.damage); _parato = e.absorbed; _pop(x.position, "-%d" % e.damage, ROSSO); _parato = 0
	await _aspetta(0.6)


func _spara_granata(e: Dictionary, d: Vector3) -> void:
	var p := pieces[e.unit]; var g := game; _autore = e.unit
	if p.visible:
		p.face(e.to - p.cell); p.lanciagranate(true); p.pose("aim"); rig.look((p.position + d) / 2); _lancia(p, d); await _aspetta(PUNTA)
		if g != game: return
		var da := p.bocca(); _ag().spara("lancia", p.position, rig.goal); effetti.sparo(da, (d - da).normalized(), 1.5, Vector3.INF); rig.scossa(0.15)
		await vista.vola(da, d + Vector3(0, 0.1, 0), e.tipo)
	else:   # da dove arriva non si sa: si sente il tonfo e si vede cadere
		_ag().spara("lancia", d, rig.goal, false); rig.look(d); _lancia(p, d); await vista.vola(d + Vector3(0, 6, 0), d + Vector3(0, 0.1, 0), e.tipo)
	if g != game: return
	if e.tipo != Lanciagranate.Colpo.ESPLOSIVO: _pop(d, Lanciagranate.NOMI[e.tipo], Lanciagranate.COLORI[e.tipo])
	if p.visible: p.lanciagranate(false); p.rest(map.board)
	if e.tipo == Lanciagranate.Colpo.INCENDIARIO: suoni.suona("mat_vampata", d); effetti.onda(d, Color(1, 0.5, 0.15, 0.9), 2.0, 0.4); rig.scossa(0.4); await _aspetta(0.6)


func _si_ricarica(e: Dictionary, d: Vector3) -> void:
	var g := game; var mia := Battle.lato(e.unit) == viewer; rig.look(d); _ag().suona("op_scatti", d, rig.goal); await _aspetta(0.55)
	if g != game: return
	_cassa_nota = BattagliaTattica.NESSUNA; _terreno(); effetti.onda(d, OperatoriVista.LUCE, 2.2, 0.5); _ag().suona("op_ricarica", d, rig.goal);
	if not mia: _pop(d, "PRESA DAL NEMICO", ROSSO)
	var nomi: Array[String] = []; var righe := {}   # lo stesso soldato puo avere due cose: una scritta sopra all'altra
	for q: Array in e.chi:
		var p := pieces[q[0]]; var n: String = NAMES[battle.get_unit(q[0]).role]; if n not in nomi: nomi.append(n)
		if q[1] == "CANE":
			var k := battle.units[Battle.IN_SQUADRA * 2 + Battle.lato(q[0])] as UnitaCarte
			if k.is_alive(): pieces[k.id].hp = k.hp
		if p.visible: effetti.aura(p.position, OperatoriVista.LUCE); _pop(p.position + Vector3(0, 0.3 + 0.35 * righe.get(q[0], 0), 0), q[1], OperatoriVista.LUCE); righe[q[0]] = righe.get(q[0], 0) + 1
	if mia: _avvisa("Ricaricati: " + ", ".join(nomi) if not nomi.is_empty() else "Eravate già tutti pieni")
	else: _avvisa("Il nemico ha aperto la cassa speciale")
	await _aspetta(1.0)


func _show_side(instant: bool) -> void:
	if _o() != null: _cassa_nota = _o().speciale
	super(instant)
	if _o() != null and pieces.size() == battle.units.size(): _veli()


func _altre_cose(v: Dictionary) -> void:
	super(v)
	if _o() == null: return
	if _cassa_nota != BattagliaTattica.NESSUNA: v[["speciale", _cassa_nota]] = [vista.cassa, [_cassa_nota, true]]
	for c in _o().speciali_vuote: v[["speciale_vuota", c]] = [vista.cassa, [c, false]]


# --- il cane non sanguina e non cade come un uomo

func _chi_vede(id: int) -> int: return 0 if id < pieces.size() and _cane(id) else super(id)


func _scintilla(id: int) -> void:
	if not pieces[id].visible: return
	for k in 3: effetti._scheggia({pos = pieces[id].position + Vector3(randf_range(-0.12, 0.12), 0.45, randf_range(-0.12, 0.12)), normale = Vector3(randf_range(-1, 1), 1.0, randf_range(-1, 1)).normalized(), cosa = "metallo"})
	_ag().suona("op_lamiera", pieces[id].position, rig.goal)


func _colpito_da(id: int, arma: String, dir: Vector3, danno: int) -> void:
	super(id, arma, dir, danno); if _cane(id): _scintilla(id)


func _abbatti(id: int) -> void:
	if not _cane(id): pieces[id].velo(false, AMBRA)
	if _cane(id) and pieces[id].visible and pieces[id].posa != "morto" and not _in_caduta.has(id): vista.guasto(pieces[id].position, effetti); _ag().suona("op_spento", pieces[id].position, rig.goal)
	await super(id)


func _commenta(id: int) -> void:
	if not _cane(id): super(id); return
	if Battle.lato(id) == viewer: _avvisa("Cane distrutto: un altro fra %d round" % Cane.TORNA)


# --- interfaccia

func _build_ui() -> void:
	super(); _bottone(speciale, _posto_tasto(5), _usa_speciale, _disegna_speciale, _spiega_speciale); speciale.visible = false
	for k in 3:
		var b := Button.new(); tipi.append(b); var r := _posto_tasto(5 - k); r.position.y -= 124; _bottone(b, r, _scegli_tipo.bind(k), _disegna_tipo.bind(k), _spiega_tipo.bind(k)); b.visible = false
	ui.move_child(cover, -1)


func _disegna_speciale() -> void:
	var u := _scelto()
	if u == null: return
	if u.role == Unit.Role.HANDLER: _targa(speciale, "CANE", "T", AMBRA, mette_cane)
	elif u.role == Unit.Role.SHADOW: _targa(speciale, "NASCOSTA" if u.nascosto else "SPARISCI", "T", BUIO, u.nascosto)
	elif u.role == Unit.Role.COMMANDER: _targa(speciale, "ORDINE", "T", AMBRA, ordina)
	else: _targa(speciale, "GRANATE", "T   %d/%d" % [u.colpi[0] + u.colpi[1] + u.colpi[2], Lanciagranate.MASSIMO], AMBRA, tipo_scelto >= 0)


func _disegna_tipo(k: int) -> void: _targa(tipi[k], TARGHE[k], "x%d" % (_scelto().colpi[k] if _scelto() != null else 0), Lanciagranate.COLORI[k], tipo_scelto == k)


func _spiega_speciale() -> void:
	var u := _scelto(); _ag().ui_hover(); info.visible = true
	if u == null or _o() == null: return
	if u.role == Unit.Role.GRENADIER: info.text = "LANCIAGRANATE: 1 azione, al posto del tiro. Gittata %d. T cambia colpo. Altri colpi dalle carte e dalla cassa speciale" % Lanciagranate.GITTATA; return
	if u.role == Unit.Role.SHADOW: info.text = _spiega_ombra(u); return
	if u.role == Unit.Role.COMMANDER: info.text = _spiega_ordine(u); return
	info.text = "CANE ROBOT: %d azione. " % Cane.COSTO + _stato_cane(u.team)


func _spiega_ombra(u: UnitaCarte) -> String:
	if u.nascosto: return "NASCOSTA fino al tuo prossimo turno. La tradiscono un attacco, una ferita, un nemico accanto e il drone"
	if u.has_shot or u.accoltellato: return "SPARISCI: non nel turno in cui ha attaccato"
	if battle.visible_enemies(u.team).any(func(x: Unit) -> bool: return _o()._vicina(u.cell, x.cell)): return "SPARISCI: non con un nemico accanto"
	return "SPARISCI: %d azione. Il nemico non la vede più fino al tuo prossimo turno, se non attacca e nessuno le arriva accanto" % Ombra.COSTO


func _spiega_ordine(u: UnitaCarte) -> String:
	if u.comandato: return "ORDINE: già dato in questo turno"
	return "ORDINE: %d azione. Un compagno entro %d caselle ne ha una in più, una volta per turno" % [Comando.COSTO, Comando.ENTRO] + ("" if u.ap < 1 or not _o().comandabili(u).is_empty() else ". Adesso non c'è nessuno vicino")


func _stato_cane(t: int) -> String:
	var k := _o().cane(t)
	if k.is_alive(): return "È a terra, vita %d. A fine turno corre dal nemico a cui il Cinofilo ha sparato, o dal più vicino, e morde" % k.hp
	var fra := _o().cane_dal[t] - battle.round_number
	return "Distrutto: un altro fra %d round" % fra if fra > 0 else "Lo metti a terra accanto, poi fa da solo: a fine turno corre e morde (%d%%, %d danni)" % [Cane.PERCENTO, Cane.MORSO]


func _spiega_tipo(k: int) -> void: _ag().ui_hover(); info.visible = true; info.text = "%s: %s" % [Lanciagranate.NOMI[k], Lanciagranate.FA[k]]


func _refresh() -> void:
	super()
	if _o() == null: return
	var u := _scelto(); var mio := _mio_speciale()
	if mio and (mette_cane or ordina or tipo_scelto >= 0) and not _puo_speciale(): mette_cane = false; ordina = false; tipo_scelto = -1
	speciale.visible = mio; speciale.disabled = not _puo_speciale(); speciale.queue_redraw()
	if mio and tasti.size() > TELECAMERA: tasti[TELECAMERA].visible = false
	for k in 3: tipi[k].visible = tipo_scelto >= 0; tipi[k].disabled = k not in _lanciabili(); tipi[k].queue_redraw()
	if u == null or u.team != viewer or not _my_turn() or in_uso >= 0: return
	if mette_cane: _mira_cane(u)
	elif ordina: _mira_ordine(u)
	elif tipo_scelto >= 0: _mira_granata(u)
	elif _azione(hover).get("type", "") == "ricarica":
		var chi := _o().ricariche(viewer); info.text = "CASSA SPECIALE: 1 azione. " + ("Ricarica " + ", ".join(chi.map(func(q: Array) -> String: return "%s (%s)" % [NAMES[battle.get_unit(q[0]).role], q[1].to_lower()])) if not chi.is_empty() else "" if _o() is BattagliaDeathmatch else "Adesso non serve a nessuno, ma la togli al nemico") + ("   ·   +%d colpi a ogni fucile e una carta forte" % CasseDM.COLPI if _o() is BattagliaDeathmatch else "")
	elif hover == _o().speciale and hover != BattagliaTattica.NESSUNA: info.text = "CASSA SPECIALE: vai accanto e la apri. Ricarica tutta la squadra" + ("   ·   +%d colpi a ogni fucile e una carta forte" % CasseDM.COLPI if _o() is BattagliaDeathmatch else "")
	elif _foe(hover) == null:
		var k := _o().cane(viewer)
		if k != null and k.is_alive() and k.cell == hover: info.text = "CANE ROBOT: " + _stato_cane(viewer)


func _mira_cane(u: UnitaCarte) -> void:
	var m := {}; reach = {}
	for c in _o().posti_cane(u): m[c] = 1
	if m.has(hover): m[hover] = 2
	map.set_marks(m); info.visible = true; info.text = "CANE ROBOT: scegli dove metterlo a terra. Esc annulla"


func _mira_ordine(u: UnitaCarte) -> void:
	var m := {}; reach = {}; var chi := _comandato(hover)
	for x in _o().comandabili(u): m[x.cell] = 2 if x.id == chi else 1
	map.set_marks(m); info.visible = true; info.text = "ORDINE: a chi? Esc annulla"
	if chi < 0: return
	var x := battle.get_unit(chi) as UnitaCarte; info.text = "ORDINE A %s: avrà %d %s" % [NAMES[x.role].to_upper(), x.ap + Comando.DA, "azione" if x.ap + Comando.DA == 1 else "azioni"] + (", ma ha già sparato" if x.has_shot else "")


func _mira_granata(u: UnitaCarte) -> void:
	var m := {}; reach = {}; oltre = {}; spinte.clear(); cadute.clear(); segnate.clear(); info.visible = true; var fuoco := tipo_scelto == Lanciagranate.Colpo.INCENDIARIO
	for c in Carte.area(u.cell, Lanciagranate.GITTATA, map.board): if _o().arriva(u, c): m[c] = 1
	info.text = "%s: %s. T cambia colpo, Esc annulla" % [Lanciagranate.NOMI[tipo_scelto], Lanciagranate.FA[tipo_scelto]]
	if m.has(hover):
		var zona: Array = _o().caselle_fuoco(hover) if fuoco else _o().area_granata(hover); for c in zona: m[c] = 4 if tipo_scelto != Lanciagranate.Colpo.STORDENTE else 3
		var miei := battle.living(viewer).filter(func(x: Unit) -> bool: return x.cell in zona); var loro := battle.visible_enemies(viewer).filter(func(x: Unit) -> bool: return x.cell in zona)
		info.text = "%s: %s" % [Lanciagranate.NOMI[tipo_scelto], ", ".join(loro.map(func(x: Unit) -> String: return NAMES[x.role].to_upper())) if not loro.is_empty() else "nessuno che si veda"]
		if not miei.is_empty(): info.text += "   ATTENTO AI TUOI: " + ", ".join(miei.map(func(x: Unit) -> String: return NAMES[x.role].to_upper()))
		if tipo_scelto == Lanciagranate.Colpo.ESPLOSIVO: _conta_scoppio(_o(), hover, Carte.GRANATA_DANNO); _segna_scoppio(_o(), hover, _o().area_granata(hover))
		elif fuoco: _segna_vampa(_o(), _o().caselle_fuoco(hover))
	map.set_marks(m)


func _altri_segni(u: UnitaCarte, segni_mappa: Dictionary) -> void:
	super(u, segni_mappa); if _o() != null and _o().puo_ricaricare(u): segni_mappa[_o().speciale] = 2


func _scheda(x: Unit) -> Dictionary:
	var d := super(x); var u := x as UnitaCarte
	if u == null or _o() == null or not u.is_alive() or u.role not in CHI_USA or d.nota != "": return d
	d.nota_colore = AMBRA
	if u.role in [Unit.Role.SHADOW, Unit.Role.COMMANDER]:
		if u.team != viewer: return d
		if u.role == Unit.Role.SHADOW and u.nascosto: d.nota = "NASCOSTA"; d.nota_colore = BUIO
		elif u.role == Unit.Role.COMMANDER and battle.current_team == viewer: d.nota = "ORDINE DATO" if u.comandato else "ORDINE PRONTO"
		return d
	if u.role == Unit.Role.GRENADIER: d.nota = "COLPI %d·%d·%d" % u.colpi; return d
	var k := _o().cane(u.team); var fra := _o().cane_dal[u.team] - battle.round_number
	d.nota = "CANE: %d VITA" % k.hp if k.is_alive() else ("CANE FRA %d" % fra if fra > 0 else "CANE PRONTO"); return d


func _effetti(u: UnitaCarte, prima := "") -> String:
	if u.nascosto and u.team == viewer: var altro := super(u); return prima + "NASCOSTA" + (" " + altro if altro != "" else "")
	return super(u, prima) if not u is UnitaCane or not (u as UnitaCane).stordito or u.soppresso else prima + "STORDITO"


func _draw_over() -> void:
	super()
	if _o() == null or cover.visible or decisivo.attivo or scudi.size() < pieces.size() or _cassa_nota == BattagliaTattica.NESSUNA: return
	var p := Mappa.at(_cassa_nota) + Vector3(0, 1.45, 0)
	if not rig.cam.is_position_behind(p): _scritta("CASSA SPECIALE", rig.cam.unproject_position(p), OperatoriVista.LUCE, 14)
