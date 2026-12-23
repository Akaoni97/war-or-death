class_name Quadri
## Quadri elettrici: chi ci sta accanto spegne o riaccende le luci di una zona (idea di Luca, 23/12/2026).
## Regole: azione {type = "quadro", unit, to} in BattagliaTattica. Buio e vista: TavolaCarte. Modello e luci: effetti/quadri_vista.gd.
##
## Al buio si vede solo da vicino. Il fuoco fa luce attorno a se.
## Non si spegne tutto: il corridoio ha l'emergenza a batteria, i server il gruppo di continuita, l'area di carico il lampione della strada.

const COSTO := 1               # azioni
const VISTA_BUIO := 2          # caselle: oltre, chi sta al buio non si vede
const LUCE_FUOCO := 2          # caselle rischiarate da una molotov

## Per ogni quadro: dove sta (la casella da cui si tocca), la zona che spegne, le lampade (posizione sulla mappa).
## su: da che lato della casella e appeso il quadro; ZERO = e il generatore stesso.
const MAGAZZINO := [
	{nome = "Capannone", cella = Vector2i(13, 8), su = Vector2i.DOWN, zona = [Rect2i(7, 3, 10, 11)],
		lampade = [Vector3(9.5, 2.7, 6), Vector3(13.5, 2.7, 7), Vector3(9, 2.7, 11), Vector3(14, 2.7, 11.5)]},
	{nome = "Uffici", cella = Vector2i(18, 6), su = Vector2i.RIGHT, zona = [Rect2i(19, 3, 4, 4), Rect2i(19, 10, 4, 4)],
		lampade = [Vector3(21, 2.2, 5), Vector3(21, 2.2, 12)]},
	{nome = "Piazzale", cella = Vector2i(1, 12), su = Vector2i.ZERO, zona = [Rect2i(0, 5, 7, 7)],
		lampade = [Vector3(6.42, 1.32, 12.42), Vector3(6.41, 1.32, 4.56)]}]


static func caselle(q: Dictionary) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for r: Rect2i in q.zona: for x in r.size.x: for y in r.size.y: out.append(r.position + Vector2i(x, y))
	return out
