class_name BattagliaCampagna
extends BattagliaColosso
## Una mappa di un PACCHETTO zombie: BattagliaColosso con le cinque ondate della tappa, i boss suoi, i soldi e i potenziamenti comprati al mercato. Numeri in Campagna.
## La roba di ognuno entra dal viaggio con `entra()` e ci torna con `esce()`: chi vince va al mercato, chi e caduto ci torna a mani vuote.
##
## Eventi nuovi: soldi {unit, quanti, piu, perche}

var viaggio := {}
var _varchi: Array = []                       # da dove entrano i morti, per lato; vuoto = da tutto il bordo
var _via: Array[Vector2i] = []                # l'uscita scritta nella mappa; vuota = la sceglie il gioco
var soldi: Dictionary[int, int] = {}          # a testa
var morti: Dictionary[int, int] = {}          # quanti ne ha ammazzati ognuno su questa mappa
var _autore := -1                             # chi sta agendo, nel turno della squadra
var _adesso: Array[Dictionary] = []           # gli eventi in cui sta morendo qualcuno
var _da_pagare: Array = []                    # [chi, quanto] di questa mossa


static func parti(m: Mappa, tavola: TavolaCarte, v: Dictionary) -> BattagliaCampagna:
	var us := squadra(m, tavola, v.squadra.map(func(s: Dictionary) -> int: return s.ruolo)); var sua := m as MappaCampagna
	if sua != null or m is MappaPresidio: for i in us.size(): us[i].cell = m.partenze[0][i]
	if m is MappaPresidio: for u in us: u.verso = Vector2i.DOWN
	var b := BattagliaCampagna.new(tavola, us, v.seme * 7 + v.tappa, m.casse_carte, (m as MappaSupermercatoZombie).dove_si_fruga() if m is MappaSupermercatoZombie else Bottino.dove(m))
	if sua != null: b._varchi = sua.ingressi_; b._via = sua.uscita_
	if m is MappaPresidio: b._varchi = MappaPresidio.INGRESSI; b._via = MappaPresidio.USCITA
	Porte.abita(b, v.seme * 7 + v.tappa); b.entra(v); return b


func _tappa() -> Dictionary: return Campagna.tappa(viaggio)
func quante_orde() -> int: return Campagna.PER_MAPPA


## La forma di Ondate.orda, coi boss contati in `capi`.
func orda_di(n: int) -> Dictionary:
	var o: Dictionary = _tappa().ondate[clampi(n, 1, Campagna.PER_MAPPA) - 1].duplicate(true)
	if o.has("boss"): o.capi = o.boss.size()
	return o


# --- dentro e fuori dal viaggio

func entra(v: Dictionary) -> void:
	viaggio = v
	for i in v.squadra.size(): soldi[i] = v.squadra[i].get("soldi", 0); morti[i] = 0
	for u: UnitaCarte in living(0):
		var s: Dictionary = v.squadra[u.id]; u.doti = s.doti; u.max_hp += u.doti.get("vita", 0); u.hp = u.max_hp
		if v.tappa > 0:
			u.hp = clampi(s.get("vita", u.max_hp) + u.doti.get("vita", 0) - s.get("vita_dote", 0), 1, u.max_hp); u.mano.assign(s.get("mano", []))
			bende[u.id] = s.get("bende", 0); antidoti[u.id] = s.get("antidoti", 0); stecche[u.id] = s.get("stecche", 0); colpi[u.id] = s.get("colpi", 0); cariche[u.id] = s.get("cariche", cariche[u.id])
			pistole[u.id] = s.get("pistola", Ondate.PISTOLA); gadget[u.id] = s.get("gadget", []).duplicate(); giubbotti[u.id] = s.get("giubbotto", 0); u.scudo = s.get("scudo", 0)
			u.ha_zaino = s.get("ha_zaino", false); u.zaino.assign(s.get("zaino", [])); u.scarponi = s.get("scarponi", false)
			lame[u.id] = s.get("lama", {}).duplicate(); armi[u.id] = s.get("armi", []).duplicate(true); if not armi[u.id].is_empty(): fianco[u.id] = armi[u.id][0]
			_impugna(u)
		u.ap += u.doti.get("azione", 0) if u.ap > 0 else 0


## Come si arriva al mercato. Chi e uscito tiene tutto e guarisce dalle ferite; chi e caduto torna, ma quello che aveva addosso e rimasto la. I potenziamenti restano a tutti.
func esce() -> Dictionary:
	var v := viaggio.duplicate(true); v.al_mercato = true
	for u: UnitaCarte in units:
		if u.team != 0 or u.id >= v.squadra.size(): continue
		var s := {ruolo = int(u.role), doti = u.doti.duplicate(), vita_dote = u.doti.get("vita", 0), soldi = soldi[u.id], morti = morti[u.id]}
		if u.id not in salvi: s.vita = ceili(u.max_hp / float(Campagna.RITORNO)); s.bende = Scorte.bende(u.role); s.caduto = true; v.squadra[u.id] = s; continue
		s.merge({vita = _vita_fuori.get(u.id, u.max_hp), mano = Array(u.mano), bende = bende[u.id], antidoti = antidoti[u.id], stecche = stecche[u.id], colpi = colpi[u.id], cariche = cariche[u.id], pistola = pistole[u.id],
			gadget = gadget[u.id].duplicate(), giubbotto = giubbotti[u.id], scudo = u.scudo, ha_zaino = u.ha_zaino, zaino = Array(u.zaino), scarponi = u.scarponi, lama = lame[u.id].duplicate(), armi = armi[u.id].duplicate(true)})
		v.squadra[u.id] = s
	return v


var _vita_fuori: Dictionary[int, int] = {}    # chi e uscito -> con quanta vita

func _passo(u: UnitaCarte, from: Vector2i, ev: Array[Dictionary]) -> bool:
	var n := ev.size(); var avanti := super(u, from, ev)
	for i in range(n, ev.size()): if ev[i].type == "escaped": _vita_fuori[ev[i].unit] = ev[i].vita
	return avanti


# --- le ondate

func _comincia(ev: Array[Dictionary]) -> void:
	var o := orda_di(ondata + 1); _capi.clear(); for x: Array in o.get("boss", []): _capi.append(x[0])
	super(ev); ev[-1].contata = Campagna.contata(viaggio, ondata); ev[-1].grado = o.get("grado", 0)


## Il boss con la vita di questa ondata: lo stesso Macellaio torna piu grosso.
func _arriva_il_capo(ev: Array[Dictionary]) -> void:
	var suoi: Array = orda_di(ondata).get("boss", []); var quale := suoi.size() - _capi.size(); var prima := units.size(); super(ev)
	for i in range(prima, units.size()): if quale >= 0 and quale < suoi.size() and not BattagliaColosso.attaccato(units[i]): var z := units[i] as UnitaZombie; z.max_hp = suoi[quale][1]; z.hp = z.max_hp


## Nelle mappe della campagna i morti arrivano da dove dice la mappa: lontano dalla squadra e non sotto i suoi occhi, se si puo.
func ingressi() -> Array[Vector2i]:
	if _varchi.is_empty(): return super()
	var miei: Array[Vector2i] = []; for u in living(0): miei.append(u.cell)
	var suoi: Array[Vector2i] = []; var tutti: Array[Vector2i] = []
	for l in 4: tutti.append_array(_varchi[l]); if lati.is_empty() or l in lati: suoi.append_array(_varchi[l])
	for prova: Array[Vector2i] in [suoi, tutti]:
		var libere: Array[Vector2i] = prova.filter(func(c: Vector2i) -> bool: return board.is_walkable(c) and not _is_occupied(c))
		var out := BattagliaPresidio._oltre(libere, miei, Zombie.LONTANI).filter(func(c: Vector2i) -> bool: return not _vede(0, c))
		if out.is_empty(): out = BattagliaPresidio._oltre(libere, miei, BattagliaPresidio.MAI_ADDOSSO)
		if not out.is_empty(): return out
	return super()


func _apri(ev: Array[Dictionary]) -> void:
	if _via.is_empty() or _fermi: super(ev); return
	uscita.assign(_via); ev.append({type = "exit", cells = uscita.duplicate(), seen_by = [0, 1]})


# --- i soldi

func _incassa(chi: int, n: int, perche: String, ev: Array[Dictionary]) -> void:
	if n > 0: soldi[chi] += n; ev.append({type = "soldi", unit = chi, quanti = soldi[chi], piu = n, perche = perche, seen_by = [0]})


func apply(a: Dictionary) -> Array[Dictionary]:
	_autore = a.get("unit", -1) if current_team == 0 and a.get("unit", -1) is int else -1; _da_pagare.clear()
	var ondate := pulite; var ev := super(a); _autore = -1
	if fase != Fase.FUGA or pulite > ondate: for p: Array in _da_pagare: _incassa(p[0], p[1], "morto", ev)   # a uscita aperta i morti non finiscono piu: niente soldi a chi resta
	if pulite > ondate: for u in living(0): _incassa(u.id, Campagna.PER_ONDATA, "ondata", ev)
	return ev


func _muoiono(chi: Array, ev: Array[Dictionary]) -> void: var era := _adesso; _adesso = ev; super(chi, ev); _adesso = era


func _cade(x: UnitaCarte) -> void:
	var prima := abbattuti; super(x)
	if abbattuti <= prima: return
	var chi := _chi_e_stato(x); var z := x as UnitaZombie; var n := Campagna.PER_CAPO if _e_un_capo(z) else Campagna.PER_MORTO
	if chi < 0: chi = _piu_povero()                       # fuoco, torrette, trappole di nessuno: i soldi non si buttano, ma non e un'uccisione sua
	elif fase != Fase.FUGA: morti[chi] += 1
	if chi >= 0: _da_pagare.append([chi, n])


func _e_un_capo(z: UnitaZombie) -> bool: return z.era < 0 and orda_di(maxi(1, ondata)).get("boss", []).any(func(b: Array) -> bool: return b[0] == z.tipo and b[1] == z.max_hp)


## Nel turno della squadra e chi agisce. In quello dei morti e chi ha tirato di guardia o di reazione.
func _chi_e_stato(x: UnitaCarte) -> int:
	if _autore >= 0 and units[_autore].team == 0: return _autore
	for i in range(_adesso.size() - 1, -1, -1):
		var e := _adesso[i]; var u: Variant = e.get("unit", -1)
		if e.type != "eliminated" and u is int and u >= 0 and u < units.size() and units[u].team == 0 and e.get("target", -1) == x.id: return u
	return -1


func _piu_povero() -> int:
	var out := -1
	for u in living(0): if out < 0 or soldi[u.id] < soldi[out]: out = u.id
	return out


## Il silenziatore comprato al mercato.
func _muto(u: UnitaCarte) -> bool: return u.doti.has("muto") or super(u)
