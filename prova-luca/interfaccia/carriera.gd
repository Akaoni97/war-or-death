class_name Carriera
## Le mosse che si sbloccano vincendo contro il computer (idea di Luca, 24/12/2026). Le partite in due sullo stesso PC non contano, la cooperativa si.
## Per aggiungerne una basta una riga in MOSSE, con le vittorie che servono; le regole la leggono in BattagliaTattica.sbloccate.
## Il computer usa solo le mosse che ha gia sbloccato chi gioca.

const MOSSE: Array[Dictionary] = [
	{id = "guardia", nome = "GUARDIA", vittorie = 1, ruolo = Unit.Role.SNIPER, tasto = "G", frase = "Il primo che passa se la prende.",
		come = ["Costa 1 azione, al posto del tiro.", "Nel turno nemico il soldato spara al primo che gli entra in vista e a tiro.", "Colpisce il 50% delle volte e spara una volta sola."]},
	{id = "reazione", nome = "REAZIONE", vittorie = 2, ruolo = Unit.Role.ASSAULT, tasto = "F", frase = "Se gli sparano, non resta a guardare.",
		come = ["Costa 1 azione e il tiro ti resta. Un soldato alla volta.", "RISPONDI: se gli sparano e resta in piedi, spara a sua volta (35%).", "RIPARO: se gli sparano allo scoperto, si butta prima al coperto lì accanto."]},
]
static var file := "user://carriera.cfg"                 # le prove lo cambiano
static var attiva := not in_prova()   # nelle prove tutto e gia sbloccato, se non lo chiedono


## Vero se a girare e uno script di prova e non il gioco.
static func in_prova() -> bool: return "-s" in OS.get_cmdline_args() or "--script" in OS.get_cmdline_args()


static func vittorie() -> int:
	var c := ConfigFile.new(); c.load(file); return c.get_value("carriera", "vittorie", 0)


static func sbloccate() -> Dictionary:
	var out := {}; var v := vittorie()
	for m in MOSSE: if not attiva or v >= m.vittorie: out[m.id] = true
	return out


static func mossa(id: String) -> Dictionary: return MOSSE.filter(func(m: Dictionary) -> bool: return m.id == id)[0]


## Quante vittorie mancano. 0 = gia sua.
static func mancano(id: String) -> int: return maxi(0, mossa(id).vittorie - vittorie()) if attiva else 0


## Una vittoria in piu. Restituisce le mosse appena sbloccate.
static func vince() -> Array[Dictionary]:
	if not attiva: return []
	var v := vittorie() + 1; var c := ConfigFile.new(); c.load(file); c.set_value("carriera", "vittorie", v); c.save(file)
	return MOSSE.filter(func(m: Dictionary) -> bool: return m.vittorie == v)
