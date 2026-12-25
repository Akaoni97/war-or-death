class_name BattagliaElementi
extends BattagliaTelecamera
## FUOCO VIVO, BENZINA, ACQUA E CORRENTE (idee di Luca, 25/12/2026, docs/proposta-fisica.md §4 e §5). Numeri in Incendio e Corrente.
## Sta sotto a BattagliaFisica, che chiama _elementi() quando crolli e spinte sono finiti: prima l'acqua, poi la corrente, poi la benzina.
## La Sopravvivenza zombie non passa di qui.
## Comandi: {type = "barrel", unit, to, come = "buca"} buca il barile; {type = "barrel", unit, to, come = "scia"} spara alla benzina.
## Eventi nuovi, li vedono tutti:
##   prende {to, celle, nome}     un oggetto prende fuoco. Quando finisce arriva `cover` con causa = "fuoco"
##   spento {to, celle}           l'acqua lo ha spento
##   scia {to, celle}             benzina a terra; to = il barile
##   vampa {to, celle}            la scia prende fuoco tutta insieme
##   allaga {to, celle}           caselle bagnate
##   scossa {to, celle}           acqua sotto tensione
##   e hurt porta causa = "vampata", "scossa" o "fuoco"

var incendi: Array[Dictionary] = []                # {o, turni, passi}: cosa brucia, turni di squadra rimasti, quanto e lontano dalle prime fiamme
var bucati: Dictionary[Vector2i, Array] = {}       # barile bucato -> le caselle della sua scia; vuota dopo che e bruciata
var scossi: Dictionary[int, bool] = {}             # al loro prossimo turno hanno un'azione in meno
var _turno := 0
var _presi: Dictionary[int, int] = {}              # soldato -> turno dell'ultima scossa
var _asciutti: Dictionary[Vector2i, bool] = {}     # hanno gia perso l'acqua
var _bruciati: Dictionary[Vector2i, bool] = {}     # apparecchi gia andati
var _perdite: Array[Array] = []                    # caselle di chi sta per allagare
var _scariche: Array[Array] = []                   # caselle di chi sta per fare scintille
var _vampe: Dictionary[Vector2i, bool] = {}        # caselle raggiunte da uno scoppio o da un colpo: accendono la benzina


# --- cosa succede alle cose

func _cede(o: Dictionary, da: Vector2i, giu: bool) -> Dictionary:
	if giu: incendi = incendi.filter(func(i: Dictionary) -> bool: return not is_same(i.o, o))
	if not o.has("mucchio") and not o.has("bordi"): _toccata(o.celle, o.nome, giu)
	return super(o, da, giu)


## L'acqua esce al primo colpo, la corrente solo se si rompe del tutto.
func _toccata(celle: Array, nome: String, giu: bool) -> void:
	if nome in Corrente.ACQUA and not _asciutti.has(celle[0]):
		for c: Vector2i in celle: _asciutti[c] = true
		_perdite.append(celle.duplicate())
	if giu and nome in Corrente.ELETTRICI and not _bruciati.has(celle[0]):
		for c: Vector2i in celle: _bruciati[c] = true
		_scariche.append(celle.duplicate())


## Le cose che non si rompono non passano da _cede.
func _tocca_fissa(c: Vector2i, giu: bool) -> void:
	if board.is_crate(c) and not board.rompibili.has(c) and board.cose.has(c): _toccata(Corrente.cosa(board, c), board.cose[c], giu)


func _rovina(bersaglio: Vector2i, da: Vector2i, ev: Array[Dictionary], dove: int) -> void:
	super(bersaglio, da, ev, dove)
	for c in para(bersaglio, da): _tocca_fissa(c, false)


## Le cose che si prendono il colpo al posto suo.
func para(bersaglio: Vector2i, da: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []; var v := da - bersaglio; var q := v.abs()
	if board.dall_alto(da, bersaglio): return out
	for d: Vector2i in [Vector2i(signi(v.x), 0) if q.x >= q.y else Vector2i.ZERO, Vector2i(0, signi(v.y)) if q.y >= q.x else Vector2i.ZERO]:
		if d != Vector2i.ZERO and board.is_crate(bersaglio + d) and not board.has_wall(bersaglio, bersaglio + d): out.append(bersaglio + d)
	return out


func _esplode(centro: Vector2i) -> Array[Dictionary]:
	var zona := area_granata(centro)
	for c in zona: _vampe[c] = true; _tocca_fissa(c, true)
	return super(centro)


## Tutto quello che e rimasto in sospeso.
func _elementi(ev: Array[Dictionary]) -> void:
	while not is_over:
		if not _perdite.is_empty(): _allaga(_perdite.pop_front(), ev)
		elif not _scariche.is_empty(): _elettrizza(_scariche.pop_front(), ev)
		else:
			var k := _miccia()
			if k == NESSUNA: break
			_accendi(k, ev)
	_vampe.clear()


# --- fuoco

## Finisce il round: quello che brucia passa al legno accanto. ardeva: le fiamme a terra durante il round.
func _propaga(ardeva: Array, ev: Array[Dictionary]) -> void:
	var visti := []; var nuovi: Array[Dictionary] = []
	for c in board.rompibili:
		var o := board.rompibili[c]
		if o.celle[0] != c or not Incendio.brucia(o) or in_fiamme(o) or _bagnata(o.celle): continue
		var passi := _da_dove(o, ardeva)
		if passi > Incendio.PASSAGGI or _rng.randi_range(1, 100) > Incendio.PERCENTO: continue
		nuovi.append({o = o, turni = Incendio.DURA * 2, passi = passi})
	for i in nuovi:
		incendi.append(i); for q: Vector2i in i.o.celle: _tav().fumo[q] = maxi(_tav().fumo.get(q, 0), i.turni)
		ev.append({type = "prende", to = i.o.celle[0], celle = i.o.celle, nome = i.o.nome, seen_by = [0, 1]})
	if not nuovi.is_empty(): ev.append_array(_refresh_sight())


## Quanti passaggi dalle prime fiamme. Piu di PASSAGGI = non ci arriva.
func _da_dove(o: Dictionary, ardeva: Array) -> int:
	var meglio := Incendio.PASSAGGI + 1
	for c: Vector2i in o.celle:
		for d in Board.DIRS: if c + d in ardeva and Incendio.tocca(board, c + d, c): return 1
		for i in incendi: if i.passi + 1 < meglio and i.o.celle.any(func(q: Vector2i) -> bool: return Incendio.tocca(board, q, c)): meglio = i.passi + 1
	return meglio


## Tocca una pozza o e sotto la pioggia.
func _bagnata(celle: Array) -> bool:
	for c: Vector2i in celle:
		if board.pioggia.has(c): return true
		for d in Board.DIRS: if _tav().acqua.has(c + d) and Incendio.tocca(board, c + d, c): return true
	return false


func in_fiamme(o: Dictionary) -> bool: return incendi.any(func(i: Dictionary) -> bool: return is_same(i.o, o))


## Comincia il turno qui: si scotta?
func scotta(c: Vector2i) -> bool: return incendi.any(func(i: Dictionary) -> bool: return i.o.celle.any(func(q: Vector2i) -> bool: return Incendio.tocca(board, q, c)))


func caselle_fuoco(centro: Vector2i) -> Array[Vector2i]: return super(centro).filter(func(c: Vector2i) -> bool: return not _tav().acqua.has(c))


func _end_turn() -> Array[Dictionary]:
	var ardeva := _tav().fuoco.keys(); _turno += 1; var ev := super()
	if is_over: return ev
	var finiti: Array[Dictionary] = []; var prima := living(current_team).filter(func(u: Unit) -> bool: return scotta(u.cell) and not _tav().fuoco.has(u.cell))
	for i in incendi: i.turni -= 1; if i.turni <= 0: finiti.append(i)
	if current_team == _first_team: _propaga(ardeva, ev)
	for i in finiti:
		if not in_fiamme(i.o): continue
		incendi.erase(i); _tav().abbatti(i.o); ev.append({type = "cover", to = i.o.celle[0], celle = i.o.celle, nome = i.o.nome, colpi = i.o.colpi, giu = true, da = i.o.celle[0], causa = "fuoco", seen_by = [0, 1]})
	if not finiti.is_empty(): ev.append_array(_refresh_sight())
	var morti := []
	for u: UnitaCarte in prima: if u.is_alive(): _male(u, Incendio.DANNO, "fuoco", ev); if not u.is_alive(): morti.append(u)
	_muoiono(morti, ev); if is_over: return ev
	_folgora(_tav().corrente.keys(), ev, current_team); _elementi(ev); return ev


func _male(u: UnitaCarte, danno: int, causa: String, ev: Array[Dictionary]) -> void:
	var d := u.subisci(danno); ev.append({type = "hurt", unit = u.id, damage = d.vita, absorbed = d.scudo, causa = causa, seen_by = _chi_vede(u)})


# --- benzina

## Il barile della scia che passa di li.
func scia_di(c: Vector2i) -> Vector2i:
	for k in bucati: if c in bucati[k]: return k
	return NESSUNA


## Dove colerebbe se lo bucasse adesso. Vuoto se non puo.
func bucabile(u: UnitaCarte, c: Vector2i) -> Array[Vector2i]:
	if bucati.has(c) or tiro_barile(u, c).is_empty(): return []
	return Incendio.scia(_tav(), c, u.cell)


## Come tiro_barile, per accendere la benzina.
func tiro_scia(u: UnitaCarte, c: Vector2i) -> Dictionary:
	if not _puo(u) or u.has_shot or c == u.cell or scia_di(c) == NESSUNA or not _a_tiro(u, c): return {}
	return {chance = Carte.MIRA_PERCENTO if u.mira else int(u.imbracciata().mira), damage = Carte.MOLOTOV_DANNO}


func _benzina(u: UnitaCarte, to: Variant, come: Variant) -> Array[Dictionary]:
	if u == null or not to is Vector2i or come not in ["buca", "scia"]: return []
	var p := tiro_scia(u, to) if come == "scia" else tiro_barile(u, to)
	if p.is_empty() or (come == "buca" and bucabile(u, to).is_empty()): return []
	u.ap -= 1; u.has_shot = true; u.mira = false; u.perforante = false; var hit := _rng.randi_range(1, 100) <= int(p.chance)
	var ev: Array[Dictionary] = [{type = "barrel", unit = u.id, to = to, hit = hit, come = come, muto = _muto(u), seen_by = [0, 1]}]
	if hit and come == "buca": _versa(to, u.cell, ev)
	elif hit: _vampe[to] = true
	return ev


func _versa(k: Vector2i, meta: Vector2i, ev: Array[Dictionary]) -> void:
	if bucati.has(k) or not board.barili.has(k): return
	var celle := Incendio.scia(_tav(), k, meta)
	if celle.is_empty(): return
	bucati[k] = celle; ev.append({type = "scia", to = k, celle = celle.duplicate(), seen_by = [0, 1]})


## Una scia che ha una fiamma addosso o accanto. NESSUNA se non ce ne sono.
func _miccia() -> Vector2i:
	for k in bucati:
		for c: Vector2i in bucati[k]:
			if _vampe.has(c) or _tav().fuoco.has(c) or scotta(c): return k
			for d in Board.DIRS: if _tav().fuoco.has(c + d) and Incendio.tocca(board, c + d, c): return k
	return NESSUNA


func _accendi(k: Vector2i, ev: Array[Dictionary]) -> void:
	var celle: Array = bucati[k]; bucati[k] = []; ev.append({type = "vampa", to = k, celle = celle, seen_by = [0, 1]}); var morti := []
	for c: Vector2i in celle: _tav().fuoco[c] = maxi(_tav().fuoco.get(c, 0), Incendio.SCIA_DURA * 2)
	for u: UnitaCarte in units: if u.is_alive() and u.cell in celle: _male(u, Carte.MOLOTOV_DANNO, "vampata", ev); if not u.is_alive(): morti.append(u)
	ev.append_array(_refresh_sight()); _muoiono(morti, ev)
	if not is_over and board.barili.has(k): _scoppia(k, ev)


# --- acqua e corrente

func _allaga(base: Array, ev: Array[Dictionary]) -> void:
	var tav := _tav(); var celle := Corrente.allaga(board, base, tav.acqua)
	if celle.is_empty(): return
	for c in celle: tav.acqua[c] = true; tav.fuoco.erase(c)
	for k in bucati: bucati[k] = bucati[k].filter(func(c: Vector2i) -> bool: return not tav.acqua.has(c))
	ev.append({type = "allaga", to = base[0], celle = celle, seen_by = [0, 1]})
	for i in incendi.duplicate():
		if not _bagnata(i.o.celle): continue
		incendi.erase(i); ev.append({type = "spento", to = i.o.celle[0], celle = i.o.celle, seen_by = [0, 1]})
		for q: Vector2i in i.o.celle: if tav.fumo.has(q): tav.fumo[q] = 1   # l'ultimo sbuffo
	ev.append_array(_refresh_sight())
	var tutta := Corrente.pozza(board, celle[0], tav.acqua); var quanto := 0   # si unisce a una pozza gia sotto tensione
	for c in tutta: quanto = maxi(quanto, tav.corrente.get(c, 0))
	if quanto > 0: _tensione(base[0], tutta, quanto, ev)


## Dove il quadro della zona e staccato non arriva corrente. Un quadro strappato da un colpo (NESSUNA tra le caselle) fa scintille prima di spegnersi.
func _elettrizza(base: Array, ev: Array[Dictionary]) -> void:
	var strappato := NESSUNA in base; base.erase(NESSUNA)
	for i in _tav().spenti: if not strappato and base[0] in Quadri.caselle(board.quadri[i]): return
	var celle := Corrente.scarica(board, base, _tav().acqua)
	if not celle.is_empty(): _tensione(base[0], celle, Corrente.DURA * 2, ev)


func _tensione(da: Vector2i, celle: Array[Vector2i], turni: int, ev: Array[Dictionary]) -> void:
	for c in celle: _tav().corrente[c] = maxi(_tav().corrente.get(c, 0), turni)
	ev.append({type = "scossa", to = da, celle = celle, seen_by = [0, 1]}); _folgora(celle, ev)


## Chi ha i piedi li dentro, una volta per turno.
func _folgora(celle: Array, ev: Array[Dictionary], solo := NONE) -> void:
	var morti := []
	for u: UnitaCarte in units:
		if not u.is_alive() or (solo != NONE and u.team != solo) or u.cell not in celle or _presi.get(u.id, -1) == _turno: continue
		_presi[u.id] = _turno; scossi[u.id] = true; _male(u, Corrente.DANNO, "scossa", ev); if not u.is_alive(): morti.append(u)
	_muoiono(morti, ev)


## Soppresso e fulminato insieme costano comunque una sola azione.
func _start_team_turn() -> void:
	var gia := {}; for u: UnitaCarte in living(current_team): gia[u.id] = u.soppresso
	super()
	for u: UnitaCarte in living(current_team): if scossi.has(u.id): scossi.erase(u.id); if not gia[u.id]: u.ap -= 1


func _passo(u: UnitaCarte, from: Vector2i, ev: Array[Dictionary]) -> bool:
	var avanti := super(u, from, ev)
	if not is_over and u.is_alive() and _tav().corrente.has(u.cell): _folgora([u.cell], ev, u.team)
	return avanti and u.is_alive() and not is_over


func _applica(a: Dictionary) -> Array[Dictionary]:
	var ev := _benzina(_ready_unit(a.get("unit")) as UnitaCarte, a.get("to"), a.come) if a.get("type") == "barrel" and a.has("come") and not is_over else super(a)
	if ev.is_empty(): return ev
	match a.type:
		"card": for c in board.pioggia: if _tav().fuoco.has(c): _tav().fuoco[c] = mini(_tav().fuoco[c], Incendio.PIOGGIA_DURA * 2)
		"quadro": for i in _tav().spenti: for c in Quadri.caselle(board.quadri[i]): _tav().corrente.erase(c)
	return ev


## Che cosa farebbe uno scoppio in quelle caselle: dove arriva l'acqua e dove la corrente. Non cambia niente.
func prevista(zona: Array[Vector2i]) -> Dictionary:
	var nuove: Array[Vector2i] = []; var scossa: Array[Vector2i] = []; var bagnate := _tav().acqua.duplicate(); var fatte := {}; var vive: Array[Array] = []
	for c in zona:
		var nome: String = board.cose.get(c, "") if board.is_crate(c) else ""; var o: Dictionary = board.rompibili.get(c, {})
		if fatte.has(c) or o.has("mucchio") or not (nome in Corrente.ACQUA or nome in Corrente.ELETTRICI): continue
		var celle := Corrente.cosa(board, c); for q: Vector2i in celle: fatte[q] = true
		if nome in Corrente.ELETTRICI and not _bruciati.has(c): vive.append(celle)
		if nome in Corrente.ACQUA and not _asciutti.has(c): for q in Corrente.allaga(board, celle, bagnate, not o.is_empty()): bagnate[q] = true; nuove.append(q)
	for celle in vive:
		if _tav().spenti.keys().any(func(i: int) -> bool: return celle[0] in Quadri.caselle(board.quadri[i])): continue
		for q in Corrente.scarica(board, celle, bagnate): if q not in scossa: scossa.append(q)
	return {acqua = nuove, scossa = scossa}
