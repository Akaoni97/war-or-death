class_name IconePoteri
## Gli stemmi dei poteri a mana: disegni di strumenti/icone_poteri.py.

const P := Mana.Potere
const NOMI := {P.GRANATA: "granata", P.INCENDIARIA: "incendio", P.TORRETTA: "torretta", P.CANE: "cane", P.CURA: "cura", P.SPALLATA: "spallata", P.TRAPASSO: "trapassa", P.SPARISCI: "sparisci", P.ORDINE: "ordine", P.RICHIAMO: "sveglia", P.C4: "c4"}
const COLORI := {P.GRANATA: Color(0.72, 0.82, 0.42), P.INCENDIARIA: Color(1.0, 0.52, 0.20), P.TORRETTA: Color(0.72, 0.82, 0.42), P.CANE: Color(0.47, 0.80, 1.0), P.CURA: Color(0.40, 0.95, 0.55),
	P.SPALLATA: Color(1.0, 0.80, 0.36), P.TRAPASSO: Color(1.0, 0.80, 0.36), P.SPARISCI: Color(0.56, 0.66, 1.0), P.ORDINE: Color(1.0, 0.80, 0.36), P.RICHIAMO: Color(1.0, 0.42, 0.30), P.C4: Color(1.0, 0.86, 0.52)}
static var _fatte := {}


static func di(q: int) -> Texture2D:
	if not _fatte.has(q): _fatte[q] = load("res://interfaccia/icone_poteri/%s.png" % NOMI[q])
	return _fatte[q]
