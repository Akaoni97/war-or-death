class_name MappaEstrazione
extends MappaUffici
## Gli Uffici, per l'Estrazione: muri, mobili e luci sono quelli. Cambiano solo le porte chiuse e quali mobili si possono frugare (carte/estrazione.gd).


func _init() -> void:
	super(); casse_carte.assign(Estrazione.POSTI_UFFICI.keys())


## La mappa di gioco, con le porte chiuse. Ogni volta nuova: le porte sfondate la volta prima tornano su.
static func chiudi(b: Board) -> TavolaCarte:
	var t := TavolaCarte.da(b)
	for p in Estrazione.PORTE: t.sbarra([[p[0], p[1]]])
	return t


## Le casse armi che nel DeathMatch non ci sono piu (27/12/2026), qui servono ancora: ognuna al suo posto.
func _props() -> Array:
	var out := super()
	for p in out:
		var c: Vector2i = p[3][0]
		if CassaArmi.NOME not in Estrazione.ADATTI.get(Estrazione.POSTI_UFFICI.get(c, -1), []): continue
		p[0] = CassaArmi.NOME; board.add_crate(c, CassaArmi.NOME); board.rompibili.erase(c)
	return out
