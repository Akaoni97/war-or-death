class_name BattagliaInfezione
extends BattagliaRazze
## BattagliaRazze piu tre morti della proposta di Luca, scelti da Nicholas (25/12/2026): Ospite, Cieco, Sporoso. Numeri in Bestiario, vita e passo in Zombie.TIPI.
##
## Azione nuova:   {type = "lash", unit, target}   l'ospite senza testa frusta. Una volta per turno, come un morso
## Eventi nuovi:
##   hatch {unit, nuovo, to}     il cadavere unit si rialza subito: nuovo = chi e adesso
##   lash {unit, target, damage, absorbed, parte, para}    spores {unit, to, cells}    cough {unit, cell}

const FORTE := ["step", "suppress", "barrel", "smash", "climb", "cough"]   # quello che tradisce chi lo fa, piu spari, lanci e quasi tutti i poteri. Coltello, bende e passarsi le cose no
const ZITTI := [Mana.Potere.CURA, Mana.Potere.SPARISCI, Mana.Potere.ORDINE, Mana.Potere.C4]
const LANCI := [Carte.Id.GRANATA, Carte.Id.MOLOTOV, Carte.Id.FUMOGENO]
var spore: Dictionary[Vector2i, int] = {}      # casella -> turni di squadra che mancano
var sentiti: Dictionary[int, bool] = {}        # soldati che non sono stati fermi e zitti. Vale fino alla fine del turno dei morti
var _da_aprire: Array[UnitaZombie] = []
var _da_spargere: Array[UnitaZombie] = []


static func crea(m: Mappa, tavola: TavolaCarte, sd: int, ruoli: Array) -> BattagliaInfezione:
	var b := BattagliaZombie.crea(m, tavola, 0, ruoli); var us: Array[Unit] = []
	for u: UnitaCarte in b.units.slice(0, IN_SQUADRA): var n := UnitaCarte.new(u.id, 0, u.role, u.cell); n.verso = u.verso; us.append(n)
	return BattagliaInfezione.new(tavola, us, sd, m.casse_carte, Zombie.DOVE.get(m.nome, {}))


static func cieco(u: Unit) -> bool: return razza(u, Zombie.Tipo.CIECO)


func _applica(a: Dictionary) -> Array[Dictionary]:
	if a.get("type") == "lash": return [] if is_over else _frusta(_ready_unit(a.get("unit")) as UnitaZombie, a.get("target"))
	return super(a)


# --- come se ne vanno

## Dove c'e fuoco, o se e stato il fuoco, finisce li.
func _cade(x: UnitaCarte) -> void:
	super(x); var z := x as UnitaZombie
	if z == null or z.era >= 0: return
	z.arso = z.arso or _tav().fuoco.has(z.cell)
	if z.arso: return
	if z.tipo == Zombie.Tipo.OSPITE and not z.aperto: _da_aprire.append(z)
	elif z.tipo == Zombie.Tipo.SPOROSO: _da_spargere.append(z)


func _brucia(u: UnitaCarte, ev: Array[Dictionary]) -> void:
	super(u, ev); if u is UnitaZombie and not u.is_alive(): (u as UnitaZombie).arso = true


func _conseguenze(ev: Array[Dictionary]) -> void:
	super(ev)
	for z in _da_spargere: if not is_over: _sparge(z, ev)
	for z in _da_aprire: if not is_over: _sbuca(z, ev)
	_da_spargere.clear(); _da_aprire.clear(); _spore_al_fuoco()


# --- l'ospite

## Dal collo esce la cosa: stesso posto, stesso corpo, niente testa. Per questo turno non fa altro.
func _sbuca(z: UnitaZombie, ev: Array[Dictionary]) -> void:
	var c := _posto_vicino(z.cell)
	if not corpi.has(z.cell) or z.id not in corpi[z.cell] or c == NESSUNA: return
	_togli_corpo(z); var n := _nuovo(z.tipo, c); n.persona = z.persona; n.tasche = z.tasche; n.verso = z.verso; n.meta = z.meta; _apre_il_collo(n); n.ap = 0; n.fermo = true
	ev.append({type = "hatch", unit = z.id, nuovo = n.id, to = c, seen_by = [0, 1] if _vede(0, c) else [1]}); ev.append_array(_refresh_sight())


static func _apre_il_collo(n: UnitaZombie) -> void: n.aperto = true; n.max_hp = Bestiario.OSPITE_VITA; n.hp = mini(n.hp, n.max_hp)


## Chi era gia aperto, richiamato dalla Vedova, torna come era.
func _risveglia(z: UnitaZombie) -> Array[Dictionary]:
	var ev := super(z)
	for e in ev: if e.type == "risen" and zombie(e.da).aperto: _apre_il_collo(zombie(e.nuovo))
	return ev


func mordibili(z: UnitaZombie) -> Array[Unit]:
	if z != null and z.aperto: return []        # non ha piu con cosa
	return super(z).filter(func(x: Unit) -> bool: return sentiti.has(x.id)) if cieco(z) else super(z)


func frustabili(z: UnitaZombie) -> Array[Unit]:
	if z == null or not z.aperto or not _puo(z) or z.accoltellato: return []
	return living(0).filter(func(x: Unit) -> bool: return (x.cell - z.cell).length_squared() <= Bestiario.FRUSTA ** 2 and vede(z, x.cell) and _libera_linea(z.cell, x.cell))


func _frusta(z: UnitaZombie, id: Variant) -> Array[Dictionary]:
	if z == null or not id is int: return []
	var t := get_unit(id) as UnitaCarte
	if t == null or t not in frustabili(z): return []
	z.ap -= 1; z.accoltellato = true; var parte := Ferite.dove(_rng.randi_range(1, 100)); var coda: Array[Dictionary] = []; var libero := _para(t, parte, coda).is_empty()
	var d := t.subisci(maxi(0, Bestiario.FRUSTA_DANNO - (0 if libero else Arsenale.DIFESA)))
	var ev: Array[Dictionary] = [{type = "lash", unit = z.id, target = t.id, damage = d.vita, absorbed = d.scudo, parte = parte, para = not libero, seen_by = [0, 1]}]
	if libero: _apre(t, parte, Ferite.Tipo.TAGLIO, ev)
	ev.append_array(coda); _gira(z, t.cell); _gira(t, z.cell)
	if t.is_alive(): ev.append_array(_refresh_sight())
	else: _muoiono([t], ev)
	return ev


# --- il cieco

func vede(unit: Unit, c: Vector2i) -> bool: return not cieco(unit) and super(unit, c)


## Tasta davanti a se: di chi sta zitto si accorge solo che li non si passa, e gira al largo.
func reachable(unit: Unit) -> Dictionary[Vector2i, Vector2i]:
	if not cieco(unit): return super(unit)
	var chiuse: Dictionary[Vector2i, bool] = {}
	for x in units: if x.is_alive() and x != unit: chiuse[x.cell] = true
	return board.reachable(unit.cell, Zombie.TIPI[Zombie.Tipo.CIECO].passo, chiuse)


## Un posto a caso vicino al soldato piu vicino: vi cerca, ma non sa dove siete.
func a_tentoni(z: UnitaZombie) -> Vector2i:
	var chi: Unit = null
	for u in living(0): if chi == null or (u.cell - z.cell).length_squared() < (chi.cell - z.cell).length_squared(): chi = u
	if chi == null: return z.cell
	var passi := Cpu.distances(board, [chi.cell] as Array[Vector2i]); var c := passi.keys().filter(func(q: Vector2i) -> bool: return passi[q] > 0 and passi[q] <= Bestiario.CIECO_TENTONI)
	return chi.cell if c.is_empty() else c[_rng.randi_range(0, c.size() - 1)]


func _ascoltano(ev: Array[Dictionary]) -> void:
	super(ev); var ciechi := living(1).filter(cieco)
	for e in ev:
		if not e.has("unit") or e.unit < 0 or units[e.unit].team != 0: continue
		var forte: bool = e.type in FORTE or (e.type == "shot" and not e.get("muto", false)) or (e.type == "card" and e.id in LANCI) or (e.type == "potere" and e.quale not in ZITTI)
		if e.type == "step" and vesti[e.unit].has(Ferite.Parte.GAMBE): forte = false   # con gli stivali buoni si cammina zitti
		if forte: sentiti[e.unit] = true
		match e.type:
			"step": if forte: for z: UnitaZombie in ciechi: if (z.cell - e.to).length_squared() <= Bestiario.CIECO_PASSI ** 2: z.meta = e.to
			"cough":
				ultimo_rumore = e.cell
				for z: UnitaZombie in living(1): if (z.cell - e.cell).length_squared() <= Bestiario.SENTE_TOSSE ** 2: z.meta = e.cell


## Non lo vede arrivare: e sempre di sorpresa. Ma chi l'ha colpito lo sente eccome.
func danno_lama(u: UnitaCarte, t: UnitaCarte) -> int: return super(u, t) + (Coltello.SORPRESA if cieco(t) and not Coltello.di_sorpresa(u, t) else 0)


func _coltellata(u: UnitaCarte, id: Variant) -> Array[Dictionary]:
	var ev := super(u, id)
	if not ev.is_empty() and cieco(units[id]): ev[0].spalle = true; sentiti[u.id] = true
	return ev


# --- lo sporoso

func _sparge(z: UnitaZombie, ev: Array[Dictionary]) -> void:
	var celle := area_granata(z.cell).filter(func(c: Vector2i) -> bool: return board.is_walkable(c) and not _tav().fuoco.has(c))
	for c in celle: spore[c] = Bestiario.SPORE * 2
	ev.append({type = "spores", unit = z.id, to = z.cell, cells = celle, seen_by = [0, 1]})


func _spore_al_fuoco() -> void: for c: Vector2i in spore.keys(): if _tav().fuoco.has(c): spore.erase(c)


func meno_mira(u: Unit) -> int: return super(u) + (Bestiario.SPORE_MIRA if u.team == 0 and spore.has(u.cell) else 0)


## Chi finisce il turno nella nube tossisce, e lo sentono. Una nube dura i turni che dura l'acido.
func _end_turn() -> Array[Dictionary]:
	var tosse: Array[Dictionary] = []
	if current_team == 0: for u in living(0): if spore.has(u.cell): tosse.append({type = "cough", unit = u.id, cell = u.cell, seen_by = [0, 1]}); _baccano(Bestiario.TOSSE_ALLARME, tosse)
	var ev := super()
	for c: Vector2i in spore.keys():
		spore[c] -= 1
		if spore[c] < 1: spore.erase(c)
	if current_team == 0: sentiti.clear()
	tosse.append_array(ev); return tosse
