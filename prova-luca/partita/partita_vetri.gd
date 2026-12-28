extends "res://partita/partita_punti.gd"
## IL GIOCO, con quello che e nato nella Sopravvivenza zombie e sta bene anche qui (richiesta di Luca, 25/12/2026). Regole: carte/battaglia_vetri.gd.
## Vetrine: X le rompe o le pulisce, Z le scavalca, o un clic oltre il vetro. Il ferro trovato prende il posto del coltello (K). Torretta e adrenalina sono carte.

const PROPRI := ["smash", "clear", "climb", "ferro", "spenta", "adrenalina", "turret_up", "turret", "turret_shot", "turret_out"]
const VETRO := Color(0.62, 0.90, 0.96)
const FERRO := Color(0.80, 0.84, 0.90)
const FERRI := ["PIEDE", "MAZZA", "ASCIA"]
const DI_CHI := [Color(0.40, 0.70, 1.0), Color(1.0, 0.30, 0.22)]     # il cerchio sotto alla torretta: di chi guarda, del nemico
var gadget := GadgetVista.new()
var vetro_btn := Button.new()
var scavalca_btn := Button.new()


func _v() -> BattagliaVetri: return battle as BattagliaVetri
func _vetrate() -> FinestreVista: return map.vetrate if "vetrate" in map else null   # Supermercato, e le mappe costruite come la Banca
func _nuova_pedina() -> Pedina: return PedinaSuperstite.new()


func _ready() -> void: add_child(gadget); super(); gadget.materiale = map.mats[0]


func _altri_pezzi() -> void: super(); gadget.pulisci(); _pari()


func _online_hash() -> int: return super() if _v() == null else [super(), _v().board.finestre, _v().lame, _v().torrette].hash()
func _online_sincronizza_pedine() -> void: super(); _pari()


## In due al computer il colpo della torretta e arrivato mentre si passava il mouse: chi si siede vede quanto gli ha tolto.
func _show_side(instant: bool) -> void:
	var colpi := passati.filter(func(e: Dictionary) -> bool: return e.type == "turret" and e.hit)
	super(instant); _pari()
	for e in colpi: _pop(pieces[e.target].position, "TORRETTA -%d" % (e.damage + e.absorbed), ROSSO)


## Un colpo della torretta puo chiudere la partita: si vede prima del riepilogo.
func _chiude(ev: Array[Dictionary]) -> void:
	if not ev.any(func(e: Dictionary) -> bool: return e.type == "turret"): await super(ev); return
	var g := game; busy = true; await _play(ev)
	if g == game: _finish()


## Vetri e torrette come stanno adesso per le regole, senza animazioni.
func _pari() -> void:
	if _v() == null: return
	if _vetrate() != null: _vetrate().mostra(map.board as TavolaCarte)
	for c in gadget._torrette.keys(): if not _v().torrette.has(c): gadget.via_torretta(c)
	for c in _v().torrette: gadget.torretta(c, Vector2i(0, 1), true, _di_chi(_v().torrette[c].team))


func _di_chi(t: int) -> Color: return DI_CHI[0 if t == viewer else 1]


func _altri_occhi() -> Array[Callable]:
	var out := super()
	if _v() != null and _v().torrette.values().any(func(t: Dictionary) -> bool: return t.team == viewer): out.append(func(c: Vector2i) -> bool: return _v().torretta_vede(viewer, c))
	return out


# --- comandi

func _posso() -> bool: return _v() != null and _my_turn() and _scelto() != null and _scelto().team == viewer


func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and not ev.echo and not cover.visible:
		if ev.keycode == KEY_X and not _vetro().is_empty(): _agisci(_vetro()); return
		if ev.keycode == KEY_Z and _da_scavalcare() != BattagliaTattica.NESSUNA: _agisci({type = "climb", unit = selected, to = _da_scavalcare()}); return
	super(ev)


## Quella sotto il mouse, se no la prima.
func _oltre(celle: Array[Vector2i]) -> Vector2i: return BattagliaTattica.NESSUNA if celle.is_empty() else (hover if hover in celle else celle[0])
func _da_scavalcare() -> Vector2i: return _oltre(_v().scavalcabili(_scelto())) if _posso() else BattagliaTattica.NESSUNA


func _vetro() -> Dictionary:
	if not _posso(): return {}
	var r := _v().ripulibili(_scelto()); var f := _v().fragili(_scelto())
	if not r.is_empty() and (f.is_empty() or hover in r): return {type = "clear", unit = selected, to = _oltre(r)}
	return {type = "smash", unit = selected, to = _oltre(f)} if not f.is_empty() else {}


func _agisci(a: Dictionary) -> void: _annulla(); in_uso = -1; sopprime = false; _scelta_aperta = false; _ag().ui_click(); await _act(a)


## Il clic oltre una finestra fa la cosa che serve: spacca, pulisce, scavalca. Dove si arriva anche a piedi, ci si va a piedi.
func _azione(c: Vector2i) -> Dictionary:
	var a := super(c)
	if not a.is_empty() or not _posso() or _foe(c) != null or _mine(c) >= 0: return a
	var u := _scelto()
	if not _v().tiro_torretta(u, c).is_empty(): return {type = "turret_shot", unit = u.id, to = c}
	if reach.has(c) or not _v().finestre_vicine(u).has(c): return a
	if c in _v().fragili(u): return {type = "smash", unit = u.id, to = c}
	if c in _v().ripulibili(u): return {type = "clear", unit = u.id, to = c}
	return {type = "climb", unit = u.id, to = c} if c in _v().scavalcabili(u) else {}


func _gesto(a: Dictionary) -> void: if a.type not in ["smash", "clear", "climb"]: super(a)   # si muovono insieme agli eventi


# --- eventi

func _applica(a: Dictionary) -> Array[Dictionary]:
	var ev := super(a)
	if ev.any(func(e: Dictionary) -> bool: return e.type == "ferro"): _con_carta = true   # la cassa non era vuota
	return ev


## Il vetro rotto da un colpo cade quando il colpo parte, non prima.
func _play(events: Array[Dictionary]) -> void:
	var g := game; var resto: Array[Dictionary] = []
	for i in events.size():
		var e := events[i]
		if e.type not in PROPRI: resto.append(e); continue
		if not resto.is_empty(): await super(resto); resto = []
		if g != game: return
		if e.type == "smash" and e.get("colpo", false):
			var j := i + 1
			while j < events.size() - 1 and events[j].type == "smash": j += 1
			if j < events.size() and events[j].type in ["shot", "suppress", "barrel", "camera_shot"]: e.aspetta = Pedina.MIRA + 0.05
		await _mostra_proprio(e, viewer in e.seen_by)
		if g != game: return
	if not resto.is_empty() or events.is_empty(): await super(resto)
	elif g == game: _versi(); _fog(); _ricorda(); _terreno()


func _rumore_di(nome: String, dove: Vector3, db := 0.0) -> void:
	if nome.begins_with("mat_"): suoni.suona(nome, dove, db)
	else: _ag().suona(nome, dove, rig.goal, db)


func _mostra_proprio(e: Dictionary, seen: bool) -> void:
	var g := game; var p: Pedina = pieces[e.unit] if e.get("unit", -1) >= 0 else null; var su := p != null and p.visible; var d := Mappa.at(e.to) if e.has("to") else p.position
	match e.type:
		"smash": await _si_rompe(e, p)
		"clear":
			if not seen or not su: for i in 3: _vetrate().pulisci(e.from, e.to, i)
			else:
				p.face(e.to - e.from); rig.look(p.position); (p as PedinaSuperstite).ripulisci(); var prima := 0.0
				for i in 3:
					await _aspetta(GestiZombie.PASSATE[i] - prima); prima = GestiZombie.PASSATE[i]
					if g != game: return
					_rumore_di("vetro_raschia_%d" % (i % 2 + 1), _vetrate().centro(e.from, e.to), -3.0); _vetrate().pulisci(e.from, e.to, i)
				_pop(_vetrate().centro(e.from, e.to), "TELAIO PULITO", VETRO); await _aspetta(0.35)
		"climb":
			if not seen: p.step(e.to, false); return
			if not su: p.visible = true
			rig.look(p.position); _rumore_di("scavalca", p.position); await (p as PedinaSuperstite).scavalca(e.to)
			if g != game: return
			if _vetrate().stato(e.from, e.to) == Finestre.Stato.SCHEGGE: _rumore_di("passo_vetro_%d" % randi_range(1, 3), p.position)
			_ag().passo(p.position, rig.goal); p.rest(map.board); _fog()
		"ferro": await _trova_ferro(e, p, seen and su)
		"spenta":
			_rumore_di("mat_asse", p.position); _pop(p.position + Vector3(0, 0.3, 0), "%s ROTTA" % Arsenale.voce(e.quale).nome.to_upper(), ROSSO); await _aspetta(0.5)
		"adrenalina":
			if seen and su: _rumore_di("orde_adrenalina", p.position); effetti.aura(p.position, CartaVista.colore(Carte.Id.ADRENALINA)); _pop(p.position, "+%d AZIONE" % Carte.ADRENALINA_AZIONI, VERDE); await _aspetta(0.5)
		"turret_up": rig.look(d); _rumore_di("orde_torretta_su", d, 1.0); gadget.torretta(e.to, e.verso, false, _di_chi(e.team)); _fog(); _avvisa("La tua torretta: %d colpi, uno a fine turno" % Carte.TORRETTA_COLPI if e.team == viewer else "Torretta nemica: sparale, o spegnila da accanto"); await _aspetta(1.1)
		"turret": await _raffica(e)
		"turret_shot": await _colpo_al_barile(e)
		"turret_out":
			_rumore_di("orde_torretta_giu", d, -2.0); if e.perche == "colpita": effetti.polvere(d, 1.0); _rumore_di("mat_lamiera", d)
			gadget.via_torretta(e.to); _fog(); _pop(d, {secco = "A SECCO", colpita = "TORRETTA DISTRUTTA", spenta = "TORRETTA SPENTA"}[e.perche], GIALLO if e.perche == "secco" else ROSSO); await _aspetta(0.45)


func _si_rompe(e: Dictionary, p: Pedina) -> void:
	var g := game; var v := _vetrate(); var d := v.centro(e.from, e.to)
	var cade := func(forza: float) -> void: v.rompi(e.from, e.to, e.stato, forza); _rumore_di("vetrata_%d" % randi_range(1, 3), d)
	if e.has("aspetta"): get_tree().create_timer(e.aspetta).timeout.connect(func() -> void: if g == game: cade.call(1.5)); return
	if e.get("colpo", false): cade.call(1.0); await _aspetta(0.05); return
	if p.visible:
		p.face(e.to - e.from); rig.look(p.position); (p as PedinaSuperstite).rompi(); await _aspetta(GestiZombie.CALCIO)
		if g != game: return
		rig.scossa(0.25)
	cade.call(1.0)
	if not p.visible: _pop(d, "VETRO ROTTO", Color(0.85, 0.88, 0.9))
	await _aspetta(0.45)


## Del nemico si sa solo se lo si vede.
func _trova_ferro(e: Dictionary, p: Pedina, si_vede: bool) -> void:
	var g := game; var a: Dictionary = Arsenale.voce(e.quale); var mia := Battle.lato(e.unit) == viewer
	if mia: _rumore_di("equipaggiamento", p.position, 2.0); _pop(Mappa.at(e.to), a.nome.to_upper(), AMBRA); _avvisa("%s: %s. K per usarla da vicino" % [a.nome, Arsenale.IN_PARTITA[e.quale].dice]); await _aspetta(0.9)
	elif apertura.attiva: await apertura.coperta(p.position)
	if g != game: return
	apertura.chiudi()
	if not si_vede: return
	effetti.aura(p.position, AMBRA if mia else ROSSO); (p as PedinaSuperstite).ammira(e.quale)
	if not mia: _pop(p.position, a.nome.to_upper(), ROSSO); _avvisa("Il nemico ha trovato: " + a.nome)
	await _aspetta(0.7)


func _raffica(e: Dictionary) -> void:
	var g := game; var t := pieces[e.target]; var su := t.visible; var qui := Mappa.at(e.to); var mira := t.position + Vector3(0, 0.95, 0)
	gadget.torretta(e.to, Vector2i(0, 1), true, _di_chi(e.team)); gadget.punta(e.to, t.position); rig.look((qui + t.position) / 2 if su else qui); await _aspetta(0.25)
	if g != game or not gadget._torrette.has(e.to): return
	var da := gadget.bocca(e.to); var dir := (mira - da).normalized(); _rumore_di("orde_torretta", qui); effetti.sparo(da, dir, 0.8); gadget.rinculo(e.to); _autore = -1
	if not e.hit: _pop(t.position if su else qui, "MANCATO", Color(0.85, 0.88, 0.9)); await _aspetta(0.4); return
	if su: _colpito_da(e.target, "leggera", dir, e.damage)
	if su and e.damage > 0: sangue.colpo(mira, dir, "leggera", 1.0, e.damage / 3.0, true, _chi_vede(e.target)); sangue.ferite[e.target] = 1.0
	if t.hp > 0 and t.hp <= e.damage: _muore_ora(e.target)
	t.hp -= e.damage; scudi[e.target] -= e.absorbed; _lamenta(e.target, e.damage); _parato = e.absorbed; _pop(t.position, "-%d" % e.damage, ROSSO); _parato = 0; await _aspetta(0.45)


func _nuovo(e: Dictionary, seen: bool) -> void:
	if e.type == "bleed" and e.get("schegge", false) and seen: _pop(pieces[e.unit].position + Vector3(0, 0.7, 0), "SCHEGGE", VETRO)
	if e.type != "knife" or e.get("quale", -1) < 0: await super(e, seen); return
	var a := pieces[e.unit] as PedinaSuperstite; var x := pieces[e.target]; var g := game; var d := x.cell - a.cell; var dir := (x.position - a.position).normalized(); var ascia: bool = e.quale == Arsenale.Arma.ASCIA; var su := x.visible
	a.face(d); rig.look((a.position + x.position) / 2 if a.visible else x.position); a.colpisci(e.quale); _autore = e.unit; await _aspetta(GestiZombie.COLPO)
	if g != game: return
	_rumore_di("ferro_ascia" if ascia else "ferro_colpo", x.position, 1.0)
	if su and ascia: smembra.ascia(e.target)
	if su: _colpito_da(e.target, "pesante" if ascia else "leggera", dir, e.damage)
	if su and e.damage > 0: sangue.colpo(x.position + Vector3(0, 1.0, 0), dir if a.visible else Vector3.ZERO, "leggera", 1.6 if ascia else 1.0, e.damage / 3.0, true, _chi_vede(e.target)); sangue.ferite[e.target] = 1.0
	if x.hp > 0 and x.hp <= e.damage: _muore_ora(e.target)
	x.hp -= e.damage; scudi[e.target] -= e.absorbed; _lamenta(e.target, e.damage); _parato = e.absorbed; _pop(x.position, "-%d" % e.damage, ROSSO); _parato = 0; rig.scossa(0.35)
	if e.get("stordito", false): _pop(x.position + Vector3(0, 0.4, 0), "STORDITO: -1 AZIONE", GIALLO)
	elif e.spalle: _pop(x.position + Vector3(0, 0.4, 0), "DI SORPRESA", GIALLO)
	await _aspetta(0.6)
	if g == game: a.rest(map.board); a.face(d)


func _causa(e: Dictionary) -> String: return "PALLINI -%d" % (e.damage + e.absorbed) if e.get("causa") == "pallini" else super(e)


func _effetto_carta(e: Dictionary, p: Pedina, dove: Vector3) -> void:
	if e.id != Carte.Id.TORRETTA: await super(e, p, dove); return
	if p.visible: p.face(Vector2i(e.to) - p.cell); p.fruga(); await _aspetta(0.4)


# --- interfaccia

func _build_ui() -> void:
	super()
	var r := _posto_tasto(4); r.position.y -= 124; _bottone(vetro_btn, r, func() -> void: if not _vetro().is_empty(): _agisci(_vetro()), _disegna_vetro, _spiega_vetro)
	r = _posto_tasto(3); r.position.y -= 124; _bottone(scavalca_btn, r, func() -> void: if _da_scavalcare() != BattagliaTattica.NESSUNA: _agisci({type = "climb", unit = selected, to = _da_scavalcare()}), _disegna_scavalca, _spiega_scavalca)
	vetro_btn.visible = false; scavalca_btn.visible = false; ui.move_child(cover, -1)


func _schegge(c: Vector2i) -> bool: return c != BattagliaTattica.NESSUNA and _scelto() != null and (map.board as TavolaCarte).finestra(_scelto().cell, c) == Finestre.Stato.SCHEGGE
func _disegna_vetro() -> void: _targa(vetro_btn, "PULISCI" if _vetro().get("type", "") == "clear" else "ROMPI", "X", VETRO, false)
func _disegna_scavalca() -> void: _targa(scavalca_btn, "SCAVALCA", "Z", ROSSO if _schegge(_da_scavalcare()) else VERDE, false)
func _spiega_vetro() -> void: var a := _vetro(); if not a.is_empty(): _ag().ui_hover(); info.visible = true; info.text = _dice_vetro(a.type, a.to)
func _spiega_scavalca() -> void: if _da_scavalcare() != BattagliaTattica.NESSUNA: _ag().ui_hover(); info.visible = true; info.text = _dice_vetro("climb", _da_scavalcare())


func _dice_vetro(tipo: String, c: Vector2i) -> String:
	match tipo:
		"smash": return "ROMPI IL VETRO col piede di porco: 1 azione, via anche le schegge. Fa rumore" if _v().ferro(_scelto()) == Arsenale.Arma.PIEDE else "ROMPI IL VETRO: 1 azione, fa rumore. Restano le schegge"
		"clear": return "TOGLI LE SCHEGGE: 1 azione, senza rumore. Poi si passa senza tagliarsi"
	return "SCAVALCA: 1 azione. SCHEGGE: %d%% di tagliarsi e perdere sangue" % Finestre.TAGLIO if _schegge(c) else "SCAVALCA: 1 azione"


func _disegna_taglio() -> void:
	var q := _v().ferro(_scelto()) if _v() != null and _scelto() != null else -1
	if q < 0: super()
	else: _targa(taglio, FERRI[q], "K", LAMA, false)


func _dice(x: UnitaCarte) -> String:
	var u := _scelto(); var q := _v().ferro(u)
	if q < 0: return super(x)
	return "%s SU %s: danno %d%s, non sbaglia, %d azione%s" % [Arsenale.voce(q).nome.to_upper(), NAMES[x.role].to_upper(), _v().lama_piena(u, x), ", DI SORPRESA" if Coltello.di_sorpresa(u, x) else "", Coltello.COSTO, ", gli toglie un'azione" if q == Arsenale.Arma.MAZZA else ""]


func _effetti(u: UnitaCarte, prima := "") -> String:
	var t := super(u, prima)
	if _v() == null or u.team != viewer or _v().ferro(u) < 0: return t
	var l: Dictionary = _v().lame[u.id]; return (t + " " if t != "" else prima) + FERRI[l.quale] + (" x%d" % l.dura if l.dura > 0 else "")


func _zona_carta(id: int, c: Vector2i) -> Dictionary:
	if id != Carte.Id.TORRETTA: return super(id, c)
	var z := {}
	for q in Carte.area(c, Carte.TORRETTA_GITTATA, map.board): if (q - c).length_squared() <= Carte.TORRETTA_GITTATA ** 2 and map.board.has_line_of_sight(c, q): z[q] = 3
	z[c] = 2; return z


func _altri_segni(u: UnitaCarte, segni_mappa: Dictionary) -> void:
	super(u, segni_mappa)
	if _v() == null: return
	for c in _v().finestre_vicine(u): if not segni_mappa.has(c) and not battle._is_occupied(c): segni_mappa[c] = 2
	for c in _v().torrette: if not _v().tiro_torretta(u, c).is_empty(): segni_mappa[c] = 4


func _refresh() -> void:
	super()
	var libero := _posso() and not cover.visible and not _scelta_aperta and tipo_scelto < 0
	vetro_btn.visible = libero and not _vetro().is_empty(); scavalca_btn.visible = libero and _da_scavalcare() != BattagliaTattica.NESSUNA; vetro_btn.queue_redraw(); scavalca_btn.queue_redraw()
	if not _posso() or in_uso >= 0 or sopprime or fase != Fase.NIENTE or mette_cane or ordina or tipo_scelto >= 0: return
	var u := _scelto(); var a := _azione(hover); var f := _foe(hover) as UnitaCarte
	match a.get("type", ""):
		"smash", "clear", "climb": info.visible = true; info.text = _dice_vetro(a.type, hover); return
		"turret_shot": info.visible = true; info.text = "SPARA ALLA TORRETTA: %d%%, al posto del tiro" % _v().tiro_torretta(u, hover).chance; return
		"disarm": if _v().torrette.has(hover): info.visible = true; info.text = "SPEGNI LA TORRETTA: " + ("gratis" if u.role == Unit.Role.ENGINEER else "1 azione"); return
	if _v().torrette.has(hover): var t: Dictionary = _v().torrette[hover]; info.visible = true; info.text = "%s: ancora %d colpi, spara entro %d caselle quando %s il turno" % ["La tua torretta" if t.team == viewer else "Torretta nemica", t.colpi, Carte.TORRETTA_GITTATA, "finisci" if t.team == viewer else "il nemico finisce"]; return
	if f == null or battle.preview_shot(u, f).is_empty(): return
	if _v().ferro(u) >= 0: info.text = info.text.replace("oppure COLTELLO (K): %d" % Coltello.pieno(u, f), "oppure %s (K): %d" % [FERRI[_v().ferro(u)], _v().lama_piena(u, f)])
	if _v().a_pallini(u):
		var chi := _v().pallini(u, f, viewer); var amici := chi.filter(func(x: Unit) -> bool: return x.team == viewer).size()
		if not chi.is_empty(): info.text += "   PALLINI: -%d a %d vicin%s" % [Carte.PALLINI, chi.size(), "o" if chi.size() == 1 else "i"] + (", ANCHE DEI TUOI" if amici > 0 else "")


## Le finestre a portata dicono come stanno.
func _draw_over() -> void:
	super()
	if not _posso() or cover.visible or decisivo.attivo or apertura.attiva or _vetrate() == null: return
	var v := _v().finestre_vicine(_scelto())
	for c in v:
		var d := _vetrate().centro(_scelto().cell, c) + Vector3(0, 0.35, 0)
		if not rig.cam.is_position_behind(d): _scritta(["VETRO", "VETRO CREPATO", "SCHEGGE", "VARCO"][v[c]], rig.cam.unproject_position(d), ROSSO if v[c] == Finestre.Stato.SCHEGGE else VETRO, 12)
