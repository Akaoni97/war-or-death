class_name Colosso
## IL COLOSSO, l'ultimo boss della campagna zombie. Regole di Luca (AVVISI.md, BOSS-LANCIATORE-BOZZI, 28/12/2026) sul corpo scelto fra le proposte di Nicholas.
## Occupa 3x3 caselle, passa dove vuole buttando giu muri e auto, e si stacca di dosso tre mutanti senza gambe per tirarveli. Tutti i numeri sono qui; le regole in battaglia_colosso.gd.

# --- quelli di Luca
const POSTI := 3               # mutanti attaccati addosso
const LANCIO := 2              # turni: uno da bozzo, uno da mutante fatto, poi li tira
const BOZZO_VITA := 1          # un colpo e il bozzo scoppia
const MUTANTE_VITA := 2        # nato e ancora attaccato, o gia a terra
# --- da provare al tavolo
const GITTATA := 10            # caselle: fin dove tira
const A_TERRA_MASSIMI := 4     # mutanti a terra insieme: oltre, se li tiene addosso. Non e una fabbrica senza fine
const SCHIANTO := 3            # danno della manata, a chi gli sta accanto. E lo sposta di una casella
const FATICA_MURO := 1         # quanto pesa un ostacolo quando sceglie la strada: buttarlo giu gli costa il turno

## Dove sono attaccati, visto da lui: davanti, dietro a sinistra, dietro a destra. x = di fianco, y = in avanti.
const ATTACCHI: Array[Vector2i] = [Vector2i(0, 1), Vector2i(-1, -1), Vector2i(1, -1)]


## Le sue nove caselle.
static func corpo(centro: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for y in range(-1, 2): for x in range(-1, 2): out.append(centro + Vector2i(x, y))
	return out


static func posto(centro: Vector2i, verso: Vector2i, quale: int) -> Vector2i: var a := ATTACCHI[quale]; return centro + verso * a.y + Vector2i(-verso.y, verso.x) * a.x


## Chi ci starebbe tutto dentro la mappa, sul piano.
static func ci_sta(b: Board, centro: Vector2i) -> bool: return corpo(centro).all(func(c: Vector2i) -> bool: return b.in_bounds(c) and b.quota(c) == b.quota(centro) and b.quota(c) > b.suolo - Quota.PIANO)


## Quello che sta nelle caselle `celle`, muri compresi, e che per starci va buttato giu.
static func ostacoli(t: TavolaCarte, celle: Array[Vector2i]) -> Dictionary:
	var bordi: Array[Vector3i] = []; var pieni: Array[Vector2i] = []
	for c in celle:
		if not t.is_walkable(c): pieni.append(c)
		for d: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN]: if c + d in celle: var k := t._edge(c, c + d); if t._walls.has(k) and not t._salti.has(k): bordi.append(k)
	return {bordi = bordi, pieni = pieni}


## La strada piu corta per un corpo cosi largo, contando quanto c'e da sfondare: il prossimo centro, o `da` se e gia arrivato o non c'e modo.
static func prossimo(t: TavolaCarte, da: Vector2i, meta: Vector2i) -> Vector2i:
	var costo := {meta: 0}; var file := {0: [meta]}; var giro := 0; var ultimo := 0   # dal bersaglio all'indietro
	while giro <= ultimo:
		for c: Vector2i in file.get(giro, []):
			if costo[c] < giro: continue
			for d in Board.DIRS:
				var n := c + d
				if not ci_sta(t, n): continue
				var o := ostacoli(t, corpo(n)); var v := giro + 1 + (FATICA_MURO if not (o.bordi.is_empty() and o.pieni.is_empty()) else 0)
				if costo.get(n, 9999) <= v: continue
				costo[n] = v; ultimo = maxi(ultimo, v)
				if not file.has(v): file[v] = []
				file[v].append(n)
		giro += 1
	var meglio := da; var meno: int = costo.get(da, 9999)
	for d in Board.DIRS: if ci_sta(t, da + d) and costo.get(da + d, 9999) < meno: meno = costo[da + d]; meglio = da + d
	return meglio
