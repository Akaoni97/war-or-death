extends Node3D

## Autoload audio via nodo: i test caricano questo script prima degli autoload.
func _ag() -> Node: return get_node_or_null("/root/AudioGioco")
## PROTOTIPO GIOCABILE. Le regole sono quelle della repo (battle.gd, board.gd, unit.gd): qui ci sono solo comandi e scena.
var NAMES: Dictionary = Libreria.NOMI   # come si chiamano i soldati a schermo: l'Estrazione mette i suoi
const START := [[Vector2i(1, 9), Vector2i(3, 7), Vector2i(3, 10), Vector2i(3, 8), Vector2i(1, 7), Vector2i(1, 11)], [Vector2i(21, 9), Vector2i(20, 5), Vector2i(21, 11), Vector2i(20, 8), Vector2i(21, 6), Vector2i(21, 12)]]
const TEAM := ["BLU", "ROSSO"]
var map := Mappa.crea()
var rig := CameraTavolo.new()
var effetti := Effetti.new()
var suoni: SuoniMateriali
var battle: Battle
var pieces: Array[Pedina] = []
var cpu: Cpu
var viewer := 0
var selected := -1
var hover := Vector2i(-1, -1)
var busy := true
var game := 0
var reach: Dictionary[Vector2i, Vector2i] = {}
var reach_da := Vector2i(-1, -1)   # da che casella e stato calcolato: appena uno si muove quello vecchio non vale piu
var ui := CanvasLayer.new()
var over := Control.new()
var cards: Array[Panel] = []
var ecg_strips: Array[Control] = []   # striscia ECG sopra ogni placca: ridisegnata a ogni fotogramma
var title := Control.new()    # barra del turno, disegnata
var vestito: VestitoHud       # l'HUD della modalita (interfaccia/hud/). null: l'interfaccia di prima
var info := Label.new()
var fps := Label.new()
var end_btn := Button.new()
var help := Control.new()
var avviso_fine := Control.new()   # scritta centrale MOSSE FINITE in dissolvenza, non blocca i click
var _avviso_t := -1.0              # secondi da quando e apparsa; -1 = spenta
var _era_finito := false           # per farla apparire una volta sola, quando le mosse finiscono
var round_max := Battle.MAX_ROUNDS
var modo := "DeathMatch"       # nome della modalita, come si legge a schermo
var _sopra := -1               # riquadro operatore sotto il mouse
var cover := ColorRect.new()
var _cover_tw: Tween
var cover_box := VBoxContainer.new()
var select_ring := MeshInstance3D.new()
var impostazioni := Impostazioni.new()
var decisivo := ColpoDecisivo.new()
var cronaca := Cronaca.new()
var squadre: Array = []         # ruoli delle due squadre, posto per posto (Libreria)
var armi: Array = []            # e con quale arma ognuno, stesso ordine (carte/armeria.gd)
var scelta_squadra := SelezioneSquadra.new()
var scelta_avversario := SelezioneAvversario.new()
var sangue := Sangue.new()
var smembra := Smembra.new()
# --- online (ReteOnline): intenti confermati dall'host, stessa partita/seme ---
var _online_coda: Array = []
var _online_in_corso := false
var _online_esegui := false
var _online_seq_fatta := 0
var _online_ultima := 0   # l'ultima messa in coda
var _online_replay := false
var _online_seq_cpu := -1
var _online_vecchia := false   # si sta rifacendo da capo: questa scena non risponde piu
var _online_avviso := Label.new()

static func make_battle(board: Board, sd: int, partenze: Array = START, schiere: Array = [Battle.schiera(), Battle.schiera()]) -> Battle:
	var us: Array[Unit] = []
	for id in Battle.IN_SQUADRA * 2: us.append(Unit.new(id, Battle.lato(id), schiere[Battle.lato(id)][Battle.posto(id)], partenze[Battle.lato(id)][Battle.posto(id)]))
	return Battle.new(board, us, sd)

static func make_cpu(t: int, pattuglia: Array = []) -> Cpu:
	if not pattuglia.is_empty(): return Cpu.new(t, Array(pattuglia[t], TYPE_VECTOR2I, "", null))
	var p: Array[Vector2i] = [Vector2i(12, 7), Vector2i(8, 8), Vector2i(3, 11)]; if t == 0: p = [Vector2i(8, 8), Vector2i(17, 8), Vector2i(20, 8)]
	return Cpu.new(t, p)

func _ready() -> void:
	map.build_rules(); add_child(map); map.build_view(); rig.limiti = Vector2(map.dimensione); rig.goal = Vector3(map.partenze[0][0].x + 4, 0, map.partenze[0][0].y); rig.dist = 34.0 if map.dimensione.x > 24 else 26.0; add_child(rig); add_child(effetti); effetti.prima_del_lancio = _braccio; _atmosfera(); add_child(ui); _build_ui(); ui.add_child(impostazioni); VestitoHud.metti(self); decisivo.rig = rig; decisivo.mappa = map; decisivo.ui = ui; decisivo.aperto.connect(_scena); add_child(decisivo)
	var t := TorusMesh.new(); t.inner_radius = 0.45; t.outer_radius = 0.49; t.rings = 40; t.ring_segments = 6; select_ring.mesh = t; select_ring.scale.y = 0.4; select_ring.material_override = Pedina.glow(Color.WHITE, 1.4); select_ring.visible = false; add_child(select_ring)
	_online_collega()
	var musica := get_node_or_null("/root/Musica")
	if musica != null and musica.pending >= 0:
		var vs_cpu: bool = musica.pending == 1; musica.pending = -1; start(vs_cpu)
	else:
		_menu("WAR OR DEATH", "Prova Luca: elimina la squadra avversaria.\nDopo 15 round vince chi ha piu vita.")

## Il magazzino vivo. Le altre mappe per ora restano com'erano.
func _atmosfera() -> void:
	if Ambiente.adatta(map): var a := Ambiente.new(); add_child(a); a.prepara(map)
	if map is MappaSupermercato: var a := AmbienteSupermercato.new(); add_child(a); a.prepara(map)
	if map is MappaUffici: var a := AmbienteUffici.new(); add_child(a); a.prepara(map)
	add_child(sangue); sangue.prepara(map, effetti.danni); add_child(smembra); smembra.prepara(map, sangue)
	suoni = SuoniMateriali.new(); add_child(suoni); suoni.collega(self)

func start(vs_cpu: bool) -> void:
	_ag().imposta_mappa(map.nome); _ag().ambiente_avvia()
	if get_node_or_null("/root/Musica"): get_node("/root/Musica").in_partita()
	_annuncia_modo()
	_comandi_via(false); decisivo.chiudi(); cronaca = Cronaca.new(); _in_caduta.clear(); _senza = 0; _finale = false
	game += 1; _botta.clear(); _momenti.clear(); _in_caduta.clear(); effetti.pulisci(); sangue.pulisci(); smembra.pulisci(); cover.visible = false; rig.yaw = -28.0
	for p in pieces: p.queue_free()
	pieces.clear(); squadre = _online_squadre(); armi = _online_armi(); battle = make_battle(map.board, _online_seme(), map.partenze, squadre); _arma_tutti(); cpu = make_cpu(1, map.pattuglia) if vs_cpu else null; viewer = _online_viewer()
	var mats := [map.make_material(Mappa.BLUE, 0.16), map.make_material(Mappa.RED, 0.30, true)]
	for u in battle.units:
		var p := _nuova_pedina(); add_child(p); p.setup(u, mats[u.team], [Mappa.BLUE, Mappa.RED][u.team]); p.rest(map.board); p.espelle.connect(_bossoli.bind(p)); pieces.append(p)
	_ag().armi.carica(pieces.map(func(p: Pedina) -> String: return p.voce.suono))
	busy = false; _autore = -1; _show_side(true); _select_next()

## Il modello di un soldato: chi aggiunge gesti ne mette un altro (partita_vetri.gd).
func _nuova_pedina() -> Pedina: return Pedina.new()

## Ognuno con l'arma scelta. Da rifare ogni volta che nasce una battaglia nuova.
func _arma_tutti() -> void: for u in battle.units: if Battle.posto(u.id) < Battle.IN_SQUADRA: u.armamento = armi[Battle.lato(u.id)][Battle.posto(u.id)]

# --- comandi

func _unhandled_input(ev: InputEvent) -> void:
	if battle == null or cover.visible: return
	if ev is InputEventMouseMotion: _hover(_pick(ev.position))
	elif ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT: _click(_pick(ev.position))
	elif ev is InputEventKey and ev.pressed and not ev.echo:
		if ev.keycode == KEY_TAB: _select_next(); _parla("scelto", selected)
		elif ev.keycode == KEY_SPACE: premo_fine()
		elif ev.keycode >= KEY_1 and ev.keycode < KEY_1 + Battle.IN_SQUADRA: _pick_card(ev.keycode - KEY_1)
		elif ev.keycode == KEY_ESCAPE: _menu("PAUSA", "", true)

## Prima le sagome, poi il pavimento: cliccare addosso a un soldato vale come cliccare la sua casella.
func _pick(m: Vector2) -> Vector2i:
	var best := 0.0; var out := Vector2i(-1, -1)
	for p in pieces:
		if not p.visible: continue
		var a := rig.cam.unproject_position(p.position); var b := rig.cam.unproject_position(p.position + Vector3(0, 1.2, 0)); var r := a.distance_to(b) * 0.24
		var d := m.distance_to(Geometry2D.get_closest_point_to_segment(m, a, b)); if d < r and r - d > best: best = r - d; out = p.cell
	if out.x >= 0: return out
	var hit: Variant = Plane(Vector3.UP, 0).intersects_ray(rig.cam.project_ray_origin(m), rig.cam.project_ray_normal(m))
	if hit == null: return out
	var c := Vector2i(floori(hit.x), floori(hit.z)); return c if map.board.in_bounds(c) else out

func _mine(c: Vector2i) -> int:
	for u in battle.living(viewer): if u.cell == c: return u.id
	return -1

func _foe(c: Vector2i) -> Unit:
	for u in battle.visible_enemies(viewer): if u.cell == c: return u
	return null

func _my_turn() -> bool:
	if battle == null or busy or battle.is_over or battle.current_team != viewer: return false
	var rete := _rete()
	if rete == null or not rete.attivo: return true
	if not rete.connesso or _online_in_corso or not _online_coda.is_empty(): return false
	return _online_tocca_a_me()

func _click(c: Vector2i) -> void:
	if not _my_turn() or c.x < 0: return
	var id := _mine(c)
	if id >= 0: _scelgo(id); return
	if selected < 0: return
	var f := _foe(c)
	if f != null:
		if not battle.preview_shot(battle.get_unit(selected), f).is_empty(): await _act({type = "shoot", unit = selected, target = f.id})
	elif reach.has(c): await _act({type = "move", unit = selected, to = c})

func _pick_card(i: int) -> void:
	if not _my_turn(): return
	var id := Battle.numero(viewer, i)
	if battle.get_unit(id).is_alive(): _scelgo(id); rig.look(Mappa.at(battle.get_unit(id).cell))

func _select(id: int) -> void:
	if id >= 0 and id != selected: _ag().suona("selezione")
	selected = id; _refresh()

## Lo ha voluto chi gioca, e lui risponde. Quando si passa da soli al prossimo, no.
func _scelgo(id: int) -> void:
	var prima := selected; _select(id)
	if id != prima: _parla("scelto", id)

func _select_next() -> void:
	if not _my_turn(): return
	for k in range(1, Battle.IN_SQUADRA + 1):
		var id := Battle.dopo(viewer, selected, k); var u := battle.get_unit(id)
		if u.is_alive() and u.ap > 0: _select(id); rig.look(Mappa.at(u.cell)); return
	_select(-1)

func _hover(c: Vector2i) -> void:
	if c == hover: return
	hover = c; _refresh()

# --- turno ed eventi

## Il gesto di chi agisce, mentre l'azione si vede sulla mappa.
func _gesto(a: Dictionary) -> void:
	var p := pieces[a.unit] if a.has("unit") else null
	match a.type:
		"search": p.face(a.to - p.cell); p.fruga()
		"revive": p.face(pieces[a.target].cell - p.cell); p.soccorre()
		"move": if Battle.lato(a.unit) == viewer: _parla("muove", a.unit)

func _act(a: Dictionary) -> void:
	if _online_intercetta(a): return
	busy = true; var g := game; var ev := _applica(a); _refresh()
	if not ev.is_empty(): _gesto(a)
	await _play(ev)
	if g != game: return
	busy = false
	if battle.is_over: _finish()
	elif a.get("type") != "scambia" and battle.get_unit(selected) != null and battle.get_unit(selected).ap < 1 and battle.current_team == viewer: _select_next()
	_refresh()

## Ogni comando passa di qui: le regole rispondono, la cronaca segna.
func _applica(a: Dictionary) -> Array[Dictionary]:
	var ev := battle.apply(a); cronaca.segna(a, ev); return ev

# --- online: host autoritativo, conferme in coda, hash e snapshot ---
func _rete() -> Node: return get_node_or_null("/root/ReteOnline") if is_inside_tree() else null
func _online() -> bool:
	var rete := _rete(); return rete != null and rete.attivo and rete.avviata
func _online_config() -> Dictionary:
	var rete := _rete(); return rete.config if rete != null else {}
func _online_seme() -> int: return int(_online_config().get("seme", randi())) if _online() else randi()
func _online_viewer() -> int:
	var rete := _rete()
	return rete.giocatore if _online() and rete.modo == "deathmatch" else 0
func _online_squadre() -> Array:
	if _online() and _online_config().has("squadre"):
		var out: Array = []
		for squadra in _online_config().squadre:
			var ruoli: Array = []
			for r in squadra: ruoli.append(int(r))
			out.append(ruoli)
		if out.size() == 2: return out
	return Libreria.squadre()
## Online le armi le decide chi crea la stanza, insieme alle squadre: devono essere le stesse sui due computer.
func _online_armi() -> Array:
	if not _online(): return Libreria.armamenti(squadre)
	var v: Array = _online_config().get("armi", []); if v.size() != 2: v = [[], []]
	return range(2).map(func(t: int) -> Array: return range(squadre[t].size()).map(func(i: int) -> String: return str(v[t][i]) if i < v[t].size() and Armeria.puo(squadre[t][i], str(v[t][i])) else ""))
func _online_tocca_a_me() -> bool: return true ## coop lo restringe
func _online_collega() -> void:
	var rete := _rete()
	if rete == null: return
	rete.valida = _online_valida; rete.occupata = func() -> bool: return _online_in_corso
	for filo: Array in [[rete.conferma, _online_conferma], [rete.connessione_cambiata, _online_connessione], [rete.snapshot_ricevuto, _online_snapshot], [rete.rifiuto, _online_rifiuto]]:
		var da: Signal = filo[0]; var a: Callable = filo[1]
		if not da.is_connected(a): da.connect(a); tree_exiting.connect(func() -> void: da.disconnect(a), CONNECT_ONE_SHOT)
## Cambiando scena la vecchia vive ancora fino a fine fotogramma: per questo si stacca. Quello che arriva intanto lo legge dal registro la scena nuova.
func _online_intercetta(a: Dictionary) -> bool:
	if not _online() or _online_esegui or _online_replay: return false
	busy = true; _refresh()
	if not _rete().invia_intento(a):
		busy = false; _refresh()
	return true
## Un comando che manca qui, online viene rifiutato: prova_online_due.gd li confronta con quelli che la partita e il computer sanno dare.
const ONLINE_AZIONI := ["borsa", "c4", "salta", "spacca", "move", "gira", "shoot", "card", "search", "dart", "revive", "guard", "suppress", "barrel", "disarm", "force", "bandage", "loot", "medica", "quadro", "knife", "react", "look", "camera", "camera_take", "camera_shot", "cane", "lancia", "ricarica", "sparisce", "ordine", "scambia", "smash", "clear", "climb", "turret_shot", "inginocchia", "rialza", "end_turn", "passa"]
func _online_azioni() -> Array: return ONLINE_AZIONI   # chi aggiunge comandi li mette qui
## Il comando esiste, e quello che porta con se e del tipo giusto.
func _online_forma_ok(a: Dictionary) -> bool:
	if str(a.get("type", "")) not in _online_azioni(): return false
	if a.has("to") and not a.to is Vector2i: return false
	if a.has("verso") and not a.verso is Vector2i: return false
	if a.has("target") and (not a.target is int or a.target < 0 or a.target >= battle.units.size()): return false
	if a.has("card") and (not a.card is int or a.card < 0 or a.card > 20): return false
	return true
func _online_valida(a: Dictionary, chi: int) -> bool:
	if battle == null or battle.is_over or not _online() or not _online_forma_ok(a): return false
	var rete := _rete(); var tipo := str(a.type)
	if rete.modo == "coop":
		if chi == Giocatori.COMPUTER: return battle.current_team == 1 and (tipo == "end_turn" or _online_unita_ok(a, 1))
		if battle.current_team != 0 or chi != _online_tocca(): return false
		return _online_unita_ok(a, 0)
	if chi < 0 or chi > 1 or battle.current_team != chi: return false
	return tipo == "end_turn" or _online_unita_ok(a, chi)
func _online_tocca() -> int: return 0 ## coop lo restringe
func _online_unita_ok(a: Dictionary, team: int) -> bool:
	if not a.has("unit") or not a.unit is int: return false
	var u := battle.get_unit(a.unit)
	return u != null and u.team == team and u.is_alive() and (u.ap > 0 or a.type == "scambia")   # cambiare arma non costa azioni
func _online_conferma(_seq: int, _chi: int, _azione: Dictionary) -> void: _online_accoda()
## Dal registro, in ordine e senza buchi.
func _online_accoda() -> void:
	for voce in _rete().registro:
		if int(voce.seq) > _online_ultima: _online_ultima = int(voce.seq); _online_coda.append(voce.duplicate(true))
	_online_processa()
func _online_processa() -> void:
	if _online_in_corso: return
	_online_in_corso = true; var cambiata := false
	while not _online_coda.is_empty():
		if int(_online_coda[0].seq) == _online_seq_cpu: break ## la esegue _online_cpu, dentro il turno CPU
		var voce: Dictionary = _online_coda.pop_front()
		if int(voce.seq) <= _online_seq_fatta: continue
		busy = true; _online_esegui = true
		await _online_esegui_azione(voce.azione)
		_online_esegui = false
		_online_fatta(int(voce.seq)); cambiata = voce.azione.type == "scambia"
	_online_in_corso = false
	if not is_inside_tree(): return
	if battle != null and not battle.is_over and _rete().connesso:
		busy = false; var u := battle.get_unit(selected)
		if _my_turn() and not cambiata and (u == null or not u.is_alive() or u.ap < 1): _select_next()   # chi ha ancora azioni resta scelto
	_refresh(); _rete().riprendi_attesa()
## Fin qui i due computer hanno fatto le stesse mosse: si confrontano. Quella che fa cominciare il nemico si chiude prima delle sue.
func _online_fatta(seq: int) -> void:
	if seq <= _online_seq_fatta or not is_inside_tree() or _online_vecchia: return
	_online_seq_fatta = seq; _rete().registra_hash(seq, _online_hash())
func _online_esegui_azione(a: Dictionary) -> void:
	if str(a.get("type", "")) == "end_turn":
		await end_turn()
	elif str(a.get("type", "")) == "passa":
		await _online_passa(a)
	else:
		await _act(a)
func _online_passa(_a: Dictionary) -> void: pass ## coop lo esegue
func _online_hash() -> int:
	if battle == null: return 0
	var pezzi: Array[String] = [str(battle.current_team), str(battle.round_number), str(battle.winner)]
	for u in battle.units:
		var x := u as UnitaCarte
		pezzi.append("%d:%d:%d,%d:%d:%d:%d:%s:%d:%d:%d:%d:%d:%s" % [u.id, u.team, u.cell.x, u.cell.y, u.hp, u.ap, int(u.has_shot), ",".join(PackedStringArray(x.mano.map(func(c: int) -> String: return str(c)))) if x != null else "", x.scudo if x != null else 0, x.dardi if x != null else 0, x.sangue if x != null else 0, x.a_terra if x != null else 0, x.arma if x != null else 0, u.armamento])
		if x != null and x.role == Unit.Role.GRENADIER: pezzi.append(str(x.colpi))
		if x != null and x.role == Unit.Role.BREACHER and battle is BattagliaVarchi: pezzi.append(str((battle as BattagliaVarchi).cariche_di(x)))
		if x != null and x.altra != "": pezzi.append(x.altra + str(x.scambiato))
		if x != null and x.ha_zaino: pezzi.append("z" + str(x.zaino))
		if x != null: pezzi.append("%d%s%d" % [x.caricatore, x.pistola, int(x.in_pugno)])
		if x != null: pezzi.append("%d%d%d%d" % [x.andatura, x.fiato, int(x.trema), x.sforzi])
		if x != null and (x.nascosto or x.comandato): pezzi.append("%d%d" % [int(x.nascosto), int(x.comandato)])
	return ("|".join(pezzi)).hash()
func _online_connessione(connesso: bool) -> void:
	if not _online(): return
	busy = not connesso
	_online_mostra_avviso("" if connesso else ("CHI OSPITAVA HA CHIUSO LA STANZA" if _rete().chiusa else "CONNESSIONE PERSA · partita in pausa, riconnessione..."))
	_refresh()
func _online_rifiuto(motivo: String) -> void:
	busy = false; _online_mostra_avviso(motivo); _refresh()
func _online_mostra_avviso(t: String) -> void:
	_online_avviso.text = t
	_online_avviso.visible = t != ""
func _online_snapshot(snap: Dictionary) -> void:
	if not _online() or snap.is_empty() or _online_vecchia: return
	var rete := _rete(); var musica := get_node_or_null("/root/Musica")
	if int(snap.get("separati", 0)) > rete.rifatta_fino:   # i due computer non sono piu uguali: si rifa la partita da capo fin qui, in un attimo
		if rete.rifatte >= 3: _online_mostra_avviso("Le due partite non sono piu uguali: conviene ricominciare."); return
		rete.rifatte += 1; rete.rifatta_fino = rete.ultimo_seq; _online_vecchia = true   # le mosse che arrivano prima del cambio di scena le rifa quella nuova: da qui direbbe ancora lo stato sbagliato, e si rifarebbe due volte
		if musica != null: musica.vai_online()
		return
	_online_accoda()
## Chi rientra, o chi ha caricato la mappa quando gli altri avevano gia mosso: le mosse fatte finora, senza guardarle.
func _online_replay_registro() -> void:
	var rifare: Array = _rete().registro.filter(func(v: Dictionary) -> bool: return int(v.seq) > _online_ultima)
	if rifare.is_empty(): return
	_online_replay = true; busy = true
	for voce in rifare:
		var a: Dictionary = voce.azione
		if str(a.get("type", "")) == "passa":
			_online_passa_rapido(a)
		else:
			_online_rigioca(a)
		_online_seq_fatta = int(voce.seq); _online_ultima = _online_seq_fatta
	_online_replay = false; _rete().registra_hash(_online_seq_fatta, _online_hash())
	_online_sincronizza_pedine()
	busy = false; selected = -1; _show_side(true)
	if _my_turn(): _select_next()
	_refresh()
func _online_passa_rapido(_a: Dictionary) -> void: pass ## coop lo esegue
func _online_rigioca(a: Dictionary) -> void: _applica(a)
func _online_sincronizza_pedine() -> void:
	for u in battle.units:
		var p := pieces[u.id]
		p.hp = u.hp; p.cell = u.cell; p.position = Mappa.at(u.cell); p.rest(map.board)
	_show_side(true)


## SPAZIO e il pulsante: un soldato alla volta, poi il turno (partita_turni.gd).
func premo_fine() -> void: end_turn()
func end_turn() -> void:
	if _online() and not _online_esegui and not _online_replay:
		if _my_turn(): busy = true; _rete().invia_intento({type = "end_turn"})
		return
	if battle == null or battle.is_over: return
	if not _online() and not _my_turn(): return
	_ag().suona("fine_turno"); _ag().suona("radio_statica", Vector3.INF, Vector3.INF, -8.0)
	selected = -1; _applica({type = "end_turn"})
	if battle.is_over: _finish(); return
	if cpu == null:
		if _online():
			busy = battle.current_team != viewer; _refresh()
			if not busy: _select_next()
			return
		busy = true; _refresh(); _menu("TURNO " + TEAM[1 - viewer], "Passa il mouse all'altro giocatore: niente sbirciate.", false, true); return
	busy = true; _refresh(); var g := game; await get_tree().create_timer(0.5).timeout
	while g == game and not battle.is_over and battle.current_team == cpu.team:
		var a := cpu.choose(battle); await _play(_applica(a)); if g != game: return
		await get_tree().create_timer(0.12).timeout
	if g != game: return
	busy = false
	if battle.is_over: _finish()
	else: _select_next(); _refresh()

func _show_side(instant: bool) -> void:
	for p in pieces:
		var u := battle.get_unit(p.unit_id); p.visible = u.is_alive() and (u.team == viewer or battle.visible_enemies(viewer).has(u))
	sangue.guarda(viewer); _fog(instant); var c := Vector3.ZERO; var l := battle.living(viewer)
	for u in l: c += Mappa.at(u.cell)
	rig.look(c / maxi(1, l.size())); _refresh()

func _fog(instant := false) -> void:
	var v: Array[Vector2i] = []
	for p in pieces: if Battle.lato(p.unit_id) == viewer and p.hp > 0: v.append(p.cell)
	map.set_seen(v, instant)

## Mostra solo cio che la squadra di chi guarda puo sapere.
func _play(events: Array[Dictionary]) -> void:
	var g := game; var moved: Pedina = null
	for e in events:
		if g != game: return
		var seen: bool = viewer in e.seen_by
		match e.type:
			"step":
				var p := pieces[e.unit]; moved = p; sangue.passo(e.unit, Mappa.at(p.cell), Mappa.at(e.to), _perde(e.unit), seen and p.visible, _chi_vede(e.unit))
				if seen and p.visible:
					if Battle.lato(p.unit_id) != viewer: rig.look(Mappa.at(e.to))
					_ag().passo(p.position, rig.goal, "detriti" if effetti.danni != null and effetti.danni.rottami.sotto(Mappa.at(e.to)) else ""); await p.step(e.to, true)
				else: p.step(e.to, false)
				if Battle.lato(p.unit_id) == viewer: _fog()
			"spotted":
				if seen: _ag().suona("radio_click"); pieces[e.unit].visible = true; _contatto(e.unit); _pop(pieces[e.unit].position, "!", Color(1, 0.8, 0.2)); await get_tree().create_timer(0.25).timeout
			"lost": if seen: pieces[e.unit].visible = false
			"shot": _autore = e.unit; await _shot(e)
			"eliminated": await _cade(e.unit)
		if g == game: over.queue_redraw()
	if g == game and moved != null: moved.rest(map.board)

# --- chi parla (audio/voci.gd) e chi ricarica (audio/armi.gd)

var _autore := -1            # chi ha agito per ultimo: se qualcuno cade, e stato lui

## Parla solo chi si vede ed e in piedi.
func _parla(evento: String, id: int, aspetta := 0.0) -> bool:
	if id < 0 or not pieces[id].visible or pieces[id].hp <= 0 or cover.visible: return false
	return _ag().voci.di(evento, id, pieces[id].ruolo, Battle.lato(id) == viewer, aspetta)

## Il narratore (audio/narratore.gd): dice a che cosa si gioca e com'e finita.
func _annuncia_modo() -> void: _ag().narratore.modalita(modo)
func _annuncia_fine(esito: int) -> void: _ag().narratore.di(["pareggio", "vittoria", "sconfitta"][esito], 0.5)

## La missione comincia: uno dei miei carica gli altri.
func _si_parte() -> void: _ag().voci.zitti(); _parla("inizio", selected if selected >= 0 else _vicino(rig.goal, viewer), 0.9)

## Il compagno in piedi piu vicino: risponde o avvisa lui.
func _vicino(dove: Vector3, lato: int, fuori := -1) -> int:
	var o := -1; var m := INF
	for p in pieces:
		if Battle.lato(p.unit_id) == lato and p.unit_id != fuori and p.hp > 0 and p.visible and p.position.distance_to(dove) < m: m = p.position.distance_to(dove); o = p.unit_id
	return o

func _contatto(id: int) -> void:
	var chi := _vicino(pieces[id].position, viewer)
	if pieces[id].ruolo != Unit.Role.SNIPER or not _parla("contatto_cecchino", chi): _parla("contatto", chi)

## Colpito e ancora in piedi: si lamenta, o chiama aiuto se gli resta poco.
func _lamenta(id: int, danno: int) -> void:
	if danno > 0 and pieces[id].hp > 0: _parla("grave" if pieces[id].hp <= 1 and Battle.lato(id) == viewer else "ferito", id)

## Uno e caduto: i suoi lo piangono, chi l'ha preso lo dice e un compagno gli risponde. L'ultima parola della partita e di _finish.
func _commenta(id: int) -> void:
	if battle.is_over: return
	if Battle.lato(id) == viewer:
		if battle.living(viewer).filter(func(u: Unit) -> bool: return u.role != Unit.Role.DOG).size() == 1: _ag().narratore.di("ultimo", 0.4)
		else: _parla("perso", _vicino(pieces[id].position, viewer, id))
	elif _autore >= 0 and Battle.lato(_autore) == viewer and _parla("giu", _autore): _parla("bravo", _vicino(pieces[_autore].position, viewer, _autore))

## Dopo ogni attacco si cambia il caricatore. Solo scena: i colpi non si contano e nessuno aspetta.
func _ricarica(id: int) -> void:
	var p := pieces[id]; if not p.visible or p.hp <= 0: return
	var mio := Battle.lato(id) == viewer; _ag().armi.ricarica(p.suono(), p.position, rig.goal, mio); p.ricarica()
	if mio: _parla("ricarica", id)

## Ha sparato con l'arma speciale? Lo sa partita_tattica.gd.
func _speciale(_id: int) -> bool: return false

## La vampa esce dalla bocca vera dell'arma e il bossolo dalla sua finestra. Restituisce da dove parte il proiettile.
func _lampo(a: Pedina, dir: Vector3) -> Vector3:
	var b := a.bocca(); effetti.sparo(b, dir, a.grosso, a.espulsione() if a.da_sola() else Vector3.INF, a.a_pallini()); return b

## Le armi che si aprono a mano: revolver, doppietta, otturatore, pompa.
func _bossoli(quanti: int, p: Pedina) -> void:
	if p.visible: effetti.bossoli(p.espulsione(), Vector3(sin(p.fig.rotation.y), 0, cos(p.fig.rotation.y)), quanti, p.grosso, p.a_pallini(), quanti > 1)


# --- il colpo decisivo (effetti/colpo_decisivo.gd)

const OGNI_TANTO := 0.35     # quante cadute normali si vedono al rallentatore, mai due di fila
var _caso := RandomNumberGenerator.new()   # suo: non sposta i dadi della partita
var _senza := 0              # cadute viste dall'ultima al rallentatore
var _finale := false
var _in_caduta := {}

## 0: si vede come sempre. 1: al rallentatore. 2: e quello che chiude la partita. Mai per chi non si vede.
func _momento(id: int) -> int:
	if not pieces[id].visible or cover.visible: return 0
	var t := Battle.lato(id)
	if battle.is_over and battle.living(t).is_empty() and not _finale and not pieces.any(func(p: Pedina) -> bool: return Battle.lato(p.unit_id) == t and p.unit_id != id and p.hp > 0): _finale = true; return 2
	if battle.is_over: return 0
	_senza += 1
	if _senza < 2 or _caso.randf() > OGNI_TANTO: return 0
	_senza = 0; return 1

const CAUSE := {barile = "barile esplosivo", granata = "granata", claymore = "claymore", filo = "filo a strappo", fuoco = "molotov", sangue = "emorragia", lancia = "lanciagranate", cane = "cane robot"}

func _apri_decisivo(id: int, spara: int, momento: int) -> void:
	var u := battle.get_unit(id); var a := pieces[spara] if spara >= 0 and pieces[spara].visible else null; var giu: String = NAMES[u.role].to_upper() + " A TERRA"
	var c: String = cronaca.caduta.get(id, {causa = ""}).causa; var da: String = "colpito da " + NAMES[battle.get_unit(spara).role].to_upper() if a != null else CAUSE.get(c, "")
	decisivo.apri(pieces[id], a, momento == 2, {titolo = "COLPO DECISIVO", colore = Stile.ORO, sotto = giu + ("   -   " + da if da != "" else "")} if momento == 2 else {titolo = giu, colore = Stile.SQUADRA[u.team], sotto = da})

## Al rallentatore spariscono i segni di gioco.
func _scena(aperta: bool) -> void: select_ring.layers = 0 if aperta else 1

## Il sangue lo vedono la squadra di chi lo perde e chi sta guardando adesso.
func _chi_vede(id: int) -> int: return 1 << viewer | 1 << (Battle.lato(id))

## Emorragia aperta: solo dove le regole ce l'hanno.
func _perde(_id: int) -> bool: return false

var _botta := {}             # soldato -> [arma, verso]: l'ultima cosa che l'ha colpito. Ogni arma si sente e uccide a modo suo (operatori/corpo.gd)

func _ferito(e: Dictionary, i: int, n: int) -> void:
	var a := pieces[e.unit]; var b := pieces[e.target]
	if not e.hit or not b.visible: return
	var arma := a.ferita(); var dir := ((b.position - a.position) * Vector3(1, 0, 1)).normalized() if a.visible else Vector3.ZERO   # chi spara dal buio non lascia una direzione
	_colpito_da(e.target, arma, dir, e.damage)
	if e.damage <= 0: return
	sangue.colpo(b.position + Vector3(0, 0.85, 0), dir, arma, 1.0 / n, e.damage / 3.0, i == n - 1, _chi_vede(e.target)); sangue.ferite[e.target] = 1.0
	if i == n - 1 and b.posa != "morto": sangue.sgorga(b, arma, _chi_vede(e.target))

## Il soldato lo sente. Se era l'ultimo colpo cade subito, a meno che non debba vedersi al rallentatore.
func _colpito_da(id: int, arma: String, dir: Vector3, _danno: int) -> void:
	_botta[id] = [arma, dir]; var p := pieces[id]
	if p.visible: p.accusa(dir, arma, sangue.ingombri(p.position)); smembra.ferito(p, arma, dir, _danno, _accanto(p), _chi_vede(id))

## Chi ha colpito e a due caselle o meno? Da vicino i pallini strappano.
func _accanto(p: Pedina) -> bool: var d := pieces[_autore].cell - p.cell if _autore >= 0 and _autore < pieces.size() and pieces[_autore].visible else Vector2i(9, 9); return maxi(absi(d.x), absi(d.y)) <= 2

var _momenti := {}           # gia deciso se si vede al rallentatore

func _muore_ora(id: int) -> void:
	if not _momenti.has(id) and not decisivo.attivo: _momenti[id] = _momento(id)
	if _momenti.get(id, 0) == 0: _abbatti(id)

## Resta a terra perche il medico lo puo salvare?
func _resta(_id: int) -> bool: return false

func _abbatti(id: int) -> void:
	var p := pieces[id]; if _in_caduta.has(id) or p.posa == "morto": return
	var c: Array = _botta.get(id, ["sfinito", Vector3.ZERO]); var chi := _chi_vede(id); var suolo := p.position; _botta.erase(id)
	_in_caduta[id] = true; sangue.ferite.erase(id); sangue.suole.erase(id)
	if p.visible:
		p.a_terra.connect(func(dove: Vector3) -> void: _ag().suona("caduta", dove, rig.goal); effetti.polvere(dove, 1.2); sangue.cade(dove, (dove - suolo) * Vector3(1, 0, 1), 0.0, chi, c[0]), CONNECT_ONE_SHOT)
		sangue.sgorga(p, c[0], chi)
		if p is PedinaZombie or not _resta(id): smembra.caduto(p, c[0], c[1], _accanto(p), decisivo.attivo, chi)
	else: _ag().suona("caduta", p.position, rig.goal)
	await p.die(1.6 if decisivo.attivo else 0.4, c[0], c[1], sangue.ingombri(p.position), not _resta(id)); _in_caduta.erase(id)

func _cade(id: int) -> void:
	var g := game; var p := pieces[id]
	if p.posa != "morto" and not decisivo.attivo:
		var m: int = _momenti[id] if _momenti.has(id) else _momento(id)
		if m > 0: _apri_decisivo(id, -1, m); await get_tree().create_timer(0.6).timeout; if g != game: return
		decisivo.colpo()
	_momenti.erase(id); _abbatti(id); p.hp = 0; _fog()
	var scena := decisivo.attivo
	while g == game and ((_in_caduta.has(id) and not scena) or decisivo.attivo): await get_tree().process_frame
	if scena and g == game: p.fine_caduta(); p.visible = _resta(id)
	if g == game: _commenta(id)

func _arrivato(i: int, n: int, e: Dictionary) -> void:
	var fine: bool = i == n - 1 and e.get("mortale", false)
	if decisivo.attivo and i == n - 1: decisivo.colpo(); _ag().suona("impatto_operatore", pieces[e.target].position, rig.goal, -3.0); fine = true
	_ferito(e, i, n)
	if i == n - 1 and not e.hit: _ag().armi.passa(pieces[e.target].position, rig.goal, Battle.lato(e.target) == viewer)
	if fine: _botta[e.target] = _botta.get(e.target, [pieces[e.unit].ferita(), Vector3.ZERO]); _abbatti(e.target)
	_arriva(i, n, e)

func _shot(e: Dictionary) -> void:
	var a := pieces[e.unit]; var b := pieces[e.target]; var d := b.cell - a.cell; var from_seen := a.visible; var g := game
	var mortale: bool = e.hit and b.hp > 0 and b.hp - e.damage <= 0; e = e.duplicate(); e.mortale = mortale; e.speciale = _speciale(e.unit); a.impugna(e.speciale)   # deciso qui: se il PC rallenta il proiettile arriva quando la vita e gia stata tolta
	var m := _momento(e.target) if mortale else 0
	if mortale: _momenti[e.target] = 0   # deciso adesso, non si tira due volte
	if m > 0: _apri_decisivo(e.target, e.unit, m); a.face(d); await get_tree().create_timer(0.35).timeout; if g != game: return
	a.face(d); a.pose("aim_m"); rig.look((a.position + b.position) / 2 if from_seen else b.position); if from_seen: _ag().armi.imbraccia(a.position, rig.goal)
	await get_tree().create_timer(0.35).timeout
	var dir := (b.position - a.position).normalized(); var side := dir.cross(Vector3.UP) * (0.0 if e.hit else (0.5 if randf() < 0.5 else -0.5))
	var t := b.position + Vector3(0, 0.85, 0) + side
	if not e.hit: t += dir * 0.9; t.y = 0.05   # i colpi a vuoto alzano polvere dietro il bersaglio
	var cosa := "terra" if not e.hit else ("scudo" if e.get("absorbed", 0) > 0 else "carne"); var n: int = a.raffica[0]; var via := _ora
	_ag().spara(a.suono(), a.position, rig.goal, from_seen, n, a.raffica[1])   # la raffica e un suono solo
	for i in n:
		var bocca := _lampo(a, dir) if from_seen else t - dir * 2.0 + Vector3(0, 0.0 if e.hit else 0.9, 0); rig.scossa(0.12 * a.grosso)
		_proiettile(bocca, t + Vector3(randf_range(-0.09, 0.09), randf_range(-0.1, 0.1) if e.hit else 0.0, randf_range(-0.09, 0.09)), dir, cosa, a.grosso, _arrivato.bind(i, n, e))
		if a.a_pallini(): for k in PALLINI: _proiettile(bocca, b.position + dir * randf_range(0.7, 1.9) + dir.cross(Vector3.UP) * randf_range(-0.62, 0.62) + Vector3(0, 0.05, 0), dir, "terra", 0.6)   # gli altri gli passano intorno e finiscono dietro
		if i == n - 1: decisivo.parte()
		await get_tree().create_timer(maxf(0.001, via + (i + 1) * a.raffica[1] - _ora)).timeout   # contati dal primo colpo: i lampi restano sul suono
		if g != game: return   # hanno ricominciato a meta raffica
	if e.hit:
		if not _in_caduta.has(e.target): _ag().suona("impatto_operatore", b.position, rig.goal, -3.0)
	elif effetti.danni == null:   # con i danni ogni proiettile suona sul materiale che colpisce
		_ag().impatto("terra" if _ag().mappa != "magazzino" else "cemento", b.position, rig.goal)
	if e.hit: rig.scossa(0.25)
	b.hp -= e.damage; _pop(b.position, "-%d" % e.damage if e.hit else "MANCATO", Color(1, 0.3, 0.2) if e.hit else Color(0.85, 0.88, 0.9))
	if not mortale: _dopo_il_colpo(e, a, b)
	await get_tree().create_timer(0.6).timeout
	if g != game: return
	a.rest(map.board); a.face(d)
	if not e.get("ancora", false): _ricarica(e.unit)

const PALLINI := 4
func _proiettile(da: Vector3, a: Vector3, dir: Vector3, cosa: String, grosso: float, arriva := Callable()) -> void:
	var q := MeshInstance3D.new(); var m := BoxMesh.new(); m.size = Vector3(0.03, 0.03, 0.7) * grosso; q.mesh = m; q.material_override = Pedina.glow(Color(1, 0.7, 0.3), 3.0); add_child(q); q.look_at_from_position(da, a)
	var tw := q.create_tween(); tw.tween_property(q, "position", a, 0.08); tw.tween_callback(q.queue_free); tw.tween_callback(effetti.impatto.bind(a, dir, cosa))
	if arriva.is_valid(): tw.tween_callback(arriva)

## Uno dei due dice la sua: chi e stato preso, chi ha sbagliato, chi si e sentito fischiare i colpi intorno.
func _dopo_il_colpo(e: Dictionary, a: Pedina, b: Pedina) -> void:
	var mio := Battle.lato(e.target) == viewer
	if e.hit:
		if mio or not _parla("colpito", e.unit): _lamenta(e.target, e.damage)
	elif not mio:
		if not e.get("sopprime", false): _parla("mancato", e.unit)
	elif not (a.visible and a.position.y - b.position.y > 0.9 and _parla("dall_alto", e.target)): _parla("sotto_tiro", e.target)

## Per chi aggiunge regole (partita_tattica.gd): il proiettile numero i e arrivato; una carica e esplosa.
func _arriva(_i: int, _n: int, _e: Dictionary) -> void: pass
func _scoppiato() -> void: pass

const SCRITTA_ALTA := 0.7   # quanto una scritta sta sopra l'altra
var _scritte_vive: Array[Label3D] = []   # le scritte in volo sulle teste

func _pop(p: Vector3, s: String, c: Color) -> void:
	if decisivo.attivo: return   # al rallentatore parlano le sue scritte
	var l := Label3D.new(); l.text = s; l.font = Stile.TITOLI; l.font_size = 66; l.pixel_size = 0.006; l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; l.no_depth_test = true; l.modulate = c; l.outline_size = 16; l.position = p + Vector3(0, 1.7, 0)
	for q in _scritte_vive:   # due sulla stessa testa si impilano: si devono leggere tutte e due
		if absf(q.position.x - l.position.x) < 0.5 and absf(q.position.z - l.position.z) < 0.5 and absf(q.position.y - l.position.y) < SCRITTA_ALTA: l.position.y = q.position.y + SCRITTA_ALTA
	_scritte_vive.append(l); add_child(l)
	var tw := l.create_tween(); tw.tween_property(l, "position:y", l.position.y + 0.7, 0.9); tw.parallel().tween_property(l, "modulate:a", 0.0, 0.9).set_ease(Tween.EASE_IN); tw.tween_callback(func() -> void: _scritte_vive.erase(l); l.queue_free())

func _finish() -> void:
	busy = true; _refresh()
	_ag().ambiente_ferma()
	if battle.winner == viewer: _ag().suona("vittoria")
	elif battle.winner >= 0: _ag().suona("sconfitta")
	else: _ag().suona("radio_statica")
	_annuncia_fine(0 if battle.winner < 0 else (1 if battle.winner == viewer or cpu == null and not _online() else 2)); var parla := _vicino(rig.goal, viewer)
	if parla >= 0 and battle.winner >= 0: _ag().voci.di("vittoria" if battle.winner == viewer else "sconfitta", parla, pieces[parla].ruolo, true, 0.9)
	if get_node_or_null("/root/Musica"): get_node("/root/Musica").in_menu()
	var w := battle.winner
	var festa: Array[Pedina] = pieces.filter(func(p: Pedina) -> bool: return p.visible and p.hp > 0 and Battle.lato(p.unit_id) == w)
	for p in festa: p.esulta()
	_menu("PAREGGIO" if w < 0 else "VINCE IL " + TEAM[w], "Vita rimasta: blu %d, rosso %d" % [battle.total_hp(0), battle.total_hp(1)])
	if festa.is_empty(): return
	var lontano := func(p: Pedina) -> float: return festa.reduce(func(t: float, q: Pedina) -> float: return t + p.position.distance_to(q.position), 0.0)
	festa.sort_custom(func(a: Pedina, b: Pedina) -> bool: return lontano.call(a) < lontano.call(b))
	rig.look(festa[0].position); cover.modulate.a = 0.0; _cover_tw = create_tween(); _cover_tw.tween_interval(1.5); _cover_tw.tween_property(cover, "modulate:a", 1.0, 0.4)

# --- interfaccia

func _refresh() -> void:
	if battle == null: return
	var marks := {}; reach = {}; var u := battle.get_unit(selected); var text := ""
	if u != null and _my_turn() and u.is_alive():
		if u.ap > 0:
			reach = battle.reachable(u); reach.erase(u.cell); reach_da = u.cell
			for c in reach: marks[c] = 1
		for f in battle.visible_enemies(viewer): if not battle.preview_shot(u, f).is_empty(): marks[f.cell] = 4
		text = "%s: movimento %d, gittata %d" % [NAMES[u.role], u.passo(), u.gittata()]
		var foe := _foe(hover)
		if foe != null:
			var pv := battle.preview_shot(u, foe)
			if not pv.is_empty(): text = "SPARA A %s: %d%%, danno %d%s" % [NAMES[foe.role].to_upper(), pv.chance, pv.damage, " (in copertura)" if pv.damage == 1 else ""]
			elif u.has_shot: text = "Ha gia sparato in questo turno"
			elif u.ap < 1: text = "Azioni finite"
			elif not map.board.has_line_of_sight(u.cell, foe.cell): text = "Lui non lo vede: lo vede un compagno"
			else: text = "Fuori gittata"
	elif battle.current_team != viewer: text = "Turno avversario..."
	else: text = ""   # HAI FINITO al centro e il pulsante lo dicono gia
	select_ring.visible = u != null and u.is_alive() and u.team == viewer
	map.set_marks(marks); info.text = text; info.visible = text != ""; title.queue_redraw(); end_btn.disabled = not _my_turn(); end_btn.queue_redraw()
	for i in cards.size():
		var m := battle.get_unit(Battle.numero(viewer, i)); if vestito == null: cards[i].offset_top = -SCHEDA.y - (28 if m.id == selected else 16); cards[i].offset_bottom = cards[i].offset_top + SCHEDA.y; cards[i].queue_redraw()
	over.queue_redraw()

## I soldati fermi respirano e si guardano intorno. Pochi per fotogramma, a rotazione: 24 volte al secondo ognuno, a qualunque velocita vada il gioco.
var _giro_fiato := 0.0
func _respirano(dt: float) -> void:
	if pieces.is_empty(): return
	var da := floori(_giro_fiato); _giro_fiato += minf(dt * 24.0, 1.0) * pieces.size()
	for i in range(da, floori(_giro_fiato)): pieces[i % pieces.size()].respira(maxf(dt, 1.0 / 24.0))
	_giro_fiato = fposmod(_giro_fiato, pieces.size())

## Il braccio di chi lancia: l'oggetto parte quando la mano si apre. Chi non si vede non fa aspettare.
func _braccio(da: Vector3) -> void:
	for p in pieces:
		if p.visible and p.hp > 0 and da.distance_to(p.position + Vector3(0, 1.2, 0)) < 0.1: p.lancia(); await get_tree().create_timer(Pedina.RILASCIO).timeout; return

var _hud_t := 0.0
var _ora := 0.0
var _ecg_vita := {}      # id -> vita vista l'ultimo fotogramma (per accorgersi del colpo)
var _ecg_picco := {}     # id -> 1 appena colpito, cala da solo: BPM schizza, flash placca
var _ecg_battle: Battle  # partita nuova = memoria azzerata, niente falsi colpi
var _ecg_beep: AudioStreamPlayer

## ECG fluido e reattivo: solo la striscia si ridisegna a ogni fotogramma (60 FPS),
## la placca intera resta a 11. Colpo = picco BPM + flash; morte = linea piatta + beep.
func _ecg_aggiorna(dt: float) -> void:
	if battle == null: return
	if _ecg_battle != battle: _ecg_battle = battle; _ecg_vita.clear(); _ecg_picco.clear()
	for i in Battle.IN_SQUADRA:
		var u := battle.get_unit(Battle.numero(viewer, i))
		var prima: int = _ecg_vita.get(u.id, u.hp)
		if u.hp < prima:
			_ecg_picco[u.id] = 1.0; cards[i].queue_redraw()
			if u.hp <= 0 and prima > 0: _ecg_flatline()
		_ecg_vita[u.id] = u.hp
		var picco: float = _ecg_picco.get(u.id, 0.0)
		if picco > 0.0:
			picco = maxf(0.0, picco - dt / 1.4); _ecg_picco[u.id] = picco
			if picco > 0.0: cards[i].queue_redraw()   # il flash cala fluido, solo finche dura
	if not cover.visible:
		for striscia in ecg_strips: striscia.queue_redraw()

## Beep breve da linea piatta, generato: nessun file nuovo.
func _ecg_flatline() -> void:
	if _ecg_beep == null:
		_ecg_beep = AudioStreamPlayer.new(); _ecg_beep.volume_db = -20.0; add_child(_ecg_beep)
		var w := AudioStreamWAV.new(); w.format = AudioStreamWAV.FORMAT_8_BITS; w.mix_rate = 22050
		var dati := PackedByteArray()
		for n in int(22050 * 0.7):
			var t := float(n) / 22050.0; dati.append(128 + int(70.0 * sin(TAU * 920.0 * t) * exp(-t * 4.0)))
		w.data = dati; _ecg_beep.stream = w
	_ecg_beep.play()

func _process(_dt: float) -> void:
	_ora += _dt; _respirano(_dt); _ecg_aggiorna(_dt); _avviso_aggiorna(_dt)
	# Barra turno e placche a 11 fotogrammi al secondo; l'ECG sopra va a ogni fotogramma.
	_hud_t += _dt
	if vestito == null and _hud_t >= 0.09 and battle != null and not cover.visible:
		_hud_t = 0.0; title.queue_redraw()
		for c in cards: c.queue_redraw()
	if vestito != null: info.size.x = 0; fps.text = "%d FPS" % Engine.get_frames_per_second(); _segui(); return   # posti e misure li decide lui
	var vw := get_viewport().get_visible_rect().size.x; var tw := clampf(vw - 620.0, 440.0, 940.0)
	if absf(title.size.x - tw) > 1.0: title.offset_left = -tw / 2; title.offset_right = tw / 2; title.offset_bottom = 94.0 * tw / 940.0
	# La barra allarme sta sotto la barra turno: dentro copriva la prima placca della coda ordini.
	var barra_allarme: Variant = get("barra")
	if barra_allarme is Control and barra_allarme.offset_top < title.offset_bottom + 2.0:
		barra_allarme.offset_left = -194.0; barra_allarme.offset_right = 194.0; barra_allarme.offset_top = title.offset_bottom + 2.0; barra_allarme.offset_bottom = title.offset_bottom + 20.0
	if not end_btn.disabled and _finito(): end_btn.queue_redraw()   # pulsa
	info.size.x = 0   # largo quanto il testo
	fps.text = "%d FPS" % Engine.get_frames_per_second(); _segui()


func _segui() -> void:
	if select_ring.visible: select_ring.position = pieces[selected].position * Vector3(1, 0, 1) + Vector3(0, 0.03, 0)
	over.queue_redraw()

func _draw_over() -> void:
	if battle == null or cover.visible: return
	var font := ThemeDB.fallback_font
	for p in pieces:
		if not p.visible or p.hp <= 0: continue
		var s := rig.cam.unproject_position(p.position + Vector3(0, p.testa(), 0)); var u := battle.get_unit(p.unit_id); var col := Color(0.55, 0.78, 1) if u.team == 0 else Color(1, 0.55, 0.5)
		var n: String = Lingua.t(NAMES[u.role]); var w := font.get_string_size(n, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		over.draw_string_outline(font, s + Vector2(-w / 2, -6), n, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 5, Color(0, 0, 0, 0.8)); over.draw_string(font, s + Vector2(-w / 2, -6), n, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, col)
		over.draw_rect(Rect2(s.x - 25, s.y - 1, 50, 7), Color(0, 0, 0, 0.75))
		for k in p.hp: over.draw_rect(Rect2(s.x - 24 + k * 12, s.y, 11, 5), Color(0.3, 0.9, 0.45) if p.hp > 1 else Color(1, 0.35, 0.2))
	if not _my_turn() or selected < 0: return
	var a := battle.get_unit(selected); var up := Vector3(0, 0.05, 0)
	if reach.has(hover):
		var full := reach.duplicate(); full[a.cell] = a.cell; var pts := PackedVector2Array([rig.cam.unproject_position(Mappa.at(a.cell) + up)])
		for c in Board.path_to(hover, full): pts.append(rig.cam.unproject_position(Mappa.at(c) + up))
		over.draw_polyline(pts, Color(0.75, 0.93, 1), 4, true); over.draw_circle(pts[-1], 7, Color(0.75, 0.93, 1), true, -1, true)
		# Da li chi potrei colpire dopo?
		if a.ap >= 2 and not a.has_shot:
			for f in battle.visible_enemies(viewer):
				if (f.cell - hover).length_squared() <= a.gittata() ** 2 and map.board.has_line_of_sight(hover, f.cell): Tratto.linea(over, pts[-1], rig.cam.unproject_position(Mappa.at(f.cell) + Vector3(0, 0.8, 0)), Color(1, 0.75, 0.25), 2, 8)
	var foe := _foe(hover)
	if foe != null and not battle.preview_shot(a, foe).is_empty(): Tratto.linea(over, rig.cam.unproject_position(Mappa.at(a.cell) + Vector3(0, 1, 0)), rig.cam.unproject_position(Mappa.at(foe.cell) + Vector3(0, 0.8, 0)), Color(1, 0.2, 0.15), 3, 10)

func _place(c: Control, ax: float, ay: float, r: Rect2) -> void:
	c.anchor_left = ax; c.anchor_right = ax; c.anchor_top = ay; c.anchor_bottom = ay; c.offset_left = r.position.x; c.offset_top = r.position.y; c.offset_right = r.end.x; c.offset_bottom = r.end.y; ui.add_child(c)

const SCHEDA := Vector2(126, 178)

func _build_ui() -> void:
	_online_avviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_online_avviso.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_online_avviso.add_theme_font_size_override("font_size", 24)
	_online_avviso.add_theme_color_override("font_color", Color(1, 0.72, 0.35))
	_online_avviso.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_online_avviso.add_theme_constant_override("outline_size", 10)
	_online_avviso.visible = false
	_place(_online_avviso, 0.5, 0, Rect2(-500, 92, 1000, 42))
	if _online_avviso.get_parent() == null: ui.add_child(_online_avviso)
	over.set_anchors_preset(Control.PRESET_FULL_RECT); over.mouse_filter = Control.MOUSE_FILTER_IGNORE; over.draw.connect(_draw_over); ui.add_child(over)
	_place(title, 0.5, 0, Rect2(-470, 0, 940, 94)); title.mouse_filter = Control.MOUSE_FILTER_IGNORE; title.draw.connect(_draw_title)
	# il suggerimento sta sopra i riquadri degli operatori
	info.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; info.add_theme_font_size_override("font_size", 19); info.add_theme_color_override("font_color", Stile.CHIARO); var s := Stile.scatola(Color(0.055, 0.065, 0.045, 0.96), Color(Stile.OTTONE, 0.65), 3); s.border_width_left = 5; s.border_color = Stile.AMBRA; info.add_theme_stylebox_override("normal", s); _place(info, 0, 1, Rect2(18, -256, 60, 40))
	_place(fps, 0, 0, Rect2(16, 10, 100, 24)); fps.add_theme_font_size_override("font_size", 14); fps.add_theme_color_override("font_color", Stile.KAKI); fps.add_theme_stylebox_override("normal", Stile.scatola(Color(0.05, 0.06, 0.04, 0.88), Color(Stile.OTTONE, 0.5), 2))
	_place(help, 0, 0, Rect2(16, 44, 280, 170)); help.mouse_filter = Control.MOUSE_FILTER_IGNORE; help.draw.connect(_draw_help)
	avviso_fine.mouse_filter = Control.MOUSE_FILTER_IGNORE; avviso_fine.visible = false; avviso_fine.draw.connect(_draw_avviso_fine); _place(avviso_fine, 0.5, 0.42, Rect2(-330, -52, 660, 104))
	end_btn.focus_mode = Control.FOCUS_NONE; end_btn.pressed.connect(premo_fine); end_btn.draw.connect(_draw_end); _place(end_btn, 1, 1, Rect2(-258, -86, 240, 70)); end_btn.tooltip_text = ""
	for k in ["normal", "hover", "pressed", "disabled", "focus"]: end_btn.add_theme_stylebox_override(k, StyleBoxEmpty.new())
	for i in Battle.IN_SQUADRA:
		var p := Panel.new(); p.add_theme_stylebox_override("panel", StyleBoxEmpty.new()); p.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS; _place(p, 0, 1, Rect2(Vector2(18 + i * (SCHEDA.x + 8), -SCHEDA.y - 16), SCHEDA)); cards.append(p); p.draw.connect(_draw_card.bind(i))
		p.mouse_entered.connect(func() -> void: _sopra = i; p.queue_redraw()); p.mouse_exited.connect(func() -> void: _sopra = -1; p.queue_redraw())
		p.gui_input.connect(func(ev: InputEvent) -> void: if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT: _pick_card(i))
		var striscia := Control.new(); striscia.mouse_filter = Control.MOUSE_FILTER_IGNORE
		striscia.position = Vector2(0, 290.0 * SCHEDA.x / 300.0); striscia.size = Vector2(SCHEDA.x, 68.0 * SCHEDA.x / 300.0)
		p.add_child(striscia); ecg_strips.append(striscia); striscia.draw.connect(_draw_ecg.bind(i))
	cover.color = Color(0.01, 0.015, 0.02, 0.82); cover.set_anchors_preset(Control.PRESET_FULL_RECT); cover.theme = Stile.tema(); impostazioni.theme = cover.theme; impostazioni.z_index = 10;   # sempre sopra al menu
	ui.add_child(cover); cover_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE); cover_box.grow_horizontal = Control.GROW_DIRECTION_BOTH; cover_box.grow_vertical = Control.GROW_DIRECTION_BOTH; cover_box.add_theme_constant_override("separation", 10); cover.add_child(cover_box)
	cover.add_child(scelta_squadra); scelta_squadra.pronta.connect(func() -> void: start(true)); cover.add_child(scelta_avversario); scelta_avversario.scelta.connect(func(_id: String) -> void: start(true))

## Il giocatore non ha piu azioni da spendere.
## Tocca a uno dei nostri, ma non a chi guarda: [nome, colore]. Vuoto = tocca al nemico (partita_coppia.gd).
func _tocca_altri() -> Array: return []
func _finito() -> bool: return battle != null and _my_turn() and battle.living(viewer).all(func(u: Unit) -> bool: return u.ap <= 0)

## Azioni rimaste a tutta la squadra di chi guarda: si leggono sul pulsante di fine turno.
func _mosse_rimaste() -> int:
	if battle == null or battle.current_team != viewer: return 0
	var n := 0
	for u in battle.living(viewer): n += maxi(u.ap, 0)
	return n

## Mosse finite: la scritta al centro resta finche il turno non si chiude davvero, senza bloccare niente (Nicholas, 28/12/2026: spariva e ci si perdeva).
func _avviso_aggiorna(dt: float) -> void:
	var finito := _finito() and not cover.visible and not battle.is_over
	if finito and not _era_finito: _avviso_t = 0.0
	_era_finito = finito
	if not finito: _avviso_t = -1.0; avviso_fine.visible = false; return
	if _avviso_t >= 0.0:
		_avviso_t += dt
		avviso_fine.visible = true
		if avviso_fine.visible: avviso_fine.queue_redraw()

func _draw_avviso_fine() -> void:
	if _avviso_t < 0.0: return
	var a := clampf(_avviso_t / 0.28, 0.0, 1.0)
	if a <= 0.01: return
	var r := Rect2(Vector2.ZERO, avviso_fine.size)
	Stile.bagliore(avviso_fine, r.grow(-6), Stile.AMBRA, 0.35 * a)
	Stile.fascia(avviso_fine, r, Color(Stile.AMBRA, a), 30.0, Color(0.075, 0.065, 0.035, 0.94 * a), false)
	Stile.centro(avviso_fine, Stile.TITOLI, "MOSSE FINITE — %s" % _testo_fine()[0], Vector2(r.size.x / 2, 48), 40, Color(Stile.CHIARO, a))
	Stile.centro(avviso_fine, Stile.PIANO, "premi SPAZIO o il pulsante ambra in basso a destra", Vector2(r.size.x / 2, 78), 17, Color(Stile.AMBRA, a), 3)

## Scritte che una modalita puo cambiare: [grande, piccola] nella barra del turno e nel pulsante in basso.
func _testo_turno() -> Array: return ["TURNO " + TEAM[battle.current_team], modo]
func _testo_fine() -> Array: return ["FINE TURNO", "SPAZIO"]
func _colore_turno() -> Color: return Stile.SQUADRA[battle.current_team if battle != null else 0]

## Dati della barra radio del turno (concept C): chi tocca, numero d'ordine, coda 1-5 con stati.
func _dati_turno() -> Dictionary:
	var mio: bool = battle != null and battle.current_team == viewer and not battle.is_over
	var corrente := -1; var coda: Array = []
	if battle != null:
		for i in Battle.IN_SQUADRA:
			var u := battle.get_unit(Battle.numero(viewer, i))
			var stato := "prossimo"
			if not u.is_alive(): stato = "morto"
			elif mio and u.id == selected: stato = "corrente"; corrente = i
			elif not mio or u.ap <= 0: stato = "fatto" if mio else "prossimo"
			coda.append({numero = i + 1, ruolo = u.role, stato = stato})
	var testo := _testo_turno() if battle != null else ["", modo]
	var chi := ""
	if mio and selected >= 0 and battle.get_unit(selected).is_alive():
		chi = NAMES[battle.get_unit(selected).role].to_upper()
		if not str(testo[0]).begins_with("TURNO"): chi += " · " + str(testo[0])
	return {round = battle.round_number if battle != null else 0, mio = mio, corrente = corrente, chi = chi, sotto = str(testo[1]), coda = coda}


## Barra radio in alto: TURNO, TOCCA A, grande numero d'ordine, coda operatori 1-5.
func _draw_title() -> void:
	if battle == null: return
	var d := _dati_turno(); var k := title.size.x / 940.0
	title.draw_set_transform(Vector2.ZERO, 0, Vector2(k, k))
	var c: Color = Stile.AMBRA if d.mio else Stile.POCA
	Stile.fascia(title, Rect2(0, -2, 940, 96), c, 26.0, Color(0.07, 0.08, 0.06, 0.96), false)
	for x in [110.0, 228.0, 472.0, 574.0]:
		title.draw_line(Vector2(x, 10), Vector2(x, 84), Color(1, 1, 1, 0.14), 1.0)
		title.draw_line(Vector2(x + 2, 10), Vector2(x + 2, 84), Color(0, 0, 0, 0.45), 1.0)
		Stile.rivetto(title, Vector2(x, 12), 2.6, Color.WHITE, x * 0.01)
		Stile.rivetto(title, Vector2(x, 82), 2.4, Color.WHITE, x * 0.017)
	# radio: frequenza e tacche di segnale, con LED e ventole ai bordi della sezione
	Stile.scrivi(title, Stile.PIANO, "RADIO", Vector2(24, 28), 15, Stile.KAKI, 3)
	Stile.scrivi(title, Stile.PIANO, "FREQ 87.6", Vector2(24, 50), 15, Stile.CHIARO, 3)
	for i in 5: title.draw_rect(Rect2(24 + i * 11, 76 - i * 3, 7, 4 + i * 3), c if i < 4 else Color(1, 1, 1, 0.25))
	title.draw_circle(Vector2(96, 24), 4.5, Color(c, 0.25), true, -1, true); title.draw_circle(Vector2(96, 24), 2.4, c, true, -1, true)
	Stile.ventole(title, Vector2(82, 58), 3, 6.0, 13.0, Stile.KAKI)
	# numero del turno
	Stile.scrivi(title, Stile.PIANO, "TURNO", Vector2(126, 28), 16, Stile.KAKI, 3)
	Stile.scrivi(title, Stile.TITOLI, str(d.round), Vector2(126, 72), 44, Stile.CHIARO)
	if round_max > 0: Stile.scrivi(title, Stile.PIANO, "/ %d" % round_max, Vector2(126 + Stile.largo(Stile.TITOLI, str(d.round), 44) + 6, 70), 17, Stile.GRIGIO, 3)
	for i in 6: title.draw_line(Vector2(190 + i * 6, 24), Vector2(190 + i * 6, 30), Color(Stile.KAKI, 0.45), 1.4, true)
	# a chi tocca
	var altri := _tocca_altri()
	if d.mio and altri.is_empty():
		Stile.scrivi(title, Stile.PIANO, "TUO TURNO", Vector2(244, 28), 16, Stile.KAKI, 3)
		var chi: String = d.chi if d.chi != "" else "SCEGLI UN OPERATORE"; var corpo := 32
		while Stile.largo(Stile.TITOLI, chi, corpo) > 216: corpo -= 1
		Stile.scrivi(title, Stile.TITOLI, chi, Vector2(244, 60), corpo, Stile.AMBRA)
	else:
		Stile.scrivi(title, Stile.PIANO, "ATTENZIONE" if altri.is_empty() else "TOCCA A", Vector2(244, 28), 16, Stile.KAKI, 3)
		Stile.scrivi(title, Stile.TITOLI, "TURNO NEMICO" if altri.is_empty() else altri[0], Vector2(244, 60), 30, Stile.POCA if altri.is_empty() else altri[1])
	for i in 8: title.draw_rect(Rect2(246 + i * 24, 86, 15, 4), Color(c, 0.55 if i % 2 == 0 else 0.22))
	# grande numero d'ordine dell'operatore corrente: anello hardware con tacche
	var centro := Vector2(523, 47)
	title.draw_circle(centro + Vector2(0, 2), 37, Color(0, 0, 0, 0.55), true, -1, true)
	title.draw_circle(centro, 36, Color(0.10, 0.11, 0.07, 0.98)); title.draw_arc(centro, 36, 0, TAU, 44, c, 3.2, true)
	title.draw_arc(centro, 29, 0, TAU, 40, Color(c, 0.38), 1.5, true)
	for i in 12:
		var a := TAU * i / 12.0
		title.draw_line(centro + Vector2.RIGHT.rotated(a) * 31, centro + Vector2.RIGHT.rotated(a) * 34, Color(Stile.KAKI, 0.65), 1.6, true)
	Stile.centro(title, Stile.TITOLI, str(d.corrente + 1) if d.corrente >= 0 else "!", centro + Vector2(0, 16), 46, c)
	# Coda ordini 1-5 (Nicholas 26/12): ogni operatore ha la sua placca spaziata,
	# icona sopra e numero sotto in pillola separata. Niente scritte sopra i simboli,
	# niente numeri tagliati dal bordo: la placca finisce sopra la riga di colore.
	var testata: String = "CODA ORDINI · " + d.sotto.to_upper(); var tc := 14
	while Stile.largo(Stile.PIANO, testata, tc) > 330 and tc > 10: tc -= 1
	Stile.scrivi(title, Stile.PIANO, testata, Vector2(590, 20), tc, Stile.KAKI, 3)
	for i in d.coda.size():
		var q: Dictionary = d.coda[i]
		var cella := Rect2(588 + i * 68, 26, 60, 60)
		var col := Stile.CHIARO
		var bordo_c := Color(Stile.KAKI, 0.50)
		var fondo_c := Color(0.045, 0.055, 0.045, 0.92)
		if q.stato == "corrente": col = Stile.AMBRA; bordo_c = Stile.AMBRA; fondo_c = Color(0.16, 0.11, 0.045, 0.97)
		elif q.stato == "fatto": col = Color(0.52, 0.55, 0.52); bordo_c = Color(0.42, 0.45, 0.42, 0.7)
		elif q.stato == "morto": col = Color(0.62, 0.36, 0.32); bordo_c = Color(Stile.POCA, 0.65); fondo_c = Color(0.10, 0.045, 0.04, 0.94)
		if q.stato == "corrente": Stile.bagliore(title, cella, Stile.AMBRA, 0.28)
		title.draw_polygon(PackedVector2Array([cella.position, Vector2(cella.end.x, cella.position.y), cella.end, Vector2(cella.position.x, cella.end.y)]), PackedColorArray([fondo_c.lightened(0.18), fondo_c.lightened(0.08), fondo_c.darkened(0.25), fondo_c.darkened(0.35)]))
		title.draw_rect(cella, bordo_c, false, 2.2 if q.stato == "corrente" else 1.4)
		title.draw_rect(cella.grow(-3), Color(1, 1, 1, 0.09), false, 1.0)
		Stile.rivetto(title, cella.position + Vector2(7, 7), 2.3, Color.WHITE, i * 0.7)
		Stile.rivetto(title, Vector2(cella.end.x - 7, cella.position.y + 7), 2.3, Color.WHITE, i * 1.1 + 2.0)
		# icona nella meta alta, da sola
		Stile.simbolo_ruolo(title, q.ruolo, Vector2(cella.get_center().x, cella.position.y + 21), 11, col)
		# numero nella pillola bassa, separato dall'icona e dentro la placca
		var pillola := Rect2(cella.get_center().x - 15, cella.end.y - 23, 30, 18)
		title.draw_rect(pillola, Color(0, 0, 0, 0.68)); title.draw_rect(pillola, Color(bordo_c, 0.85), false, 1.2)
		Stile.centro(title, Stile.TITOLI, str(q.numero), Vector2(pillola.get_center().x, pillola.end.y - 4), 16, col, 2)
		if q.stato == "morto": title.draw_line(cella.position + Vector2(10, 8), Vector2(cella.end.x - 10, cella.position.y + 34), Stile.POCA, 3.0, true)
		if q.stato == "fatto":
			title.draw_circle(Vector2(cella.end.x - 9, cella.position.y + 15), 8, Color(0.10, 0.16, 0.10, 0.95), true, -1, true)
			title.draw_arc(Vector2(cella.end.x - 9, cella.position.y + 15), 8, 0, TAU, 20, Color(0.55, 0.80, 0.55), 1.4, true)
			Stile.centro(title, Stile.PIANO, "✓", Vector2(cella.end.x - 9, cella.position.y + 20), 13, Color(0.65, 0.90, 0.65), 2)
	title.draw_set_transform(Vector2.ZERO)

func _draw_help() -> void:
	Stile.fascia(help, Rect2(0, 0, 118, 20), Stile.AMBRA, 8.0, Color(0.07, 0.075, 0.05, 0.94), false)
	Stile.centro(help, Stile.TITOLI, "CONTROLLI", Vector2(59, 15), 12, Stile.CHIARO, 3)
	var y := 24.0
	for r in [["CLICK", "scegli, muovi, spara"], ["1-%d" % cards.filter(func(c: Control) -> bool: return c.visible).size(), "operatore"], ["SPAZIO", _testo_fine()[0].to_lower()], ["WASD", "sposta la vista"], ["Q  E", "ruota"], ["ROTELLA", "zoom"], ["ESC", "menu"]]:
		var w := Stile.largo(Stile.PIANO, r[0], 11) + 14
		help.draw_polygon(PackedVector2Array([Vector2(0, y), Vector2(w, y), Vector2(w - 4, y + 17), Vector2(4, y + 17)]), PackedColorArray([Color(0.10, 0.11, 0.08, 0.92), Color(0.08, 0.09, 0.07, 0.92), Color(0.04, 0.045, 0.035, 0.92), Color(0.05, 0.055, 0.04, 0.92)]))
		help.draw_polyline(PackedVector2Array([Vector2(0, y), Vector2(w, y), Vector2(w - 4, y + 17), Vector2(4, y + 17), Vector2(0, y)]), Color(Stile.OTTONE, 0.55), 1.0, true)
		help.draw_circle(Vector2(6, y + 8.5), 1.8, Stile.AMBRA, true, -1, true)
		help.draw_string(Stile.PIANO, Vector2(11, y + 13), Lingua.t(r[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Stile.ORO); Stile.scrivi(help, Stile.PIANO, r[1], Vector2(w + 7, y + 13), 12, Color(Stile.CHIARO, 0.82), 4); y += 20

func _draw_end() -> void:
	var finito := _finito() and not end_btn.disabled
	var c: Color = Stile.AMBRA if finito else (_colore_turno() if not end_btn.disabled else Color(0.3, 0.32, 0.35))
	var sopra := end_btn.is_hovered() and not end_btn.disabled; var batte := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.007) if finito else 0.0
	var fondo := Stile.FONDO.lerp(Color(c, 1), 0.10 + 0.14 * float(sopra) + 0.42 * batte) if not end_btn.disabled else Stile.FONDO
	if finito: Stile.bagliore(end_btn, Rect2(Vector2.ZERO, end_btn.size).grow(-4), Stile.AMBRA, 0.30 + 0.45 * batte)
	Stile.fascia(end_btn, Rect2(Vector2.ZERO, end_btn.size), c, 18.0, fondo, false)
	var t: String = _testo_fine()[0] if not end_btn.disabled else "ATTENDI"
	Stile.centro(end_btn, Stile.TITOLI, t, Vector2(end_btn.size.x / 2, 33), 28 if finito else 27, Color(1, 0.92, 0.72) if finito else (Stile.CHIARO if not end_btn.disabled else Color(0.5, 0.52, 0.55)))
	if not end_btn.disabled:
		var sotto: String = "MOSSE FINITE · %s" % _testo_fine()[1] if finito else "%s · MOSSE RIMASTE %d" % [_testo_fine()[1], _mosse_rimaste()]
		var pw := Stile.largo(Stile.PIANO, sotto, 13) + 28.0
		var pillola := Rect2(end_btn.size.x / 2 - pw / 2, 42, pw, 20)
		end_btn.draw_rect(pillola, Color(0, 0, 0, 0.62)); end_btn.draw_rect(pillola, Color(c, 0.75), false, 1.2)
		end_btn.draw_circle(pillola.position + Vector2(9, 10), 2.4, c, true, -1, true)
		end_btn.draw_circle(Vector2(pillola.end.x - 9, pillola.position.y + 10), 2.4, c, true, -1, true)
		Stile.centro(end_btn, Stile.PIANO, sotto, Vector2(end_btn.size.x / 2, 57), 13, Color(c.lightened(0.25), 0.98), 3)
	if finito:
		for i in 2:
			var x := 13.0 + i * 13.0 + batte * 2.0
			end_btn.draw_polyline(PackedVector2Array([Vector2(x, 27), Vector2(x + 7, 35), Vector2(x, 43)]), Color(Stile.AMBRA, 0.95 - i * 0.35), 3.5, true)
			var xr := end_btn.size.x - 13.0 - i * 13.0 - batte * 2.0
			end_btn.draw_polyline(PackedVector2Array([Vector2(xr, 27), Vector2(xr - 7, 35), Vector2(xr, 43)]), Color(Stile.AMBRA, 0.95 - i * 0.35), 3.5, true)

## Cosa mostra il riquadro di un operatore. La partita con le carte aggiunge le sue voci.
func _scheda(u: Unit) -> Dictionary:
	return {ecg_picco = float(_ecg_picco.get(u.id, 0.0)), senza_ecg = true, ruolo = u.role, squadra = u.team, numero = Battle.posto(u.id) + 1, nome = NAMES[u.role], vita = u.hp, vita_max = Unit.MAX_HP, scudo = 0, azioni = u.ap if battle.current_team == viewer else 0, scelto = u.id == selected, sopra = Battle.posto(u.id) == _sopra, finito = u.is_alive() and battle.current_team == viewer and u.ap <= 0, nota = "" if u.is_alive() else "ELIMINATO", nota_colore = Stile.POCA, carte = [], carte_max = 0}

func _draw_card(i: int) -> void:
	if battle != null: Stile.operatore(cards[i], cards[i].size, _scheda(battle.get_unit(Battle.numero(viewer, i))))

## Solo tracciato e BPM, a ogni fotogramma: la fase scorre continua, niente scatti.
func _draw_ecg(i: int) -> void:
	if battle == null: return
	var u := battle.get_unit(Battle.numero(viewer, i)); var k := cards[i].size.x / 300.0
	ecg_strips[i].draw_set_transform(Vector2(0, -290.0 * k), 0, Vector2(k, k))
	Stile.ecg_bpm(ecg_strips[i], 1.0, u.hp, Unit.MAX_HP, u.role, float(_ecg_picco.get(u.id, 0.0)))
	ecg_strips[i].draw_set_transform(Vector2.ZERO)

## Due persone allo stesso computer: chi arriva ha premuto SONO PRONTO.
func _cambio_posto() -> void: cover.visible = false; viewer = 1 - viewer; busy = false; selected = -1; rig.yaw += 180; _show_side(true); _select_next()

var _fila: HBoxContainer     # a fine partita i pulsanti stanno in fila sotto il riepilogo
func _menu(head: String, sub: String, resume := false, swap := false) -> void:
	for c in cover_box.get_children(): c.queue_free()
	if _cover_tw != null: _cover_tw.kill()
	cover.modulate.a = 1.0; cover.visible = true; cover.color.a = 1.0 if swap else 0.82
	var col: Color = Stile.SQUADRA[0] if head.ends_with("BLU") else (Stile.SQUADRA[1] if head.ends_with("ROSSO") else Stile.CHIARO)
	var l := _scritta_menu(head, 54, col); l.add_theme_font_override("font", Stile.TITOLI)
	var riga := Control.new(); riga.custom_minimum_size = Vector2(420, 18); riga.mouse_filter = Control.MOUSE_FILTER_IGNORE; cover_box.add_child(riga)
	riga.draw.connect(func() -> void:
		var m := Vector2(riga.size.x / 2, 6); var c := col if col != Stile.CHIARO else Stile.ORO
		for k in [-1, 1]: Stile.sfuma(riga, m + Vector2(16 * k, 0), m + Vector2(210 * k, 0), c)
		var st := PackedVector2Array(); for k in 10: st.append(m + Vector2.UP.rotated(k * PI / 5) * (8.0 if k % 2 == 0 else 3.4))
		riga.draw_colored_polygon(st, c))
	if sub != "": _scritta_menu(sub, 18, Stile.GRIGIO)
	if resume and vestito != null: _scritta_menu(vestito.tasti_pausa(), 16, Stile.GRIGIO)
	var fine := battle != null and battle.is_over and not resume and not swap; _fila = null
	_comandi_via(fine)
	if fine: _riepilogo(); _fila = HBoxContainer.new(); _fila.alignment = BoxContainer.ALIGNMENT_CENTER; _fila.add_theme_constant_override("separation", 12); cover_box.add_child(_fila)
	if swap: _button("Sono pronto", _cambio_posto)
	else:
		if resume: _button("Riprendi", func() -> void: cover.visible = false)
		if not _online():
			_button("Ricomincia " + modo if resume else (modo if battle == null else "Rigioca"), start.bind(true))
			_button("Mappa: " + map.nome + " (cambia in " + _prossima_mappa()[1] + ")" if not fine else "Cambia mappa: " + _prossima_mappa()[1], _cambia_mappa)
			if fine: _button("Cambia squadra", func() -> void: scelta_squadra.apri(modo.to_upper(), not battle is BattagliaZombie)); _button("Cambia avversario", func() -> void: scelta_avversario.apri(modo.to_upper()))
		if fine and _online() and not _rete().chiusa: _button("Torna alla stanza", func() -> void: get_node("/root/Musica").torna_stanza())
		_button("Impostazioni", impostazioni.apri); _button("Menu" if fine else "Menu principale", func() -> void: get_node("/root/Musica").torna_menu()); _button("Esci", func() -> void: get_tree().quit())

## Giro mappe in pausa ESC, stessa scelta salvata della selezione da menu:
## Magazzino -> Supermercato -> Uffici -> Magazzino.
func _prossima_mappa() -> Array:
	match Mappa.scelta():
		"supermercato": return ["uffici", "Uffici"]
		"uffici": return ["magazzino", "Magazzino"]
		_: return ["supermercato", "Supermercato"]


func _cambia_mappa() -> void:
	Mappa.imposta_scelta(_prossima_mappa()[0])
	var musica := get_node_or_null("/root/Musica")
	if musica != null: musica.pending = 1; musica.cambia_scena(scene_file_path)
	else: get_tree().reload_current_scene()

func _scritta_menu(t: String, corpo: int, c: Color) -> Label:
	var l := Label.new(); l.text = t; l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.add_theme_font_size_override("font_size", corpo); l.add_theme_color_override("font_color", c); cover_box.add_child(l); return l

## A partita finita: il migliore in campo, i premi e le due squadre.
func _riepilogo() -> void:
	var r := Riepilogo.new(); var dati := battle.units.map(func(u: Unit) -> Dictionary: var d := _scheda(u); d.merge({senza_ecg = false, azioni = 0, scelto = false, sopra = false, velo = false, nota = "" if u.is_alive() else "A TERRA", nota_colore = Stile.POCA, carte = [], carte_max = 0}, true); return d)
	r.prepara(cronaca, battle.winner, dati, _sfidanti(), _colori_sfida()); cover_box.add_child(r)

## Sotto il riepilogo non si leggono i comandi della partita.
func _comandi_via(via: bool) -> void:
	for c in ui.get_children(): if c is CanvasItem and c != cover and c != impostazioni: c.visibility_layer = 0 if via else 1

## Chi si sfida nel riepilogo: in cooperativa i due giocatori, altrove le due squadre.
func _sfidanti() -> Array: return []
func _colori_sfida() -> Array: return []

func _button(t: String, f: Callable) -> void:
	var b := Button.new(); b.text = t; b.custom_minimum_size = Vector2(360, 50) if _fila == null else Vector2(170, 50); b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; b.add_theme_font_size_override("font_size", 20); b.mouse_entered.connect(func() -> void: _ag().ui_hover()); b.pressed.connect(func() -> void: _ag().ui_click(); f.call()); (cover_box if _fila == null else _fila).add_child(b)

