class_name Bottino
## Cosa si trova e dove, nella SOPRAVVIVENZA ZOMBIE (idea di Luca, 25/12/2026): il posto dice cosa c'e dentro.
## Farmaci nello scaffale con la croce verde, armi da fuoco solo nelle casse militari, ferri nei furgoni e tra gli attrezzi. I pesi degli altri posti sono in Zombie.POSTI.
## Le regole sono in battaglia_bottino.gd. Tutti i numeri sono qui.

const MILITARE := "militare"
const FARMACIA := "farmacia"

# --- casse militari: basse e lunghe, ogni notte in posti diversi
const CASSE := 4               # all'inizio della partita
const CASSE_DISTA := 5         # passi, almeno, dal soldato piu vicino
const CASSE_TRA := 6           # caselle, almeno, tra una e l'altra: niente mucchi
const GRADO := 2               # quante orde "avanti" e l'arma che c'e dentro (Ondate.DA_ORDA): alla prima orda si trovano gia quelle della terza

# --- equipaggiamento
const ARMI := 2                # armi trovate che ognuno porta, oltre alla pistola
const CAMBIO := 1              # azioni per cambiare quella in mano (Luca: "ti costa un turno")

## Lo scaffale dei farmaci: sempre qualcosa. Pesi: benda, disinfettante, stecca, kit medico.
const FARMACI := {benda = 40, disinfettante = 27, stecca = 18, kit = 15}
const FARMACI_QUANTI := {benda = 2, disinfettante = 1, stecca = 1, kit = 1}


static func farmaco(dado: int) -> String:
	for k: String in FARMACI:
		dado -= FARMACI[k]
		if dado <= 0: return k
	return "benda"
