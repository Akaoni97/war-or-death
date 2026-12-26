class_name ReteCorrente
## La corrente di DIFENDI O MUORI (Nicholas, 26/12/2026): si costruisce dove si vuole, e la corrente la portano i ripetitori agganciati al generatore.
## Solo il conto, senza stato: chi e acceso e da dove passa il cavo. Le utenze (torretta, faro, recinzione) prendono corrente, i ripetitori la passano avanti.
## Cade un ripetitore: si rifa il conto, e resta al buio solo chi non ha un'altra strada.

const PORTATA := 6      # quanto e lungo un cavo, in caselle: dal generatore o da un ripetitore acceso


static func arriva(da: Vector2i, a: Vector2i) -> bool: return (da - a).length_squared() <= PORTATA * PORTATA


## Ogni casella accesa -> quella da cui le arriva il cavo. Chi non c'e, e senza corrente. Generatore giu: tutto spento.
## Sempre il cavo piu corto fra quelli possibili; a parita, l'ordine delle caselle: a tutti e due i giocatori viene uguale.
static func rete(generatore: Vector2i, vivo: bool, ripetitori: Array, utenze: Array) -> Dictionary[Vector2i, Vector2i]:
	var out: Dictionary[Vector2i, Vector2i] = {}
	if not vivo: return out
	var accesi: Array[Vector2i] = [generatore]; var resta := ripetitori.duplicate(); resta.sort()
	while true:
		var chi := Vector2i.ZERO; var da := Vector2i.ZERO; var meglio := PORTATA * PORTATA + 1
		for r: Vector2i in resta: for s in accesi:
			var d := (r - s).length_squared()
			if d < meglio: meglio = d; chi = r; da = s
		if meglio > PORTATA * PORTATA: break
		out[chi] = da; accesi.append(chi); resta.erase(chi)
	for u: Vector2i in utenze:
		var s := sorgente(u, accesi)
		if s != u: out[u] = s
	return out


## Da dove prenderebbe corrente una cosa messa in c: la fonte accesa piu vicina, oppure c stessa se non ci arriva nessun cavo.
static func sorgente(c: Vector2i, accesi: Array) -> Vector2i:
	var out := c; var meglio := PORTATA * PORTATA + 1
	for s: Vector2i in accesi:
		var d := (c - s).length_squared()
		if d > 0 and d < meglio: meglio = d; out = s
	return out
