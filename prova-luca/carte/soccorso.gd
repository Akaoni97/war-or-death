class_name Soccorso
## IL PUNTO DI STABILIZZAZIONE del Medico tattico (OPERATORE-AURA, Luca con Morpheus, 27/12/2026). Regole: carte/battaglia_soccorso.gd. Numeri IN PROVA (SOSPESI.md).
## Si inginocchia, apre il kit e resta li: a ogni inizio di turno della squadra chi gli sta attaccato riprende vita. Niente dardi e niente rianimazione: quelli sono del Medico.

const VITA := 1                # a testa, a ogni inizio turno
const COSTO := 1               # azioni per inginocchiarsi, e altrettante per rialzarsi
const RITARDO := 1             # turni persi se arriva di corsa o col fiato corto

## Cosa fa male senza essere uno scoppio o una fiamma: non lo interrompe.
const NON_INTERROMPE := ["sangue", "pallini"]


static func suo(u: Unit) -> bool: return u != null and u.role == Unit.Role.FIELD_MEDIC


## Arrivato di corsa, o senza fiato: il primo turno lo passa a sistemarsi.
static func trafelato(u: UnitaCarte) -> bool: return Andatura.vale(u) and (u.andatura == Andatura.Passo_.CORSA or u.fiato > Andatura.Fiato.FRESCO)
