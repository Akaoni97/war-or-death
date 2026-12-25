class_name Inizio
## Chi comincia si decide con l'intercettazione radio (interfaccia/sorteggio.gd). Qui si pareggiano i conti mappa per mappa.
## Dalle partite simulate computer contro computer: a Supermercato e Ospedale chi comincia finisce per primo sotto tiro. Il primo turno e corto per
## tutte e due le squadre (scelta di Nicholas, 25/12/2026) e chi comincia ha una carta in piu a soldato, perche il turno corto da solo non bastava.
## Nelle mappe grandi arriva per primo al centro, quindi le carte in piu le ha l'altro. Le altre sono gia pari. I risultati sono in CARTE.md.

## nome della mappa -> azioni: quante ne ha ogni soldato nel primo turno, per tutte e due le squadre.
## carte_primo e carte_secondo: quante in piu per chi comincia e per chi va secondo, una a soldato.
const MAPPE := {
	"Supermercato": {azioni = 1, carte_primo = 5},
	"Ospedale": {azioni = 1, carte_primo = 5},
	"Citta distrutta": {carte_secondo = 5},
	"Cittadina (tavola tecnica)": {carte_secondo = 4},
}
const CARTE := ["carte_primo", "carte_secondo"]


static func applica(b: BattagliaTattica, mappa: String, primo: int) -> void:
	b.comincia(primo); var r: Dictionary = MAPPE.get(mappa, {})
	b.primo_turno = r.get("azioni", 0); b.accorcia()
	for t in 2: for i in r.get(CARTE[t], 0): b._pesca(b.units[Battle.numero(primo if t == 0 else 1 - primo, i % Battle.IN_SQUADRA)])


## Le due strade, scritte per chi sceglie.
static func spiega(mappa: String) -> Array[String]:
	var due := in_piu(mappa, 1)
	return ["Muovi per primo" + in_piu(mappa, 0), "Muovi per secondo" + (due if due != "" else " e vedi che cosa fanno")]


## Le carte in piu di chi comincia (0) o di chi va secondo (1), da attaccare a una frase; vuoto se non ne ha.
static func in_piu(mappa: String, posto: int) -> String:
	var n: int = MAPPE.get(mappa, {}).get(CARTE[posto], 0)
	return "" if n < 1 else (", una carta in più a testa" if n == Battle.IN_SQUADRA else ", con %d carte in più" % n)


## Cosa cambia per tutti in questa mappa; vuoto dove si parte come sempre.
static func nota(mappa: String) -> String:
	return "Primo turno corto: una sola azione a soldato" if MAPPE.get(mappa, {}).get("azioni", 0) == 1 else ""
