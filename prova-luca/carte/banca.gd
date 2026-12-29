class_name Banca
## LA BANCA, il terzo colpo del Bottino e il piu duro (tavola di Nicholas "Diorama 2D Banca", 28/12/2026; fuori dall'Estrazione dal 29/12/2026, scelta di Luca). Gli altri colpi hanno gli stessi nomi: Rapine. Qui i dati e i numeri, tutti IN PROVA. Regole: battaglia_banca.gd. Pianta e grafica: mappe/mappa_banca.gd.
##   1. la COMBINAZIONE sta al primo piano o in direzione, e ogni volta cambia posto
##   2. con quella si apre il CAVEAU; senza, si puo buttare giu la breccia murata sul retro, ma suona tutto
##   3. dentro ci sono cinque SACCHI, uno a testa: chi ne porta uno ha una tasca e un passo in meno
##   4. al primo sacco scatta l'ALLARME: le uscite si sbloccano e arrivano i rinforzi
##   5. chi cade lascia il sacco a terra; un compagno lo riprende passandoci sopra

const SACCO_PASSO := 1           # passi in meno
const SACCO_TASCA := 1           # tasche in meno
const APRE := 1                  # azioni per il caveau, con la combinazione
const FRETTA := 1                # dalla breccia i rinforzi arrivano un turno prima
const FORZA := 2                 # azioni per la breccia: un turno intero

const VITA_NEMICO := Estrazione.NEMICO_VITA
const CAVEAU := [[Vector2i(15, 10), Vector2i(16, 10)], [Vector2i(15, 11), Vector2i(16, 11)]]
const BRECCIA := [[Vector2i(22, 11), Vector2i(21, 11)]]
const DENTRO := Rect2i(16, 9, 6, 5)

## Dove puo stare la combinazione.
const COMBINAZIONE: Array[Vector2i] = [Vector2i(6, 2), Vector2i(9, 4), Vector2i(14, 2), Vector2i(19, 4)]

const A := Estrazione.Modo.APPOSTATO
const I := Estrazione.Modo.IMBOSCATA
const C := Estrazione.Modo.CACCIATORE

const NEMICI := [
	{gruppo = "archivio", modo = A, ruolo = Unit.Role.SHADOW, cella = Vector2i(7, 2), verso = Vector2i(0, 1), arma = "grillo", tasche = []},
	{gruppo = "archivio", modo = A, ruolo = Unit.Role.ASSAULT, cella = Vector2i(8, 3), verso = Vector2i(0, 1), arma = "raganella", tasche = [Carte.Id.MIRA]},
	{gruppo = "archivio", modo = A, ruolo = Unit.Role.ASSAULT, cella = Vector2i(5, 4), verso = Vector2i(1, 0), arma = "grillo", tasche = []},
	{gruppo = "piano rotto", modo = A, ruolo = Unit.Role.ASSAULT, cella = Vector2i(13, 3), verso = Vector2i(0, 1), arma = "calabrone", tasche = []},
	{gruppo = "sportelli", modo = A, ruolo = Unit.Role.ASSAULT, cella = Vector2i(10, 7), verso = Vector2i(0, 1), arma = "grillo", tasche = []},
	{gruppo = "sportelli", modo = A, ruolo = Unit.Role.SHADOW, cella = Vector2i(13, 7), verso = Vector2i(0, 1), arma = "grillo", tasche = [Carte.Id.KIT]},
	{gruppo = "direzione", modo = A, ruolo = Unit.Role.HEAVY, cella = Vector2i(20, 5), verso = Vector2i(-1, 0), arma = "tasso", tasche = [Carte.Id.PIASTRA]},
	{gruppo = "direzione", modo = A, ruolo = Unit.Role.SHADOW, cella = Vector2i(17, 3), verso = Vector2i(1, 0), arma = "grillo", tasche = []},
	{gruppo = "corridoio", modo = I, ruolo = Unit.Role.SNIPER, cella = Vector2i(20, 7), verso = Vector2i(-1, 0), arma = "grillo", tasche = []},
	{gruppo = "ronda sud", modo = C, ruolo = Unit.Role.ASSAULT, cella = Vector2i(22, 16), verso = Vector2i(-1, 0), arma = "grillo", tasche = []},
	{gruppo = "ronda nord", modo = C, ruolo = Unit.Role.HEAVY, cella = Vector2i(20, 1), verso = Vector2i(-1, 0), arma = "grillo", tasche = [Carte.Id.GRANATA]}]
const RONDE := {"ronda sud": [Vector2i(12, 16), Vector2i(5, 16), Vector2i(3, 11)], "ronda nord": [Vector2i(13, 1), Vector2i(4, 1), Vector2i(3, 6)]}

## Quando suona: a ogni ondata il lato lo sceglie il caso, fra quelli ancora liberi. dopo = quanti turni nemici dopo l'allarme.
const ONDATE := [{dopo = 2, quanti = 2}, {dopo = 4, quanti = 2}, {dopo = 6, quanti = 3}]
const LATI := {"NORD": [Vector2i(12, 0), Vector2i(13, 0), Vector2i(11, 0)], "SUD": [Vector2i(14, 17), Vector2i(15, 17), Vector2i(13, 17)], "OVEST": [Vector2i(0, 12), Vector2i(0, 13), Vector2i(0, 11)]}
const RINFORZI := [{ruolo = Unit.Role.ASSAULT, arma = "raganella"}, {ruolo = Unit.Role.SHADOW, arma = "grillo"}, {ruolo = Unit.Role.HEAVY, arma = "calabrone"}]
const RINFORZI_VIA: Array[Vector2i] = [Vector2i(14, 11), Vector2i(17, 11), Vector2i(9, 11), Vector2i(18, 8)]   # al caveau, poi in giro per l'atrio

const PORTE := [
	[Vector2i(4, 8), Vector2i(5, 8), "sportelli"], [Vector2i(4, 9), Vector2i(5, 9), "sportelli"],
	[Vector2i(6, 5), Vector2i(6, 4), "archivio"], [Vector2i(10, 3), Vector2i(9, 3), "archivio"],
	[Vector2i(18, 7), Vector2i(18, 6), "direzione"], [Vector2i(18, 1), Vector2i(18, 2), "direzione"]]

const USCITE := [
	{nome = "INGRESSO", celle = [Vector2i(0, 8), Vector2i(0, 9)]}, {nome = "VICOLO NORD", celle = [Vector2i(18, 0), Vector2i(19, 0)]},
	{nome = "RETRO", celle = [Vector2i(23, 7), Vector2i(23, 8)]}, {nome = "STRADA SUD", celle = [Vector2i(9, 17), Vector2i(10, 17)]}]

const G := Estrazione.Genere
const POSTI := {
	Vector2i(17, 9): G.SACCO, Vector2i(19, 9): G.SACCO, Vector2i(17, 13): G.SACCO, Vector2i(19, 13): G.SACCO, Vector2i(21, 13): G.SACCO,
	Vector2i(8, 4): G.ARMA, Vector2i(5, 2): G.CURA, Vector2i(11, 2): G.PISTOLA, Vector2i(15, 3): G.MUNIZIONI,
	Vector2i(21, 6): G.ARMA, Vector2i(16, 5): G.CURA, Vector2i(21, 2): G.PROTEZIONE,
	Vector2i(9, 6): G.PISTOLA, Vector2i(13, 6): G.PROTEZIONE, Vector2i(15, 15): G.MUNIZIONI, Vector2i(6, 13): G.PISTOLA, Vector2i(5, 15): G.SPUNTINO, Vector2i(9, 13): G.CURA,
	Vector2i(3, 2): G.MUNIZIONI, Vector2i(20, 16): G.MUNIZIONI, Vector2i(18, 15): G.ELETTRONICA}

const PAROLE := {
	il = "IL CAVEAU", segno = "CAVEAU", segno_chiuso = "CAVEAU CHIUSO", segno_breccia = "BRECCIA MURATA",
	compito = "trovate la combinazione, aprite il caveau, uscite coi sacchi", apre = "apre il caveau", apre_fatto = "adesso aprite il caveau", aperto = "Caveau aperto. Al primo sacco suona l'allarme",
	apri = "APRI IL CAVEAU: %d azione. La porta fa rumore, chi è vicino vi sente", chiuso_si = "CAVEAU: vai davanti alla porta e clicca qui, 1 azione", chiuso_no = "CAVEAU: chiuso. Serve la combinazione, oppure la breccia sul retro",
	breccia = "BUTTA GIÙ LA BRECCIA: %d azioni. Si entra senza combinazione, ma suona subito l'allarme e i rinforzi arrivano prima", murata = "BRECCIA MURATA: da fuori, con %d azioni, si entra nel caveau senza combinazione. Suona subito l'allarme"}
