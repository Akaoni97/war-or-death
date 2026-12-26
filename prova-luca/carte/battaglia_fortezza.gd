class_name BattagliaFortezza
extends BattagliaDifendi
## DIFENDI O MUORI con l'albero di sblocco e le tredici difese nuove (Nicholas, 26/12/2026). Numeri: Difendi; sblocchi: AlberoDifese.
##
## Azioni nuove:
##   {type = "sblocca", quale}                      di giorno: spende progetti e apre una difesa
##   {type = "usa_difesa", unit, to, dove}          1 azione: sirena e carica da qualsiasi casella, le altre da accanto. `dove` solo per il mortaio
## Eventi nuovi:
##   sbloccata {quale, progetti}   progetto {quanti, piu}   usa_difesa {unit, quale, to, dove, aperto}   crollo {unit, to}
##   fiammata {to, celle, colpi}   bomba {to, da}   riparate {to, celle}   scorte_finite {quale, to}
##   boom con raggio: lo scoppio di barili, cariche e bombe

const D := Difendi.Difesa

var progetti := 0
var aperte: Dictionary[int, bool] = AlberoDifese.iniziali()
var sirena := {}                                   # {to, dura}: chi sta suonando adesso
var in_volo: Array[Dictionary] = []                # bombe del mortaio che devono ancora cadere: {to, da}
var _riforniti: Dictionary[int, bool] = {}         # chi ha gia preso i colpi dalla cassa, stanotte


static func crea(m: Mappa, tavola: TavolaCarte, sd: int, ruoli: Array) -> BattagliaFortezza:
	var b := BattagliaFortezza.new(tavola, squadra(m, tavola, ruoli), sd, m.casse_carte, Bottino.dove(m))
	if m is MappaAvamposto: b.generatore = (m as MappaAvamposto).GENERATORE
	return b


func giorno() -> int: return pulite + 1
func notte() -> bool: return fase != Fase.PAUSA and not is_over
func quante(q: int) -> int: return _di_tipo([q]).size()
func _raggio(a: Vector2i, b: Vector2i) -> int: return maxi(absi(a.x - b.x), absi(a.y - b.y))


# --- l'albero

func si_sblocca(q: int) -> String: return "si aprono di giorno" if not preparazione() else AlberoDifese.manca(q, aperte, giorno(), progetti)


func _sblocca(q: Variant) -> Array[Dictionary]:
	if not q is int or si_sblocca(q) != "": return []
	progetti -= AlberoDifese.NODI[q].costo; aperte[q] = true
	return [{type = "sbloccata", quale = q, progetti = progetti, seen_by = [0]}]


# --- dove si costruisce

func piena(q: int) -> bool: return Difendi.voce(q).has("massimo") and quante(q) >= Difendi.voce(q).massimo


func dove_difesa(q: int) -> Array[Vector2i]:
	if not aperte.has(q) or piena(q): return []
	# un cancello aperto puo sempre richiudersi: la strada per i morti deve restarci anche allora
	var varchi := _di_tipo([D.CANCELLO]).filter(func(c: Vector2i) -> bool: return difese[c].get("aperto", false)); for c in varchi: board.add_crate(c)
	var out := super(q); for c in varchi: _tav()._crates.erase(c)
	return out if q != D.FOSSA else out.filter(_si_scava)


## La fossa vuole la terra: niente casa, fienile, tetti e trincea.
func _si_scava(c: Vector2i) -> bool: return board.quota(c) == MappaAvamposto.TERRA and not MappaAvamposto.CASA.has_point(c) and not MappaAvamposto.FIENILE.has_point(c)


func _piazza_difesa(q: Variant, to: Variant) -> Array[Dictionary]:
	var ev := super(q, to)
	if ev.is_empty(): return ev
	match q:
		D.BARILE: board.barili[to] = true
		D.TORRE: board.vedette[to] = true
		D.LANCIAFIAMME, D.MORTAIO: difese[to].scorte = Difendi.SCORTE[q]
	return ev


## Quello che i morti possono buttare giu. Il riccio solo i grossi, il cancello solo se e chiuso.
func chiuse() -> Dictionary:
	var out := super(); for c in difese: if difese[c].get("aperto", false): out.erase(c)
	return out


func chiuse_per(z: UnitaZombie) -> Dictionary:
	var out := super(z); if Assedio.manata(z) < Assedio.MANATA_GROSSA: for c in _di_tipo([D.RICCIO]): out.erase(c)
	return out


# --- a chi ci passa

func _passo(u: UnitaCarte, from: Vector2i, ev: Array[Dictionary]) -> bool:
	if not super(u, from, ev): return false
	if u is UnitaZombie and difese.has(u.cell): return _calpesta(u as UnitaZombie, ev)
	return true


## Chi mette il piede su filo, chiodi o fossa. Una volta a turno per morto. Falso: si ferma li.
func _calpesta(z: UnitaZombie, ev: Array[Dictionary]) -> bool:
	var c := z.cell; var d: Dictionary = difese[c]
	if d.tipo not in [D.FILO, D.CHIODI, D.FOSSA] or not _tocca_a(d, z): return true
	d.vita -= 1; ev.append({type = "trappola", quale = d.tipo, to = c, target = z.id, seen_by = [0, 1]})
	match d.tipo:
		D.FILO: z.ap = maxi(0, z.ap - 1); _ferisci(z, Difendi.FILO_DANNO, ev)
		D.CHIODI: _ferisci(z, Difendi.CHIODI_DANNO, ev)
		D.FOSSA: z.ap = 0; _ferisci(z, Difendi.FOSSA_DANNO, ev)
	if d.vita < 1 and difese.has(c): _cade_difesa(c, ev)
	return z.is_alive() and d.tipo != D.FOSSA


func _abbatte(z: UnitaZombie, to: Variant) -> Array[Dictionary]:
	var cavallo: bool = to is Vector2i and difese.has(to) and difese[to].tipo == D.CAVALLO
	var ev := super(z, to); if cavallo and not ev.is_empty(): _ferisci(z, Difendi.CAVALLO_DANNO, ev)
	return ev


func _cade_difesa(c: Vector2i, ev: Array[Dictionary]) -> void:
	var q: int = difese[c].tipo; super(c, ev)
	match q:
		D.BARILE: board.barili.erase(c); _botto(c, Difendi.BARILE_RAGGIO, Difendi.BARILE_DANNO, ev)
		D.TORRE:
			board.vedette.erase(c)
			for u: UnitaCarte in living(0): if u.cell == c: ev.append({type = "crollo", unit = u.id, to = c, seen_by = [0, 1]}); _ferisci(u, Difendi.TORRE_CROLLO, ev)
		D.SIRENA: if sirena.get("to") == c: sirena = {}


# --- scoppi

## Barili, cariche e bombe: male a tutti, vivi e morti, e se `difese_` anche alle difese. I barili vicini saltano a catena.
func _botto(centro: Vector2i, raggio: int, danno: int, ev: Array[Dictionary], difese_ := true) -> void:
	if is_over: return
	ev.append({type = "boom", to = centro, raggio = raggio, seen_by = [0, 1]})
	var zona := Carte.area(centro, raggio, board).filter(func(c: Vector2i) -> bool: return _tav().muri_liberi(centro, c)); var morti: Array[Unit] = []
	for u: UnitaCarte in units:
		if not u.is_alive() or u.cell not in zona: continue
		var x := u.subisci(danno); ev.append({type = "hurt", unit = u.id, damage = x.vita, absorbed = x.scudo, causa = "scoppio", seen_by = [0, 1]})
		if not u.is_alive(): morti.append(u)
	_sul_serio(morti, true); _muoiono(morti, ev)
	for c: Vector2i in zona:
		if is_over: return
		if difese_ and difese.has(c) and difese[c].vita > 0: _colpita(c, danno, NONE, ev)
		elif board.barili.has(c) and not difese.has(c): _scoppia(c, ev)


## Sparato: il barile di Difendi o Muori fa il suo botto, non quello della mappa.
func _scoppia(c: Vector2i, ev: Array[Dictionary]) -> void:
	if difese.has(c) and difese[c].tipo == D.BARILE: _cade_difesa(c, ev)
	else: super(c, ev)


# --- comandi dei soldati

## Perche quel soldato adesso non puo usare quella difesa. "" = puo.
func usabile(u: UnitaCarte, c: Vector2i) -> String:
	if u == null or u.team != 0 or not difese.has(c) or difese[c].tipo not in Difendi.COMANDI: return "non si usa"
	var d := difese[c]
	if is_over or not u.is_alive() or current_team != 0: return "adesso no"
	if d.tipo not in [D.CANCELLO, D.TORRE] and not notte(): return "si usa di notte"
	if d.tipo not in Difendi.DA_LONTANO and not _accanto(u.cell, c): return "bisogna starci accanto"
	match d.tipo:
		D.CANCELLO: if d.get("aperto", false) and _is_occupied(c): return "c'è qualcuno in mezzo"
		D.TORRE: if _is_occupied(c): return "c'è già qualcuno sopra"
		D.SIRENA:
			if d.get("suonata", false): return "ha già suonato, stanotte"
			if not rete().has(c): return "non ha corrente"
		D.MUNIZIONI: if _riforniti.has(u.id): return "ha già preso i suoi colpi, stanotte"
		D.MORTAIO:
			if d.scorte < 1: return "bombe finite"
			if in_volo.any(func(b: Dictionary) -> bool: return b.da == c): return "ha già sparato: aspettate il prossimo turno"
	return "" if u.ap > 0 else "serve un'azione"


## Dove puo cadere la bomba: una casella che la squadra vede, ne troppo vicina ne troppo lontana.
func bersagli_mortaio(c: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for y in board.size.y: for x in board.size.x:
		var a := Vector2i(x, y); var q := (a - c).length_squared()
		if q >= Difendi.MORTAIO_DA ** 2 and q <= Difendi.MORTAIO_A ** 2 and living(0).any(func(u: Unit) -> bool: return board.has_line_of_sight(u.cell, a)): out.append(a)
	return out


func _usa_difesa(u: UnitaCarte, to: Variant, dove: Variant) -> Array[Dictionary]:
	if u == null or not to is Vector2i or usabile(u, to) != "": return []
	var d := difese[to]; var q: int = d.tipo
	if q == D.MORTAIO and (not dove is Vector2i or dove not in bersagli_mortaio(to)): return []
	u.ap -= 1; _gira(u, to); _ricompare(u, "attacco", [] as Array[Dictionary])
	var ev: Array[Dictionary] = [{type = "usa_difesa", unit = u.id, quale = q, to = to, dove = dove if q == D.MORTAIO else to, seen_by = [0, 1]}]
	match q:
		D.CANCELLO:
			d.aperto = not d.get("aperto", false); ev[0].aperto = d.aperto
			if d.aperto: _tav()._crates.erase(to)
			else: board.add_crate(to)
			ev.append_array(_refresh_sight())
		D.TORRE: u.cell = to; u.guardia = false; ev.append_array(_refresh_sight())
		D.SIRENA:
			d.suonata = true; sirena = {to = to, dura = Difendi.SIRENA_TURNI}
			for z: UnitaZombie in living(1): if sente(z): z.meta = to; z.fermo = false
		D.MUNIZIONI: _riforniti[u.id] = true; _prende(u, "colpi", Difendi.MUNIZIONI_COLPI, to, ev)
		D.MORTAIO: d.scorte -= 1; in_volo.append({to = dove, da = to})
		D.CARICA: difese.erase(to); _botto(to, Difendi.CARICA_RAGGIO, Difendi.CARICA_DANNO, ev)
	return ev


func su_torre(u: Unit) -> bool: return board.vedette.has(u.cell)
func mordibili(z: UnitaZombie) -> Array[Unit]: return super(z).filter(func(x: Unit) -> bool: return not su_torre(x))
func agganciabili(z: UnitaZombie) -> Array[Unit]: return super(z).filter(func(x: Unit) -> bool: return not su_torre(x))


## Va dietro alla sirena? Chi punta il generatore e i grossi no.
func sente(z: UnitaZombie) -> bool: return not sirena.is_empty() and Assedio.manata(z) < Assedio.MANATA_GROSSA and not punta_generatore(z)


# --- il turno

## Costruire e aprire una difesa sono cose della squadra, non di un soldato: niente rumore, e nessuno si gira.
func apply(a: Dictionary) -> Array[Dictionary]: return _applica(a) if a.get("type") in ["sblocca", "difesa"] else super(a)


func _applica(a: Dictionary) -> Array[Dictionary]:
	if is_over: return []
	match a.get("type"):
		"sblocca": return _sblocca(a.get("quale"))
		"usa_difesa":
			var prima := _usa_difesa(_ready_unit(a.get("unit")) as UnitaCarte, a.get("to"), a.get("dove")); if not prima.is_empty(): _trappole(prima)
			return prima
	return super(a)


func _sparano_le_torrette(ev: Array[Dictionary]) -> void:
	super(ev); var accese := rete()
	for c: Vector2i in _di_tipo([D.LANCIAFIAMME]): if accese.has(c) and not is_over: _fiammata(c, ev)


## La fila con piu morti, fra le quattro. Dove c'e uno dei vostri non spara.
func fila_di_fuoco(c: Vector2i) -> Array[Vector2i]:
	var meglio: Array[Vector2i] = []; var tanti := 0
	for v in Board.DIRS:
		var fila: Array[Vector2i] = []; var n := 0; var da := c
		for i in Difendi.FIAMMA_LUNGA:
			var a := da + v
			if not board.in_bounds(a) or board.has_wall(da, a) or (board.is_crate(a) and not board.vedette.has(a)): break
			fila.append(a); da = a
		if living(0).any(func(u: Unit) -> bool: return u.cell in fila): continue
		for z in living(1): if z.cell in fila: n += 1
		if n > tanti: tanti = n; meglio = fila
	return meglio


func _fiammata(c: Vector2i, ev: Array[Dictionary]) -> void:
	var fila := fila_di_fuoco(c)
	if fila.is_empty(): return
	difese[c].scorte -= 1; ev.append({type = "fiammata", to = c, celle = fila, colpi = difese[c].scorte, seen_by = [0, 1]})
	for a in caselle_asciutte(fila): _tav().fuoco[a] = maxi(_tav().fuoco.get(a, 0), 2)
	var morti: Array[Unit] = []
	for z: UnitaZombie in living(1):
		if z.cell not in fila or razza(z, Zombie.Tipo.BRUCIATO): continue
		var x := z.subisci(Difendi.FIAMMA_DANNO); ev.append({type = "hurt", unit = z.id, damage = x.vita, absorbed = x.scudo, causa = "fuoco", seen_by = [0, 1]})
		if not z.is_alive(): z.arso = true; morti.append(z)
	_sul_serio(morti, true); _muoiono(morti, ev)
	if difese.has(c) and difese[c].scorte < 1: difese.erase(c); _tav()._crates.erase(c); ev.append({type = "scorte_finite", quale = D.LANCIAFIAMME, to = c, seen_by = [0, 1]})


func caselle_asciutte(fila: Array[Vector2i]) -> Array[Vector2i]: return fila.filter(func(c: Vector2i) -> bool: return not _tav().acqua.has(c))


func _end_turn() -> Array[Dictionary]:
	var ev := super()
	if is_over or current_team != 0: return ev
	if not sirena.is_empty(): sirena.dura -= 1; if sirena.dura < 1: sirena = {}
	var bombe := in_volo.duplicate(); in_volo.clear()
	for b in bombe: ev.append({type = "bomba", to = b.to, da = b.da, seen_by = [0, 1]}); _botto(b.to, Difendi.MORTAIO_RAGGIO, Difendi.MORTAIO_DANNO, ev, false)
	return ev


## L'alba: un progetto, il banco ripara, la notte dopo si ricomincia da capo.
func _incassa(ev: Array[Dictionary]) -> void:
	super(ev)
	for e in ev.duplicate():
		if e.type != "cleared": continue
		progetti += AlberoDifese.A_ORDA; ev.append({type = "progetto", quanti = progetti, piu = AlberoDifese.A_ORDA, seen_by = [0]})
		sirena = {}; in_volo.clear(); _riforniti.clear(); for c in difese: difese[c].erase("suonata"); difese[c].erase("presi")
		for b: Vector2i in _di_tipo([D.BANCO]):
			var fatte := []
			for c: Vector2i in difese:
				if _raggio(b, c) <= Difendi.BANCO_RAGGIO and difese[c].vita < Difendi.voce(difese[c].tipo).vita: difese[c].vita = Difendi.voce(difese[c].tipo).vita; fatte.append(c)
			if not fatte.is_empty(): ev.append({type = "riparate", to = b, celle = fatte, seen_by = [0]})
