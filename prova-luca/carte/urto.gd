class_name Urto
## ONDA D'URTO (idea di Luca, 25/12/2026): granate e barili spingono di una casella verso l'esterno chi resta in piedi. Chi sta al centro esatto non si muove.
## I numeri sono qui. Li usano le regole (BattagliaFisica), l'anteprima e il computer.

const SPINGE := true           # falso = regola spenta
const CONTRO := 1              # danno a chi sbatte contro un muro, un riparo o un altro soldato
const CADUTA := 2              # danno a chi viene buttato giu di un piano


## Cosa succede a chi sta in `qui` con uno scoppio in `centro`. Non cambia niente.
## chi: casella -> soldato, quelli che contano; nell'anteprima solo quelli che si vedono.
## Restituisce {esito, to, danno}: libero, cade, muro, riparo, soldato (con `contro`), fermo (il bordo della mappa o il burrone). Vuoto = non si muove.
static func esito(b: Board, centro: Vector2i, qui: Vector2i, chi: Dictionary) -> Dictionary:
	if not SPINGE or centro == qui: return {}
	var to := qui + (qui - centro).sign(); var sale := b.quota(to) - b.quota(qui)
	if not b.in_bounds(to): return {esito = "fermo", to = to, danno = 0}
	if not _aperto(b, qui, to, sale < 0) or sale > 1: return {esito = "muro", to = to, danno = CONTRO}
	if b.is_crate(to): return {esito = "riparo", to = to, danno = CONTRO}
	if b.quota(to) <= b.suolo - Quota.PIANO: return {esito = "fermo", to = to, danno = 0}
	if chi.has(to): return {esito = "soldato", to = to, danno = CONTRO, contro = chi[to]}
	var giu := -sale >= Quota.PIANO
	return {esito = "cade" if giu else "libero", to = to, danno = CADUTA if giu else 0}


## Ci si passa buttati di peso? Verso il basso il ciglio non ferma nessuno, i muri si. Di traverso basta che uno dei due lati sia libero.
static func _aperto(b: Board, da: Vector2i, to: Vector2i, scende: bool) -> bool:
	var d := to - da
	if d.x == 0 or d.y == 0: return _bordo(b, da, to, scende)
	for via: Vector2i in [da + Vector2i(d.x, 0), da + Vector2i(0, d.y)]: if _bordo(b, da, via, scende) and _bordo(b, via, to, scende): return true
	return false


static func _bordo(b: Board, da: Vector2i, a: Vector2i, scende: bool) -> bool: return not b.has_wall(da, a) or (scende and b._salti.has(b._edge(da, a)))
