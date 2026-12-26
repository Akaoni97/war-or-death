class_name Vista
## Da che parte guarda un soldato (scelta di Luca, 23/12/2026; in prova).
## Vede un cono davanti a se, nella direzione dell'ultimo passo. Muri e fumo contano come sempre.
## Per tornare alla vista tutto intorno: ATTIVA = false. Basta questo.

const ATTIVA := true
const GUARDA_COSTO := 1        # GUARDATI ATTORNO; 0 = gratis, una volta per posizione
const GIRA_COSTO := 1          # girarsi da fermo verso un lato (scelta di Luca, 26/12/2026); arrivando da un movimento e gratis
const GRADI := 120             # solo per le scritte: il conto e in cono()


## Mezzo cono di 60 gradi, in soli interi. Verso ZERO: tutto intorno.
static func cono(da: Vector2i, verso: Vector2i, c: Vector2i) -> bool:
	if verso == Vector2i.ZERO or c == da: return true
	var d := c - da; var p := d.x * verso.x + d.y * verso.y
	return p > 0 and 4 * p * p >= d.length_squared() * verso.length_squared()


## Il cono, piu chi gli sta addosso: quello lo sente anche alle spalle.
static func guarda(da: Vector2i, verso: Vector2i, c: Vector2i) -> bool:
	var d := (c - da).abs(); return maxi(d.x, d.y) <= 1 or cono(da, verso, c)


## A inizio partita ogni squadra guarda verso l'altra, lungo l'asse piu lungo.
static func schiera(us: Array[Unit]) -> void:
	if not ATTIVA: return
	var centro: Array[Vector2i] = [Vector2i.ZERO, Vector2i.ZERO]
	for u in us: centro[u.team] += u.cell
	var d := centro[1] - centro[0]; var asse := Vector2i(signi(d.x), 0) if absi(d.x) >= absi(d.y) else Vector2i(0, signi(d.y))
	for u: UnitaCarte in us: u.verso = asse if u.team == 0 else -asse
