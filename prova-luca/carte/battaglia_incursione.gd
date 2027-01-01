class_name BattagliaIncursione
extends BattagliaVetri
## Una manche dell'INCURSIONE, sopra a tutte le altre regole. Numeri: carte/incursione.gd. Le manche le conta la partita (partita/partita_incursione.gd).
## Azione nuova, da davanti alla porta:
##   {type = "porta", unit, to, modo}     modo "piano": in silenzio. "calcio": fa rumore, e chi sta attaccato dietro ha un'azione in meno nel suo turno
## Il terzo modo e la granata: se la porta e nel suo scoppio salta, e ferisce anche chi sta attaccato dall'altra parte.
## Eventi nuovi:
##   porta {unit, from, to, modo, colpiti, seen_by}   unit -1 con modo "salta". colpiti: chi ha preso la porta addosso
##   porta_vista {to, seen_by}                        una squadra si accorge adesso che la porta e aperta
## Niente rifornimenti, arma speciale, cassa speciale e carte a caso: tutto uguale per le due squadre.

var bottino := Carte.Id.GIUBBOTTO                        # cosa c'e nelle due casse di questa manche
var porta_giu := {}                                       # {modo, da}: come e stata aperta e da che casella; vuoto = chiusa
var porta_nota: Array[bool] = [true, true]               # per ogni squadra: la crede ancora chiusa


## schiere: due squadre da quattro ruoli, sei quando si gioca in tre. partenze: come nelle mappe.
static func crea(pulita: Board, sd: int, partenze: Array, casse_mappa: Array, schiere: Array) -> BattagliaIncursione:
	var us: Array[Unit] = []
	for id in IN_SQUADRA * 2:
		var gioca := posto(id) < Incursione.posti()
		var u := UnitaCarte.new(id, lato(id), schiere[lato(id)][posto(id)] if gioca else Unit.Role.ASSAULT, partenze[lato(id)][posto(id)] if gioca else Incursione.PANCHINA)
		if not gioca: u.hp = 0
		us.append(u)
	Vista.schiera(us); return BattagliaIncursione.new(MappaIncursione.chiudi(pulita), us, sd, 0, casse_mappa)


func _init(b: TavolaCarte, us: Array[Unit], sd: int, first := 0, casse_mappa: Array = []) -> void:
	super(b, us, sd, first, casse_mappa)
	soglia = 0; speciale_round = Incursione.ROUND * 9; ferri = 0; bottino = Incursione.BOTTINO[hash([sd, "bottino"]) % Incursione.BOTTINO.size()] as Carte.Id
	for t in 2: mazzi[t].clear(); scarti[t].clear()
	for u: UnitaCarte in units: u.mano.assign(Incursione.MANO if in_campo(u) else [])


## Quelli che giocano. Chi e in panchina e il cane no.
static func in_campo(u: Unit) -> bool: return u.id < IN_SQUADRA * 2 and posto(u.id) < Incursione.posti()


func _dentro(u: UnitaCarte, _to: Vector2i) -> Array[Dictionary]: return _in_mano(u, bottino)
func _rifornisci() -> Array[Dictionary]: return []
func _scorta(_u: UnitaCarte, _to: Vector2i, _ev: Array[Dictionary]) -> void: pass   # quello che si ha basta per tre round
func _posa_arma() -> Array[Dictionary]: return []


# --- la porta

func porta_chiusa() -> bool: return not _tav().barricata(MappaIncursione.PORTA[0], MappaIncursione.PORTA[1]).is_empty()


## La casella dall'altra parte, se l'operatore e davanti alla porta e la puo aprire. NESSUNA se no.
func porta_davanti(u: UnitaCarte) -> Vector2i:
	if not _puo(u) or u.ap < Incursione.COSTO or u is UnitaCane or not porta_chiusa(): return NESSUNA
	var i: int = MappaIncursione.PORTA.find(u.cell); return NESSUNA if i < 0 else MappaIncursione.PORTA[1 - i]


## La casella dietro la porta e le due ai suoi fianchi, lungo il muro.
static func dietro(c: Vector2i) -> Array[Vector2i]: return [c, c + Vector2i.UP, c + Vector2i.DOWN]


func sfondabili(_u: UnitaCarte) -> Array[Vector2i]: return []   # la porta non e una barricata: ha il suo comando


func _fa(a: Dictionary) -> Array[Dictionary]:
	if a.get("type") != "porta": return super(a)
	return [] if is_over else _apri(_ready_unit(a.get("unit")) as UnitaCarte, a.get("to"), a.get("modo"))


func _apri(u: UnitaCarte, to: Variant, modo: Variant) -> Array[Dictionary]:
	if u == null or not to is Vector2i or to == NESSUNA or porta_davanti(u) != to or modo not in [Incursione.PIANO, Incursione.CALCIO]: return []
	u.ap -= Incursione.COSTO; var calcio: bool = modo == Incursione.CALCIO; var nemico := 1 - u.team
	var visto: Array = [0, 1] if calcio or _vede(nemico, to) or _vede(nemico, u.cell) else [u.team]
	var colpiti := []
	if calcio: for x: UnitaCarte in units: if x.is_alive() and x.cell in dietro(to): x.soppresso = true; colpiti.append(x.id)
	_tav().libera([MappaIncursione.PORTA]); porta_giu = {modo = modo, da = u.cell}
	for t: int in visto: porta_nota[t] = false
	var ev: Array[Dictionary] = [{type = "porta", unit = u.id, from = u.cell, to = to, modo = modo, colpiti = colpiti, seen_by = visto}]
	ev.append_array(_refresh_sight())
	if calcio and not _visible[nemico].has(u.id): rumori[nemico][u.cell] = u.id; ev.append({type = "noise", unit = u.id, cell = u.cell, seen_by = [0, 1]})
	return ev


## Lo scoppio non passa i muri: chi sta dietro la porta lo prende dalla porta che gli arriva addosso.
func _esplode(centro: Vector2i) -> Array[Dictionary]:
	var zona := area_granata(centro); var chiusa := porta_chiusa(); var ev := super(centro)
	if not chiusa or porta_chiusa(): return ev
	for t in 2: porta_nota[t] = false
	var oltre: Vector2i = MappaIncursione.PORTA[1] if centro.x < MappaIncursione.PORTA[1].x else MappaIncursione.PORTA[0]
	ev.assign(ev.filter(func(e: Dictionary) -> bool: return e.type not in ["broken", "porta_vista"]))
	var di_qua: Vector2i = MappaIncursione.PORTA[1 - MappaIncursione.PORTA.find(oltre)]; porta_giu = {modo = Incursione.SALTA, da = di_qua}
	var e := {type = "porta", unit = NONE, from = di_qua, to = oltre, modo = Incursione.SALTA, colpiti = [], seen_by = [0, 1]}; ev.push_front(e)
	if is_over: return ev
	var morti := []
	for x: UnitaCarte in units:
		if not x.is_alive() or x.cell in zona or x.cell not in dietro(oltre): continue
		var d := x.subisci(Incursione.SCOPPIO); e.colpiti.append(x.id); ev.append({type = "hurt", unit = x.id, damage = d.vita, absorbed = d.scudo, seen_by = [0, 1]})
		if not x.is_alive(): morti.append(x)
	_muoiono(morti, ev); return ev


## Chi vede una delle due caselle della porta vede anche la porta.
func _refresh_sight() -> Array[Dictionary]:
	var ev := super()
	if porta_nota.size() < 2 or porta_chiusa(): return ev
	for t in 2:
		if porta_nota[t] and MappaIncursione.PORTA.any(func(c: Vector2i) -> bool: return _vede(t, c)):
			porta_nota[t] = false; ev.append({type = "porta_vista", to = MappaIncursione.PORTA[t], seen_by = [t]})
	return ev


# --- fine della manche

func _end_turn() -> Array[Dictionary]:
	if current_team == _first_team or round_number < Incursione.ROUND: return super()
	var saldo := total_hp(0) - total_hp(1); return [_finish(NONE if saldo == 0 else (0 if saldo > 0 else 1))]
