extends "res://partita/partita.gd"

## Autoload audio via nodo: i test caricano questo script prima degli autoload.
func _ag() -> Node: return get_node_or_null("/root/AudioGioco")
## IL GIOCO: la partita base (partita/partita.gd) con carte, casse e medico. In basso a destra la mano dell'operatore scelto (disegno: CartaVista).

const VERDE := Color(0.35, 1, 0.5)
const CARTA := Vector2(162, 229)     # misura di una carta in mano
var mano: Array[CartaVista] = []
var stato_mano := Label.new()
var in_mostra := CartaVista.new()    # la carta giocata o trovata, in grande
var tavola_pulita: TavolaCarte       # la mappa senza rifornimenti
var rifornite := {}                  # rifornimento -> modello sulla mappa
var _mostra_tw: Tween
var in_uso := -1              # carta scelta che aspetta un bersaglio
var scudi := PackedInt32Array()   # scudo mostrato, al passo con le animazioni
var segni := {}               # cassa -> riquadro luminoso a terra
var _parato := 0
var apertura := AperturaCassa.new()   # la scena delle casse (effetti/apertura_cassa.gd)
var in_arrivo := -1           # operatore la cui carta sta ancora girando: in mano non si vede
var _con_carta := false       # la cassa appena aperta ha dato una carta
var passati: Array[Dictionary] = []   # in due al computer: cosa e successo passando il turno, da mostrare a chi arriva
var _etichetta := Label.new()
var _oro := Pedina.glow(Color(1, 0.72, 0.2), 1.5)
var _grigio := Pedina.glow(Color(0.3, 0.32, 0.35), 1.0)


static func crea(tavola: TavolaCarte, sd: int, partenze: Array = START, casse_mappa: Array = Carte.CASSE, schiere: Array = [Battle.schiera(), Battle.schiera()], punti := {}) -> BattagliaTattica:
	var us: Array[Unit] = []
	for id in Battle.IN_SQUADRA * 2: us.append(UnitaCarte.new(id, Battle.lato(id), schiere[Battle.lato(id)][Battle.posto(id)], partenze[Battle.lato(id)][Battle.posto(id)]))
	Vista.schiera(us); return BattagliaDeathmatch.new(tavola, us, sd, 0, casse_mappa, punti)


static func crea_cpu(t: int, pattuglia: Array = []) -> CpuTattica: return CpuTelecamera.new(t, make_cpu(t, pattuglia).patrol)


func _ready() -> void:
	for c in (map.casse_carte if not map.casse_carte.is_empty() else Carte.CASSE): _segna(c)
	super()
	if battle == null: _menu("DEATHMATCH", "%s: elimina la squadra avversaria.\nDopo %d round vince chi ha piu vita." % [Carte.VERSIONE, BattagliaCarte.ROUND_MASSIMI])


func _segna(c: Vector2i) -> void:
	var t := TorusMesh.new(); t.inner_radius = 0.66; t.outer_radius = 0.72; t.rings = 4; t.ring_segments = 4
	var s := MeshInstance3D.new(); s.mesh = t; s.rotation.y = PI / 4; s.position = Mappa.at(c) + Vector3(0, 0.03, 0); s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(s); segni[c] = s


func start(vs_cpu: bool) -> void:
	if tavola_pulita == null:
		tavola_pulita = TavolaCarte.da(map.board)
		for c in segni: apertura.metti(c, _modello(c), map.board)
	apertura.richiudi(); in_arrivo = -1
	map.board = TavolaCarte.da(tavola_pulita); _metti_porte(); in_uso = -1; in_mostra.visible = false
	for c in rifornite: rifornite[c].queue_free(); segni[c].queue_free(); segni.erase(c)
	rifornite.clear()
	super(vs_cpu)
	busy = true; battle = crea(map.board, _online_seme(), map.partenze, map.casse_carte if not map.casse_carte.is_empty() else Carte.CASSE, squadre, Punti.di(map)); _arma_tutti(); cpu = CpuSquadra.new(1, crea_cpu(1, map.pattuglia).patrol, str(_online_config().get("avversario", Avversari.scelto())) if _online() else Avversari.scelto()) if vs_cpu else null; scudi.clear()
	if cpu != null and Ambiente.adatta(map): cpu.giro.assign(Mappa.GIRO[1])
	elif cpu != null and not map.giri.is_empty(): cpu.giro.assign(map.giri[1].pick_random())
	if cpu != null: Avversari.equipaggia(battle, 1, str(_online_config().get("avversario", Avversari.scelto())) if _online() else Avversari.scelto())
	_altri_pezzi(); while cronaca.soldati.size() < battle.units.size(): cronaca.soldati.append(Cronaca.VOCI.duplicate())
	for u: UnitaCarte in battle.units: pieces[u.id].hp = u.hp; scudi.append(u.scudo)
	busy = false; selected = -1; _show_side(true); _select_next()


## Le porte di questa partita (partita_porte.gd).
func _metti_porte() -> void: pass


## Per chi mette in campo altri pezzi oltre alle due squadre (partita_operatori.gd).
func _altri_pezzi() -> void: pass
func _chiude(_ev: Array[Dictionary]) -> void: _finish()


## Le carte che girano aprendo una cassa: quelle di un solo operatore si vedono solo se ne e uscita una.
func _possibili(id: int) -> Array: return Carte.comuni() + Carte.pescabili() + ([id] if id not in Carte.comuni() + Carte.pescabili() else [])
## E le armi che poteva trovare al posto della carta (partita_armi.gd).
func _armi_in_giro() -> Array: return []
func _cosa_cerca(_u: UnitaCarte) -> String: return "una carta"


## Sotto il turno si legge anche contro chi si gioca.
func _testo_turno() -> Array:
	var t := super()
	if cpu is CpuSquadra: t[1] = "contro " + Avversari.voce((cpu as CpuSquadra).squadra).nome
	return t


# --- comandi

func _unhandled_input(ev: InputEvent) -> void:
	if in_uso >= 0 and ev is InputEventKey and ev.pressed and ev.keycode == KEY_ESCAPE: in_uso = -1; _refresh(); return
	super(ev)


## La carta trovata non deve comparire in mano prima che la cassa si apra.
func _applica(a: Dictionary) -> Array[Dictionary]:
	var ev := super(a); in_arrivo = -1
	if a.type == "search":
		_con_carta = ev.any(func(e: Dictionary) -> bool: return e.type == "drew")
		var chi := battle.get_unit(a.unit) as UnitaCarte; if _con_carta and chi.team == viewer and not chi.mano.is_empty() and ev.any(func(e: Dictionary) -> bool: return e.type == "drew" and e.id == chi.mano.back()): in_arrivo = a.unit   # se e finita nello zaino, in mano non manca niente
	return ev


func _scelto() -> UnitaCarte: return battle.get_unit(selected) as UnitaCarte if battle != null else null


func _bersagli() -> Array[Vector2i]:
	return (battle as BattagliaCarte).bersagli(_scelto(), _scelto().carta(in_uso)) if in_uso >= 0 else [] as Array[Vector2i]


func _scegli_carta(i: int) -> void:
	if not _my_turn() or selected < 0 or _scelto().carta(i) < 0: return
	_ag().suona("carta")
	if in_uso == i: in_uso = -1; _refresh(); return
	in_uso = i; var id := _scelto().carta(i)
	if Carte.ELENCO[id].su == Carte.Bersaglio.SE and not _bersagli().is_empty(): await _usa(battle.get_unit(selected).cell)
	else: _refresh()


func _usa(c: Vector2i) -> void:
	var i := in_uso; in_uso = -1; await _act({type = "card", unit = selected, card = i, to = c})


func _click(c: Vector2i) -> void:
	if in_uso >= 0 and _my_turn():
		if c in _bersagli(): await _usa(c)
		return
	var a := _azione(c)
	if a.is_empty(): await super(c)
	else: await _act(a)


## Dardo, rianimazione o cassa: cosa farebbe l'operatore scelto cliccando li.
func _azione(c: Vector2i) -> Dictionary:
	var b := battle as BattagliaCarte
	if b == null or not _my_turn() or selected < 0: return {}
	var u := b.get_unit(selected) as UnitaCarte
	for x in b.curabili(u): if x.cell == c: return {type = "dart", unit = u.id, target = x.id}
	for x in b.rianimabili(u): if x.cell == c: return {type = "revive", unit = u.id, target = x.id}
	return {type = "search", unit = u.id, to = c} if c in b.casse_vicine(u) else {}


func _show_side(instant: bool) -> void:
	super(instant); _corpi(); _arrivi()
	if map.board is TavolaCarte: effetti.droni_via(true); effetti.mostra_fumo((map.board as TavolaCarte).fumo.keys(), true)


## Mette sulla mappa i rifornimenti che non ci sono ancora.
func _arrivi() -> void:
	var b := battle as BattagliaCarte
	if b == null: return
	for c in b.rifornimenti:
		if rifornite.has(c): continue
		var m := map.put("p_militare_m", Mappa.at(c), 25.0 * (c.x % 3) - 20.0, map.mats[0]); rifornite[c] = m; _segna(c)
		var piano := m.position.y; m.position.y += 5.0; var tw := m.create_tween(); tw.tween_property(m, "position:y", piano, 0.55).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		_pop(Mappa.at(c), "RIFORNIMENTI", Color(1, 0.8, 0.35))


## Chi si puo ancora rianimare resta steso sulla mappa.
func _corpi() -> void:
	var b := battle as BattagliaCarte
	if b == null: return
	var salvabili := b.a_terra(0) + b.a_terra(1)
	for p in pieces:
		if p.hp > 0: continue
		p.visible = b.get_unit(p.unit_id) in salvabili
		if p.visible: p.position = Mappa.at(p.cell); p.steso(sangue.ingombri(p.position))


func _select(id: int) -> void: in_uso = -1; super(id)


func end_turn() -> void:
	if _online() and not _online_esegui and not _online_replay:
		if _my_turn(): busy = true; in_uso = -1; _rete().invia_intento({type = "end_turn"})
		return
	if battle == null or battle.is_over: return
	if not _online() and not _my_turn(): return
	_ag().suona("fine_turno"); _ag().suona("radio_statica", Vector3.INF, Vector3.INF, -8.0)
	selected = -1; in_uso = -1; busy = true; var g := game; var ev := _applica({type = "end_turn"})
	if battle.is_over: await _chiude(ev); return
	if cpu == null:
		if _online():
			_refresh(); await _play(ev)
			busy = battle.current_team != viewer
			if not busy: _select_next()
			_refresh(); return
		passati = ev; _refresh(); _menu("TURNO " + TEAM[1 - viewer], "Passa il mouse all'altro giocatore: niente sbirciate.", false, true); return
	_refresh(); await _play(ev); await get_tree().create_timer(0.4).timeout
	if _online() and not _rete().host:
		busy = true; _refresh(); return ## CPU dell'host: arrivano le conferme
	while g == game and not battle.is_over and battle.current_team == cpu.team:
		var a := cpu.choose(battle)
		if _online():
			if a.is_empty(): a = {type = "end_turn"}
			await _online_cpu(a)
		else:
			ev = _applica(a)
			if not ev.is_empty(): _gesto(a)
			await _play(ev)
		if g != game: return
		await get_tree().create_timer(0.12).timeout
	if g != game: return
	busy = false
	if battle.is_over: _finish()
	else: _select_next(); _refresh()


## CPU coop online: l'host la trasmette come intento confermato e aspetta
## che la coda locale l'abbia eseguita, poi sceglie la prossima.
func _online_cpu(a: Dictionary) -> void:
	_online_fatta(_rete().ultimo_seq if _online_coda.is_empty() else int(_online_coda[0].seq) - 1); _online_seq_cpu = _rete().ultimo_seq + 1
	if not _rete().invia_intento_cpu(a):
		_online_seq_cpu = -1; return
	var voce: Dictionary = {}
	for i in _online_coda.size():
		if int(_online_coda[i].seq) == _online_seq_cpu:
			voce = _online_coda[i]; _online_coda.remove_at(i); break
	if not voce.is_empty():
		var era := _online_esegui
		_online_esegui = true
		await _online_esegui_azione(voce.azione)
		_online_esegui = era
		_online_fatta(int(voce.seq))
	_online_seq_cpu = -1
	_online_processa()


func _online_sincronizza_pedine() -> void:
	super()
	scudi.clear()
	for u: UnitaCarte in battle.units: scudi.append(u.scudo)
	for c in (battle as BattagliaCarte).casse:
		if not (battle as BattagliaCarte).casse[c] and segni.has(c): segni[c].visible = false
	_arrivi()


# --- eventi

func _play(events: Array[Dictionary]) -> void:
	var g := game
	for e in events:
		if g != game: return
		var seen: bool = viewer in e.seen_by
		match e.type:
			"card":
				_fog()
				if seen:
					_ag().suona("carta", Mappa.at(e.to), rig.goal)
				if seen:
					var p := pieces[e.unit]; var dove := Mappa.at(e.to); var zona: bool = Carte.ELENCO[e.id].su == Carte.Bersaglio.ZONA
					rig.look(dove); _mostra(e.id, battle.get_unit(e.unit).role, "GIOCATA"); _pop(dove if zona or not p.visible else p.position, Carte.ELENCO[e.id].nome.to_upper(), Color(0.6, 0.85, 1)); await get_tree().create_timer(0.9).timeout; if g != game: return
					await _effetto_carta(e, p, dove); if g != game: return
				scudi[e.unit] += {Carte.Id.PIASTRA: Carte.PIASTRA_SCUDO, Carte.Id.ELMETTO: Carte.ELMETTO_SCUDO}.get(e.id, 0)
			"heal":
				if seen: _ag().suona("cura", pieces[e.unit].position, rig.goal); _parla("curato", e.unit)
				pieces[e.unit].hp += e.amount; sangue.ferite.erase(e.unit)
				if seen: effetti.aura(pieces[e.unit].position, VERDE); _pop(pieces[e.unit].position, "+%d" % e.amount, Color(0.35, 1, 0.5)); await get_tree().create_timer(0.4).timeout
			"sollievo":
				pieces[e.unit].hp += e.amount
				if seen: _ag().suona("cura", pieces[e.unit].position, rig.goal, -4.0); effetti.aura(pieces[e.unit].position, VERDE); _pop(pieces[e.unit].position, "+%d VITA" % e.amount, Color(0.35, 1, 0.5)); await get_tree().create_timer(0.4).timeout
			"ripara":
				scudi[e.unit] += e.amount
				if seen: _ag().suona("equipaggiamento", pieces[e.unit].position, rig.goal); _pop(pieces[e.unit].position, "COME NUOVO" if e.cosa == "ferro" else "+%d SCUDO" % e.amount, Color(0.45, 0.88, 0.92)); await get_tree().create_timer(0.5).timeout
			"hurt":
				if seen: _ag().suona("impatto_operatore", pieces[e.unit].position, rig.goal, -2.0)
				if seen and e.damage > 0 and pieces[e.unit].visible: _sanguina(e)
				if pieces[e.unit].visible: _sentito(e)
				if pieces[e.unit].hp > 0 and pieces[e.unit].hp <= e.damage: _muore_ora(e.unit)
				pieces[e.unit].hp -= e.damage; scudi[e.unit] -= e.absorbed; _lamenta(e.unit, e.damage)
				if seen: _parato = e.absorbed; _pop(pieces[e.unit].position, "-%d" % e.damage, Color(1, 0.3, 0.2)); _parato = 0; await get_tree().create_timer(0.4).timeout
			"drew":
				if apertura.attiva:
					await _dalla_cassa(e, seen)
					if g != game: return
				elif seen: _ag().suona("carta"); _refresh(); _mostra(e.id, battle.get_unit(e.unit).role, "TROVATA"); await get_tree().create_timer(0.7).timeout
			"supply": _ag().suona("equipaggiamento", Mappa.at(e.cells[0]), rig.goal); _arrivi(); rig.look(Mappa.at(e.cells[0])); _tonfo(e.cells); await get_tree().create_timer(0.9).timeout; if g == game: rig.look(Mappa.at(e.cells[1])); await get_tree().create_timer(0.6).timeout
			"turn": effetti.droni_via(); effetti.mostra_fumo((map.board as TavolaCarte).fumo.keys()); _fog(); _corpi()
			"eliminated":
				await super([e] as Array[Dictionary]); if g == game: scudi[e.unit] = 0; _corpi()
			"search": if seen and pieces[e.unit].visible: await _apri_cassa(e)
			"dart":
				if seen: _ag().armi.dardo(pieces[e.unit].position, rig.goal); _ag().suona_ritardato("cura", 0.3, pieces[e.target].position, rig.goal); _parla("cura", e.unit); _parla("curato", e.target, 1.0); await _tracciante(pieces[e.unit], pieces[e.target])
				pieces[e.target].hp += e.amount; sangue.ferite.erase(e.target)
				if seen: effetti.aura(pieces[e.target].position, VERDE); _pop(pieces[e.target].position, "+%d VITA" % e.amount, Color(0.35, 1, 0.5)); await get_tree().create_timer(0.5).timeout
			"revive":
				if seen: _ag().suona("rianima", pieces[e.target].position, rig.goal); _parla("rianima", e.unit)
				var p := pieces[e.target]; p.hp = e.hp; p.position = Mappa.at(p.cell); p.ring.visible = true; p.visible = Battle.lato(p.unit_id) == viewer; p.face(pieces[e.unit].cell - p.cell); p.rest(map.board); _fog()
				if seen: p.visible = true; rig.look(p.position); effetti.aura(p.position, VERDE); _pop(p.position, "RIANIMATO", Color(0.35, 1, 0.5)); await get_tree().create_timer(0.7).timeout
			_: await super([e] as Array[Dictionary])


## L'oggetto della mappa che sta sulla casella della cassa. null = non c'e piu.
func _modello(c: Vector2i) -> MeshInstance3D:
	if rifornite.has(c): return rifornite[c]
	for n in map.get_children():
		if n is MeshInstance3D and n.visible and n.mesh != null and n.mesh.resource_path.begins_with("res://mappe/modelli/") and (n.transform * n.mesh.get_aabb()).has_point(Mappa.at(c) + Vector3(0, 0.3, 0)): return n
	return null


## Il gesto di chi apre lo decide la cassa: piede di porco, ganci o mani (effetti/apertura_cassa.gd).
func _gesto(a: Dictionary) -> void:
	if a.type == "search": pieces[a.unit].face(a.to - pieces[a.unit].cell)
	else: super(a)


func _apri_cassa(e: Dictionary) -> void:
	var g := game; var dove := Mappa.at(e.to)
	await apertura.apri(dove, pieces[e.unit], _modello(e.to), (battle as BattagliaCarte).rifornimenti.has(e.to))
	if g == game and not _con_carta: _pop(dove, "VUOTA", Color(1, 0.85, 0.35)); apertura.chiudi()


## Gira solo per chi la trova; di quella del nemico si vede il retro.
func _dalla_cassa(e: Dictionary, seen: bool) -> void:
	var g := game
	if not seen: await apertura.coperta(pieces[e.unit].position); return
	_disponi(); var u := battle.get_unit(e.unit) as UnitaCarte; var arrivo := mano[clampi(u.mano.size() - 1, 0, mano.size() - 1)].posto
	await apertura.gira(e.id, u.role, Carte.RIFORNIMENTO_CARTE if apertura.forte else _possibili(e.id), arrivo, [] if apertura.forte else _armi_in_giro())
	if g == game: in_arrivo = -1; _refresh()


var _centro_scoppio := Vector3.INF   # l'ultima granata o l'ultimo barile

func _resta(id: int) -> bool: return battle.get_unit(id) in (battle as BattagliaCarte).a_terra(Battle.lato(id))


## Scoppi e ferite: verso dove spinge, e come lo sente.
func _sentito(e: Dictionary) -> void:
	var p := pieces[e.unit]
	if e.has("causa"): _colpito_da(e.unit, "sfinito", Vector3.ZERO, e.damage); return
	var via := (p.position - _centro_scoppio) * Vector3(1, 0, 1) if _centro_scoppio.is_finite() else Vector3.ZERO
	_colpito_da(e.unit, "scoppio", via.normalized() if via.length() > 0.2 else Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU), e.damage)


func _sanguina(e: Dictionary) -> void:
	var p := pieces[e.unit].position; sangue.scoppio(p, _centro_scoppio if _centro_scoppio.is_finite() else p, e.damage / 3.0, _chi_vede(e.unit)); sangue.ferite[e.unit] = 1.0


## Chi lancia avvisa i suoi. Se la granata e dell'altro, grida chi se la vede arrivare.
func _lancia(p: Pedina, dove: Vector3) -> void:
	if Battle.lato(p.unit_id) == viewer: _parla("granata", p.unit_id); return
	var chi := _vicino(dove, viewer)
	if p.visible and chi >= 0 and pieces[chi].position.distance_to(dove) < 3.5: _parla("attenti", chi)


## La carta giocata si vede succedere: qui si aspetta solo il momento dell'effetto.
func _effetto_carta(e: Dictionary, p: Pedina, dove: Vector3) -> void:
	match e.id:
		Carte.Id.GRANATA, Carte.Id.FUMOGENO:
			var granata: bool = e.id == Carte.Id.GRANATA; var da := dove + Vector3(0, 5, 0)   # chi non si vede non viene svelato
			if p.visible: p.face(Vector2i(e.to) - p.cell); da = p.position + Vector3(0, 1.2, 0)
			if granata: _autore = p.unit_id; _lancia(p, dove)
			await effetti.lancio(da, dove + Vector3(0, 0.1, 0), Color(0.24, 0.3, 0.16) if granata else Color(0.4, 0.43, 0.46))
			if granata: _ag().armi.granata(dove, rig.goal)
			else: _ag().suona("fumogeno", dove, rig.goal)
			if granata: _centro_scoppio = dove; effetti.esplosione(dove); _scoppiato(); rig.scossa(1.0); await get_tree().create_timer(0.15).timeout
			else: effetti.polvere(dove, 1.4); effetti.mostra_fumo((map.board as TavolaCarte).fumo.keys()); await get_tree().create_timer(0.7).timeout
		Carte.Id.DRONE: _ag().suona("drone", dove, rig.goal); await effetti.drone(dove, Carte.DRONE_RAGGIO * 2 + 1)
		Carte.Id.PIASTRA, Carte.Id.GIUBBOTTO, Carte.Id.ELMETTO, Carte.Id.SCARPONI:
			_ag().suona("equipaggiamento", p.position, rig.goal)
			if p.visible: effetti.aura(p.position, Color(0.35, 0.65, 1))
		Carte.Id.MIRA, Carte.Id.PERFORANTE, Carte.Id.SCATTO, Carte.Id.MIRA_FINE, Carte.Id.COLPO_FORTE, Carte.Id.CANNA_LUNGA, Carte.Id.SILENZIATORE, Carte.Id.BIBITA:
			if p.visible: effetti.aura(p.position, CartaVista.colore(e.id))


## Le casse di rifornimento toccano terra 0,2 secondi dopo il lancio.
func _tonfo(celle: Array) -> void:
	var g := game; await get_tree().create_timer(0.2).timeout
	if g != game: return
	rig.scossa(0.4)
	for c in celle: effetti.polvere(Mappa.at(c), 1.7)


func _scena(aperta: bool) -> void: super(aperta); for c in segni: segni[c].visible = not aperta


func _shot(e: Dictionary) -> void:
	_parato = e.absorbed; scudi[e.target] -= e.absorbed; await super(e); _parato = 0


func _tracciante(a: Pedina, b: Pedina) -> void:
	a.face(b.cell - a.cell); rig.look((a.position + b.position) / 2)
	var q := MeshInstance3D.new(); var m := BoxMesh.new(); m.size = Vector3(0.05, 0.05, 0.35); q.mesh = m; q.material_override = Pedina.glow(Color(0.3, 1, 0.5), 2.5); add_child(q)
	var da := a.position + Vector3(0, 1, 0); var fine := b.position + Vector3(0, 0.85, 0); q.look_at_from_position(da, fine)
	var tw := q.create_tween(); tw.tween_property(q, "position", fine, 0.3); await tw.finished; q.queue_free()


func _pop(p: Vector3, s: String, c: Color) -> void:
	if _parato > 0 and s.begins_with("-"): s = "SCUDO -%d" % _parato + ("" if s == "-0" else "  VITA " + s)
	super(p, s, c)


# --- interfaccia

func _build_ui() -> void:
	super(); round_max = BattagliaCarte.ROUND_MASSIMI
	for i in Carte.MANO_MASSIMA:
		var b := CartaVista.new(); b.ingrandibile = true; b.pressed.connect(_scegli_carta.bind(i)); ui.add_child(b); mano.append(b)
	stato_mano.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; stato_mano.add_theme_font_override("font", CartaVista.PIANO); stato_mano.add_theme_font_size_override("font_size", 16); stato_mano.add_theme_constant_override("outline_size", 6); stato_mano.add_theme_color_override("font_outline_color", Color.BLACK)
	_place(stato_mano, 1, 1, Rect2(-618, -362, 600, 22))
	in_mostra.visible = false; in_mostra.mouse_filter = Control.MOUSE_FILTER_IGNORE; ui.add_child(in_mostra); in_mostra.add_child(_etichetta)
	_etichetta.add_theme_font_override("font", CartaVista.TITOLI); _etichetta.add_theme_font_size_override("font_size", 22); _etichetta.add_theme_constant_override("outline_size", 8); _etichetta.add_theme_color_override("font_outline_color", Color.BLACK); _etichetta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; _etichetta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	get_viewport().size_changed.connect(_disponi); _disponi()
	apertura.rig = rig; apertura.effetti = effetti; apertura.suona = func(nome: String, dove: Vector3, db: float) -> void: _ag().suona(nome, dove, rig.goal, db, 0.02)
	ui.add_child(apertura)
	ui.move_child(cover, -1); cover.z_index = 5   # copre anche la carta ingrandita: niente sbirciate


## La mano sta in basso a destra, sopra FINE TURNO, e lascia libero il centro della mappa.
func _disponi() -> void:
	if vestito != null: vestito.disponi(); return   # i posti li da l'HUD della modalita
	var v := get_viewport().get_visible_rect().size; var n := _scelto().mano.size() if _scelto() != null else Carte.MANO_MASSIMA
	for i in mano.size(): mano[i].posto = Rect2(Vector2(v.x - 18 - (n - i) * (CARTA.x + 5) + 5, v.y - 100 - CARTA.y), CARTA); mano[i].disponi()
	if in_mostra.size.x < 10: in_mostra.size = Vector2(270, 382)
	in_mostra.position = Vector2(24, v.y * 0.5 - 200)


## Fa vedere in grande, a sinistra, la carta giocata o trovata.
func _mostra(id: int, ruolo: int, perche: String) -> void:
	if _mostra_tw != null: _mostra_tw.kill()
	_disponi(); in_mostra.mostra(id, ruolo); in_mostra.visible = true; in_mostra.modulate.a = 0.0; _etichetta.text = perche; _etichetta.add_theme_color_override("font_color", CartaVista.colore(id)); _etichetta.position = Vector2(0, -34); _etichetta.size = Vector2(270, 30)
	var x := in_mostra.position.x; in_mostra.position.x = x - 60
	_mostra_tw = create_tween(); _mostra_tw.tween_property(in_mostra, "modulate:a", 1.0, 0.15); _mostra_tw.parallel().tween_property(in_mostra, "position:x", x, 0.2).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	_mostra_tw.tween_interval(1.1); _mostra_tw.tween_property(in_mostra, "modulate:a", 0.0, 0.3); _mostra_tw.tween_callback(in_mostra.hide)


func _refresh() -> void:
	super()
	if battle == null: return
	var bc := battle as BattagliaCarte; if bc == null: return
	var u := battle.get_unit(selected) as UnitaCarte; var carte: Array[int] = []
	if u != null and u.team == viewer: carte = u.mano if u.id != in_arrivo else u.mano.slice(0, -1)
	stato_mano.text = ("CARTE DI %s  %d/%d" % [NAMES[u.role].to_upper(), carte.size(), Carte.MANO_MASSIMA] if not carte.is_empty() else ("%s: NESSUNA CARTA, CERCA NELLE CASSE" % NAMES[u.role].to_upper() if u != null and u.team == viewer else "")) + "   |   AVVERSARIO %d" % bc.in_mano(1 - viewer)
	_disponi()
	for i in mano.size():
		var b := mano[i]; b.visible = i < carte.size()
		if not b.visible: continue
		b.scelta = i == in_uso; b.mostra(carte[i], u.role)
		b.disabled = not _my_turn() or bc.bersagli(u, carte[i]).is_empty()
	for c in segni: segni[c].material_override = _grigio if bc.vuote_note[viewer].has(c) else _oro
	if not busy: for c in apertura.armi: apertura.armi[c].mostra(bc.vuote_note[viewer].has(c))   # aperta solo se chi guarda lo sa; quella che si sta aprendo la muove la scena
	if u == null or not _my_turn(): return
	var foe := _foe(hover) as UnitaCarte
	if in_uso >= 0:
		var ok := _bersagli(); var id := u.carta(in_uso); var marks := {}
		if id != Carte.Id.DRONE: for c in ok: marks[c] = 1
		if hover in ok:
			match id:
				Carte.Id.GRANATA: for c in bc.area_granata(hover): marks[c] = 4
				Carte.Id.FUMOGENO: for c in Carte.area(hover, Carte.RAGGIO_AREA, map.board): marks[c] = 3
				Carte.Id.DRONE: for c in Carte.area(hover, Carte.DRONE_RAGGIO, map.board): marks[c] = 3
				_:
					var zona := _zona_carta(id, hover)
					if zona.is_empty(): marks[hover] = 2
					marks.merge(zona, true)
		reach = {}; map.set_marks(marks); info.text = "%s: scegli dove. Esc o la carta per annullare" % Carte.ELENCO[id].nome.to_upper()
		return
	map.set_marks(_segni_base())
	var a := _azione(hover)
	if not a.is_empty():
		match a.type:
			"dart": info.text = "DARDO A %s: +%d vita (ne hai %d)" % [NAMES[battle.get_unit(a.target).role].to_upper(), Carte.DARDO_VITA, u.dardi]
			"revive": info.text = "RIANIMA %s con %d vita" % [NAMES[battle.get_unit(a.target).role].to_upper(), Carte.RIANIMA_VITA]
			"search": info.text = "CERCA NELLA CASSA: 1 azione, " + ("equipaggiamento forte" if bc.rifornimenti.has(hover) else _cosa_cerca(u))
	elif bc.casse.has(hover): info.text = "Cassa vuota" if bc.vuote_note[viewer].has(hover) else ("Mano piena: gioca una carta" if carte.size() >= Carte.MANO_MASSIMA else ("Rifornimento: equipaggiamento forte, vai accanto" if bc.rifornimenti.has(hover) else "Cassa: vai accanto per cercare " + _cosa_cerca(u)))
	elif bc.a_terra(viewer).any(func(x: Unit) -> bool: return x.cell == hover): info.text = "A terra: il medico deve arrivargli accanto"
	elif foe != null and not battle.preview_shot(u, foe).is_empty():
		var p := bc.tiro_noto(u, foe); info.text = "SPARA A %s: %d%%, danno %s%d%s" % [NAMES[foe.role].to_upper(), p.chance, "fino a " if p.damage > Battle.DAMAGE_COVERED and not u.perforante else "", p.damage, ", ha %d di scudo" % foe.scudo if foe.scudo > 0 else ""]
	elif (map.board as TavolaCarte).fumo.has(hover): info.text = "Fumo: blocca la vista, ancora %d round" % ceili((map.board as TavolaCarte).fumo[hover] / 2.0)
	elif foe == null and vestito != null: info.text = "GIUBBOTTO: %d round, ogni tiro fa 1 danno" % _giubbotto(u) if u.giubbotto > 0 else ""   # il resto e gia nella plancia
	elif foe == null: info.text = "%s, %s: movimento %d, gittata %d%s" % [NAMES[u.role], u.imbracciata().nome.capitalize(), u.passo() + u.scatto, u.gittata(), _effetti(u, "   ") + ("   GIUBBOTTO: %d round, ogni tiro fa 1 danno" % _giubbotto(u) if u.giubbotto > 0 else "")]
	if foe != null and not foe is UnitaZombie and not foe is UnitaCane: info.text += "   ·   imbraccia %s, gittata %d" % [foe.imbracciata().nome, foe.gittata()]   # con chi si ha davanti si decide quanto avvicinarsi


## Verde = qui l'operatore scelto puo curare, rianimare o cercare. Rosso = puo sparargli.
func _segni_base() -> Dictionary:
	var bc := battle as BattagliaCarte; var u := _scelto(); var m := {}
	for c in reach: m[c] = 1
	Caselle.qui(map, u.cell)
	for f in battle.visible_enemies(viewer): if not battle.preview_shot(u, f).is_empty(): m[f.cell] = 4
	for x in bc.curabili(u) + bc.rianimabili(u): m[x.cell] = 2
	for c in bc.casse_vicine(u): m[c] = 2
	_altri_segni(u, m); return m


## Per chi aggiunge regole (partita_tattica.gd): altre caselle da segnare, e la zona colpita da una carta.
func _altri_segni(_u: UnitaCarte, _segni_mappa: Dictionary) -> void: pass
func _zona_carta(_id: int, _c: Vector2i) -> Dictionary: return {}


## Round di giubbotto rimasti, da mostrare con barra e simbolo. Dei nemici non si sa mai: 0.
func _giubbotto(u: UnitaCarte) -> int: return ceili(u.giubbotto / 2.0) if u.team == viewer else 0


func _effetti(u: UnitaCarte, prima := "") -> String:
	var t: PackedStringArray = []
	if u.mira > 0: t.append("MIRA +%d" % u.mira)
	if u.danno_piu > 0: t.append("DANNO +%d" % u.danno_piu)
	if u.portata > 0: t.append("GITTATA +%d" % u.portata)
	if u.silenzio: t.append("MUTO")
	if u.perforante: t.append("PERF")
	if u.scatto > 0: t.append("SCATTO")
	if Andatura.vale(u) and u.fiato > 0: t.append(Andatura.FIATI[u.fiato])
	return prima + " ".join(t) if not t.is_empty() else ""


func _draw_over() -> void:
	if battle == null or cover.visible or scudi.size() < pieces.size(): return
	var font := ThemeDB.fallback_font; var tav := map.board as TavolaCarte
	for c: Vector2i in tav.fumo:
		var q := Tratto.sullo_schermo(rig.cam, [Vector3(-0.5, 0.05, -0.5), Vector3(0.5, 0.05, -0.5), Vector3(0.5, 0.05, 0.5), Vector3(-0.5, 0.05, 0.5)].map(func(d: Vector3) -> Vector3: return Mappa.at(c) + d))
		if effetti.fumo.has(c) and not q.is_empty(): over.draw_colored_polygon(q, Color(0.75, 0.78, 0.82, 0.10))
	if apertura.attiva: return
	for c in (battle as BattagliaCarte).casse:
		_cartello(c, battle.vuote_note[viewer].has(c))
	for t in 2: for x: UnitaCarte in battle.a_terra(t):
		if pieces[x.id].hp <= 0: _scritta("%s A TERRA: %d" % [NAMES[x.role].to_upper(), mini(x.a_terra, Carte.A_TERRA_TURNI)], rig.cam.unproject_position(Mappa.at(x.cell) + Vector3(0, 0.6, 0)), Color(1, 0.45, 0.35), 13)
	for p in pieces:
		if not p.visible or p.hp <= 0: continue
		var s := rig.cam.unproject_position(p.position + Vector3(0, p.testa(), 0)); var u := battle.get_unit(p.unit_id) as UnitaCarte; var col := Color(0.55, 0.78, 1) if u.team == 0 else Color(1, 0.55, 0.5)
		if vestito != null: vestito.etichetta(p, u, s, scudi[u.id], _giubbotto(u)); continue
		var n: String = Lingua.t(NAMES[u.role] + _effetti(u, "  ")); var w := font.get_string_size(n, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x; var tot := u.max_hp + scudi[u.id]; var giub := _giubbotto(u); var lungo := tot * 8 + giub * 4; var x0 := s.x - lungo / 2.0
		over.draw_string_outline(font, s + Vector2(-w / 2, -6), n, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 5, Color(0, 0, 0, 0.8)); over.draw_string(font, s + Vector2(-w / 2, -6), n, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, col)
		_quadratini(u, s + Vector2(-w / 2, -6))
		over.draw_rect(Rect2(x0 - 1, s.y - 1, lungo + 1, 7), Color(0, 0, 0, 0.75))
		for k in tot:
			if k < p.hp or k >= u.max_hp: over.draw_rect(Rect2(x0 + k * 8, s.y, 7, 5), Color(0.55, 0.8, 1) if k >= u.max_hp else (Color(0.3, 0.9, 0.45) if p.hp > 2 else Color(1, 0.35, 0.2)))
		for k in giub: over.draw_rect(Rect2(x0 + tot * 8 + k * 4, s.y, 3, 5), Stile.GIUBBOTTO)
		if giub > 0: Stile.simbolo_giubbotto(over, Vector2(x0 - 13, s.y + 1), 9)
	if not _my_turn() or selected < 0 or in_uso >= 0: return
	var a := battle.get_unit(selected); var up := Vector3(0, 0.05, 0)
	PassoVista.segni(self)
	if reach.has(hover):
		var full := reach.duplicate(); full[a.cell] = a.cell; var pts := PackedVector2Array([rig.cam.unproject_position(Mappa.at(a.cell) + up)])
		for c in Board.path_to(hover, full): pts.append(rig.cam.unproject_position(Mappa.at(c) + up))
		if vestito != null: vestito.plancia.strada(pts, a as UnitaCarte)
		else: over.draw_polyline(pts, Color(0.75, 0.93, 1), 4, true); over.draw_circle(pts[-1], 7, Color(0.75, 0.93, 1), true, -1, true)
		if a.ap >= 2 and not a.has_shot:
			for f in battle.visible_enemies(viewer):
				if (f.cell - hover).length_squared() <= a.gittata() ** 2 and map.board.has_line_of_sight(hover, f.cell): Tratto.linea(over, pts[-1], rig.cam.unproject_position(Mappa.at(f.cell) + Vector3(0, 0.8, 0)), Color(1, 0.75, 0.25), 2, 8)
	var foe := _foe(hover)
	if foe != null and not battle.preview_shot(a, foe).is_empty(): Tratto.linea(over, rig.cam.unproject_position(Mappa.at(a.cell) + Vector3(0, 1, 0)), rig.cam.unproject_position(Mappa.at(foe.cell) + Vector3(0, 0.8, 0)), Color(1, 0.2, 0.15), 3, 10)


## La scritta sopra una cassa. Quelle di un genere solo hanno il loro simbolo (partita_punti.gd).
func _cartello(c: Vector2i, vuota: bool) -> void: _scritta("VUOTA" if vuota else ("RIFORNIMENTO" if battle.rifornimenti.has(c) else "CASSA"), rig.cam.unproject_position(Mappa.at(c) + Vector3(0, 1.0, 0)), Color(0.55, 0.57, 0.6) if vuota else Color(1, 0.8, 0.35), 12)


## Azioni rimaste accanto al nome, solo per la propria squadra e nel proprio turno: acceso = da spendere, spento = usata.
## Restano spenti invece di sparire: cosi si vede a colpo d'occhio chi ha finito.
func _quadratini(u: Unit, nome: Vector2) -> void:
	if u.team != viewer or battle.current_team != viewer or battle.is_over: return
	var n: int = _scheda(u).azioni
	var quanti := maxi(Unit.MAX_AP, n)
	for i in quanti:
		var r := Rect2(nome + Vector2(-5 - (quanti - i) * 9, -8), Vector2(7, 7))
		over.draw_rect(r.grow(1), Color(0, 0, 0, 0.8)); over.draw_rect(r, Stile.AZIONE if i < n else Color(0.17, 0.21, 0.27))


func _scritta(t: String, dove: Vector2, col: Color, corpo: int) -> void:
	if vestito != null: vestito.parola(t, dove, corpo, col); return
	t = Lingua.t(t)
	var f := ThemeDB.fallback_font; var q := dove - Vector2(f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, corpo).x / 2, 0)
	over.draw_string_outline(f, q, t, HORIZONTAL_ALIGNMENT_LEFT, -1, corpo, 5, Color(0, 0, 0, 0.8)); over.draw_string(f, q, t, HORIZONTAL_ALIGNMENT_LEFT, -1, corpo, col)


func _scheda(b: Unit) -> Dictionary:
	var d := super(b); var u := b as UnitaCarte
	if u == null: return d
	d.vita_max = u.max_hp; d.scudo = u.scudo; d.giubbotto = _giubbotto(u); d.carte = u.mano.map(func(c: int) -> Color: return CartaVista.colore(c)); d.carte_max = Carte.MANO_MASSIMA
	if u.is_alive(): d.nota = "DARDI %d" % u.dardi if u.role == Unit.Role.MEDIC else ("SCUDO %d" % u.scudo if u.scudo > 0 else ("GIUBBOTTO %d" % d.giubbotto if d.giubbotto > 0 else ("" if u.role != Unit.Role.RESCUER else ("CURA FATTA" if u.medicato else "CURA PRONTA")))); d.nota_colore = Stile.VITA if u.role == Unit.Role.MEDIC or d.nota.begins_with("CURA") else Stile.AZIONE
	elif u in battle.a_terra(u.team): d.nota = "A TERRA: %d" % mini(u.a_terra, Carte.A_TERRA_TURNI)
	return d
