class_name BattagliaOrda
extends BattagliaZombie
## La SOPRAVVIVENZA ZOMBIE con tutti i suoi mostri: BattagliaZombie piu i mestieri dei morti. Numeri in Bestiario, vita e passo in Zombie.TIPI.
##
## Azioni nuove, 1 azione, solo per chi le sa fare:
##   {type = "vomit", unit, target}   {type = "hook", unit, target}   {type = "raise", unit}
##   {type = "burst", unit}           il gonfio si fa scoppiare
## Eventi nuovi:
##   vomit {unit, target, to, damage, absorbed, sciolto}   sciolto = parte della protezione persa, o -1
##   hook {unit, target, from, to, damage, absorbed}       push {unit, target, from, to, muro}
##   burst {unit, to, cells}   crawls {unit, nuovo, to}    risen {unit, da, nuovo, to}   boss {unit, tipo}
##   "bite" ha in piu modo: "morso", "pugno" (bestione) o "mannaia" (macellaio): dopo gli ultimi due non ci si infetta

var acido: Dictionary[Vector2i, int] = {}     # casella -> turni di squadra che mancano
var _capi: Array[Zombie.Tipo] = []            # i boss che devono ancora arrivare
var _da_spezzare: Array[UnitaZombie] = []     # vaganti appena caduti che striscieranno
var _da_scoppiare: Array[UnitaZombie] = []
var _di_fronte := false                       # il colpo in corso finisce sullo scudo del corazzato


func _init(b: TavolaCarte, us: Array[Unit], sd: int, casse_mappa: Array, altri_posti: Dictionary) -> void:
	super(b, us, sd, casse_mappa, altri_posti); _capi = Bestiario.BOSS.duplicate()
	if _rng.randi_range(0, 1) == 1: _capi.reverse()


static func crea(m: Mappa, tavola: TavolaCarte, sd: int, ruoli: Array) -> BattagliaOrda:
	var b := BattagliaZombie.crea(m, tavola, 0, ruoli); var us: Array[Unit] = []
	for u: UnitaCarte in b.units.slice(0, IN_SQUADRA): var n := UnitaCarte.new(u.id, 0, u.role, u.cell); n.verso = u.verso; us.append(n)
	return BattagliaOrda.new(tavola, us, sd, m.casse_carte, Zombie.DOVE.get(m.nome, {}))


func apply(a: Dictionary) -> Array[Dictionary]:
	var ev := super(a)
	if ev.is_empty(): _da_spezzare.clear(); return ev
	var dopo: Array[Dictionary] = []; _conseguenze(dopo)
	if not dopo.is_empty(): _ascoltano(dopo); ev.append_array(dopo)
	return ev


func _applica(a: Dictionary) -> Array[Dictionary]:
	if is_over: return []
	if a.get("type") in ["vomit", "hook", "raise", "burst"]:
		var z := _ready_unit(a.get("unit")) as UnitaZombie
		match a.type:
			"vomit": return _vomita(z, a.get("target"))
			"hook": return _aggancia(z, a.get("target"))
			"raise": return _risveglia(z)
			"burst": return _si_apre(z)
	return super(a)


# --- chi gli spara

func _scudato(t: Unit, da: Vector2i) -> bool: var z := t as UnitaZombie; return z != null and z.era < 0 and z.tipo == Zombie.Tipo.CORAZZATO and Vista.cono(z.cell, z.verso, da)
func _malus(t: Unit) -> int: var z := t as UnitaZombie; return 0 if z == null or z.era >= 0 else Zombie.TIPI[z.tipo].get("mira", 0)


func tiro_noto(unit: Unit, target: Unit) -> Dictionary:
	if unit == null or target == null: return {}
	_di_fronte = _scudato(target, unit.cell); var fronte := _di_fronte; var p := super(unit, target); _di_fronte = false
	if p.is_empty(): return p
	var m := (unit as UnitaCarte).mira; p.chance = clampi(p.chance - m - _malus(target), Tiro.MINIMO, Tiro.MASSIMO) + m; p.scudato = fronte; return p


func motivi_tiro(u: Unit, t: Unit) -> Array:
	var out := super(u, t); var m := _malus(t)
	if m != 0: out.append(["DIFFICILE DA PRENDERE" if m > 0 else "FACILE DA PRENDERE", -m])
	return out
func percento_da(u: Unit, da: Vector2i, t: Unit) -> int: var m := (u as UnitaCarte).mira; return clampi(super(u, da, t) - m - _malus(t), Tiro.MINIMO, Tiro.MASSIMO) + m
## La Canna lunga vale anche per le armi trovate.
func in_uso(u: Unit) -> Dictionary:
	var a := super(u); var piu := (u as UnitaCarte).portata
	if not a.is_empty() and piu > 0: a = a.duplicate(); a.gittata += piu
	return a


func _danno(u: UnitaCarte, pieno: bool) -> int: var d := super(u, pieno); return maxi(1, d - Bestiario.SCUDO) if _di_fronte else d


func _colpo_di_guardia(g: UnitaCarte, t: UnitaCarte, ev: Array[Dictionary], percento := Carte.GUARDIA_PERCENTO, modo := "guardia") -> void:
	_di_fronte = _scudato(t, g.cell); super(g, t, ev, clampi(percento - _malus(t), 5, 95), modo); _di_fronte = false


# --- chi arriva

## Nell'orda (meta decisa) qualcuno e di un'altra razza. I cani non girano mai soli.
func _entra(tipo: Zombie.Tipo, meta := NESSUNA) -> bool:
	if meta != NESSUNA:
		var dado := _rng.randi_range(1, 100)
		if tipo == Zombie.Tipo.CORRIDORE and dado <= Bestiario.ORDA_CANI: tipo = Zombie.Tipo.CANE
		elif tipo == Zombie.Tipo.VAGANTE and dado <= Bestiario.ORDA_ALTRI: tipo = Bestiario.ORDA_CHI[dado % Bestiario.ORDA_CHI.size()]
	if not super(tipo, meta): return false
	if tipo != Zombie.Tipo.CANE: return true
	var primo := units[-1] as UnitaZombie; var qui: Array[Vector2i] = [primo.cell]; var visto := _vede(0, primo.cell)
	var libere := Cpu.distances(board, qui).keys().filter(func(c: Vector2i) -> bool: return not _is_occupied(c) and (visto or not _vede(0, c)))
	for i in Bestiario.MUTA - 1:
		if living(1).size() >= Zombie.MASSIMI or libere.size() <= i: break
		_nuovo(tipo, libere[i]).meta = primo.meta
	return true


func _nuovo(tipo: Zombie.Tipo, c: Vector2i) -> UnitaZombie:
	var z := super(tipo, c); z.persona = z.id * 5 + int(_rng.seed % 60)   # chi arriva insieme non ha la stessa faccia, e i dadi non si muovono
	if z.boss(): z.tasche = Bestiario.BOSS_TASCHE.duplicate()
	return z


func _end_turn() -> Array[Dictionary]:
	var ev := super()
	if is_over: return ev
	for c: Vector2i in acido.keys():
		acido[c] -= 1
		if acido[c] < 1: acido.erase(c)
	if current_team == 0:
		var morti := []
		for u: UnitaCarte in living(0): if acido.has(u.cell): _corrode(u, ev); if not u.is_alive(): morti.append(u)
		_muoiono(morti, ev)
	elif round_number in Bestiario.BOSS_ROUND and not _capi.is_empty(): _arriva_il_capo(ev)
	return ev


## Il boss entra anche se la mappa e piena, e sa dove andare.
func _arriva_il_capo(ev: Array[Dictionary]) -> void:
	var dove := ingressi(); var miei := living(0)
	if dove.is_empty() or miei.is_empty(): return
	var z := _nuovo(_capi.pop_front(), dove[_rng.randi_range(0, dove.size() - 1)]); _entra_in_turno(z); z.meta = miei[_rng.randi_range(0, miei.size() - 1)].cell
	ev.append({type = "boss", unit = z.id, tipo = z.tipo, seen_by = [0, 1]}); ev.append_array(_refresh_sight())


# --- come se ne vanno

func _cade(x: UnitaCarte) -> void:
	super(x); var z := x as UnitaZombie
	if z == null or z.era >= 0: return
	if z.tipo == Zombie.Tipo.GONFIO: _da_scoppiare.append(z)
	elif z.tipo == Zombie.Tipo.VAGANTE and _rng.randi_range(1, 100) <= Bestiario.SPEZZA: _da_spezzare.append(z)


## Quando l'azione e finita: i gonfi scoppiano, uno dopo l'altro, e chi e stato tagliato in due ricomincia a strisciare.
func _conseguenze(ev: Array[Dictionary]) -> void:
	while not _da_scoppiare.is_empty() and not is_over: _fa_bum(_da_scoppiare.pop_front(), ev)
	for z in _da_spezzare:
		if is_over or not corpi.has(z.cell) or z.id not in corpi[z.cell] or _is_occupied(z.cell) or living(1).size() >= Zombie.MASSIMI: continue
		_togli_corpo(z); var n := _nuovo(Zombie.Tipo.STRISCIANTE, z.cell); n.verso = z.verso; n.meta = z.meta; n.persona = z.persona; n.fermo = true; n.ap = 0
		ev.append({type = "crawls", unit = z.id, nuovo = n.id, to = z.cell, seen_by = _chi_vede(n)}); ev.append_array(_refresh_sight())
	_da_spezzare.clear()


func _togli_corpo(z: UnitaZombie) -> void:
	if not corpi.has(z.cell): return
	corpi[z.cell].erase(z.id)
	if corpi[z.cell].is_empty(): corpi.erase(z.cell)


func _fa_bum(z: UnitaZombie, ev: Array[Dictionary]) -> void:
	_togli_corpo(z); var zona := area_granata(z.cell); ev.append({type = "burst", unit = z.id, to = z.cell, cells = zona, seen_by = [0, 1]}); var morti := []
	for x: UnitaCarte in units:
		if not x.is_alive() or x.cell not in zona: continue
		var d := x.subisci(Bestiario.SCOPPIO); ev.append({type = "hurt", unit = x.id, damage = d.vita, absorbed = d.scudo, causa = "scoppio", seen_by = _chi_vede(x)})
		if not x.is_alive(): morti.append(x)
	if _tz() != null:
		for k in _tz().finestre:
			var l := TavolaZombie.lati(k)
			if Finestre.aperta(_tz().finestre[k]) or not (l[0] in zona or l[1] in zona): continue
			_tz().finestre[k] = Finestre.Stato.SCHEGGE; ev.append({type = "smash", unit = -1, from = l[0], to = l[1], stato = Finestre.Stato.SCHEGGE, colpo = true, seen_by = [0, 1]})
	_baccano(Bestiario.SCOPPIO_ALLARME, ev); _muoiono(morti, ev)


## Chi prenderebbe se scoppiasse adesso.
func addosso(z: UnitaZombie) -> Array[Unit]: var zona := area_granata(z.cell); return living(0).filter(func(x: Unit) -> bool: return x.cell in zona)


func _si_apre(z: UnitaZombie) -> Array[Dictionary]:
	if z == null or z.tipo != Zombie.Tipo.GONFIO or z.era >= 0 or addosso(z).is_empty(): return []
	z.ap = 0; z.hp = 0; var ev: Array[Dictionary] = []; _muoiono([z], ev); return ev


# --- da vicino

## Come BattagliaZombie, ma ognuno a modo suo: cani e striscianti alle gambe, il bestione tira pugni, il macellaio taglia.
func _morde(z: UnitaZombie, id: Variant) -> Array[Dictionary]:
	if z == null or z.era >= 0 or z.tipo in [Zombie.Tipo.VAGANTE, Zombie.Tipo.CORRIDORE]: return super(z, id)
	if not id is int: return []
	var t := get_unit(id) as UnitaCarte
	if t == null or t not in mordibili(z): return []
	if _manca(z, t): z.ap -= 1; z.accoltellato = true; return _a_vuoto(z, t)
	var modo: String = {Zombie.Tipo.BESTIONE: "pugno", Zombie.Tipo.MACELLAIO: "mannaia"}.get(z.tipo, "morso")
	var parte := Ferite.Parte.GAMBE if z.tipo in [Zombie.Tipo.CANE, Zombie.Tipo.STRISCIANTE] else Ferite.dove(_rng.randi_range(1, 100))
	z.ap -= 1; z.accoltellato = true; var coda: Array[Dictionary] = []; var para := _para(t, parte, coda); var libero := para.is_empty()
	var d := t.subisci(maxi(0, Zombie.TIPI[z.tipo].morso - (0 if libero else Arsenale.DIFESA)))
	var ev: Array[Dictionary] = [{type = "bite", unit = z.id, target = t.id, damage = d.vita, absorbed = d.scudo, parte = parte, para = not libero, modo = modo, vero = false, seen_by = [0, 1]}]
	if libero and modo == "morso":
		ev[0].vero = _affonda(t)
		if ev[0].vero: _apre(t, parte, Ferite.Tipo.MORSO, ev)
	elif libero:
		_stringe(t)
		if modo == "mannaia": _apre(t, parte, Ferite.Tipo.TAGLIO, ev)
	ev.append_array(coda); _gira(z, t.cell); _gira(t, z.cell)
	if modo == "pugno" and t.is_alive(): _spinge(z, t, parte, libero, ev)
	if t.is_alive() and not is_over: ev.append_array(_refresh_sight())
	elif t.hp < 1 and t.id not in salvi:
		if modo == "morso": infetti[t.id] = true
		_muoiono([t], ev)
	return ev


## Vola indietro. Se dietro c'e un muro, un mobile o qualcuno, l'osso si rompe.
func _spinge(z: UnitaZombie, t: UnitaCarte, parte: int, libero: bool, ev: Array[Dictionary]) -> void:
	var dir := (t.cell - z.cell).sign(); var da := t.cell; var a := da
	for i in Bestiario.SPINTA: if board.is_walkable(a + dir) and not _is_occupied(a + dir) and _accanto(a, a + dir): a += dir
	ev.append({type = "push", unit = z.id, target = t.id, from = da, to = a, muro = a == da, seen_by = [0, 1]})
	if a == da:
		if libero: _apre(t, parte, Ferite.Tipo.FRATTURA, ev)
		return
	t.guardia = false; t.cell = a; _passo(t, da, ev)


# --- vomito

func vomitabili(z: UnitaZombie) -> Array[Unit]:
	if z == null or not _puo(z) or z.era >= 0 or z.tipo != Zombie.Tipo.VOMITATORE or z.pausa > 0: return []
	return living(0).filter(func(x: Unit) -> bool: return (x.cell - z.cell).length_squared() <= Bestiario.VOMITO ** 2 and vede(z, x.cell) and _libera_linea(z.cell, x.cell))


## Niente muri e niente vetri interi in mezzo.
func _libera_linea(a: Vector2i, b: Vector2i) -> bool: return board.has_line_of_sight(a, b) and (board as TavolaCarte).muri_liberi(a, b)


func _vomita(z: UnitaZombie, id: Variant) -> Array[Dictionary]:
	if z == null or not id is int: return []
	var t := get_unit(id) as UnitaCarte
	if t == null or t not in vomitabili(z): return []
	z.ap -= 1; z.pausa = Bestiario.VOMITO_PAUSA; _gira(z, t.cell); var d := t.subisci(Bestiario.VOMITO_DANNO); var v := vesti[t.id]; var sciolto := -1
	if not v.is_empty(): sciolto = v.keys()[_rng.randi_range(0, v.size() - 1)]; v.erase(sciolto)
	var ev: Array[Dictionary] = [{type = "vomit", unit = z.id, target = t.id, to = t.cell, damage = d.vita, absorbed = d.scudo, sciolto = sciolto, seen_by = [0, 1]}]
	acido[t.cell] = Bestiario.ACIDO * 2; var qui := t.cell; var schizzi := Board.DIRS.filter(func(q: Vector2i) -> bool: return board.is_walkable(qui + q) and _accanto(qui, qui + q))
	if not schizzi.is_empty(): acido[qui + schizzi[_rng.randi_range(0, schizzi.size() - 1)]] = Bestiario.ACIDO * 2
	if t.is_alive(): ev.append_array(_refresh_sight())
	else: _muoiono([t], ev)
	return ev


func _corrode(u: UnitaCarte, ev: Array[Dictionary]) -> void: var d := u.subisci(Bestiario.ACIDO_DANNO); ev.append({type = "hurt", unit = u.id, damage = d.vita, absorbed = d.scudo, causa = "acido", seen_by = _chi_vede(u)})


func _passo(u: UnitaCarte, from: Vector2i, ev: Array[Dictionary]) -> bool:
	var qui := u.cell; var avanti := super(u, from, ev)
	if u is UnitaZombie or not u.is_alive() or u.cell != qui or not acido.has(u.cell) or is_over: return avanti
	_corrode(u, ev)
	if u.is_alive(): return avanti
	_muoiono([u], ev); return false


# --- gancio

func agganciabili(z: UnitaZombie) -> Array[Unit]:
	if z == null or not _puo(z) or z.era >= 0 or z.tipo != Zombie.Tipo.MACELLAIO or z.pausa > 0: return []
	return living(0).filter(func(x: Unit) -> bool:
		var d := (x.cell - z.cell).length_squared(); return d >= Bestiario.GANCIO[0] ** 2 and d <= Bestiario.GANCIO[1] ** 2 and vede(z, x.cell) and _libera_linea(z.cell, x.cell) and _arrivo(z, x) != NESSUNA)


## Dove finisce chi viene tirato: la casella libera accanto al macellaio piu vicina a lui.
func _arrivo(z: Unit, x: Unit) -> Vector2i:
	var meglio := NESSUNA
	for dy in 3: for dx in 3:
		var c := z.cell + Vector2i(dx - 1, dy - 1)
		if c == z.cell or not board.is_walkable(c) or _is_occupied(c) or not _accanto(z.cell, c): continue
		if meglio == NESSUNA or (c - x.cell).length_squared() < (meglio - x.cell).length_squared(): meglio = c
	return meglio


func _aggancia(z: UnitaZombie, id: Variant) -> Array[Dictionary]:
	if z == null or not id is int: return []
	var t := get_unit(id) as UnitaCarte
	if t == null or t not in agganciabili(z): return []
	z.ap -= 1; z.pausa = Bestiario.GANCIO_PAUSA; _gira(z, t.cell); var da := t.cell; var a := _arrivo(z, t); var d := t.subisci(Bestiario.GANCIO_DANNO); t.guardia = false; t.cell = a
	var ev: Array[Dictionary] = [{type = "hook", unit = z.id, target = t.id, from = da, to = a, damage = d.vita, absorbed = d.scudo, seen_by = [0, 1]}]
	if not t.is_alive(): _muoiono([t], ev); return ev
	_gira(t, z.cell); _passo(t, da, ev)
	if not is_over: ev.append_array(_refresh_sight())
	return ev


# --- vedova

## I cadaveri che puo tirare su, dal piu vicino. Chi e gia stato frugato non si rialza piu.
func rialzabili(z: UnitaZombie) -> Array[UnitaZombie]:
	var out: Array[UnitaZombie] = []
	if z == null or not _puo(z) or z.era >= 0 or z.tipo != Zombie.Tipo.VEDOVA or z.pausa > 0: return out
	var posto_ := Zombie.MASSIMI - living(1).size()
	if posto_ < 1: return out
	for c in corpi:
		if (c - z.cell).length_squared() > Bestiario.RIALZA ** 2 or _is_occupied(c): continue
		for id: int in corpi[c]: if not zombie(id).boss(): out.append(zombie(id)); break
	out.sort_custom(func(a: UnitaZombie, b: UnitaZombie) -> bool: return (a.cell - z.cell).length_squared() < (b.cell - z.cell).length_squared())
	return out.slice(0, mini(posto_, Bestiario.RIALZA_QUANTI))


func _risveglia(z: UnitaZombie) -> Array[Dictionary]:
	var chi := rialzabili(z)
	if chi.is_empty(): return []
	z.ap -= 1; z.pausa = Bestiario.RIALZA_PAUSA; var ev: Array[Dictionary] = []
	for x in chi:
		_togli_corpo(x); var n := _nuovo(x.tipo, x.cell); n.era = x.era; n.tasche = x.tasche; n.persona = x.persona; n.smascherato = true; n.hp = mini(n.max_hp, Bestiario.RIALZA_VITA); n.meta = z.meta; n.ap = 0; n.fermo = true
		ev.append({type = "risen", unit = z.id, da = x.id, nuovo = n.id, to = x.cell, seen_by = [0, 1]})
	ev.append_array(_refresh_sight()); return ev


# --- finestre e tasche

func _sfascia(u: UnitaCarte, to: Variant) -> Array[Dictionary]:
	var ev := super(u, to)
	if not ev.is_empty() and u is UnitaZombie and (u as UnitaZombie).era < 0 and (u as UnitaZombie).tipo in [Zombie.Tipo.BESTIONE, Zombie.Tipo.MACELLAIO]: _tz().finestre[_tz()._edge(u.cell, to)] = Finestre.Stato.PULITA; ev[0].stato = Finestre.Stato.PULITA
	return ev


func _scavalca(u: UnitaCarte, to: Variant) -> Array[Dictionary]:
	var resta := u.ap - 1 if u != null else 0; var ev := super(u, to)
	if not ev.is_empty() and u is UnitaZombie and u.is_alive() and (u as UnitaZombie).era < 0 and (u as UnitaZombie).tipo in Bestiario.LAMPI: u.ap = resta
	return ev


## Il boss ha sempre qualcosa di buono addosso.
func _fruga(u: UnitaCarte, to: Variant) -> Array[Dictionary]:
	var z := zombie(corpi[to][-1]) if to is Vector2i and corpi.has(to) else null; var ev := super(u, to)
	if z != null and z.boss() and not ev.is_empty(): _arma(u, to, ev)
	return ev
