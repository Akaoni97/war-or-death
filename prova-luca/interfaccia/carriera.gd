class_name Carriera
## La carriera di chi gioca (Luca, 27/12/2026): XP, livelli, statistiche e cio che si apre salendo. Una scala sola: ogni livello apre una cosa.
## Contano tutte le modalita contro il computer, da soli o in due, e il DeathMatch online. In due sullo stesso PC uno contro l'altro no. Una partita lasciata a meta non conta.
## Cosa nuova da sbloccare: il suo nome in fondo a SCALA. Una mossa vuole anche la sua riga in MOSSE; un'arma basta che stia in Armeria.
## Un altro tipo di cosa (operatori, arredi): stessa scala, e chi la usa chiede Carriera.aperta("nome"); in cosa() si dice come si chiama.
## Il computer usa solo le mosse e le armi che ha gia aperto chi gioca. Ritmo: circa 25 partite medie per aprire tutto. Numeri IN PROVA: SOSPESI.md, voci 17 e 29.
## In Sviluppatori "TUTTO SBLOCCATO" apre ogni cosa senza toccare XP, livello e statistiche.

const MOSSE: Array[Dictionary] = [
	{id = "guardia", nome = "GUARDIA", ruolo = Unit.Role.SNIPER, tasto = "G", frase = "Il primo che passa se la prende.",
		come = ["Costa 1 azione, al posto del tiro.", "Nel turno nemico il soldato spara al primo che gli entra in vista e a tiro.", "Colpisce il 50% delle volte e spara una volta sola."]},
	{id = "soppressione", nome = "SOPPRESSIONE", ruolo = Unit.Role.HEAVY, tasto = "R", frase = "Testa bassa, e ci resta.",
		come = ["Costa 1 azione, al posto del tiro.", "Niente danni: nel suo turno il bersaglio ha 1 azione in meno.", "Il Pesante ne tiene giù due, se sono vicini."]},
	{id = "reazione", nome = "REAZIONE", ruolo = Unit.Role.ASSAULT, tasto = "F", frase = "Se gli sparano, non resta a guardare.",
		come = ["Costa 1 azione e il tiro ti resta. Un soldato alla volta.", "RISPONDI: se gli sparano e resta in piedi, spara a sua volta (35%).", "RIPARO: se gli sparano allo scoperto, si butta prima al coperto lì accanto."]},
]
## Dal livello 2 in su, una cosa a livello. Prima le mosse e quello che serve a tanti, in fondo le armi piu cattive. Quelle di serie non ci sono: ognuno ha la sua da subito.
const SCALA: Array[String] = ["guardia", "soppressione", "grillo", "reazione", "calabrone", "istrice", "gheppio", "raganella", "molosso", "tasso", "volpe", "falena", "bufalo", "cinghiale", "muflone", "civetta", "locusta", "talpa", "nibbio"]

## Gli XP di una partita.
const PARTITA := 100         # finita, comunque vada
const VITTORIA := 100
const UCCISIONE := 10
const MORTO := 2             # uno zombie: sono tanti
const UCCISIONI_MAX := 150   # tetto di una partita
const PRIMA_VOLTA := 100     # la prima partita in ogni modalita
const PRIMA_VITTORIA := 100  # la prima vinta in ogni modalita
## Quanto costa passare di livello: il primo PRIMO, poi PIU in piu ogni volta, fino a MASSIMO.
const PRIMO := 120
const PIU := 17
const MASSIMO := 500

## Il nome e quello di `modo` in partita: una modalita nuova e una riga qui.
const MODALITA := {deathmatch = "DeathMatch", zombie = "Sopravvivenza zombie", difendi = "Difendi o Muori", coop = "Cooperativa", incursione = "Incursione", estrazione = "Estrazione", bottino = "Bottino"}
const MORTI := ["zombie", "difendi"]
const VOCI := ["giocate", "vinte", "perse", "pari", "uccisioni"]
## Fino alla v0.146 si contavano le vittorie: cosa apriva ognuna. Serve a chi ha gia giocato, che non perde niente. La Soppressione l'avevano tutti.
const VECCHIE := [["guardia", "soppressione", "grillo"], ["reazione", "calabrone"], ["istrice", "gheppio"], ["raganella", "molosso"], ["tasso", "volpe"], ["falena", "bufalo"], ["cinghiale", "muflone"], ["civetta", "locusta"], ["talpa", "nibbio"]]

static var file := "user://carriera.cfg"   # sta fuori dalla cartella del gioco: gli aggiornamenti non la toccano. Le prove lo cambiano
static var attiva := not in_prova()        # nelle prove tutto e gia sbloccato, se non lo chiedono


## Vero se a girare e uno script di prova e non il gioco.
static func in_prova() -> bool: return "-s" in OS.get_cmdline_args() or "--script" in OS.get_cmdline_args()
static func tutto_aperto() -> bool: return not attiva or Sviluppatori.attiva("sblocca")


# --- il salvataggio

static func _numero(c: ConfigFile, sezione: String, voce: String) -> int:
	var v: Variant = c.get_value(sezione, voce, 0); return maxi(0, v) if v is int else 0
static func _nomi(c: ConfigFile, voce: String) -> Array:
	var v: Variant = c.get_value("carriera", voce, []); return v.filter(func(n: Variant) -> bool: return n is String and n in SCALA) if v is Array else []


## Il file, o la copia di prima se si e rovinato. Chi viene dalle vittorie contate si ritrova gli XP e tutto quello che aveva aperto.
static func _leggi() -> ConfigFile:
	var c := ConfigFile.new()
	if c.load(file) != OK:
		c = ConfigFile.new(); var copia := file + (".prima" if FileAccess.file_exists(file) else ".nuovo")
		if not FileAccess.file_exists(copia) or c.load(copia) != OK: c = ConfigFile.new()
	if not c.has_section_key("carriera", "xp"):
		var v := _numero(c, "carriera", "vittorie"); var gia := []; for i in mini(v, VECCHIE.size()): gia.append_array(VECCHIE[i])
		c.set_value("carriera", "xp", v * (PARTITA + VITTORIA)); c.set_value("carriera", "gia", gia); c.set_value("prima", "giocate", v); c.set_value("prima", "vinte", v)
	return c


## Prima si scrive accanto e poi si scambia: se il gioco si chiude a meta, resta quello di prima.
static func _salva(c: ConfigFile) -> void:
	if c.save(file + ".nuovo") != OK: return
	var vecchio := ConfigFile.new()
	if FileAccess.file_exists(file) and vecchio.load(file) == OK: vecchio.save(file + ".prima")
	DirAccess.rename_absolute(ProjectSettings.globalize_path(file + ".nuovo"), ProjectSettings.globalize_path(file))


# --- XP e livelli

static func xp() -> int: return _numero(_leggi(), "carriera", "xp")
## Quanti XP servono per passare da questo livello al prossimo.
static func costo(l: int) -> int: return mini(PRIMO + PIU * (l - 1), MASSIMO)
## Gli XP con cui si arriva a questo livello.
static func soglia(l: int) -> int: return range(1, l).reduce(func(s: int, i: int) -> int: return s + costo(i), 0)
static func livello_con(x: int) -> int:
	var l := 1
	while x >= costo(l):
		x -= costo(l); l += 1
	return l
static func livello() -> int: return livello_con(xp())


## Dove sta la barra: {livello, fatti, servono}.
static func barra(x: int) -> Dictionary: var l := livello_con(x); return {livello = l, fatti = x - soglia(l), servono = costo(l)}


## Una partita finita. esito: 1 vinta, 0 pari, -1 persa. chiave: diversa per ogni partita online, cosi chi rientra a partita finita non la conta due volte.
## Torna {voci = [[nome, xp], ...], xp, prima, dopo, cose}: cose e cio che si e appena aperto, le mosse come stanno in MOSSE e le armi come {arma = nome}, col loro livello.
static func registra(modo: String, esito: int, uccisioni: int, chiave := "") -> Dictionary:
	if not attiva: return {}
	var c := _leggi()
	if chiave != "" and str(c.get_value("carriera", "ultima", "")) == chiave: return {}
	var id: String = MODALITA.find_key(modo) if MODALITA.find_key(modo) != null else modo; var voci := [["Partita finita", PARTITA]]
	if esito > 0: voci.append(["Vittoria", VITTORIA])
	if uccisioni > 0: voci.append(["%d uccisioni" % uccisioni if uccisioni > 1 else "1 uccisione", mini(uccisioni * (MORTO if id in MORTI else UCCISIONE), UCCISIONI_MAX)])
	if _numero(c, id, "giocate") < 1: voci.append(["Modalità nuova", PRIMA_VOLTA])
	if esito > 0 and _numero(c, id, "vinte") < 1: voci.append(["Prima vittoria qui", PRIMA_VITTORIA])
	for v: String in ["giocate", ["pari", "vinte", "perse"][esito]]: c.set_value(id, v, _numero(c, id, v) + 1)
	c.set_value(id, "uccisioni", _numero(c, id, "uccisioni") + maxi(0, uccisioni))
	var prima := _numero(c, "carriera", "xp"); var piu: int = voci.reduce(func(t: int, v: Array) -> int: return t + v[1], 0); var gia := _nomi(c, "gia"); var cose: Array[Dictionary] = []; var armi_nuove := _nomi(c, "nuove")
	for l in range(livello_con(prima) + 1, mini(livello_con(prima + piu), SCALA.size() + 1) + 1):
		var n := SCALA[l - 2]
		if n in gia: continue
		if e_arma(n): cose.append({arma = n, livello = l}); armi_nuove.append(n)
		else: var m := mossa(n).duplicate(); m.livello = l; cose.append(m)
	c.set_value("carriera", "xp", prima + piu); c.set_value("carriera", "nuove", armi_nuove); if chiave != "": c.set_value("carriera", "ultima", chiave)
	_salva(c); return {voci = voci, xp = piu, prima = prima, dopo = prima + piu, cose = cose}


## Per le prove: mette gli XP a mano.
static func metti_xp(x: int) -> void: var c := _leggi(); c.set_value("carriera", "xp", x); _salva(c)


# --- le statistiche

## Senza nome: tutte le modalita insieme, comprese le vittorie di prima dei livelli.
static func conti(id := "") -> Dictionary:
	var c := _leggi(); var out := {}; var quali: Array = [id] if id != "" else MODALITA.keys() + ["prima"]
	for v: String in VOCI: out[v] = quali.reduce(func(t: int, q: String) -> int: return t + _numero(c, q, v), 0)
	return out


# --- cosa e aperto

static func e_arma(n: String) -> bool: return Armeria.ARMI.has(n)
static func mossa(id: String) -> Dictionary: return MOSSE.filter(func(m: Dictionary) -> bool: return m.id == id)[0]
## Come si chiama, da leggere.
static func cosa(n: String) -> String: return Armeria.ARMI[n].nome if e_arma(n) else mossa(n).nome
## Con quale livello si apre. 0 = c'e da subito.
static func quando(n: String) -> int: return SCALA.find(n) + 2 if n in SCALA else 0


## Quello che e ancora chiuso, di ogni tipo -> quanti livelli mancano.
static func _mancanti() -> Dictionary:
	var out := {}
	if tutto_aperto(): return out
	var c := _leggi(); var l := livello_con(_numero(c, "carriera", "xp")); var gia := _nomi(c, "gia")
	for i in range(maxi(0, l - 1), SCALA.size()): if not SCALA[i] in gia: out[SCALA[i]] = i + 2 - l
	return out


static func aperta(n: String) -> bool: return not _mancanti().has(n)
## Quanti livelli mancano. 0 = gia sua.
static func mancano(n: String) -> int: return _mancanti().get(n, 0)


## Le mosse aperte, come le vogliono le regole (BattagliaTattica.sbloccate).
static func sbloccate() -> Dictionary:
	var no := _mancanti(); var out := {}; for m in MOSSE: if not no.has(m.id): out[m.id] = true
	return out


## Le armi ancora chiuse -> quanti livelli mancano.
static func chiuse() -> Dictionary:
	var out := {}; var no := _mancanti(); for n: String in no: if e_arma(n): out[n] = no[n]
	return out


## Tutte le armi della scala, in ordine.
static func armi() -> Array[String]: return SCALA.filter(e_arma)
## Quelle che si possono trovare anche nelle casse, in partita: le armi gia aperte (Nicholas, 25/12/2026). Nelle prove, tutte.
static func trovabili() -> Array[String]: var no := chiuse(); return armi().filter(func(n: String) -> bool: return not no.has(n))


## La prossima cosa che si apre: {nome, livello}. Vuoto = finite. solo_armi: per l'ARMERIA.
static func prossima(solo_armi := false) -> Dictionary:
	var no := _mancanti(); for n in SCALA: if no.has(n) and (e_arma(n) or not solo_armi): return {nome = n, livello = quando(n)}
	return {}


## Armi aperte e mai guardate nell'ARMERIA: il menu le segnala.
static func nuove() -> Array: return _nomi(_leggi(), "nuove").filter(e_arma) if attiva else []
static func viste(quali: Array) -> void:
	var v := nuove(); var restano := v.filter(func(n: String) -> bool: return not n in quali)
	if restano.size() < v.size(): var c := _leggi(); c.set_value("carriera", "nuove", restano); _salva(c)
