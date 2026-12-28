class_name Zaino
## Lo zaino da raccogliere (idea di Nicholas, si di Luca il 28/12/2026): tiene cibo e cure, cosi in mano restano le carte per combattere.
## Solo in Zombie, Difendi o Muori ed Estrazione. Regole in battaglia_zaino.gd. Chi non ce l'ha gioca come sempre. Proposta: docs/proposta-zaino.md
## Bende, stecche e antidoti restano dove sono sempre stati, coi loro limiti (Scorte): non occupano ne mano ne zaino.

const POSTI := 4               # caselle dello zaino
const PILA := 2                # quante cose uguali stanno nella stessa
const QUANTI := 2              # per partita, in tutta la squadra. Uno a testa
const ADDOSSO := 20            # su cento: quante volte lo si trova frugando un cadavere, finche non sono usciti tutti
const COSTO := 1               # azioni per raccoglierne uno da terra
const DA := 10                 # nelle azioni {type = "card"} da qui in su non e una carta in mano: e la casella dello zaino
const ROBA: Array[int] = [Carte.Id.KIT, Carte.Id.CHIRURGICO, Carte.Id.PASTIGLIE, Carte.Id.RAZIONE, Carte.Id.BIBITA, Carte.Id.NASTRO]


## Le caselle occupate, sempre nello stesso ordine: [[carta, quante], ...]
static func caselle(roba: Array) -> Array[Array]:
	var out: Array[Array] = []
	for id in ROBA:
		var n := roba.count(id)
		while n > 0: out.append([id, mini(n, PILA)]); n -= PILA
	return out


## C'e posto nello zaino? Senza zaino no.
static func entra(u: UnitaCarte, id: int) -> bool: return u.ha_zaino and id in ROBA and caselle(u.zaino + ([id] as Array[int])).size() <= POSTI
## La puo prendere, in mano o nello zaino.
static func ci_sta(u: UnitaCarte, id: int) -> bool: return Scorte.ci_sta(u, id) and (u.mano.size() < Carte.MANO_MASSIMA or entra(u, id))
