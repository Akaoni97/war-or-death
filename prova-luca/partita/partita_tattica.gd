extends "res://partita/partita_carte.gd"
## IL GIOCO, con trappole, guardia, barili, barricate, rumore, ferite, zaini, fuoco e arma speciale.
## Regole: carte/battaglia_tattica.gd. Modelli a terra: effetti/terreno.gd. Qui comandi, scritte e animazioni.

const ROSSO := Color(1, 0.3, 0.2)
const GIALLO := Color(1, 0.8, 0.35)
const AZZURRO := Color(0.6, 0.85, 1)
const NUOVE := ["trap", "found", "disarm", "guard", "suppress", "barrel", "boom", "force", "broken", "bleed", "bandage", "noise", "loot", "weapon", "armed", "cover", "camera", "camera_take", "camera_shot", "camera_down", "medica", "quadro", "knife", "alarm", "react", "reacted", "prosegue", "push", "prende", "spento", "scia", "vampa", "allaga", "scossa", "c4", "varco", "ascia", "inginocchia", "rialza", "interrotto", "stabilizza"]
const RIPARI := {p_cassa_m = "Cassa di legno", p_pallet_m = "Bancale di sacchi", p_scrivania_m = "Scrivania", p_server_m = "Armadio server", p_scaffale_m = "Scaffale", p_scaffale_corto_m = "Scaffale", p_faro_m = "Faro", p_lampione_m = "Lampione", p_frutta_m = "Banco della frutta",
	p_bancarella_m = "Banco del mercato", p_serbatoio_m = "Serbatoio dell'acqua", p_mattoni_m = "Bancale di mattoni", p_frigo_rotto_m = "Frigorifero", p_lavatrice_m = "Lavatrice", p_moto_m = "Motorino", p_munizioni_m = "Casse di munizioni", p_carretto_m = "Carro",
	p_cubicolo_m = "Postazione", p_ribaltata_m = "Scrivania ribaltata", p_bancone_m = "Bancone", p_banconeA_m = "Bancone", p_tavolo_m = "Tavolo riunioni", p_libreria_m = "Libreria", p_divano_m = "Divano", p_vaso_m = "Fioriera", p_schedario_m = "Schedario", p_fotocopiatrice_m = "Fotocopiatrice", p_distributore_m = "Distributore", p_scatoloni_m = "Scatoloni",
	p_letto_m = "Letto", p_letto_giu_m = "Letto ribaltato", p_barella_m = "Barella", p_operatorio_m = "Tavolo operatorio", p_armadio_m = "Armadio dei farmaci", p_monitor_m = "Respiratore", p_farmaci_m = "Scaffale dei farmaci", p_banco_farmacia_m = "Banco della farmacia", p_accettazione_m = "Accettazione", p_sedie_m = "Sala d'attesa",
	p_corsiaA_m = "Corsia", p_corsiaB_m = "Corsia", p_corsiaC_m = "Corsia"}
static var file := "user://opzioni.cfg"        # dove si ricorda la spiegazione gia letta; le prove lo cambiano
var terreno := Terreno.new()
var tasti: Array[Button] = []                  # guardia, sopprimi, benda
var sopprime := false                          # sceglie chi sopprimere
var spiega := PanelContainer.new()
var _avviso := Label.new()
var _avviso_tw: Tween
const ATTACCHI := ["shot", "suppress", "card", "boom", "varco", "ascia"]
var _crolli: Array[Dictionary] = []            # eventi "cover" non ancora mostrati
var _invece := ""                              # scritta al posto di "MANCATO"


func _ready() -> void:
	add_child(terreno); super()


func start(vs_cpu: bool) -> void:
	sopprime = false; spiega.visible = false; terreno.pulisci(); super(vs_cpu)


func _b() -> BattagliaTattica: return battle as BattagliaTattica


# --- comandi

func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and not ev.echo and not cover.visible:
		if ev.keycode == KEY_ESCAPE and sopprime: sopprime = false; _refresh(); return
		for i in 3: if ev.keycode == [KEY_G, KEY_R, KEY_B][i]: _tasto(i); return
	super(ev)


func _puo_tasto(i: int) -> bool:
	var u := _scelto()
	if _b() == null or not _my_turn() or u == null or u.team != viewer or not _b()._puo(u): return false
	return not u.has_shot if i == 0 else (not _b().sopprimibili(u).is_empty() if i == 1 else u.sangue > 0)


func _tasto(i: int) -> void:
	if not _puo_tasto(i): return
	in_uso = -1; _ag().ui_click()
	if i == 1: sopprime = not sopprime; _refresh(); return
	sopprime = false; await _act({type = ["guard", "", "bandage"][i], unit = selected})


func _select(id: int) -> void: sopprime = false; super(id)
func _scegli_carta(i: int) -> void: sopprime = false; await super(i)


func _click(c: Vector2i) -> void:
	if sopprime and _my_turn():
		var f := _foe(c); sopprime = false
		if f != null and f in _b().sopprimibili(_scelto()): await _act({type = "suppress", unit = selected, target = f.id})
		else: _refresh()
		return
	await super(c)


func _gesto(a: Dictionary) -> void:
	super(a)
	if a.type in ["disarm", "loot", "force"]: pieces[a.unit].face(a.to - pieces[a.unit].cell); pieces[a.unit].fruga()
	elif a.type == "medica": pieces[a.unit].face(pieces[a.target].cell - pieces[a.unit].cell); pieces[a.unit].soccorre()
	elif a.type == "bandage": pieces[a.unit].fruga()


## Si puo morire nel proprio turno: trappole, fuoco, guardie.
func _act(a: Dictionary) -> void:
	var g := game; await super(a)
	if g == game and not battle.is_over and selected >= 0 and not _scelto().is_alive(): _select_next()


func _azione(c: Vector2i) -> Dictionary:
	if _b() != null and _my_turn() and selected >= 0:
		for x in _b().medicabili(_scelto()): if x.cell == c: return {type = "medica", unit = selected, target = x.id}   # da vicino a mano: i dardi si tengono per chi e lontano
	var a := super(c)
	if not a.is_empty() or _b() == null or not _my_turn() or selected < 0: return a
	var u := _scelto()
	if c in _b().disinnescabili(u): return {type = "disarm", unit = u.id, to = c}
	if c in _b().frugabili(u): return {type = "loot", unit = u.id, to = c}
	if not _b().tiro_barile(u, c).is_empty(): return {type = "barrel", unit = u.id, to = c}
	if not reach.has(c) and c in _b().sfondabili(u): return {type = "force", unit = u.id, to = c}
	return {}


# --- cosa si vede

## In due al computer il turno si apre qui: cio che e successo a inizio turno non e passato da _play.
func _show_side(instant: bool) -> void:
	if _b() != null and scudi.size() == pieces.size(): for u: UnitaCarte in battle.units: pieces[u.id].hp = u.hp; scudi[u.id] = u.scudo
	super(instant); _terreno()
	for e in passati:
		if viewer not in e.seen_by: continue
		if e.type == "hurt": _pop(pieces[e.unit].position, _causa(e), ROSSO)
		elif e.type == "weapon": _arriva_arma(e)
	passati = [] as Array[Dictionary]


## Porta i modelli a terra al passo con quello che sa chi guarda.
func _terreno() -> void:
	var b := _b()
	if b == null or decisivo.attivo: return
	var v := {}; var tav := map.board as TavolaCarte; var viste := {}
	for c in b.trappole: if b.trappole[c].team == viewer: viste[c] = true
	viste.merge(b.trappole_note[viewer])
	for c: Vector2i in viste:
		if not b.trappole.has(c): continue
		var t: Dictionary = b.trappole[c]; var mia: bool = t.team == viewer
		if t.tipo == Carte.Id.CLAYMORE: v[["claymore", c, mia]] = [terreno.claymore, [c, mia]]
		else: v[["filo", t.celle[0], mia, t.celle.size()]] = [terreno.filo, [t.celle, mia]]
	for c: Vector2i in b.zaini_noti[viewer]: if not _in_piedi(c): v[["zaino", c]] = [terreno.zaino, [c]]
	if b.arma_cella != BattagliaTattica.NESSUNA: v[["arma", b.arma_cella]] = [terreno.arma, [b.arma_cella]]
	for k in b.sbarre_note[viewer]: if tav.barricate.has(k): v[["barricata", tav.barricate[k][0]]] = [terreno.barricata, [tav.barricate[k]]]
	for c in tav.fuoco: if b._vede(viewer, c): v[["fuoco", c]] = [terreno.fuoco, [c]]
	_altre_cose(v); terreno.mostra(v)
	if suoni != null: suoni.fiamme = tav.fuoco.keys()
	for c in map.barili_vista: map.barili_vista[c].visible = tav.barili.has(c)


## Per chi aggiunge cose a terra (partita_telecamera.gd).
func _altre_cose(_v: Dictionary) -> void: pass


## Lo zaino di chi sta per cadere compare quando e caduto.
func _in_piedi(c: Vector2i) -> bool: return pieces.any(func(p: Pedina) -> bool: return p.visible and p.cell == c and p.posa != "morto" and not battle.get_unit(p.unit_id).is_alive())


# --- eventi

func _perde(id: int) -> bool: return (battle.get_unit(id) as UnitaCarte).sangue > 0


## Il fuoco brucia e basta. L'emorragia gocciola ai piedi.
func _sanguina(e: Dictionary) -> void:
	match e.get("causa", ""):
		"fuoco", "vampata", "scossa": pass
		"sangue": sangue.gocciola(pieces[e.unit].position, _chi_vede(e.unit))
		_: super(e)


func _causa(e: Dictionary) -> String: return "%s -%d" % ["EMORRAGIA" if e.get("causa") == "sangue" else "FUOCO", e.damage + e.absorbed]


func _play(events: Array[Dictionary]) -> void:
	var g := game
	for i in events.size():
		var e := events[i]
		if g != game: return
		if e.type in ATTACCHI: _crolli = _dopo(events, i)
		if e.type in NUOVE: await _nuovo(e, viewer in e.seen_by)
		else:
			if e.type == "shot": await _prima_del_colpo(e)
			if g != game: return
			if e.get("trapassa", false) and viewer in e.seen_by and pieces[e.unit].visible: _pop(pieces[e.unit].position + Vector3(0, 0.35, 0), "TRAPASSATO", GIALLO)
			if e.type == "hurt" and e.has("causa") and viewer in e.seen_by and pieces[e.unit].visible: _pop(pieces[e.unit].position + Vector3(0, 0.35, 0), _causa(e).get_slice(" -%d" % (e.damage + e.absorbed), 0), Color(1, 0.55, 0.3))
			await super([e] as Array[Dictionary])
		if g != game: return
		if e.type in NUOVE or e.type in ["card", "turn", "eliminated"]: _terreno()
	if g == game: _terreno()


## I ripari che cedono per questo attacco: si rompono mentre arrivano i colpi, non quando tocca al loro evento.
static func _dopo(events: Array[Dictionary], i: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for k in range(i + 1, events.size()):
		if events[k].type in ATTACCHI: break
		if events[k].type == "cover" and not events[k].get("domino", false): out.append(events[k])   # il domino viene dopo, uno alla volta
	return out


## Cede al secondo proiettile della raffica: gli altri passano gia attraverso.
func _arriva(i: int, n: int, e: Dictionary) -> void:
	if i != mini(1, n - 1): return
	var qui := battle.get_unit(e.target).cell; var fatti := []
	for c in _crolli.duplicate(): if c.to not in fatti and c.celle.any(func(q: Vector2i) -> bool: return (q - qui).length_squared() == 1): fatti.append(c.to); _crolla(c)


func _scoppiato() -> void: for c in _crolli.duplicate(): _crolla(c)


func _crolla(e: Dictionary) -> void:
	_crolli.erase(e)
	if effetti.danni != null: effetti.danni.rovina(e.celle, 3 if e.giu else mini(e.colpi, 2), Mappa.at(e.da))
	effetti.polvere(_centro(e), 1.7 if e.giu else 0.9); rig.scossa(0.35 if e.giu else 0.15)


func _centro(e: Dictionary) -> Vector3:
	var d := Vector3.ZERO; for c in e.celle: d += Mappa.at(c) / e.celle.size()
	return d


func _prima_del_colpo(e: Dictionary) -> void:
	var a := pieces[e.unit]
	if e.get("guardia", false): _pop(a.position if a.visible else pieces[e.target].position, "GUARDIA!", GIALLO); await get_tree().create_timer(0.35).timeout
	elif e.get("spalle", false) and e.hit: _pop(pieces[e.target].position + Vector3(0, 0.4, 0), "ALLE SPALLE", GIALLO); await get_tree().create_timer(0.35).timeout
	elif e.get("incrociato", false): _pop(pieces[e.target].position + Vector3(0, 0.4, 0), "FUOCO INCROCIATO", GIALLO); await get_tree().create_timer(0.35).timeout


func _aspetta(s: float) -> void: await get_tree().create_timer(s).timeout


func _nuovo(e: Dictionary, seen: bool) -> void:
	match e.type:
		"trap":
			var p := pieces[e.unit]; var clay: bool = e.tipo == Carte.Id.CLAYMORE; var su: bool = p.visible
			# chi inciampa non viene svelato: del filo si sa solo che e saltato
			var dove := Mappa.at(e.to) if su or clay else Mappa.at(e.celle[0]); rig.look(dove)
			if clay: suoni.suona("mat_claymore", dove); effetti.esplosione(dove); rig.scossa(0.8)
			else: suoni.suona("mat_filo", dove); effetti.polvere(dove, 0.8)
			if not clay: _avvisa("FILO A STRAPPO" + (": ci sei finito sopra" if Battle.lato(p.unit_id) == viewer else ": il nemico ci è finito sopra")); _autore = -1; await _aspetta(0.35); return   # ora tocca allo scoppio (boom)
			if su: _colpito_da(e.unit, "scoppio", Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU), e.damage)
			if p.hp > 0 and p.hp <= e.damage: _muore_ora(e.unit)
			p.hp -= e.damage; scudi[e.unit] -= e.absorbed
			_autore = -1; _lamenta(e.unit, e.damage)
			if su: _parato = e.absorbed; _pop(p.position, "-%d" % e.damage, ROSSO); _parato = 0
			if su and e.damage > 0:
				sangue.scoppio(p.position, dove, e.damage / 3.0, _chi_vede(e.unit))
				sangue.ferite[e.unit] = 1.0
			_avvisa("CLAYMORE" + (": ci sei finito sopra" if Battle.lato(p.unit_id) == viewer else ": il nemico ci è finito sopra")); await _aspetta(0.7)
		"found":
			if seen: _ag().suona("radio_click"); _terreno(); rig.look(Mappa.at(e.cells[0])); _pop(Mappa.at(e.cells[0]), "TRAPPOLA!", ROSSO); _parla("attenti", _vicino(Mappa.at(e.cells[0]), viewer)); await _aspetta(0.6)
		"disarm":
			if seen: _ag().suona("radio_click", Mappa.at(e.to), rig.goal); _parla("disinnesca", e.unit); _pop(Mappa.at(e.to), "DISINNESCATA", AZZURRO); await _aspetta(0.4)
		"guard":
			if seen and pieces[e.unit].visible: pieces[e.unit].pose("aim"); _ag().suona("radio_click"); _parla("guardia", e.unit); _pop(pieces[e.unit].position, "GUARDIA", GIALLO); await _aspetta(0.4)
		"suppress":
			_parla("fuoco", e.unit)
			for id in e.targets: _invece = "SOPPRESSO: -1 AZIONE"; await _shot({unit = e.unit, target = id, hit = false, damage = 0, absorbed = 0, sopprime = true, ancora = id != e.targets[-1]}); _invece = ""
		"barrel": _autore = e.unit; await _colpo_al_barile(e)
		"boom":
			var d := Mappa.at(e.to); rig.look(d); _terreno(); _ag().armi.granata(d, rig.goal); _centro_scoppio = d; effetti.esplosione(d); for c: Vector2i in e.get("celle", []): if c != e.to: effetti.esplosione(Mappa.at(c))
			_scoppiato(); rig.scossa(1.0); _fog(); await _aspetta(0.25)
		"force", "broken":
			var d := Mappa.at(e.to); _terreno(); suoni.suona("mat_crepa", d); _ag().suona_ritardato("mat_asse_1", 0.18, d, rig.goal); _ag().suona_ritardato("mat_asse_3", 0.34, d, rig.goal); effetti.polvere(d, 1.6); rig.scossa(0.4); _fog(); _pop(d, "BARRICATA GIÙ", GIALLO); await _aspetta(0.5)
		"cover":
			var d := _centro(e)
			if e in _crolli or e.get("domino", false): _crolla(e)   # di solito e gia successo, durante i colpi
			if e.giu: _fog(); _pop(d, "CROLLA!" if e.has("cade") else "RIPARO DISTRUTTO", ROSSO)
			else: _pop(d, "RIPARO %d/%d" % [e.colpi, Carte.RIPARO_REGGE], GIALLO)
			await _aspetta(0.3)
		"bleed":
			_pop(pieces[e.unit].position + Vector3(0, 0.4, 0), "FERITA", ROSSO); await _aspetta(0.4); _prima_ferita()
		"medica":
			var x := pieces[e.target]
			if seen: rig.look(x.position); _ag().suona("cura", x.position, rig.goal); _parla("cura", e.unit); _parla("curato", e.target, 1.0)
			x.hp += e.amount; sangue.ferite.erase(e.target)
			if seen: effetti.aura(x.position, VERDE); _pop(x.position, "+%d VITA" % e.amount if e.amount > 0 else "MEDICATO", VERDE); await _aspetta(0.5)
		"bandage":
			sangue.ferite.erase(e.unit)
			if seen: _ag().suona("cura", pieces[e.unit].position, rig.goal); effetti.aura(pieces[e.unit].position, VERDE); _pop(pieces[e.unit].position, "FERITA CHIUSA", VERDE); await _aspetta(0.4)
		"noise":
			if seen and not e.get("sparo", false): _ag().passo(Mappa.at(e.cell), rig.goal)
			if seen: _pop(Mappa.at(e.cell), "SPARO" if e.get("sparo", false) else "RUMORE", Color(0.85, 0.88, 0.9)); await _aspetta(0.35)
		"loot":
			if seen: _ag().suona("cassa", Mappa.at(e.to), rig.goal); rig.look(Mappa.at(e.to)); _pop(Mappa.at(e.to), "ZAINO", GIALLO); await _aspetta(0.4)
		"weapon": _arriva_arma(e); await _aspetta(1.2)
		"armed":
			_ag().suona("equipaggiamento", Mappa.at(e.cell), rig.goal); _avvisa("ARMA SPECIALE presa dalla squadra " + TEAM[Battle.lato(e.unit)]); if pieces[e.unit].visible: effetti.aura(pieces[e.unit].position, GIALLO)
			await _aspetta(0.6)


func _arriva_arma(e: Dictionary) -> void:
	var d := Mappa.at(e.cell); _terreno(); rig.look(d); _ag().suona("equipaggiamento"); effetti.onda(d, GIALLO, 2.0, 0.7)
	_avvisa("ARMA SPECIALE al centro: %d colpi da %d danni" % [Carte.ARMA_COLPI, Carte.ARMA_DANNO])


func _colpo_al_barile(e: Dictionary) -> void:
	var a := pieces[e.unit]; var d := Mappa.at(e.to) + Vector3(0, 0.5, 0); var dir := (d - a.position).normalized()
	a.impugna(false); a.face(Vector2i(e.to) - a.cell); a.pose("aim"); rig.look((a.position + d) / 2 if a.visible else d); if a.visible: _ag().armi.imbraccia(a.position, rig.goal)
	await _aspetta(0.35)
	_ag().spara(a.suono(), a.position, rig.goal, a.visible)
	if a.visible: _lampo(a, dir)
	effetti.impatto(d if e.hit else d + Vector3(0.6, -0.4, 0.4), dir, "terra"); await _aspetta(0.2)
	if not e.hit: _pop(d, "MANCATO", Color(0.85, 0.88, 0.9)); await _aspetta(0.4)
	a.rest(map.board); _ricarica(e.unit)


# --- l'arma speciale ha la sua voce e il suo lampo: chi l'ha appena usata ha un colpo in meno di prima

var _colpi_prima := {}       # soldato -> colpi speciali prima di questo comando

func _applica(a: Dictionary) -> Array[Dictionary]:
	_colpi_prima.clear(); for u: UnitaCarte in battle.units: _colpi_prima[u.id] = u.arma
	return super(a)

func _speciale(id: int) -> bool: return int(_colpi_prima.get(id, 0)) > (battle.get_unit(id) as UnitaCarte).arma


func _effetto_carta(e: Dictionary, p: Pedina, dove: Vector3) -> void:
	match e.id:
		Carte.Id.MOLOTOV:
			var da := dove + Vector3(0, 5, 0)
			if p.visible: p.face(Vector2i(e.to) - p.cell); da = p.position + Vector3(0, 1.2, 0)
			await effetti.lancio(da, dove + Vector3(0, 0.1, 0), Color(0.65, 0.35, 0.08)); suoni.suona("mat_vetro", dove); suoni.suona("mat_vampata", dove); effetti.onda(dove, Color(1, 0.5, 0.15, 0.9), 2.0, 0.4); rig.scossa(0.3); _terreno(); await _aspetta(0.5)
		Carte.Id.CLAYMORE, Carte.Id.FILO: p.face(Vector2i(e.to) - p.cell); p.fruga(); await _aspetta(0.5); _ag().suona("equipaggiamento", dove, rig.goal); _terreno(); await _aspetta(0.3)
		Carte.Id.BARRICATA: p.face(Vector2i(e.to) - p.cell); p.fruga(); await _aspetta(0.5); _ag().suona("cassa", dove, rig.goal); _ag().suona_ritardato("mat_asse_2", 0.16, dove, rig.goal); _terreno(); effetti.polvere(dove, 1.0); rig.scossa(0.2); _fog(); await _aspetta(0.4)
		_: await super(e, p, dove)


func _pop(p: Vector3, s: String, c: Color) -> void:
	if s == "MANCATO" and _invece != "": s = _invece; c = GIALLO
	super(p, s, c)


# --- la spiegazione della ferita, solo la prima volta

func _prima_ferita() -> void:
	var cfg := ConfigFile.new(); cfg.load(file)
	if not cfg.get_value("partita", "ferita_spiegata", false): spiega.visible = true


func _capito() -> void:
	spiega.visible = false; _ag().ui_click()
	var cfg := ConfigFile.new(); cfg.load(file); cfg.set_value("partita", "ferita_spiegata", true); cfg.save(file)


# --- interfaccia

func _build_ui() -> void:
	super()
	over.draw.connect(PercentoTiro.disegna.bind(self))   # dopo tutto il resto: si legge sempre
	for i in 3:
		var b := Button.new(); b.focus_mode = Control.FOCUS_NONE; b.pressed.connect(_tasto.bind(i)); b.draw.connect(_disegna_tasto.bind(i)); b.mouse_entered.connect(_spiega_tasto.bind(i)); b.mouse_exited.connect(_refresh)
		for k in ["normal", "hover", "pressed", "disabled", "focus"]: b.add_theme_stylebox_override(k, StyleBoxEmpty.new())
		_place(b, 1, 1, _posto_tasto(3 - i)); tasti.append(b)
	_avviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; _avviso.mouse_filter = Control.MOUSE_FILTER_IGNORE; _avviso.modulate.a = 0.0; _avviso.add_theme_font_override("font", Stile.TITOLI); _avviso.add_theme_font_size_override("font_size", 26); _avviso.add_theme_constant_override("outline_size", 10); _avviso.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85)); _avviso.add_theme_color_override("font_color", GIALLO)
	_place(_avviso, 0.5, 0, Rect2(-500, 146, 1000, 40))
	spiega.theme = Stile.tema(); var s := Stile.scatola(Stile.FONDO, ROSSO); s.set_content_margin_all(20); spiega.add_theme_stylebox_override("panel", s); spiega.visible = false
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 10); spiega.add_child(v)
	for r in [["FERITA APERTA", 26, ROSSO], ["Un colpo da %d danni o più può aprire una ferita (%d%%)." % [Battle.DAMAGE, Carte.SANGUE_PERCENTO], 17, Stile.CHIARO], ["Chi è ferito perde 1 vita all'inizio di ogni suo turno, per %d turni." % Carte.SANGUE_TURNI, 17, Stile.CHIARO], ["Per chiuderla: BENDA (tasto B, 1 azione), un kit medico o un dardo.", 17, Stile.CHIARO]]:
		var l := Label.new(); l.text = r[0]; l.add_theme_font_size_override("font_size", r[1]); l.add_theme_color_override("font_color", r[2]); v.add_child(l); if r[1] > 20: l.add_theme_font_override("font", Stile.TITOLI)
	var ok := Button.new(); ok.text = "HO CAPITO"; ok.focus_mode = Control.FOCUS_NONE; ok.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; ok.custom_minimum_size = Vector2(200, 42); ok.pressed.connect(_capito); v.add_child(ok)
	_place(spiega, 0.5, 0, Rect2(-290, 200, 580, 10)); ui.move_child(cover, -1)


## I tasti stanno in fila a sinistra di FINE TURNO: da = quanti posti piu in la.
func _posto_tasto(da: int) -> Rect2: return Rect2(-258 - da * 124, -78, 118, 54)


func _avvisa(t: String) -> void:
	if _avviso_tw != null: _avviso_tw.kill()
	_avviso.text = t; _avviso.modulate.a = 0.0; _avviso_tw = create_tween(); _avviso_tw.tween_property(_avviso, "modulate:a", 1.0, 0.15); _avviso_tw.tween_interval(2.2); _avviso_tw.tween_property(_avviso, "modulate:a", 0.0, 0.4)


func _disegna_tasto(i: int) -> void:
	var b := tasti[i]; var c: Color = [GIALLO, Color(1, 0.55, 0.2), VERDE][i]; var si := not b.disabled; var acceso := si and (b.is_hovered() or (i == 1 and sopprime))
	Stile.fascia(b, Rect2(Vector2.ZERO, b.size), c if si else Color(0.3, 0.32, 0.35), 12.0, Stile.FONDO.lerp(Color(c, 1), 0.28 if acceso else 0.08) if si else Stile.FONDO); var tinta := Stile.CHIARO if si else Color(0.5, 0.52, 0.55)
	Stile.centro(b, Stile.TITOLI, ["GUARDIA", "SOPPRIMI", "BENDA"][i], Vector2(b.size.x / 2, 28), 18, tinta); Stile.centro(b, Stile.PIANO, "GRB"[i], Vector2(b.size.x / 2, 45), 12, Color(c, 0.95) if si else tinta, 3)


func _spiega_tasto(i: int) -> void:
	_ag().ui_hover(); info.visible = true
	info.text = [("GUARDIA: 1 azione, al posto del tiro. Spari al primo morto che si avvicina a tiro, anche se lo vedi già (%d%%)" if _b() != null and _b().guardia_larga() else "GUARDIA: 1 azione, al posto del tiro. Spari al primo nemico che ti entra in vista e a tiro (%d%%, meno se è al riparo)") % (_scelto().mano_ferma(Carte.GUARDIA_PERCENTO) if _scelto() != null else Carte.GUARDIA_PERCENTO), "SOPPRIMI: 1 azione, al posto del tiro. Niente danni, il bersaglio avrà 1 azione in meno", "BENDA: 1 azione, chiude la ferita aperta"][i]


func _refresh() -> void:
	super()
	for i in tasti.size(): tasti[i].disabled = not _puo_tasto(i); tasti[i].queue_redraw()
	var b := _b(); var u := _scelto()
	if b == null or u == null or u.team != viewer or not _my_turn() or in_uso >= 0: return
	if sopprime:
		var m := {}
		for f in b.sopprimibili(u): m[f.cell] = 3
		var su := _foe(hover) as UnitaCarte
		if su != null and su in b.sopprimibili(u): for f in b.soppressi(u, su): m[f.cell] = 4
		reach = {}; map.set_marks(m); info.text = "SOPPRIMI: scegli il nemico. Esc annulla"; return
	var a := _azione(hover)
	match a.get("type", ""):
		"disarm": info.text = "DISINNESCA: " + ("gratis per il Genio" if u.role == Unit.Role.ENGINEER else "1 azione")
		"medica": info.text = "MEDICA %s: %s1 azione" % [NAMES[b.get_unit(a.target).role].to_upper(), ("+%d vita%s, " % [Soccorso.a_mano(u), " e ferma il sangue" if (b.get_unit(a.target) as UnitaCarte).sangue > 0 else ""]) if b.get_unit(a.target).hp < (b.get_unit(a.target) as UnitaCarte).max_hp else "ferma il sangue, "]
		"loot": info.text = "PRENDI UNA CARTA DALLO ZAINO: 1 azione"
		"force": info.text = "SFONDA LA BARRICATA col piede di porco: 1 azione" if _b().ha_piede(_scelto()) else "SFONDA LA BARRICATA: %d azioni" % Carte.SFONDA_COSTO
		"barrel":
			if a.has("come"): return   # la benzina a terra: partita_elementi.gd
			info.text = "SPARA AL BARILE: %d%%, %d danni in 3x3, amici compresi" % [b.tiro_barile(u, hover).chance, Carte.BARILE_DANNO]
			var m := _segni_base(); for c in b.area_granata(hover): m[c] = 4
			map.set_marks(m)
		"":
			var foe := _foe(hover); var tav := map.board as TavolaCarte; var tiro := foe != null and not b.tiro_noto(u, foe).is_empty()
			if tiro:
				var p := b.tiro_noto(u, foe); var dietro := b.trapassato(u, foe)
				if p.spalle: info.text += "   ALLE SPALLE (+%d compreso)" % Passante.ALLE_SPALLE
				if p.incrociato: info.text += "   FUOCO INCROCIATO"
				if tav.dall_alto(u.cell, foe.cell): info.text += "   DALL'ALTO"
				elif tav.dall_alto(foe.cell, u.cell): info.text += "   È PIÙ IN ALTO"
				if dietro != null: info.text += "   TRAPASSA: %d a %s" % [Passante.DANNO, NAMES[dietro.role].to_upper()]; var m := _segni_base(); m[dietro.cell] = 3; map.set_marks(m)
			if tiro and not tav.ripari(foe.cell, u.cell).is_empty(): info.text += "   IL RIPARO " + ("SARÀ DISTRUTTO" if tav.ripari(foe.cell, u.cell)[0].colpi >= Carte.RIPARO_REGGE - 1 else "REGGE")
			elif foe != null: pass
			elif tav.rompibili.has(hover): info.text = _riparo(tav.rompibili[hover]) + ("   " + info.text if b.casse.has(hover) else "")
			elif b.trappole_note[viewer].has(hover): info.text = "Trappola nemica: vai accanto per disinnescarla"
			elif b.trappola_di(viewer, hover): info.text = "La tua trappola"
			elif b.zaini_noti[viewer].has(hover): info.text = "Zaino di un caduto: vai accanto per prendere una carta"
			elif b.arma_cella == hover and hover != BattagliaTattica.NESSUNA: info.text = "ARMA SPECIALE: passaci sopra e la prendi. %d colpi da %d danni" % [b.arma_colpi, Carte.ARMA_DANNO]
			elif tav.barili.has(hover): info.text = "Barile esplosivo: mettiti a tiro e sparagli"
			elif tav.fuoco.has(hover) and b._vede(viewer, hover): info.text = "Fuoco: %d danno a chi ci entra o ci comincia il turno" % Carte.MOLOTOV_DANNO
			elif b.rumori[viewer].has(hover): info.text = "Da qui è arrivato un rumore: passi o uno sparo"
			elif map.dove(hover) != "": info.text += "   " + map.dove(hover)


func _riparo(o: Dictionary) -> String:
	var n: int = Carte.RIPARO_REGGE - o.colpi; return "%s: ripara ancora per %d attacc%s" % [RIPARI[o.nome], n, "o" if n == 1 else "hi"]


func _altri_segni(u: UnitaCarte, segni_mappa: Dictionary) -> void:
	for c in _b().disinnescabili(u) + _b().frugabili(u): segni_mappa[c] = 2
	for x in _b().medicabili(u): segni_mappa[x.cell] = 2
	for c: Vector2i in map.board.barili: if not _b().tiro_barile(u, c).is_empty(): segni_mappa[c] = 4


func _zona_carta(id: int, c: Vector2i) -> Dictionary:
	var z := {}; var u := _scelto()
	match id:
		Carte.Id.MOLOTOV: for q in _b().caselle_fuoco(c): z[q] = 4
		Carte.Id.FILO: 
			for q in _b().zona_filo(_b().caselle_filo(u.cell, c)): z[q] = 4   # fin dove scoppia
			for q in _b().caselle_filo(u.cell, c): z[q] = 2
		Carte.Id.BARRICATA: for q in (map.board as TavolaCarte).varco(u.cell, c, Carte.BARRICATA_LARGA): z[q[0]] = 2; z[q[1]] = 2
	return z


func _effetti(u: UnitaCarte, prima := "") -> String:
	var t: PackedStringArray = []; var p := super(u)
	if p != "": t.append(p)
	if u.arma > 0: t.append("ARMA x%d" % u.arma)
	if u.guardia: t.append("GUARDIA")
	if u.soppresso: t.append("SOPPRESSO")
	if u.sangue > 0: t.append("SANGUINA %d" % u.sangue)
	if prima != "" and u.team == viewer and u.ap > 0 and u.mosse > 0: t.append("SE SI MUOVE ANCORA FA RUMORE" if Passo.la_prossima(u) else "PASSO FELPATO")
	return prima + " ".join(t) if not t.is_empty() else ""


func _scheda(x: Unit) -> Dictionary:
	var d := super(x); var u := x as UnitaCarte
	if u == null or not u.is_alive(): return d
	if u.sangue > 0: d.nota = "SANGUINA %d" % u.sangue; d.nota_colore = Stile.POCA
	elif u.guardia: d.nota = "GUARDIA"; d.nota_colore = GIALLO
	elif u.arma > 0: d.nota = "ARMA x%d" % u.arma; d.nota_colore = GIALLO
	return d


func _draw_over() -> void:
	super()
	var b := _b()
	if b == null or cover.visible or scudi.size() < pieces.size(): return
	for c: Vector2i in b.rumori[viewer]: var p := rig.cam.unproject_position(Mappa.at(c) + Vector3(0, 0.9, 0)); over.draw_circle(p, 15, Color(0, 0, 0, 0.6), true, -1, true); over.draw_arc(p, 15, 0, TAU, 28, GIALLO, 2, true); Stile.centro(over, Stile.TITOLI, "?", p + Vector2(0, 8), 22, GIALLO)
	for c: Vector2i in b.zaini_noti[viewer]: _scritta("ZAINO" + (" x%d" % b.zaini[c].size() if b.zaini.has(c) else ""), rig.cam.unproject_position(Mappa.at(c) + Vector3(0.2, 0.75, 0.2)), GIALLO, 12)
	if b.arma_cella != BattagliaTattica.NESSUNA: _scritta("ARMA SPECIALE x%d" % b.arma_colpi, rig.cam.unproject_position(Mappa.at(b.arma_cella) + Vector3(0, 1.15, 0)), GIALLO, 14)
	for c: Vector2i in b.trappole_note[viewer]: if b.trappole.has(c) and b.trappole[c].celle[0] == c: _scritta("TRAPPOLA", rig.cam.unproject_position(Mappa.at(c) + Vector3(0, 0.7, 0)), ROSSO, 12)


# --- mappe a piani (mappe/quota.gd)

func _atmosfera() -> void:
	for c in segni: segni[c].position.y = Mappa.at(c).y + 0.03   # le cornici delle casse nascono prima dei piani
	if map is MappaFavela: var a := AmbienteFavela.new(); add_child(a); a.prepara(map)
	if map is MappaTrincee: var a := AmbienteTrincee.new(); add_child(a); a.prepara(map)
	if map is MappaAvamposto: var a := AmbienteAvamposto.new(); add_child(a); a.prepara(map)
	if map is MappaOspedale: var a := AmbienteOspedale.new(); add_child(a); a.prepara(map)
	super()


func _prossima_mappa() -> Array:
	match Mappa.scelta():
		"uffici": return ["favela", "Favela"]
		"favela": return ["trincee", "Trincee"]
		"trincee": return ["ospedale", "Ospedale"]
		"ospedale": return ["magazzino", "Magazzino"]
	return super()


## Il mouse sopra tetti e passerelle: vale il piano che si vede, non la strada che c'e sotto.
func _pick(m: Vector2) -> Vector2i:
	var b := map.board; var out: Vector2i = super(m)
	if b.quote.is_empty() or pieces.any(func(p: Pedina) -> bool: return p.visible and p.cell == out and _addosso(p, m)): return out
	var da := rig.cam.project_ray_origin(m); var v := rig.cam.project_ray_normal(m)
	for q in [4, 3, 2, 1, 0]:
		var h: Variant = Plane(Vector3.UP, q * Quota.MEZZO).intersects_ray(da, v)
		if h == null: continue
		var c := Vector2i(floori(h.x), floori(h.z))
		if b.in_bounds(c) and map.livello(c) == q: return c
		if b.in_bounds(c) and map.livello(c) > q and not b.ponti.has(c): return BattagliaTattica.NESSUNA   # la facciata di una casa
	return BattagliaTattica.NESSUNA


func _addosso(p: Pedina, m: Vector2) -> bool:
	var a := rig.cam.unproject_position(p.position); var c := rig.cam.unproject_position(p.position + Vector3(0, 1.2, 0)); return m.distance_to(Geometry2D.get_closest_point_to_segment(m, a, c)) < a.distance_to(c) * 0.24
