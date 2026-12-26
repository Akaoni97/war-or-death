class_name Passo
## PASSI (idea di Luca, 26/12/2026): chi si muove piu volte nello stesso turno si fa sentire. Per quasi tutti basta la seconda mossa;
## chi ha il passo felpato ne fa due in silenzio, e si sente dalla terza. Vale in tutte le modalita, avversari compresi.
## Operatore nuovo col passo felpato: aggiungere il ruolo a FELPATI. IN PROVA (SOSPESI.md 56)

const FELPATI := [Unit.Role.SNIPER, Unit.Role.SCOUT, Unit.Role.SHADOW]
const SOLITO := 1              # mosse in silenzio nello stesso turno
const FELPATO := 2


static func zitte(r: int) -> int: return FELPATO if r in FELPATI else SOLITO

## La mossa appena fatta si e sentita?
static func si_sente(u: UnitaCarte) -> bool: return u.mosse > zitte(u.role)

## Se si muove ancora, si sente?
static func la_prossima(u: UnitaCarte) -> bool: return u.mosse >= zitte(u.role)
