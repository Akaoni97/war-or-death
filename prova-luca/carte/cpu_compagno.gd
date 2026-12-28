class_name CpuCompagno
extends CpuSuperstite
## Il quinto operatore, guidato dal computer, quando si gioca in due contro i morti (richiesta di Luca, 26/12/2026). In ordine:
##   1. non resta nel fuoco, nell'acido e nelle spore, e non ci passa; si leva dalla corsia di un carrellista
##   2. soccorre, usa carte, potere e gadget come CpuSuperstite
##   3. combatte: prima chi puo mordere qualcuno di noi. Non accoltella chi scoppia
##   4. quando e tranquillo apre la cassa dei rifornimenti, se e vicina, e ogni tanto fruga un cadavere. Nei mobili guarda solo se ci passa accanto
##   5. non si ferma dove tapperebbe la strada agli altri: porte, corridoi, scale (Nicholas, 27/12/2026)
##   6. se no copre il compagno piu vicino: gli sta a pochi passi, dove vede i morti e non lo prendono, e resta di guardia
## In Difendi o Muori copre anche il generatore. I numeri sono tutti qui.

const CASA := 5                # passi dal generatore oltre i quali torna indietro
const ACCANTO := 2             # a quanti passi dal compagno sta volentieri
const CASSA_PASSI := 6         # fin dove va a prendere i rifornimenti, lui e contando dal compagno: la pausa dura un round, deve fare in tempo a tornare
const CASSA_PASSI_ORDA := 3    # e con i morti in giro
const BENDA_PASSI := 8         # sanguina e nessuno ha una benda: fin dove va a cercarla
const CORPO_PASSI := 3         # fin dove si sposta per frugare un cadavere
const CORPO_OGNI := 2          # uno ogni tanti round
const LONTANO := 4             # per la roba non si allontana dal compagno piu di cosi
const TIMORE := 1.2             # quanto pesa, scegliendo dove stare, ogni danno che li rischia
const TIMORE_FERITO := 2.2      # e sotto i 4 di vita
const TIRO_MINIMO := 30        # su cento: sotto, uno sparo fa solo rumore
const TAPPO := 1.6             # quanto gli pesa fermarsi in una strettoia
const GIRO := 8                # passi: se per girargli intorno ne servono di piu, e una strettoia
const SACCA := 4               # caselle: sotto, di la c'e solo un angolo cieco
const ASPETTA := 3             # sulla porta dell'uscita copre chi arriva per questi round

var _brutte := {}              # caselle dove non si sta e non si passa
var _paura := {}               # casella -> quanto morderebbero li al prossimo turno
var _amici: Array[Unit] = []
var _strade: Array[Dictionary] = []   # passi da ogni amico
var _strette := {}             # casella -> e una strettoia?
var _in_porta := -1            # round in cui e arrivato davanti all'uscita
var _frugato := -99            # round dell'ultimo cadavere


func _pensa(b: BattagliaZombie, u: UnitaCarte) -> Dictionary:
	_guarda(b, u)
	var a := _si_scansa(b as BattagliaRazze, u)
	if a.is_empty() and _brutte.has(u.cell): a = _verso_posto(b, u, _posto(b, u))
	if a.is_empty(): a = _aiuta(b, u)
	if a.is_empty() and not b.uscita.is_empty(): a = _esce(b, u)
	if a.is_empty(): a = _combatte(b, u)
	if a.is_empty() and b.uscita.is_empty() and u.sangue > 0: a = _cerca_benda(b, u)
	if a.is_empty() and b.uscita.is_empty(): a = _roba(b, u)
	return _copre(b, u) if a.is_empty() else a


# --- cosa sa

func _guarda(b: BattagliaZombie, u: UnitaCarte) -> void:
	_brutte.clear(); _paura.clear(); _strade.clear(); _strette.clear()
	for c in b._tav().fuoco: _brutte[c] = true
	for c in b._tav().corrente: _brutte[c] = true
	var o := b as BattagliaOrda; var i := b as BattagliaInfezione; var r := b as BattagliaRazze
	if o != null: for c in o.acido: _brutte[c] = true
	if i != null: for c in i.spore: _brutte[c] = true
	for z: UnitaZombie in b.visible_enemies(team):
		if r != null: for c in r.corsia_di(z): _brutte[c] = true
		var male := _male(z); var fin: int = Zombie.TIPI[z.tipo].passo + 1; var passi := {z.cell: 0}; var fila: Array[Vector2i] = [z.cell]
		while not fila.is_empty():   # solo fin dove arriva: contare tutta la mappa per ogni morto costa
			var c: Vector2i = fila.pop_front()
			_paura[c] = _paura.get(c, 0.0) + male
			if passi[c] < fin: for d in Board.DIRS: if not passi.has(c + d) and b.board.is_walkable(c + d) and not b.board.has_wall(c, c + d): passi[c + d] = passi[c] + 1; fila.append(c + d)
	_amici = b.living(team).filter(func(x: Unit) -> bool: return x != u)
	for x in _amici: _strade.append(distances(b.board, [x.cell] as Array[Vector2i]))


static func _male(z: UnitaZombie) -> float: return 2.0 if z.tipo == Zombie.Tipo.GONFIO else maxf(0.5, Zombie.TIPI[z.tipo].morso)


## Passi dal compagno piu vicino. Da solo non ha nessuno da coprire: 0 ovunque.
func _dal_compagno(c: Vector2i) -> int:
	var meno := 0 if _strade.is_empty() else 99
	for s in _strade: meno = mini(meno, s.get(c, 99))
	return meno


## Le caselle dove arriva senza passare nel fuoco. La sua c'e sempre.
func _libere(b: BattagliaZombie, u: UnitaCarte) -> Array[Vector2i]:
	var da := b.reachable(u) if not b.uscita.is_empty() or _paura.get(u.cell, 0.0) > 0.0 else b.vie_calme(u); var out: Array[Vector2i] = [u.cell]
	for c: Vector2i in da:
		var q := c; var pulita := c != u.cell
		while pulita and q != u.cell: pulita = not _brutte.has(q); q = da[q]
		if pulita: out.append(c)
	return out


# --- soccorsi, carte, poteri: come sempre

func _aiuta(b: BattagliaZombie, u: UnitaCarte) -> Dictionary:
	for x in b.rianimabili(u): return {type = "revive", unit = u.id, target = x.id}
	for x: UnitaCarte in b.fasciabili(u): if b.febbre(x) or b.rimedi(u, x)[0] != "antidoto": return {type = "bandage", unit = u.id, target = x.id}   # l'antidoto solo a febbre salita
	for x: UnitaCarte in b.curabili(u): if x.sangue > 0 or x.hp <= x.max_hp / 2: return {type = "dart", unit = u.id, target = x.id}
	for i in u.posizioni():
		var a := _carta(b, u, i)
		if not a.is_empty(): return a
	var p := _potere(b as BattagliaMana, u)
	if not p.is_empty(): return p
	var g := _gadget(b as BattagliaOndate, u)
	if not g.is_empty(): return g
	for x: UnitaCarte in b.medicabili(u): if x.max_hp - x.hp > 1: return {type = "medica", unit = u.id, target = x.id}
	if not Soccorso.rianima(u): return {}
	var mete: Array[Vector2i] = []
	for x in b.a_terra(team): mete.append(x.cell)
	if mete.is_empty(): for x in _amici: if (x as UnitaCarte).sangue > 0: mete.append(x.cell)
	return _va(b, u, mete) if not mete.is_empty() else {}


# --- combattere

## Quanto conviene togliersi di torno questo morto: di piu se sta per mordere qualcuno.
func _urgenza(b: BattagliaZombie, u: UnitaCarte, z: UnitaZombie) -> float:
	var v := 1.0; var fin: int = Zombie.TIPI[z.tipo].passo + 1
	for x in b.living(team): if (x.cell - z.cell).length_squared() <= fin * fin: v = maxf(v, 2.6 if x == u or x.hp < 3 else 2.0)
	if z.tipo in [Zombie.Tipo.URLATORE, Zombie.Tipo.VOMITATORE] or z.carica != Vector2i.ZERO: v += 0.8
	return v


## Chi scoppia, o lascia qualcosa, si tiene lontano: da vicino lo lascia stare, e non gli spara se accanto ha uno di noi.
func _scoppia_addosso(b: BattagliaZombie, z: UnitaZombie, da: Vector2i) -> bool:
	if z.tipo != Zombie.Tipo.GONFIO and (z.tipo != Zombie.Tipo.SPOROSO or z.hp > 2): return false
	var zona := b.area_granata(z.cell); return da in zona or (z.tipo == Zombie.Tipo.GONFIO and _amici.any(func(x: Unit) -> bool: return x.cell in zona))


## Quanto rende sparare da quella casella: {vale, chi}.
func _tiro_da(b: BattagliaZombie, u: UnitaCarte, da: Vector2i) -> Dictionary:
	var meglio := {vale = 0.0, chi = null}
	if u.has_shot or not b.ha_colpi(u): return meglio
	var qui := u.cell; u.cell = da   # le regole contano dalla casella dove sta: ce lo si mette per un attimo
	for z: UnitaZombie in b.visible_enemies(team):
		if _scoppia_addosso(b, z, da) or not b._a_tiro(u, z.cell): continue
		var p := b.percento_da(u, da, z); var urge := _urgenza(b, u, z)
		if p < TIRO_MINIMO and urge < 2.0: continue
		var vale := p / 100.0 * urge * (1.3 if z.hp <= b._danno(u, true) else 1.0)
		if vale > meglio.vale: meglio = {vale = vale, chi = z}
	u.cell = qui; return meglio


func _combatte(b: BattagliaZombie, u: UnitaCarte) -> Dictionary:
	if b.visible_enemies(team).is_empty(): return {}
	var lame := b.accoltellabili(u).filter(func(z: UnitaZombie) -> bool: return not _scoppia_addosso(b, z, u.cell))
	lame.sort_custom(func(x: Unit, y: Unit) -> bool: return x.hp < y.hp)
	if not lame.is_empty(): return {type = "knife", unit = u.id, target = lame[0].id}
	if b.puo_cambiare(u) and not b.seconda[u.id] and u.ap > 1 and not u.has_shot: return {type = "swap", unit = u.id}
	var ora := _tiro_da(b, u, u.cell)
	if u.ap > 1:   # prima un passo, se da li si spara molto meglio o qui lo prendono
		var c := _posto(b, u)
		if c != u.cell and _voto(b, u, c) > _voto(b, u, u.cell) + 1.5 and _tiro_da(b, u, c).vale > ora.vale * 1.25 + 0.1: return {type = "move", unit = u.id, to = c}
	if u.ap < 2 and _paura.get(u.cell, 0.0) >= u.hp + u.scudo:   # il prossimo turno non lo vedrebbe: l'ultima azione la usa per levarsi
		var via := _posto(b, u)
		if _paura.get(via, 0.0) < _paura[u.cell] * 0.6: return _verso_posto(b, u, via)
	if ora.chi != null and not b.tiro_noto(u, ora.chi).is_empty(): return {type = "shoot", unit = u.id, target = ora.chi.id}
	return {}


# --- la roba

func _roba(b: BattagliaZombie, u: UnitaCarte) -> Dictionary:
	if _paura.get(u.cell, 0.0) > 0.0: return {}
	var o := b as BattagliaOndate; var pausa := o != null and o.fase == BattagliaOndate.Fase.PAUSA; var vicine := b.casse_vicine(u)
	for c in vicine: if b.posti.get(c, "") == Ondate.CASSA: return {type = "search", unit = u.id, to = c}
	var cassa: Array[Vector2i] = []
	for c in b.casse: if b.casse[c] and b.posti.get(c, "") == Ondate.CASSA: cassa.append_array(_attorno(b, c))
	var fin := CASSA_PASSI if pausa else CASSA_PASSI_ORDA
	cassa = cassa.filter(func(c: Vector2i) -> bool: return _dal_compagno(c) <= fin and _paura.get(c, 0.0) == 0.0)
	if not cassa.is_empty() and distances(b.board, cassa).get(u.cell, 99) <= fin:
		var a := _va(b, u, cassa)
		if not a.is_empty(): return a
	for c in b.borse_vicine(u): return {type = "borsa", unit = u.id, to = c}
	if _dal_compagno(u.cell) > LONTANO: return {}
	if b.round_number - _frugato >= CORPO_OGNI:
		for c in b.frugabili(u): if b.corpi.has(c): _frugato = b.round_number; return {type = "finish" if _sospetto(b as BattagliaRazze, u, c) else "loot", unit = u.id, to = c}
		if u.ap > 1:
			var corpi: Array[Vector2i] = []
			for c in b.corpi: if _dal_compagno(c) <= LONTANO and not _brutte.has(c) and _paura.get(c, 0.0) == 0.0: corpi.append(c)
			if not corpi.is_empty() and distances(b.board, corpi).get(u.cell, 99) <= CORPO_PASSI:
				var a := _va(b, u, corpi)
				if not a.is_empty(): return a
	if _dal_compagno(u.cell) <= ACCANTO + 1: for c in vicine: return {type = "search", unit = u.id, to = c}   # ce l'ha accanto: gia che c'e
	return {}


## Sanguina e nessuno l'ha fasciato: una ferita aperta uccide piu dei morsi. Cerca dove le bende ci sono davvero, prima vicino.
func _cerca_benda(b: BattagliaZombie, u: UnitaCarte) -> Dictionary:
	for x in _amici: if b.bende.get(x.id, 0) > 0 and _strade[_amici.find(x)].get(u.cell, 99) <= ACCANTO: return {}   # chi gli sta accanto ne ha: aspetta li
	for c in b.casse_vicine(u): return {type = "search", unit = u.id, to = c}
	for c in b.frugabili(u): if b.corpi.has(c): return {type = "loot", unit = u.id, to = c}
	var mete: Array[Vector2i] = []
	for x in _amici: if b.bende.get(x.id, 0) > 0: mete.append(x.cell)
	for c in b.corpi: mete.append(c)
	for c in b.casse: if b.casse[c] and Zombie.POSTI[b.posti.get(c, "cassa")].pesi[Zombie.Roba.BENDA] >= 10: mete.append_array(_attorno(b, c))
	mete = mete.filter(func(c: Vector2i) -> bool: return not _brutte.has(c) and _paura.get(c, 0.0) == 0.0)
	return _va(b, u, mete) if not mete.is_empty() and distances(b.board, mete).get(u.cell, 99) <= BENDA_PASSI else {}


static func _attorno(b: BattagliaZombie, c: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if b.board.is_walkable(c): out.append(c)
	else: for d in Board.DIRS: if b.board.is_walkable(c + d) and not b.board.has_wall(c, c + d): out.append(c + d)
	return out


## Come CpuSuperstite, ma non attraversa il fuoco e non finisce in braccio a un morto.
func _va(b: BattagliaZombie, u: UnitaCarte, mete: Array[Vector2i]) -> Dictionary:
	var a := super(b, u, mete)
	if a.get("type", "") != "move": return a
	var passi: Dictionary = distances(b.board, mete); var tz := b._tz()
	if tz != null: passi = tz.passi_dei_morti(mete)
	var meglio := u.cell; var meno: float = passi.get(u.cell, 999)
	for c in _libere(b, u):
		var v: float = passi.get(c, 999) + _paura.get(c, 0.0) * 1.5
		if c != u.cell and passi.get(c, 999) < passi.get(u.cell, 999) and v < meno: meno = v; meglio = c
	return {} if meglio == u.cell else {type = "move", unit = u.id, to = meglio}


# --- coprire

## Quanto e buona una casella per coprire chi gli sta vicino.
func _voto(b: BattagliaZombie, u: UnitaCarte, c: Vector2i) -> float:
	var v := -2.0 * maxi(0, _dal_compagno(c) - ACCANTO) - (0.8 if _dal_compagno(c) < 1 else 0.0)
	v -= _paura.get(c, 0.0) * (TIMORE_FERITO if u.hp < 4 else TIMORE)
	if _brutte.has(c): v -= 50.0
	if not _amici.is_empty() and _stretta(b, c): v -= TAPPO
	v += 3.0 * _tiro_da(b, u, c).vale if not u.has_shot else 0.0
	var d := b as BattagliaDifendi
	if d != null and d.notte() and d.uscita.is_empty(): v -= 1.5 * maxi(0, _da_generatore(d, c) - CASA)
	return v - 0.05 * (c - u.cell).length()


## Fermo qui tappa la strada? Si toglie la casella e si guarda se quelle accanto si raggiungono ancora fra loro con un giro corto.
func _stretta(b: BattagliaZombie, c: Vector2i) -> bool:
	if not _strette.has(c): _strette[c] = _tappa(b.board, c)
	return _strette[c]


static func _tappa(t: Board, c: Vector2i) -> bool:
	var accanto: Array[Vector2i] = []; var parti := 0
	for d in Board.DIRS: if t.is_walkable(c + d) and not t.has_wall(c, c + d): accanto.append(c + d)
	while accanto.size() > 0:
		var passi := {accanto[0]: 0}; var fila: Array[Vector2i] = [accanto[0]]
		while not fila.is_empty():
			var q: Vector2i = fila.pop_front()
			if passi[q] >= GIRO: continue
			for d in Board.DIRS: if q + d != c and not passi.has(q + d) and t.is_walkable(q + d) and not t.has_wall(q, q + d): passi[q + d] = passi[q] + 1; fila.append(q + d)
		if passi.size() >= SACCA: parti += 1   # un angolo cieco non e una strada
		accanto = accanto.filter(func(q: Vector2i) -> bool: return not passi.has(q))
	return parti > 1


var _casa := {}; var _casa_di := Vector2i(-9, -9)
func _da_generatore(d: BattagliaDifendi, c: Vector2i) -> int:
	if _casa_di != d.generatore: _casa_di = d.generatore; _casa = distances(d.board, _attorno(d, d.generatore))
	return _casa.get(c, 30)


func _posto(b: BattagliaZombie, u: UnitaCarte) -> Vector2i:
	var meglio := u.cell; var voto := _voto(b, u, u.cell)
	for c in _libere(b, u): var v := _voto(b, u, c); if v > voto: voto = v; meglio = c
	if _brutte.has(meglio): for c: Vector2i in b.reachable(u): if not _brutte.has(c): return c   # circondato: si passa lo stesso, ma si esce
	return meglio


func _verso_posto(b: BattagliaZombie, u: UnitaCarte, c: Vector2i) -> Dictionary: return {} if c == u.cell else {type = "move", unit = u.id, to = c}


## Si mette dove serve, poi resta di guardia. Il secondo movimento fa rumore: solo se e in pericolo o rimasto indietro.
func _copre(b: BattagliaZombie, u: UnitaCarte) -> Dictionary:
	var c := _posto(b, u); var guadagna := _voto(b, u, c) - _voto(b, u, u.cell)
	if c != u.cell and guadagna > (0.9 if u.mosse < 1 else 2.5): return _verso_posto(b, u, c)
	if u.ap < 2 and b.puo_guardia(u) and (not b.living(1).is_empty() or not b.visible_enemies(team).is_empty()): return {type = "guard", unit = u.id}
	return {}


# --- la fuga

## Corre all'uscita. Arrivato sulla porta, se un compagno sta arrivando e lui non e in pericolo, lo aspetta un po' e gli copre le spalle.
func _esce(b: BattagliaZombie, u: UnitaCarte) -> Dictionary:
	var fine := distances(b.board, b.uscita); var a := _va(b, u, b.uscita)
	if fine.get(u.cell, 99) <= u.passo() and u.hp > 2 and _paura.get(u.cell, 0.0) < 2.0 and _amici.any(func(x: Unit) -> bool: return fine.get(x.cell, 99) <= 12):
		if _in_porta < 0: _in_porta = b.round_number
		if b.round_number - _in_porta < ASPETTA:
			var t := _tiro_da(b, u, u.cell)
			if t.chi != null and not b.tiro_noto(u, t.chi).is_empty(): return {type = "shoot", unit = u.id, target = t.chi.id}
			return {type = "guard", unit = u.id} if b.puo_guardia(u) else {}
	return a
