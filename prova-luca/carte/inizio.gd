class_name Inizio
## Chi comincia si decide con l'intercettazione radio (interfaccia/sorteggio.gd). Qui si pareggiano i conti mappa per mappa.
## Dalle partite simulate computer contro computer (24/12/2026): nel Supermercato chi comincia finisce per primo sotto tiro, quindi parte piano;
## nelle mappe grandi arriva per primo al centro, quindi l'altro ha carte in piu. Nel Magazzino e gia pari.

## nome della mappa -> azioni: quante ne ha ogni soldato di chi comincia, solo nel primo turno. carte: quante in piu per l'altra squadra, una a soldato.
const MAPPE := {
	"Supermercato": {azioni = 1},
	"Citta distrutta": {carte = 5},
	"Cittadina (tavola tecnica)": {carte = 4},
}


static func applica(b: BattagliaTattica, mappa: String, primo: int) -> void:
	b.comincia(primo); var r: Dictionary = MAPPE.get(mappa, {})
	if r.has("azioni"): for u in b.living(primo): u.ap = mini(u.ap, r.azioni)
	for i in r.get("carte", 0): b._pesca(b.units[Battle.numero(1 - primo, i % Battle.IN_SQUADRA)])


## Le due strade, scritte per chi sceglie.
static func spiega(mappa: String) -> Array[String]:
	var r: Dictionary = MAPPE.get(mappa, {})
	return ["Muovi per primo" + (", ma nel primo turno ogni soldato ha %d azione" % r.azioni if r.has("azioni") else ""), "Muovi per secondo" + (", con %d carte in più" % r.carte if r.has("carte") else " e vedi che cosa fanno")]
