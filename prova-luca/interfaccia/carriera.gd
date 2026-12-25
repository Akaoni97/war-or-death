class_name Carriera
## Cosa si apre vincendo contro il computer: le mosse (idea di Luca, 24/12/2026) e le armi (scelta di Nicholas, 25/12/2026).
## Le partite in due sullo stesso PC non contano, la cooperativa si. Le vittorie si sommano e restano salvate.
## Mossa in piu: una riga in MOSSE, con le vittorie che servono; le regole la leggono in BattagliaTattica.sbloccate.
## Arma in piu: il suo nome in ARMI, nella riga della vittoria che la apre.
## Il computer usa solo le mosse e le armi che ha gia aperto chi gioca.

const MOSSE: Array[Dictionary] = [
	{id = "guardia", nome = "GUARDIA", vittorie = 1, ruolo = Unit.Role.SNIPER, tasto = "G", frase = "Il primo che passa se la prende.",
		come = ["Costa 1 azione, al posto del tiro.", "Nel turno nemico il soldato spara al primo che gli entra in vista e a tiro.", "Colpisce il 50% delle volte e spara una volta sola."]},
	{id = "reazione", nome = "REAZIONE", vittorie = 2, ruolo = Unit.Role.ASSAULT, tasto = "F", frase = "Se gli sparano, non resta a guardare.",
		come = ["Costa 1 azione e il tiro ti resta. Un soldato alla volta.", "RISPONDI: se gli sparano e resta in piedi, spara a sua volta (35%).", "RIPARO: se gli sparano allo scoperto, si butta prima al coperto lì accanto."]},
]
## Le armi che apre ogni vittoria, in ordine: la prima riga e la prima vittoria. Quelle di serie non ci sono, ognuno ha la sua da subito.
## Con le mosse fanno sempre due cose nuove a vittoria. Prima quello che serve a tanti, in fondo le piu cattive. IN PROVA: SOSPESI.md, voce 29.
const ARMI := [["grillo"], ["calabrone"], ["istrice", "gheppio"], ["raganella", "molosso"], ["tasso", "volpe"], ["falena", "bufalo"], ["cinghiale", "muflone"], ["civetta", "locusta"], ["talpa", "nibbio"]]
static var file := "user://carriera.cfg"                 # le prove lo cambiano
static var attiva := not in_prova()   # nelle prove tutto e gia sbloccato, se non lo chiedono


## Vero se a girare e uno script di prova e non il gioco.
static func in_prova() -> bool: return "-s" in OS.get_cmdline_args() or "--script" in OS.get_cmdline_args()


static func vittorie() -> int:
	var c := ConfigFile.new(); c.load(file); var v: Variant = c.get_value("carriera", "vittorie", 0); return maxi(0, v) if v is int else 0


static func sbloccate() -> Dictionary:
	var out := {}; var v := vittorie()
	for m in MOSSE: if not attiva or v >= m.vittorie: out[m.id] = true
	return out


static func mossa(id: String) -> Dictionary: return MOSSE.filter(func(m: Dictionary) -> bool: return m.id == id)[0]


## Quante vittorie mancano. 0 = gia sua.
static func mancano(id: String) -> int: return maxi(0, mossa(id).vittorie - vittorie()) if attiva else 0


## Una vittoria in piu. Restituisce cio che ha appena aperto: le mosse come stanno in MOSSE, le armi come {arma = nome}.
static func vince() -> Array[Dictionary]:
	if not attiva: return []
	var v := vittorie() + 1; var c := ConfigFile.new(); c.load(file); c.set_value("carriera", "vittorie", v)
	var out: Array[Dictionary] = MOSSE.filter(func(m: Dictionary) -> bool: return m.vittorie == v)
	if v <= ARMI.size():
		for n: String in ARMI[v - 1]: out.append({arma = n})
		c.set_value("carriera", "nuove", nuove() + ARMI[v - 1])
	c.save(file); return out


# --- le armi

## Con quale vittoria si apre. 0 = c'e da subito.
static func quando(arma: String) -> int:
	for i in ARMI.size(): if arma in ARMI[i]: return i + 1
	return 0


## Quelle ancora chiuse -> quante vittorie mancano.
static func chiuse() -> Dictionary:
	var out := {}; var v := vittorie()
	if attiva: for i in range(v, ARMI.size()): for n: String in ARMI[i]: out[n] = i + 1 - v
	return out


static func aperta(arma: String) -> bool: return not chiuse().has(arma)


## Le armi della prossima vittoria. Vuoto = sono finite.
static func prossime() -> Array: var v := vittorie(); return ARMI[v] if attiva and v < ARMI.size() else []


## Quelle che si possono trovare anche nelle casse, in partita: le armi gia aperte (Nicholas, 25/12/2026). Nelle prove, tutte.
static func trovabili() -> Array[String]:
	var no := chiuse(); var out: Array[String] = []
	for riga: Array in ARMI: for n: String in riga: if not no.has(n): out.append(n)
	return out


## "ISTRICE e GHEPPIO"
static func elenco(quali: Array) -> String: return " e ".join(quali.map(func(n: String) -> String: return Armeria.ARMI[n].nome))

static func quante(n: int) -> String: return "1 vittoria" if n == 1 else "%d vittorie" % n


## Aperte da una vittoria e mai guardate nell'ARMERIA: il menu le segnala.
static func nuove() -> Array:
	var c := ConfigFile.new(); c.load(file); var v: Variant = c.get_value("carriera", "nuove", [])
	return v.filter(func(n: Variant) -> bool: return n is String and Armeria.ARMI.has(n)) if attiva and v is Array else []


static func viste(quali: Array) -> void:
	var v := nuove(); var restano := v.filter(func(n: String) -> bool: return not n in quali)
	if restano.size() < v.size(): var c := ConfigFile.new(); c.load(file); c.set_value("carriera", "nuove", restano); c.save(file)
