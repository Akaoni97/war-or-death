extends RefCounted
## Punti strategici per le prove: il gioco adesso non ne mette in nessuna mappa (Punti.DOVE), ma la regola resta e va provata.
const UFFICI := {"Uffici": {
	casse = {Punti.INFERMERIA: [Vector2i(11, 4)], Punti.ARMERIA: [Vector2i(8, 0)], Punti.VESTIARIO: [Vector2i(8, 15)]},
	bende = [Vector2i(10, 11)],
	nascosti = [[Vector2i(6, 1), "Sotto la scrivania del capo", "Sotto la scrivania del vice"], [Vector2i(9, 0), "Nello schedario, alla lettera P", "Nel cassetto della carta della fotocopiatrice"]]}}
const POSTI := [Vector2i(11, 4), Vector2i(7, 3), Vector2i(8, 0), Vector2i(8, 15), Vector2i(3, 15)]


## Gli Uffici con le dieci casse armi di prima e i loro punti.
class Pieni extends MappaUffici:
	func _init() -> void:
		super(); casse_carte.clear()
		for c in POSTI: casse_carte.append_array([c, _specchio(c)])
	func _props() -> Array:
		var out := super()
		for p in out:
			var c: Vector2i = p[3][0]
			if c in casse_carte: p[0] = CassaArmi.NOME; board.add_crate(c, CassaArmi.NOME); board.rompibili.erase(c)
		return out
