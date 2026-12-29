class_name BattagliaTattica
extends BattagliaCarte
## Trappole, guardia, barili, barricate, rumore, ferite, zaini, fuoco, arma speciale (scelte di Luca, 22/12/2026).
## Sta sopra alle regole delle carte. I numeri sono in Carte.
## Azioni nuove (1 azione dell'operatore, se non detto):
##   {type = "guard", unit}              rinuncia al tiro e spara al primo nemico che gli entra in vista e a tiro (negli zombie anche a chi c'era gia, se si avvicina)
##   {type = "suppress", unit, target}   al posto del tiro: il bersaglio avra un'azione in meno
##   {type = "barrel", unit, to}         al posto del tiro: spara a un barile
##   {type = "disarm", unit, to}         trappola nota accanto; gratis per il Genio
##   {type = "force", unit, to}          2 azioni: butta giu la barricata verso quella casella
##   {type = "bandage", unit}            ferma il proprio sangue
##   {type = "loot", unit, to}           una carta da uno zaino a terra
##   {type = "medica", unit, target}     il Medico cura un compagno accanto quante volte vuole, il Soccorritore di piu ma una volta per turno (Soccorso)
##   {type = "quadro", unit, to}         accanto a un quadro elettrico: spegne o riaccende la sua zona (vedi Quadri)
##   {type = "knife", unit, target}      nemico attaccato: una coltellata per turno, anche dopo lo sparo (vedi Coltello)
##   {type = "react", unit, modo}        si prepara a essere preso di mira: risponde al fuoco o si butta al riparo (vedi Reazione)
##   {type = "move", unit, to, verso}    verso (facoltativo, uno dei quattro lati): da che parte guarda quando arriva. Gratis
##   {type = "gira", unit, verso}         da fermo si gira verso uno dei quattro lati (Vista.GIRA_COSTO)
##   {type = "look", unit}               si guarda attorno: vede in tutte le direzioni (vedi Vista)
## Eventi nuovi:
##   volta {unit, verso}   arrivato, si gira dove gli e stato detto
##   look {unit}   medica {unit, target, amount}   quadro {unit, to, quale, acceso}   knife {unit, target, damage, absorbed, spalle}
##   trap {unit, to, tipo, celle, damage, absorbed}   found {cells}   disarm {unit, to}   guard {unit}
##   suppress {unit, targets}   barrel {unit, to, hit}   boom {to}   force {unit, to}   broken {to}
##   bleed {unit}   bandage {unit}   noise {unit, cell}   loot {unit, to}   weapon {cell}   armed {unit, cell}
##   cover {to, celle, nome, colpi, giu, da}   un riparo colpito; giu = distrutto
##   alarm {}   la barra del rumore e piena (vedi Allarme)   react {unit, modo}   reacted {unit, modo}
##   e hurt porta `causa`: "fuoco" o "sangue"

const NESSUNA := Vector2i(-1, -1)

var _larghi := {}              # centro di uno scoppio piu largo di una granata -> le sue caselle (il filo a strappo)
var trappole: Dictionary[Vector2i, Dictionary] = {}   # casella -> {team, tipo, celle}; un filo sta su piu caselle
var trappole_note: Array[Dictionary] = [{}, {}]       # trappole nemiche scoperte da ogni squadra
var zaini: Dictionary[Vector2i, Array] = {}           # casella -> carte lasciate da chi e caduto
var zaini_noti: Array[Dictionary] = [{}, {}]
var rumori: Array[Dictionary] = [{}, {}]              # caselle sentite da ogni squadra -> chi; durano fino alla fine del suo turno
var arma_cella := NESSUNA                             # l'arma speciale a terra: la vedono tutti
var arma_colpi := 0
var scoperti: Array[Dictionary] = [{}, {}]            # nemici visti in questo turno: restano in vista finche c'e la linea libera
var ricordi: Array[Dictionary] = [{}, {}]             # nemico -> {cella, certo}: dove la squadra lo ha visto l'ultima volta. certo: da allora non ha avuto turni. uscito: e sparito da li nel suo turno
var avvistati: Array[Dictionary] = [{}, {}]           # nemico -> ultima casella dove la squadra lo ha visto
var sbarre_note: Array[Dictionary] = [{}, {}]         # barricate viste da ogni squadra (bordi)

var allarme := 0                                      # rumore fatto finora dalle due squadre (Allarme)
var soglia := Allarme.SOGLIA                           # quanto ne serve; nella Sopravvivenza zombie e un'altra
var primo_turno := 0                                   # azioni a testa nel primo round, per tutte e due le squadre; 0 = quelle di sempre (Inizio)
var sbloccate: Array[Dictionary] = [{guardia = true, soppressione = true, reazione = true}, {guardia = true, soppressione = true, reazione = true}]   # mosse permesse a ogni squadra: le toglie la partita vera, vedi Carriera


## Chi muove per primo, deciso prima di ogni azione (interfaccia/sorteggio.gd).
func comincia(t: int) -> void:
	if t == _first_team: return
	for u in units: u.ap = 0
	_first_team = t; current_team = t; _start_team_turn(); scoperti = [{}, {}]; _refresh_sight()


func _start_team_turn() -> void: super(); accorcia()


## Il primo round di tutte e due le squadre e corto (Inizio). Chi e soppresso perde comunque un'azione, e chi ne ha una in piu di dote comincia come gli altri.
func accorcia() -> void: for u in living(current_team): _accorcia_uno(u)
func _accorcia_uno(u: Unit) -> void:
	if primo_turno > 0 and round_number == 1: u.ap = clampi(u.ap - Unit.MAX_AP + primo_turno, 0, primo_turno)


## Chi entra a partita cominciata, con le azioni di questo round.
func _entra_in_turno(u: Unit) -> void: u.start_turn(); _accorcia_uno(u)


func apply(a: Dictionary) -> Array[Dictionary]:
	if a.get("type") == "move" and a.has("verso") and not (a.verso is Vector2i and a.verso in Board.DIRS): return []
	var ev := _applica(a)
	Allarme.ascolta(self, ev)
	if a.get("type") == "move" and a.has("verso") and not ev.is_empty(): _volta(a, ev)
	if ev.is_empty() or is_over or a.get("type") in ["move", "look", "react", "ordine", "end_turn"]: return ev
	# chi fa qualcosa si gira verso quello che fa
	var u := get_unit(a.unit) as UnitaCarte; var t: Variant = a.get("to"); var chi: Variant = a.get("target")
	if chi is int: t = units[chi].cell
	if t is Vector2i and _gira(u, t): ev.append_array(_refresh_sight())
	return ev


func _applica(a: Dictionary) -> Array[Dictionary]:
	if is_over: return []
	var u := _ready_unit(a.get("unit")) as UnitaCarte; var to: Variant = a.get("to")
	match a.get("type"):
		"guard": return _guardia(u)
		"suppress": return _sopprimi(u, a.get("target"))
		"barrel": return _spara_barile(u, to)
		"disarm": return _disinnesca(a.get("unit"), to)
		"force": return _sfonda(u, to)
		"bandage": return _benda(u)
		"loot": return _fruga(u, to)
		"medica": return _medica(u, a.get("target"))
		"quadro": return _quadro(u, to)
		"knife": return _coltellata(u, a.get("target"))
		"react": return Reazione.prepara(self, u, a.get("modo"))
		"gira": return _si_gira(_ready_unit(a.get("unit")) as UnitaCarte, a.get("verso"))
		"look": return _guardati(get_unit(a.unit) as UnitaCarte if a.get("unit") is int else null)
	return super.apply(a)


func _tav() -> TavolaCarte: return board as TavolaCarte


func _vicina(a: Vector2i, b: Vector2i) -> bool: return a == b or _accanto(a, b)


# --- vista (carte/vista.gd)

func vede(unit: Unit, cell: Vector2i) -> bool:
	var u := unit as UnitaCarte
	return (u.attorno or Vista.guarda(u.cell, u.verso, cell)) and board.si_distingue(u.cell, cell) and board.has_line_of_sight(u.cell, cell)


func _gira(u: UnitaCarte, c: Vector2i) -> bool:
	if not Vista.ATTIVA or u.verso == Vector2i.ZERO or c == u.cell or not u.is_alive() or c - u.cell == u.verso: return false
	u.verso = c - u.cell; return true


## Finito il movimento guarda dove gli e stato detto. Chi e stato fermato per strada resta girato verso cio che lo ha fermato.
func _volta(a: Dictionary, ev: Array[Dictionary]) -> void:
	var u := get_unit(a.unit) as UnitaCarte
	if is_over or u == null or u.cell != a.to or not _gira(u, u.cell + a.verso): return
	ev.append({type = "volta", unit = u.id, verso = a.verso, seen_by = _chi_vede(u)}); ev.append_array(_refresh_sight())


func puo_girarsi(u: UnitaCarte) -> bool:
	return Vista.ATTIVA and u != null and not is_over and u.is_alive() and u.team == current_team and u.ap >= Vista.GIRA_COSTO and u.verso != Vector2i.ZERO


## Guarda gia di la? Allora girarsi non e una mossa.
static func gia_girato(u: UnitaCarte, v: Vector2i) -> bool: return u.verso.x * v.y == u.verso.y * v.x and u.verso.x * v.x + u.verso.y * v.y > 0


func _si_gira(u: UnitaCarte, v: Variant) -> Array[Dictionary]:
	if not puo_girarsi(u) or not v is Vector2i or not v in Board.DIRS or gia_girato(u, v): return []
	u.ap -= Vista.GIRA_COSTO; u.verso = v
	var ev: Array[Dictionary] = [{type = "volta", unit = u.id, verso = v, seen_by = _chi_vede(u)}]; ev.append_array(_refresh_sight()); return ev


func puo_guardarsi(u: UnitaCarte) -> bool:
	return Vista.ATTIVA and u != null and not is_over and u.is_alive() and u.team == current_team and u.ap >= Vista.GUARDA_COSTO and u.verso != Vector2i.ZERO and not u.attorno


## Vede tutto intorno finche resta li, e poi resta girato verso il nemico scoperto piu vicino.
func _guardati(u: UnitaCarte) -> Array[Dictionary]:
	if not puo_guardarsi(u): return []
	u.ap -= Vista.GUARDA_COSTO; u.attorno = true
	var ev: Array[Dictionary] = [{type = "look", unit = u.id, seen_by = _chi_vede(u)}]; var vista := _refresh_sight(); var vicino: Unit = null
	for e in vista:
		if e.type == "spotted" and u.team in e.seen_by and (vicino == null or (units[e.unit].cell - u.cell).length_squared() < (vicino.cell - u.cell).length_squared()): vicino = units[e.unit]
	if vicino != null: _gira(u, vicino.cell)
	ev.append_array(vista); return ev


func _ancora_visto(t: int, e: Unit) -> bool:
	return t == current_team and scoperti[t].has(e.id) and living(t).any(func(u: Unit) -> bool: return board.si_distingue(u.cell, e.cell) and board.has_line_of_sight(u.cell, e.cell))


## Uno sparo dal buio non dice chi e stato, ma si sente da dove.
func _sparo_sentito(u: Unit, ev: Array[Dictionary], muto := false) -> void:
	var t := 1 - u.team
	if muto or not Vista.ATTIVA or _visible[t].has(u.id): return
	rumori[t][u.cell] = u.id; ev.append({type = "noise", unit = u.id, cell = u.cell, sparo = true, seen_by = [t]})


## Le armi silenziate: dal buio non le sente nessuno, e non riempiono la barra dell'allarme.
func _muto(u: UnitaCarte) -> bool: return u.imbracciata().muta


# --- trappole

func _evita(unit: Unit) -> Array: return trappole_note[unit.team].keys()


func trappola_di(team: int, c: Vector2i) -> bool: return trappole.has(c) and trappole[c].team == team


## Trappole nemiche gia scoperte che l'operatore puo disinnescare. Al Genio non serve avere azioni.
func disinnescabili(u: UnitaCarte) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if u == null or is_over or not u.is_alive() or u.team != current_team or (u.ap < 1 and u.role != Unit.Role.ENGINEER): return out
	for c: Vector2i in trappole_note[u.team]: if _accanto(u.cell, c): out.append(c)
	return out


func _togli_trappola(c: Vector2i) -> void:
	for x: Vector2i in trappole[c].celle: trappole.erase(x); for t in 2: trappole_note[t].erase(x)


## Il filo: fino a 3 caselle in fila, di traverso rispetto a chi lo tende.
func caselle_filo(da: Vector2i, c: Vector2i) -> Array[Vector2i]:
	var avanti := c - da; var fianco := Vector2i(avanti.y, avanti.x); var out: Array[Vector2i] = [c]
	for s in [1, -1]:
		var n: Vector2i = c + fianco * s
		if out.size() < Carte.FILO_LARGO and _posabile(n) and not board.has_wall(c, n): out.append(n)
	return out


## Dove arriva lo scoppio di un filo: una granata su ognuna delle sue caselle, tutta insieme. Filo intero = 5x3.
func zona_filo(celle: Array) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for q: Vector2i in celle: for c in super.area_granata(q): if c not in out: out.append(c)
	return out


func area_granata(centro: Vector2i) -> Array[Vector2i]:
	if not _larghi.has(centro): return super(centro)
	var out: Array[Vector2i] = []; out.assign(_larghi[centro]); return out


## Casella che salta in aria insieme a un filo della squadra.
func sotto_filo(team: int, c: Vector2i) -> bool:
	for q in trappole: if trappole[q].team == team and trappole[q].tipo == Carte.Id.FILO and maxi(absi(q.x - c.x), absi(q.y - c.y)) <= Carte.RAGGIO_AREA and _tav().muri_liberi(q, c): return true
	return false


## Rompe, spinge e ferisce come una granata: e la stessa strada, solo con piu caselle.
func _salta_filo(celle: Array, ev: Array[Dictionary]) -> void:
	var c: Vector2i = celle[0]   # quella di mezzo: vedi caselle_filo
	_larghi[c] = zona_filo(celle); ev.append({type = "boom", to = c, celle = celle, seen_by = [0, 1]}); ev.append_array(_esplode(c)); _larghi.erase(c)


func _posabile(c: Vector2i) -> bool: return board.is_walkable(c) and not _is_occupied(c) and not trappole.has(c)


## Le trappole nemiche che non conosce non si possono scartare senza tradirle: la casella resta buona, vedi _gioca.
func _piazzabile(u: UnitaCarte, c: Vector2i) -> bool:
	return board.is_walkable(c) and _accanto(u.cell, c) and not _is_occupied(c) and not trappola_di(u.team, c) and not trappole_note[u.team].has(c)


func _scopri(u: UnitaCarte) -> Array[Dictionary]:
	var nuove: Array[Vector2i] = []
	for c in trappole:
		if trappole[c].team != u.team and not trappole_note[u.team].has(c) and _accanto(u.cell, c):
			for x: Vector2i in trappole[c].celle: if x not in nuove: nuove.append(x)
	if nuove.is_empty(): return []
	for x in nuove: trappole_note[u.team][x] = true
	return [{type = "found", cells = nuove, seen_by = [u.team]}]


func _disinnesca(id: Variant, to: Variant) -> Array[Dictionary]:
	var u: UnitaCarte = get_unit(id) as UnitaCarte if id is int else null
	if not to is Vector2i or to not in disinnescabili(u): return []
	if u.role != Unit.Role.ENGINEER: u.ap -= 1
	_togli_trappola(to)
	return [{type = "disarm", unit = u.id, to = to, seen_by = _chi_vede(u)}]


# --- carte nuove

func bersagli(u: UnitaCarte, id: int) -> Array[Vector2i]:
	if id not in [Carte.Id.CLAYMORE, Carte.Id.FILO, Carte.Id.BARRICATA]: return super(u, id)
	var out: Array[Vector2i] = []
	if not _puo(u): return out
	match id:
		Carte.Id.CLAYMORE: for c in Carte.area(u.cell, 1, board): if _piazzabile(u, c): out.append(c)
		Carte.Id.FILO: for d in Board.DIRS: if _piazzabile(u, u.cell + d): out.append(u.cell + d)
		Carte.Id.BARRICATA: for d in Board.DIRS: if not _tav().varco(u.cell, u.cell + d, Carte.BARRICATA_LARGA).is_empty(): out.append(u.cell + d)
	return out


func _gioca(unit_id: Variant, pos: Variant, to: Variant) -> Array[Dictionary]:
	var u := _ready_unit(unit_id) as UnitaCarte
	var id := u.carta(pos) if u != null and pos is int else -1
	var trappola := id == Carte.Id.CLAYMORE or id == Carte.Id.FILO
	# li sotto ce n'e gia una nemica: la trova, e tiene carta e azione
	if trappola and to is Vector2i and to in bersagli(u, id) and trappole.has(to):
		var celle: Array[Vector2i] = []; celle.assign(trappole[to].celle)
		for x in celle: trappole_note[u.team][x] = true
		return [{type = "found", cells = celle, seen_by = [u.team]}]
	var ev := super(unit_id, pos, to)
	if ev.is_empty(): return ev
	match id:
		Carte.Id.CLAYMORE, Carte.Id.FILO:
			ev[0].seen_by = [u.team]   # il nemico non lo sa, nemmeno se lo sta guardando
			var celle: Array[Vector2i] = [to]
			if id == Carte.Id.FILO: celle = caselle_filo(u.cell, to)
			var t := {team = u.team, tipo = id, celle = celle}
			for c in celle: trappole[c] = t
		Carte.Id.MOLOTOV:
			ev[0].seen_by = [0, 1]
			for c in caselle_fuoco(to): _tav().fuoco[c] = Carte.MOLOTOV_ROUND * 2
		Carte.Id.BARRICATA:
			ev[0].seen_by = [0, 1]; _tav().sbarra(_tav().varco(u.cell, to, Carte.BARRICATA_LARGA)); ev.append_array(_refresh_sight())
		Carte.Id.KIT: for e in ev: if e.type == "heal": (units[e.unit] as UnitaCarte).sangue = 0
	return ev


func caselle_fuoco(centro: Vector2i) -> Array[Vector2i]: return area_granata(centro).filter(func(c: Vector2i) -> bool: return board.is_walkable(c))


func _dardo(u: UnitaCarte, id: Variant) -> Array[Dictionary]:
	var ev := super(u, id)
	if not ev.is_empty(): (units[ev[0].target] as UnitaCarte).sangue = 0
	return ev


func _rianima(u: UnitaCarte, id: Variant) -> Array[Dictionary]:
	var ev := super(u, id)
	if not ev.is_empty(): _raccogli(units[ev[0].target], ev)
	return ev


# --- movimento: trappole, fuoco, guardie, rumore

func _move(unit: Unit, to: Variant) -> Array[Dictionary]:
	if unit == null or not to is Vector2i: return []
	var u := unit as UnitaCarte; var path := Board.path_to(to, reachable(u))
	if path.is_empty(): return []
	if Andatura.vale(u): var come := Andatura.quale(path.size(), passo_di(u)); Andatura.parte(u, come, come == Andatura.Passo_.CORSA and u.scatto > 0, fatica_di(u))
	u.ap -= 1; u.scatto = 0; u.mosse += 1
	var ev: Array[Dictionary] = []; var nemico := 1 - u.team
	for cell in path:
		if _is_occupied(cell): break   # un nemico scoperto strada facendo: ci si ferma prima
		var from := u.cell; var was_seen := _visible[nemico].has(u.id); u.attorno = false; _gira_passo(u, from, cell); u.cell = cell
		var vista := _refresh_sight(); var step := {type = "step", unit = u.id, from = from, to = cell, seen_by = [u.team]}
		if was_seen and _visible[nemico].has(u.id): step.seen_by.append(nemico)
		ev.append(step); ev.append_array(vista)
		if not _passo(u, from, ev): break
	if is_over or not u.is_alive(): return ev
	ev.append_array(_scopri(u))
	if Passo.si_sente(u):
		var sentito := not _visible[nemico].has(u.id) and living(nemico).any(func(x: Unit) -> bool: return (x.cell - u.cell).length_squared() <= Carte.RUMORE_RAGGIO ** 2)
		if sentito: rumori[nemico][u.cell] = u.id
		ev.append({type = "noise", unit = u.id, cell = u.cell, seen_by = [0, 1] if sentito else [u.team]})
	return ev


func _gira_passo(u: UnitaCarte, from: Vector2i, to: Vector2i) -> void: if u.verso != Vector2i.ZERO: u.verso = to - from


## Cosa succede entrando in una casella. Falso: il movimento finisce qui.
func _passo(u: UnitaCarte, from: Vector2i, ev: Array[Dictionary]) -> bool:
	var avanti := true
	_raccogli(u, ev)
	if trappola_di(1 - u.team, u.cell):
		var t := trappole[u.cell]; _togli_trappola(u.cell); avanti = false
		var filo: bool = t.tipo == Carte.Id.FILO; var d := {vita = 0, scudo = 0} if filo else u.subisci(Carte.CLAYMORE_DANNO)
		ev.append({type = "trap", unit = u.id, to = u.cell, tipo = t.tipo, celle = t.celle, damage = d.vita, absorbed = d.scudo, seen_by = [0, 1]})
		if filo:
			var qui := u.cell; _salta_filo(t.celle, ev)
			if is_over or not u.is_alive() or u.cell != qui: return false   # dove e volato ha gia fatto i conti (_atterra, _finisce_li)
	if u.is_alive() and _tav().fuoco.has(u.cell) and not _tav().fuoco.has(from): _brucia(u, ev)
	if not u.is_alive(): _muoiono([u], ev); return false
	for g: UnitaCarte in living(1 - u.team):
		if g.guardia and _sorveglia(g, u.cell) and _fa_scattare(g, u, from) and not _sfugge(g.team, u):
			_colpo_di_guardia(g, u, ev)
			if not u.is_alive(): return false
	return avanti


func _a_tiro(u: Unit, c: Vector2i) -> bool: return board.a_gittata(u.cell, c, u.gittata()) and board.has_line_of_sight(u.cell, c)


func _sorveglia(g: UnitaCarte, c: Vector2i) -> bool: return Vista.cono(g.cell, g.verso, c) and _a_tiro(g, c)


## Chi fa scattare la guardia: chi entra adesso nella zona sorvegliata. Contro i morti basta che si avvicini (battaglia_zombie.gd).
func _fa_scattare(g: UnitaCarte, _u: UnitaCarte, from: Vector2i) -> bool: return not _sorveglia(g, from)
func guardia_larga() -> bool: return false


func _brucia(u: UnitaCarte, ev: Array[Dictionary]) -> void:
	var d := u.subisci(Carte.MOLOTOV_DANNO); ev.append({type = "hurt", unit = u.id, damage = d.vita, absorbed = d.scudo, causa = "fuoco", seen_by = _chi_vede(u)})


## Cadono fuori da uno scontro diretto. La partita puo finire anche in pareggio.
func _muoiono(chi: Array, ev: Array[Dictionary]) -> void:
	if chi.is_empty(): return
	for x: UnitaCarte in chi: _cade(x); ev.append({type = "eliminated", unit = x.id, seen_by = [0, 1]})
	ev.append_array(_refresh_sight()); var a := living(0).is_empty(); var b := living(1).is_empty()
	if a or b: ev.append(_finish(NONE if a and b else (1 if a else 0)))


# --- tiri

func tiro_noto(unit: Unit, target: Unit) -> Dictionary:
	var p := super(unit, target)
	if p.is_empty(): return p
	var u := unit as UnitaCarte
	var riparo := board.is_covered(target.cell, u.cell) and not u.perforante
	p.incrociato = riparo and _incrociato(u, target as UnitaCarte)
	if p.incrociato and not u.mira: p.chance = Tiro.percento(board, u.cell, target.cell, arma_in_mano(u), gittata(u), true)   # preso ai fianchi, il riparo non lo copre
	p.pieno = not riparo or p.incrociato; p.spalle = Passante.alle_spalle(self, u, target) > 0
	p.damage = _danno(u, p.pieno) + Passante.alle_spalle(self, u, target); return p


func motivi_tiro(u: Unit, t: Unit) -> Array:
	return super(u, t) if (u as UnitaCarte).mira or not tiro_noto(u, t).get("incrociato", false) else Tiro.motivi(board, u.cell, t.cell, arma_in_mano(u), gittata(u), true)


## Il nemico dietro che questo tiro trapasserebbe, se chi spara lo vede. Per l'anteprima e per la CPU.
func trapassato(u: UnitaCarte, t: UnitaCarte) -> UnitaCarte:
	var p := tiro_noto(u, t); var x := Passante.secondo(self, u, t) if p.get("pieno", false) else null
	return x if x != null and _visible[u.team].has(x.id) else null


## Il colpo e passato dal primo: ferisce subito quello dietro.
func _trapassa(x: UnitaCarte, ev: Array[Dictionary], dove: int) -> void:
	var d := x.subisci(Passante.DANNO); ev.insert(dove, {type = "hurt", unit = x.id, damage = d.vita, absorbed = d.scudo, trapassa = true, seen_by = _chi_vede(x)})


func _danno(u: UnitaCarte, pieno: bool) -> int:
	return u.imbracciata().danno if pieno else u.imbracciata().coperto


## Un compagno gli ha gia sparato in questo turno dal lato opposto.
func _incrociato(u: UnitaCarte, t: UnitaCarte) -> bool:
	return t.tiri_da.any(func(q: Array) -> bool: var a: Vector2i = q[1] - t.cell; var b := u.cell - t.cell; return q[0] != u.id and a.x * b.x + a.y * b.y < 0)


func _shoot(unit: Unit, target_id: Variant) -> Array[Dictionary]:
	if unit == null or not target_id is int: return []
	var u := unit as UnitaCarte; var t := get_unit(target_id) as UnitaCarte
	if t == null or preview_shot(u, t).is_empty(): return []
	var prima := Reazione.si_butta(self, u, t); var p := preview_shot(u, t); var x := Passante.secondo(self, u, t) if p.get("pieno", false) and (t.giubbotto < 1 or u.perforante) else null; var muto := _muto(u); var ev := super(unit, target_id)
	if ev.is_empty(): return ev
	if muto: ev[0].muto = true
	u.arma = maxi(0, u.arma - 1); ev[0].incrociato = p.incrociato; ev[0].spalle = p.spalle; t.tiri_da.append([u.id, u.cell]); _rovina(t.cell, u.cell, ev, 1); _ferisce(t, p.damage, ev, 1)
	if x != null and ev[0].hit:
		_trapassa(x, ev, 1)
		if not x.is_alive(): _muoiono([x], ev)
	_sparo_sentito(u, ev, muto); Reazione.risponde(self, u, t, ev); prima.append_array(ev); return prima


## Un colpo pieno andato a segno puo aprire una ferita. Lo scudo la evita.
func _ferisce(t: UnitaCarte, danno: int, ev: Array[Dictionary], dove: int) -> void:
	if not t.is_alive() or danno < DAMAGE or ev[dove - 1].damage < 1 or _rng.randi_range(1, 100) > Carte.SANGUE_PERCENTO: return
	t.sangue = Carte.SANGUE_TURNI; ev.insert(dove, {type = "bleed", unit = t.id, seen_by = [0, 1]})


func puo_guardia(u: UnitaCarte) -> bool: return _puo(u) and sbloccate[u.team].has("guardia") and not u.has_shot and u.reazione == 0 and not (Andatura.vale(u) and u.andatura == Andatura.Passo_.CORSA)   # chi arriva di corsa non ha l'arma in spalla


func _guardia(u: UnitaCarte) -> Array[Dictionary]:
	if not puo_guardia(u): return []
	u.ap -= 1; u.has_shot = true; u.guardia = true
	return [{type = "guard", unit = u.id, seen_by = _chi_vede(u)}]


## Il tiro fatto nel turno dell'altro. modo: "guardia" o "reazione", per chi lo mostra.
func _colpo_di_guardia(g: UnitaCarte, t: UnitaCarte, ev: Array[Dictionary], percento := Carte.GUARDIA_PERCENTO, modo := "guardia") -> void:
	g.guardia = false; var muto := _muto(g)
	var pieno := not board.is_covered(t.cell, g.cell); var x := Passante.secondo(self, g, t) if pieno and t.giubbotto < 1 else null
	var danno := _danno(g, pieno) + Passante.alle_spalle(self, g, t); var spalle := Passante.alle_spalle(self, g, t) > 0; g.arma = maxi(0, g.arma - 1)
	if t.giubbotto > 0: danno = DAMAGE_COVERED
	var hit := _rng.randi_range(1, 100) <= Tiro.al_volo(board, g.cell, t.cell, g.mano_ferma(percento) + Andatura.mira(g), gittata(g)); var d := t.subisci(danno) if hit else {vita = 0, scudo = 0}
	ev.append({type = "shot", unit = g.id, target = t.id, hit = hit, damage = d.vita, absorbed = d.scudo, spalle = spalle, seen_by = [0, 1]}); ev[-1][modo] = true; ev[-1].muto = muto
	var dopo := ev.size()
	if t.is_alive(): _ferisce(t, danno, ev, dopo)
	_rovina(t.cell, g.cell, ev, dopo)
	if _gira(g, t.cell): ev.append_array(_refresh_sight())
	if x != null and hit: _trapassa(x, ev, dopo)
	_sparo_sentito(g, ev, muto)
	_muoiono([t, x].filter(func(q: UnitaCarte) -> bool: return q != null and not q.is_alive()), ev)


func sopprimibili(u: UnitaCarte) -> Array[Unit]:
	if not _puo(u) or not sbloccate[u.team].has("soppressione"): return []
	return visible_enemies(u.team).filter(func(f: UnitaCarte) -> bool: return not f.soppresso and not tiro_noto(u, f).is_empty())


## Chi viene soppresso scegliendo quel bersaglio: il Pesante ne prende anche uno accanto.
func soppressi(u: UnitaCarte, t: UnitaCarte) -> Array[Unit]:
	var out: Array[Unit] = [t]
	if u.role == Unit.Role.HEAVY:
		for f: UnitaCarte in visible_enemies(u.team):
			var d := (f.cell - t.cell).abs()
			if f != t and not f.soppresso and maxi(d.x, d.y) == 1 and board.has_line_of_sight(u.cell, f.cell): out.append(f); break
	return out


func _sopprimi(u: UnitaCarte, id: Variant) -> Array[Dictionary]:
	if u == null or not id is int: return []
	var t := get_unit(id) as UnitaCarte
	if t == null or t not in sopprimibili(u): return []
	u.ap -= 1; u.has_shot = true; var chi := soppressi(u, t)
	for f: UnitaCarte in chi: f.soppresso = true
	var ev: Array[Dictionary] = [{type = "suppress", unit = u.id, targets = chi.map(func(f: Unit) -> int: return f.id), muto = _muto(u), seen_by = [0, 1]}]
	for f: UnitaCarte in chi: _rovina(f.cell, u.cell, ev, ev.size())
	return ev


# --- ripari che si distruggono

## Ogni attacco contro chi sta dietro rovina il riparo, a segno o no. Il colpo appena sparato trova ancora la copertura: vale dal prossimo.
func _rovina(bersaglio: Vector2i, da: Vector2i, ev: Array[Dictionary], dove: int) -> void:
	for o in board.ripari(bersaglio, da): o.colpi += 1; ev.insert(dove, _cede(o, da, o.colpi >= Carte.RIPARO_REGGE)); dove += 1


func _cede(o: Dictionary, da: Vector2i, giu: bool) -> Dictionary:
	if giu: _tav().abbatti(o)
	return {type = "cover", to = o.celle[0], celle = o.celle, nome = o.nome, colpi = o.colpi, giu = giu, da = da, seen_by = [0, 1]}


# --- barili, esplosioni, barricate

## Come preview_shot, per un barile.
func tiro_barile(u: UnitaCarte, c: Vector2i) -> Dictionary:
	if not _puo(u) or u.has_shot or not board.barili.has(c) or not _a_tiro(u, c): return {}
	return {chance = _mira_cosa(u, c), damage = Carte.BARILE_DANNO}


## Quanto prende una cosa ferma: barili, benzina, telecamere, torrette.
func _mira_cosa(u: UnitaCarte, c: Vector2i) -> int: return maxi(Tiro.cosa(board, u, c), Carte.MIRA_PERCENTO if u.mira else 0)


func _spara_barile(u: UnitaCarte, to: Variant) -> Array[Dictionary]:
	if u == null or not to is Vector2i: return []
	var p := tiro_barile(u, to)
	if p.is_empty(): return []
	u.ap -= 1; u.has_shot = true; u.mira = false; u.perforante = false
	var hit := _rng.randi_range(1, 100) <= int(p.chance)
	var ev: Array[Dictionary] = [{type = "barrel", unit = u.id, to = to, hit = hit, muto = _muto(u), seen_by = [0, 1]}]
	if hit: _scoppia(to, ev)
	return ev


func _scoppia(c: Vector2i, ev: Array[Dictionary]) -> void:
	_tav().togli_barile(c); ev.append({type = "boom", to = c, seen_by = [0, 1]}); ev.append_array(_esplode(c))


## Una barricata che nessuno scoppio butta giu: il caveau della Banca.
func _tiene(_bordi: Array) -> bool: return false


## Granate e barili distruggono i ripari che si rompono, buttano giu le barricate e fanno saltare gli altri barili vicini.
func _esplode(centro: Vector2i) -> Array[Dictionary]:
	var zona := area_granata(centro); var ev := super(centro); var giu := false
	for k: Vector3i in _tav().barricate.keys():
		if not _tav().barricate.has(k): continue
		var bordi: Array = _tav().barricate[k]
		if not _tiene(bordi) and bordi.any(func(b: Array) -> bool: return b[0] in zona or b[1] in zona): _tav().libera(bordi); giu = true; ev.append({type = "broken", to = bordi[0][0], seen_by = [0, 1]})
	if giu: ev.append_array(_refresh_sight())
	for c in zona: if board.rompibili.has(c): ev.append(_cede(board.rompibili[c], centro, true))
	for c in zona: if not is_over and board.barili.has(c): _scoppia(c, ev)
	return ev


## Col piede di porco si fa leva: porte a chiave e barricate vengono giu prima.
func ha_piede(_u: Unit) -> bool: return false
func costo_sfonda(u: Unit) -> int: return Arsenale.FORZA if ha_piede(u) else Carte.SFONDA_COSTO


## Quanto fa da vicino con quello che ha in mano, se niente lo ferma.
func lama_piena(u: UnitaCarte, t: UnitaCarte) -> int: return Coltello.pieno(u, t)


func sfondabili(u: UnitaCarte) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if _puo(u) and u.ap >= costo_sfonda(u): for d in Board.DIRS: if not _tav().barricata(u.cell, u.cell + d).is_empty(): out.append(u.cell + d)
	return out


func _sfonda(u: UnitaCarte, to: Variant) -> Array[Dictionary]:
	if u == null or not to is Vector2i or to not in sfondabili(u): return []
	u.ap -= costo_sfonda(u); _tav().libera(_tav().barricata(u.cell, to))
	var ev: Array[Dictionary] = [{type = "force", unit = u.id, to = to, seen_by = [0, 1]}]; ev.append_array(_refresh_sight()); return ev


# --- ferite, zaini, arma speciale

func _benda(u: UnitaCarte) -> Array[Dictionary]:
	if u == null or u.sangue < 1: return []
	u.ap -= 1; u.sangue = 0
	return [{type = "bandage", unit = u.id, seen_by = _chi_vede(u)}]


func accoltellabili(u: UnitaCarte) -> Array[Unit]:
	if not _puo(u) or u.ap < Coltello.COSTO or u.accoltellato: return []
	return visible_enemies(u.team).filter(func(x: Unit) -> bool: return _vicina(u.cell, x.cell))


func _coltellata(u: UnitaCarte, id: Variant) -> Array[Dictionary]:
	if u == null or not id is int: return []
	var t := get_unit(id) as UnitaCarte
	if t == null or t not in accoltellabili(u): return []
	u.ap -= Coltello.COSTO; u.accoltellato = true
	var spalle := Coltello.di_sorpresa(u, t); var d := t.subisci(Coltello.danno(u, t))
	var ev: Array[Dictionary] = [{type = "knife", unit = u.id, target = t.id, damage = d.vita, absorbed = d.scudo, spalle = spalle, seen_by = [0, 1]}]
	_gira(u, t.cell); _gira(t, u.cell)   # chi la prende si volta
	if t.is_alive(): ev.append_array(_refresh_sight())
	else: _muoiono([t], ev)
	return ev


## I quadri che l'operatore puo toccare, come posti nella lista della mappa.
func quadri_vicini(u: UnitaCarte) -> Array[int]:
	var out: Array[int] = []
	if not _puo(u) or u.ap < Quadri.COSTO: return out
	for i in board.quadri.size(): if _vicina(u.cell, board.quadri[i].cella): out.append(i)
	return out


## Le luci le vedono tutti cambiare; chi e stato, solo chi lo vede.
func _quadro(u: UnitaCarte, to: Variant) -> Array[Dictionary]:
	if u == null or not to is Vector2i: return []
	for i in quadri_vicini(u):
		if board.quadri[i].cella != to: continue
		u.ap -= Quadri.COSTO; var ev: Array[Dictionary] = [{type = "quadro", unit = u.id, to = to, quale = i, acceso = _tav().gira_quadro(i), seen_by = [0, 1]}]
		ev.append_array(_refresh_sight()); return ev
	return []


## Compagni accanto al Medico o al Soccorritore che hanno perso vita o sangue. Non serve un dardo.
func medicabili(u: UnitaCarte) -> Array[Unit]:
	if not _puo(u) or not Soccorso.rianima(u) or Soccorso.ha_dato(u): return []
	return living(u.team).filter(func(x: UnitaCarte) -> bool: return x != u and (x.hp < x.max_hp or x.sangue > 0) and _accanto(u.cell, x.cell))


func _medica(u: UnitaCarte, id: Variant) -> Array[Dictionary]:
	if u == null or not id is int: return []
	var x := get_unit(id) as UnitaCarte
	if x == null or x not in medicabili(u): return []
	u.ap -= 1; u.medicato = true; x.sangue = 0; var cura := mini(Soccorso.a_mano(u), x.max_hp - x.hp); x.hp += cura
	return [{type = "medica", unit = u.id, target = x.id, amount = cura, seen_by = _chi_vede(x)}]


func frugabili(u: UnitaCarte) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if not _puo(u) or u.mano.size() >= Carte.MANO_MASSIMA: return out
	for c in zaini: if zaini_noti[u.team].has(c) and _vicina(u.cell, c) and (c == u.cell or not _is_occupied(c)): out.append(c)
	return out


func _fruga(u: UnitaCarte, to: Variant) -> Array[Dictionary]:
	if u == null or not to is Vector2i or to not in frugabili(u): return []
	u.ap -= 1; var id: int = zaini[to].pop_back(); u.mano.append(id)
	if zaini[to].is_empty(): zaini.erase(to)
	_guarda_zaini()
	return [{type = "loot", unit = u.id, to = to, seen_by = _chi_vede(u)}, {type = "drew", team = u.team, unit = u.id, id = id, seen_by = [u.team]}]


## Chi cade lascia a terra le sue carte e l'arma speciale.
func _cade(x: UnitaCarte) -> void:
	if not x.mano.is_empty():
		if not zaini.has(x.cell): zaini[x.cell] = []
		zaini[x.cell].append_array(x.mano); x.mano.clear(); zaini_noti[x.team][x.cell] = true
	if x.arma > 0: arma_cella = x.cell; arma_colpi = x.arma; x.arma = 0
	x.sangue = 0; x.guardia = false; x.reazione = 0; x.soppresso = false; x.tiri_da.clear(); super(x)


func _guarda_zaini() -> void:
	for t in 2:
		for c: Vector2i in zaini: if not zaini_noti[t].has(c) and _vede(t, c): zaini_noti[t][c] = true
		for c: Vector2i in zaini_noti[t].keys(): if not zaini.has(c) and _vede(t, c): zaini_noti[t].erase(c)


func _refresh_sight() -> Array[Dictionary]:
	var ev := super(); _guarda_zaini(); _guarda_barricate(); _ricorda()
	for t in 2:
		for id: int in _visible[t]:
			avvistati[t][id] = units[id].cell
			if t == current_team: scoperti[t][id] = true
	return ev


## Nel turno del nemico ogni ricordo diventa incerto, che si muova o no: il segno non deve fare la spia.
func _ricorda() -> void:
	for t in 2:
		var r := ricordi[t]
		for id: int in _visible[t]: r[id] = {cella = units[id].cell, certo = true}
		for id: int in r.keys():
			if _visible[t].has(id): continue
			if not units[id].is_alive(): r.erase(id)
			elif _vede(t, r[id].cella):
				if r[id].certo and current_team != t: r[id].certo = false; r[id].uscito = true   # se n'e andato sotto gli occhi della squadra: il segno resta per un turno
				elif not r[id].has("uscito"): r.erase(id)
			elif current_team != t: r[id].certo = false


func _guarda_barricate() -> void:
	var tav := _tav()
	for t in 2:
		for k in sbarre_note[t].keys(): if not tav.barricate.has(k): sbarre_note[t].erase(k)
		for k in tav.barricate: if not sbarre_note[t].has(k) and tav.barricate[k].any(func(b: Array) -> bool: return _vede(t, b[0]) or _vede(t, b[1])): sbarre_note[t][k] = true


## La barra dell'allarme ascolta? (BattagliaDeathmatch)
func conta_rumore() -> bool: return true


func _ora_dell_arma() -> bool: return current_team == _first_team and round_number == Carte.ARMA_ROUND


## Al centro, a distanza pari dalle due partenze.
func _posa_arma() -> Array[Dictionary]:
	var buone: Array = _posti.keys().filter(func(c: Vector2i) -> bool: return absi(_posti[c]) <= 1 and board.is_walkable(c) and not _is_occupied(c) and not trappole.has(c))
	if buone.is_empty(): return []
	var mezzo := Vector2(board.size - Vector2i.ONE) / 2; var lontano := func(c: Vector2i) -> float: return (Vector2(c) - mezzo).length()
	var minimo: float = buone.map(lontano).min(); buone = buone.filter(func(c: Vector2i) -> bool: return lontano.call(c) <= minimo + 1.5)
	arma_cella = buone[_rng.randi_range(0, buone.size() - 1)]; arma_colpi = Carte.ARMA_COLPI
	return [{type = "weapon", cell = arma_cella, seen_by = [0, 1]}]


## Ci si passa sopra e la si prende, senza spendere azioni.
func _raccogli(u: UnitaCarte, ev: Array[Dictionary]) -> void:
	if arma_cella != u.cell: return
	u.arma = arma_colpi; arma_colpi = 0; arma_cella = NESSUNA; ev.append({type = "armed", unit = u.id, cell = u.cell, seen_by = [0, 1]})


func _non_chiude(c: Vector2i) -> bool: return c != arma_cella and not trappole.has(c) and not zaini.has(c) and super(c)


# --- turno

func _end_turn() -> Array[Dictionary]:
	for u: UnitaCarte in units: u.tiri_da.clear(); u.attorno = false
	scoperti = [{}, {}]
	rumori[current_team].clear()
	for id: int in ricordi[current_team].keys(): if ricordi[current_team][id].has("uscito"): ricordi[current_team].erase(id)
	var ev := super()
	if is_over: return ev
	if _ora_dell_arma(): ev.append_array(_posa_arma())
	if soglia > 0 and allarme >= soglia: allarme = 0; ev.append_array(_rifornisci())
	var morti := []
	for u: UnitaCarte in living(current_team):
		if _tav().fuoco.has(u.cell): _brucia(u, ev)
		if u.is_alive() and u.sangue > 0: u.sangue -= 1; u.hp -= 1; ev.append({type = "hurt", unit = u.id, damage = 1, absorbed = 0, causa = "sangue", seen_by = _chi_vede(u)})
		if not u.is_alive(): morti.append(u)
	_muoiono(morti, ev); return ev
