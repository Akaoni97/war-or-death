class_name Cronaca
extends RefCounted
## Tiene il conto di cio che succede in partita, leggendo gli eventi delle regole. Serve al riepilogo finale (interfaccia/riepilogo.gd)
## e alle scritte del colpo decisivo. Non decide niente e durante la partita non mostra niente: non puo svelare chi e nascosto.

const VOCI := {danni = 0, subiti = 0, tiri = 0, segno = 0, giu = 0, ripari = 0, rialzati = 0, curati = 0}
const NESSUNO := {u = -1, g = -1}
var soldati: Array[Dictionary] = []      # uno per soldato, stesso ordine di battle.units
var giocatori: Array[Dictionary] = []    # cooperativa: uno per giocatore
var giocatore := -1                      # cooperativa: chi sta giocando adesso. -1 altrove
var caduta := {}                         # soldato -> {da, causa} dell'ultima volta che e andato a terra
var _usato := {}                         # soldato -> giocatore che lo ha mosso per ultimo
var _ultimo := {}                        # soldato -> {da, causa} dell'ultimo danno
var _feritore := {}                      # soldato -> chi gli ha aperto la ferita
var _trappole: Array[Dictionary] = []    # {to, da, team}
var _molotov: Array[Dictionary] = []     # {to, da}


func _init(quanti := Battle.IN_SQUADRA * 2) -> void:
	for i in quanti: soldati.append(VOCI.duplicate())
	for i in 2: giocatori.append(VOCI.duplicate())


## I cani non hanno una scheda loro. cinofili: soldato di ogni squadra a cui vanno i morsi.
var cinofili := [-1, -1]
func _padrone(cane: int) -> int: return cinofili[Battle.lato(cane)]
static func _e_cane(id: int) -> bool: return Battle.cani and id >= Battle.IN_SQUADRA * 2


func _chi(id: int) -> Dictionary: return {u = id, g = _usato.get(id, -1)}


func _conta(chi: Dictionary, voce: String, n := 1) -> void:
	if chi.u >= 0: soldati[chi.u][voce] += n
	if chi.g >= 0: giocatori[chi.g][voce] += n


## a: il comando dato alle regole. ev: cosa hanno risposto.
func segna(a: Dictionary, ev: Array[Dictionary]) -> void:
	if ev.is_empty(): return
	if a.has("unit") and Battle.lato(a.unit) == 0 and giocatore >= 0: _usato[a.unit] = giocatore
	var autore := NESSUNO; var causa := ""
	for e in ev:
		match e.type:
			"shot":
				autore = _chi(e.unit); causa = "tiro"; _conta(autore, "tiri")
				if e.hit: _conta(autore, "segno"); _danno(autore, e.target, e, causa)
			"knife": autore = _chi(e.unit); causa = "coltello"; _danno(autore, e.target, e, causa)
			"morso":   # il merito e di chi lo porta
				autore = _chi(_padrone(e.unit)); causa = "cane"; if e.hit: _danno(autore, e.target, e, causa)
			"lancia":
				autore = _chi(e.unit); causa = "lancia"
				if e.tipo == Lanciagranate.Colpo.INCENDIARIO: _molotov.push_front({to = e.to, da = autore})
			"potere", "cane_morde":   # il mana delle orde (carte/battaglia_mana.gd)
				autore = _chi(e.unit); causa = "cane" if e.type == "cane_morde" else ("granata" if e.quale in [Mana.Potere.GRANATA, Mana.Potere.LANCIA] else "carta")
				if e.type == "cane_morde": _danno(autore, e.target, e, causa)
				else: for id: int in e.danni: _danno(autore, id, {damage = e.danni[id][0], absorbed = e.danni[id][1]}, causa)
			"barrel": autore = _chi(e.unit); causa = "barile"; _conta(autore, "tiri"); if e.hit: _conta(autore, "segno")
			"card":
				autore = _chi(e.unit); causa = "granata" if e.id == Carte.Id.GRANATA else "carta"
				if e.id in [Carte.Id.CLAYMORE, Carte.Id.FILO]: _trappole.push_front({to = e.to, da = autore, team = Battle.lato(e.unit)})
				elif e.id == Carte.Id.MOLOTOV: _molotov.push_front({to = e.to, da = autore})
			"trap": autore = _di_trappola(e); causa = "claymore" if e.tipo == Carte.Id.CLAYMORE else "filo"; _danno(autore, e.unit, e, causa)   # il filo ferisce dopo, con lo scoppio
			"hurt":
				match e.get("causa", ""):
					"fuoco": _danno(_molotov[0].da if not _molotov.is_empty() else NESSUNO, e.unit, e, "fuoco")
					"vampata": _danno(autore, e.unit, e, "barile")
					"scossa": _danno(autore, e.unit, e, "scossa")
					"sangue": _danno(_feritore.get(e.unit, NESSUNO), e.unit, e, "sangue")
					_: _danno(autore, e.unit, e, causa)
			"bleed": _feritore[e.unit] = autore
			"eliminated":
				caduta[e.unit] = _ultimo.get(e.unit, {da = NESSUNO, causa = ""}); var da: Dictionary = caduta[e.unit].da
				if da.u >= 0 and Battle.lato(da.u) != Battle.lato(e.unit): _conta(da, "giu")
			"cover": if e.giu: _conta(autore, "ripari")
			"revive": _conta(_chi(e.unit), "rialzati")
			"dart", "medica": _conta(_chi(e.unit), "curati", e.amount)
			"stabilizza": if not e.chi.is_empty(): _conta(_chi(e.unit), "curati", e.quanto * e.chi.size())
			"heal", "sollievo": if autore.u >= 0: _conta(autore, "curati", e.amount)


## Il fuoco amico si subisce, ma non e un merito.
func _danno(chi: Dictionary, id: int, e: Dictionary, causa: String) -> void:
	var n: int = e.damage + e.get("absorbed", 0)
	if not _e_cane(id): soldati[id].subiti += n
	_ultimo[id] = {da = chi, causa = causa}
	if chi.u >= 0 and Battle.lato(chi.u) != Battle.lato(id): _conta(chi, "danni", n)


func _di_trappola(e: Dictionary) -> Dictionary:
	for t in _trappole: if t.to in e.celle: return t.da
	return NESSUNO


static func mira(s: Dictionary) -> int: return roundi(100.0 * s.segno / s.tiri) if s.tiri > 0 else 0


static func punti(s: Dictionary) -> float: return s.danni + 3.0 * s.giu + 3.0 * s.rialzati + 0.5 * s.curati + 0.5 * s.ripari


## Il migliore in campo, di tutte e due le squadre. A pari merito chi ha vinto, poi chi ha preso meno danni.
func migliore(vincitore: int) -> int:
	return _primo(func(i: int) -> float: return punti(soldati[i]) + (0.2 if Battle.lato(i) == vincitore else 0.0) - soldati[i].subiti * 0.001)


## Chi e primo in una voce, oppure -1 se non l'ha fatto nessuno.
func primo(voce: String) -> int:
	if voce == "mira":   # almeno tre tiri: uno solo a segno non e mira
		var i := _primo(func(k: int) -> float: return mira(soldati[k]) * 100.0 + soldati[k].segno if soldati[k].tiri >= 3 else -1.0)
		return i if soldati[i].tiri >= 3 and soldati[i].segno > 0 else -1
	var i := _primo(func(k: int) -> float: return soldati[k][voce] * 100.0 + punti(soldati[k]))
	return i if soldati[i][voce] > 0 else -1


func _primo(valore: Callable) -> int:
	var i := 0
	for k in soldati.size(): if not _e_cane(k) and valore.call(k) > valore.call(i): i = k
	return i


## Somma di una squadra.
func squadra(t: int) -> Dictionary:
	var s := VOCI.duplicate()
	for i in soldati.size(): if Battle.lato(i) == t: for v in s: s[v] += soldati[i][v]
	return s
