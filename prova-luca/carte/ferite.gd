class_name Ferite
## Le ferite della SOPRAVVIVENZA ZOMBIE, parte per parte (idea di Luca, 24/12/2026). I numeri sono tutti qui.
## Dove ti prendono decide cosa non sai piu fare. Come ti hanno preso decide cosa serve per guarire:
##   TAGLIO    dai vetri: sanguina. Una benda e passa.
##   MORSO     sanguina. La benda ferma il sangue ma sotto e sporco: senza disinfettante, dopo un po', sale la febbre (un'azione in meno).
##   FRATTURA  da chi ti travolge: non sanguina, ma nessuna benda la aggiusta. Serve una stecca.
## Il Medico che fascia un morso lo disinfetta anche. Il kit medico guarisce tutto.

enum Parte { TESTA, BRACCIA, BUSTO, GAMBE }
enum Tipo { TAGLIO, MORSO, FRATTURA }

const PARTI := ["TESTA", "BRACCIA", "BUSTO", "GAMBE"]
const TIPI := ["TAGLIO", "MORSO", "FRATTURA"]
const RIMEDI := ["benda", "disinfettante", "stecca"]

const DOVE := [12, 40, 24, 24]     # su cento: dove arriva un morso
const TRAVOLGE := 40               # su cento: il corridore invece di mordere travolge, e rompe un osso
const FEBBRE_DOPO := 4             # turni della squadra con un morso non disinfettato

const MIRA := [20, 25, 0, 0]       # punti in meno a colpire, per parte
const LAMA := 1                    # danno in meno da vicino, con le braccia ferite
const PASSO := 1                   # caselle in meno, con le gambe ferite
const PASSO_ROTTA := 2             # con una gamba rotta, che in piu non scavalca le finestre
const FIATO := 2                   # caselle in meno al secondo movimento dello stesso turno, col busto ferito


static func dove(dado: int) -> Parte:
	for i in DOVE.size():
		dado -= DOVE[i]
		if dado <= 0: return i as Parte
	return Parte.BUSTO


## Cosa toglie, in due parole, per le scritte.
static func effetto(parte: int, tipo: int) -> String:
	match parte:
		Parte.TESTA: return "mira -%d" % MIRA[0]
		Parte.BRACCIA: return "mira -%d, lama -%d" % [MIRA[1], LAMA]
		Parte.BUSTO: return "corsa -%d" % FIATO
	return "passo -%d, niente finestre" % PASSO_ROTTA if tipo == Tipo.FRATTURA else "passo -%d" % PASSO
