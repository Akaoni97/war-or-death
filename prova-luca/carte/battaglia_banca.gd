class_name BattagliaBanca
extends BattagliaEstrazione
## Le regole di un COLPO del Bottino (Luca, 29/12/2026; nate per la Banca), sopra a quelle dell'Estrazione. Uguali per tutti: numeri e posti li da la classe del colpo (Rapine.qui: Negozietto, Supercolpo, Banca). "Caveau" e la porta chiusa coi sacchi dietro, "breccia" l'altra strada, che fa suonare tutto.
## Azioni: quelle di sempre. "force" sulla porta del caveau la apre con la combinazione (1 azione); sulla breccia toglie le macerie (2 azioni). "search" su un sacco lo prende (1 azione). Un sacco a terra si riprende passandoci sopra, gratis.
## Eventi nuovi:
##   caveau {unit, to}   breccia {to}   sacco {unit, to, da_terra}   sacco_giu {to}   sirena {unit}   rinforzi {chi, lato}

var colpo: GDScript = Rapine.qui                        # che colpo e: tutti i posti li dice lui
var sirena := false
var suona_da := 0                                       # turni nemici cominciati da quando suona
var a_terra_sacchi: Dictionary[Vector2i, int] = {}      # casella -> quanti ne ha lasciati chi e caduto
var _lati: Array = []                                   # da dove arriva ogni ondata
var _arrivi: Array[Dictionary] = []


## La stessa storia, con la combinazione al posto di stavolta.
static func scegli(s: Dictionary, seme: int) -> Dictionary:
	var d := RandomNumberGenerator.new(); d.seed = hash([seme, "combinazione"]); var out := s.duplicate(); out.cella = Rapine.qui.COMBINAZIONE[d.randi_range(0, Rapine.qui.COMBINAZIONE.size() - 1)]; return out


## Esistono dall'inizio, ma fuori dalla mappa.
static func rinforzi(primo: int) -> Array[Unit]:
	var out: Array[Unit] = []
	for o in Rapine.qui.ONDATE.size(): for k: int in int(Rapine.qui.ONDATE[o].quanti):
		var r: Dictionary = Rapine.qui.RINFORZI[k]; var u := UnitaEstrazione.new(primo + out.size(), 1, r.ruolo, Vector2i(-1, -1), Rapine.qui.VITA_NEMICO); _veste(u, [r.arma])
		u.modo = Estrazione.Modo.CACCIATORE; u.gruppo = "rinforzi"; u.ondata = o; u.arrivato = false; out.append(u)
	return out


func _init(b: TavolaCarte, us: Array[Unit], sd: int, s: Dictionary) -> void:
	b.sbarra(colpo.CAVEAU); b.sbarra(colpo.BRECCIA); super(b, us, sd, s)
	var l: Array = colpo.LATI.keys(); var d := RandomNumberGenerator.new(); d.seed = hash([sd, "rinforzi"])
	while not l.is_empty(): _lati.append(l.pop_at(d.randi_range(0, l.size() - 1)))


func caveau_chiuso() -> bool: return board.has_wall(colpo.CAVEAU[0][0], colpo.CAVEAU[0][1])
func breccia_chiusa() -> bool: return board.has_wall(colpo.BRECCIA[0][0], colpo.BRECCIA[0][1])
func aperte() -> bool: return sirena
func sacchi_dentro() -> int: return Estrazione.POSTI.keys().filter(func(c: Vector2i) -> bool: return Estrazione.POSTI[c] == Estrazione.Genere.SACCO and casse[c]).size()
func sacchi_fuori() -> int: return usciti().filter(func(u: UnitaEstrazione) -> bool: return u.sacco).size()
func _tiene(bordi: Array) -> bool: return bordi == colpo.CAVEAU


## Fra quanti turni nemici arrivano i prossimi, e da che lato. Vuoto = non ne arrivano piu, o non suona.
func prossimi() -> Dictionary:
	if sirena: for o in colpo.ONDATE.size(): if colpo.ONDATE[o].dopo > suona_da: return {fra = colpo.ONDATE[o].dopo - suona_da, lato = _lati[o], quanti = colpo.ONDATE[o].quanti}
	return {}


func passo_hud() -> Array:
	if caveau_chiuso() and breccia_chiusa(): return ["DA TROVARE", storia.cosa] if not chiave else ["DA APRIRE", colpo.PAROLE.il]
	var n: int = sacchi_dentro() + a_terra_sacchi.values().reduce(func(a: int, q: int) -> int: return a + q, 0)
	return ["SACCHI DA PRENDERE", str(n)] if n > 0 else ["SACCHI", "TUTTI PRESI"]


func coda_hud() -> String:
	var q := prossimi(); return "" if q.is_empty() else ("RINFORZI ADESSO" if q.fra < 1 else ("RINFORZI FRA 1 TURNO" if q.fra == 1 else "RINFORZI FRA %d TURNI" % q.fra))


func annuncio_hud() -> String: return "ALLARME: USCITE APERTE"


# --- porta del caveau e breccia

static func _e(a: Vector2i, b: Vector2i, bordi: Array) -> bool: return bordi.any(func(x: Array) -> bool: return a in x and b in x)
func e_caveau(a: Vector2i, b: Vector2i) -> bool: return _e(a, b, colpo.CAVEAU)
func e_breccia(a: Vector2i, b: Vector2i) -> bool: return _e(a, b, colpo.BRECCIA)


func sfondabili(u: UnitaCarte) -> Array[Vector2i]:
	return super(u).filter(func(c: Vector2i) -> bool: return (chiave if e_caveau(u.cell, c) else true) and (u.ap >= Banca.FORZA if e_breccia(u.cell, c) else true))


func _sfonda(u: UnitaCarte, to: Variant) -> Array[Dictionary]:
	if u == null or not to is Vector2i or to not in sfondabili(u): return []
	if not e_caveau(u.cell, to):
		var retro := e_breccia(u.cell, to); var via := super(u, to); if retro: u.ap -= Banca.FORZA - Estrazione.SFONDA
		return via
	u.ap -= Banca.APRE; _tav().libera(colpo.CAVEAU); u.verso = to - u.cell
	var ev: Array[Dictionary] = [{type = "caveau", unit = u.id, to = to, seen_by = [0, 1]}]; ev.append_array(_refresh_sight()); return ev


# --- i sacchi

func perche_no(u: UnitaCarte, c: Vector2i) -> String:
	if genere_di(c) != Estrazione.Genere.SACCO or c == storia.cella: return super(u, c)
	return "ne porta già uno" if (u as UnitaEstrazione).sacco else ("tasche piene: il sacco ne occupa una" if not _ci_sta_sacco(u) else "")


func _ci_sta_sacco(u: UnitaEstrazione) -> bool: return not u.sacco and u.mano.size() <= Estrazione.TASCHE - Banca.SACCO_TASCA


func _dentro(u: UnitaCarte, to: Vector2i) -> Array[Dictionary]:
	if genere_di(to) != Estrazione.Genere.SACCO: return super(u, to)
	(u as UnitaEstrazione).sacco = true; var ev: Array[Dictionary] = [{type = "sacco", unit = u.id, to = to, da_terra = false, seen_by = [0, 1]}]; ev.append_array(_suona(u.id)); return ev


func _cade(x: UnitaCarte) -> void:
	var u := x as UnitaEstrazione
	if u.sacco: u.sacco = false; a_terra_sacchi[u.cell] = a_terra_sacchi.get(u.cell, 0) + 1; _arrivi.append({type = "sacco_giu", to = u.cell, seen_by = [0, 1]})
	super(x)


func _riprende(ev: Array[Dictionary]) -> void:
	for u: UnitaEstrazione in living(0):
		if not a_terra_sacchi.has(u.cell) or not _ci_sta_sacco(u): continue
		a_terra_sacchi[u.cell] -= 1; if a_terra_sacchi[u.cell] < 1: a_terra_sacchi.erase(u.cell)
		u.sacco = true; ev.append({type = "sacco", unit = u.id, to = u.cell, da_terra = true, seen_by = [0, 1]})


func esiti() -> Array:
	var out := super(); for i in out.size(): out[i].sacco = out[i].vivo and (units[i] as UnitaEstrazione).sacco
	return out


# --- l'allarme

## Si sbloccano le uscite, si svegliano tutti, e fuori partono i rinforzi.
func _suona(chi := -1) -> Array[Dictionary]:
	if sirena: return []
	sirena = true
	for u: UnitaEstrazione in living(1): svegli[u.id] = true; u.guardia = false
	return [{type = "sirena", unit = chi, seen_by = [0, 1]}]


func apply(a: Dictionary) -> Array[Dictionary]:
	var chiusa := breccia_chiusa(); var ev := super(a)
	if ev.is_empty(): return ev
	if chiusa and not breccia_chiusa(): ev.append({type = "breccia", to = colpo.BRECCIA[0][0], seen_by = [0, 1]}); suona_da = Banca.FRETTA if not sirena else suona_da; ev.append_array(_suona(a.get("unit", -1)))
	ev.append_array(_arrivi); _arrivi.clear()
	if not is_over: _riprende(ev)
	return ev


func _start_team_turn() -> void:
	if current_team == 1 and sirena: suona_da += 1; _entrano()
	super()


func _entrano() -> void:
	for o in colpo.ONDATE.size():
		if colpo.ONDATE[o].dopo != suona_da: continue
		var chi: Array[int] = []; var posti: Array = colpo.LATI[_lati[o]]
		for u: UnitaEstrazione in units.filter(func(x: UnitaEstrazione) -> bool: return x.ondata == o):
			var c := _libera(posti[chi.size() % posti.size()]); if c.x < 0: continue
			u.cell = c; u.casa = c; u.arrivato = true; u.verso = Vector2i(signi(board.size.x / 2 - c.x), 0) if c.x < 2 or c.x > board.size.x - 3 else Vector2i(0, signi(board.size.y / 2 - c.y)); svegli[u.id] = true; chi.append(u.id)
		if not chi.is_empty(): _arrivi.append({type = "rinforzi", chi = chi, lato = _lati[o], seen_by = [0, 1]})
	_refresh_sight()


func _libera(c: Vector2i) -> Vector2i:
	var tutte := Cpu.distances(board, [c] as Array[Vector2i]); var out := Vector2i(-1, -1); var meglio := 999
	for q: Vector2i in tutte: if tutte[q] < meglio and not _is_occupied(q): meglio = tutte[q]; out = q
	return out
