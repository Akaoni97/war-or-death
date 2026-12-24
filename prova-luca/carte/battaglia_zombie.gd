class_name BattagliaZombie
extends BattagliaTelecamera
## SOPRAVVIVENZA ZOMBIE: cinque soldati contro i morti. Numeri in Zombie, il resto e quello del DeathMatch.
## Cambia questo: i colpi sono contati, la benda e un oggetto, si fruga nei mobili e nei cadaveri, il rumore attira i morti,
## l'allarme pieno chiama un'orda, il morso sanguina finche non lo si chiude, chi cade si rialza dalla parte sbagliata.
## Si vince uscendo: dopo Zombie.ROUND_USCITA round si apre un'uscita. Basta che esca uno.
##
## Azioni nuove, 1 azione:
##   {type = "give", unit, target}      passa colpi al compagno accanto
##   {type = "bandage", unit, target}   target si puo tacere: la benda e per se
##   {type = "bite", unit, target}      solo gli zombie
##   {type = "scream", unit}            solo l'urlatore
## Eventi nuovi:
##   give {unit, target, quanti}   found_item {unit, cosa, quanti, to}   bite {unit, target, damage, absorbed}
##   scream {unit, cell}   horde {quanti, cell}   rises {unit, nuovo, to}   exit {cells}   escaped {unit, to}   calma {}

var colpi: Dictionary[int, int] = {}       # soldato -> colpi rimasti
var bende: Dictionary[int, int] = {}
var posti: Dictionary[Vector2i, String] = {}        # dove si fruga -> che posto e (Zombie.POSTI). Pieno o vuoto lo dice `casse`
var corpi: Dictionary[Vector2i, Array] = {}         # casella -> zombie a terra non ancora frugati
var infetti: Dictionary[int, bool] = {}             # soldati caduti che si rialzeranno
var salvi: Array[int] = []
var uscita: Array[Vector2i] = []
var abbattuti := 0
var ultimo_rumore := NESSUNA


func _init(b: TavolaCarte, us: Array[Unit], sd: int, casse_mappa: Array, altri_posti: Dictionary) -> void:
	for u in us: if u.team == 0: colpi[u.id] = Zombie.COLPI; bende[u.id] = Zombie.BENDE.get(u.role, 0)
	super(b, us, sd, 0, casse_mappa); soglia = Zombie.ALLARME
	for c in casse_mappa: posti[c] = "cassa"
	for c: Vector2i in altri_posti: casse[c] = true; posti[c] = altri_posti[c]
	mazzi[0] = mazzi[0].filter(func(id: int) -> bool: return id not in Zombie.CARTE_VIA)
	for u: UnitaCarte in living(0): u.mano.assign(u.mano.filter(func(id: int) -> bool: return id not in Zombie.CARTE_VIA))
	for i in Zombie.ALL_INIZIO: _entra(Zombie.quale(1, _rng.randi_range(1, 100)))
	_refresh_sight()


## Una partita nuova: la squadra parte dal centro della mappa, i morti sono gia fuori.
static func crea(m: Mappa, tavola: TavolaCarte, sd: int, ruoli: Array) -> BattagliaZombie:
	var us: Array[Unit] = []; var via := partenza(tavola)
	for i in IN_SQUADRA: us.append(UnitaCarte.new(i, 0, ruoli[i], via[i]))
	var centro := tavola.size / 2
	for u: UnitaCarte in us: var d := u.cell - centro; u.verso = Vector2i(signi(d.x) if absi(d.x) >= absi(d.y) else 0, signi(d.y) if absi(d.y) > absi(d.x) else 0); if u.verso == Vector2i.ZERO: u.verso = Vector2i.RIGHT
	return BattagliaZombie.new(tavola, us, sd, m.casse_carte, Zombie.DOVE.get(m.nome, {}))


## Le cinque caselle libere piu vicine al centro, tutte collegate.
static func partenza(t: Board) -> Array[Vector2i]:
	var out: Array[Vector2i] = []; var passi := Cpu.distances(t, [t.size / 2] as Array[Vector2i])
	for c: Vector2i in passi: if t.is_walkable(c) and out.size() < IN_SQUADRA: out.append(c)
	return out


# --- chi e chi

func zombie(id: int) -> UnitaZombie: return get_unit(id) as UnitaZombie
func ha_colpi(u: UnitaCarte) -> bool: return u is UnitaZombie or u.arma > 0 or colpi.get(u.id, 0) > 0
func _pesca(u: UnitaCarte) -> Array[Dictionary]: return [] if u is UnitaZombie else super(u)


func apply(a: Dictionary) -> Array[Dictionary]:
	var ev := super(a); _ascoltano(ev); return ev


func _applica(a: Dictionary) -> Array[Dictionary]:
	if is_over: return []
	var u := _ready_unit(a.get("unit")) as UnitaCarte
	match a.get("type"):
		"give": return _passa(u, a.get("target"))
		"bandage": return _fascia(u, a.get("target", a.get("unit")))
		"bite": return _morde(u as UnitaZombie, a.get("target"))
		"scream": return _urla(u as UnitaZombie)
	return super(a)


# --- colpi contati

func tiro_noto(unit: Unit, target: Unit) -> Dictionary: return super(unit, target) if unit != null and ha_colpi(unit as UnitaCarte) else {}
func tiro_barile(u: UnitaCarte, c: Vector2i) -> Dictionary: return super(u, c) if u != null and colpi.get(u.id, 0) > 0 else {}
func puo_guardia(u: UnitaCarte) -> bool: return super(u) and ha_colpi(u)
func sopprimibili(u: UnitaCarte) -> Array[Unit]: return super(u) if u != null and colpi.get(u.id, 0) > 0 else [] as Array[Unit]


func _consuma(u: Unit) -> void: colpi[u.id] = maxi(0, colpi.get(u.id, 0) - 1)


func _shoot(unit: Unit, target_id: Variant) -> Array[Dictionary]:
	var speciale := unit != null and (unit as UnitaCarte).arma > 0; var ev := super(unit, target_id)
	if not ev.is_empty() and not speciale: _consuma(unit)
	return ev


func _sopprimi(u: UnitaCarte, id: Variant) -> Array[Dictionary]:
	var ev := super(u, id)
	if not ev.is_empty(): _consuma(u)
	return ev


func _spara_barile(u: UnitaCarte, to: Variant) -> Array[Dictionary]:
	var ev := super(u, to)
	if not ev.is_empty(): _consuma(u)
	return ev


func _colpo_di_guardia(g: UnitaCarte, t: UnitaCarte, ev: Array[Dictionary], percento := Carte.GUARDIA_PERCENTO, modo := "guardia") -> void:
	if not ha_colpi(g): g.guardia = false; return
	if g.arma < 1: _consuma(g)
	super(g, t, ev, percento, modo)


func passabili(u: UnitaCarte) -> Array[Unit]:
	if not _puo(u) or colpi.get(u.id, 0) < 1: return []
	return living(0).filter(func(x: Unit) -> bool: return x != u and _accanto(u.cell, x.cell))


func _passa(u: UnitaCarte, id: Variant) -> Array[Dictionary]:
	if u == null or not id is int: return []
	var x := get_unit(id)
	if x == null or x not in passabili(u): return []
	var n := mini(Zombie.COLPI_PASSATI, colpi[u.id]); u.ap -= 1; colpi[u.id] -= n; colpi[x.id] += n
	return [{type = "give", unit = u.id, target = x.id, quanti = n, seen_by = [0]}]


# --- ferite e bende

## I morti non sanguinano.
func _ferisce(t: UnitaCarte, danno: int, ev: Array[Dictionary], dove: int) -> void: if not t is UnitaZombie: super(t, danno, ev, dove)


## Chi puo fasciare adesso: se stesso, o un compagno accanto che sanguina.
func fasciabili(u: UnitaCarte) -> Array[Unit]:
	if not _puo(u) or bende.get(u.id, 0) < 1: return []
	return living(0).filter(func(x: UnitaCarte) -> bool: return x.sangue > 0 and (x == u or _accanto(u.cell, x.cell)))


func _fascia(u: UnitaCarte, id: Variant) -> Array[Dictionary]:
	if u == null or not id is int: return []
	var x := get_unit(id) as UnitaCarte
	if x == null or x not in fasciabili(u): return []
	u.ap -= 1; bende[u.id] -= 1; x.sangue = 0
	return [{type = "bandage", unit = x.id, da = u.id, seen_by = _chi_vede(x)}]


## Le mani del Medico ridanno vita ma non chiudono un morso: serve una benda, un kit o un dardo.
func medicabili(u: UnitaCarte) -> Array[Unit]: return super(u).filter(func(x: UnitaCarte) -> bool: return x.hp < x.max_hp)


func _medica(u: UnitaCarte, id: Variant) -> Array[Dictionary]:
	var x := get_unit(id) as UnitaCarte if id is int else null; var ferita := x.sangue if x != null else 0; var ev := super(u, id)
	if not ev.is_empty(): x.sangue = ferita
	return ev


# --- frugare

func _scaffale(c: Vector2i) -> bool: return posti.get(c, "") == "scaffale"


## Tutto quello che si puo aprire da qui. La mano piena non ferma nessuno: si cercano anche colpi e bende.
func casse_vicine(u: UnitaCarte) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if not _puo(u) or u is UnitaZombie: return out
	for c in casse:
		if not casse[c]: continue
		if c == u.cell or (not _scaffale(c) and _accanto(u.cell, c) and not _is_occupied(c)): out.append(c)
	return out


func _cerca(u: UnitaCarte, to: Variant) -> Array[Dictionary]:
	if u == null or not to is Vector2i or to not in casse_vicine(u): return []
	u.ap -= 1; casse[to] = false
	var ev: Array[Dictionary] = [{type = "search", unit = u.id, to = to, posto = posti[to], seen_by = _chi_vede(u)}]
	_trova(u, posti[to], to, ev); ev.append_array(_refresh_sight()); return ev


func _trova(u: UnitaCarte, posto_: String, to: Vector2i, ev: Array[Dictionary]) -> void:
	var r := Zombie.pesca(posto_, _rng.randi_range(1, 100))
	if r in [Zombie.Roba.CURA, Zombie.Roba.CARTA] and u.mano.size() >= Carte.MANO_MASSIMA: r = Zombie.Roba.BENDA   # non ci sta: prende una benda
	match r:
		Zombie.Roba.COLPI: _prende(u, "colpi", Zombie.COLPI_TROVATI, to, ev)
		Zombie.Roba.BENDA: _prende(u, "benda", 1, to, ev)
		Zombie.Roba.CURA: u.mano.append(Carte.Id.KIT); ev.append({type = "drew", team = 0, unit = u.id, id = Carte.Id.KIT, seen_by = [0]})
		Zombie.Roba.CARTA:
			var c := _pesca(u); ev.append_array(c)
			if c.is_empty(): _prende(u, "benda", 1, to, ev)
		_: ev.append({type = "found_item", unit = u.id, cosa = "niente", quanti = 0, to = to, seen_by = [0]})


func _prende(u: UnitaCarte, cosa: String, n: int, to: Vector2i, ev: Array[Dictionary]) -> void:
	if cosa == "colpi": colpi[u.id] += n
	else: bende[u.id] += n
	ev.append({type = "found_item", unit = u.id, cosa = cosa, quanti = n, to = to, seen_by = [0]})


## Zaini dei compagni e cadaveri.
func frugabili(u: UnitaCarte) -> Array[Vector2i]:
	var out := super(u)
	if not _puo(u) or u is UnitaZombie: return out
	for c in corpi: if c not in out and _vicina(u.cell, c) and (c == u.cell or not _is_occupied(c)): out.append(c)
	return out


func _fruga(u: UnitaCarte, to: Variant) -> Array[Dictionary]:
	if u == null or not to is Vector2i or to not in frugabili(u): return []
	if not corpi.has(to): return super(u, to)
	u.ap -= 1; var z := zombie(corpi[to].pop_back())
	if corpi[to].is_empty(): corpi.erase(to)
	var ev: Array[Dictionary] = [{type = "loot", unit = u.id, to = to, corpo = z.id, seen_by = _chi_vede(u)}]
	if z.tasche.is_empty(): _trova(u, "corpo", to, ev)
	else:
		for cosa: String in z.tasche: if z.tasche[cosa] > 0: _prende(u, cosa, z.tasche[cosa], to, ev)
		if ev.size() < 2: ev.append({type = "found_item", unit = u.id, cosa = "niente", quanti = 0, to = to, seen_by = [0]})
	return ev


## Qui nessuno paracaduta niente: l'allarme pieno chiama i morti (_end_turn), e a tempo non arriva piu nulla.
func _rifornisci() -> Array[Dictionary]: return []


# --- i morti

func reachable(unit: Unit) -> Dictionary[Vector2i, Vector2i]:
	if not unit is UnitaZombie: return super(unit)
	var chiuse: Dictionary[Vector2i, bool] = {}
	for x in living(1) + visible_enemies(1): if x != unit: chiuse[x.cell] = true
	return board.reachable(unit.cell, Zombie.TIPI[(unit as UnitaZombie).tipo].passo, chiuse)


func _move(unit: Unit, to: Variant) -> Array[Dictionary]:
	if unit is UnitaZombie and not Zombie.TIPI[(unit as UnitaZombie).tipo].baccano: (unit as UnitaCarte).mosse = 0   # i vaganti non li senti arrivare
	return super(unit, to)


## I morti non guardano dove mettono i piedi, e l'arma speciale non sanno cosa sia.
func _scopri(u: UnitaCarte) -> Array[Dictionary]: return [] if u is UnitaZombie else super(u)
func _raccogli(u: UnitaCarte, ev: Array[Dictionary]) -> void: if not u is UnitaZombie: super(u, ev)


func mordibili(z: UnitaZombie) -> Array[Unit]:
	if z == null or not _puo(z) or z.accoltellato or Zombie.TIPI[z.tipo].morso < 1: return []
	return living(0).filter(func(x: Unit) -> bool: return _vicina(z.cell, x.cell))


func _morde(z: UnitaZombie, id: Variant) -> Array[Dictionary]:
	if z == null or not id is int: return []
	var t := get_unit(id) as UnitaCarte
	if t == null or t not in mordibili(z): return []
	z.ap -= 1; z.accoltellato = true; var d := t.subisci(Zombie.TIPI[z.tipo].morso); t.sangue = Zombie.SANGUE
	var ev: Array[Dictionary] = [{type = "bite", unit = z.id, target = t.id, damage = d.vita, absorbed = d.scudo, seen_by = [0, 1]}]
	_gira(z, t.cell); _gira(t, z.cell)
	if t.is_alive(): ev.append_array(_refresh_sight())
	else: infetti[t.id] = true; _muoiono([t], ev)
	return ev


## Il soldato piu vicino che questo zombie ha davanti agli occhi. null = non vede nessuno.
func vede_chi(z: UnitaZombie) -> Unit:
	var meglio: Unit = null
	for x in living(0): if vede(z, x.cell) and (meglio == null or (x.cell - z.cell).length_squared() < (meglio.cell - z.cell).length_squared()): meglio = x
	return meglio


func _urla(z: UnitaZombie) -> Array[Dictionary]:
	if z == null or z.tipo != Zombie.Tipo.URLATORE or z.has_shot: return []
	var chi := vede_chi(z)
	if chi == null: return []
	z.ap -= 1; z.has_shot = true; var piena := allarme >= soglia; allarme = mini(soglia, allarme + Zombie.URLO_ALLARME)
	var ev: Array[Dictionary] = [{type = "scream", unit = z.id, cell = chi.cell, seen_by = [0, 1]}]
	if not piena and allarme >= soglia: ev.append({type = "alarm", seen_by = [0, 1]})
	return ev


## Ogni rumore di questa azione arriva a chi e abbastanza vicino. Vale l'ultimo.
func _ascoltano(ev: Array[Dictionary]) -> void:
	for e in ev:
		var c := NESSUNA; var raggio := 0
		match e.type:
			"shot", "suppress", "barrel": c = units[e.unit].cell; raggio = Zombie.SENTE_SPARO
			"boom": c = e.to; raggio = Zombie.SENTE_SCOPPIO
			"card": if e.id == Carte.Id.GRANATA: c = e.to; raggio = Zombie.SENTE_SCOPPIO
			"trap": if e.tipo == Carte.Id.CLAYMORE: c = e.to; raggio = Zombie.SENTE_SCOPPIO
			"noise": if units[e.unit].team == 0 and not e.get("sparo", false): c = e.cell; raggio = Zombie.SENTE_PASSI
			"scream": c = e.cell; raggio = Zombie.SENTE_URLO
		if raggio < 1: continue
		ultimo_rumore = c
		for z: UnitaZombie in living(1): if (z.cell - c).length_squared() <= raggio * raggio: z.meta = c


# --- entrano, cadono, si rialzano

## Bordi della mappa da cui possono entrare: lontani dai soldati e non sotto i loro occhi. Sorvegliarli tutti non basta a fermarli.
func ingressi() -> Array[Vector2i]:
	var out: Array[Vector2i] = []; var visti: Array[Vector2i] = []; var miei := living(0)
	for y in board.size.y: for x in board.size.x:
		var c := Vector2i(x, y)
		if (x > 0 and y > 0 and x < board.size.x - 1 and y < board.size.y - 1) or not board.is_walkable(c) or _is_occupied(c): continue
		var d := 9999
		for u in miei: d = mini(d, (u.cell - c).length_squared())
		if d < Zombie.LONTANI ** 2: continue
		if not _vede(0, c): out.append(c)
		elif d >= Zombie.LONTANI_VISTI ** 2: visti.append(c)
	return visti if out.is_empty() else out


func _nuovo(tipo: Zombie.Tipo, c: Vector2i) -> UnitaZombie:
	var z := UnitaZombie.new(units.size(), tipo, c); units.append(z); var d := board.size / 2 - c
	z.verso = Vector2i(signi(d.x), 0) if absi(d.x) >= absi(d.y) else Vector2i(0, signi(d.y))
	if z.verso == Vector2i.ZERO: z.verso = Vector2i.RIGHT
	return z


## verso: dove si dirige appena entrato. Senza, va a curiosare in un posto a caso.
func _entra(tipo: Zombie.Tipo, meta := NESSUNA) -> bool:
	var dove := ingressi()
	if dove.is_empty() or living(1).size() >= Zombie.MASSIMI: return false
	var z := _nuovo(tipo, dove[_rng.randi_range(0, dove.size() - 1)]); z.meta = meta if meta != NESSUNA else _fiuta(); return true


## Chi entra senza un rumore da seguire: o sente l'odore di qualcuno, o va a curiosare.
func _fiuta() -> Vector2i:
	var miei := living(0)
	return posto_a_caso() if miei.is_empty() or _rng.randi_range(1, 100) > Zombie.FIUTO else miei[_rng.randi_range(0, miei.size() - 1)].cell


func posto_a_caso() -> Vector2i:
	var p := posti.keys(); return board.size / 2 if p.is_empty() else p[_rng.randi_range(0, p.size() - 1)]


func _cade(x: UnitaCarte) -> void:
	if x is UnitaZombie:
		super(x); x.a_terra = 0; abbattuti += 1
		if not corpi.has(x.cell): corpi[x.cell] = []
		corpi[x.cell].append(x.id); return
	var morso := infetti.has(x.id) or x.sangue > 0; super(x)
	if morso: infetti[x.id] = true; x.a_terra = Zombie.RIALZA + (1 if current_team == 0 else 0)   # anche il Medico, che nessuno puo salvare


func _rianima(u: UnitaCarte, id: Variant) -> Array[Dictionary]:
	var ev := super(u, id)
	if not ev.is_empty(): infetti.erase(id)
	return ev


## Il suo tempo e finito: si rialza, ma non e piu lui. In tasca ha ancora le sue cose.
func _rialza(x: UnitaCarte, ev: Array[Dictionary]) -> void:
	infetti.erase(x.id); var c := x.cell
	if _is_occupied(c):
		for q: Vector2i in Cpu.distances(board, [c] as Array[Vector2i]): if not _is_occupied(q): c = q; break
	var z := _nuovo(Zombie.Tipo.VAGANTE, c); z.era = x.role; z.verso = x.verso; z.tasche = {colpi = colpi[x.id], benda = bende[x.id]}; colpi[x.id] = 0; bende[x.id] = 0
	ev.append({type = "rises", unit = x.id, nuovo = z.id, to = c, seen_by = [0, 1]})


# --- turno, uscita, fine

func _end_turn() -> Array[Dictionary]:
	var piena := allarme >= soglia; var ev := super()
	if is_over: return ev
	for id: int in infetti.keys(): if not units[id].is_alive() and (units[id] as UnitaCarte).a_terra < 1: _rialza(units[id], ev)
	if current_team == 1:
		var prima := units.size()
		if piena:
			for t in 2: for i in Zombie.ORDA[t]: _entra([Zombie.Tipo.VAGANTE, Zombie.Tipo.CORRIDORE][t], ultimo_rumore)
			ev.append({type = "horde", quanti = units.size() - prima, cell = ultimo_rumore, seen_by = [0, 1]})
		for i in Zombie.arrivi(round_number): _entra(Zombie.quale(round_number, _rng.randi_range(1, 100)))
		for i in range(prima, units.size()): units[i].start_turn()
	elif round_number == Zombie.ROUND_USCITA + 1: _apri(ev)
	ev.append_array(_refresh_sight()); return ev


## L'uscita si apre lontano: bisogna attraversare la mappa. Tre caselle in fila sul bordo.
func _apri(ev: Array[Dictionary]) -> void:
	var miei: Array[Vector2i] = []; for u in living(0): miei.append(u.cell)
	var passi := Cpu.distances(board, miei); var buone := []; var lontane := 0; var da_: int = Zombie.USCITA_PASSI[0]; var a_: int = Zombie.USCITA_PASSI[1]
	for lato_ in 4:
		var su := Vector2i.DOWN if lato_ < 2 else Vector2i.RIGHT; var da: Vector2i = [Vector2i.ZERO, Vector2i(board.size.x - 1, 0), Vector2i.ZERO, Vector2i(0, board.size.y - 1)][lato_]
		for i in (board.size.y if lato_ < 2 else board.size.x) - Zombie.USCITA_LARGA + 1:
			var fila: Array[Vector2i] = []
			for k in Zombie.USCITA_LARGA: var c := da + su * (i + k); if passi.has(c) and board.is_walkable(c): fila.append(c)
			if fila.size() < Zombie.USCITA_LARGA: continue
			var d: int = fila.map(func(c: Vector2i) -> int: return passi[c]).min(); lontane = maxi(lontane, d); buone.append([d, fila])
	if buone.is_empty(): return
	var giuste := buone.filter(func(b: Array) -> bool: return b[0] >= da_ and b[0] <= a_)
	buone = giuste if not giuste.is_empty() else buone.filter(func(b: Array) -> bool: return b[0] == lontane)
	uscita.assign(buone[_rng.randi_range(0, buone.size() - 1)][1]); ev.append({type = "exit", cells = uscita.duplicate(), seen_by = [0, 1]})


## Chi mette piede sull'uscita e salvo e non si tocca piu.
func _passo(u: UnitaCarte, from: Vector2i, ev: Array[Dictionary]) -> bool:
	var avanti := super(u, from, ev)
	if u.team != 0 or not u.is_alive() or u.cell not in uscita: return avanti
	salvi.append(u.id); ev.append({type = "escaped", unit = u.id, to = u.cell, vita = u.hp, seen_by = [0, 1]})
	u.hp = 0; u.a_terra = 0; u.sangue = 0; u.guardia = false; u.cell = NESSUNA
	ev.append_array(_refresh_sight())
	if living(0).is_empty(): ev.append(_finish(0))
	return false


## Finire i morti non chiude la notte: ne arrivano altri. Finisce quando in mappa non c'e piu nessuno dei nostri.
func _finish(t: int) -> Dictionary:
	if not living(0).is_empty() and round_number < ROUND_MASSIMI: return {type = "calma", seen_by = []}
	return super(0 if not salvi.is_empty() else 1)
