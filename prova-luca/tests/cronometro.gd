extends RefCounted
## Quanto ci mette il computer a scegliere, per le prove delle mappe. Una sola scelta lenta puo essere la macchina occupata da altro
## (la build si e fermata cosi, 25/12/2026): conta il tempo sotto cui sta il 99% delle scelte. Una sola non passa comunque il secondo.
const UNA_SOLA := 1000000
var tempi: Array[int] = []


func segna(us: int) -> void: tempi.append(us)
func peggiore() -> int: return 0 if tempi.is_empty() else tempi.max()
func solito() -> int: var t := tempi.duplicate(); t.sort(); return 0 if t.is_empty() else t[(t.size() - 1) * 99 / 100]
func svelto(us: int) -> bool: return not tempi.is_empty() and solito() < us and peggiore() < UNA_SOLA
