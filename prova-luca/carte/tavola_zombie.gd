class_name TavolaZombie
extends TavolaCarte
## La mappa della SOPRAVVIVENZA ZOMBIE: come TavolaCarte, piu la strada che fanno i morti. Le finestre stanno in TavolaCarte: dalla v0.92 valgono in tutte le modalita.

## bordi: coppie di caselle, dalla mappa.
static func nuova(b: Board, bordi: Array) -> TavolaZombie:
	var t := TavolaZombie.new(b.size); var d := TavolaCarte.da(b)
	for campo in ["_crates", "_walls", "barili", "quadri", "quote", "ponti", "_salti", "feritoie", "rompibili"]: t.set(campo, d.get(campo))
	t.scaffali = d.corsie
	for x in bordi: t.metti_finestra(x[0], x[1])
	return t


# --- la strada dei morti: porte o finestre, per loro e uguale

## Quanto e lontana ogni casella dalla piu vicina delle mete, per chi le finestre le rompe. Una finestra vale piu passi (Finestre.PESO).
func passi_dei_morti(mete: Array[Vector2i]) -> Dictionary[Vector2i, int]:
	var out: Dictionary[Vector2i, int] = {}; var file: Dictionary[int, Array] = {0: []}; var giro := 0; var ultimo := 0
	for m in mete: out[m] = 0; file[0].append(m)
	while giro <= ultimo:
		for c: Vector2i in file.get(giro, []):
			if out[c] < giro: continue
			for d in DIRS:
				var n := c + d
				if not is_walkable(n): continue
				var k := _edge(c, n); var v := giro + 1
				if _walls.has(k):
					if barricate.has(k): continue
					if finestre.has(k): v += Finestre.PESO[finestre[k]]
					elif porte.has(k): v += Porte.PESO[porte[k].stato]
					else: continue
				if out.get(n, 9999) <= v: continue
				out[n] = v; ultimo = maxi(ultimo, v)
				if not file.has(v): file[v] = []
				file[v].append(n)
		giro += 1
	return out
