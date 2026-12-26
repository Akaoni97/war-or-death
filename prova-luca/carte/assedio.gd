class_name Assedio
## I morti contro le difese di DIFENDI O MUORI (Nicholas, 26/12/2026: difese distruttibili). Solo i conti: la strada che fanno e quanto male fa una manata.
## Una difesa sulla strada vale qualche passo in piu: se girarle intorno e corto le girano intorno, se no la buttano giu.

const MANATA := 1
const MANATA_GROSSA := 3      # bestione, corazzato, carrellista e i capi


static func manata(z: UnitaZombie) -> int: return MANATA_GROSSA if z.boss() or z.tipo in [Zombie.Tipo.BESTIONE, Zombie.Tipo.CORAZZATO, Zombie.Tipo.CARRELLISTA] else MANATA
static func peso(vita: int) -> int: return 1 + ceili(vita / 2.0)      # passi in piu


## Come TavolaZombie.passi_dei_morti, ma si passa anche dalle difese: chiuse = casella -> vita che le resta.
static func strada(t: TavolaZombie, mete: Array[Vector2i], chiuse: Dictionary) -> Dictionary[Vector2i, int]:
	var out: Dictionary[Vector2i, int] = {}; var file: Dictionary[int, Array] = {0: []}; var giro := 0; var ultimo := 0
	for m in mete: out[m] = 0; file[0].append(m)
	while giro <= ultimo:
		for c: Vector2i in file.get(giro, []):
			if out[c] < giro: continue
			var qui := giro + (peso(chiuse[c]) if chiuse.has(c) and c not in mete else 0)   # chi arriva da qui deve prima buttarla giu
			for d in Board.DIRS:
				var n := c + d
				if not t.is_walkable(n) and not chiuse.has(n): continue
				var k := t._edge(c, n); var v := qui + 1
				if t._walls.has(k):
					if t.barricate.has(k) or chiuse.has(c) or chiuse.has(n): continue      # dalla finestra le difese non le tocca
					if t.finestre.has(k): v += Finestre.PESO[t.finestre[k]]
					elif t.porte.has(k): v += Porte.PESO[t.porte[k].stato]
					else: continue
				if out.get(n, 9999) <= v: continue
				out[n] = v; ultimo = maxi(ultimo, v)
				if not file.has(v): file[v] = []
				file[v].append(n)
		giro += 1
	return out


## Le difese che ha a portata di mano: accanto, senza un muro in mezzo.
static func accanto(b: Board, da: Vector2i, chiuse: Dictionary) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for d in Board.DIRS: if chiuse.has(da + d) and not b.has_wall(da, da + d): out.append(da + d)
	return out


## Quella che gli sta sulla strada, oppure la casella stessa se la strada e libera.
static func davanti(b: Board, da: Vector2i, chiuse: Dictionary, passi: Dictionary) -> Vector2i:
	for c in accanto(b, da, chiuse): if passi.get(c, 9999) + peso(chiuse[c]) + 1 <= passi.get(da, 9999): return c
	return da
