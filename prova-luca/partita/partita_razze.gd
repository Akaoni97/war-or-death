extends "res://partita/partita_orda.gd"
## SOPRAVVIVENZA ZOMBIE, i tre morti chiesti da Nicholas (25/12/2026) visti da chi gioca: la rincorsa del Carrellista, il Finto morto in mezzo ai cadaveri, la scia del Bruciato.
## Regole: BattagliaRazze, numeri: Bestiario. Corpi: PedinaRazza. Corsie, spesa e pavimento bruciato: RazzeVista.

const BRACE := Color(1.0, 0.60, 0.22)
const VOLO := 0.80               # secondi in aria, per chi viene travolto
## Quello che capita a chi e volato via si racconta a corsa finita. Tutto il resto (guardie, trappole, scoppi) la ferma un attimo.
const DOPO := ["eliminated", "wound", "para", "bleed", "hurt", "crawls", "noise"]
const PASSI_RUOTE := 3
var razze := RazzeVista.new()
var _aspettano := {}             # caselle che lui non ha ancora lasciato: il fuoco non puo esserci gia
var _spariti := {}               # finti morti che si sono alzati senza che nessuno guardasse: cadavere -> dove stava
var _vampa := -9.0
var _fiato := 5.0
var _altri: Array = []           # carrello e budella, tenuti in memoria
var _volano := {}                # travolti ma vivi: finche non si rialzano si aspetta


func _ready() -> void: super(); add_child(razze)
func _br() -> BattagliaRazze: return battle as BattagliaRazze


func start(vs_cpu: bool) -> void:
	_aspettano.clear(); _spariti.clear(); _volano.clear(); razze.pulisci(); if _altri.is_empty(): for f in ["carrello", "budella"]: _altri.append(load("res://operatori/modelli/zombie_%s_m.res" % f))
	super(vs_cpu)


# --- il coltello sui cadaveri (K)

## Il cadavere da controllare: quello sotto il mouse, o il primo se non c'e nessuno da accoltellare.
func _da_finire() -> Vector2i:
	var c: Array = _br().finibili(_scelto()).filter(_gia_visto) if _pronto() and _br() != null else []
	if c.is_empty(): return BattagliaTattica.NESSUNA
	return hover if hover in c else (c[0] if _a_tiro_di_lama() == null else BattagliaTattica.NESSUNA)


func _gia_visto(c: Vector2i) -> bool: return _z().corpi[c].any(func(id: int) -> bool: return _visti.has(id))


func _colpisci(x: UnitaCarte) -> void:
	var c := _da_finire()
	if c != BattagliaTattica.NESSUNA and (x == null or x.cell != hover): await _agisci({type = "finish", unit = selected, to = c})
	else: super(x)


func _spiega_taglio() -> void:
	if _da_finire() == BattagliaTattica.NESSUNA: super(); return
	_ag().ui_hover(); info.visible = true; info.text = "COLTELLATA AL CADAVERE: %d azione, non fa rumore. Per essere sicuri che sia morto" % Coltello.COSTO


# --- eventi

func _gesto(a: Dictionary) -> void: if a.type not in ["aim", "charge", "finish"]: super(a)   # si muovono insieme agli eventi


func _play(events: Array[Dictionary]) -> void:
	var g := game; var i := 0; events = _insieme(events)
	for e in events: if e.type == "trail" and not terreno.cose.has(["fuoco", e.to]): _aspettano[e.to] = true
	while i < events.size() and events[i].type != "charge": i += 1
	if i >= events.size(): await super(events)
	else:
		var prima: Array[Dictionary] = []; var poi: Array[Dictionary] = []; prima.assign(events.slice(0, i)); poi.assign(events.slice(i))
		if i > 0: await super(prima)
		if g == game: await _carica(poi)
	if g == game and not _aspettano.is_empty(): _aspettano.clear(); _terreno()


## Vetrina e assi cedono quando il carrello ci arriva contro, non dopo.
func _insieme(events: Array[Dictionary]) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for e in events:
		if not out.is_empty() and out[-1].type == "crash" and e.type in ["smash", "broken"] and not out[-1].has("rompe"): out[-1] = out[-1].duplicate(); out[-1].rompe = e
		else: out.append(e)
	return out


## Il fuoco che le regole hanno gia messo, ma dove lui sul tavolo non e ancora passato.
func _altre_cose(v: Dictionary) -> void:
	super(v); for c in _aspettano: v.erase(["fuoco", c])
	for id in _code: for e: Dictionary in _code[id]: if e.type == "trail": v.erase(["fuoco", e.to])


func _dei_morti(e: Dictionary, seen: bool) -> void:
	match e.type:
		"lines_up": await _prende_la_mira(e)
		"run_over": _investe(e, Vector3(e.to.x - e.from.x, 0, e.to.y - e.from.y).normalized()); await _aspetta(0.8); await _in_piedi_tutti()
		"crash": await _schianto(e)
		"grab": await _alle_gambe(e)
		"finish": await _controlla(e)
		"gets_up": await _si_alza(e, seen)
		"trail": await _lascia_il_fuoco(e)
		_: await super(e, seen)


# --- il carrellista

func _prende_la_mira(e: Dictionary) -> void:
	var z := pieces[e.unit] as PedinaRazza; z.punta(e.dir)
	if not z.visible:   # al buio si sente e basta
		_suona("morti_gratta", z.position, -7.0); if not _detto("carrello_al_buio"): _avvisa("Da qualche parte, al buio, un carrello raschia il pavimento")
		await _aspetta(0.4); return
	razze.corsie({e.unit: [e.cells, e.dir]}); rig.look((z.position + Mappa.at(e.cells[mini(3, e.cells.size() - 1)])) / 2); _suona("morti_gratta", z.position, 1.0); _pop(z.position, "PRENDE LA MIRA", MARCIO)
	if not _detto("carrello_spiegato"): _avvisa("Il Carrellista al prossimo turno parte: levatevi dalla corsia, e lasciatelo schiantare")
	await _aspetta(1.0)


## Tutta la rincorsa in un colpo solo: lui non si ferma, e chi sta in mezzo vola via mentre passa.
func _carica(ev: Array[Dictionary]) -> void:
	var g := game; var via := ev[0]; var z := pieces[via.unit] as PedinaRazza; var dir := Vector3(via.dir.x, 0, via.dir.y); var chi := {via.unit: true}
	for e in ev: if e.type == "run_over": chi[e.target] = true
	for id: int in chi: _code[id] = []   # finche corre, _allinea li lascia dove sono
	razze.via(via.unit); set(&"_autore", via.unit); _suona("morti_carica", z.position, 2.0 if z.visible else -6.0)
	if z.visible: rig.look(z.position + dir * minf(4.0, via.cells.size()) * 0.5); _pop(z.position, "CARICA", MARCIO)
	var fatti := []; var strada := 0; var fermo := true; var dopo: Array[Dictionary] = []; var subito := false; var travolti := 0; var fine := 0
	for i in ev.size(): if ev[i].type in ["run_over", "crash"] or ev[i].get("corsa", false): fine = i
	for e in ev.slice(1, fine + 1) + [{type = ""}]:
		if e.type == "step" and e.get("corsa", false): strada += 1; subito = false; continue
		if e.type == "run_over": fatti.append([strada + 0.10, _investe.bind(e, dir)]); subito = false; travolti += 1; continue
		if e.type in ["spotted", "lost"]:
			if e.type == "spotted" or e.unit != via.unit or travolti == 0: fatti.append([float(strada), _compare.bind(e)])   # dopo che ha investito qualcuno lo guardano tutti
			continue
		if e.type in DOPO and not subito: dopo.append(e); continue
		if strada > 0 or not fatti.is_empty():
			if z.visible or fatti.any(func(f: Array) -> bool: return f[1].get_method() == &"_compare"): _guarda_la_corsa(z, dir, strada)
			await z.corri(strada, via.dir, fatti, fermo); strada = 0; fatti = []; fermo = false
			if g != game: return
		if e.type == "": break
		if e.type == "crash": await _schianto(e); fermo = true
		else: subito = true; fermo = true; await super._play([e] as Array[Dictionary])
		if g != game: return
	_fog(); if travolti > 0: await _aspetta(0.5)
	if g == game: await _in_piedi_tutti()
	if g != game: return
	for id: int in chi: if id != via.unit and pieces[id].hp > 0 and not pieces[id] is PedinaZombie: pieces[id].face((battle.get_unit(id) as UnitaCarte).verso)
	dopo.append_array(ev.slice(fine + 1)); await super._play(dopo)
	if g != game: return
	for id: int in chi: _code.erase(id)
	_allinea()


## La camera gli va dietro, senza strappi.
func _guarda_la_corsa(z: PedinaRazza, dir: Vector3, caselle: int) -> void:
	var g := game; var a := z.position + dir * caselle
	await _aspetta(0.18)
	if g == game: rig.look(a)


func _compare(e: Dictionary) -> void:
	if viewer not in e.seen_by: return
	pieces[e.unit].visible = e.type == "spotted"
	if e.type == "spotted": _pop(pieces[e.unit].position, "!", GIALLO); _ringhia(e.unit)


## Il carrello gli arriva addosso: vola davvero da dov'era a dove finisce, e se e vivo poi si rialza.
func _investe(e: Dictionary, dir: Vector3) -> void:
	var t := pieces[e.target]; var da := Mappa.at(e.from); var a := Mappa.at(e.to); var muore: bool = t.hp > 0 and t.hp <= e.damage; t.cell = e.to; set(&"_autore", e.unit)
	_suona("morti_travolge", da, 3.0 if t.visible else -6.0)
	if not t.visible: t.position = a; t.hp -= e.damage; if muore: t._muore("carrello", dir, [] as Array[AABB])
	if not t.visible: return
	rig.scossa(0.6); effetti.polvere(da, 1.1); if effetti.danni != null: razze.spesa(effetti.danni.rottami, da - dir * 0.3, dir, 2)
	if e.damage > 0: sangue.colpo(da + Vector3(0, 0.75, 0), dir, "pesante", 1.0, e.damage / 3.0, true, _chi_vede(e.target))
	t.position = a; var ingombri := sangue.ingombri(a)
	if muore:
		var m := _momento(e.target) if not decisivo.attivo else 0; _momenti[e.target] = 0; _botta[e.target] = ["carrello", dir]
		if m > 0: _apri_decisivo(e.target, e.unit, m); decisivo.colpo()
		_abbatti(e.target)
	else: t.a_terra.connect(func(dove: Vector3) -> void: _ag().suona("caduta", dove, rig.goal); effetti.polvere(dove, 1.0), CONNECT_ONE_SHOT); t._muore("carrello", dir, ingombri); _si_rimette(t)
	if t.corpo != null and t.corpo.morto: t.corpo.arriva_da(da - a, VOLO); t._corpo_fa(0.0); t.ossa.notification(Skeleton3D.NOTIFICATION_UPDATE_SKELETON)   # le ossa subito: da un tween arriverebbero un fotogramma dopo la posizione
	t.hp -= e.damage; scudi[e.target] -= e.absorbed; _parato = e.absorbed; _pop(da, "-%d" % e.damage, ROSSO); _parato = 0; _pop(da + Vector3(0, 0.45, 0), "TRAVOLTO", ROSSO)
	if t.hp > 0: _parla("grave" if t.hp <= 1 else "ferito", e.target)


func _si_rimette(t: Pedina) -> void:
	var g := game; var id := t.unit_id; _volano[id] = true; await _aspetta(VOLO + 0.55)
	if g != game: return
	if t.hp <= 0 or t.posa != "morto": _volano.erase(id); return
	t.ring.visible = true
	if t is PedinaZombie: (t as PedinaZombie).rialzati(null)
	else: t.rest(map.board)
	await _aspetta(0.45)
	if g == game: _volano.erase(id)


func _in_piedi_tutti() -> void:
	var g := game
	while g == game and not _volano.is_empty(): await get_tree().process_frame


func _schianto(e: Dictionary) -> void:
	var z := pieces[e.unit] as PedinaRazza; var dir := Vector3(e.dir.x, 0, e.dir.y); var muso := Mappa.at(e.to) + dir * 0.55; z.sbatte(); if e.has("rompe"): super._play([e.rompe] as Array[Dictionary])
	_suona("morti_schianto", muso, 3.0 if z.visible else -5.0)
	if not z.visible: _pop(Mappa.at(e.to), "SCHIANTO", Color(0.85, 0.88, 0.9)); await _aspetta(0.4); return
	rig.scossa(0.75); effetti.polvere(muso, 1.4); if e.contro in ["muro", "assi"]: effetti.impatto(muso + Vector3(0, 0.55, 0), dir, "metallo")
	if effetti.danni != null: razze.spesa(effetti.danni.rottami, muso, dir)
	_pop(z.position, "STORDITO", GIALLO); if not _detto("carrello_stordito"): _avvisa("Si è schiantato: perde un turno, e adesso è facile da colpire")
	await _aspetta(0.6)


# --- il finto morto

func _alle_gambe(e: Dictionary) -> void:
	var g := game; var z := pieces[e.unit] as PedinaRazza; var t := pieces[e.target]; var c := pieces[e.da]; _visti.erase(e.da); set(&"_autore", e.unit)
	z.cell = e.to; z.position = Mappa.at(e.to); c.visible = false; z.visible = true; rig.look((z.position + t.position) / 2); t.face((e.corpo if e.corpo != t.cell else e.to) - t.cell)
	z.prende_le_gambe(c, t.position); _suona("morti_presa", z.position, 2.0); await _aspetta(PedinaRazza.PRESA)
	if g != game: return
	var dir := (t.position - Mappa.at(e.to)).normalized(); _suona("morso", t.position, 1.0); rig.scossa(0.35); if e.damage > 0: sangue.colpo(t.position + Vector3(0, 0.28, 0), dir, "leggera", 1.0, e.damage / 3.0, true, _chi_vede(e.target))
	_prende(e, dir); _pop(t.position + Vector3(0, 0.45, 0), "PRESO PER LE GAMBE", MARCIO)
	if not _detto("finto_spiegato"): _avvisa("Faceva finta! Prima di frugare guardate se respira, o una coltellata (K) per essere sicuri")
	await _aspetta(0.9)
	if g == game and t.hp > 0: t.rest(map.board)


func _controlla(e: Dictionary) -> void:
	var g := game; var a := pieces[e.unit]; var d := Mappa.at(e.to); var c := pieces[e.corpo]; if e.to != a.cell: a.face(e.to - a.cell)
	rig.look((a.position + d) / 2); RazzeVista.pugnala(a); await _aspetta(RazzeVista.COLPO - 0.10); _ag().armi.coltello(d, rig.goal); await _aspetta(0.10)
	if g != game: return
	sangue.colpo(d + Vector3(0, 0.16, 0), Vector3.ZERO, "leggera", 0.6, 0.25, true, _chi_vede(e.corpo))
	if not e.finto: _pop(d, "MORTO DAVVERO", OSSA)
	else: (c as PedinaRazza).scoperto(); _suona("fine", d, 0.0); rig.scossa(0.25); _pop(d, "FINGEVA", MARCIO); _avvisa("Faceva finta. Addosso ha la roba di chi c'è cascato prima di voi")
	await _aspetta(0.7)
	if g == game: a.rest(map.board)


## Comincia un'altra orda e qualcuno si tira su. Se nessuno guarda, il cadavere sembra ancora li finche non ci si torna.
func _si_alza(e: Dictionary, seen: bool) -> void:
	var z := pieces[e.unit] as PedinaRazza; var c := pieces[e.da]; z.cell = e.to; z.position = c.position if seen else Mappa.at(e.to)
	if not seen:
		if _visti.has(e.da): _spariti[e.da] = c.cell
		return
	_visti.erase(e.da); c.visible = false; z.visible = true; z.rialzati(c); smembra.copia(c, z); rig.look(z.position); _suona("ringhio", z.position, 2.0); _pop(z.position, "NON ERA MORTO", MARCIO)
	if not z.position.is_equal_approx(Mappa.at(e.to)): z.create_tween().tween_property(z, "position", Mappa.at(e.to), 0.6)
	await _aspetta(0.9)


func _corpi() -> void:
	super()
	if _br() == null: return
	for id: int in _spariti.keys():
		pieces[id].visible = not _br()._vede(viewer, _spariti[id])
		if not pieces[id].visible: _pop(Mappa.at(_spariti[id]), "NON C'È PIÙ", MARCIO); _visti.erase(id); _spariti.erase(id)
	for p in pieces: if p is PedinaRazza and p.razza == Zombie.Tipo.FINTO: (p as PedinaRazza).finge = p.visible and _z().zombie(p.unit_id).finge


# --- il bruciato

func _lascia_il_fuoco(e: Dictionary) -> void:
	var d := Mappa.at(e.to); _aspettano.erase(e.to); if not _br()._vede(viewer, e.to): return
	razze.bruciatura(e.to); _terreno(); if _orologio - _vampa > 0.22: _vampa = _orologio; _suona("morti_vampa", d, -3.0)
	if not e.has("preso"): return
	_pop(pieces[e.preso].position + Vector3(0, 0.45, 0), "IL PAVIMENTO BRUCIA", BRACE); if not _detto("fuoco_spiegato"): _avvisa("Dove morde il Bruciato prende fuoco il pavimento: toglietevi di lì")
	await _aspetta(0.5)


## Si consuma da solo: niente sangue.
func _sanguina(e: Dictionary) -> void: if e.get("causa", "") != "brace": super(e)
func _causa(e: Dictionary) -> String: return "SI CONSUMA -%d" % (e.damage + e.absorbed) if e.get("causa", "") == "brace" else super(e)


# --- voci e rumori

func _piedi(p: Pedina) -> String: return "morti_ruote_%d" % randi_range(1, PASSI_RUOTE) if p is PedinaRazza and p.razza == Zombie.Tipo.CARRELLISTA else super(p)


func _lamento_di(p: Pedina) -> String:
	if not p is PedinaRazza: return super(p)
	match (p as PedinaRazza).razza:
		Zombie.Tipo.CARRELLISTA: return "morti_gratta" if (p as PedinaRazza).umore == PedinaRazza.Umore.MIRA else "lamento"
		Zombie.Tipo.BRUCIATO: return "morti_brace"
	return super(p)


## Chi finge guarda chi gli passa vicino, e ogni tanto gli scappa un respiro.
func _process(dt: float) -> void:
	super(dt)
	if battle == null or cover.visible or battle.is_over: return
	_fiato -= dt; if _fiato > 0.0: return
	_fiato = randf_range(5.0, 9.0); var chi := pieces.filter(func(p: Pedina) -> bool: return p is PedinaRazza and (p as PedinaRazza).finge)
	for p: PedinaRazza in chi:
		var m := INF; p.cerca = Vector3.INF
		for u in battle.living(0): var q := pieces[u.id].position; if q.distance_to(p.position) < minf(m, 7.0): m = q.distance_to(p.position); p.cerca = q
	if not chi.is_empty(): _suona("morti_fiato", (chi.pick_random() as Pedina).position, -5.0)


# --- cosa si legge

## Ad azione finita ognuno sta come dicono le regole, e le corsie sono quelle vere.
func _allinea() -> void:
	super()
	if _br() == null: return
	var quali := {}
	for p in pieces:
		if not p is PedinaRazza or p.hp <= 0 or _code.has(p.unit_id): continue
		var z := _z().zombie(p.unit_id); (p as PedinaRazza).stato(z)
		if p.visible and z.carica != Vector2i.ZERO: quali[p.unit_id] = [_br().corsia_di(z), z.carica]
	razze.corsie(quali)


func _effetti(u: UnitaCarte, prima := "") -> String:
	var t := super(u, prima); var z := u as UnitaZombie
	if z == null: return t
	if z.stordito: t += prima + "STORDITO"
	elif z.carica != Vector2i.ZERO: t += prima + "STA PER PARTIRE"
	return t


func _dice_corpo(c: Vector2i, n: int) -> String: return super(c, n) if not _z().corpi[c].all(func(id: int) -> bool: return _br().certi.has(id)) else "MORTO DAVVERO"


func _dice_posto(c: Vector2i) -> String: return super(c) + (". Prima, col coltello (K), si controlla che sia morto" if c == _da_finire() and not _z().casse.get(c, false) else "")


func _refresh() -> void:
	super()
	if _br() == null: return
	if _da_finire() != BattagliaTattica.NESSUNA: taglio.visible = not cover.visible; taglio.queue_redraw()
	if not _pronto() or in_uso >= 0 or sopprime or fase != Fase.NIENTE or passa or _foe(hover) != null or not razze.in_corsia(hover): return
	info.visible = true; info.text = "CORSIA DEL CARRELLO: al prossimo turno passa di qui. %d danni, e vi sbatte via" % Bestiario.TRAVOLTO


func _draw_over() -> void:
	super()
	if _br() == null or cover.visible or decisivo.attivo or apertura.attiva: return
	for id: int in _spariti: _rombo(_su(Mappa.at(_spariti[id]) + Vector3(0, 0.45, 0)), Color(OSSA, 0.7))
