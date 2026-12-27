class_name BattagliaRazze
extends BattagliaOrda
## BattagliaOrda piu le tre razze chieste da Nicholas (25/12/2026): Carrellista, Finto morto, Bruciato. Numeri in Bestiario, vita e passo in Zombie.TIPI.
##
## Azioni nuove:
##   {type = "aim", unit, dir}      il carrellista prende la mira da quella parte. Finisce il suo turno: parte al prossimo
##   {type = "charge", unit}        parte di corsa, dritto
##   {type = "finish", unit, to}    solo i soldati, 1 azione: una coltellata al cadavere, per essere sicuri. Non fa rumore
## Eventi nuovi:
##   lines_up {unit, dir, cells}    charge {unit, from, dir, cells}, poi uno step (corsa = true) per casella
##   run_over {unit, target, from, to, damage, absorbed, muro}    crash {unit, to, dir, contro}: "muro", "vetro", "assi", "corpo", "filo"
##   grab {unit, da, target, to, corpo, damage, absorbed, parte, para}: da = il cadavere che era, unit = chi si e alzato
##   finish {unit, to, corpo, finto}    gets_up {unit, da, to}    trail {unit, to}: quella casella adesso brucia

var certi: Dictionary[int, bool] = {}       # cadaveri controllati col coltello: quelli non si alzano piu


static func crea(m: Mappa, tavola: TavolaCarte, sd: int, ruoli: Array) -> BattagliaRazze:
	var b := BattagliaZombie.crea(m, tavola, 0, ruoli); var us: Array[Unit] = []
	for u: UnitaCarte in b.units.slice(0, IN_SQUADRA): var n := UnitaCarte.new(u.id, 0, u.role, u.cell); n.verso = u.verso; us.append(n)
	return BattagliaRazze.new(tavola, us, sd, m.casse_carte, Zombie.DOVE.get(m.nome, {}))


func _applica(a: Dictionary) -> Array[Dictionary]:
	if is_over: return []
	match a.get("type"):
		"aim": return _punta(_ready_unit(a.get("unit")) as UnitaZombie, a.get("dir"))
		"charge": return _parte(_ready_unit(a.get("unit")) as UnitaZombie)
		"finish": return _finisce(_ready_unit(a.get("unit")) as UnitaCarte, a.get("to"))
		"move": return _si_muove(a)
	return super(a)


static func razza(u: Unit, quale: Zombie.Tipo) -> bool: var z := u as UnitaZombie; return z != null and z.era < 0 and z.tipo == quale


func _chi_sta(c: Vector2i) -> UnitaCarte:
	for u in units: if u.is_alive() and u.cell == c: return u as UnitaCarte
	return null


## Quella casella, o la piu vicina dove c'e posto.
func _posto_vicino(c: Vector2i) -> Vector2i:
	if not _is_occupied(c): return c
	for q: Vector2i in Cpu.distances(board, [c] as Array[Vector2i]): if not _is_occupied(q): return q
	return NESSUNA


# --- il carrellista

## Mentre si mette in posizione non perde d'occhio chi ha visto: arrivato, si gira verso di lui.
func _si_muove(a: Dictionary) -> Array[Dictionary]:
	var z := get_unit(a.unit) as UnitaZombie if a.get("unit") is int else null; var preda := vede_chi(z) if razza(z, Zombie.Tipo.CARRELLISTA) else null; var ev := super._applica(a)
	if preda != null and z.is_alive() and board.si_distingue(z.cell, preda.cell) and board.has_line_of_sight(z.cell, preda.cell): _gira(z, preda.cell)
	return ev


## Cosa lo ferma passando da una casella a quella accanto. "" = niente.
func _contro(a: Vector2i, b: Vector2i) -> String:
	if not _tav().barricata(a, b).is_empty(): return "assi"
	if _tz() != null and _tz().finestra(a, b) >= 0: return "muro" if Finestre.aperta(_tz().finestra(a, b)) else "vetro"
	return "muro" if board.has_wall(a, b) or not board.is_walkable(b) or board.quota(a) != board.quota(b) else ""


## Le caselle che farebbe di corsa da li, fino al primo ostacolo. Chi ci sta in mezzo non conta: lo travolge.
func rincorsa(da: Vector2i, dir: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []; var c := da
	while out.size() < Bestiario.RINCORSA and _contro(c, c + dir) == "": c += dir; out.append(c)
	return out


## La corsia di chi ha gia preso la mira. Vuota se non sta per partire.
func corsia_di(z: UnitaZombie) -> Array[Vector2i]: return rincorsa(z.cell, z.carica) if z.is_alive() and z.carica != Vector2i.ZERO else [] as Array[Vector2i]


## Il primo soldato che prenderebbe partendo da li, se lo ha visto e c'e spazio per la rincorsa. Gli altri morti in mezzo non gli importano, a meno che siano grossi.
func in_fila(z: UnitaZombie, da: Vector2i, dir: Vector2i, preda: Unit = null) -> Unit:
	var passi := 0
	for c in rincorsa(da, dir):
		passi += 1; var x := _chi_sta(c)
		if x == null or x == z or (x.team == 0 and x != preda and not vede(z, c)): continue
		if x.team == 0: return x if passi >= Bestiario.RINCORSA_MINIMA else null
		if _grosso(x): return null
	return null


## I grossi non si spostano: fermano il carrello.
static func _grosso(x: UnitaCarte) -> bool: return x is UnitaZombie and ((x as UnitaZombie).boss() or razza(x, Zombie.Tipo.BESTIONE))


## Da che parte puo prendere la mira adesso: direzione -> chi c'e in fondo.
func allineati(z: UnitaZombie) -> Dictionary[Vector2i, Unit]:
	var out: Dictionary[Vector2i, Unit] = {}
	if z == null or not _puo(z) or not razza(z, Zombie.Tipo.CARRELLISTA) or z.carica != Vector2i.ZERO: return out
	for d in Board.DIRS: var x := in_fila(z, z.cell, d); if x != null: out[d] = x
	return out


func _punta(z: UnitaZombie, dir: Variant) -> Array[Dictionary]:
	if z == null or not dir is Vector2i or not allineati(z).has(dir): return []
	z.ap = 0; z.carica = dir; _gira(z, z.cell + dir)
	var ev: Array[Dictionary] = [{type = "lines_up", unit = z.id, dir = dir, cells = corsia_di(z), seen_by = _chi_vede(z)}]
	ev.append_array(_refresh_sight()); return ev


## Dritto, a testa bassa: chi e in mezzo vola via, vivi e morti. Si ferma contro qualcosa, su un filo, o a fine rincorsa.
func _parte(z: UnitaZombie) -> Array[Dictionary]:
	if z == null or not razza(z, Zombie.Tipo.CARRELLISTA) or z.carica == Vector2i.ZERO: return []
	var dir := z.carica; var ev: Array[Dictionary] = [{type = "charge", unit = z.id, from = z.cell, dir = dir, cells = corsia_di(z), seen_by = _chi_vede(z)}]
	z.carica = Vector2i.ZERO; z.ap = 0; z.accoltellato = true; z.attorno = false; _gira(z, z.cell + dir); var presi: Array[UnitaCarte] = []
	for i in Bestiario.RINCORSA:
		var c := z.cell + dir; var contro := _contro(z.cell, c); var x := _chi_sta(c) if contro == "" else null
		if x != null: _travolge(z, x, dir, ev); presi.append(x)
		if is_over: return ev
		if contro == "" and _is_occupied(c): contro = "corpo"; _urta(c, z, ev)
		if contro != "": _sbatte(z, dir, contro, ev); break
		var from := z.cell; var visto := _visible[0].has(z.id); z.cell = c; var vista := _refresh_sight()
		ev.append({type = "step", unit = z.id, from = from, to = c, corsa = true, seen_by = [1, 0] if visto and _visible[0].has(z.id) else [1]}); ev.append_array(vista)
		if _passo(z, from, ev): continue
		if z.is_alive() and not is_over: _sbatte(z, dir, "filo", ev)
		break
	if is_over: return ev
	for x in presi: if x.team == 0 and x.is_alive(): _gira(x, z.cell)   # chi se l'e visto passare addosso lo segue con gli occhi
	ev.append_array(_refresh_sight()); return ev


## Di lato se c'e posto, se no resta li e l'osso si rompe.
func _travolge(z: UnitaZombie, x: UnitaCarte, dir: Vector2i, ev: Array[Dictionary]) -> void:
	var da := x.cell; var a := da; var lato := Vector2i(dir.y, dir.x) * (1 if _rng.randi_range(0, 1) == 0 else -1)
	if not _grosso(x):
		for d: Vector2i in [lato, -lato, lato + dir, dir - lato]:
			if a == da and da + d != z.cell and board.is_walkable(da + d) and not _is_occupied(da + d) and _accanto(da, da + d): a = da + d
	var d := x.subisci(Bestiario.TRAVOLTO); x.guardia = false; x.cell = a
	ev.append({type = "run_over", unit = z.id, target = x.id, from = da, to = a, damage = d.vita, absorbed = d.scudo, muro = a == da, seen_by = [0, 1]})
	if not x.is_alive(): _muoiono([x], ev); return
	if a != da: _passo(x, da, ev)
	elif x.team == 0: _apre(x, Ferite.Parte.GAMBE, Ferite.Tipo.FRATTURA, ev)


## Qualcosa che ingombra e non e un'unita: il cane robot (BattagliaMana).
func _urta(_c: Vector2i, _z: UnitaZombie, _ev: Array[Dictionary]) -> void: pass


func _sbatte(z: UnitaZombie, dir: Vector2i, contro: String, ev: Array[Dictionary]) -> void:
	var oltre := z.cell + dir; z.stordito = true; ev.append({type = "crash", unit = z.id, to = z.cell, dir = dir, contro = contro, seen_by = [0, 1]})
	match contro:
		"vetro":
			_tz().finestre[_tz()._edge(z.cell, oltre)] = Finestre.Stato.SCHEGGE
			ev.append({type = "smash", unit = -1, from = z.cell, to = oltre, stato = Finestre.Stato.SCHEGGE, colpo = true, seen_by = [0, 1]})
		"assi": var bordi := _tav().barricata(z.cell, oltre); ev.append({type = "broken", to = bordi[0][0], seen_by = [0, 1]}); _tav().libera(bordi)


func _malus(t: Unit) -> int: return Bestiario.STORDITO_MIRA if t is UnitaZombie and (t as UnitaZombie).stordito else super(t)


## Lo schianto si sente come uno sparo.
func _ascoltano(ev: Array[Dictionary]) -> void:
	super(ev)
	for e in ev: if e.type == "crash" and e.contro != "filo": for z: UnitaZombie in living(1): if (z.cell - e.to).length_squared() <= Zombie.SENTE_SPARO ** 2: z.meta = e.to


# --- il finto morto

## La prima volta che cade fa finta. Lama, fuoco ed esplosioni non lasciano dubbi (UnitaZombie.finito).
func _cade(x: UnitaCarte) -> void:
	super(x); var z := x as UnitaZombie
	if z == null: return
	z.carica = Vector2i.ZERO; z.stordito = false
	if razza(z, Zombie.Tipo.FINTO) and not z.smascherato and not z.finito: z.finge = true
	elif razza(z, Zombie.Tipo.BRUCIATO): _da_fuoco(z.cell, Bestiario.BRUCIATO_A_TERRA)


## Prima si, se ne esce vivo di nuovo no.
func _sul_serio(chi: Array, si: bool) -> void:
	for x: Unit in chi:
		var z := x as UnitaZombie
		if z == null or (not si and not z.is_alive()): continue
		z.finito = si; if si: z.finge = false


func _in_zona(zona: Array[Vector2i]) -> Array: return units.filter(func(x: Unit) -> bool: return x.cell in zona)


func _esplode(centro: Vector2i) -> Array[Dictionary]:
	var chi := _in_zona(area_granata(centro)); _sul_serio(chi, true); var ev := super(centro); _sul_serio(chi, false); return ev


func _fa_bum(z: UnitaZombie, ev: Array[Dictionary]) -> void: var chi := _in_zona(area_granata(z.cell)); _sul_serio(chi, true); super(z, ev); _sul_serio(chi, false)


func _coltellata(u: UnitaCarte, id: Variant) -> Array[Dictionary]:
	var chi := [get_unit(id)] if id is int and get_unit(id) != null and get_unit(id).is_alive() else []
	_sul_serio(chi, true); var ev := super(u, id); _sul_serio(chi, false); return ev


## Si toglie dal mucchio dei cadaveri e torna in gioco, a faccia scoperta. Per questo turno non fa altro.
func _si_alza(z: UnitaZombie, c: Vector2i) -> UnitaZombie:
	_togli_corpo(z); z.finge = false; var n := _nuovo(z.tipo, c); n.persona = z.persona; n.tasche = z.tasche; n.smascherato = true; n.hp = mini(n.max_hp, Bestiario.FINTO_VITA)
	n.verso = z.verso; n.meta = z.meta; n.ap = 0; n.fermo = true; return n


func _fruga(u: UnitaCarte, to: Variant) -> Array[Dictionary]:
	var z := zombie(corpi[to][-1]) if to is Vector2i and corpi.has(to) else null
	if z == null or not z.finge or u == null or to not in frugabili(u): return super(u, to)
	return _afferra(z, u, to)


## Lo prende per le gambe: un morso li, e il suo turno e finito. Gli stivali reggono.
func _afferra(z: UnitaZombie, u: UnitaCarte, to: Vector2i) -> Array[Dictionary]:
	var c := _posto_vicino(to)
	if c == NESSUNA: z.finge = false; return super._fruga(u, to)
	var n := _si_alza(z, c); n.meta = u.cell; u.ap = 0; u.guardia = false; var parte := Ferite.Parte.GAMBE; var coda: Array[Dictionary] = []; var libero := _para(u, parte, coda).is_empty()
	var d := u.subisci(maxi(0, Bestiario.FINTO_PRESA - (0 if libero else Arsenale.DIFESA)))
	var ev: Array[Dictionary] = [{type = "grab", unit = n.id, da = z.id, target = u.id, to = c, corpo = to, damage = d.vita, absorbed = d.scudo, parte = parte, para = not libero, seen_by = [0, 1]}]
	if libero: _apre(u, parte, Ferite.Tipo.MORSO, ev)
	ev.append_array(coda); _gira(n, u.cell); _gira(u, c)
	if u.is_alive(): ev.append_array(_refresh_sight())
	else: infetti[u.id] = true; _muoiono([u], ev)
	return ev


## I cadaveri che puo ancora controllare col coltello, da qui. Non dice chi finge: li offre tutti.
func finibili(u: UnitaCarte) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if u == null or not _puo(u) or u is UnitaZombie: return out
	for c in corpi: if _vicina(u.cell, c) and (c == u.cell or not _is_occupied(c)) and corpi[c].any(func(id: int) -> bool: return not certi.has(id)): out.append(c)
	return out


func _finisce(u: UnitaCarte, to: Variant) -> Array[Dictionary]:
	if u == null or not to is Vector2i or to not in finibili(u): return []
	u.ap -= Coltello.COSTO; var preso := -1
	for id: int in corpi[to]:
		certi[id] = true; var z := zombie(id)
		if z.finge: preso = id; z.finge = false; z.finito = true; z.smascherato = true; z.tasche = Bestiario.FINTO_TASCHE.duplicate()
	_gira(u, to); var ev: Array[Dictionary] = [{type = "finish", unit = u.id, to = to, corpo = preso if preso >= 0 else corpi[to][-1], finto = preso >= 0, seen_by = _chi_vede(u)}]
	ev.append_array(_refresh_sight()); return ev


## Comincia un'altra orda (BattagliaOndate): chi e rimasto li a fingere si alza, alle spalle di tutti.
func _nuova_orda(ev: Array[Dictionary]) -> void:
	for c: Vector2i in corpi.keys():
		for id: int in corpi.get(c, []).duplicate():
			var z := zombie(id); var dove := _posto_vicino(c)
			if not z.finge or living(1).size() >= Zombie.MASSIMI or dove == NESSUNA: continue
			var n := _si_alza(z, dove); ev.append({type = "gets_up", unit = n.id, da = id, to = dove, seen_by = [0, 1] if _vede(0, dove) else [1]})
	ev.append_array(_refresh_sight())


# --- il bruciato

func _da_fuoco(c: Vector2i, turni: int) -> bool:
	if _tav().acqua.has(c) or not board.is_walkable(c): return false
	_tav().fuoco[c] = maxi(_tav().fuoco.get(c, 0), turni); return true


## Ogni casella che lascia prende fuoco, e i barili accanto saltano. Le trappole che scoppiano non lasciano finti morti.
func _passo(u: UnitaCarte, from: Vector2i, ev: Array[Dictionary]) -> bool:
	var brace := razza(u, Zombie.Tipo.BRUCIATO)
	if brace and _da_fuoco(from, Bestiario.SCIA): ev.append({type = "trail", unit = u.id, to = from, seen_by = [0, 1]})
	var mina: bool = trappola_di(1 - u.team, u.cell) and trappole[u.cell].tipo == Carte.Id.CLAYMORE
	if mina: _sul_serio([u], true)
	var avanti := super(u, from, ev)
	if mina: _sul_serio([u], false)
	if not brace: return avanti
	for d in Board.DIRS: if u.is_alive() and not is_over and board.barili.has(u.cell + d) and _tav().muri_liberi(u.cell, u.cell + d): _scoppia(u.cell + d, ev)
	return avanti and u.is_alive() and not is_over


func _brucia(u: UnitaCarte, ev: Array[Dictionary]) -> void:
	if not razza(u, Zombie.Tipo.BRUCIATO): super(u, ev); if not u.is_alive(): _sul_serio([u], true)


## Chi viene morso da lui prende fuoco dove sta: se non si leva di li, brucia.
func _morde(z: UnitaZombie, id: Variant) -> Array[Dictionary]:
	var ev := super(z, id)
	if ev.is_empty() or ev[0].type != "bite" or not razza(z, Zombie.Tipo.BRUCIATO): return ev
	var t := get_unit(id)
	if t.is_alive() and _da_fuoco(t.cell, Bestiario.SCIA): ev.insert(1, {type = "trail", unit = z.id, to = t.cell, preso = t.id, seen_by = [0, 1]})
	return ev


## A inizio turno il fuoco che ha addosso se lo mangia. Il fuoco sui cadaveri scopre chi finge: non si alza piu.
func _end_turn() -> Array[Dictionary]:
	for c in corpi: if _tav().fuoco.has(c): _sul_serio(corpi[c].map(func(id: int) -> Unit: return units[id]), true)
	var ev := super()
	if is_over or current_team != 1: return ev
	var spenti := []
	for z: UnitaZombie in living(1):
		if not razza(z, Zombie.Tipo.BRUCIATO): continue
		z.hp -= Bestiario.CONSUMA; ev.append({type = "hurt", unit = z.id, damage = Bestiario.CONSUMA, absorbed = 0, causa = "brace", seen_by = _chi_vede(z)})
		if not z.is_alive(): spenti.append(z)
	_muoiono(spenti, ev); return ev
