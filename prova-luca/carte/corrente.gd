class_name Corrente
## ACQUA E CORRENTE (idea di Luca, 25/12/2026): quello che contiene acqua, colpito, allaga il pavimento; un apparecchio elettrico distrutto li accanto lo mette sotto tensione.
## Qui ci sono i numeri e i conti che non cambiano niente. Quando succede lo decide BattagliaElementi; li usano anche l'anteprima e il computer.

const POZZA := 5               # caselle bagnate da ogni oggetto. 0 = regola spenta
const DURA := 2                # round sotto tensione. L'acqua invece resta
const DANNO := 1               # a chi e nell'acqua o ci entra, una volta per turno. E al suo prossimo turno ha un'azione in meno
const ACQUA := ["p_frigo_m", "p_frigo_rotto_m", "p_lavatrice_m", "p_distributore_m", "p_serbatoio_m"]
const ELETTRICI := ["p_server_m", "p_frigo_m", "p_distributore_m", "p_monitor_m", "p_lampione_m"]


## Tutte le caselle della cosa che sta li. Quelle che non si rompono non hanno una scheda: si seguono i vicini uguali.
static func cosa(b: Board, c: Vector2i) -> Array:
	if b.rompibili.has(c): return b.rompibili[c].celle
	var out := [c]; var i := 0
	while i < out.size():
		for d in Board.DIRS: var n: Vector2i = out[i] + d; if n not in out and b.is_crate(n) and b.cose.get(n, "") == b.cose.get(c, ""): out.append(n)
		i += 1
	return out


## Dove arriva l'acqua: le POZZA caselle asciutte piu vicine, senza salire e senza passare i muri.
## aperta: per l'anteprima, la cosa verra distrutta e si bagnera anche il suo posto.
static func allaga(b: Board, base: Array, gia: Dictionary, aperta := false) -> Array[Vector2i]:
	var out: Array[Vector2i] = []; var visti := {}; var giro: Array[Vector2i] = []; giro.assign(base); var i := 0
	for c: Vector2i in base: visti[c] = true; if out.size() < POZZA and not gia.has(c) and (b.is_walkable(c) or aperta): out.append(c)
	while i < giro.size() and out.size() < POZZA:
		var c := giro[i]; i += 1
		for d in Board.DIRS:
			var n := c + d
			if visti.has(n) or not Incendio.cola(b, c, n): continue
			visti[n] = true; giro.append(n); if not gia.has(n) and out.size() < POZZA: out.append(n)
	return out


## La pozza intera, da una sua casella.
static func pozza(b: Board, c: Vector2i, acqua: Dictionary) -> Array[Vector2i]:
	var out: Array[Vector2i] = [c]; var visti := {c: true}; var i := 0
	while i < out.size():
		for d in Board.DIRS: var n := out[i] + d; if acqua.has(n) and not visti.has(n) and not b.has_wall(out[i], n): visti[n] = true; out.append(n)
		i += 1
	return out


## Tutta l'acqua che prende la scossa se quella cosa si rompe.
static func scarica(b: Board, base: Array, acqua: Dictionary) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if acqua.is_empty(): return out
	for c: Vector2i in base:
		for n: Vector2i in [c, c + Vector2i.LEFT, c + Vector2i.RIGHT, c + Vector2i.UP, c + Vector2i.DOWN]:
			if acqua.has(n) and n not in out and (n == c or not b.has_wall(c, n)): out.append_array(pozza(b, n, acqua).filter(func(q: Vector2i) -> bool: return q not in out))
	return out
