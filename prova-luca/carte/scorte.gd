class_name Scorte
## Quanta roba porta ognuno (richiesta di Luca, 26/12/2026): si comincia con poco, il resto si trova, e chi e del mestiere ne porta di piu. Le cose piu forti sono le piu scarse.
## Le cariche delle super mosse degli zombie stanno in Mana (cariche = all'inizio, massimo), i colpi del lanciagranate in Lanciagranate, la C4 in Cariche. Numeri IN PROVA (SOSPESI.md 52).

# --- Sopravvivenza zombie: bende e stecche, tanti di ognuno
const MEDICINE := 3
const MEDICINE_DI := {Unit.Role.MEDIC: 5}
const BENDE := 1               # all'inizio
const BENDE_DI := {Unit.Role.MEDIC: 3}

# --- L'antidoto (Luca, 26/12/2026): solo quello toglie la febbre di un morso, e in una partita sono contati. Non esce mai a caso
const ANTIDOTI_DI := {Unit.Role.MEDIC: 1}     # all'inizio
const ANTIDOTI_POCHI := [1, 2]                # nascosti nella mappa, da quanti a quanti
const ANTIDOTI_TANTI := [2, 3]                # dove di roba medica ce n'e
const MAPPA_MEDICA := 3                       # quanti scaffali dei farmaci ci vogliono per dirla cosi

# --- Carte forti che uno puo avere in mano insieme. Le altre non hanno limite
const CARTE := {Carte.Id.GRANATA: 1, Carte.Id.PERFORANTE: 1, Carte.Id.MOLOTOV: 1, Carte.Id.MIRA_FINE: 1, Carte.Id.CHIRURGICO: 1, Carte.Id.RAZIONE: 2}
const CARTE_DI := {
	Carte.Id.GRANATA: {Unit.Role.ASSAULT: 2, Unit.Role.GRENADIER: 2},
	Carte.Id.PERFORANTE: {Unit.Role.SNIPER: 3}}
const IN_DOTE := {Unit.Role.SNIPER: Carte.Id.PERFORANTE}   # una carta in piu a inizio partita

# --- DeathMatch: aprendo una cassa della mappa, oltre a quello che c'e dentro
const CASSA := 30              # su cento: roba del suo mestiere in una cassa qualunque
const RICCA := 100             # nell'armeria e nei rifornimenti
const DARDI_MASSIMI := 5       # si comincia con Carte.DARDI
const DARDI_CASSA := 2         # nella cassa speciale


static func medicine(ruolo: int) -> int: return MEDICINE_DI.get(ruolo, MEDICINE)
static func bende(ruolo: int) -> int: return BENDE_DI.get(ruolo, BENDE)
static func antidoti(ruolo: int) -> int: return ANTIDOTI_DI.get(ruolo, 0)
static func carte(id: int, ruolo: int) -> int: return CARTE_DI.get(id, {}).get(ruolo, CARTE.get(id, Carte.MANO_MASSIMA))
static func ci_sta(u: UnitaCarte, id: int) -> bool: return u.mano.count(id) + u.zaino.count(id) < carte(id, u.role)
