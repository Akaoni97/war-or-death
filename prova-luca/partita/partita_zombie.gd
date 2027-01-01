extends "res://partita/partita_soccorso.gd"
## SOPRAVVIVENZA ZOMBIE (Luca, 24/12/2026): la schermata. Regole: carte/battaglia_zombie.gd, numeri: carte/zombie.gd, morti: operatori/pedina_zombie.gd.
## Comandi, mappa ed effetti sono quelli del DeathMatch; qui solo cio che cambia. Non c'e sorteggio, non c'e avversario da scegliere,
## e le vittorie non sbloccano mosse: quelle si guadagnano in DeathMatch.

const MARCIO := Color(0.80, 0.52, 1.0)       # tutto cio che riguarda i morti: viola (Luca, 25/12/2026)
const OTTONE := Color(1.0, 0.80, 0.36)       # i colpi
const VIA := Color(0.35, 1.0, 0.55)          # l'uscita
const OSSA := Color(0.80, 0.78, 0.70)
const EVENTI := ["give", "found_item", "bite", "lunge", "wrest", "scream", "horde", "rises", "exit", "escaped", "calma",
	"smash", "clear", "climb", "swap", "spenta", "wound", "para", "fever", "bandage",   # li mostra partita_superstiti.gd
	"vomit", "hook", "push", "burst", "crawls", "risen", "boss",                          # li mostra partita_orda.gd
	"wave", "cleared", "crate", "gadget", "turret", "turret_out", "alarm_out",            # li mostra partita_ondate.gd
	"lines_up", "charge", "run_over", "crash", "grab", "finish", "gets_up", "trail",        # li mostra partita_razze.gd
	"hatch", "lash", "spores", "cough",                                                    # li mostra partita_infezione.gd
	"difesa", "colpo_difesa", "difesa_giu", "trappola", "generatore", "generatore_giu", "rottami",
	"sbloccata", "progetto", "usa_difesa", "crollo", "fiammata", "bomba", "riparate", "scorte_finite"]   # li mostra partita_difendi.gd (Difendi o Muori)
const SENZA_FINE := 99        # la pistola delle orde non finisce mai i colpi
const A_PIEDI := ["step", "spotted", "lost", "noise", "trail"]      # una mossa fatta solo di questi si vede insieme alle altre
const ROBA := ["", "colpi", "bende", "un kit medico", "una carta", "una stecca", "qualcosa da mettersi", "un'arma"]
var fruga_btn := Button.new()  # c'e solo quando serve
var passa := false             # sceglie a chi passare i colpi
var regole := FoglioRegole.new()
var conti := {}                # per il riepilogo: orde, frugati
var salvi_vita := {}           # chi e uscito, e con quanta vita
var _materiali := {}
var _modelli: Array = []       # tenuti in memoria: il primo corridore non deve far scattare il gioco
var _visti := {}               # morti caduti sotto gli occhi della squadra
var _code := {}                # zombie in cammino -> eventi ancora da mostrare
var _orologio := 0.0
var _sguardo := -9.0
var _lamento := 3.0
var _ultimo_passo := -9.0; var _ultimo_ringhio := -9.0
var notte: NotteZombie
var _porta: Node3D             # i segni dell'uscita
var _segnato := -1             # di chi e il segnaposto che si sta disegnando


func _init() -> void:
	modo = "Sopravvivenza zombie"; map.free(); map = MappaSupermercatoZombie.new()


func _z() -> BattagliaZombie: return battle as BattagliaZombie
func _soldato_nuovo() -> Pedina: return Pedina.new()   # partita_superstiti.gd
func _nome(u: Unit) -> String: return (u as UnitaZombie).nome() if u is UnitaZombie else NAMES[u.role]


func start(_vs_cpu: bool) -> void:
	passa = false; regole.visible = false; _visti.clear(); _code.clear(); salvi_vita.clear(); conti = {orde = 0, frugati = 0}
	if _porta != null: _porta.queue_free(); _porta = null
	var g := game + 1; var prima := Sorteggio.attivo; Sorteggio.attivo = false; super(true); Sorteggio.attivo = prima
	busy = true
	for p in pieces: p.queue_free()
	pieces.clear(); scudi.clear(); _materiali.clear(); map.board = map.tavola(tavola_pulita) if map.has_method("tavola") else TavolaZombie.nuova(tavola_pulita, []); var seme := _online_seme()
	_notte(seme); Inizio.corto(_b()); _dai_ferri(); _b().sbloccate[0] = {guardia = true, soppressione = true}
	if _modelli.is_empty(): for m in PedinaZombie.MODELLI.values(): _modelli.append(load("res://operatori/modelli/%s_m.res" % m))
	var mat := map.make_material(Mappa.BLUE, 0.16)
	for u in battle.living(0): var p := _soldato_nuovo(); add_child(p); p.setup(u, mat, Mappa.BLUE); p.rest(map.board); p.hp = u.hp; pieces.append(p); scudi.append((u as UnitaCarte).scudo)
	_nuovi()
	for c in _z().posti:
		if not segni.has(c): _segna(c); segni[c].scale = Vector3.ONE * 0.5
		segni[c].visible = true
	busy = false; selected = -1; _show_side(true); _allinea(); _select_next(); _avvisa(_saluto()); _presenta()
	if _online(): await _online_replay_registro()
	if in_due and g == game: _tocca_a()


func _saluto() -> String: return "Resistete %d round. Meno fate rumore, meglio è" % Zombie.ROUND_USCITA


func _notte(seme: int) -> void: battle = BattagliaZombie.crea(map, map.board, seme, squadre[0]); cpu = CpuZombie.new(seme)   # partita_orda.gd


## Le regole hanno messo in campo altri morti: qui nascono i loro pezzi, nascosti finche qualcuno non li vede.
## Chi entra puo essere gia stato colpito nella stessa azione (la torretta spara subito): nasce con la vita di prima, e la perde quando si vede il colpo.
func _nuovi(ev: Array[Dictionary] = []) -> void:
	for i in range(pieces.size(), battle.units.size()):
		var u := _z().zombie(i); var p := _pezzo(u); p.hp = u.hp; p.visible = false; pieces.append(p); scudi.append(0)
		for e in ev: if e.has("damage") and (e.get("target", -1) == i or (e.type == "hurt" and e.unit == i)): p.hp += e.damage


func _pezzo(u: UnitaZombie) -> PedinaZombie:
	var chiave := 99 if u.era >= 0 else int(u.tipo)
	if not _materiali.has(chiave): _materiali[chiave] = PedinaZombie.materiale(map, Color(0.50, 0.05, 0.03) if u.era >= 0 else PedinaZombie.OCCHI[u.tipo], u.era >= 0)
	var p := PedinaZombie.new(); add_child(p); p.setup(u, _materiali[chiave], MARCIO); return p


func _applica(a: Dictionary) -> Array[Dictionary]:
	while cronaca.soldati.size() < battle.units.size() + 24: cronaca.soldati.append(Cronaca.VOCI.duplicate())
	var ev := super(a); _nuovi(ev)
	for e in ev:
		if e.type == "horde": conti.orde += 1
		elif e.type in ["search", "loot"]: conti.frugati += 1
		elif e.type == "escaped": salvi_vita[e.unit] = e.vita
	return ev


# --- comandi

func _annulla() -> void: super(); passa = false


func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and not ev.echo and not cover.visible:
		if ev.keycode == KEY_ESCAPE and passa: passa = false; _refresh(); return
		if ev.keycode == KEY_C: _fruga_qui(); return
	super(ev)


## Cosa manca per aprirlo: se si e gia li e non si apre, si dice perche.
func _come_si_fruga(c: Vector2i) -> String:
	var u := _scelto(); var sopra := _z()._scaffale(c); var d := (u.cell - c).abs()
	if _z()._is_occupied(c) and c != u.cell: return "C'è qualcuno sopra: prima deve spostarsi"
	if maxi(d.x, d.y) > (0 if sopra else 1): return "Mettiti qui per frugare" if sopra else "Vai accanto per frugare"
	if u.ap < 1: return "Non ha più azioni: al prossimo turno"
	return "È in ginocchio col kit: prima si rialza" if _z().in_soccorso(u) else "C'è un muro in mezzo: si apre da un altro lato"


## Il posto dove frugare da qui: prima quello sotto il mouse, poi il primo.
func _da_frugare() -> Vector2i:
	if _z() == null or not _my_turn() or _scelto() == null: return BattagliaTattica.NESSUNA
	var qui: Array = _z().casse_vicine(_scelto()) + _z().frugabili(_scelto())
	return BattagliaTattica.NESSUNA if qui.is_empty() else (hover if hover in qui else qui[0])


func _fruga_qui() -> void:
	if _tenuto(): _annulla(); in_uso = -1; sopprime = false; _ag().ui_click(); await _act({type = "wrest", unit = selected}); return   # con un morto attaccato non si fruga: prima ci si libera
	var c := _da_frugare()
	if c == BattagliaTattica.NESSUNA: return
	_annulla(); in_uso = -1; sopprime = false; _ag().ui_click()
	await _act({type = "search" if c in _z().casse_vicine(_scelto()) else "loot", unit = selected, to = c})


func _passabili() -> Array[Unit]: return _z().passabili(_scelto()) if _z() != null and _my_turn() and _scelto() != null else [] as Array[Unit]


func _click(c: Vector2i) -> void:
	if not passa or not _my_turn(): await super(c); return
	passa = false
	for x in _passabili(): if x.cell == c: await _act({type = "give", unit = selected, target = x.id}); return
	_refresh()


## Una benda si mette anche a un compagno accanto, cliccandolo.
func _azione(c: Vector2i) -> Dictionary:
	if _z() != null and _my_turn() and selected >= 0:
		for x in _z().fasciabili(_scelto()): if x.cell == c and x.id != selected: return {type = "bandage", unit = selected, target = x.id}
	return super(c)


func _puo_tasto(i: int) -> bool:
	if i != 2: return super(i)
	return _z() != null and _my_turn() and _scelto() != null and not _z().fasciabili(_scelto()).is_empty()


func _tasto(i: int) -> void:
	if i != 2: await super(i); return
	if not _puo_tasto(2): return
	var chi := _z().fasciabili(_scelto()); _annulla(); in_uso = -1; sopprime = false; _ag().ui_click()
	await _act({type = "bandage", unit = selected, target = selected if _scelto() in chi else chi[0].id})


func _gesto(a: Dictionary) -> void:
	match a.type:
		"bandage":
			var p := pieces[a.unit]
			if a.get("target", a.unit) == a.unit: p.fruga()
			else: p.face(pieces[a.target].cell - p.cell); p.soccorre()
		"give": pieces[a.unit].face(pieces[a.target].cell - pieces[a.unit].cell); pieces[a.target].face(pieces[a.unit].cell - pieces[a.target].cell); pieces[a.unit].fruga()
		"search", "loot":
			if a.to != pieces[a.unit].cell: pieces[a.unit].face(a.to - pieces[a.unit].cell)
			pieces[a.unit].fruga()
		_: super(a)


# --- il tasto della reazione qui passa i colpi: nessun morto spara

func _puo_reagire() -> bool: return not _passabili().is_empty()


func _apri_reazione() -> void:
	var chi := _passabili()
	if chi.is_empty(): return
	var era := passa; _annulla(); in_uso = -1; sopprime = false; _ag().ui_click()
	if chi.size() == 1: await _act({type = "give", unit = selected, target = chi[0].id}); return
	passa = not era; _refresh()


func _disegna_reagisci() -> void: _targa(reagisci, "PASSA", "F", OTTONE, passa)
func _spiega_reagisci() -> void: _ag().ui_hover(); info.visible = true; info.text = "PASSA COLPI: 1 azione. %d colpi al compagno accanto" % Zombie.COLPI_PASSATI
func _disegna_fruga() -> void: _targa(fruga_btn, "LIBERATI" if _tenuto() else "FRUGA", "C", ROSSO if _tenuto() else MARCIO, false)


func _spiega_fruga() -> void:
	if _tenuto(): _ag().ui_hover(); info.visible = true; info.text = "LIBERATI: 1 azione, riesce sempre. Finché un morto vi tiene fate %d caselle in meno e non correte" % Presa.FRENO; return
	var c := _da_frugare()
	if c != BattagliaTattica.NESSUNA: _ag().ui_hover(); info.visible = true; info.text = _dice_posto(c)


func _disegna_tasto(i: int) -> void:
	if i == 2: _targa(tasti[2], "BENDA" + (" x%d" % _z().bende.get(selected, 0) if _z() != null and selected >= 0 else ""), "B", VERDE, false)
	else: super(i)


func _spiega_tasto(i: int) -> void:
	if i != 2: super(i); return
	_ag().ui_hover(); info.visible = true; info.text = "BENDA: 1 azione e una benda. Chiude la ferita tua o del compagno accanto. Un morso non smette di sanguinare da solo"


# --- il turno dei morti: camminano tutti insieme, i morsi si vedono uno alla volta

func _chiude_giro() -> void:
	if not _posso_chiudere(): return
	_annulla(); _scelta_aperta = false; in_uso = -1; sopprime = false; _ag().suona("fine_turno"); _suona("lamento", Vector3.INF, -7.0)
	selected = -1; busy = true; var g := game; var ev := _applica({type = "end_turn"}); _refresh(); await _play(ev)
	while g == game and not battle.is_over and battle.current_team == 1:
		var a := cpu.choose(battle); var id: int = a.get("unit", -1)
		if a.type != "move": await _tutti_fermi()
		if g != game: return
		ev = _applica(a)
		if ev.is_empty():
			if id < 0: break
			_z().zombie(id).fermo = true; continue
		if a.type == "move" and ev.all(func(e: Dictionary) -> bool: return e.type in A_PIEDI):
			if _code.has(id): _code[id].append_array(ev)
			else: _code[id] = ev.duplicate(); _cammina(id)
			if pieces[id].visible: await _aspetta(0.09)
			continue
		await _tutti_fermi()
		if g != game: return
		_gesto(a); await _play(ev)
	if g != game: return
	await _tutti_fermi()
	if g != game: return
	await _play([] as Array[Dictionary]); busy = false
	if battle.is_over: _finish()
	else: _select_next(); _refresh()


## Le stesse mosse di _chiude_giro, senza guardarle: per chi rientra online.
func _chiude_in_fretta(a := {type = "end_turn"}) -> void:
	_applica(a)
	while not battle.is_over and battle.current_team == 1:
		var x := cpu.choose(battle)
		if _applica(x).is_empty():
			if x.get("unit", -1) < 0: break
			_z().zombie(x.unit).fermo = true


## Online i morti non passano dalla rete: stesso seme e stesse mosse dei giocatori, e i due computer li muovono uguali.
func _prepara_da_se() -> bool: return true
func _online_azioni() -> Array: return super() + ["give", "swap", "finish", "gadget", "potere", "scarta", "wrest"]
func _online_liberi() -> Array: return ["pronti"]
func _online_sincronizza_pedine() -> void: super(); await _play([] as Array[Dictionary])   # finestre, corpi e armi: quello che c'e adesso
func _online_hash() -> int: return [super(), battle._rng.state, battle.units.size(), _z().presa if _z() != null else {}].hash()


func _crea_bot() -> Cpu: return CpuCompagno.new()


func _tutti_fermi() -> void:
	var g := game
	while g == game and not _code.is_empty(): await get_tree().process_frame


func _cammina(id: int) -> void:
	var g := game; var p := pieces[id]
	while not _code[id].is_empty():
		var e: Dictionary = _code[id].pop_front()
		match e.type:
			"step":
				if p.visible: _guarda(Mappa.at(e.to)); _passo_morto(p as PedinaZombie)
				if p.visible: await p.step(e.to, true)
				else: p.step(e.to, false)
			"spotted": if viewer in e.seen_by: pieces[e.unit].visible = true; _pop(pieces[e.unit].position, "!", GIALLO); _ringhia(e.unit); _verso_di(e.unit)
			"lost": if viewer in e.seen_by: pieces[e.unit].visible = false
			"noise": if viewer in e.seen_by: _pop(Mappa.at(e.cell), "RUMORE", Color(0.85, 0.88, 0.9))
			"trail": _lascia_il_fuoco(e)
		if g != game: return
	_code.erase(id); p.rest(map.board)


## La vista segue chi si muove, ma non salta da uno all'altro.
func _guarda(d: Vector3) -> void: if _orologio - _sguardo > 1.1: _sguardo = _orologio; rig.look(d)


# --- eventi

func _play(events: Array[Dictionary]) -> void:
	var g := game; var fila: Array[Dictionary] = []
	for e in events:
		if e.type not in EVENTI: fila.append(e); continue
		if not fila.is_empty(): await super(fila); fila = []
		if g != game: return
		await _dei_morti(e, viewer in e.seen_by)
		if g != game: return
	await super(fila)
	if g == game: _allinea()


## Ad azione finita in scena c'e chi la squadra vede davvero, al suo posto.
func _allinea() -> void:
	var visti := battle.visible_enemies(viewer)
	for p in pieces:
		if not p is PedinaZombie or p.hp <= 0 or _code.has(p.unit_id): continue
		var u := battle.get_unit(p.unit_id); p.visible = u in visti
		if p.cell != u.cell: p.cell = u.cell; p.position = Mappa.at(u.cell)
	_corpi()


func _dei_morti(e: Dictionary, seen: bool) -> void:
	var g := game; var p := pieces[e.unit] if e.has("unit") else null
	match e.type:
		"give":
			_ag().suona("equipaggiamento", p.position, rig.goal); _pop(p.position, "-%d COLPI" % e.quanti, OSSA); _pop(pieces[e.target].position, "+%d COLPI" % e.quanti, OTTONE); await _aspetta(0.6)
		"found_item":
			if not seen: return
			match e.cosa:
				"colpi": _ag().suona("equipaggiamento", p.position, rig.goal); _pop(p.position, "+%d COLPI" % e.quanti, OTTONE)
				"benda": _ag().suona("carta", p.position, rig.goal); _pop(p.position, "+%d BEND%s" % [e.quanti, "A" if e.quanti == 1 else "E"], VERDE)
				_: _pop(p.position, "NIENTE", OSSA)
			await _aspetta(0.55)
		"bite": await _morso(e)
		"lunge": await _a_vuoto(e)
		"wrest":
			rig.look(p.position); _suona("mat_sacco", p.position, 2.0); effetti.polvere(p.position, 0.6); _pop(p.position, "LIBERO", VIA); await _aspetta(0.6)
		"scream":
			if p.visible: rig.look(p.position)
			(p as PedinaZombie).urla(); await _aspetta(PedinaZombie.URLO)
			if g != game: return
			_suona("zombie_urlo", p.position, 2.0); rig.scossa(0.35)
			if p.visible: effetti.onda(p.position + Vector3(0, 0.1, 0), PedinaZombie.OCCHI[Zombie.Tipo.URLATORE], 3.2, 0.8); _pop(p.position, "URLO", ROSSO)
			_avvisa("Un urlatore vi ha visti: sta chiamando gli altri"); await _aspetta(0.9)
		"horde":
			_suona("orda", Vector3.INF, 2.0); rig.scossa(0.6); _avvisa("ORDA: %d morti in arrivo, verso l'ultimo rumore" % e.quanti)
			if e.cell != BattagliaTattica.NESSUNA: rig.look(Mappa.at(e.cell)); effetti.onda(Mappa.at(e.cell), ROSSO, 3.0, 1.0)
			await _aspetta(1.4)
		"rises":
			var z := pieces[e.nuovo] as PedinaZombie; z.position = Mappa.at(e.to); z.visible = true; z.rialzati(p); smembra.copia(p, z); p.visible = false; rig.look(z.position)
			_suona("ringhio", z.position, 3.0); _pop(z.position, "SI RIALZA", ROSSO); _avvisa("%s non è più dei vostri" % NAMES[battle.get_unit(e.unit).role]); await _aspetta(1.3)
		"exit": _apri_porta(e.cells); _ag().suona("radio_statica"); _suona("mat_squarcio", Mappa.at(e.cells[1]), 0.0); rig.look(Mappa.at(e.cells[1])); _avvisa("USCITA APERTA: arrivateci vivi. Chi resta indietro è cena"); await _aspetta(1.8)
		"escaped":
			_ag().suona("rianima", p.position, rig.goal); _pop(p.position, "SALVO", VIA); effetti.aura(p.position, VIA); p.hp = 0; sangue.ferite.erase(e.unit); await _aspetta(0.5)
			if g == game: p.visible = false; _fog()


func _voce_morso(_e: Dictionary) -> String: return "morso"
func _lamento_di(_p: Pedina) -> String: return "lamento"


## I passi dei morti in vista: strisciano un piede. Tanti insieme si sentono come tanti, ma non tutti nello stesso istante.
func _passo_morto(p: PedinaZombie) -> void:
	if p.tipo == Zombie.Tipo.CORRIDORE: _ag().passo(p.position, rig.goal); return
	if _orologio - _ultimo_passo < 0.14: return
	_ultimo_passo = _orologio; _suona(_piedi(p), p.position)
func _piedi(_p: Pedina) -> String: return "passo"


## Quando uno di loro si accorge di voi, o voi di lui.
func _ringhia(id: int) -> void:
	if not pieces[id] is PedinaZombie or _orologio - _ultimo_ringhio < 0.7: return
	_ultimo_ringhio = _orologio; var l := _lamento_di(pieces[id]); _suona("ringhio" if l == "lamento" else l, pieces[id].position, -2.0)


## Che ferita ha aperto lo dice l'evento dopo ("wound").
func _morso(e: Dictionary) -> void:
	var g := game; var z := pieces[e.unit] as PedinaZombie; var t := pieces[e.target]; var u := battle.get_unit(e.target) as UnitaCarte; var dir := (t.position - z.position).normalized()
	z.visible = true; set(&"_autore", e.unit)   # chi ha preso chi: lo usano le voci
	if t.cell != z.cell: z.face(t.cell - z.cell)
	rig.look((z.position + t.position) / 2); z.morde(); await _aspetta(PedinaZombie.MORSO)
	if g != game: return
	_suona(_voce_morso(e), t.position, 2.0); _colpito_da(e.target, "leggera", dir, e.damage); rig.scossa(0.25); effetti.polvere(t.position, 0.5)
	if e.damage > 0: sangue.colpo(t.position + Vector3(0, 1.1, 0), dir, "leggera", 1.0, e.damage / 3.0, true, _chi_vede(e.target))
	if t.hp > 0 and t.hp <= e.damage: _muore_ora(e.target)
	t.hp -= e.damage; scudi[e.target] -= e.absorbed; _parato = e.absorbed; _pop(t.position, "-%d" % e.damage, ROSSO); _parato = 0
	if t.hp <= 0: _suona("pasto", t.position, -2.0)
	if t.hp > 0: _parla("grave" if t.hp <= 1 else "ferito", e.target)
	await _aspetta(0.45)
	if g == game and u.is_alive(): t.rest(map.board)


## Ci prova e non lo prende: resta li accanto, ed e il turno dopo che fa paura.
func _a_vuoto(e: Dictionary) -> void:
	var g := game; var z := pieces[e.unit] as PedinaZombie; var t := pieces[e.target]; var u := battle.get_unit(e.target) as UnitaCarte
	z.visible = true
	if t.cell != z.cell: z.face(t.cell - z.cell); t.face(z.cell - t.cell)
	rig.look((z.position + t.position) / 2); z.morde(); await _aspetta(PedinaZombie.MORSO)
	if g != game: return
	_pop(t.position, "SCHIVATO", OSSA); effetti.polvere(t.position, 0.4); await _aspetta(0.35)
	if g == game and u.is_alive(): t.rest(map.board)


## Chi e tenuto lo dice sopra la testa, finche dura.
func _dice_presa(u: UnitaCarte) -> String:
	var n: int = _z().presa.get(u.id, 0) if _z() != null and u.team == 0 and u.is_alive() else 0
	return "" if n < 1 else Lingua.t(("AFFERRATO %d/%d" if _z().afferrato(u) else "PRESA %d/%d") % [n, Presa.PIENA])


func _tenuto() -> bool: return _z() != null and _my_turn() and _scelto() != null and _scelto().ap > 0 and _z().afferrato(_scelto())


func _nuovo(e: Dictionary, seen: bool) -> void:
	match e.type:
		"alarm": _rumore = _b().soglia; barra.queue_redraw(); _suona("orda", Vector3.INF, -6.0); _avvisa(_dice_rumore()); await _aspetta(0.8)
		"loot":
			if not e.has("corpo"): await super(e, seen); return
			_suona("mat_sacco", Mappa.at(e.to), -2.0); await _aspetta(0.2); await _sparisce(e.corpo)
		_: await super(e, seen)


func _dice_rumore() -> String: return "TROPPO RUMORE: a fine turno arriva l'orda"


## Solo le casse militari hanno il coperchio. Nel resto si rovista.
func _apri_cassa(e: Dictionary) -> void:
	var g := game; var dove := Mappa.at(e.to)
	if e.posto in ["cassa", Ondate.CASSA]:
		await apertura.apri(dove, pieces[e.unit], _modello(e.to), false)
		if g == game and not _con_carta: apertura.chiudi()
		return
	rig.look(dove); _suona(["mat_scatola", "mat_lamiera", "mat_coperchio"][absi(e.to.x) % 3], dove, -4.0); await _aspetta(0.30)
	if g == game: _suona("mat_sacco", dove, -6.0); await _aspetta(0.35)


func _suona(nome: String, dove: Vector3, db := 0.0) -> void:
	if VersiMorti.e_un_verso(nome): nome = VersiMorti.scegli(nome)
	if nome.begins_with("mat_") and suoni != null: suoni.suona(nome, dove, db)
	else: _ag().suona(nome, dove, rig.goal if dove != Vector3.INF else Vector3.INF, db)


## Chi non si vede si sente lo stesso, piu lontano.
func _process(dt: float) -> void:
	super(dt); _orologio += dt
	if battle == null or cover.visible or battle.is_over: return
	if _rumore >= _b().soglia: barra.queue_redraw()
	_lamento -= dt
	if _lamento > 0: return
	_lamento = randf_range(3.5, 9.0); var vivi := pieces.filter(func(p: Pedina) -> bool: return p is PedinaZombie and p.hp > 0)
	if not vivi.is_empty(): var p: Pedina = vivi.pick_random(); var l := _lamento_di(p); _suona("rantolo" if l == "lamento" and p.visible and randf() < 0.45 else l, p.position, -5.0 if p.visible else -12.0)


# --- chi cade

## I morti cadono e basta: il rallentatore e per i nostri, e per chi era dei nostri.
func _momento(id: int) -> int: return super(id) if not pieces[id] is PedinaZombie or (pieces[id] as PedinaZombie).infetto else 0


func _apri_decisivo(id: int, spara: int, momento: int) -> void:
	var u := battle.get_unit(id); var a := pieces[spara] if spara >= 0 and pieces[spara].visible else null
	decisivo.apri(pieces[id], a, momento == 2, {titolo = "ERA L'ULTIMO" if momento == 2 else _nome(u).to_upper() + (" DI NUOVO A TERRA" if u is UnitaZombie else " A TERRA"), colore = ROSSO if u.team == 0 else MARCIO, sotto = _nome(u).to_upper() if momento == 2 else ""})


func _cade(id: int) -> void:
	if not pieces[id] is PedinaZombie or decisivo.attivo or _momenti.get(id, 0) > 0: await super(id); return
	_momenti.erase(id); _abbatti(id); pieces[id].hp = 0; await _aspetta(0.35)


func _abbatti(id: int) -> void:
	if pieces[id] is PedinaZombie and pieces[id].visible: _visti[id] = true; var l := _lamento_di(pieces[id]); _suona("fine" if l == "lamento" else l, pieces[id].position, -3.0); pieces[id].fig.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	super(id)


func _resta(id: int) -> bool: return pieces[id] is PedinaZombie or super(id)


## I cadaveri restano finche qualcuno non li fruga.
func _corpi() -> void:
	super()
	if _z() == null: return
	for c in _z().corpi: for id: int in _z().corpi[c]:
		if pieces[id].hp > 0: continue
		if not _visti.has(id) and _z()._vede(viewer, c): _visti[id] = true; pieces[id].steso(sangue.ingombri(pieces[id].position))
		pieces[id].visible = _visti.has(id)


func _sparisce(id: int) -> void:
	var p := pieces[id]; p.visible = true; _visti.erase(id)
	var tw := p.create_tween(); tw.tween_property(p, "position:y", p.position.y - 0.6, 0.5); await _aspetta(0.5)
	if is_instance_valid(p): p.visible = false


func _verso_di(id: int) -> void: var u := battle.get_unit(id) as UnitaCarte; if u != null and u.verso != Vector2i.ZERO: pieces[id].face(u.verso)


## I morti non parlano. (La voce degli operatori sta in audio/voci.gd.)
func _parla(evento: String, id: int, aspetta := 0.0) -> bool:
	var voci: Variant = _ag().get("voci") if _ag() != null else null
	if voci == null or id < 0 or pieces[id] is PedinaZombie or not pieces[id].visible or pieces[id].hp <= 0 or cover.visible: return false
	return voci.di(evento, id, pieces[id].ruolo, true, aspetta)


func _prima_ferita() -> void: pass   # lo dicono le regole all'inizio


# --- la notte

func _atmosfera() -> void:
	super()
	notte = NotteZombie.new(); add_child(notte); notte.prepara(map)


func _apri_porta(celle: Array) -> void:
	_porta = Node3D.new(); add_child(_porta); var verde := Pedina.glow(Color(0.10, 0.85, 0.35), 0.9)
	for c: Vector2i in celle:
		var t := TorusMesh.new(); t.inner_radius = 0.60; t.outer_radius = 0.68; t.rings = 4; t.ring_segments = 4
		var s := MeshInstance3D.new(); s.mesh = t; s.rotation.y = PI / 4; s.position = Mappa.at(c) + Vector3(0, 0.04, 0); s.material_override = verde; s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _porta.add_child(s)
	var l := OmniLight3D.new(); l.light_color = VIA; l.light_energy = 3.0; l.omni_range = 5.0; l.position = Mappa.at(celle[1]) + Vector3(0, 1.6, 0); _porta.add_child(l)
	var tw := l.create_tween().set_loops(); tw.tween_property(l, "light_energy", 1.4, 0.7); tw.tween_property(l, "light_energy", 3.0, 0.7)


# --- interfaccia

func _build_ui() -> void:
	super(); round_max = Zombie.ROUND_USCITA
	var r := _posto_tasto(5); r.position.y -= 124; _bottone(fruga_btn, r, _fruga_qui, _disegna_fruga, _spiega_fruga); fruga_btn.visible = false
	info.offset_top -= 30; info.offset_bottom -= 30   # sotto ci stanno colpi e bende
	regole.prepara(_tema_regole(), _regole()); regole.letto.connect(_letto); regole.visible = false; ui.add_child(regole); regole.visibility_changed.connect(func() -> void: ui.move_child(regole, -1); ui.move_child(cover, -1))   # sopra a tutto l'HUD, che si veste dopo


## Il foglio che si legge la prima volta (interfaccia/hud/foglio_regole.gd): la partita in tre passi, poi una casella per cosa.
func _tema_regole() -> String: return "zombie"
func _regole() -> Dictionary:
	return {titolo = "FINO AL MATTINO", sotto = "chi resta indietro è cena",
		passi = [["orda", "%d ROUND" % Zombie.ROUND_USCITA, "resistete fin lì"], ["porta", "SI APRE L'USCITA", "correte"], ["passa", "BASTA UNO", "che ne esca vivo"]],
		voci = [_v_colpi(), _v_fruga(), _v_rumore(), _v_morti(), _v_vetrine(), _v_ferite()]}


func _v_colpi() -> Array: return ["colpo", "COLPI", "", "Sono contati: %d a testa. Il resto si trova frugando." % Zombie.COLPI, OTTONE]
func _v_fruga() -> Array: return ["fruga", "FRUGATE", "C", "Dappertutto: colpi, bende, protezioni e armi.", VERDE]
func _v_rumore() -> Array: return ["rumore", "RUMORE", "", "Ogni sparo chiama i morti vicini e riempie l'allarme. Pieno: arriva l'orda. Il coltello è muto.", SIRENA]
func _v_morti() -> Array: return ["teschio", "I MORTI", "", "Sono viola e non tutti uguali: lo stemma accanto al nome dice chi è. Guardate bene i cadaveri: qualcuno respira.", MARCIO]
func _v_vetrine() -> Array: return ["vetro", "VETRINE", "Z X", "X le rompe, ancora X toglie le schegge, Z scavalca. Di fretta ci si taglia. E da lì entrano anche loro.", Color(0.62, 0.90, 0.96)]
func _v_ferite() -> Array: return ["morso", "FERITE", "", "Taglio: benda. Morso: benda, e il Medico o un kit entro %d turni. Poi sale la febbre e serve l'antidoto. Osso rotto: stecca. Chi cade per un morso si rialza dopo %d turni, contro di voi." % [Ferite.FEBBRE_DOPO, Zombie.RIALZA], ROSSO]


func _chiave_regole() -> String: return "foglio_zombie"   # chi le ha gia lette non le rivede
func _presenta() -> void:
	var cfg := ConfigFile.new(); cfg.load(file)
	if not cfg.get_value("partita", _chiave_regole(), false): regole.visible = true


func _letto() -> void:
	regole.visible = false; _ag().ui_click()
	var cfg := ConfigFile.new(); cfg.load(file); cfg.set_value("partita", _chiave_regole(), true); cfg.save(file)


func _testo_turno() -> Array:
	var t := super(); var n := Zombie.ROUND_USCITA + 1 - battle.round_number
	t[1] = "l'uscita è aperta" if not _z().uscita.is_empty() else ("uscita tra %d round" % n if n != 1 else "uscita al prossimo round"); return t


func _dati_turno() -> Dictionary:
	var d := super()
	if _z() != null: for i in d.coda.size(): if i in _z().salvi: d.coda[i].stato = "fatto"
	return d


func _disegna_barra() -> void:
	if battle == null: return
	var tot := _b().soglia; var piena := _rumore >= tot; var batte := 0.6 + 0.4 * sin(Time.get_ticks_msec() * 0.008); var q := float(_rumore) / tot
	var c := Stile.VITA.lerp(Stile.ORO, minf(q * 2, 1)).lerp(SIRENA, maxf(q * 2 - 1, 0)); var testo := "ORDA IN ARRIVO" if piena else "RUMORE"
	Stile.fascia(barra, Rect2(Vector2.ZERO, barra.size), Color(c, 0.0), 8.0); Stile.scrivi(barra, Stile.TITOLI, testo, Vector2(16, 13), 11, Color(c, batte if piena else 1.0), 3)
	var x := 20 + Stile.largo(Stile.TITOLI, testo, 11); var largo := (barra.size.x - x - 16) / tot
	for i in tot: Stile.tacca(barra, Rect2(x + i * largo, 4, largo - 3, 10), Color(c, batte if piena else 1.0) if i < _rumore else Stile.SPENTO)


func _dice(x: UnitaCarte) -> String: return super(x).replace(NAMES[x.role].to_upper(), _nome(x).to_upper()) + ", non fa rumore"


## Cosa c'e da aspettarsi in un posto: le due cose piu facili.
func _indizio(posto_: String) -> String:
	var p: Array = Zombie.POSTI[posto_].pesi; var i := range(1, p.size()).filter(func(k: int) -> bool: return p[k] > 0); i.sort_custom(func(a: int, b: int) -> bool: return p[a] > p[b])
	return "di solito " + " o ".join(i.slice(0, 2).map(func(k: int) -> String: return ROBA[k]))


func _dice_posto(c: Vector2i) -> String:
	if not _z().posti.has(c) or not _z().casse[c]: return "FRUGA IL CADAVERE: 1 azione, %s" % _indizio("corpo") if _z().corpi.has(c) else "PRENDI UNA CARTA DALLO ZAINO: 1 azione"
	var p: String = _z().posti[c]; return "FRUGA %s: 1 azione, %s" % [Bottino.nome(p), _indizio(p)]


func _refresh() -> void:
	if _passabili().is_empty(): passa = false
	super()
	if _z() == null: return
	round_max = Zombie.ROUND_USCITA if _z().uscita.is_empty() else BattagliaCarte.ROUND_MASSIMI
	stato_mano.text = stato_mano.text.get_slice("   |   ", 0).replace(", CERCA NELLE CASSE", "")
	fruga_btn.visible = (_tenuto() or _da_frugare() != BattagliaTattica.NESSUNA) and not cover.visible; fruga_btn.queue_redraw()
	for c in segni: segni[c].visible = not _z().vuote_note[viewer].has(c)
	var u := _scelto()
	if u == null or not _my_turn():
		if battle.current_team != viewer: info.text = "I morti si muovono..."
		return
	if in_uso >= 0 or sopprime or fase != Fase.NIENTE: return
	if passa:
		var m := {}; for x in _passabili(): m[x.cell] = 2
		reach = {}; map.set_marks(m); info.visible = true; info.text = "PASSA COLPI: scegli il compagno. Esc annulla"; return
	var foe := _foe(hover); var a := _azione(hover)
	if foe != null:
		info.text = info.text.replace(NAMES[foe.role].to_upper(), _nome(foe).to_upper())
		if info.text.begins_with("Cassa") or info.text.begins_with("CASSA"): info.text = _nome(foe).to_upper()
		if not _z().ha_colpi(u) and a.is_empty(): info.text = "SENZA COLPI: resta il coltello, da vicino"
		elif not info.text.begins_with("COLTELLATA"): info.text += "   (%s)" % (foe as UnitaZombie).dice()
	elif a.get("type", "") in ["search", "loot"]: info.text = _dice_posto(hover)
	elif a.get("type", "") == "bandage": info.text = "FASCIA %s: 1 azione, 1 benda" % _nome(battle.get_unit(a.target)).to_upper()
	elif hover in _z().uscita: info.text = "USCITA: chi ci arriva è salvo"
	elif _z().posti.has(hover):
		var p: String = _z().posti[hover]
		info.text = "%s: già frugato" % Bottino.nome(p) if _z().vuote_note[viewer].has(hover) else "%s: %s. %s" % [Bottino.nome(p), _indizio(p), _come_si_fruga(hover)]
	elif _z().corpi.has(hover) and _z().corpi[hover].any(func(id: int) -> bool: return _visti.has(id)): info.text = "Cadavere: vai accanto per frugarlo"
	elif _mine(hover) < 0: info.text += "   COLPI %d   BENDE %d" % [_z().carica(u), _z().bende.get(u.id, 0)]
	for id: int in _noti: if _noti[id].cella == hover and not pieces[id].visible and pieces[id].hp > 0: info.text = info.text.replace(NAMES[battle.get_unit(id).role].to_upper(), _nome(battle.get_unit(id)).to_upper())
	info.visible = info.text != ""


func _effetti(u: UnitaCarte, prima := "") -> String:
	var t: String = super(u, prima).replace("SANGUINA %d" % u.sangue, "SANGUINA"); var p := _dice_presa(u)
	return t if p == "" else (t + "  " + p if t != "" else prima + p)


func _scheda(x: Unit) -> Dictionary:
	var d := super(x); var u := x as UnitaCarte
	if _z() == null or u == null: return d
	if u.id in _z().salvi: d.vita = salvi_vita.get(u.id, 1); d.nota = "SALVO"; d.nota_colore = VIA; d.finito = true; d.azioni = 0
	elif u.is_alive():
		if u.sangue > 0: d.nota = "SANGUINA"
	elif _z().infetti.has(u.id): d.nota = "SI RIALZA: %d" % mini(u.a_terra, Zombie.RIALZA); d.nota_colore = Stile.POCA
	elif u.a_terra < 1: d.nota = "PERSO"; d.nota_colore = Stile.POCA
	return d


## Sopra il riquadro: colpi e bende, uno per uno.
func _draw_card(i: int) -> void:
	super(i)
	if _z() == null or not battle.get_unit(i).is_alive(): return
	var c := cards[i]; var u := battle.get_unit(i) as UnitaCarte; var n: int = _z().carica(u); var b: int = _z().bende[i]; ColpiVista.striscia(c, c.size.x, n < 1)
	if n < 1: Stile.scrivi(c, Stile.TITOLI, "A SECCO", Vector2(7, -10), 13, ROSSO, 3)
	elif n >= SENZA_FINE: var nome: String = u.imbracciata().nome; var corpo := 13 if nome.length() < 8 else 10; Stile.scrivi(c, Stile.TITOLI, nome, Vector2(7, -10), corpo, OTTONE, 3); ColpiVista.infinito(c, Vector2(20 + Stile.largo(Stile.TITOLI, nome, corpo), -15.5), 0.85)
	else: ColpiVista.fila(c, Vector2(5, -16), n, Munizioni.in_zombie(u.role), 0.95 if n < 8 else 0.88)
	if b > 0:
		var p := Vector2(c.size.x - 35, -16); c.draw_circle(p, 7.5, Color(0.93, 0.92, 0.88), true, -1, true); c.draw_rect(Rect2(p - Vector2(4.5, 1.5), Vector2(9, 3)), Color(0.82, 0.14, 0.12)); c.draw_rect(Rect2(p - Vector2(1.5, 4.5), Vector2(3, 9)), Color(0.82, 0.14, 0.12))
		Stile.scrivi(c, Stile.TITOLI, "x%d" % b, p + Vector2(10, 7), 15, Stile.CHIARO, 3)


func _draw_help() -> void:
	super(); var y := 0.0
	for r in [["C", "fruga"], ["F", "passa colpi"], ["K", "coltello"]]:
		_riga_aiuto(r, y); y += 21


## I tasti di questa modalita, in una seconda colonna: sotto la prima c'e l'equipaggiamento.
func _riga_aiuto(r: Array, y: float) -> void:
	const X := 176.0
	var w := Stile.largo(Stile.PIANO, r[0], 11) + 12; help.draw_rect(Rect2(X, y, w, 17), Color(0.03, 0.04, 0.05, 0.75)); help.draw_rect(Rect2(X, y, w, 17), Color(1, 1, 1, 0.22), false, 1)
	help.draw_string(Stile.PIANO, Vector2(X + 6, y + 13), Lingua.t(r[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, MARCIO); Stile.scrivi(help, Stile.PIANO, r[1], Vector2(X + w + 8, y + 13), 12, Color(Stile.CHIARO, 0.75), 4)


# --- scritte sulla mappa

## Le etichette del DeathMatch che qui direbbero il falso: le rifa _draw_over.
func _scritta(t: String, dove: Vector2, col: Color, corpo: int) -> void:
	if t in ["CASSA", "VUOTA", "RIFORNIMENTO"] or " A TERRA: " in t: return
	super(t, dove, col, corpo)


func _draw_over() -> void:
	if battle == null or cover.visible: return
	if _z() == null or scudi.size() < pieces.size(): return
	# Il resto della schermata scrive il nome del ruolo sopra ogni pezzo in piedi, e un morto non ne ha: lo salta, e lo disegna qui sotto.
	var vite := {}
	for p in pieces: if p is PedinaZombie: vite[p] = p.hp; p.hp = 0
	super()
	for p: Pedina in vite: p.hp = vite[p]
	if decisivo.attivo or apertura.attiva: return
	var u := _scelto()
	for c in _z().posti:
		if _z().vuote_note[viewer].has(c): continue
		var s := _su(Mappa.at(c) + Vector3(0, 0.9 if _z().posti[c] == "cassa" else 0.7, 0)); _segno_posto(_z().posti[c], s)
		if c == hover: _scritta(Bottino.nome(_z().posti[c]), s + Vector2(0, 28), OTTONE, 12)   # il nome solo col puntatore sopra (Luca, 26/12/2026)
	for c in _z().corpi:
		var n: int = _z().corpi[c].filter(func(id: int) -> bool: return _visti.has(id)).size()
		if n < 1: continue
		if c == hover or (u != null and maxi(absi(c.x - u.cell.x), absi(c.y - u.cell.y)) <= 1): _scritta(_dice_corpo(c, n), _su(Mappa.at(c) + Vector3(0, 0.45, 0)), OSSA, 12)
		else: _rombo(_su(Mappa.at(c) + Vector3(0, 0.45, 0)), Color(OSSA, 0.7))
	for x: UnitaCarte in _z().a_terra(0):
		if pieces[x.id].hp > 0: continue
		var s := _su(Mappa.at(x.cell) + Vector3(0, 0.7, 0)); var inf: bool = _z().infetti.has(x.id)
		_scritta("%s SI RIALZA TRA %d" % [NAMES[x.role].to_upper(), mini(x.a_terra, Zombie.RIALZA)] if inf else "%s A TERRA, %d" % [NAMES[x.role].to_upper(), mini(x.a_terra, Carte.A_TERRA_TURNI)], s, ROSSO, 14)
	for p in pieces: if p is PedinaZombie and p.visible and p.hp > 0: _targhetta(p)
	for id: int in _noti:
		if not pieces[id] is PedinaZombie or pieces[id].visible or pieces[id].hp <= 0: continue
		var r: Dictionary = _noti[id]; var d := Mappa.at(r.cella)
		if not Tratto.davanti(rig.cam, d): continue
		var c: Color = MARCIO if r.certo else Color(0.60, 0.48, 0.72); _casella_a_terra(d, c, r.certo); var piede := _su(d); var q := _su(d + Vector3(0, 1.0, 0)); if piede.y - q.y < 34: q.y = piede.y - 34
		_segnato = id; _spillo(q, piede, c, r.certo); _segnato = -1; _scritta(_nome(battle.get_unit(id)), q - Vector2(0, 27), c, 12)
	if not _z().uscita.is_empty(): _freccia_uscita()


func _su(p: Vector3) -> Vector2: return rig.cam.unproject_position(p)
func _lascia_il_fuoco(_e: Dictionary) -> void: pass   # partita_razze.gd
func _dice_corpo(_c: Vector2i, n: int) -> String: return "CADAVERE" + (" x%d" % n if n > 1 else "")   # partita_razze.gd
## Un posto ancora da frugare.
func _segno_posto(_tipo: String, s: Vector2) -> void: _rombo(s, Color(OTTONE, 0.8))
func _rombo(s: Vector2, c: Color) -> void:
	if not over.get_rect().grow(20).has_point(s): return   # fuori schermo, o quasi sul piano della camera: li le coordinate scoppiano
	over.draw_colored_polygon(PackedVector2Array([s + Vector2(0, -6), s + Vector2(5, 0), s + Vector2(0, 6), s + Vector2(-5, 0)]), Color(0, 0, 0, 0.7)); over.draw_colored_polygon(PackedVector2Array([s + Vector2(0, -4), s + Vector2(3.4, 0), s + Vector2(0, 4), s + Vector2(-3.4, 0)]), c)


func _targhetta(p: Pedina) -> void:
	var u := battle.get_unit(p.unit_id) as UnitaZombie; var s := _su(p.position + Vector3(0, 1.55, 0)); var c := ROSSO if u.era >= 0 else (MARCIO if u.tipo == Zombie.Tipo.VAGANTE else (Color(1, 0.62, 0.30) if u.tipo == Zombie.Tipo.CORRIDORE else Color(0.75, 0.92, 1.0)))
	_scritta(u.nome() + _effetti(u, "  "), s + Vector2(0, -6), c, 13); var l := u.max_hp * 11.0; over.draw_rect(Rect2(s.x - l / 2 - 1, s.y - 1, l + 1, 7), Color(0, 0, 0, 0.75))
	for k in p.hp: over.draw_rect(Rect2(s.x - l / 2 + k * 11, s.y, 10, 5), c)


## Quando l'uscita e fuori dallo schermo, la scritta resta sul bordo dalla parte giusta.
func _freccia_uscita() -> void:
	var d := Mappa.at(_z().uscita[1]) + Vector3(0, 0.9, 0); var s := _su(d); var v := over.size; var m := Rect2(90, 120, v.x - 180, v.y - 420)
	if rig.cam.is_position_behind(d): s = Vector2(v.x - s.x, v.y)
	_scritta("USCITA", s.clamp(m.position, m.end), VIA, 20)


## Nel segnaposto di un morto non c'e un elmetto: testa storta, spalle e braccia avanti.
func _soldato(p: Vector2, c: Color) -> void:
	over.draw_circle(p + Vector2(3, -6), 5.5, c, true, -1, true)
	over.draw_colored_polygon(PackedVector2Array([p + Vector2(-8, 1), p + Vector2(7, 0), p + Vector2(6, 13), p + Vector2(-6, 13)]), c); over.draw_line(p + Vector2(6, 2.5), p + Vector2(14, 1), c, 3.0, true); over.draw_line(p + Vector2(6, 6), p + Vector2(13, 7), c, 3.0, true)


# --- fine e pausa

func _uccisioni() -> int: return _z().abbattuti


func _dice_modo() -> String: return "Resistete %d round, poi scappate." % Zombie.ROUND_USCITA
func _dice_fine(salvi_: int) -> String: return "Avete resistito %d round. Serviva arrivare all'uscita." % battle.round_number if salvi_ < 1 else "Fuori dal supermercato al round %d." % battle.round_number


func _menu(head: String, sub: String, resume := false, swap := false) -> void:
	var fine := battle != null and battle.is_over and not resume; regole.visible = false
	if battle == null: head = "SOPRAVVIVENZA ZOMBIE"; sub = _dice_modo()
	elif fine:
		var n := _z().salvi.size(); head = "NESSUNO HA VISTO L'ALBA" if n < 1 else (("SALVI TUTTI E CINQUE" if n == 5 else "SALVI TUTTI E SEI") if n == Battle.IN_SQUADRA else ("NE È USCITO UNO SOLO" if n == 1 else "SALVI IN %d SU %d" % [n, Battle.IN_SQUADRA]))
		sub = _dice_fine(n)
	super(head, sub, resume, swap)
	var testata := true
	for n in cover_box.find_children("*", "", true, false):
		if n.is_queued_for_deletion(): continue
		if n is Label and testata: testata = false; if fine: n.add_theme_color_override("font_color", ROSSO if _z().salvi.is_empty() else VIA)
		if n is Button and (n.text.begins_with("Mappa: ") or n.text.begins_with("Cambia mappa") or n.text == "Cambia avversario"): n.queue_free()


func _riepilogo() -> void:
	var r := RiepilogoZombie.new(); var schede := []
	for i in Battle.IN_SQUADRA:
		var d := _scheda(battle.get_unit(i)); var s: Dictionary = cronaca.soldati[i]; var salvo: bool = i in _z().salvi
		d.merge({azioni = 0, scelto = false, sopra = false, velo = false, finito = false, carte = [], carte_max = 0, nota = "SALVO" if salvo else "PERSO", nota_colore = VIA if salvo else Stile.POCA}, true); schede.append([d, s.giu, Cronaca.mira(s) if s.tiri > 0 else -1])
	r.prepara(schede, _numeri()); cover_box.add_child(r)


func _numeri() -> Array: return [["ROUND", battle.round_number], ["MORTI ABBATTUTI", _z().abbattuti], ["ORDE", conti.orde], ["POSTI FRUGATI", conti.frugati]]
