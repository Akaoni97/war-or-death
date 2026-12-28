class_name Inizio
## Chi comincia si decide con l'intercettazione radio (interfaccia/sorteggio.gd). Qui si pareggiano i conti mappa per mappa.
## Il primo round e corto dappertutto, in ogni modalita e su ogni mappa, online e offline: una sola azione a testa per tutte e due le squadre (scelta di Luca,
## 28/12/2026; prima era solo a Supermercato e Ospedale). Chi comincia finisce per primo sotto tiro: dove serve ha una carta in piu a soldato.
## Nelle mappe grandi arriva per primo al centro, quindi le carte in piu le ha l'altro. Le altre sono gia pari. I risultati sono in CARTE.md.

const AZIONI := 1              # a testa, nel primo round

## nome della mappa -> carte_primo e carte_secondo: quante in piu per chi comincia e per chi va secondo, una a soldato.
const MAPPE := {
	"Supermercato": {carte_primo = 5},
	"Ospedale": {carte_primo = 5},
	"Citta distrutta": {carte_secondo = 5},
	"Trincee": {carte_secondo = 5},   # scelta di Luca, 28/12/2026: col primo round corto chi comincia vinceva l'85%
	"Cittadina (tavola tecnica)": {carte_secondo = 4},
}
const CARTE := ["carte_primo", "carte_secondo"]


static func applica(b: BattagliaTattica, mappa: String, primo: int) -> void:
	b.comincia(primo); var r: Dictionary = MAPPE.get(mappa, {})
	corto(b)
	for t in 2: for i in r.get(CARTE[t], 0): b._pesca(b.units[Battle.numero(primo if t == 0 else 1 - primo, i % Battle.IN_SQUADRA)])


## Il primo round corto, subito dopo aver messo in campo la battaglia. Le modalita senza sorteggio chiamano solo questa.
static func corto(b: BattagliaTattica) -> void:
	b.primo_turno = AZIONI
	for u in b.living(b.current_team): u.ap = mini(u.ap, AZIONI)


## E ancora il primo round? Per la scritta fissa (interfaccia/hud/primo_round.gd).
static func in_corso(b: BattagliaTattica) -> bool: return b != null and b.primo_turno > 0 and b.round_number == 1 and not b.is_over


## Le due strade, scritte per chi sceglie.
static func spiega(mappa: String) -> Array[String]:
	var due := in_piu(mappa, 1)
	return ["Muovi per primo" + in_piu(mappa, 0), "Muovi per secondo" + (due if due != "" else " e vedi che cosa fanno")]


## Le carte in piu di chi comincia (0) o di chi va secondo (1), da attaccare a una frase; vuoto se non ne ha.
static func in_piu(mappa: String, posto: int) -> String:
	var n: int = MAPPE.get(mappa, {}).get(CARTE[posto], 0)
	return "" if n < 1 else (", una carta in più a testa" if n == Battle.IN_SQUADRA else ", con %d carte in più" % n)


## Cosa cambia per tutti.
static func nota() -> String: return "Primo turno corto: una sola azione a soldato"
