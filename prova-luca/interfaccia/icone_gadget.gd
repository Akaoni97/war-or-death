class_name IconeGadget
## Gli stemmi di gadget e giubbotti: disegni di strumenti/icone_gadget.py.

const NOMI := {Ondate.Gadget.SVEGLIA: "sveglia", Ondate.Gadget.TORRETTA: "torretta", Ondate.Gadget.ADRENALINA: "adrenalina"}
const COLORI := {Ondate.Gadget.SVEGLIA: Color(1.0, 0.42, 0.30), Ondate.Gadget.TORRETTA: Color(0.72, 0.82, 0.42), Ondate.Gadget.ADRENALINA: Color(1.0, 0.72, 0.26)}
static var _fatte := {}


static func gadget(q: int) -> Texture2D: return _prendi(NOMI[q])
static func giubbotto(q: int) -> Texture2D: return _prendi("pesante" if q == Ondate.Giubbotto.PESANTE else "leggero")


static func _prendi(n: String) -> Texture2D:
	if not _fatte.has(n): _fatte[n] = load("res://interfaccia/icone_gadget/%s.png" % n)
	return _fatte[n]
