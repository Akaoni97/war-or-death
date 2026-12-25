class_name MappaEstrazione
extends MappaUffici
## Gli Uffici, per l'Estrazione: muri, mobili e luci sono quelli. Cambiano solo le porte chiuse e quali mobili si possono frugare (carte/estrazione.gd).


func _init() -> void:
	super(); casse_carte.assign(Estrazione.POSTI.keys())


## La mappa di gioco, con le porte chiuse. Ogni volta nuova: le porte sfondate la volta prima tornano su.
static func chiudi(b: Board) -> TavolaCarte:
	var t := TavolaCarte.da(b)
	for p in Estrazione.PORTE: t.sbarra([[p[0], p[1]]])
	return t
