class_name BattagliaCampagna
extends BattagliaColosso
## Una mappa della CAMPAGNA ZOMBIE: BattagliaColosso con le cinque ondate della tappa, i boss suoi, i soldi e i potenziamenti comprati al mercato. Numeri in Campagna.
## La roba di ognuno entra dal viaggio con `entra()` e ci torna con `esce()`: chi vince va al mercato, chi e caduto ci torna a mani vuote.
##
## Eventi nuovi: soldi {quanti, piu, perche}

var viaggio := {}
var _varchi: Array = []                       # da dove entrano i morti, per lato; vuoto = da tutto il bordo
var _via: Array[Vector2i] = []                # l'uscita scritta nella mappa; vuota = la sceglie il gioco
var soldi := 0


static func parti(m: Mappa, tavola: TavolaCarte, v: Dictionary) -> BattagliaCampagna:
	var us := squadra(m, tavola, v.squadra.map(func(s: Dictionary) -> int: return s.ruolo)); var sua := m as MappaCampagna
	if sua != null: for i in us.size(): us[i].cell = m.partenze[0][i]
	var b := BattagliaCampagna.new(tavola, us, v.seme * 7 + v.tappa, m.casse_carte, (m as MappaSupermercatoZombie).dove_si_fruga() if m is MappaSupermercatoZombie else Bottino.dove(m))
	if sua != null: b._varchi = sua.ingressi_; b._via = sua.uscita_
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
	viaggio = v; soldi = v.soldi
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
	var v := viaggio.duplicate(true); v.soldi = soldi; v.al_mercato = true
	for u: UnitaCarte in units:
		if u.team != 0 or u.id >= v.squadra.size(): continue
		var s := {ruolo = int(u.role), doti = u.doti.duplicate(), vita_dote = u.doti.get("vita", 0)}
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

func _incassa(n: int, perche: String, ev: Array[Dictionary]) -> void:
	if n > 0: soldi += n; ev.append({type = "soldi", quanti = soldi, piu = n, perche = perche, seen_by = [0]})


func apply(a: Dictionary) -> Array[Dictionary]:
	var prima := abbattuti; var ondate := pulite; var ev := super(a)
	if fase != Fase.FUGA or pulite > ondate: _incassa((abbattuti - prima) * Campagna.PER_MORTO, "morti", ev)   # a uscita aperta i morti non finiscono piu: niente soldi a chi resta
	if pulite > ondate: _incassa(Campagna.PER_ONDATA + Campagna.PER_BOSS[orda_di(pulite).get("grado", 0)], "ondata", ev)
	return ev
