class_name BattagliaOperatori
extends BattagliaFisica
## Gli operatori nuovi (idee di Luca, 25/12/2026, docs/proposta-operatori.md), sopra a tutte le altre regole.
## I numeri sono in Cane e Lanciagranate. La Sopravvivenza zombie non passa di qui.
## Azioni nuove, 1 azione dell'operatore:
##   {type = "cane", unit, to}             il Cinofilo mette a terra il cane robot, accanto
##   {type = "lancia", unit, to, tipo}     il Granatiere, al posto del tiro: tipo in Lanciagranate.Colpo
##   {type = "ricarica", unit, to}         chiunque, da accanto: apre la cassa speciale
##   {type = "sparisce", unit}             l'Ombra (vedi Ombra): non nel turno in cui ha attaccato, ne con un nemico accanto
##   {type = "ordine", unit, target}       il Comandante passa un'azione a un compagno vicino, una volta per turno (vedi Comando)
## Eventi nuovi:
##   cane {unit, chi, to}   morso {unit, target, hit, damage, absorbed}   lancia {unit, to, tipo}   stordito {to, chi}
##   colpo {unit, tipo}   cassa_speciale {to}   ricarica {unit, to, chi}    chi: [[soldato, cosa]]
##   sparisce {unit}   riappare {unit, perche}   ordine {unit, target}    perche: "turno", "attacco", "ferita"
## Il cane e un soldato vero, acceso a meta partita: mine, guardie, tiri e scoppi lo trattano come gli altri.

var prede: Array[int] = [NONE, NONE]          # a chi ha sparato il Cinofilo in questo turno
var cane_dal: Array[int] = [1, 1]             # da che round si puo mettere a terra
var speciale := NESSUNA                       # la cassa speciale ancora piena
var speciali_vuote: Array[Vector2i] = []
var speciale_round := Lanciagranate.CASSA_ROUND
var _caso := RandomNumberGenerator.new()      # suo: le partite senza operatori nuovi restano quelle di prima


func _init(b: TavolaCarte, us: Array[Unit], sd: int, first := 0, casse_mappa: Array = Carte.CASSE) -> void:
	_caso.seed = hash(sd); Battle.cani = us.any(func(u: Unit) -> bool: return u.role == Unit.Role.HANDLER)
	if Battle.cani:
		for t in 2:
			var suo: Unit = us[numero(t, 0)]
			for u in us: if u.team == t and u.role == Unit.Role.HANDLER: suo = u
			us.append(UnitaCane.new(IN_SQUADRA * 2 + t, t, suo.cell))
	super(b, us, sd, first, casse_mappa)
	for t in 2:
		var g := granatiere(t)
		if g != null: g.colpi.fill(Lanciagranate.INIZIO)


func _aggiunte(t: int) -> void: if granatiere(t) != null: for k in Lanciagranate.CARTE_NEL_MAZZO: mazzi[t].append(Carte.Id.COLPO)


## Chi e sparito e attacca o si ferisce, si rivede.
func _applica(a: Dictionary) -> Array[Dictionary]:
	var prima := {}
	for u: UnitaCarte in units: if u.nascosto: prima[u] = u.hp + u.scudo
	var ev := _fa(a)
	for u: UnitaCarte in prima:
		var ferito: bool = u.hp + u.scudo < prima[u]
		if u.nascosto and (ferito or ev.any(func(e: Dictionary) -> bool: return Ombra.si_tradisce(e, u.id))): _riappare(u, "ferita" if ferito else "attacco", ev)
	return ev


func _fa(a: Dictionary) -> Array[Dictionary]:
	if is_over: return []
	var u := _ready_unit(a.get("unit")) as UnitaCarte; var to: Variant = a.get("to")
	match a.get("type"):
		"cane": return _mette_a_terra(u, to)
		"lancia": return _lancia(u, to, a.get("tipo"))
		"ricarica": return _ricarica(u, to)
		"sparisce": return _sparisce(u)
		"ordine": return _ordina(u, a.get("target"))
	return super._applica(a)


func _di_ruolo(t: int, r: Unit.Role) -> UnitaCarte:
	for u in units: if u.team == t and u.role == r and u.is_alive(): return u
	return null

func granatiere(t: int) -> UnitaCarte: return _di_ruolo(t, Unit.Role.GRENADIER)
func cinofilo(t: int) -> UnitaCarte: return _di_ruolo(t, Unit.Role.HANDLER)

## Il cane della squadra, acceso o spento. null: qui non ce ne sono.
func cane(t: int) -> UnitaCane: return units[IN_SQUADRA * 2 + t] as UnitaCane if units.size() > IN_SQUADRA * 2 else null


# --- il cane

## Dove il Cinofilo puo metterlo a terra adesso.
func posti_cane(u: UnitaCarte) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if not _puo(u) or u.role != Unit.Role.HANDLER or u.ap < Cane.COSTO or cane(u.team).is_alive() or round_number < cane_dal[u.team]: return out
	for c in Carte.area(u.cell, 1, board): if _piazzabile(u, c) and not _camera_su(c) and not _tav().fuoco.has(c) and not _tav().corrente.has(c): out.append(c)
	return out


func _mette_a_terra(u: UnitaCarte, to: Variant) -> Array[Dictionary]:
	if u == null or not to is Vector2i or to not in posti_cane(u): return []
	u.ap -= Cane.COSTO; var k := cane(u.team); k.accendi(to, to - u.cell); var vista := _refresh_sight()
	var ev: Array[Dictionary] = [{type = "cane", unit = u.id, chi = k.id, to = to, seen_by = _chi_vede(k)}]; ev.append_array(vista)
	_passo(k, u.cell, ev); return ev   # se li sotto c'era una mina, e un problema suo


func _a_chi(k: UnitaCane) -> UnitaCarte:
	var x := get_unit(prede[k.team]) as UnitaCarte
	if x != null and x.is_alive() and _visible[k.team].has(x.id): return x
	var qui: Array[Vector2i] = [k.cell]; var passi := Cpu.distances(board, qui); var meglio: UnitaCarte = null
	for f: UnitaCarte in visible_enemies(k.team): if passi.has(f.cell) and (meglio == null or passi[f.cell] < passi[meglio.cell]): meglio = f
	return meglio


## A fine turno della sua squadra: va dalla preda e morde, se no torna dal padrone.
func _cane_agisce(t: int, ev: Array[Dictionary]) -> void:
	var k := cane(t)
	if k == null or not k.is_alive() or k.stordito: return
	var preda := _a_chi(k); var meta := preda if preda != null else cinofilo(t)
	if meta == null: return
	if not (_accanto(k.cell, meta.cell) if preda != null else (k.cell - meta.cell).length_squared() <= Cane.GUINZAGLIO ** 2): _cane_va(k, meta.cell, ev)
	if is_over or not k.is_alive(): return
	# la preda puo essergli sfuggita, ma uno accanto va bene lo stesso
	if preda == null or not preda.is_alive() or not _accanto(k.cell, preda.cell):
		preda = null
		for f: UnitaCarte in visible_enemies(t): if _accanto(k.cell, f.cell) and (preda == null or f.hp < preda.hp): preda = f
	if preda != null: _morde(k, preda, ev)


func _cane_va(k: UnitaCane, dove: Vector2i, ev: Array[Dictionary]) -> void:
	var meta: Array[Vector2i] = [dove]; var passi := Cpu.distances(board, meta); var meglio := k.cell; var voto := INF
	k.ap = 1
	var vie := reachable(k)
	for c: Vector2i in [k.cell] + vie.keys():
		if not passi.has(c) or _tav().fuoco.has(c) or _tav().corrente.has(c): continue
		var v := (0.0 if _accanto(c, dove) else float(passi[c])) + 0.01 * (c - k.cell).length()
		if v < voto: voto = v; meglio = c
	if meglio != k.cell: ev.append_array(_move(k, meglio))
	k.ap = 0


func _morde(k: UnitaCane, x: UnitaCarte, ev: Array[Dictionary]) -> void:
	var preso := _rng.randi_range(1, 100) <= Cane.PERCENTO; var d := x.subisci(DAMAGE_COVERED if x.giubbotto > 0 else Cane.MORSO) if preso else {vita = 0, scudo = 0}
	ev.append({type = "morso", unit = k.id, target = x.id, hit = preso, damage = d.vita, absorbed = d.scudo, seen_by = [0, 1]})
	if _gira(k, x.cell): ev.append_array(_refresh_sight())
	if not x.is_alive(): _muoiono([x], ev)


## Il cane non lascia zaini e non si rianima. Se in piedi resta solo lui, si spegne: la squadra ha perso.
func _cade(x: UnitaCarte) -> void:
	super(x)
	if x is UnitaCane: x.a_terra = 0; cane_dal[x.team] = round_number + Cane.TORNA; return
	var k := cane(x.team)
	if k != null and living(x.team) == ([k] as Array[Unit]): k.hp = 0


func _raccogli(u: UnitaCarte, ev: Array[Dictionary]) -> void: if not u is UnitaCane: super(u, ev)
func _ferisce(t: UnitaCarte, danno: int, ev: Array[Dictionary], dove: int) -> void: if not t is UnitaCane: super(t, danno, ev, dove)
func curabili(u: UnitaCarte) -> Array[Unit]: return super(u).filter(func(x: Unit) -> bool: return not x is UnitaCane)
func medicabili(u: UnitaCarte) -> Array[Unit]: return super(u).filter(func(x: Unit) -> bool: return not x is UnitaCane)
func total_hp(t: int) -> int: return super(t) - (cane(t).hp if cane(t) != null else 0)


# --- il lanciagranate

func puo_lanciare(u: UnitaCarte, tipo: int) -> bool: return _puo(u) and u.role == Unit.Role.GRENADIER and not u.has_shot and tipo in [0, 1, 2] and u.colpi[tipo] > 0


## Si puo tirare anche dove non si vede nessuno: basta la linea libera.
func arriva(u: UnitaCarte, c: Vector2i) -> bool: return c != u.cell and board.in_bounds(c) and board.a_gittata(u.cell, c, Lanciagranate.GITTATA) and board.has_line_of_sight(u.cell, c)


func _lancia(u: UnitaCarte, to: Variant, tipo: Variant) -> Array[Dictionary]:
	if u == null or not to is Vector2i or not tipo is int or not puo_lanciare(u, tipo) or not arriva(u, to): return []
	u.ap -= 1; u.has_shot = true; u.colpi[tipo] -= 1
	var ev: Array[Dictionary] = [{type = "lancia", unit = u.id, to = to, tipo = tipo, seen_by = [0, 1]}]
	match tipo:
		Lanciagranate.Colpo.ESPLOSIVO: ev.append({type = "boom", to = to, seen_by = [0, 1]}); ev.append_array(_esplode(to))
		Lanciagranate.Colpo.INCENDIARIO: for c in caselle_fuoco(to): _tav().fuoco[c] = (Incendio.PIOGGIA_DURA if c in board.pioggia else Carte.MOLOTOV_ROUND) * 2
		Lanciagranate.Colpo.STORDENTE:
			var chi: Array[int] = []; var zona := area_granata(to)
			for x: UnitaCarte in units: if x.is_alive() and x.cell in zona: x.soppresso = true; x.guardia = false; x.reazione = 0; x.attorno = false; chi.append(x.id)
			ev.append({type = "stordito", to = to, chi = chi, seen_by = [0, 1]}); ev.append_array(_refresh_sight())
	if not is_over: _sparo_sentito(u, ev)
	return ev


func bersagli(u: UnitaCarte, id: int) -> Array[Vector2i]:
	if id == Carte.Id.COLPO:
		var solo: Array[Vector2i] = []; var g := granatiere(u.team) if _puo(u) else null
		if g != null and Lanciagranate.ci_sta(g): solo.append(u.cell)
		return solo
	var out := super(u, id); var k := cane(u.team) if u != null else null
	if id == Carte.Id.KIT and k != null and k.is_alive(): out.erase(k.cell)
	return out


func _gioca(unit_id: Variant, pos: Variant, to: Variant) -> Array[Dictionary]:
	var ev := super(unit_id, pos, to)
	if ev.is_empty() or ev[0].type != "card" or ev[0].id != Carte.Id.COLPO: return ev
	var g := granatiere(get_unit(unit_id).team); var tipo := _rng.randi_range(0, 2); g.colpi[tipo] += 1
	ev.append({type = "colpo", unit = g.id, tipo = tipo, seen_by = [g.team]}); return ev


# --- l'Ombra

func puo_sparire(u: UnitaCarte) -> bool:
	return _puo(u) and u.role == Unit.Role.SHADOW and u.ap >= Ombra.COSTO and not u.nascosto and not u.has_shot and not u.accoltellato and not visible_enemies(u.team).any(func(x: Unit) -> bool: return _vicina(u.cell, x.cell))


func _sfugge(t: int, e: Unit) -> bool: return (e as UnitaCarte).nascosto and not living(t).any(func(u: Unit) -> bool: return _vicina(u.cell, e.cell))


func _sparisce(u: UnitaCarte) -> Array[Dictionary]:
	if not puo_sparire(u): return []
	var ev: Array[Dictionary] = [{type = "sparisce", unit = u.id, seen_by = _chi_vede(u)}]
	u.ap -= Ombra.COSTO; u.nascosto = true; ev.append_array(_refresh_sight()); return ev


func _riappare(u: UnitaCarte, perche: String, ev: Array[Dictionary]) -> void:
	u.nascosto = false; var vista: Array[Dictionary] = []
	if not is_over: vista = _refresh_sight()
	if u.is_alive(): ev.append({type = "riappare", unit = u.id, perche = perche, seen_by = _chi_vede(u)})
	ev.append_array(vista)


# --- il Comandante

func comandabili(u: UnitaCarte) -> Array[Unit]:
	if not _puo(u) or u.role != Unit.Role.COMMANDER or u.ap < Comando.COSTO or u.comandato: return []
	return living(u.team).filter(func(x: Unit) -> bool: return x != u and not x is UnitaCane and (x.cell - u.cell).length_squared() <= Comando.ENTRO ** 2)


func _ordina(u: UnitaCarte, id: Variant) -> Array[Dictionary]:
	if u == null or not id is int: return []
	var x := get_unit(id)
	if x == null or x not in comandabili(u): return []
	u.ap -= Comando.COSTO; u.comandato = true; x.ap += Comando.DA
	return [{type = "ordine", unit = u.id, target = x.id, seen_by = _chi_vede(u)}]


# --- la cassa speciale

func puo_ricaricare(u: UnitaCarte) -> bool: return _puo(u) and speciale != NESSUNA and _accanto(u.cell, speciale)


## Che cosa darebbe adesso a quella squadra: [[soldato, cosa]].
func ricariche(t: int) -> Array:
	var out := []
	for u: UnitaCarte in living(t):
		match u.role:
			Unit.Role.GRENADIER: if Lanciagranate.ci_sta(u): out.append([u.id, "COLPI SPECIALI"])
			Unit.Role.MEDIC: if u.dardi < Scorte.DARDI_MASSIMI: out.append([u.id, "DARDI"])
			Unit.Role.BREACHER: if cariche_di(u) < Cariche.MASSIMO: out.append([u.id, "C4"])
			Unit.Role.SCOUT: if perse[t]: out.append([u.id, "TELECAMERA"])
			Unit.Role.HANDLER: if cane(t).is_alive() and cane(t).hp < cane(t).max_hp or round_number < cane_dal[t] and not cane(t).is_alive(): out.append([u.id, "CANE"])
	return out


func _ricarica(u: UnitaCarte, to: Variant) -> Array[Dictionary]:
	if u == null or not to is Vector2i or to != speciale or not puo_ricaricare(u): return []
	u.ap -= 1; var chi := ricariche(u.team)
	for q: Array in chi:
		var x := units[q[0]] as UnitaCarte
		match x.role:
			Unit.Role.GRENADIER: for n in Lanciagranate.CASSA_COLPI: for k in 3: if Lanciagranate.ci_sta(x): x.colpi[k] += 1
			Unit.Role.MEDIC: x.dardi = mini(Scorte.DARDI_MASSIMI, x.dardi + Scorte.DARDI_CASSA)
			Unit.Role.BREACHER: c4[x.id] = cariche_di(x) + 1
			Unit.Role.SCOUT: perse[x.team] = false
			Unit.Role.HANDLER: if cane(x.team).is_alive(): cane(x.team).hp = cane(x.team).max_hp
			else: cane_dal[x.team] = round_number
	speciali_vuote.append(speciale); speciale = NESSUNA; speciale_round = round_number + Lanciagranate.CASSA_OGNI
	return [{type = "ricarica", unit = u.id, to = to, chi = chi, seen_by = [0, 1]}]


## Al computer: vale la pena andarci?
func vale_ricarica(t: int) -> bool: return not ricariche(t).is_empty()
func _ora_della_cassa() -> bool: return current_team == _first_team and speciale == NESSUNA and round_number >= speciale_round


## In un punto alla pari per le due squadre.
func _posa_speciale() -> Array[Dictionary]:
	var serve := [Unit.Role.GRENADIER, Unit.Role.HANDLER, Unit.Role.MEDIC, Unit.Role.SCOUT]
	if not units.any(func(u: Unit) -> bool: return u.is_alive() and u.role in serve): return []
	var buone: Array = _posti.keys().filter(func(c: Vector2i) -> bool: return absi(_posti[c]) <= 1 and _non_chiude(c) and not _tav().fuoco.has(c) and not units.any(func(u: UnitaCarte) -> bool: return u.cell == c and (u.is_alive() or u.a_terra > 0)))
	if buone.is_empty(): return []
	speciale = buone[_caso.randi_range(0, buone.size() - 1)]; board.add_crate(speciale); var ev: Array[Dictionary] = [{type = "cassa_speciale", to = speciale, seen_by = [0, 1]}]
	ev.append_array(_refresh_sight()); return ev


# --- turno

func _shoot(unit: Unit, target_id: Variant) -> Array[Dictionary]:
	var ev := super(unit, target_id)
	if not ev.is_empty() and unit.role == Unit.Role.HANDLER: prede[unit.team] = target_id
	return ev


## La scossa a un soldato toglie un'azione. Il cane non ne ha: per quel turno sta fermo.
func _start_team_turn() -> void:
	super(); var k := cane(current_team)
	if k != null and k.ap < 0: k.ap = 0; k.stordito = true


func _end_turn() -> Array[Dictionary]:
	var t := current_team; var ev: Array[Dictionary] = []
	_cane_agisce(t, ev); prede[t] = NONE
	if is_over: return ev
	ev.append_array(super())
	for u: UnitaCarte in living(current_team): if u.nascosto and not is_over: _riappare(u, "turno", ev)
	if not is_over and _ora_della_cassa(): ev.append_array(_posa_speciale())
	return ev
