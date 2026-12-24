class_name MappaSupermercatoZombie
extends MappaSupermercato
## Il Supermercato della SOPRAVVIVENZA ZOMBIE: la stessa pianta, con le vetrine e due vetri degli uffici al posto di pezzi di muro.
## Per le regole il bordo resta un muro (TavolaZombie sa quali sono finestre). A disegnarle e FinestreVista: qui escono solo da `walls`.

## Bordi con la finestra, meta mappa: l'altra meta e lo specchio.
const VETRI := [[Vector2i(3, 1), Vector2i(4, 1)], [Vector2i(3, 5), Vector2i(4, 5)], [Vector2i(3, 6), Vector2i(4, 6)], [Vector2i(3, 11), Vector2i(4, 11)],
	[Vector2i(3, 12), Vector2i(4, 12)], [Vector2i(3, 16), Vector2i(4, 16)], [Vector2i(8, 2), Vector2i(8, 3)]]

var finestre := []       # tutti i bordi: [casella, casella]


func _layout() -> void:
	super(); finestre.clear()
	for v in VETRI: finestre.append(v); finestre.append([_specchio(v[1]), _specchio(v[0])])
	walls = walls.filter(func(w: Array) -> bool: return not finestre.has([w[0], w[1]]) and not finestre.has([w[1], w[0]]))


## La tavola di una partita nuova, con i vetri interi.
func tavola(pulita: Board) -> TavolaZombie: return TavolaZombie.nuova(pulita, finestre)
