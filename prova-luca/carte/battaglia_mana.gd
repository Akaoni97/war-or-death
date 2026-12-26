class_name BattagliaMana
extends BattagliaScossa
## IL MANA DI SQUADRA (Luca, 25/12/2026): BattagliaScossa piu un potere per ruolo. Numeri in Mana.
##
## Azioni nuove:
##   {type = "potere", unit, to}      il potere del suo ruolo: 1 azione, il suo mana, una carica. `to` non serve a Cura e Sparisci
##   {type = "scarta", unit, card}    butta una carta della mano: gratis, da mana
##   {type = "bite_cane", unit}       solo gli zombie, sul cane robot
## Eventi nuovi:
##   potere {unit, quale, to, chi}    mana {quanto, piu, perche}    found_item con cosa = "carica": quale
##   (in potere: danni = {id: [vita, scudo]}, voli = [{target, from, to, urto}])    riappare {unit, perche}
##   cane_va {passi}   cane_morde {unit, to, target, damage}   cane_ferito {unit, to, vita}   cane_via {to, rotto}

var mana := Mana.INIZIO
var cariche: Dictionary[int, int] = {}      # soldato -> quante ne ha
var sparita: Dictionary[int, int] = {}      # chi e sparito -> inizi di turno prima di tornare
var cane := {}                              # {cell, vita, dura, di}. Vuoto = non c'e


func _init(b: TavolaCarte, us: Array[Unit], sd: int, casse_mappa: Array, altri_posti: Dictionary) -> void:
	for u in us: if u.team == 0: cariche[u.id] = _piene(u)
	super(b, us, sd, casse_mappa, altri_posti)


static func crea(m: Mappa, tavola: TavolaCarte, sd: int, ruoli: Array) -> BattagliaMana:
	var b := BattagliaMana.new(tavola, squadra(m, tavola, ruoli), sd, m.casse_carte, (m as MappaSupermercatoZombie).dove_si_fruga() if m is MappaSupermercatoZombie else Bottino.dove(m))
	Porte.abita(b, sd); return b


## Chi aspetta dietro una porta chiusa non fa parte dell'orda.
func rimasti() -> int: return super() - living(1).size() + svegli()


static func _piene(u: Unit) -> int: return Mana.ELENCO[Mana.di(u.role)].cariche if Mana.di(u.role) >= 0 else 0
static func massime(u: Unit) -> int: return Mana.ELENCO[Mana.di(u.role)].massimo if Mana.di(u.role) >= 0 else 0
func _c_e_il_cane(c: Vector2i) -> bool: return not cane.is_empty() and cane.cell == c


# --- la barra

func _da_mana(n: int, perche: String, ev: Array[Dictionary]) -> void:
	var era := mana; mana = mini(Mana.MASSIMO, mana + n)
	if mana != era: ev.append({type = "mana", quanto = mana, piu = mana - era, perche = perche, seen_by = [0]})


func puo_scartare(u: UnitaCarte) -> bool: return u != null and u.team == 0 and u.is_alive() and current_team == 0 and not is_over and not u.mano.is_empty() and mana < Mana.MASSIMO


func _scarta(u: UnitaCarte, i: Variant) -> Array[Dictionary]:
	if not puo_scartare(u) or not i is int or i < 0 or i >= u.mano.size(): return []
	var id: int = u.mano[i]; u.mano.remove_at(i); scarti[0].append(id); var ev: Array[Dictionary] = []; _da_mana(Mana.SCARTO, "scarto", ev); ev[0].unit = u.id; return ev


# --- i poteri

## Perche adesso non puo: "" = puo, se c'e un bersaglio.
func manca(u: UnitaCarte) -> String:
	var q := Mana.di(u.role) if u != null else -1
	if q < 0 or u.team != 0 or not u.is_alive() or current_team != 0 or is_over: return "adesso no"
	if cariche[u.id] < 1: return "cariche finite: si trovano nei rifornimenti"
	if q == Mana.Potere.C4 and cariche_di(u) >= Cariche.MASSIMO: return "ne porta già %d" % Cariche.MASSIMO
	if mana < Mana.ELENCO[q].mana: return "mancano %d di mana" % (Mana.ELENCO[q].mana - mana)
	return "serve un'azione" if u.ap < 1 else ""


## Dove o su chi puo usarlo, adesso.
func bersagli_potere(u: UnitaCarte) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if u == null or manca(u) != "": return out
	match Mana.di(u.role):
		Mana.Potere.GRANATA, Mana.Potere.LANCIA:
			var g := Carte.LANCIO if Mana.di(u.role) == Mana.Potere.GRANATA else Mana.LANCIA_GITTATA
			for c in Carte.area(u.cell, g, board): if (c - u.cell).length_squared() <= g * g and board.has_line_of_sight(u.cell, c): out.append(c)
		Mana.Potere.TORRETTA: for c in Carte.area(u.cell, 1, board): if _libera_per_posare(u, c) and _non_chiude(c): out.append(c)
		Mana.Potere.CANE: if cane.is_empty(): for c in Carte.area(u.cell, 1, board): if _libera_per_posare(u, c): out.append(c)
		Mana.Potere.CURA: if curati(u).any(func(x: UnitaCarte) -> bool: return x.hp < x.max_hp): out.append(u.cell)
		Mana.Potere.SPALLATA: for c in Carte.area(u.cell, 1, board): if c != u.cell and not davanti(u, c).is_empty(): out.append(c)
		Mana.Potere.TRAPASSO: for z in visible_enemies(0): if z.cell in linea(u.cell, z.cell): out.append(z.cell)
		Mana.Potere.SPARISCI: if not u.nascosto: out.append(u.cell)
		Mana.Potere.C4: out.append(u.cell)
		Mana.Potere.ORDINE: for x in living(0): if x != u and (x.cell - u.cell).length_squared() <= Mana.ORDINE_ENTRO ** 2: out.append(x.cell)
		Mana.Potere.RICHIAMO:
			for c in Carte.area(u.cell, Carte.LANCIO, board):
				if c != u.cell and (c - u.cell).length_squared() <= Carte.LANCIO ** 2 and board.is_walkable(c) and not _is_occupied(c) and not sveglie.has(c) and _libera_linea(u.cell, c): out.append(c)
	return out


func _libera_per_posare(u: UnitaCarte, c: Vector2i) -> bool: return c != u.cell and board.is_walkable(c) and not _is_occupied(c) and not sveglie.has(c) and _accanto(u.cell, c)
func curati(u: UnitaCarte) -> Array[Unit]: return living(0).filter(func(x: Unit) -> bool: return maxi(absi(x.cell.x - u.cell.x), absi(x.cell.y - u.cell.y)) <= Mana.CURA_ENTRO)


## Il fronte della spallata: la casella scelta e le due ai lati, senza muri in mezzo.
func fronte(da: Vector2i, a: Vector2i) -> Array[Vector2i]:
	var giro: Array[Vector2i] = [Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1), Vector2i(-1, 1), Vector2i(-1, 0), Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1)]
	var i := giro.find(a - da); var out: Array[Vector2i] = []
	if i >= 0: for k in [0, 1, 7]: var c := da + giro[(i + k) % 8]; if _accanto(da, c): out.append(c)
	return out


func davanti(u: UnitaCarte, a: Vector2i) -> Array[Unit]: var f := fronte(u.cell, a); return living(1).filter(func(z: Unit) -> bool: return z.cell in f)


## Le caselle attraversate, da chi spara verso `a` e oltre, fino al primo muro.
func linea(da: Vector2i, a: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []; var d := a - da; var n := maxi(absi(d.x), absi(d.y))
	if n < 1: return out
	for k in range(1, Mana.TRAPASSO_GITTATA + 1):
		var c := da + Vector2i(roundi(float(d.x * k) / n), roundi(float(d.y * k) / n))
		if (c - da).length_squared() > Mana.TRAPASSO_GITTATA ** 2 or not board.in_bounds(c) or not board.has_line_of_sight(da, c): break
		out.append(c)
	return out


func _applica(a: Dictionary) -> Array[Dictionary]:
	if is_over: return []
	match a.get("type"):
		"potere": return _potere(_ready_unit(a.get("unit")) as UnitaCarte, a.get("to"))
		"scarta": return _scarta(get_unit(a.get("unit")) as UnitaCarte if a.get("unit") is int else null, a.get("card"))
		"bite_cane": return _azzanna_il_cane(_ready_unit(a.get("unit")) as UnitaZombie)
	var ev := super(a)
	if a.get("type") in ["shoot", "knife", "suppress", "barrel"] and not ev.is_empty(): _ricompare(get_unit(a.unit) as UnitaCarte, "attacco", ev)
	return ev


func _potere(u: UnitaCarte, to: Variant) -> Array[Dictionary]:
	if u == null: return []
	var q := Mana.di(u.role)
	if q in Mana.SUBITO: to = u.cell
	if not to is Vector2i or to not in bersagli_potere(u): return []
	var chi: Array = []
	match q:
		Mana.Potere.CURA: chi = curati(u).map(func(x: Unit) -> int: return x.id)
		Mana.Potere.SPALLATA: chi = davanti(u, to).map(func(x: Unit) -> int: return x.id)
		Mana.Potere.ORDINE: for x in living(0): if x.cell == to: chi = [x.id]
		Mana.Potere.TRAPASSO: for c in linea(u.cell, to): for z in living(1): if z.cell == c: chi.append(z.id)
	u.ap -= 1; mana -= Mana.ELENCO[q].mana; cariche[u.id] -= 1; _gira(u, to)
	var ev: Array[Dictionary] = [{type = "potere", unit = u.id, quale = q, to = to, chi = chi, danni = {}, voli = [], seen_by = [0, 1]}]
	match q:
		Mana.Potere.GRANATA, Mana.Potere.LANCIA: _vetri(u, to, ev, 1); ev.append({type = "boom", to = to, seen_by = [0, 1]}); ev.append_array(_esplode(to))
		Mana.Potere.TORRETTA: torrette[to] = Ondate.TORRETTA_COLPI; board.add_crate(to)
		Mana.Potere.CANE: cane = {cell = to, vita = Mana.CANE_VITA, dura = Mana.CANE_ROUND, di = u.id}
		Mana.Potere.CURA:
			for id: int in chi:
				var x := units[id] as UnitaCarte; var n := mini(Mana.CURA_VITA, x.max_hp - x.hp)
				if n > 0: x.hp += n; ev.append({type = "heal", unit = id, amount = n, seen_by = [0]})
		Mana.Potere.SPALLATA: _spalla(u, to, chi, ev)
		Mana.Potere.TRAPASSO:
			var fila := linea(u.cell, to); _vetri(u, fila[-1], ev, 1); _baccano(Allarme.SPARO, ev); _richiama_a(u.cell, Zombie.SENTE_SPARO)
			for id: int in chi: _botta(units[id], Mana.TRAPASSO_DANNO, ev[0])
			_caduti(ev[0], ev)
		Mana.Potere.SPARISCI: u.nascosto = true; sparita[u.id] = Mana.SPARITA; u.guardia = false
		Mana.Potere.ORDINE: var x := units[chi[0]] as UnitaCarte; x.ap += 1; x.has_shot = false; x.accoltellato = false
		Mana.Potere.C4: c4[u.id] = cariche_di(u) + 1
		Mana.Potere.RICHIAMO: sveglie[to] = Ondate.SVEGLIA_TURNI
	if u.is_alive() and q not in [Mana.Potere.SPARISCI, Mana.Potere.CURA, Mana.Potere.C4]: _ricompare(u, "attacco", ev)
	if not is_over: ev.append_array(_refresh_sight())
	return ev


## Il danno sta dentro l'evento del potere: si vede tutto insieme.
func _botta(x: UnitaCarte, danno: int, e: Dictionary) -> void: var d := x.subisci(danno); e.danni[x.id] = [d.vita, d.scudo]
func _caduti(e: Dictionary, ev: Array[Dictionary]) -> void: _muoiono(e.danni.keys().filter(func(id: int) -> bool: return not units[id].is_alive()).map(func(id: int) -> Unit: return units[id]), ev)


func _richiama_a(c: Vector2i, raggio: int) -> void:
	ultimo_rumore = c
	for z: UnitaZombie in living(1): if (z.cell - c).length_squared() <= raggio * raggio: z.meta = c


## Volano tutti nella stessa direzione. I boss restano dove sono, ma la botta la sentono. Chi sbatte si fa piu male.
func _spalla(u: UnitaCarte, to: Vector2i, chi: Array, ev: Array[Dictionary]) -> void:
	var dir := to - u.cell
	for id: int in chi:
		var z := units[id] as UnitaZombie; var da := z.cell; var a := da; var urto := false
		if not z.boss():
			for i in Mana.SPALLATA_LANCIO:
				var n := a + dir
				if not board.is_walkable(n) or _is_occupied(n) or not _accanto(a, n): urto = true; break
				a = n
		z.cell = a; z.soppresso = true; ev[0].voli.append({target = id, from = da, to = a, urto = urto}); _botta(z, Mana.SPALLATA_DANNO + (Mana.SPALLATA_URTO if urto else 0), ev[0])
	_caduti(ev[0], ev)
	for v: Dictionary in ev[0].voli: if v.from != v.to and units[v.target].is_alive() and not is_over: _passo(units[v.target] as UnitaCarte, v.from, ev)
	_baccano(1, ev)


# --- sparire

func _sfugge(t: int, e: Unit) -> bool: return super(t, e) or (t == 1 and (e as UnitaCarte).nascosto)
func _coperta(x: Unit) -> bool: return (x as UnitaCarte).nascosto
func vede(unit: Unit, c: Vector2i) -> bool: return super(unit, c) and (unit.team == 0 or not living(0).any(func(x: Unit) -> bool: return x.cell == c and _coperta(x)))
func mordibili(z: UnitaZombie) -> Array[Unit]: return super(z).filter(func(x: Unit) -> bool: return not _coperta(x))
func vomitabili(z: UnitaZombie) -> Array[Unit]: return super(z).filter(func(x: Unit) -> bool: return not _coperta(x))
func agganciabili(z: UnitaZombie) -> Array[Unit]: return super(z).filter(func(x: Unit) -> bool: return not _coperta(x))
func addosso(z: UnitaZombie) -> Array[Unit]: return super(z).filter(func(x: Unit) -> bool: return not _coperta(x))


func _il_piu_vicino(c: Vector2i) -> Vector2i:
	var meglio := NESSUNA; var meno := 1 << 30
	for u in living(0): var d := (u.cell - c).length_squared(); if d < meno and not _coperta(u): meno = d; meglio = u.cell
	return meglio


func _ricompare(u: UnitaCarte, perche: String, ev: Array[Dictionary]) -> void:
	if u == null or not u.nascosto: return
	u.nascosto = false; sparita.erase(u.id); ev.append({type = "riappare", unit = u.id, perche = perche, seen_by = [0, 1]})


# --- il cane robot: ingombra come un soldato, i morti lo mordono solo se non hanno altro

func _is_occupied(c: Vector2i) -> bool: return _c_e_il_cane(c) or super(c)
func _ingombra(c: Vector2i) -> bool: return _c_e_il_cane(c)
func _urtato(c: Vector2i, _da: Unit, ev: Array[Dictionary]) -> void: if _c_e_il_cane(c): _ferisce_il_cane(Urto.CONTRO, NONE, ev)
func _urta(c: Vector2i, z: UnitaZombie, ev: Array[Dictionary]) -> void: if _c_e_il_cane(c): _ferisce_il_cane(Bestiario.TRAVOLTO, z.id, ev)   # il carrello del Carrellista


## Per i morti ingombra anche chi non vedono: gli girano intorno senza sapere perche.
func reachable(unit: Unit) -> Dictionary[Vector2i, Vector2i]:
	var pieni: Array[Vector2i] = []
	if not cane.is_empty(): pieni.append(cane.cell)
	if unit.team == 1: for x in living(0): if _coperta(x): pieni.append(x.cell)
	pieni = pieni.filter(func(c: Vector2i) -> bool: return not board.is_crate(c))
	for c in pieni: board._crates[c] = true
	var out := super(unit)
	for c in pieni: board._crates.erase(c)
	return out


func cane_mordibile(z: UnitaZombie) -> bool: return not cane.is_empty() and _puo(z) and not z.accoltellato and Zombie.TIPI[z.tipo].morso > 0 and _accanto(z.cell, cane.cell)


func _azzanna_il_cane(z: UnitaZombie) -> Array[Dictionary]:
	if z == null or not cane_mordibile(z): return []
	z.ap -= 1; z.accoltellato = true; _gira(z, cane.cell); var ev: Array[Dictionary] = []; _ferisce_il_cane(Zombie.TIPI[z.tipo].morso, z.id, ev); return ev


func _ferisce_il_cane(danno: int, da: int, ev: Array[Dictionary]) -> void:
	cane.vita -= danno; ev.append({type = "cane_ferito", unit = da, to = cane.cell, vita = maxi(0, cane.vita), damage = danno, seen_by = [0, 1]})
	if cane.vita < 1: ev.append({type = "cane_via", to = cane.cell, rotto = true, seen_by = [0, 1]}); cane = {}


## Il morto che raggiunge con meno passi. Poi morde, e gli resta addosso.
func _cane_agisce(ev: Array[Dictionary]) -> void:
	if cane.is_empty(): return
	var chiuse: Dictionary[Vector2i, bool] = {}; for x in units: if x.is_alive(): chiuse[x.cell] = true
	var da: Vector2i = cane.cell; var strade := board.reachable(da, Mana.CANE_PASSO, chiuse); var preda: UnitaZombie = null; var dove := da; var meno := 99
	for z: UnitaZombie in living(1):
		for c: Vector2i in strade:
			if not _accanto(c, z.cell) or sveglie.has(c): continue
			var n := Board.path_to(c, strade).size()
			if n < meno or (n == meno and z.hp < preda.hp): meno = n; preda = z; dove = c
	if preda != null:
		if dove != da: cane.cell = dove; ev.append({type = "cane_va", passi = Board.path_to(dove, strade), seen_by = [0, 1]})
		var d := preda.subisci(Mana.CANE_MORSO); ev.append({type = "cane_morde", unit = cane.di, to = dove, target = preda.id, damage = d.vita, seen_by = [0, 1]})
		if not preda.is_alive(): _muoiono([preda], ev)
	cane.dura -= 1
	if cane.dura < 1: ev.append({type = "cane_via", to = cane.cell, rotto = false, seen_by = [0, 1]}); cane = {}


func _esplode(centro: Vector2i) -> Array[Dictionary]:
	var ev := super(centro)
	if not cane.is_empty() and cane.cell in area_granata(centro): _ferisce_il_cane(Carte.GRANATA_DANNO, -1, ev)
	return ev


# --- turno

func _end_turn() -> Array[Dictionary]:
	var ev: Array[Dictionary] = []
	if current_team == 0: _cane_agisce(ev)
	ev.append_array(super())
	if is_over or current_team != 0: return ev
	_da_mana(Mana.A_ROUND, "round", ev)
	for id: int in sparita.keys():
		sparita[id] -= 1
		if sparita[id] < 1: _ricompare(units[id] as UnitaCarte, "turno", ev)
	ev.append_array(_refresh_sight()); return ev


func _cade(x: UnitaCarte) -> void: x.nascosto = false; sparita.erase(x.id); super(x)


# --- ricariche

## Prima a chi la trova, se gliene mancano; poi a chi ne ha meno. Falso = erano tutti pieni.
func _ricarica(u: UnitaCarte, n: int, to: Vector2i, ev: Array[Dictionary]) -> bool:
	var date := 0
	for i in n:
		var x := u if cariche[u.id] < massime(u) else null
		if x == null: for y in living(0): if cariche[y.id] < massime(y) and (x == null or cariche[y.id] < cariche[x.id]): x = y as UnitaCarte
		if x == null: break
		_una_carica(x, to, ev); date += 1
	return date > 0


func _una_carica(x: UnitaCarte, to: Vector2i, ev: Array[Dictionary]) -> void: cariche[x.id] += 1; ev.append({type = "found_item", unit = x.id, cosa = "carica", quale = Mana.di(x.role), quanti = 1, to = to, seen_by = [0]})


func _trova(u: UnitaCarte, posto_: String, to: Vector2i, ev: Array[Dictionary]) -> void:
	if posto_ == Ondate.CASSA:
		super(u, posto_, to, ev)
		_a_ognuno(u, ev, func(x: UnitaCarte, suoi: Array[Dictionary]) -> void: for i in Mana.NEI_RIFORNIMENTI: if cariche[x.id] < massime(x): _una_carica(x, to, suoi))
		return
	if posto_ not in Bottino.SICURI and _rng.randi_range(1, 100) <= Mana.TROVA and _ricarica(u, 1, to, ev): return
	super(u, posto_, to, ev)
	if posto_ == Bottino.MILITARE: _ricarica(u, Mana.NELLE_MILITARI, to, ev)
