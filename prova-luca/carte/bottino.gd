class_name Bottino
## Cosa si trova e dove, nella SOPRAVVIVENZA ZOMBIE (idea di Luca, 25/12/2026): il posto dice cosa c'e dentro.
## Sei simboli (richiesta di Luca, 26/12/2026), gli stessi del DeathMatch:
##   ARMERIA    casse militari     un'arma, oppure un bel po' di colpi. A volte anche una carta da tiro
##   INFERMERIA farmaci            bende, stecche e tre cure: +1, +2, +3
##   VESTIARIO  armadietti         sempre un giubbotto, meta delle volte anche un altro pezzo
##   CIBO       frutta e frighi    da mangiare e da bere, mai medicine
##   ATTREZZI   veicoli            ferri, nastro, stecche, colpi, silenziatori
##   MISTO      tutto il resto     un po' di tutto e a sorpresa: i pesi, uguali per tutti, sono in Zombie.MISTO
## Le regole sono in battaglia_bottino.gd. Tutti i numeri sono qui.

const MILITARE := "militare"
const FARMACIA := "farmacia"
const VESTIARIO := "vestiario"
const CAPO := "capo"
const SICURI := [MILITARE, FARMACIA, VESTIARIO, CAPO]   # qui dentro c'e sempre quello che dicono

# --- punti strategici (idea di Luca, 25/12/2026): ogni notte allo stesso posto, cosi c'e un motivo per attraversare la mappa. L'infermeria e lo scaffale dei farmaci (Zombie.DOVE).
## Mappa nuova: una voce qui, in proporzione al posto. In una mappa arida: poche righe, o nessuna. Chi e qui vince su Zombie.DOVE.
const FISSI := {"Supermercato": {Vector2i(9, 1): MILITARE, Vector2i(14, 16): MILITARE, Vector2i(8, 15): VESTIARIO, Vector2i(15, 2): VESTIARIO, Vector2i(5, 0): CAPO},
	"Presidio": {Vector2i(25, 4): MILITARE, Vector2i(20, 12): MILITARE, Vector2i(0, 5): VESTIARIO, Vector2i(26, 15): VESTIARIO, Vector2i(0, 2): CAPO},
	"Casa": {Vector2i(15, 11): VESTIARIO, Vector2i(22, 2): MILITARE},
	"Strada": {Vector2i(21, 3): VESTIARIO, Vector2i(26, 3): MILITARE, Vector2i(18, 9): FARMACIA}}
const GENERI := {FARMACIA: Punti.INFERMERIA, MILITARE: Punti.ARMERIA, VESTIARIO: Punti.VESTIARIO, "cibo": Punti.CIBO, "veicolo": Punti.ATTREZZI,
	"cassa": Punti.MISTO, "ufficio": Punti.MISTO, "registratore": Punti.MISTO, "scaffale": Punti.MISTO, "carrelli": Punti.MISTO, CAPO: Punti.MISTO}   # posto -> simbolo. Mappa nuova con un posto nuovo: una voce qui
const NOMI := {VESTIARIO: "ARMADIETTI", CAPO: "SCRIVANIA DEL CAPO"}   # gli altri: Zombie.POSTI

# --- casse militari: basse e lunghe, ogni notte in posti diversi
const CASSE := 4               # all'inizio della partita, comprese quelle fisse dell'armeria (FISSI)
const CASSE_DISTA := 5         # passi, almeno, dal soldato piu vicino
const CASSE_TRA := 6           # caselle, almeno, tra una e l'altra: niente mucchi
const GRADO := 2               # quante orde "avanti" e l'arma che c'e dentro (Ondate.DA_ORDA): alla prima orda si trovano gia quelle della terza

# --- equipaggiamento
const ARMI := 2                # armi trovate che ognuno porta, oltre alla pistola
const CAMBIO := 1              # azioni per cambiare quella in mano (Luca: "ti costa un turno")

# --- cosa c'e dentro, su cento. Le voci in CARTE_DI sono carte. Numeri IN PROVA (SOSPESI.md 55)
const CARTE_DI := {pastiglie = Carte.Id.PASTIGLIE, kit = Carte.Id.KIT, chirurgico = Carte.Id.CHIRURGICO, razione = Carte.Id.RAZIONE, bibita = Carte.Id.BIBITA, nastro = Carte.Id.NASTRO, silenziatore = Carte.Id.SILENZIATORE}
## Lo scaffale dei farmaci: sempre qualcosa.
const FARMACI := {benda = 34, stecca = 18, pastiglie = 22, kit = 19, chirurgico = 7}
const FARMACI_QUANTI := {benda = 2, stecca = 1}
const CIBO := {razione = 55, bibita = 27, niente = 18}
const ATTREZZI := {ferro = 32, nastro = 20, colpi = 18, stecca = 14, silenziatore = 12, niente = 4}
## Casse militari: chi non ha ancora un'arma trovata la trova sempre.
const SOLO_COLPI := 40
const MUNIZIONI := 6           # il bel po' di colpi
const TIRO := 30               # quante volte c'e anche una di queste carte
const DA_TIRO: Array[int] = [Carte.Id.MIRA, Carte.Id.MIRA_FINE, Carte.Id.COLPO_FORTE, Carte.Id.CANNA_LUNGA]
## Armadietti: quante volte c'e un pezzo oltre al giubbotto.
const ALTRO_PEZZO := 50


## Dove si fruga in quella mappa, oltre alle casse di legno.
static func dove(m: Mappa) -> Dictionary: var out: Dictionary = Zombie.DOVE.get(m.nome, {}).duplicate(); out.merge(FISSI.get(m.nome, {}), true); return out


static func nome(posto: String) -> String: return NOMI[posto] if NOMI.has(posto) else Zombie.POSTI[posto].nome


static func pesca(roba: Dictionary, dado: int) -> String:
	for k: String in roba:
		dado -= roba[k]
		if dado <= 0: return k
	return roba.keys()[0]
