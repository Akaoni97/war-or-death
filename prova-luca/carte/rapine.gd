class_name Rapine
## BOTTINO (idea di Luca, 29/12/2026): i colpi, in fila. Si entra in una mappa, si prende il sacco, si esce, e a casa i soldi si accumulano (carte/covo.gd).
## Ogni colpo e una classe di soli dati con gli stessi nomi (Negozietto, Supercolpo, Banca): qui c'e la fila, quanto vale un sacco, e quale si sta giocando. Regole, uguali per tutti: carte/battaglia_banca.gd.
## Tutti i numeri sono IN PROVA (SOSPESI.md).

## valore: quanto vale ogni sacco portato fuori. Il colpo riesce se ne esce almeno uno: allora si apre il prossimo.
const FILA := [
	{id = "negozietto", luogo = "negozietto", titolo = "IL NEGOZIETTO", breve = "IL NEGOZIETTO", cosa = "CHIAVI", codici = false, cella = Vector2i(12, 10), valore = 150, sacchi = 3, guardie = "6 guardie", grado = "FACILE",
		testo = "Un alimentari di quartiere che la sera fa da banca a gente poco raccomandabile. Un sacco è nella cassa, gli altri due nel retro chiuso a chiave. Le chiavi sono sotto il bancone o nell'ufficio.", trovato = "Chiavi trovate: adesso il retro si può aprire"},
	{id = "supercolpo", luogo = "supercolpo", titolo = "L'INCASSO DEL SUPERMERCATO", breve = "SUPERMERCATO", cosa = "CODICE", codici = true, cella = Vector2i(5, 0), valore = 300, sacchi = 4, guardie = "9 guardie", grado = "MEDIO",
		testo = "L'incasso di Natale non è mai arrivato in banca: è nascosto nella cella frigo in fondo al negozio, con un codice sulla porta. Il codice è nell'ufficio del direttore, o alle casse.", trovato = "Codice trovato: adesso la cella si può aprire"},
	{id = "banca", luogo = "banca", titolo = "IL COLPO IN BANCA", breve = "LA BANCA", cosa = "COMBINAZIONE", codici = false, cella = Vector2i(19, 4), valore = 600, sacchi = 5, guardie = "11 guardie", grado = "DIFFICILE",
		testo = "Il caveau è ancora pieno. La combinazione l'ha scritta il direttore: è al primo piano o nel suo ufficio. Al primo sacco suona l'allarme: le uscite si sbloccano e arrivano i rinforzi.", trovato = "Combinazione trovata: adesso il caveau si può aprire"}]

static var qui: GDScript = Banca            # il colpo che si sta giocando: lo mette Estrazione.usa()


static func dati(luogo: String) -> GDScript: return {"negozietto": Negozietto, "supercolpo": Supercolpo}.get(luogo, Banca)
static func e_un_colpo(luogo: String) -> bool: return FILA.any(func(r: Dictionary) -> bool: return r.luogo == luogo)
static func quale(id: String) -> Dictionary:
	for r in FILA: if r.id == id: return r
	return {}
static func posto(id: String) -> int:
	for i in FILA.size(): if FILA[i].id == id: return i
	return -1
static func mappa(luogo: String) -> Mappa: return MappaNegozietto.new() if luogo == "negozietto" else (MappaSupercolpo.new() if luogo == "supercolpo" else MappaBanca.new())
