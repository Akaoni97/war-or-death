class_name Presa
## PASSO VERO, i morti (Luca con Morpheus, correzioni di Claude scelte da Luca, 27/12/2026): il morso si guadagna. Numeri tutti qui, in prova (voce 61 di SOSPESI.md).
##
##   IL CONTATTO: chi arriva lanciato spesso manca, chi arriva corto sbaglia meno, chi ti era gia addosso quasi mai. Manca = niente danno.
##   LA PRESA (0-3) sta sull'operatore, non sulla coppia: sale di uno al primo colpo non parato di ogni turno dei morti, chiunque lo dia.
##   IL MORSO: un colpo a segno e un GRAFFIO (solo danno) o un MORSO (la ferita di sempre). Piu la presa e alta, piu e un morso.
##   AFFERRATO, da 2 in su con un morto addosso: si parte con 2 caselle in meno e non si corre. Un'azione per divincolarsi, riesce sempre.
##   La presa cala di uno a ogni turno dei morti cominciato senza nessuno addosso, e sparisce se il piu vicino e a 3 caselle.
## Il pugno del Bestione e la mannaia del Macellaio possono mancare e fanno presa, ma non infettano, come prima.

const LANCIATO := {Zombie.Tipo.VAGANTE: 50, Zombie.Tipo.CORRIDORE: 60, Zombie.Tipo.CANE: 65, Zombie.Tipo.BESTIONE: 45}
const LANCIATO_ALTRI := 55
const CORTO := 20              # in piu a chi non ha preso la rincorsa, o ha girato
const ADDOSSO := 90            # chi ha cominciato il turno gia accanto
const FERITO := -10            # chi si e fatto male arrivando (guardia, fuoco, trappole)
const IN_BRANCO := 5           # per ogni altro morto addosso allo stesso
const IN_BRANCO_MAX := 15
const MINIMO := 30
const MASSIMO := 95
const MORSO := [40, 40, 60, 85]   # su cento, per presa (dopo che e salita)
const PIENA := 3
const TIENE := 2               # da qui in su si e afferrati
const FRENO := 2               # caselle in meno
const LONTANO := 3             # caselle: a questa distanza la presa sparisce

static var spenta := false     # solo per le prove e per confrontare (strumenti/): ogni attacco morde, come prima


## Ha preso la rincorsa? Almeno 2 caselle e meta del suo passo, tutte dritte.
static func lanciato(z: UnitaZombie) -> bool: return z.corsi >= 2 and z.corsi * 2 >= Zombie.TIPI[z.tipo].passo and z.curve < 1


## Su cento. `addosso`: era gia accanto a inizio turno. `altri`: quanti altri morti ha addosso il bersaglio.
static func contatto(z: UnitaZombie, addosso: bool, altri: int) -> int:
	var v: int = ADDOSSO
	if not addosso: v = LANCIATO.get(z.tipo, LANCIATO_ALTRI) + (0 if lanciato(z) else CORTO) + (FERITO if z.scomposto else 0)
	return clampi(v + mini(IN_BRANCO_MAX, altri * IN_BRANCO), MINIMO, MASSIMO)
