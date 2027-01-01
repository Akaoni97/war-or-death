class_name Giocatori
## IN QUANTI SI GIOCA (Luca, 29/12/2026). In due: due operatori a testa e il quinto al computer. In tre: sei operatori, due a testa, niente computer.
## Nel DeathMatch fra persone le squadre restano da cinque: in tre uno ha una squadra intera e gli altri due si dividono l'altra, in quattro due e due; il quinto di chi si divide e del computer.
## I giocatori sono 0, 1, 2 e 3. Qui solo i conti: chi tocca lo dice partita_coppia.gd, chi e collegato online/rete.gd.

const COMPUTER := 9
const MASSIMO := 4
const COLORI := [Color(0.42, 0.70, 1.0), Color("ffa53a"), Color("7ee36b"), Color("d98bff")]
const DEL_COMPUTER := Color(0.72, 0.78, 0.70)


static func e_persona(chi: int) -> bool: return chi >= 0 and chi < MASSIMO
static func colore(chi: int) -> Color: return COLORI[chi] if e_persona(chi) else DEL_COMPUTER
static func di_serie(quanti: int) -> Array[String]:
	var out: Array[String] = []
	for i in quanti: out.append("Giocatore %d" % (i + 1))
	return out


## Quanti operatori ha una squadra, in quelle modalita. Da chiamare prima di scegliere la squadra e prima di ogni partita.
static func operatori(persone: int, a_squadre := false) -> int: return 6 if persone == 3 and not a_squadre else 5
static func imposta(persone := 1, a_squadre := false) -> void: Battle.IN_SQUADRA = operatori(persone, a_squadre)


# --- chi comanda chi, nella squadra di tutti

## Quella di partenza: uno ciascuno a giro. In due l'ultimo dei cinque e del computer.
static func solita(quanti: int, persone := 2) -> Array:
	if persone == 3: return [0, 1, 2, 0, 1, 2].slice(0, quanti)
	return [0, 1, 0, 1] if quanti < 5 else [0, 1, 0, 1, COMPUTER]


static func valida(d: Array, quanti: int, persone := 2) -> bool:
	return d.size() == quanti and range(persone).all(func(chi: int) -> bool: return d.count(chi) == 2) and d.all(func(x: Variant) -> bool: return x is int and (x == COMPUTER or x >= 0 and x < persone))


# --- DeathMatch a squadre: lati dice la squadra di ogni giocatore

## Uno contro due, o due contro due.
static func lati_soliti(persone: int) -> Array: return [0, 1, 1] if persone == 3 else [0, 0, 1, 1]


## I modi di dividersi, da far girare con un tasto: in tre chi sta da solo, in quattro chi sta col primo.
static func lati_dopo(lati: Array) -> Array:
	var modi := [[0, 1, 1], [1, 0, 1], [1, 1, 0]] if lati.size() == 3 else [[0, 0, 1, 1], [0, 1, 0, 1], [0, 1, 1, 0]]
	return modi[(modi.find(lati) + 1) % modi.size()]


static func lati_validi(lati: Variant, persone: int) -> bool:
	if not lati is Array or lati.size() != persone: return false
	var l := lati_soliti(persone)
	for i in 3:
		if l == lati: return true
		l = lati_dopo(l)
	return false


static func di_squadra(lati: Array, t: int) -> Array: return range(lati.size()).filter(func(i: int) -> bool: return lati[i] == t)


## La divisione di una squadra, coi giocatori veri. Chi e da solo la comanda tutta; chi e in due ha due operatori a testa e il quinto al computer.
static func divisi_di(lati: Array, t: int, scelti: Array = []) -> Array:
	var chi := di_squadra(lati, t)
	if chi.size() < 2: var tutti := []; tutti.resize(5); tutti.fill(chi[0] if not chi.is_empty() else COMPUTER); return tutti
	var d := scelti if valida(scelti, 5) else solita(5)
	return d.map(func(x: int) -> int: return chi[x] if x < 2 else COMPUTER)
