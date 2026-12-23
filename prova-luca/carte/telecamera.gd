class_name Telecamera
## I numeri della telecamera dell'Esploratore (scelta di Luca, 23/12/2026; in prova) e il suo campo visivo.
## E un omino fermo che guarda da una parte: non spara, non fa scattare la guardia, vede e basta.
## Per toglierla insieme all'Esploratore: via la sua riga da operatori/libreria.gd.

const COSTO := 1               # azioni per piazzarla, e per riprenderla
const RAGGIO := 8              # caselle
const GRADI := 90              # solo per le scritte e i disegni: il conto e in inquadra()


static func versi() -> Array[Vector2i]:
	return [Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1), Vector2i(-1, 1), Vector2i(-1, 0), Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1)]


## Degli otto versi, quello che punta meglio verso quella casella.
static func verso_per(da: Vector2i, a: Vector2i) -> Vector2i:
	if a == da: return Vector2i.ZERO
	var g := roundi(Vector2(a - da).angle() / (PI / 4)); return versi()[posmod(g, 8)]


## Mezzo cono di 45 gradi, in soli interi. Muri e fumo li controlla chi chiama.
static func inquadra(da: Vector2i, verso: Vector2i, c: Vector2i) -> bool:
	if c == da: return true
	var d := c - da; var p := d.x * verso.x + d.y * verso.y
	return p > 0 and d.length_squared() <= RAGGIO * RAGGIO and 2 * p * p >= d.length_squared() * verso.length_squared()
