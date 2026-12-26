class_name Bottino
## Cosa si trova e dove, nella SOPRAVVIVENZA ZOMBIE (idea di Luca, 25/12/2026): il posto dice cosa c'e dentro.
## Farmaci nello scaffale con la croce verde, armi da fuoco solo nelle casse militari, ferri nei furgoni e tra gli attrezzi. I pesi degli altri posti sono in Zombie.POSTI.
## Le regole sono in battaglia_bottino.gd. Tutti i numeri sono qui.

const MILITARE := "militare"
const FARMACIA := "farmacia"
const VESTIARIO := "vestiario"
const CAPO := "capo"
const SICURI := [MILITARE, FARMACIA, VESTIARIO, CAPO]   # qui dentro c'e sempre quello che dicono

# --- punti strategici (idea di Luca, 25/12/2026): ogni notte allo stesso posto, cosi c'e un motivo per attraversare la mappa. L'infermeria e lo scaffale dei farmaci (Zombie.DOVE).
## Mappa nuova: una voce qui, in proporzione al posto. In una mappa arida: poche righe, o nessuna. Chi e qui vince su Zombie.DOVE.
const FISSI := {"Supermercato": {Vector2i(9, 1): MILITARE, Vector2i(14, 16): MILITARE, Vector2i(8, 15): VESTIARIO, Vector2i(15, 2): VESTIARIO, Vector2i(5, 0): CAPO},
	"Presidio": {Vector2i(25, 4): MILITARE, Vector2i(20, 12): MILITARE, Vector2i(0, 5): VESTIARIO, Vector2i(26, 15): VESTIARIO, Vector2i(0, 2): CAPO}}
const NOMI := {VESTIARIO: "ARMADIETTI", CAPO: "SCRIVANIA DEL CAPO"}   # gli altri: Zombie.POSTI

# --- casse militari: basse e lunghe, ogni notte in posti diversi
const CASSE := 4               # all'inizio della partita, comprese quelle fisse dell'armeria (FISSI)
const CASSE_DISTA := 5         # passi, almeno, dal soldato piu vicino
const CASSE_TRA := 6           # caselle, almeno, tra una e l'altra: niente mucchi
const GRADO := 2               # quante orde "avanti" e l'arma che c'e dentro (Ondate.DA_ORDA): alla prima orda si trovano gia quelle della terza

# --- equipaggiamento
const ARMI := 2                # armi trovate che ognuno porta, oltre alla pistola
const CAMBIO := 1              # azioni per cambiare quella in mano (Luca: "ti costa un turno")

## Lo scaffale dei farmaci: sempre qualcosa. Pesi: benda, disinfettante, stecca, kit medico.
const FARMACI := {benda = 40, disinfettante = 27, stecca = 18, kit = 15}
const FARMACI_QUANTI := {benda = 2, disinfettante = 1, stecca = 1, kit = 1}


## Dove si fruga in quella mappa, oltre alle casse di legno.
static func dove(m: Mappa) -> Dictionary: var out: Dictionary = Zombie.DOVE.get(m.nome, {}).duplicate(); out.merge(FISSI.get(m.nome, {}), true); return out


static func nome(posto: String) -> String: return NOMI[posto] if NOMI.has(posto) else Zombie.POSTI[posto].nome


static func farmaco(dado: int) -> String:
	for k: String in FARMACI:
		dado -= FARMACI[k]
		if dado <= 0: return k
	return "benda"
