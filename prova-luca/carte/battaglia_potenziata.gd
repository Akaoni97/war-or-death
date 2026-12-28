class_name BattagliaPotenziata
extends BattagliaVarchi
## Le carte che potenziano un soldato (richiesta di Luca, 26/12/2026): mira, danno, portata, silenziatore, cure di tre misure, roba da indossare, da mangiare e per riparare.
## Valgono in ogni modalita. Numeri e testi in Carte; quando conviene giocarle al computer: Potenziamenti.
## Mira, danno, portata e silenziatore restano addosso fino al prossimo tiro, anche nei turni dopo. Un tiro di guardia consuma solo il silenziatore: gli altri non li usa.
## Eventi nuovi:
##   sollievo {unit, amount}           un po' di vita, senza chiudere le ferite (quello lo fa "heal")
##   ripara {unit, cosa, amount}       cosa: "ferro" o "scudo"; amount = punti di scudo in piu

var sparsa := Carte.SPARSA_PERCENTO            # le prove che contano le carte lo mettono a 0
var _dado_c := RandomNumberGenerator.new()     # suo: tutto il resto esce come prima


func _init(b: TavolaCarte, us: Array[Unit], sd: int, first := 0, casse_mappa: Array = Carte.CASSE) -> void:
	_dado_c.seed = hash([sd, "potenziamenti"]); super(b, us, sd, first, casse_mappa)
	for t in 2: for id: int in Carte.nuove(): for k in Carte.ELENCO[id].copie: _mescola_dentro(t, id)


## La carta finisce a caso nel mazzo o in una mano gia data: in quel caso nel mazzo ci torna quella che c'era.
func _mescola_dentro(t: int, id: int) -> void:
	var mani := living(t).filter(func(u: UnitaCarte) -> bool: return not u.mano.is_empty()); var posto := _dado_c.randi_range(0, mazzi[t].size() + mani.size())
	if posto > mazzi[t].size(): var u: UnitaCarte = mani[posto - mazzi[t].size() - 1]; var era: int = u.mano[0]; u.mano[0] = id; id = era; posto = _dado_c.randi_range(0, mazzi[t].size())
	mazzi[t].insert(posto, id)


# --- il tiro

func tiro_noto(unit: Unit, target: Unit) -> Dictionary:
	var p := super(unit, target)
	if p.is_empty(): return p
	var u := unit as UnitaCarte
	if p.incrociato and u.mira > 0: p.chance = Tiro.percento(board, u.cell, target.cell, arma_in_mano(u), gittata(u), true)
	p.chance = clampi(p.chance + Andatura.mira(u) + Andatura.esposto(target), Tiro.MINIMO, Tiro.MASSIMO) + u.mira + u.doti.get("mira", 0); p.damage += u.danno_piu + u.doti.get("danno", 0); return p


func motivi_tiro(u: Unit, t: Unit) -> Array:
	var x := u as UnitaCarte
	if x.mira < 1: return super(u, t) + Andatura.motivi(x, t)
	var out := Tiro.motivi(board, u.cell, t.cell, arma_in_mano(u), gittata(u), tiro_noto(u, t).get("incrociato", false)); out.append_array(Andatura.motivi(x, t)); out.append(["CARTA MIRA", x.mira]); return out


func percento_da(u: Unit, da: Vector2i, t: Unit) -> int: return clampi(super(u, da, t) + mira_da(u, da) + Andatura.esposto(t), Tiro.MINIMO, Tiro.MASSIMO) + (u as UnitaCarte).mira
func _mira_cosa(u: UnitaCarte, c: Vector2i) -> int: return clampi(Tiro.cosa(board, u, c) + Andatura.mira(u), Tiro.MINIMO, Tiro.MASSIMO) + u.mira + u.doti.get("mira", 0)


## Quanto gli balla la mira se spara da li. Le strade dell'ultimo chiesto restano a mente fino alla prossima azione: il computer lo chiede per ogni casella.
var _strade_di := []; var _strade := {}
func mira_da(u: Unit, da: Vector2i) -> int:
	if da == u.cell or not Andatura.vale(u): return Andatura.mira(u)
	return mira_arrivo(u as UnitaCarte, andatura_per(u as UnitaCarte, da))


func andatura_per(u: UnitaCarte, da: Vector2i) -> int:
	var chi := [u.id, u.cell, u.ap, u.fiato, u.scatto, u.mosse]
	if chi != _strade_di: impara(u, reachable(u))
	return _strade.get(da, Andatura.Passo_.NORMALE)


## Chi ha gia chiesto le strade le passa qui, e non si rifanno.
func impara(u: UnitaCarte, vie: Dictionary[Vector2i, Vector2i]) -> void: _strade = andature(u, vie); _strade_di = [u.id, u.cell, u.ap, u.fiato, u.scatto, u.mosse]
func _muto(u: UnitaCarte) -> bool: return u.silenzio or super(u)


func _colpo_di_guardia(g: UnitaCarte, t: UnitaCarte, ev: Array[Dictionary], percento := Carte.GUARDIA_PERCENTO, modo := "guardia") -> void:
	super(g, t, ev, percento, modo); g.silenzio = false


## Ha sparato, a un nemico o a un oggetto: quello che aveva preparato e andato. La guardia e la soppressione non contano.
func apply(a: Dictionary) -> Array[Dictionary]:
	_strade_di = []; var u: UnitaCarte = get_unit(a.unit) as UnitaCarte if a.get("unit") is int else null; var prima := u != null and u.has_shot; var ev := super(a); _strade_di = []
	if u != null and u.has_shot and not prima and a.get("type") not in ["guard", "suppress"]: u.spegni()
	return ev


# --- le carte

func bersagli(u: UnitaCarte, id: int) -> Array[Vector2i]:
	if id < Carte.Id.MIRA_FINE: return super(u, id)
	var out: Array[Vector2i] = []
	if u == null or is_over or not u.is_alive() or u.team != current_team or u.ap < maxi(1, Carte.ELENCO[id].costo): return out
	var spara := not (u.has_shot and u.ap < 2); var si := false
	match id:
		Carte.Id.MIRA_FINE: si = spara and u.mira < 1
		Carte.Id.COLPO_FORTE: si = spara and u.danno_piu < 1
		Carte.Id.CANNA_LUNGA: si = spara and u.portata < 1
		Carte.Id.SILENZIATORE: si = spara and not _muto(u)
		Carte.Id.CHIRURGICO: return bersagli(u, Carte.Id.KIT)
		Carte.Id.PASTIGLIE:
			for c in bersagli(u, Carte.Id.KIT): if living(u.team).any(func(x: UnitaCarte) -> bool: return x.cell == c and x.hp < x.max_hp): out.append(c)
			return out
		Carte.Id.RAZIONE: si = u.hp < u.max_hp
		Carte.Id.BIBITA: si = u.scatto == 0
		Carte.Id.SCARPONI: si = not u.scarponi
		Carte.Id.ELMETTO, Carte.Id.NASTRO: si = true
	if si: out.append(u.cell)
	return out


func _gioca(unit_id: Variant, pos: Variant, to: Variant) -> Array[Dictionary]:
	var ev := super(unit_id, pos, to)
	if ev.is_empty() or ev[0].type != "card" or ev[0].id < Carte.Id.MIRA_FINE: return ev
	var u := get_unit(unit_id) as UnitaCarte
	match ev[0].id:
		Carte.Id.MIRA_FINE: u.mira = Carte.MIRA_FINE_PIU
		Carte.Id.COLPO_FORTE: u.danno_piu = Carte.COLPO_FORTE_PIU
		Carte.Id.CANNA_LUNGA: u.portata = Carte.CANNA_LUNGA_CASELLE
		Carte.Id.SILENZIATORE: u.silenzio = true
		Carte.Id.BIBITA: u.scatto = Carte.BIBITA_CASELLE
		Carte.Id.SCARPONI: u.scarponi = true
		Carte.Id.ELMETTO: u.scudo += Carte.ELMETTO_SCUDO
		Carte.Id.RAZIONE: _sollievo(u, Carte.RAZIONE_VITA, ev)
		Carte.Id.PASTIGLIE: for x: UnitaCarte in living(u.team): if x.cell == to: _sollievo(x, Carte.PASTIGLIE_VITA, ev)
		Carte.Id.CHIRURGICO:
			for x: UnitaCarte in living(u.team):
				if x.cell != to: continue
				var cura := mini(Carte.CHIRURGICO_VITA, x.max_hp - x.hp); x.hp += cura; x.sangue = 0; ev.append({type = "heal", unit = x.id, amount = cura, seen_by = _chi_vede(x)})
		Carte.Id.NASTRO: _ripara(u, ev)
	return ev


func _sollievo(x: UnitaCarte, n: int, ev: Array[Dictionary]) -> void:
	var cura := mini(n, x.max_hp - x.hp); x.hp += cura; ev.append({type = "sollievo", unit = x.id, amount = cura, seen_by = _chi_vede(x)})


# --- nastro e attrezzi

## Il ferro che porta: {quale, dura}. Lo tengono BattagliaVetri e BattagliaZombie, ognuna la sua tabella.
func ferro_di(u: UnitaCarte) -> Dictionary: var t: Variant = get("lame"); return t.get(u.id, {}) if t is Dictionary else {}
## Quanto regge da nuovo. 0 = non si consuma.
func _da_nuovo(quale: int) -> int: return maxi(0, Arsenale.IN_PARTITA[quale].dura)
## Punti di scudo che il nastro ridarebbe.
func _scudo_da_riparare(_u: UnitaCarte) -> int: return Carte.NASTRO_SCUDO
func ferro_consumato(u: UnitaCarte) -> bool: var l := ferro_di(u); return not l.is_empty() and l.dura > 0 and l.dura < _da_nuovo(l.quale)


func _ripara(u: UnitaCarte, ev: Array[Dictionary]) -> void:
	if ferro_consumato(u): var l := ferro_di(u); l.dura = _da_nuovo(l.quale); ev.append({type = "ripara", unit = u.id, cosa = "ferro", amount = 0, seen_by = _chi_vede(u)}); return
	var n := _scudo_da_riparare(u); u.scudo += n; ev.append({type = "ripara", unit = u.id, cosa = "scudo", amount = n, seen_by = _chi_vede(u)})


# --- nelle casse miste del DeathMatch

## A volte una cosa piccola al posto di una carta del mazzo.
func _dentro(u: UnitaCarte, to: Vector2i) -> Array[Dictionary]:
	var roba := Carte.SPARSA.filter(func(id: int) -> bool: return Scorte.ci_sta(u, id))
	if roba.is_empty() or u.mano.size() >= Carte.MANO_MASSIMA or _dado_c.randi_range(1, 100) > sparsa: return super(u, to)
	return _trova_carta(u, roba[_dado_c.randi_range(0, roba.size() - 1)])


## Chi e ferito e trova da mangiare, mangia subito: niente azione e niente posto in mano.
func _trova_carta(u: UnitaCarte, id: int) -> Array[Dictionary]:
	var ev: Array[Dictionary] = [{type = "drew", team = u.team, unit = u.id, id = id, seen_by = [u.team]}]
	if id == Carte.Id.RAZIONE and u.hp < u.max_hp: ev[0].mangiata = true; _sollievo(u, Carte.RAZIONE_VITA, ev)
	else: u.mano.append(id)
	return ev
