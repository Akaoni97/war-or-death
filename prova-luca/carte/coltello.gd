class_name Coltello
## Attacco corpo a corpo, richiesto da Luca (23/12/2026). I numeri sono tutti qui.
## A un nemico attaccato, senza muri in mezzo: 1 azione, una volta per turno, non sbaglia e non fa rumore.
## Non conta come tiro: nello stesso turno si puo sparare e poi accoltellare.

const COSTO := 1               # azioni
const DANNO := 2
const SORPRESA := 1            # in piu se il bersaglio e girato dall'altra parte


## Di chi hai addosso senti i passi, ma il coltello arriva comunque: conta solo da che parte guarda.
static func di_sorpresa(u: UnitaCarte, t: UnitaCarte) -> bool: return Vista.ATTIVA and not t.attorno and not Vista.cono(t.cell, t.verso, u.cell)


## Quello che fa se niente lo ferma.
static func pieno(u: UnitaCarte, t: UnitaCarte) -> int: return DANNO + (SORPRESA if di_sorpresa(u, t) else 0) + (Ombra.LAMA if u.role == Unit.Role.SHADOW else 0)


static func danno(u: UnitaCarte, t: UnitaCarte) -> int: return Battle.DAMAGE_COVERED if t.giubbotto > 0 else pieno(u, t)
