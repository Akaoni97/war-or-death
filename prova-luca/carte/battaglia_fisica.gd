class_name BattagliaFisica
extends BattagliaTelecamera
## LA FISICA CHE CONTA (idee di Luca, 25/12/2026, docs/proposta-fisica.md), sopra alle altre regole. I numeri sono in Traiettoria, Urto e Materiali.
## Decidono i dadi e la mappa, qui. I pezzi che volano sono solo la messa in scena.
## La Sopravvivenza zombie non passa di qui.
## Eventi nuovi:
##   prosegue {unit, da, punti, celle, fine, chi, tutta}   un colpo mancato va oltre. fine: passa, sopra, muro, solido, riparo, barile, soldato, quadro, vuoto.
##                                             chi: il soldato preso, -1 = nessuno. tutta: la strada senza di lui, da mostrare a chi non lo vede
##   push {unit, from, to, esito, contro}      spinto da uno scoppio (vedi Urto)
##   e hurt porta `vagante` (un colpo finito addosso a lui) oppure `urto` = l'esito della spinta


func _init(b: TavolaCarte, us: Array[Unit], sd: int, first := 0, casse_mappa: Array = Carte.CASSE) -> void:
	b.fisica = true; super(b, us, sd, first, casse_mappa)


## Chi sta dove. Con una squadra: solo quello che lei sa.
func posizioni(per := NONE) -> Dictionary:
	var out := {}
	for u in units: if u.is_alive() and (per == NONE or u.team == per or _visible[per].has(u.id)): out[u.cell] = u.id
	return out


# --- colpi veri

## Lo sparo e finito e non ha ancora risposto nessuno: se ha mancato, il proiettile va avanti.
func _sparo_sentito(u: Unit, ev: Array[Dictionary], muto := false) -> void:
	super(u, ev, muto)
	for i in range(ev.size() - 1, -1, -1):
		if ev[i].type != "shot": continue
		if ev[i].unit == u.id and not ev[i].hit and not _nel_riparo(u, units[ev[i].target], ev, i): _prosegue(u, units[ev[i].target], ev)
		return


## Il colpo sbagliato si e piantato nel riparo del bersaglio? Il cartone non ferma niente.
func _nel_riparo(u: Unit, t: Unit, ev: Array[Dictionary], dal: int) -> bool:
	if board.is_covered(t.cell, u.cell): return true
	for i in range(dal + 1, ev.size()): if ev[i].type == "cover" and not Materiali.morbido(ev[i].nome): return true
	return false


func _prosegue(u: Unit, t: Unit, ev: Array[Dictionary]) -> void:
	if Traiettoria.OLTRE < 1: return
	var via := Traiettoria.segui(board, u.cell, t.cell); var e := {type = "prosegue", unit = u.id, da = t.cell, punti = via.punti, celle = [], fine = "passa", chi = NONE, tutta = {punti = via.punti, fine = via.passi[-1].tipo if not via.passi.is_empty() else "passa"}, seen_by = [0, 1]}
	ev.append(e); var provati := {}
	for p: Dictionary in via.passi:
		e.fine = p.tipo; e.celle.append(p.cella)
		match p.tipo:
			"passa":
				for x: UnitaCarte in units:
					if not x.is_alive() or x.cell != p.cella or provati.has(x.id): continue
					provati[x.id] = true
					if _rng.randi_range(1, 100) > Traiettoria.PERCENTO: continue
					e.fine = "soldato"; e.chi = x.id; _accorcia(e, p.cella); _ferito(x, Traiettoria.DANNO, {vagante = true}, ev); return
			"rimbalzo", "riparo", "solido":
				_quadro_colpito(u, p.cella, Vector2i.ZERO, e, ev)
				if board.rompibili.has(p.cella): var o: Dictionary = board.rompibili[p.cella]; o.colpi += 1; ev.append(_cede(o, t.cell, o.colpi >= Carte.RIPARO_REGGE))
			"muro": _quadro_colpito(u, p.cella, p.verso, e, ev)
			"barile": _scoppia(p.cella, ev)


## La linea finisce addosso a chi l'ha presa.
func _accorcia(e: Dictionary, c: Vector2i) -> void:
	var fine := Vector2(c) + Vector2(0.5, 0.5); var punti: Array[Vector2] = [e.punti[0]]
	for i in range(1, e.punti.size()):
		var a: Vector2 = e.punti[i - 1]; var b: Vector2 = e.punti[i]
		if i == e.punti.size() - 1 or Geometry2D.get_closest_point_to_segment(fine, a, b).distance_to(fine) < 0.7: punti.append(fine); break
		punti.append(b)
	e.punti = punti


func _quadro_colpito(u: Unit, c: Vector2i, verso: Vector2i, e: Dictionary, ev: Array[Dictionary]) -> void:
	for i in board.quadri.size():
		if board.quadri[i].cella != c or board.quadri[i].su != verso or _tav().spenti.has(i): continue
		e.fine = "quadro"; ev.append({type = "quadro", unit = u.id, to = c, quale = i, acceso = _tav().gira_quadro(i), colpito = true, seen_by = [0, 1]}); ev.append_array(_refresh_sight())


func _ferito(x: UnitaCarte, danno: int, altro: Dictionary, ev: Array[Dictionary]) -> void:
	var d := x.subisci(danno); var e := {type = "hurt", unit = x.id, damage = d.vita, absorbed = d.scudo, seen_by = _chi_vede(x)}; e.merge(altro); ev.append(e)
	if not x.is_alive(): _muoiono([x], ev)


# --- onda d'urto

func _esplode(centro: Vector2i) -> Array[Dictionary]:
	var zona := area_granata(centro); var ev := super(centro)
	for x: UnitaCarte in units: if not is_over and x.is_alive() and x.cell in zona: _spingi(x, centro, ev)
	return ev


func _spingi(x: UnitaCarte, centro: Vector2i, ev: Array[Dictionary]) -> void:
	var p := Urto.esito(board, centro, x.cell, posizioni())
	if p.is_empty(): return
	var da := x.cell; var visto := _chi_vede(x); var e := {type = "push", unit = x.id, from = da, to = p.to if p.esito in ["libero", "cade"] else da, esito = p.esito, contro = p.get("contro", -1), seen_by = visto}
	ev.append(e)
	if p.esito in ["libero", "cade"]:
		x.cell = p.to; x.guardia = false; x.reazione = 0; x.attorno = false; var vista := _refresh_sight()
		for t in _chi_vede(x): if t not in visto: visto.append(t)
		ev.append_array(vista)
	if p.danno > 0: _ferito(x, p.danno, {urto = p.esito}, ev)
	match p.esito:
		"riparo": if board.rompibili.has(p.to): var o: Dictionary = board.rompibili[p.to]; o.colpi += 1; ev.append(_cede(o, centro, o.colpi >= Carte.RIPARO_REGGE))
		"soldato": if not is_over: _ferito(units[p.contro], p.danno, {urto = "soldato"}, ev)
		"libero", "cade": if x.is_alive() and not is_over: _finisce_li(x, da, ev)


## Trappole e fuoco scattano come se ci fosse entrato. Le guardie no: non e un passo suo.
func _finisce_li(x: UnitaCarte, da: Vector2i, ev: Array[Dictionary]) -> void:
	var guardie := living(1 - x.team).filter(func(g: UnitaCarte) -> bool: return g.guardia)
	for g: UnitaCarte in guardie: g.guardia = false
	_passo(x, da, ev)
	for g: UnitaCarte in guardie: g.guardia = g.is_alive()


## Un colpo di guardia finito oltre puo chiudere la partita a meta di un passo.
func _passo(u: UnitaCarte, from: Vector2i, ev: Array[Dictionary]) -> bool: return super(u, from, ev) and not is_over
