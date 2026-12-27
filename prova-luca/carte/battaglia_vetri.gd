class_name BattagliaVetri
extends BattagliaPunti
## Quello che e nato nella Sopravvivenza zombie e sta bene anche nel DeathMatch (richiesta di Luca, 25/12/2026), sopra a tutte le altre regole:
## VETRI da spaccare e scavalcare (Finestre), FERRI da mischia trovati nelle casse miste (Arsenale.IN_PARTITA), PALLINI del pompa a chi sta attaccato al bersaglio,
## e due carte: TORRETTA e ADRENALINA. I numeri sono in Carte. Senza vetri sulla mappa la prima parte non fa niente.
## Azioni nuove, 1 azione dell'operatore:
##   {type = "smash", unit, to}          spacca il vetro verso quella casella: restano le schegge. Fa rumore
##   {type = "clear", unit, to}          toglie le schegge
##   {type = "climb", unit, to}          scavalca una finestra rotta. Sulle schegge ci si puo ferire
##   {type = "turret_shot", unit, to}    al posto del tiro: spara alla torretta nemica
## "disarm" vale anche per la torretta nemica accanto; "knife" usa il ferro trovato
## Eventi nuovi:
##   smash {unit, from, to, stato, colpo}   unit -1 = uno scoppio. colpo: l'ha rotto uno sparo, un lancio o uno scoppio
##   clear {unit, from, to}   climb {unit, from, to}   ferro {unit, quale, to}   spenta {unit, quale}   adrenalina {unit}
##   turret_up {to, team, verso}   turret {to, team, target, hit, damage, absorbed, colpi}   turret_shot {unit, to, hit}   turret_out {to, team, perche}
##   perche: "secco", "colpita", "spenta"   e hurt porta causa = "pallini"

var lame: Dictionary[int, Dictionary] = {}            # soldato -> {quale, dura}: il ferro di serie o quello trovato
var torrette: Dictionary[Vector2i, Dictionary] = {}   # casella -> {team, colpi}
var ferri := Carte.FERRO_PERCENTO                     # le prove che contano le carte lo mettono a 0
var _dado_v := RandomNumberGenerator.new()            # suo: tutto il resto esce come prima


func _init(b: TavolaCarte, us: Array[Unit], sd: int, first := 0, casse_mappa: Array = Carte.CASSE, punti_mappa := {}) -> void:
	_dado_v.seed = hash([sd, "vetri"]); super(b, us, sd, first, casse_mappa, punti_mappa)
	for t in 2: for id: int in Carte.di_partita(): for k in Carte.COPIE: _mescola_dentro(t, id)
	_in_dote()


## Una carta del suo mestiere in piu, presa dal mazzo: al Cecchino un Perforante (Luca, 26/12/2026). Se li hanno gia pescati i compagni, uno glielo da e ne pesca un'altra.
func _in_dote() -> void:
	for u: UnitaCarte in units:
		var id: int = Scorte.IN_DOTE.get(u.role, -1)
		if id < 0 or u.mano.size() >= Carte.MANO_MASSIMA or not Scorte.ci_sta(u, id): continue
		if id in mazzi[u.team]: mazzi[u.team].erase(id); u.mano.append(id); continue
		for x: UnitaCarte in living(u.team): if x != u and id in x.mano: x.mano.erase(id); u.mano.append(id); _pesca(x); break


## La carta finisce a caso nel mazzo o in una mano gia data: in quel caso nel mazzo ci torna quella che c'era.
func _mescola_dentro(t: int, id: int) -> void:
	var mani := living(t).filter(func(u: UnitaCarte) -> bool: return not u.mano.is_empty()); var posto := _dado_v.randi_range(0, mazzi[t].size() + mani.size())
	if posto > mazzi[t].size(): var u: UnitaCarte = mani[posto - mazzi[t].size() - 1]; var era: int = u.mano[0]; u.mano[0] = id; id = era; posto = _dado_v.randi_range(0, mazzi[t].size())
	mazzi[t].insert(posto, id)


func _fa(a: Dictionary) -> Array[Dictionary]:
	if is_over: return []
	var u := _ready_unit(a.get("unit")) as UnitaCarte; var to: Variant = a.get("to"); var ev: Array[Dictionary] = []
	match a.get("type"):
		"smash": ev = _sfascia(u, to)
		"clear": ev = _ripulisci(u, to)
		"climb": ev = _scavalca(u, to)
		"turret_shot": ev = _spara_torretta(u, to)
		_: return super(a)
	if not ev.is_empty(): _crollano(ev); _elementi(ev)
	return ev


# --- vetri

## Le finestre che ha accanto: casella oltre il vetro -> stato. Quelle sbarrate no: quelle si sfondano. I cani non le toccano.
func finestre_vicine(u: UnitaCarte) -> Dictionary[Vector2i, int]:
	var out: Dictionary[Vector2i, int] = {}
	if board.finestre.is_empty() or not _puo(u) or u is UnitaCane: return out
	for d in Board.DIRS: var s := _tav().finestra(u.cell, u.cell + d); if s >= 0 and _tav().barricata(u.cell, u.cell + d).is_empty(): out[u.cell + d] = s
	return out


func fragili(u: UnitaCarte) -> Array[Vector2i]: return _con_stato(u, func(s: int) -> bool: return not Finestre.aperta(s))
func ripulibili(u: UnitaCarte) -> Array[Vector2i]: return _con_stato(u, func(s: int) -> bool: return s == Finestre.Stato.SCHEGGE)
func scavalcabili(u: UnitaCarte) -> Array[Vector2i]: return _con_stato(u, Finestre.aperta).filter(func(c: Vector2i) -> bool: return board.is_walkable(c) and not _is_occupied(c))


func _con_stato(u: UnitaCarte, buono: Callable) -> Array[Vector2i]:
	var out: Array[Vector2i] = []; var f := finestre_vicine(u)
	for c in f: if buono.call(f[c]): out.append(c)
	return out


## Il ferro che ha in mano, -1 se ha solo il coltello.
func ferro(u: Unit) -> int: return lame.get(u.id, {}).get("quale", -1)


func ha_ascia(u: Unit) -> bool: return ferro(u) == Arsenale.Arma.ASCIA
func ha_piede(u: Unit) -> bool: return ferro(u) == Arsenale.Arma.PIEDE


func _sfascia(u: UnitaCarte, to: Variant) -> Array[Dictionary]:
	if u == null or not to is Vector2i or to not in fragili(u): return []
	u.ap -= 1; var s: int = Finestre.Stato.PULITA if ha_piede(u) else Finestre.Stato.SCHEGGE; board.finestre[board._edge(u.cell, to)] = s
	if soglia > 0 and conta_rumore(): allarme = mini(soglia, allarme + Finestre.ALLARME)
	var ev: Array[Dictionary] = [{type = "smash", unit = u.id, from = u.cell, to = to, stato = s, seen_by = [0, 1]}]
	var nemico := 1 - u.team   # chi non lo vede sa almeno da dove viene il rumore
	if not _visible[nemico].has(u.id) and living(nemico).any(func(x: Unit) -> bool: return (x.cell - u.cell).length_squared() <= Finestre.SENTE ** 2): rumori[nemico][u.cell] = u.id
	return ev


func _ripulisci(u: UnitaCarte, to: Variant) -> Array[Dictionary]:
	if u == null or not to is Vector2i or to not in ripulibili(u): return []
	u.ap -= 1; board.finestre[board._edge(u.cell, to)] = Finestre.Stato.PULITA
	return [{type = "clear", unit = u.id, from = u.cell, to = to, seen_by = _chi_vede(u)}]


## Dall'altra parte: guardie, trappole e fuoco valgono come per un passo. Chi si taglia perde sangue.
func _scavalca(u: UnitaCarte, to: Variant) -> Array[Dictionary]:
	if u == null or not to is Vector2i or to not in scavalcabili(u): return []
	var schegge := _tav().finestra(u.cell, to) == Finestre.Stato.SCHEGGE; var from := u.cell; var visto := _chi_vede(u)
	u.ap -= 1; u.attorno = false; _gira_passo(u, from, to); u.cell = to; var vista := _refresh_sight()
	for t in _chi_vede(u): if t not in visto: visto.append(t)
	var ev: Array[Dictionary] = [{type = "climb", unit = u.id, from = from, to = to, seen_by = visto}]; ev.append_array(vista)
	if schegge and _dado_v.randi_range(1, 100) <= Finestre.TAGLIO: u.sangue = Carte.SANGUE_TURNI; ev.append({type = "bleed", unit = u.id, schegge = true, seen_by = _chi_vede(u)})
	_passo(u, from, ev)
	if u.is_alive() and not is_over: ev.append_array(_scopri(u))
	return ev


## Quello che passa da un vetro intero lo rompe. id: di chi e il colpo. Il vetro si vede cadere prima.
func _vetri(da: Vector2i, id: int, c: Vector2i, ev: Array[Dictionary], dove := 0) -> void:
	if board.finestre.is_empty() or da == c: return
	for k in _tav().finestre_tra(da, c):
		if Finestre.aperta(board.finestre[k]) or _tav().barricate.has(k): continue
		var l := TavolaCarte.lati(k); board.finestre[k] = Finestre.Stato.SCHEGGE
		if (l[0] - da).length_squared() > (l[1] - da).length_squared(): l.reverse()
		ev.insert(dove, {type = "smash", unit = id, from = l[0], to = l[1], stato = Finestre.Stato.SCHEGGE, colpo = true, seen_by = [0, 1]})


## Il colpo che ha mancato va avanti, e i vetri che trova li rompe anche lui.
func _prosegue(u: Unit, t: Unit, ev: Array[Dictionary]) -> void:
	var dal := ev.size(); super(u, t, ev)
	if board.finestre.is_empty() or ev.size() <= dal: return
	var c := t.cell; var dopo := dal + 1
	for n: Vector2i in ev[dal].celle: _vetri(c, u.id, n, ev, dopo); c = n


func _esplode(centro: Vector2i) -> Array[Dictionary]:
	var zona := area_granata(centro); var ev := super(centro)
	for k in board.finestre:
		var l := TavolaCarte.lati(k)
		if Finestre.aperta(board.finestre[k]) or not (l[0] in zona or l[1] in zona): continue
		board.finestre[k] = Finestre.Stato.SCHEGGE; ev.append({type = "smash", unit = NONE, from = l[0], to = l[1], stato = Finestre.Stato.SCHEGGE, colpo = true, seen_by = [0, 1]})
	for c in zona: if torrette.has(c): _via_torretta(c, "colpita", ev)
	return ev


# --- tiri

func _shoot(unit: Unit, target_id: Variant) -> Array[Dictionary]:
	if unit == null or not target_id is int: return []
	var t := get_unit(target_id) as UnitaCarte
	if t == null or preview_shot(unit, t).is_empty(): return []
	var rotti: Array[Dictionary] = []; var pompa := a_pallini(unit); _vetri(unit.cell, unit.id, t.cell, rotti)
	var ev := super(unit, target_id); var i := ev.find_custom(func(e: Dictionary) -> bool: return e.type == "shot" and e.unit == unit.id)
	if i < 0: return ev
	for e in rotti: ev.insert(i, e); i += 1
	_vetri(unit.cell, unit.id, t.cell, ev, i)   # si e buttato al riparo: la linea non e piu quella
	if pompa and ev[ev.find_custom(func(e: Dictionary) -> bool: return e.type == "shot" and e.unit == unit.id)].hit: _rosa(unit, t, ev)
	return ev


func _colpo_di_guardia(g: UnitaCarte, t: UnitaCarte, ev: Array[Dictionary], percento := Carte.GUARDIA_PERCENTO, modo := "guardia") -> void:
	_vetri(g.cell, g.id, t.cell, ev, ev.size()); var dal := ev.size(); var pompa := a_pallini(g); super(g, t, ev, percento, modo)
	if pompa and ev[dal].type == "shot" and ev[dal].hit: _rosa(g, t, ev)


func _sopprimi(u: UnitaCarte, id: Variant) -> Array[Dictionary]:
	var ev := super(u, id)
	if not ev.is_empty(): _vetri(u.cell, u.id, get_unit(id).cell, ev)
	return ev


func _spara_barile(u: UnitaCarte, to: Variant) -> Array[Dictionary]: return _coi_vetri(u, to, super(u, to))
func _spara_camera(u: UnitaCarte, to: Variant) -> Array[Dictionary]: return _coi_vetri(u, to, super(u, to))
func _lancia(u: UnitaCarte, to: Variant, tipo: Variant) -> Array[Dictionary]: return _coi_vetri(u, to, super(u, to, tipo), 1)


func _coi_vetri(u: UnitaCarte, to: Variant, ev: Array[Dictionary], dove := 0) -> Array[Dictionary]:
	if not ev.is_empty(): _vetri(u.cell, u.id, to, ev, dove)
	return ev


## Con quello che ha in mano adesso.
func a_pallini(u: Unit) -> bool: return u.imbracciata().get("classe", -1) == Armeria.Classe.POMPA


## Chi si prende i pallini se il colpo va a segno: chi sta attaccato al bersaglio, amici compresi, allo scoperto. per: solo quello che sa quella squadra.
func pallini(u: Unit, t: Unit, per := NONE) -> Array[Unit]:
	var out: Array[Unit] = []
	for x in units:
		var d := (x.cell - t.cell).abs()
		if x == t or x == u or not x.is_alive() or maxi(d.x, d.y) > 1 or not board.has_line_of_sight(u.cell, x.cell) or board.is_covered(x.cell, u.cell): continue
		if per == NONE or x.team == per or _visible[per].has(x.id): out.append(x)
	return out


func _rosa(u: Unit, t: Unit, ev: Array[Dictionary]) -> void:
	if is_over: return
	var morti := []
	for x: UnitaCarte in pallini(u, t):
		var d := x.subisci(Carte.PALLINI); ev.append({type = "hurt", unit = x.id, damage = d.vita, absorbed = d.scudo, causa = "pallini", seen_by = _chi_vede(x)})
		if not x.is_alive(): morti.append(x)
	_muoiono(morti, ev)


# --- ferri

## Solo nelle casse miste della mappa, non nei rifornimenti, e a chi ha soltanto il coltello.
func _dentro(u: UnitaCarte, to: Vector2i) -> Array[Dictionary]:
	if genere(to) != "" or rifornimenti.has(to) or u is UnitaCane or ferro(u) >= 0 or _dado_v.randi_range(1, 100) > ferri: return super(u, to)
	var q: int = Arsenale.pesca(_dado_v.randi(), Arsenale.di(true)); lame[u.id] = {quale = q, dura = Arsenale.IN_PARTITA[q].dura}
	return [{type = "ferro", unit = u.id, quale = q, to = to, seen_by = _chi_vede(u)}]


## Quanto fa da vicino, se niente lo ferma: come Coltello.pieno, col ferro al posto della lama.
func lama_piena(u: UnitaCarte, t: UnitaCarte) -> int:
	return Coltello.pieno(u, t) + (Arsenale.IN_PARTITA[ferro(u)].danno - Coltello.DANNO if ferro(u) >= 0 else 0)


func _coltellata(u: UnitaCarte, id: Variant) -> Array[Dictionary]:
	if u == null or ferro(u) < 0 or not id is int: return super(u, id)
	var t := get_unit(id) as UnitaCarte
	if t == null or t not in accoltellabili(u): return []
	var q := ferro(u); u.ap -= Coltello.COSTO; u.accoltellato = true
	var spalle := Coltello.di_sorpresa(u, t); var d := t.subisci(DAMAGE_COVERED if t.giubbotto > 0 else lama_piena(u, t))
	var ev: Array[Dictionary] = [{type = "knife", unit = u.id, target = t.id, damage = d.vita, absorbed = d.scudo, spalle = spalle, quale = q, seen_by = [0, 1]}]
	if q == Arsenale.Arma.MAZZA and t.is_alive(): t.soppresso = true; ev[0].stordito = true
	if lame[u.id].dura > 0:
		lame[u.id].dura -= 1
		if lame[u.id].dura < 1: lame.erase(u.id); ev.append({type = "spenta", unit = u.id, quale = q, seen_by = [0, 1]})
	_gira(u, t.cell); _gira(t, u.cell)
	if t.is_alive(): ev.append_array(_refresh_sight())
	else: _muoiono([t], ev)
	return ev


# --- carte: torretta e adrenalina

func bersagli(u: UnitaCarte, id: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	match id:
		Carte.Id.ADRENALINA: if _puo(u) and u.ap <= Unit.MAX_AP: out.append(u.cell)
		Carte.Id.TORRETTA: if _puo(u): for d in Board.DIRS: if _ci_sta(u, u.cell + d): out.append(u.cell + d)
		_: return super(u, id)
	return out


## Senza chiudere un passaggio. Una trappola nemica che non conosce non la dice: vedi _gioca.
func _ci_sta(u: UnitaCarte, c: Vector2i) -> bool:
	if not _piazzabile(u, c) or c == arma_cella or zaini.has(c) or _camera_su(c) or _tav().fuoco.has(c) or a_terra(0).any(func(x: Unit) -> bool: return x.cell == c) or a_terra(1).any(func(x: Unit) -> bool: return x.cell == c): return false
	return _largo(c)


func _gioca(unit_id: Variant, pos: Variant, to: Variant) -> Array[Dictionary]:
	var u := _ready_unit(unit_id) as UnitaCarte; var id: int = u.mano[pos] if u != null and pos is int and pos >= 0 and pos < u.mano.size() else -1
	if id == Carte.Id.TORRETTA and to is Vector2i and to in bersagli(u, id) and trappole.has(to):   # li sotto ce n'e gia una nemica: la trova, e tiene carta e azione
		var celle: Array[Vector2i] = []; celle.assign(trappole[to].celle)
		for x in celle: trappole_note[u.team][x] = true
		return [{type = "found", cells = celle, seen_by = [u.team]}]
	var ev := super(unit_id, pos, to)
	if ev.is_empty() or ev[0].type != "card": return ev
	match id:
		Carte.Id.GRANATA, Carte.Id.MOLOTOV, Carte.Id.FUMOGENO: _vetri(u.cell, u.id, to, ev, 1)
		Carte.Id.ADRENALINA: u.ap += Carte.ADRENALINA_AZIONI; ev.append({type = "adrenalina", unit = u.id, seen_by = _chi_vede(u)})
		Carte.Id.TORRETTA:
			ev[0].seen_by = [0, 1]; torrette[to] = {team = u.team, colpi = Carte.TORRETTA_COLPI}; board.add_crate(to)
			ev.append({type = "turret_up", to = to, team = u.team, verso = to - u.cell, seen_by = [0, 1]}); ev.append_array(_refresh_sight())
	return ev


## Le torrette nemiche accanto si spengono come le trappole.
func disinnescabili(u: UnitaCarte) -> Array[Vector2i]:
	var out := super(u)
	if torrette.is_empty() or u == null or is_over or u is UnitaCane or not u.is_alive() or u.team != current_team or (u.ap < 1 and u.role != Unit.Role.ENGINEER): return out
	for c in torrette: if torrette[c].team != u.team and _accanto(u.cell, c): out.append(c)
	return out


func _disinnesca(id: Variant, to: Variant) -> Array[Dictionary]:
	if not to is Vector2i or not torrette.has(to): return super(id, to)
	var u: UnitaCarte = get_unit(id) as UnitaCarte if id is int else null
	if to not in disinnescabili(u): return []
	if u.role != Unit.Role.ENGINEER: u.ap -= 1
	var ev: Array[Dictionary] = [{type = "disarm", unit = u.id, to = to, seen_by = _chi_vede(u)}]; _via_torretta(to, "spenta", ev); return ev


## Come tiro_barile: vuoto se non si puo.
func tiro_torretta(u: UnitaCarte, c: Vector2i) -> Dictionary:
	if not torrette.has(c) or not _puo(u) or u is UnitaCane or u.has_shot or torrette[c].team == u.team or not _a_tiro(u, c): return {}
	return {chance = _mira_cosa(u, c)}


func _spara_torretta(u: UnitaCarte, to: Variant) -> Array[Dictionary]:
	if u == null or not to is Vector2i: return []
	var p := tiro_torretta(u, to)
	if p.is_empty(): return []
	u.ap -= 1; u.has_shot = true; u.mira = false; u.perforante = false; var muto := _muto(u); var hit := _rng.randi_range(1, 100) <= int(p.chance)
	var ev: Array[Dictionary] = [{type = "turret_shot", unit = u.id, to = to, hit = hit, muto = muto, seen_by = [0, 1]}]
	if soglia > 0 and conta_rumore() and not muto: allarme = mini(soglia, allarme + Allarme.SPARO)
	_vetri(u.cell, u.id, to, ev)
	if hit: _via_torretta(to, "colpita", ev)
	_sparo_sentito(u, ev, muto)
	if u.nascosto: _riappare(u, "attacco", ev)
	return ev


func _via_torretta(c: Vector2i, perche: String, ev: Array[Dictionary]) -> void:
	var t: int = torrette[c].team; torrette.erase(c); _tav()._crates.erase(c)
	ev.append({type = "turret_out", to = c, team = t, perche = perche, seen_by = [0, 1]}); ev.append_array(_refresh_sight())


## Un crollo ci e finito sopra: li adesso c'e un mucchio.
func _crollano(ev: Array[Dictionary]) -> void:
	super(ev)
	for c: Vector2i in torrette.keys():
		if not board.rompibili.has(c): continue
		_via_torretta(c, "colpita", ev); board.add_crate(c)


func torretta_vede(t: int, c: Vector2i) -> bool:
	for k in torrette: if torrette[k].team == t and (c - k).length_squared() <= Carte.TORRETTA_GITTATA ** 2 and board.si_distingue(k, c) and board.has_line_of_sight(k, c): return true
	return false


func _vede(t: int, c: Vector2i) -> bool: return super(t, c) or (not torrette.is_empty() and torretta_vede(t, c))


## Quando la squadra finisce il turno: un colpo ciascuna, al nemico piu vicino che non si nasconde.
func _sparano(squadra: int, ev: Array[Dictionary]) -> void:
	for c: Vector2i in torrette.keys():
		if is_over: return
		if not torrette.has(c) or torrette[c].team != squadra: continue
		var t: UnitaCarte = null
		for x: UnitaCarte in living(1 - squadra):
			if (x.cell - c).length_squared() > Carte.TORRETTA_GITTATA ** 2 or _sfugge(squadra, x) or not board.si_distingue(c, x.cell) or not board.has_line_of_sight(c, x.cell): continue
			if t == null or (x.cell - c).length_squared() < (t.cell - c).length_squared(): t = x
		if t == null: continue
		_vetri(c, NONE, t.cell, ev, ev.size()); torrette[c].colpi -= 1; var hit := _rng.randi_range(1, 100) <= Tiro.al_volo(board, c, t.cell, Carte.TORRETTA_MIRA, Carte.TORRETTA_GITTATA)
		var danno := DAMAGE_COVERED if t.giubbotto > 0 or board.is_covered(t.cell, c) else Carte.TORRETTA_DANNO; var d := t.subisci(danno) if hit else {vita = 0, scudo = 0}
		ev.append({type = "turret", to = c, team = squadra, target = t.id, hit = hit, damage = d.vita, absorbed = d.scudo, colpi = torrette[c].colpi, seen_by = [0, 1]})
		_rovina(t.cell, c, ev, ev.size())
		if t.nascosto and d.vita + d.scudo > 0: _riappare(t, "ferita", ev)
		if not t.is_alive(): _muoiono([t], ev)
		if torrette.has(c) and torrette[c].colpi < 1: _via_torretta(c, "secco", ev)


func _end_turn() -> Array[Dictionary]:
	var ev: Array[Dictionary] = []; _sparano(current_team, ev)
	if not is_over: _crollano(ev); ev.append_array(super())
	return ev
