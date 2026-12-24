extends "res://partita/partita_zombie.gd"
## SOPRAVVIVENZA ZOMBIE, il corpo e lo zaino (Luca, 24/12/2026): finestre, ferite, cure, armi ed equipaggiamento trovati, visti da chi gioca.
## Regole: Finestre, Ferite, Arsenale, BattagliaZombie. Vetri: FinestreVista. Gesti: GestiZombie. Riquadro a sinistra: ZainoZombie.

const VETRO := Color(0.62, 0.90, 0.96)
const FERRO := Color(0.80, 0.84, 0.90)
const PUS := Color(0.86, 0.80, 0.30)         # febbre e infezione
const COSE := {colpi = ["COLPI", OTTONE], benda = ["BENDA", VERDE], disinfettante = ["DISINFETTANTE", VETRO], stecca = ["STECCA", OSSA]}
const CON := {benda = "BENDA", disinfettante = "DISINFETTA", stecca = "STECCA"}
const VOCI_ARMI := {Arsenale.Arma.POMPA: "pompa", Arsenale.Arma.SILENZIATA: "silenziata"}
const DOVE := ["ALLA TESTA", "ALLE BRACCIA", "AL BUSTO", "ALLE GAMBE"]
const PARATE := ["L'ELMETTO HA RETTO", "I GUANTI HANNO RETTO", "LA GIACCA HA RETTO", "GLI STIVALI HANNO RETTO"]
const CEDUTO := ["ELMETTO ANDATO", "GUANTI ANDATI", "GIACCA ANDATA", "STIVALI ANDATI"]
var vista := FinestreVista.new()
var zaino := ZainoZombie.new()
var vetro_btn := Button.new()
var scavalca_btn := Button.new()
var cambia_btn := Button.new()
var cosa := "colpi"            # cosa si passa al compagno


func _ready() -> void:
	super(); add_child(vista); vista.prepara(map as MappaSupermercatoZombie)


func start(vs_cpu: bool) -> void:
	super(vs_cpu); cosa = "colpi"; conti.merge({vetri = 0, trovate = 0}); vista.mostra(_tz())


func _tz() -> TavolaZombie: return map.board as TavolaZombie
func _pronto() -> bool: return _z() != null and _my_turn() and _scelto() != null and _scelto().team == viewer


# --- comandi

func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and not ev.echo and not cover.visible:
		match ev.keycode:
			KEY_X: _al_vetro(); return
			KEY_Z: _scavalca(); return
			KEY_N: _cambia_arma(); return
			KEY_I: zaino.chiudi(); _ag().ui_click(); return
	super(ev)


## La casella oltre la finestra: quella sotto il mouse, o la prima.
func _oltre(celle: Array) -> Vector2i: return BattagliaTattica.NESSUNA if celle.is_empty() else (hover if hover in celle else celle[0])
func _da_rompere() -> Vector2i: return _oltre(_z().fragili(_scelto())) if _pronto() else BattagliaTattica.NESSUNA
func _da_pulire() -> Vector2i: return _oltre(_z().ripulibili(_scelto())) if _pronto() else BattagliaTattica.NESSUNA
func _da_scavalcare() -> Vector2i: return _oltre(_z().scavalcabili(_scelto())) if _pronto() else BattagliaTattica.NESSUNA


## Prima si spacca, poi si tolgono le schegge. Se accanto ce n'e una da fare e una gia rotta, conta quella sotto il mouse.
func _vetro() -> Dictionary:
	var r := _da_rompere(); var p := _da_pulire(); const NO := BattagliaTattica.NESSUNA
	if p != NO and (r == NO or p == hover or r != hover): return {type = "clear", unit = selected, to = p}
	return {type = "smash", unit = selected, to = r} if r != NO else {}


func _agisci(a: Dictionary) -> void: _annulla(); in_uso = -1; sopprime = false; _ag().ui_click(); await _act(a)
func _al_vetro() -> void: if not _vetro().is_empty(): await _agisci(_vetro())
func _scavalca() -> void: if _da_scavalcare() != BattagliaTattica.NESSUNA: await _agisci({type = "climb", unit = selected, to = _da_scavalcare()})
func _cambia_arma() -> void: if _pronto() and _z().puo_cambiare(_scelto()): await _agisci({type = "swap", unit = selected})


## Il clic oltre una finestra che ferma il passo fa la cosa che serve: spacca, pulisce, scavalca.
func _azione(c: Vector2i) -> Dictionary:
	var a := super(c)
	if not a.is_empty() or not _pronto() or _foe(c) != null or _mine(c) >= 0 or not _z().finestre_vicine(_scelto()).has(c): return a
	if c in _z().fragili(_scelto()): return {type = "smash", unit = selected, to = c}
	if c in _z().ripulibili(_scelto()): return {type = "clear", unit = selected, to = c}
	return {type = "climb", unit = selected, to = c} if c in _z().scavalcabili(_scelto()) else {}


# --- passare le cose al compagno: F fa girare cosa, il clic sceglie a chi

func _cose() -> Array: return COSE.keys().filter(func(k: String) -> bool: return not _z().passabili(_scelto(), k).is_empty()) if _pronto() else []


func _passabili() -> Array[Unit]:
	var c := _cose()
	if c.is_empty(): return []
	if cosa not in c: cosa = c[0]
	return _z().passabili(_scelto(), cosa)


func _apri_reazione() -> void:
	var c := _cose()
	if c.is_empty(): return
	var era := passa; _annulla(); in_uso = -1; sopprime = false; _ag().ui_click()
	if not era: cosa = c[0]
	else:
		var i := c.find(cosa) + 1
		if i >= c.size(): _refresh(); return
		cosa = c[i]
	var chi := _z().passabili(_scelto(), cosa)
	if c.size() == 1 and chi.size() == 1: await _act({type = "give", unit = selected, target = chi[0].id, cosa = cosa}); return
	passa = true; _refresh()


func _click(c: Vector2i) -> void:
	if not passa or not _my_turn(): await super(c); return
	var chi := _passabili(); passa = false
	for x in chi: if x.cell == c: await _act({type = "give", unit = selected, target = x.id, cosa = cosa}); return
	_refresh()


func _gesto(a: Dictionary) -> void: if a.type not in ["smash", "clear", "climb", "swap"]: super(a)   # si muovono insieme agli eventi


# --- eventi

func _soldato_nuovo() -> Pedina: return PedinaSuperstite.new()


## Il vetro rotto da un colpo cade quando il colpo parte, non prima.
func _play(events: Array[Dictionary]) -> void:
	for i in events.size() - 1:
		if events[i].type != "smash" or not events[i].get("colpo", false): continue
		var j := i + 1
		while j < events.size() - 1 and events[j].type == "smash": j += 1
		if events[j].type in ["shot", "suppress", "barrel"]: events[i].aspetta = Pedina.MIRA + 0.05
	await super(events)
	for x in pieces: if x is PedinaSuperstite and x.hp > 0: _in_mano(x)


func _in_mano(p: PedinaSuperstite) -> void:
	var a := _z().in_uso(battle.get_unit(p.unit_id)); p.imbraccia(Arsenale.ARMI.find_key(a) if not a.is_empty() else -1)


func _dei_morti(e: Dictionary, seen: bool) -> void:
	var g := game; var p := pieces[e.unit] if e.has("unit") and e.unit >= 0 else null
	match e.type:
		"smash": await _si_rompe(e, p)
		"clear":
			p.face(e.to - e.from); rig.look(p.position); (p as PedinaSuperstite).ripulisci(); var prima := 0.0
			for i in 3:
				await _aspetta(GestiZombie.PASSATE[i] - prima); prima = GestiZombie.PASSATE[i]
				if g != game: return
				_suona("vetro_raschia_%d" % (i % 2 + 1), vista.centro(e.from, e.to), -3.0); vista.pulisci(e.from, e.to, i)
			_pop(vista.centro(e.from, e.to), "TELAIO PULITO", VETRO); await _aspetta(0.35)
		"climb": await _scavalcata(e, p, seen)
		"swap":
			var s := p as PedinaSuperstite; _ag().suona("equipaggiamento", p.position, rig.goal, -3.0); s.imbraccia(e.quale); _pop(p.position, Arsenale.ARMI[e.quale].nome.to_upper() if e.quale >= 0 else "LA SUA ARMA", FERRO); await _aspetta(0.25)
		"spenta":
			var a: Dictionary = Arsenale.ARMI[e.quale]
			if a.vicino: _suona("mat_asse", p.position, 0.0); _getta(p, "asse", Color(0.46, 0.29, 0.14)); _pop(p.position + Vector3(0, 0.3, 0), "%s ROTTA" % a.nome.to_upper(), ROSSO)
			else: _suona("mat_lamiera", p.position, -5.0); _getta(p, "lamiera", Color(0.12, 0.12, 0.13)); _pop(p.position + Vector3(0, 0.3, 0), "%s SCARICA" % a.nome.to_upper(), ROSSO)
			(p as PedinaSuperstite).imbraccia(-1); await _aspetta(0.5)
		"wound":
			var osso: bool = e.tipo == Ferite.Tipo.FRATTURA; _suona("osso" if osso else "taglio", p.position, 0.0); _pop(p.position + Vector3(0, 0.35, 0), "%s %s" % [Ferite.TIPI[e.tipo], DOVE[e.parte]], ROSSO)
			if not osso: sangue.ferite[e.unit] = 1.0; sangue.colpo(p.position + Vector3(0, 0.95, 0), Vector3.ZERO, "leggera", 0.6, 0.3, true, _chi_vede(e.unit))
			zaino.lampo(e.unit, e.parte); _presenta_ferita(); await _aspetta(0.7)
		"para":
			_suona("mat_lamiera" if e.parte == Ferite.Parte.TESTA else "mat_sacco", p.position, -3.0); _pop(p.position + Vector3(0, 0.35, 0), (CEDUTO if e.rotto else PARATE)[e.parte], FERRO); zaino.lampo(e.unit, e.parte); await _aspetta(0.6)
		"fever": _pop(p.position + Vector3(0, 0.35, 0), "FEBBRE: -1 AZIONE", PUS); _avvisa("%s ha la febbre: quel morso va disinfettato" % NAMES[battle.get_unit(e.unit).role]); await _aspetta(0.7)
		"bandage":
			if (battle.get_unit(e.unit) as UnitaCarte).sangue < 1: sangue.ferite.erase(e.unit)
			if not seen: return
			_ag().suona("cura", p.position, rig.goal); effetti.aura(p.position, VERDE); _pop(p.position, "FASCIATO, MA È SPORCO" if e.sporco else {benda = "FERITA CHIUSA", disinfettante = "DISINFETTATO", stecca = "STECCATO"}[e.con], PUS if e.sporco else VERDE); zaino.lampo(e.unit, e.parte); await _aspetta(0.55)
		"give":
			var q: Array = COSE[e.cosa]; _ag().suona("equipaggiamento", p.position, rig.goal); _pop(p.position, "-%d %s" % [e.quanti, q[0]], OSSA); _pop(pieces[e.target].position, "+%d %s" % [e.quanti, q[0]], q[1]); await _aspetta(0.6)
		"found_item": await _trovato(e, p, seen)
		_: await super(e, seen)


func _getta(p: Pedina, forma: String, c: Color) -> void:
	if effetti.danni != null: for i in 2: effetti.danni.rottami.lancia(forma, Vector3(0.05, 0.05, 0.30), c, Transform3D(Basis(Vector3.UP, randf() * TAU), p.position + Vector3(0, 0.9, 0)), Vector3(randf_range(-1, 1), 1.6, randf_range(-1, 1)), Vector3(randf_range(-6, 6), randf_range(-6, 6), 3))


func _si_rompe(e: Dictionary, p: Pedina) -> void:
	var g := game; var d := vista.centro(e.from, e.to); var forte := 1.0; conti.vetri += int(e.stato >= Finestre.Stato.SCHEGGE)
	if e.has("aspetta"): get_tree().create_timer(e.aspetta).timeout.connect(func() -> void: if g == game: vista.rompi(e.from, e.to, e.stato, 1.5); _suona("vetrata_%d" % randi_range(1, 3), d, 0.0)); return
	if not e.get("colpo", false) and p != null:
		var vista_: bool = p.visible; p.face(e.to - e.from)
		if vista_: rig.look(p.position)
		if p is PedinaSuperstite: p.rompi(); await _aspetta(GestiZombie.CALCIO)
		else: (p as PedinaZombie).morde(); await _aspetta(PedinaZombie.MORSO if vista_ else 0.1); forte = 0.8
		if g != game: return
		rig.scossa(0.25)
	vista.rompi(e.from, e.to, e.stato, forte)
	if e.stato == Finestre.Stato.CREPATA: _suona("vetro_crepa", d, 0.0)
	else: _suona("vetrata_%d" % randi_range(1, 3), d, 0.0)
	if p is PedinaZombie and not p.visible: _pop(d, "VETRO", Color(0.85, 0.88, 0.9))
	await _aspetta(0.45 if not e.get("colpo", false) else 0.05)


func _scavalcata(e: Dictionary, p: Pedina, seen: bool) -> void:
	var g := game
	if p is PedinaZombie:
		if not (seen or p.visible): p.step(e.to, false); return
		_guarda(vista.centro(e.from, e.to)); _suona("scavalca", p.position, -4.0); await (p as PedinaZombie).scavalca(e.to)
	else:
		rig.look(p.position); _suona("scavalca", p.position, 0.0); await (p as PedinaSuperstite).scavalca(e.to)
	if g != game: return
	if _tz().finestra(e.from, e.to) >= 0 and vista.stato(e.from, e.to) == Finestre.Stato.SCHEGGE: _suona("passo_vetro_%d" % randi_range(1, 3), p.position, 0.0)
	if p is PedinaZombie: for i in 3: vista.pulisci(e.from, e.to, i)   # la pancia ha fatto il lavoro del fucile
	else: _ag().passo(p.position, rig.goal); p.rest(map.board); _fog()


func _trovato(e: Dictionary, p: Pedina, seen: bool) -> void:
	if not seen: return
	match e.cosa:
		"disinfettante", "stecca": _ag().suona("carta", p.position, rig.goal); _pop(p.position, "+%d %s" % [e.quanti, COSE[e.cosa][0]], COSE[e.cosa][1])
		"vestito":
			conti.trovate += 1; _ag().suona("equipaggiamento", p.position, rig.goal); effetti.aura(p.position, FERRO); _pop(p.position, Arsenale.VESTI[e.quale].to_upper(), FERRO); _avvisa("%s: %s" % [Arsenale.VESTI[e.quale], Arsenale.VESTI_DICE[e.quale]]); zaino.lampo(e.unit, e.quale)
		"arma":
			var a: Dictionary = Arsenale.ARMI[e.quale]; conti.trovate += 1; _ag().suona("equipaggiamento", p.position, rig.goal, 2.0); effetti.aura(p.position, OTTONE); effetti.onda(p.position, OTTONE, 1.4, 0.6); _pop(p.position, a.nome.to_upper(), OTTONE); _avvisa("%s: %s" % [a.nome, a.dice])
			(p as PedinaSuperstite).ammira(e.quale); await _aspetta(0.7)
		_: await super._dei_morti(e, seen); return
	await _aspetta(0.6)


func _morso(e: Dictionary) -> void:
	await super(e)
	if e.get("travolge", false): _pop(pieces[e.target].position + Vector3(0, 0.6, 0), "TRAVOLTO", ROSSO)


func _nuovo(e: Dictionary, seen: bool) -> void:
	if e.type != "knife" or e.get("quale", -1) < 0: await super(e, seen); return
	var a := pieces[e.unit] as PedinaSuperstite; var x := pieces[e.target]; var g := game; var d := x.cell - a.cell; var dir := (x.position - a.position).normalized(); var ascia: bool = e.quale == Arsenale.Arma.ASCIA
	a.face(d); rig.look((a.position + x.position) / 2); a.colpisci(e.quale); _autore = e.unit; await _aspetta(GestiZombie.COLPO)
	if g != game: return
	_suona("ferro_ascia" if ascia else "ferro_colpo", x.position, 1.0); _colpito_da(e.target, "pesante" if ascia else "leggera", dir, e.damage)
	if e.damage > 0: sangue.colpo(x.position + Vector3(0, 1.0, 0), dir, "leggera", 1.6 if ascia else 1.0, e.damage / 3.0, true, _chi_vede(e.target))
	if x.hp > 0 and x.hp <= e.damage: _muore_ora(e.target)
	x.hp -= e.damage; scudi[e.target] -= e.absorbed; _pop(x.position, "-%d" % e.damage, ROSSO); rig.scossa(0.35)
	if e.get("stordito", false): _pop(x.position + Vector3(0, 0.4, 0), "STORDITO", GIALLO)
	elif e.spalle: _pop(x.position + Vector3(0, 0.4, 0), "DI SORPRESA", GIALLO)
	await _aspetta(0.6)
	if g == game: a.rest(map.board); a.face(d)


## L'arma trovata ha la sua voce, e il suo modo di ricaricarsi.
func _voce_arma(e: Dictionary, ruolo: int, a: Pedina, si_vede: bool, n: int) -> void:
	if e.get("quale", -1) < 0: super(e, ruolo, a, si_vede, n); return
	_ag().armi.sparo(VOCI_ARMI[e.quale], a.position, rig.goal, si_vede, n, a.raffica[1])


func _shot(e: Dictionary) -> void:
	if pieces[e.unit] is PedinaSuperstite: pieces[e.unit].imbraccia(e.get("quale", -1))
	await super(e)


func _ricarica(id: int, arma: String) -> void:
	var p := pieces[id] as PedinaSuperstite
	if p == null or p.quale < 0 or arma == SuoniArmi.SPECIALE: super(id, arma); return
	if not p.visible or p.hp <= 0 or _z().carica(battle.get_unit(id)) < 1: return
	_ag().armi.suona("ricarica_" + VOCI_ARMI[p.quale], p.position, rig.goal, -6.0); p.ricarica("cecchino" if p.quale == Arsenale.Arma.POMPA else "medico")


func _causa(e: Dictionary) -> String: return "PALLINI -%d" % e.damage if e.get("causa") == "pallini" else super(e)


# --- interfaccia

func _build_ui() -> void:
	super()
	var r := _posto_tasto(4); r.position.y -= 124; _bottone(vetro_btn, r, _al_vetro, _disegna_vetro, _spiega_vetro)
	r = _posto_tasto(3); r.position.y -= 124; _bottone(scavalca_btn, r, _scavalca, _disegna_scavalca, _spiega_scavalca)
	r = _posto_tasto(4); r.position.y -= 62; _bottone(cambia_btn, r, _cambia_arma, _disegna_cambia, _spiega_cambia)
	for b in [vetro_btn, scavalca_btn, cambia_btn]: b.visible = false
	_place(zaino, 0, 1, Rect2(18, -582, ZainoZombie.MISURA.x, ZainoZombie.MISURA.y)); ui.move_child(zaino, 0); ui.move_child(zaino, over.get_index() + 1); ui.move_child(cover, -1)


func _disegna_vetro() -> void: _targa(vetro_btn, "PULISCI" if _vetro().get("type", "") == "clear" else "ROMPI", "X", VETRO, false)
func _disegna_scavalca() -> void: _targa(scavalca_btn, "SCAVALCA", "Z", ROSSO if _taglia(_da_scavalcare()) else VERDE, false)
func _disegna_cambia() -> void: _targa(cambia_btn, "ARMA", "N", FERRO, not _z().in_uso(_scelto()).is_empty() if _pronto() else false)
func _disegna_reagisci() -> void: _targa(reagisci, "PASSA", "F", COSE[cosa][1] if passa else OTTONE, passa)
func _taglia(c: Vector2i) -> bool: return c != BattagliaTattica.NESSUNA and _tz().finestra(_scelto().cell, c) == Finestre.Stato.SCHEGGE and not _z().vesti[selected].has(Ferite.Parte.BRACCIA)


func _dice_vetro(tipo: String, c: Vector2i) -> String:
	match tipo:
		"smash": return "ROMPI IL VETRO col piede di porco: 1 azione, via anche le schegge. Fa rumore" if _z().lame[selected].get("quale", -1) == Arsenale.Arma.PIEDE else "ROMPI IL VETRO: 1 azione, fa rumore. Restano le schegge nel telaio"
		"clear": return "TOGLI LE SCHEGGE col fucile: 1 azione, senza rumore. Poi si passa senza tagliarsi"
	return "SCAVALCA: 1 azione. SCHEGGE NEL TELAIO: %d%% di tagliarsi le braccia" % Finestre.TAGLIO if _taglia(c) else "SCAVALCA: 1 azione, senza un graffio"


func _dice_nota(t: String) -> void: if t != "": _ag().ui_hover(); info.visible = true; info.text = t
func _spiega_vetro() -> void: var a := _vetro(); if not a.is_empty(): _dice_nota(_dice_vetro(a.type, a.to))
func _spiega_scavalca() -> void: if _da_scavalcare() != BattagliaTattica.NESSUNA: _dice_nota(_dice_vetro("climb", _da_scavalcare()))
func _spiega_reagisci() -> void: _dice_nota("PASSA al compagno accanto, 1 azione: %d colpi, o una cosa sola tra bende, disinfettante e stecche. F cambia cosa" % Zombie.COLPI_PASSATI)


func _spiega_cambia() -> void:
	if not _pronto() or _z().fianco[selected].is_empty(): return
	var a: Dictionary = Arsenale.ARMI[_z().fianco[selected].quale]; _dice_nota("TORNA ALLA SUA ARMA: gratis" if not _z().in_uso(_scelto()).is_empty() else "%s, %d colpi: %s. Cambiare è gratis" % [a.nome.to_upper(), _z().fianco[selected].colpi, a.dice])


## La cosa piu urgente da fare con B, e a chi: [tipo, id]. Vuoto se niente.
func _cura() -> Array:
	if not _pronto(): return []
	var io := _z().rimedi(_scelto(), _scelto())
	if not io.is_empty(): return [io[0], selected]
	for x: UnitaCarte in _z().fasciabili(_scelto()): return [_z().rimedi(_scelto(), x)[0], x.id]
	return []


func _disegna_tasto(i: int) -> void:
	if i != 2 or _z() == null or selected < 0: super(i); return
	var c := _cura(); var k: String = c[0] if not c.is_empty() else "benda"; _targa(tasti[2], CON[k] + (" x%d" % _z()._sacca(k).get(selected, 0) if k == "benda" else ""), "B", COSE[k][1], false)


func _spiega_tasto(i: int) -> void:
	var c := _cura()
	if i != 2 or c.is_empty(): super(i); return
	_dice_nota(_dice_cura(c[0], c[1]))


func _dice_cura(k: String, id: int) -> String:
	var a := "" if id == selected else " a " + _nome(battle.get_unit(id))
	match k:
		"disinfettante": return "DISINFETTANTE%s: 1 azione. Il morso fasciato guarisce, e la febbre passa" % a
		"stecca": return "STECCA%s: 1 azione. L'osso rotto torna buono" % a
	return "BENDA%s: 1 azione. Ferma il sangue. Un taglio guarisce, un morso %s" % [a, "lo pulisce il Medico" if _scelto().role == Unit.Role.MEDIC else "resta sporco: serve il disinfettante, o viene la febbre"]


func _disegna_taglio() -> void:
	var q: int = _z().lame[selected].get("quale", -1) if _z() != null and selected >= 0 and selected < Battle.IN_SQUADRA else -1; _targa(taglio, ["PIEDE", "MAZZA", "ASCIA"][q] if q >= 0 else "COLTELLO", "K", LAMA, false)


func _dice(x: UnitaCarte) -> String:
	var q: int = _z().lame[selected].get("quale", -1); var s := Coltello.di_sorpresa(_scelto(), x)
	return "%s SU %s: danno %d%s, non sbaglia, non fa rumore%s" % [Arsenale.ARMI[q].nome.to_upper() if q >= 0 else "COLTELLO", _nome(x).to_upper(), _z().danno_lama(_scelto(), x), ", DI SORPRESA" if s else "", ", stordisce" if q == Arsenale.Arma.MAZZA else ""]


## Cosa toglie il corpo malridotto, per la riga in basso.
func _acciacchi(u: UnitaCarte) -> String:
	var t := PackedStringArray(); var m := _z().meno_mira(u); var p := _z().meno_passo(u)
	if m > 0: t.append("MIRA -%d" % m)
	if p > 0: t.append("PASSO -%d" % p)
	return ("   " + "   ".join(t)) if not t.is_empty() else ""


func _refresh() -> void:
	super()
	var a := _vetro() if _z() != null else {}; vetro_btn.visible = not a.is_empty() and not cover.visible; scavalca_btn.visible = _z() != null and _da_scavalcare() != BattagliaTattica.NESSUNA and not cover.visible
	cambia_btn.visible = _pronto() and _z().puo_cambiare(_scelto()) and not cover.visible
	for b in [vetro_btn, scavalca_btn, cambia_btn, taglio, reagisci]: b.queue_redraw()
	zaino.mostra(_z(), selected if _z() != null and selected >= 0 and selected < Battle.IN_SQUADRA and battle.get_unit(selected).is_alive() else -1); zaino.visible = zaino.visible and not cover.visible
	if not _pronto() or in_uso >= 0 or sopprime or fase != Fase.NIENTE: return
	var u := _scelto()
	if passa: var c := _cose(); info.text = "PASSA %s: scegli il compagno.%s Esc annulla" % [COSE[cosa][0], " F cambia cosa." if c.size() > 1 else ""]; return
	var f := _azione(hover)
	if f.get("type", "") in ["smash", "clear", "climb"]: info.visible = true; info.text = _dice_vetro(f.type, hover)
	elif f.get("type", "") == "bandage": info.text = _dice_cura(_z().rimedi(u, battle.get_unit(f.target))[0], f.target)
	elif _foe(hover) == null and _mine(hover) < 0 and "   COLPI " in info.text:
		info.text = info.text.get_slice("   COLPI ", 0) + _acciacchi(u)
		if not _z().in_uso(u).is_empty(): info.text = info.text.replace("gittata %d" % Unit.REACH[u.role], "gittata %d" % _z().gittata(u))


func _altri_segni(u: UnitaCarte, segni_mappa: Dictionary) -> void:
	super(u, segni_mappa)
	if _z() == null: return
	for c in _z().finestre_vicine(u): if not segni_mappa.has(c) and not _z()._is_occupied(c): segni_mappa[c] = 2


func _effetti(u: UnitaCarte, prima := "") -> String: return super(u, prima).replace("SOPPRESSO", "STORDITO") if u is UnitaZombie else super(u, prima)


func _scheda(x: Unit) -> Dictionary:
	var d := super(x)
	if _z() == null or not x is UnitaCarte or not x.is_alive() or x.id in _z().salvi or x.team != 0 or d.nota != "": return d
	var f: Dictionary = _z().ferite[x.id]
	if _z().febbre(x): d.nota = "FEBBRE"; d.nota_colore = PUS
	elif not f.is_empty(): var p: int = f.keys()[0]; d.nota = "%s: %s" % [Ferite.PARTI[p], "SPORCO" if f[p].chiusa else Ferite.TIPI[f[p].tipo]]; d.nota_colore = PUS if f[p].chiusa else Stile.POCA
	return d


func _draw_help() -> void:
	super(); var y := 210.0
	for r in [["X Z", "vetri: rompi, scavalca"], ["N", "cambia arma"], ["I", "zaino"]]:
		var w := Stile.largo(Stile.PIANO, r[0], 11) + 12; help.draw_rect(Rect2(0, y, w, 17), Color(0.03, 0.04, 0.05, 0.75)); help.draw_rect(Rect2(0, y, w, 17), Color(1, 1, 1, 0.22), false, 1)
		help.draw_string(Stile.PIANO, Vector2(6, y + 13), r[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, MARCIO); Stile.scrivi(help, Stile.PIANO, r[1], Vector2(w + 8, y + 13), 12, Color(Stile.CHIARO, 0.75), 4); y += 21


## Le finestre a portata dicono come stanno.
func _draw_over() -> void:
	super()
	if not _pronto() or cover.visible or decisivo.attivo or apertura.attiva: return
	var v := _z().finestre_vicine(_scelto())
	for c in v: _scritta(["VETRO", "VETRO CREPATO", "SCHEGGE", "VARCO"][v[c]], _su(vista.centro(_scelto().cell, c) + Vector3(0, 0.35, 0)), ROSSO if v[c] == Finestre.Stato.SCHEGGE else VETRO, 12)


# --- cose da sapere, dette una volta

func _detto(chiave: String) -> bool:
	var cfg := ConfigFile.new(); cfg.load(file)
	if cfg.get_value("partita", chiave, false): return true
	cfg.set_value("partita", chiave, true); cfg.save(file); return false


func _presenta_ferita() -> void: if not _detto("ferite_spiegate"): _avvisa("Ogni ferita toglie qualcosa: guarda il riquadro a sinistra")


func _numeri() -> Array: return super() + [["VETRI ROTTI", conti.vetri], ["ARMI E PROTEZIONI", conti.trovate]]
