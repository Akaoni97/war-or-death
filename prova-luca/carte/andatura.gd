class_name Andatura
## PASSO VERO (Luca con Morpheus, 27/12/2026): il corpo pesa. Andatura, slancio e fiato, uguali in tutte le modalita. Numeri tutti qui, in prova (voce 61 di SOSPESI.md).
##
##   L'ANDATURA la sceglie la casella: vicino si va CAUTI, fino al passo pieno NORMALI, oltre si CORRE.
##   LO SLANCIO: di corsa si allunga solo in piano. Tutto dritto 2 caselle in piu, con una curva 1, con piu curve niente. Chi e carico, una in meno.
##   IL FIATO: fresco, affannato, sfiancato. Lo consumano la corsa e il secondo movimento non cauto dello stesso turno. Torna restando fermi (tutto) o andando cauti (un gradino).
##
## I morti e il cane robot non ne hanno: vale(u) dice per chi conta.

enum Passo_ { FERMO, CAUTO, NORMALE, CORSA }
enum Fiato { FRESCO, AFFANNATO, SFIANCATO }

const NOMI := {Passo_.FERMO: "FERMO", Passo_.CAUTO: "CAUTO", Passo_.NORMALE: "NORMALE", Passo_.CORSA: "DI CORSA"}
const FIATI := {Fiato.FRESCO: "FRESCO", Fiato.AFFANNATO: "AFFANNATO", Fiato.SFIANCATO: "SFIANCATO"}
const DRITTO := 2              # caselle in piu correndo tutto dritto
const CURVA := 1               # con una curva sola
const MIRA := {Passo_.FERMO: 0, Passo_.CAUTO: 10, Passo_.NORMALE: 0, Passo_.CORSA: -10}
const MIRA_FIATO := {Fiato.FRESCO: 0, Fiato.AFFANNATO: -5, Fiato.SFIANCATO: -15}
const PESANTE := -10           # il Pesante che usa tutte le sue caselle: per arrivare mirato ne sacrifica una
const TREMA := -10             # le caselle di Scatto e Bibita energetica: si arriva lontano con le mani che tremano
const ESPOSTO := 10            # in piu per chi spara a uno che ha appena corso, fino al suo prossimo turno

static var spenta := false     # solo per confrontare, nelle partite finte (strumenti/): come si giocava prima


static func vale(u: Unit) -> bool: return not spenta and u is UnitaCarte and not (u is UnitaZombie or u is UnitaCane)


## Fin dove si va cauti: meta del passo, per eccesso.
static func cauto(passo: int) -> int: return maxi(1, ceili(passo / 2.0))


static func quale(passi: int, passo: int) -> int:
	return Passo_.FERMO if passi < 1 else (Passo_.CAUTO if passi <= cauto(passo) else (Passo_.NORMALE if passi <= passo else Passo_.CORSA))


## Il Pesante, chi ha un'arma che rallenta e chi porta il giubbotto prendono meno slancio.
static func carico(u: UnitaCarte) -> bool: return u.role == Unit.Role.HEAVY or u._arma.passo < 0 or u.giubbotto > 0


## Quante caselle in piu gli da la corsa tutta dritta. Sfiancato non corre.
static func slancio(u: UnitaCarte) -> int: return 0 if u.fiato >= Fiato.SFIANCATO else DRITTO - int(carico(u))


# --- le strade

## Come Board.reachable, piu le caselle della corsa: solo in piano, e solo se la strada intera e dritta o ha una curva sola.
static func raggio(b: Board, da: Vector2i, passi: int, corsa: int, chiuse: Dictionary[Vector2i, bool]) -> Dictionary[Vector2i, Vector2i]:
	var vie := b.reachable(da, passi, chiuse)
	if corsa < 1: return vie
	var bordo: Array[Vector2i] = []; var curve := {}
	for c in vie:
		var q := curve_di(vie, c, b); if q[0] == passi and q[1] < 2 and q[2]: bordo.append(c); curve[c] = q[1]
	for c in bordo:
		var d: Vector2i = c - vie[c]; var prima := c
		for i in corsa - curve[c] * (DRITTO - CURVA):
			var n := prima + d
			if vie.has(n) or chiuse.has(n) or not b.is_walkable(n) or b.has_wall(prima, n) or b.quota(n) != b.quota(prima): break
			vie[n] = prima; prima = n
	return vie


## [passi, curve, tutta in piano?] della strada fino a c. Vale per ogni dizionario di reachable().
static func curve_di(vie: Dictionary[Vector2i, Vector2i], c: Vector2i, b: Board = null) -> Array:
	var passi := 0; var curve := 0; var dir := Vector2i.ZERO; var piano := true
	while vie[c] != c:
		var p := vie[c]; var d := c - p
		if dir != Vector2i.ZERO and d != dir: curve += 1
		if b != null and b.quota(c) != b.quota(p): piano = false
		dir = d; c = p; passi += 1
	return [passi, curve, piano]


# --- cosa cambia

## Quanto gli balla la mira adesso, con la strada che ha fatto e il fiato che ha.
static func mira(u: Unit) -> int:
	if not vale(u): return 0
	var x := u as UnitaCarte; return conto(x, x.andatura, x.fiato, x.trema)


static func conto(u: UnitaCarte, andatura: int, fiato: int, trema: bool) -> int:
	return MIRA[andatura] + MIRA_FIATO[fiato] + (PESANTE if u.role == Unit.Role.HEAVY and andatura >= Passo_.NORMALE else 0) + (TREMA if trema else 0)


## In piu per chi gli spara: ha corso, e non si e ancora messo al riparo per bene.
static func esposto(u: Unit) -> int: return ESPOSTO if vale(u) and (u as UnitaCarte).andatura == Passo_.CORSA else 0


## Il fiato che gli resta dopo un movimento cosi. `fatica`: quanto gli costa ogni sforzo.
static func dopo(u: UnitaCarte, andatura: int, fatica := 1) -> int:
	var n := int(andatura == Passo_.CORSA) + int(andatura >= Passo_.NORMALE and u.sforzi > 0)
	return clampi(u.fiato + n * fatica, Fiato.FRESCO, Fiato.SFIANCATO)


## Il movimento appena deciso, prima dei passi.
static func parte(u: UnitaCarte, andatura: int, trema: bool, fatica := 1) -> void:
	u.fiato = dopo(u, andatura, fatica); u.andatura = andatura; u.trema = trema; u.sforzi += int(andatura >= Passo_.NORMALE)


## Comincia il suo turno: chi e rimasto fermo ha ripreso fiato, chi e andato cauto un po'.
static func respira(u: UnitaCarte) -> void:
	if u.sforzi < 1: u.fiato = Fiato.FRESCO if u.andatura == Passo_.FERMO else maxi(Fiato.FRESCO, u.fiato - 1)
	u.andatura = Passo_.FERMO; u.trema = false; u.sforzi = 0


## Da dove vengono i punti, per scriverli accanto al bersaglio.
static func motivi(u: UnitaCarte, bersaglio: Unit) -> Array:
	var out := []
	if vale(u):
		if MIRA[u.andatura] != 0: out.append(["ARRIVATO CAUTO" if u.andatura == Passo_.CAUTO else "HAI CORSO", MIRA[u.andatura]])
		if u.role == Unit.Role.HEAVY and u.andatura >= Passo_.NORMALE: out.append(["PESO ADDOSSO", PESANTE])
		if u.trema: out.append(["MANI CHE TREMANO", TREMA])
		if u.fiato != Fiato.FRESCO: out.append([FIATI[u.fiato], MIRA_FIATO[u.fiato]])
	if esposto(bersaglio) > 0: out.append(["LUI HA CORSO", ESPOSTO])
	return out


# --- il computer

## Quanto gli costa arrivare cosi, sulla scala di Cpu._value (una casella vale 0,2, un tiro buono 1,5). La mira e gia nel conto del tiro.
static func prezzo(u: UnitaCarte, andatura: int, fatica: int, in_vista: bool) -> float:
	var v := (dopo(u, andatura, fatica) - u.fiato) * 0.25
	if andatura == Passo_.CORSA: v += 0.1 + (0.2 if in_vista else 0.0)
	return v
