class_name Supercolpo
## L'INCASSO DEL SUPERMERCATO, il secondo colpo del Bottino (29/12/2026). Solo dati, IN PROVA. Regole: battaglia_banca.gd. Pianta: mappe/mappa_supercolpo.gd, il Supermercato di sempre con la cella frigo chiusa.
##   i quattro sacchi sono nella cella, dall'altra parte del negozio. Il codice e in ufficio o alle casse
##   senza codice c'e la porta di servizio della cella, che fa suonare tutto

const VITA_NEMICO := 4
const CAVEAU := [[Vector2i(17, 14), Vector2i(17, 15)]]
const BRECCIA := [[Vector2i(13, 16), Vector2i(14, 16)]]
const DENTRO := Rect2i(14, 15, 6, 3)
const COMBINAZIONE: Array[Vector2i] = [Vector2i(5, 0), Vector2i(7, 0), Vector2i(6, 11)]

const A := Estrazione.Modo.APPOSTATO
const I := Estrazione.Modo.IMBOSCATA
const C := Estrazione.Modo.CACCIATORE
const NEMICI := [
	{gruppo = "ufficio", modo = A, ruolo = Unit.Role.SHADOW, cella = Vector2i(8, 1), verso = Vector2i(-1, 0), arma = "grillo", tasche = []},
	{gruppo = "ufficio", modo = A, ruolo = Unit.Role.ASSAULT, cella = Vector2i(5, 2), verso = Vector2i(1, 0), arma = "grillo", tasche = [Carte.Id.KIT]},
	{gruppo = "corsie nord", modo = A, ruolo = Unit.Role.ASSAULT, cella = Vector2i(12, 4), verso = Vector2i(-1, 0), arma = "raganella", tasche = []},
	{gruppo = "corsie sud", modo = A, ruolo = Unit.Role.SHADOW, cella = Vector2i(9, 13), verso = Vector2i(-1, 0), arma = "grillo", tasche = [Carte.Id.MIRA]},
	{gruppo = "frighi", modo = A, ruolo = Unit.Role.HEAVY, cella = Vector2i(17, 12), verso = Vector2i(-1, 0), arma = "tasso", tasche = [Carte.Id.PIASTRA]},
	{gruppo = "navata", modo = I, ruolo = Unit.Role.SNIPER, cella = Vector2i(16, 7), verso = Vector2i(-1, 0), arma = "grillo", tasche = []},
	{gruppo = "cella", modo = A, ruolo = Unit.Role.ASSAULT, cella = Vector2i(16, 16), verso = Vector2i(1, 0), arma = "calabrone", tasche = []},
	{gruppo = "ronda est", modo = C, ruolo = Unit.Role.ASSAULT, cella = Vector2i(21, 7), verso = Vector2i(0, 1), arma = "grillo", tasche = [Carte.Id.GRANATA]},
	{gruppo = "ronda sud", modo = C, ruolo = Unit.Role.HEAVY, cella = Vector2i(21, 15), verso = Vector2i(0, -1), arma = "grillo", tasche = []}]
const RONDE := {"ronda est": [Vector2i(18, 8), Vector2i(12, 6), Vector2i(6, 8), Vector2i(3, 9)], "ronda sud": [Vector2i(18, 9), Vector2i(12, 13), Vector2i(6, 13), Vector2i(3, 14)]}

const ONDATE := [{dopo = 3, quanti = 2}, {dopo = 5, quanti = 2}, {dopo = 7, quanti = 2}]
const LATI := {"OVEST": [Vector2i(0, 8), Vector2i(0, 10)], "EST": [Vector2i(23, 8), Vector2i(23, 10)], "NORD": [Vector2i(20, 0), Vector2i(21, 0)]}
const RINFORZI := [{ruolo = Unit.Role.ASSAULT, arma = "raganella"}, {ruolo = Unit.Role.SHADOW, arma = "grillo"}]
const RINFORZI_VIA: Array[Vector2i] = [Vector2i(17, 13), Vector2i(12, 9), Vector2i(8, 9), Vector2i(20, 9)]

const PORTE := [[Vector2i(6, 3), Vector2i(6, 2), "ufficio"], [Vector2i(10, 1), Vector2i(9, 1), "ufficio"]]
const USCITE := [
	{nome = "PIAZZALE", celle = [Vector2i(0, 8), Vector2i(0, 9)]}, {nome = "SCARICO MERCI", celle = [Vector2i(23, 8), Vector2i(23, 9)]}, {nome = "RETRO", celle = [Vector2i(21, 17), Vector2i(22, 17)]}]

const G := Estrazione.Genere
const POSTI := {
	Vector2i(14, 15): G.SACCO, Vector2i(15, 17): G.SACCO, Vector2i(19, 15): G.SACCO, Vector2i(19, 17): G.SACCO,
	Vector2i(16, 17): G.ARMA, Vector2i(18, 17): G.PROTEZIONE, Vector2i(18, 1): G.ARMA, Vector2i(18, 3): G.CURA, Vector2i(15, 2): G.PISTOLA, Vector2i(5, 14): G.CURA, Vector2i(10, 4): G.PISTOLA,
	Vector2i(11, 10): G.MUNIZIONI, Vector2i(12, 7): G.MUNIZIONI, Vector2i(8, 15): G.PROTEZIONE, Vector2i(15, 13): G.SPUNTINO, Vector2i(5, 16): G.SPUNTINO}

const PAROLE := {
	il = "LA CELLA", segno = "CELLA FRIGO", segno_chiuso = "CELLA CHIUSA", segno_breccia = "PORTA DI SERVIZIO",
	compito = "trovate il codice, aprite la cella frigo, uscite coi sacchi", apre = "apre la cella frigo", apre_fatto = "adesso aprite la cella frigo", aperto = "La cella è aperta. Al primo sacco suona l'allarme",
	apri = "APRI LA CELLA: %d azione. La porta fa rumore, chi è vicino vi sente", chiuso_si = "CELLA FRIGO: vai davanti alla porta e clicca qui, 1 azione", chiuso_no = "CELLA FRIGO: chiusa. Serve il codice, oppure la porta di servizio",
	breccia = "SFONDA LA PORTA DI SERVIZIO: %d azioni. Si entra nella cella senza codice, ma suona subito l'allarme e i rinforzi arrivano prima", murata = "PORTA DI SERVIZIO: con %d azioni si entra nella cella senza codice. Suona subito l'allarme"}
