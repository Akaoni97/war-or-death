class_name Incendio
## FUOCO VIVO E BENZINA (idea di Luca, 25/12/2026): le fiamme passano a quello che brucia, e un barile bucato lascia una scia da accendere.
## Qui ci sono i numeri e i conti che non cambiano niente. Quando succede lo decide BattagliaElementi; li usano anche l'anteprima e il computer.
##
## A ogni fine round legno, cartone e stoffa accanto alle fiamme possono prendere fuoco. Cemento, terra, lamiera e acqua le fermano.

const PERCENTO := 50           # 0 = regola spenta
const DURA := 2                # round prima di finire in cenere
const DANNO := 1               # a chi comincia il turno attaccato
const PASSAGGI := 2            # dalle prime fiamme, quanti oggetti in fila
const SCIA := 4                # caselle di benzina
const SCIA_DURA := 1           # round di fuoco quando si accende
const PIOGGIA_DURA := 1        # sotto la pioggia una molotov dura al massimo questi round
const BRUCIANO := ["p_cassa_m", "p_scrivania_m", "p_frutta_m", "p_cubicolo_m", "p_ribaltata_m", "p_bancone_m", "p_banconeA_m", "p_tavolo_m", "p_libreria_m", "p_divano_m", "p_scatoloni_m", "p_bancarella_m", "p_munizioni_m",
	"p_carretto_m", "p_letto_m", "p_letto_giu_m", "p_barella_m", "p_banco_farmacia_m", "p_accettazione_m"]


static func brucia(o: Dictionary) -> bool: return PERCENTO > 0 and o.nome in BRUCIANO


## Dove cola la benzina: dal barile verso `meta`, finche c'e pavimento. Non sale e non passa i muri.
static func scia(b: TavolaCarte, da: Vector2i, meta: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []; var c := da
	for i in SCIA:
		var d := meta - c; var prova := [Vector2i(signi(d.x), 0), Vector2i(0, signi(d.y))]; var avanti := Vector2i.ZERO
		if absi(d.y) > absi(d.x): prova.reverse()
		for v: Vector2i in prova: if v != Vector2i.ZERO and cola(b, c, c + v) and c + v not in out and not b.acqua.has(c + v): avanti = v; break
		if avanti == Vector2i.ZERO: break
		c += avanti; out.append(c)
	return out


## Un liquido passa da qui a li?
static func cola(b: Board, da: Vector2i, a: Vector2i) -> bool: return b.is_walkable(a) and not b.has_wall(da, a) and b.quota(a) <= b.quota(da)


## Le fiamme su quella casella toccano quest'altra?
static func tocca(b: Board, da: Vector2i, a: Vector2i) -> bool: return (a - da).length_squared() == 1 and not b.has_wall(da, a) and absi(b.quota(a) - b.quota(da)) <= 1
