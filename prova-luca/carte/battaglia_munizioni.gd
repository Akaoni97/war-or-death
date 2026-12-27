class_name BattagliaMunizioni
extends BattagliaArmi
## I colpi contati (richiesta di Luca, 26/12/2026). Numeri: Munizioni. Sta sotto ai punti strategici, cosi vale in ogni modalita che nasce dal DeathMatch.
## Ognuno comincia col fucile in mano e pochi colpi, e ha una pistola nella fondina che non finisce mai. A fucile scarico la tira fuori da solo; se trova altri colpi riprende il fucile.
## Ogni tiro col fucile ne toglie uno: nel proprio turno, di guardia, di reazione, di soppressione, a barili, telecamere e torrette. L'ARMA SPECIALE ha i suoi, il cane non spara.
## I colpi sono del soldato, non dell'arma: chi porta due fucili li usa per tutti e due. Gli altri stanno nelle casse, che si aprono anche a mano piena: in quel caso si prendono solo quelli.
## Azione cambiata, sempre gratis:
##   {type = "scambia", unit, quale}     quale: "fucile" quello che portava in mano, "altra" quello sulla schiena, "fondina" la pistola. Senza dirlo: la prossima (N)
##                                       da un fucile all'altro una volta per turno, la pistola quando si vuole. Il passo resta quello del fucile: lo porta lo stesso
## Eventi nuovi:
##   colpi {unit, amount, to, seen_by}   colpi trovati
##   scorta {unit, cosa}                 roba del suo mestiere trovata nella cassa: cosa = "dardo" o "c4". Al Granatiere: colpo (BattagliaOperatori)
##   a_secco {unit, seen_by}             l'ultimo colpo e andato: ha tirato fuori la pistola
##   arma_trovata con fondina = true     una pistola: prende il posto di quella che aveva

var _dado_s := RandomNumberGenerator.new()     # suo: il resto esce come prima

const SPARI := ["shot", "suppress", "barrel", "camera_shot", "turret_shot"]


func _init(b: TavolaCarte, us: Array[Unit], sd: int, first := 0, casse_mappa: Array = Carte.CASSE) -> void:
	for u: UnitaCarte in us: if not u is UnitaCane: u.caricatore = Munizioni.FUCILE
	_dado_s.seed = hash([sd, "scorte"])
	super(b, us, sd, first, casse_mappa)


## Chi ha scelto una pistola la tiene nella fondina, e in mano ha il fucile del suo ruolo. Da chiamare quando le armi sono state date.
func in_fondina() -> void:
	for u: UnitaCarte in units: if not u is UnitaCane and u.armamento != "" and not Munizioni.lunga(u.armamento): u.pistola = u.armamento; u.armamento = ""


# --- quanti ne ha

func ha_fucile(u: UnitaCarte) -> bool: return not u is UnitaCane and Munizioni.lunga(Armeria.nome_di(u.armamento, u.role))
## Quello che ha in mano non finisce mai.
func senza_fine(u: UnitaCarte) -> bool: return u.arma < 1 and (u.in_pugno or not ha_fucile(u))
func ha_posto(u: UnitaCarte) -> bool: return ha_fucile(u) and u.caricatore < Munizioni.MASSIMO


func apply(a: Dictionary) -> Array[Dictionary]:
	var speciali := {}; for u: UnitaCarte in units: if u.arma > 0: speciali[u.id] = true
	var ev := super(a); _contano(ev, speciali); return ev


## speciali: chi aveva in mano l'ARMA SPECIALE prima della mossa.
func _contano(ev: Array[Dictionary], speciali: Dictionary) -> void:
	for e in ev.duplicate():
		if e.type not in SPARI or e.unit < 0: continue
		var u := units[e.unit] as UnitaCarte
		if speciali.has(u.id) or u.in_pugno or not ha_fucile(u): continue
		u.caricatore = maxi(0, u.caricatore - 1)
		if u.caricatore > 0: continue
		u.in_pugno = true; if u.is_alive() and not is_over: ev.append({type = "a_secco", unit = u.id, seen_by = _chi_vede(u)})


func _ricarica_fucile(u: UnitaCarte, n: int, to: Vector2i, ev: Array[Dictionary]) -> void:
	var piu := mini(n, Munizioni.MASSIMO - u.caricatore)
	if piu < 1 or not ha_fucile(u): return
	if u.caricatore < 1: u.in_pugno = false
	u.caricatore += piu; ev.append({type = "colpi", unit = u.id, amount = piu, to = to, seen_by = [u.team]})


# --- casse

## Anche a mano piena, se gli servono colpi.
func casse_vicine(u: UnitaCarte) -> Array[Vector2i]:
	var out := super(u)
	if not _puo(u) or u is UnitaCane or u.mano.size() < Carte.MANO_MASSIMA or not ha_posto(u): return out
	for c in casse: if casse[c] and (c == u.cell or _accanto(u.cell, c)) and not units.any(func(x: Unit) -> bool: return x != u and x.is_alive() and x.cell == c): out.append(c)
	return out


## Una cassa che a mano piena da comunque quello che ha dentro (l'armeria: BattagliaPunti).
func _ci_sta_lo_stesso(_u: UnitaCarte, _to: Vector2i) -> bool: return false
func quanti_colpi(to: Vector2i) -> int: return Munizioni.RICCA if rifornimenti.has(to) else Munizioni.CASSA


func _cerca(u: UnitaCarte, to: Variant) -> Array[Dictionary]:
	if u == null or u is UnitaCane or not to is Vector2i or to not in casse_vicine(u): return super(u, to)
	var ev: Array[Dictionary] = []
	if u.mano.size() >= Carte.MANO_MASSIMA and not _ci_sta_lo_stesso(u, to):
		u.ap -= 1; casse[to] = false; ev.append({type = "search", unit = u.id, to = to, seen_by = _chi_vede(u)}); ev.append_array(_refresh_sight())
	else: ev = super(u, to)
	if not ev.any(func(e: Dictionary) -> bool: return e.type == "arma_trovata" and not e.get("fondina", false)): _ricarica_fucile(u, quanti_colpi(to), to, ev)
	_scorta(u, to, ev); return ev


# --- la roba del mestiere (Scorte)

## Quante volte su cento c'e, in quella cassa.
func quanta_scorta(to: Vector2i) -> int: return Scorte.RICCA if rifornimenti.has(to) else Scorte.CASSA


func _scorta(u: UnitaCarte, to: Vector2i, ev: Array[Dictionary]) -> void:
	var ci_sta := false
	match u.role:
		Unit.Role.GRENADIER: ci_sta = Lanciagranate.ci_sta(u)
		Unit.Role.MEDIC: ci_sta = u.dardi < Scorte.DARDI_MASSIMI
		Unit.Role.BREACHER: ci_sta = cariche_di(u) < Cariche.MASSIMO
	if not ci_sta or _dado_s.randi_range(1, 100) > quanta_scorta(to): return
	match u.role:
		Unit.Role.GRENADIER: var k := _dado_s.randi_range(0, 2); u.colpi[k] += 1; ev.append({type = "colpo", unit = u.id, tipo = k, seen_by = [u.team]})
		Unit.Role.MEDIC: u.dardi += 1; ev.append({type = "scorta", unit = u.id, cosa = "dardo", seen_by = [u.team]})
		Unit.Role.BREACHER: c4[u.id] = cariche_di(u) + 1; ev.append({type = "scorta", unit = u.id, cosa = "c4", seen_by = [u.team]})


## Al Cecchino capitano piu spesso i perforanti: se nel mazzo ce n'e ancora uno, e quello.
func _dentro(u: UnitaCarte, to: Vector2i) -> Array[Dictionary]:
	var id: int = Scorte.IN_DOTE.get(u.role, -1)
	if id < 0 or not Scorte.ci_sta(u, id) or u.mano.size() >= Carte.MANO_MASSIMA or id not in mazzi[u.team] or _dado_s.randi_range(1, 100) > quanta_scorta(to): return super(u, to)
	mazzi[u.team].erase(id); u.mano.append(id); return [{type = "drew", team = u.team, unit = u.id, id = id, seen_by = [u.team]}]


## Una pistola si trova solo se nella fondina c'e ancora quella di servizio.
func armi_per(u: UnitaCarte) -> Array[String]:
	return super(u).filter(func(n: String) -> bool: return n != Armeria.nome_di(u.armamento, u.role) and (Munizioni.lunga(n) or u.pistola == "" or not ha_fucile(u)))


func _da_arma(u: UnitaCarte, quale: String, to: Vector2i) -> Array[Dictionary]:
	if not ha_fucile(u): return super(u, quale, to)
	if not Munizioni.lunga(quale):
		u.pistola = quale; return [{type = "arma_trovata", unit = u.id, quale = quale, to = to, dietro = true, fondina = true, seen_by = _chi_vede(u)}]
	if u.arma < 1: u.in_pugno = false
	var ev := super(u, quale, to); _ricarica_fucile(u, Munizioni.FUCILE, to, ev); return ev


# --- cosa ha in mano

func in_mano_ora(u: UnitaCarte) -> String: return "fondina" if u.in_pugno else "fucile"


## Cosa puo prendere in mano adesso, senza spendere azioni.
func prendibili(u: UnitaCarte) -> Array[String]:
	var out: Array[String] = []
	if u == null or u is UnitaCane or is_over or not u.is_alive() or u.team != current_team or u.arma > 0 or in_soccorso(u): return out
	if not ha_fucile(u):
		if u.altra != "" and not u.scambiato: out.append("altra")
		return out
	if u.in_pugno and u.caricatore > 0: out.append("fucile")
	if u.altra != "" and not u.scambiato and u.caricatore > 0: out.append("altra")
	if not u.in_pugno: out.append("fondina")
	return out


func puo_scambiare(u: UnitaCarte) -> bool: return not prendibili(u).is_empty()


## Quella che prende N: dalla pistola al fucile, da li all'altro fucile, e poi di nuovo la pistola.
func prossima(u: UnitaCarte) -> String:
	var v := prendibili(u)
	return "" if v.is_empty() else v[0]


func _fa(a: Dictionary) -> Array[Dictionary]:
	if a.get("type") != "scambia": return super(a)
	var u: UnitaCarte = get_unit(a.unit) as UnitaCarte if a.get("unit") is int else null
	if u == null or not puo_scambiare(u): return []
	var q: Variant = a.get("quale", prossima(u))
	if not q is String or q not in prendibili(u): return []
	impugna(u, q); if q == "altra": u.scambiato = true
	return [{type = "scambio", unit = u.id, quale = u.arma_nome(), nome = u.imbracciata().nome, seen_by = _chi_vede(u)}]


## Anche per le prove del computer, che poi rimette tutto com'era.
static func impugna(u: UnitaCarte, q: String) -> void:
	if q == "altra": var via := Armeria.nome_di(u.armamento, u.role); u.armamento = u.altra; u.altra = via
	u.in_pugno = q == "fondina"


## Cosa gli si vede addosso: il fucile sulla schiena, o la pistola nella fondina.
func addosso(u: UnitaCarte) -> String:
	if u.in_pugno: return Armeria.nome_di(u.armamento, u.role)
	return u.altra if u.altra != "" or not ha_fucile(u) else Munizioni.modello(u.pistola)
