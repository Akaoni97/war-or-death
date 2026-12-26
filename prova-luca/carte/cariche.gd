class_name Cariche
## LA C4 DEL GUASTATORE (idea di Luca, 26/12/2026): si attacca a un muro, si fa saltare quando si vuole, e dove c'era il muro resta un varco da una casella.
## Regole: battaglia_varchi.gd. Computer: cpu_varchi.gd. Scena: partita/partita_varchi.gd. Il buco nel muro: effetti/varchi_vista.gd.
## Scelti da Luca: quante, il danno, le azioni, i muri esterni che non si toccano.

const QUANTE := 2              # a partita
const MASSIMO := 3             # quante ne porta: le altre dal suo potere negli zombie, dalla cassa speciale e dalle casse nel DeathMatch
const DANNO := 3               # a chi sta attaccato a quel pezzo di muro, da una parte e dall'altra, amici compresi
const COSTO := 1               # azioni per piazzarla
const SCATTO := 1              # azioni per farla saltare, da qualunque distanza
const COSTO_TOGLIERE := 1      # il nemico che la vede, da accanto. Il Genio gratis, come le trappole
const SENTE := 12              # caselle: da quanto lontano la sentono i morti


## Quel lato di casella e un muro vero, con del pavimento di la, che si puo sfondare? Fuori mappa, dislivelli, vetrine, porte, barricate e scaffali no.
static func sfondabile(t: TavolaCarte, a: Vector2i, b: Vector2i) -> bool:
	if (a - b).length_squared() != 1 or not t.in_bounds(a) or not t.in_bounds(b): return false
	var k := t._edge(a, b)
	if not t._walls.has(k) or t._salti.has(k) or t.finestre.has(k) or t.porte.has(k) or t.barricate.has(k) or t.corsie.has(k) or t.scaffali.has(k): return false
	return absi(t.quota(a) - t.quota(b)) <= 1 and not t.muri_su.has(k) and _si_passa(t, a) and _si_passa(t, b)


## Contro un container non si apre niente. Un mobile invece va in pezzi col muro.
static func _si_passa(t: TavolaCarte, c: Vector2i) -> bool: return t.is_walkable(c) or t.rompibili.has(c)
