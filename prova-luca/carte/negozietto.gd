class_name Negozietto
## IL NEGOZIETTO, il primo colpo del Bottino (Luca, 29/12/2026: "un negozietto, ci sono 5-6 guardie e ti fai un pochino di soldi"). Solo dati, IN PROVA. Regole: battaglia_banca.gd. Pianta e grafica: mappe/mappa_negozietto.gd.
##   un sacco e sulla cassa, davanti: chi si accontenta prende quello e scappa
##   due sono nel retro: con le chiavi si apre da dentro il negozio, senza si sfonda la porta sul vicolo e suona tutto

const VITA_NEMICO := 3
const CAVEAU := [[Vector2i(12, 6), Vector2i(12, 5)], [Vector2i(13, 6), Vector2i(13, 5)]]
const BRECCIA := [[Vector2i(13, 2), Vector2i(13, 3)], [Vector2i(14, 2), Vector2i(14, 3)]]
const DENTRO := Rect2i(10, 3, 6, 3)
const COMBINAZIONE: Array[Vector2i] = [Vector2i(12, 10), Vector2i(5, 4), Vector2i(9, 3)]

const A := Estrazione.Modo.APPOSTATO
const C := Estrazione.Modo.CACCIATORE
const NEMICI := [
	{gruppo = "negozio", modo = A, ruolo = Unit.Role.ASSAULT, cella = Vector2i(14, 9), verso = Vector2i(-1, 0), arma = "grillo", tasche = []},
	{gruppo = "negozio", modo = A, ruolo = Unit.Role.SHADOW, cella = Vector2i(10, 7), verso = Vector2i(0, 1), arma = "grillo", tasche = []},
	{gruppo = "ufficio", modo = A, ruolo = Unit.Role.HEAVY, cella = Vector2i(8, 4), verso = Vector2i(0, 1), arma = "tasso", tasche = [Carte.Id.KIT]},
	{gruppo = "retro", modo = A, ruolo = Unit.Role.ASSAULT, cella = Vector2i(14, 4), verso = Vector2i(-1, 0), arma = "grillo", tasche = []},
	{gruppo = "vicolo", modo = A, ruolo = Unit.Role.SHADOW, cella = Vector2i(3, 3), verso = Vector2i(0, 1), arma = "grillo", tasche = []},
	{gruppo = "ronda", modo = C, ruolo = Unit.Role.ASSAULT, cella = Vector2i(17, 1), verso = Vector2i(0, 1), arma = "grillo", tasche = [Carte.Id.MIRA]}]
const RONDE := {"ronda": [Vector2i(17, 10), Vector2i(12, 12), Vector2i(4, 12), Vector2i(3, 7), Vector2i(9, 1)]}

const ONDATE := [{dopo = 4, quanti = 2}, {dopo = 7, quanti = 2}]
const LATI := {"NORD": [Vector2i(9, 0), Vector2i(10, 0)], "EST": [Vector2i(19, 12), Vector2i(19, 15)]}
const RINFORZI := [{ruolo = Unit.Role.ASSAULT, arma = "grillo"}, {ruolo = Unit.Role.SHADOW, arma = "grillo"}]
const RINFORZI_VIA: Array[Vector2i] = [Vector2i(12, 7), Vector2i(9, 9), Vector2i(8, 13), Vector2i(3, 9)]

const PORTE := [[Vector2i(6, 2), Vector2i(6, 3), "ufficio"], [Vector2i(7, 2), Vector2i(7, 3), "ufficio"]]
const USCITE := [
	{nome = "STRADA OVEST", celle = [Vector2i(0, 13), Vector2i(0, 14)]}, {nome = "VICOLO DIETRO", celle = [Vector2i(3, 0), Vector2i(4, 0)]},
	{nome = "PARCHEGGIO", celle = [Vector2i(19, 4), Vector2i(19, 5)]}, {nome = "STRADA EST", celle = [Vector2i(19, 13), Vector2i(19, 14)]}]

const G := Estrazione.Genere
## Pronto soccorso in ufficio, le armi nel retro, i giubbotti accanto. E la pistola sotto il bancone, dove la tiene ogni negoziante.
const POSTI := {
	Vector2i(12, 9): G.SACCO, Vector2i(10, 3): G.SACCO, Vector2i(10, 5): G.SACCO,
	Vector2i(12, 8): G.PISTOLA, Vector2i(15, 5): G.ARMA, Vector2i(15, 3): G.PROTEZIONE, Vector2i(5, 5): G.CURA, Vector2i(4, 6): G.SPUNTINO,
	Vector2i(4, 5): G.MUNIZIONI, Vector2i(17, 3): G.MUNIZIONI}

const PAROLE := {
	il = "IL RETRO", segno = "RETRO", segno_chiuso = "RETRO CHIUSO", segno_breccia = "PORTA SUL VICOLO",
	compito = "un sacco è nella cassa, due nel retro. Le chiavi sono sotto il bancone o in ufficio", apre = "apre il retro", apre_fatto = "adesso aprite il retro", aperto = "Il retro è aperto. Al primo sacco suona l'allarme",
	apri = "APRI IL RETRO: %d azione. La serratura fa rumore, chi è vicino vi sente", chiuso_si = "RETRO: vai davanti alla porta e clicca qui, 1 azione", chiuso_no = "RETRO: chiuso a chiave. Servono le chiavi, oppure la porta sul vicolo",
	breccia = "SFONDA LA PORTA SUL VICOLO: %d azioni. Si entra nel retro senza chiavi, ma suona subito l'allarme e i rinforzi arrivano prima", murata = "PORTA SUL VICOLO: da fuori, con %d azioni, si entra nel retro senza chiavi. Suona subito l'allarme"}
