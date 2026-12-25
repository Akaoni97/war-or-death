class_name Cane
## Il cane robot del Cinofilo (idea di Luca, 25/12/2026, docs/proposta-operatori.md). I numeri sono IN PROVA (SOSPESI.md).
## Si mette a terra con un'azione, poi fa da solo: a fine turno della sua squadra va dalla preda e morde.
## Vita e passo stanno con quelli degli altri: UnitaCarte.VITA e Unit.MOVE, ruolo DOG.

const COSTO := 1               # azioni del Cinofilo
const MORSO := 2               # danni a chi ha accanto
const PERCENTO := 75           # quante volte azzanna
const TORNA := 3               # round prima di averne un altro, quando lo distruggono
const GUINZAGLIO := 2          # senza prede resta entro tante caselle dal padrone
