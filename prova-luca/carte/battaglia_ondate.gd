class_name BattagliaOndate
extends BattagliaInfezione
## SOPRAVVIVENZA A ORDE: BattagliaInfezione (tutti i morti e i loro mestieri) con i morti che arrivano a ondate contate, la pausa, la cassa, i giubbotti e i gadget. Numeri in Ondate.
##
## Azioni nuove:
##   {type = "gadget", unit, quale, to}   Ondate.Gadget. La sveglia e la torretta costano 1 azione, l'adrenalina niente
##   {type = "pronti"}                    chiude la pausa: l'orda entra a fine turno
## Eventi nuovi:
##   wave {numero, quanti}   cleared {numero}: ognuno riprende Ondate.RESPIRO vita   crate {cell}   found_item con cosa = "giubbotto", "gadget" o "carta": quale; compagno = dalla cassa aperta da un altro
##   gadget {unit, quale, to}   turret {to, target, hit, damage}   turret_out {to}   alarm_out {to}

enum Fase { PAUSA, ORDA, FUGA }
const GIORNO := 20             # il conto dei round non si ferma mai al limite del DeathMatch

var fase := Fase.PAUSA
var ondata := 0                             # quella in corso, o l'ultima finita
var riposo := Ondate.PAUSA                  # turni di squadra che restano prima della prossima
var in_arrivo: Array[Zombie.Tipo] = []      # non ancora entrati
var lati: Array[int] = []                   # da dove entra quest'orda: 0 sinistra, 1 destra, 2 alto, 3 basso
var giubbotti: Dictionary[int, int] = {}    # soldato -> Ondate.Giubbotto. Quanto regge sta in UnitaCarte.scudo
var gadget: Dictionary[int, Array] = {}     # soldato -> Ondate.Gadget
var sveglie: Dictionary[Vector2i, int] = {} # casella -> turni dei morti che mancano
var torrette: Dictionary[Vector2i, int] = {}   # casella -> colpi
var pistole: Dictionary[int, String] = {}    # soldato -> la sua pistola (Armeria)
var pulite := 0                             # orde respinte
var _a_mandata := 0
var _capi_ora := 0
var _in_piu: Array[Zombie.Tipo] = []        # chiamati dal rumore durante una pausa
var _fermi := true                          # chi entra lo decide l'orda, non i round


func _init(b: TavolaCarte, us: Array[Unit], sd: int, casse_mappa: Array, altri_posti: Dictionary) -> void:
	for u in us: if u.team == 0: giubbotti[u.id] = 0; gadget[u.id] = []; pistole[u.id] = Ondate.PISTOLA; u.armamento = Ondate.PISTOLA
	super(b, us, sd, casse_mappa, altri_posti)
	for u: UnitaCarte in living(0): colpi[u.id] = 0; u.scudo = 0


static func crea(m: Mappa, tavola: TavolaCarte, sd: int, ruoli: Array) -> BattagliaOndate:
	var us: Array[Unit] = []
	for u: UnitaCarte in BattagliaZombie.crea(m, tavola, 0, ruoli).units.slice(0, IN_SQUADRA): var n := UnitaCarte.new(u.id, 0, u.role, u.cell); n.verso = u.verso; us.append(n)
	return BattagliaOndate.new(tavola, us, sd, m.casse_carte, Zombie.DOVE.get(m.nome, {}))


# --- le orde

func rimasti() -> int:
	var n := living(1).size() + _capi_ora
	for t in in_arrivo: n += Ondate.peso(t)
	return n


func vaganti_piu() -> int: return Ondate.VAGANTI_PIU
## Le orde di questa partita. La campagna ha le sue (BattagliaCampagna).
func quante_orde() -> int: return Ondate.QUANTE
func orda_di(n: int) -> Dictionary: return Ondate.orda(n, vaganti_piu())


func _comincia(ev: Array[Dictionary]) -> void:
	ondata += 1; fase = Fase.ORDA; var o := orda_di(ondata); in_arrivo.clear()
	for t: Zombie.Tipo in o.chi: for i in o.chi[t]: in_arrivo.append(t)
	in_arrivo.append_array(_in_piu); _in_piu.clear()
	for i in range(in_arrivo.size() - 1, 0, -1): var j := _rng.randi_range(0, i); var x := in_arrivo[i]; in_arrivo[i] = in_arrivo[j]; in_arrivo[j] = x
	_a_mandata = ceili(float(in_arrivo.size()) / o.mandate); _capi_ora = mini(o.get("capi", 0), _capi.size())
	var tutti := [0, 1, 2, 3]; lati.clear()
	while lati.size() < o.lati: lati.append(tutti.pop_at(_rng.randi_range(0, tutti.size() - 1)))
	_nuova_orda(ev); ev.append({type = "wave", numero = ondata, quanti = rimasti(), seen_by = [0, 1]})


## Entrano a mandate. I boss con l'ultima: prima i servi, poi il padrone.
func _fanne_entrare(quanti: int, ev: Array[Dictionary]) -> void:
	_fermi = false; var prima := units.size()
	for i in mini(quanti, in_arrivo.size()):
		var t: Zombie.Tipo = in_arrivo.pop_front()
		if not _entra(t): in_arrivo.append(t); break
	for i in range(prima, units.size()): _entra_in_turno(units[i]); (units[i] as UnitaZombie).meta = _meta_di(units[i] as UnitaZombie)
	if in_arrivo.is_empty(): while _capi_ora > 0: _capi_ora -= 1; _arriva_il_capo(ev)
	_fermi = true


func _il_piu_vicino(c: Vector2i) -> Vector2i:
	var meglio := NESSUNA; var meno := 1 << 30
	for u in living(0): var d := (u.cell - c).length_squared(); if d < meno: meno = d; meglio = u.cell
	return meglio


## Dritto dai soldati. Il cieco non sa dove sono: gira li attorno.
func _meta_di(z: UnitaZombie) -> Vector2i: return a_tentoni(z) if cieco(z) else _il_piu_vicino(z.cell)


## Solo dai lati di quest'orda, se c'e posto, e dai punti piu vicini alla squadra: niente mezz'ora di passeggiata.
func ingressi() -> Array[Vector2i]:
	var tutti := super(); var s := board.size - Vector2i.ONE
	var suoi := tutti.filter(func(c: Vector2i) -> bool: return (c.x == 0 and 0 in lati) or (c.x == s.x and 1 in lati) or (c.y == 0 and 2 in lati) or (c.y == s.y and 3 in lati))
	if suoi.is_empty(): suoi = tutti
	var miei: Array[Vector2i] = []; for u in living(0): miei.append(u.cell)
	var passi := _tz().passi_dei_morti(miei) if _tz() != null else Cpu.distances(board, miei); var meno := 999
	for c in suoi: meno = mini(meno, passi.get(c, 999))
	return suoi.filter(func(c: Vector2i) -> bool: return passi.get(c, 999) <= meno + Ondate.INGRESSO)


func _entra(tipo: Zombie.Tipo, meta := NESSUNA) -> bool: return false if _fermi else super(tipo, meta)
func _apri(ev: Array[Dictionary]) -> void: if not _fermi: super(ev)
func _arriva_il_capo(ev: Array[Dictionary]) -> void: if not _fermi: super(ev)


func apply(a: Dictionary) -> Array[Dictionary]:
	if a.get("type") == "pronti":
		if not puo_chiudere(): return []
		riposo = 1; a = {type = "end_turn"}
	var ev := super(a)
	if not ev.is_empty(): _respinta(ev)
	return ev


## L'ultimo morto e caduto: pausa, cassa. Dopo l'ultima orda, l'uscita.
func _respinta(ev: Array[Dictionary]) -> void:
	if fase != Fase.ORDA or is_over or rimasti() > 0: return
	pulite = ondata; allarme = 0
	for c: Vector2i in torrette.keys(): _via_torretta(c, ev)
	for u: UnitaCarte in living(0): u.hp = mini(u.max_hp, u.hp + Ondate.RESPIRO)
	ev.append({type = "cleared", numero = ondata, seen_by = [0, 1]})
	if ondata >= quante_orde():
		fase = Fase.FUGA; lati = [0, 1, 2, 3]; _fermi = false; _apri(ev); _fermi = true; return
	fase = Fase.PAUSA; riposo = Ondate.PAUSA + int(current_team == 0); _lascia_cassa(ev)   # caduto nel nostro turno: il resto di questo e un regalo


func _end_turn() -> Array[Dictionary]:
	var piena := allarme >= soglia; var vero := round_number; var tocca := current_team
	if round_number >= GIORNO: round_number = GIORNO   # sotto i 30 del DeathMatch, che chiuderebbero la partita
	var ev := super()
	round_number = vero + int(tocca != _first_team)
	for e in ev: if e.type == "turn": e.round = round_number
	ev = ev.filter(func(e: Dictionary) -> bool: return e.type != "horde")
	if is_over or living(0).is_empty(): return ev
	if current_team == 1: _tocca_ai_morti(piena, ev)
	return ev


func _tocca_ai_morti(piena: bool, ev: Array[Dictionary]) -> void:
	var prima := living(1).size()
	match fase:
		Fase.PAUSA:
			if piena: _in_piu.append_array(Ondate.RINFORZI)
			riposo -= 1
			if riposo < 1: _comincia(ev); _fanne_entrare(_a_mandata, ev)
		Fase.ORDA:
			if piena: in_arrivo.append_array(Ondate.RINFORZI)
			_fanne_entrare(in_arrivo.size() if piena else _a_mandata, ev)
			if piena: ev.append({type = "horde", quanti = living(1).size() - prima, cell = ultimo_rumore, seen_by = [0, 1]})
		Fase.FUGA:
			for i in Ondate.FUGA[0]: in_arrivo.append(Zombie.Tipo.VAGANTE if i < Ondate.FUGA[1] else Zombie.Tipo.CORRIDORE)
			_fanne_entrare(in_arrivo.size(), ev)
	for z: UnitaZombie in living(1): if z.meta == NESSUNA or (rimasti() <= Ondate.POCHI and not cieco(z)): z.meta = _meta_di(z)
	_sparano_le_torrette(ev)
	for c: Vector2i in sveglie.keys():
		sveglie[c] -= 1
		if sveglie[c] < 0: sveglie.erase(c); ev.append({type = "alarm_out", to = c, seen_by = [0, 1]})
	ev.append_array(_refresh_sight())


## Finche c'e qualcuno in piedi, la notte va avanti: niente limite di round.
func _finish(t: int) -> Dictionary: return {type = "calma", seen_by = []} if not living(0).is_empty() else super(t)


# --- la cassa

func _lascia_cassa(ev: Array[Dictionary]) -> void:
	var miei: Array[Vector2i] = []; for u in living(0): miei.append(u.cell)
	if miei.is_empty(): return
	var passi := Cpu.distances(board, miei); var buone: Array[Vector2i] = []; var ripiego: Array[Vector2i] = []
	for c: Vector2i in passi:
		if _is_occupied(c) or posti.has(c) or corpi.has(c) or not _non_chiude(c) or units.any(func(u: UnitaCarte) -> bool: return u.cell == c and u.a_terra > 0): continue
		if passi[c] >= Ondate.CASSA_DISTA[0]: ripiego.append(c)
		if passi[c] >= Ondate.CASSA_DISTA[0] and passi[c] <= Ondate.CASSA_DISTA[1]: buone.append(c)
	if buone.is_empty(): buone = ripiego
	if buone.is_empty(): return
	var c: Vector2i = buone[_rng.randi_range(0, buone.size() - 1)]
	board.add_crate(c); casse[c] = true; posti[c] = Ondate.CASSA; ev.append({type = "crate", cell = c, seen_by = [0, 1]})


## Nella cassa: colpi, una benda, e a turno un'arma o un giubbotto con un gadget. Dopo un boss, tutto. Uno la apre, ognuno ha la sua parte (Luca, 26/12/2026).
func _trova(u: UnitaCarte, posto_: String, to: Vector2i, ev: Array[Dictionary]) -> void:
	if posto_ == Ondate.CASSA:
		var grossa := orda_di(pulite).has("capi")
		_a_ognuno(u, ev, func(x: UnitaCarte, suoi: Array[Dictionary]) -> void: _prende(x, "colpi", Ondate.CASSA_COLPI, to, suoi))
		_a_ognuno(u, ev, func(x: UnitaCarte, suoi: Array[Dictionary]) -> void: _prende(x, "benda", Ondate.CASSA_BENDE, to, suoi))
		if grossa or pulite % 2 == 1: _a_ognuno(u, ev, func(x: UnitaCarte, suoi: Array[Dictionary]) -> void: _arma(x, to, suoi))
		if grossa or pulite % 2 == 0:
			_a_ognuno(u, ev, func(x: UnitaCarte, suoi: Array[Dictionary]) -> void: _corazza(x, to, suoi))
			_a_ognuno(u, ev, func(x: UnitaCarte, suoi: Array[Dictionary]) -> void: _da_gadget(x, to, suoi))
		return
	var dado := _rng.randi_range(1, 100)
	if dado <= Ondate.TROVA_GIUBBOTTO: _corazza(u, to, ev)
	elif dado <= Ondate.TROVA_GIUBBOTTO + Ondate.TROVA_GADGET: _da_gadget(u, to, ev)
	else: super(u, posto_, to, ev)


## La stessa cosa a tutti quelli in piedi. I compagni prima, con "compagno": la scena li mostra insieme a chi ha aperto, che viene per ultimo. La loro carta e un found_item, cosi la cassa gira una volta sola.
func _a_ognuno(u: UnitaCarte, ev: Array[Dictionary], da: Callable) -> void:
	for x: UnitaCarte in living(0):
		if x == u: continue
		var suoi: Array[Dictionary] = []; da.call(x, suoi)
		for e in suoi:
			if e.type == "drew": e = {type = "found_item", unit = x.id, cosa = "carta", quale = e.id, quanti = 1, to = u.cell, seen_by = [0]}
			e.compagno = true; ev.append(e)
	da.call(u, ev)


## Colpi: servono solo per le armi trovate. Vanno a quella che ha, se no restano in tasca per la prossima.
func _prende(u: UnitaCarte, cosa: String, n: int, to: Vector2i, ev: Array[Dictionary]) -> void:
	super(u, cosa, n, to, ev); if cosa == "colpi": _ricarica_trovata(u)


## Un'arma del roster che il suo ruolo sa usare: da fuoco (colpi contati) o una pistola migliore della sua. A volte un ferro a due mani.
func _arma(u: UnitaCarte, to: Vector2i, ev: Array[Dictionary]) -> void:
	var ha: String = Arsenale.nome_roster(fianco[u.id].get("quale", 0)); var fuoco := Ondate.trovabili(u.role, pulite + 1, ha, false); var corte := Ondate.trovabili(u.role, pulite + 1, pistole[u.id], true)
	var scelte := fuoco + fuoco + corte   # una pistola esce la meta delle volte
	if lame[u.id].is_empty() and (scelte.is_empty() or _rng.randi_range(1, 100) <= Ondate.DA_VICINO):
		var l := Arsenale.pesca(_rng.randi_range(0, 9999), Arsenale.di(true)); lame[u.id] = {quale = l, dura = Arsenale.ARMI[l].dura}; _trovata(u, l, false, 1, to, ev); return
	if scelte.is_empty():
		if ha == "": _prende(u, "colpi", Ondate.COLPI_DOPPIONE, to, ev)
		else: fianco[u.id].colpi += Ondate.COLPI_DOPPIONE; _trovata(u, fianco[u.id].quale, true, Ondate.COLPI_DOPPIONE, to, ev)
		return
	var n := scelte[_rng.randi_range(0, scelte.size() - 1)]; var q := Arsenale.dal_roster(n)
	if n in corte: pistole[u.id] = n
	else: fianco[u.id] = {quale = q, colpi = Munizioni.in_zombie(u.role) + fianco[u.id].get("colpi", 0)}; _ricarica_trovata(u); seconda[u.id] = true
	_impugna(u); _trovata(u, q, false, 1, to, ev)


func _trovata(u: UnitaCarte, q: int, vecchia: bool, n: int, to: Vector2i, ev: Array[Dictionary]) -> void: ev.append({type = "found_item", unit = u.id, cosa = "arma", quale = q, vecchia = vecchia, quanti = n, to = to, seen_by = [0]})
func _ricarica_trovata(u: UnitaCarte) -> void: if not fianco[u.id].is_empty(): fianco[u.id].colpi += colpi[u.id]; colpi[u.id] = 0


# --- in mano: la pistola, che non finisce mai, o l'arma trovata. I numeri sono quelli di Unit.armamento, cioe del roster

func _impugna(u: UnitaCarte) -> void: u.armamento = Arsenale.nome_roster(fianco[u.id].quale) if seconda.get(u.id, false) and not fianco[u.id].is_empty() else pistole[u.id]
func ha_colpi(_u: UnitaCarte) -> bool: return true
func carica(u: Unit) -> int: return fianco[u.id].colpi if not in_uso(u).is_empty() else 99
func senza_seconda(u: UnitaCarte) -> String: return "%s, senza fine" % Armeria.ARMI[pistole[u.id]].nome.capitalize()
func puo_cambiare(u: UnitaCarte) -> bool: return super(u) and (seconda[u.id] or fianco[u.id].colpi > 0)


func _cambia(u: UnitaCarte) -> Array[Dictionary]:
	var ev := super(u)
	if not ev.is_empty(): _impugna(u)
	return ev


## Scarica: torna alla pistola e tiene l'arma, in attesa di altri colpi.
func _consuma(u: Unit, ev: Array[Dictionary]) -> void:
	if in_uso(u).is_empty(): return
	fianco[u.id].colpi -= 1
	if fianco[u.id].colpi < 1: seconda[u.id] = false; _impugna(u as UnitaCarte); ev.append({type = "spenta", unit = u.id, quale = fianco[u.id].quale, resta = true, seen_by = [0]})


# --- giubbotti

func _corazza(u: UnitaCarte, to: Vector2i, ev: Array[Dictionary]) -> void:
	var q: int = Ondate.Giubbotto.PESANTE if pulite + 1 >= Ondate.PESANTE_DA and _rng.randi_range(0, 1) == 1 else Ondate.Giubbotto.LEGGERO
	if u.scudo >= Ondate.GIUBBOTTI[q].punti: _prende(u, "benda", 1, to, ev); return   # il suo e meglio
	giubbotti[u.id] = q; u.scudo = Ondate.GIUBBOTTI[q].punti; ev.append({type = "found_item", unit = u.id, cosa = "giubbotto", quale = q, quanti = 1, to = to, seen_by = [0]})


func meno_passo(u: UnitaCarte) -> int: return super(u) + (Ondate.GIUBBOTTI[giubbotti[u.id]].passo if u.scudo > 0 and giubbotti.get(u.id, 0) > 0 else 0)


func _para(x: UnitaCarte, parte: int, ev: Array[Dictionary]) -> Dictionary:
	if parte != Ferite.Parte.BUSTO or x.scudo < 1 or giubbotti.get(x.id, 0) < 1: return super(x, parte, ev)
	var e := {type = "para", unit = x.id, parte = parte, rotto = false, giubbotto = true, seen_by = [0]}; ev.append(e); return e


# --- gadget

func _da_gadget(u: UnitaCarte, to: Vector2i, ev: Array[Dictionary]) -> void:
	var nuovo := gadget[u.id].size() < Ondate.GADGET_MASSIMI; var carta := u.mano.size() < Carte.MANO_MASSIMA
	if not nuovo and not carta: _prende(u, "benda", 1, to, ev); return
	if carta and (not nuovo or _rng.randi_range(0, 1) == 1):
		var utili := Ondate.CARTE_UTILI.filter(func(k: int) -> bool: return Scorte.ci_sta(u, k)); var id: int = utili[_rng.randi_range(0, utili.size() - 1)]; u.mano.append(id); ev.append({type = "drew", team = 0, unit = u.id, id = id, seen_by = [0]}); return
	var q := _rng.randi_range(0, Ondate.GADGET.size() - 1); gadget[u.id].append(q)
	ev.append({type = "found_item", unit = u.id, cosa = "gadget", quale = q, quanti = 1, to = to, seen_by = [0]})


func _applica(a: Dictionary) -> Array[Dictionary]:
	if is_over: return []
	if a.get("type") == "gadget": return _usa(get_unit(a.get("unit")) as UnitaCarte, a.get("quale"), a.get("to"))
	return super(a)


func puo_chiudere() -> bool: return fase == Fase.PAUSA and current_team == 0 and not is_over and riposo > 1


## Dove puo usarlo, adesso.
func usabili(u: UnitaCarte, q: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if u == null or u.team != 0 or not u.is_alive() or current_team != 0 or q not in gadget[u.id]: return out
	if q == Ondate.Gadget.ADRENALINA: out.append(u.cell); return out
	if u.ap < 1: return out
	for y in board.size.y: for x in board.size.x:
		var c := Vector2i(x, y); var d := (c - u.cell).length_squared()
		if c == u.cell or not board.is_walkable(c) or _is_occupied(c) or sveglie.has(c) or torrette.has(c): continue
		var arriva := d <= 2 and _accanto(u.cell, c) and _non_chiude(c) if q == Ondate.Gadget.TORRETTA else d <= Carte.LANCIO ** 2 and _libera_linea(u.cell, c)
		if arriva: out.append(c)
	return out


func _usa(u: UnitaCarte, q: Variant, to: Variant) -> Array[Dictionary]:
	if not q is int or u == null: return []
	var dove: Variant = u.cell if q == Ondate.Gadget.ADRENALINA else to
	if not dove is Vector2i or dove not in usabili(u, q): return []
	gadget[u.id].erase(q); var ev: Array[Dictionary] = [{type = "gadget", unit = u.id, quale = q, to = dove, seen_by = [0, 1]}]
	match q:
		Ondate.Gadget.ADRENALINA: u.ap += 1
		Ondate.Gadget.SVEGLIA: u.ap -= 1; sveglie[dove] = Ondate.SVEGLIA_TURNI; _gira(u, dove)
		Ondate.Gadget.TORRETTA: u.ap -= 1; torrette[dove] = Ondate.TORRETTA_COLPI; board.add_crate(dove); _gira(u, dove)
	return ev


## La sveglia che un morto sente da li. NESSUNA = niente.
func sveglia_per(z: UnitaZombie) -> Vector2i:
	var meglio := NESSUNA
	for c in sveglie: if (c - z.cell).length_squared() <= Ondate.SVEGLIA_SENTE ** 2 and (meglio == NESSUNA or (c - z.cell).length_squared() < (meglio - z.cell).length_squared()): meglio = c
	return meglio


## Finche c'e, ingombra come una cassa.
func _via_torretta(c: Vector2i, ev: Array[Dictionary]) -> void: torrette.erase(c); (board as TavolaCarte)._crates.erase(c); ev.append({type = "turret_out", to = c, seen_by = [0, 1]})


## Spara quando tocca ai morti, al piu vicino che ha in linea.
func _sparano_le_torrette(ev: Array[Dictionary]) -> void:
	for c: Vector2i in torrette.keys():
		for i in Ondate.TORRETTA_RAFFICA:
			var t: UnitaZombie = null
			for z: UnitaZombie in living(1): if (z.cell - c).length_squared() <= Ondate.TORRETTA_GITTATA ** 2 and _libera_linea(c, z.cell) and (t == null or (z.cell - c).length_squared() < (t.cell - c).length_squared()): t = z
			if t == null: break
			torrette[c] -= 1; var hit := _rng.randi_range(1, 100) <= clampi(Tiro.al_volo(board, c, t.cell, Ondate.TORRETTA_MIRA, Ondate.TORRETTA_GITTATA) - _malus(t), Tiro.MINIMO, Tiro.MASSIMO); var d := t.subisci(Ondate.TORRETTA_DANNO) if hit else {vita = 0, scudo = 0}
			ev.append({type = "turret", to = c, target = t.id, hit = hit, damage = d.vita, colpi = torrette[c], seen_by = [0, 1]})
			if not t.is_alive(): _muoiono([t], ev)
			if torrette[c] < 1: break
		if torrette.get(c, 1) < 1: _via_torretta(c, ev)
