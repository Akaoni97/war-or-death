class_name Estrazione
## ESTRAZIONE (idea di Luca, 25/12/2026): cinque operatori senza specialita entrano, frugano, trovano la chiave ed escono. Cio che hanno addosso chi esce vivo se lo tiene; il resto e perso.
## Qui stanno solo i dati e i numeri, tutti IN PROVA (SOSPESI.md). Regole: battaglia_estrazione.gd. Nemici: cpu_estrazione.gd. Armadio: armadio.gd. Partita: partita/partita_estrazione.gd.
##
## Il bottino e deciso dal posto, non dal caso: in ogni mobile c'e il genere di roba che li dentro ha senso. A caso e solo quale, fra due o tre cose dello stesso peso.

# --- operatori

## Il ruolo qui e solo un aspetto: numeri uguali per tutti, e nessuna mossa speciale. Li fa l'equipaggiamento.
const ASPETTI: Array[int] = [Unit.Role.SCOUT, Unit.Role.COMMANDER, Unit.Role.MEDIC, Unit.Role.GRENADIER, Unit.Role.ENGINEER]
const VITA := 6
const PASSO := 3
const SERVIZIO := "grillo"       # la pistola di servizio: ce l'hanno sempre tutti e non si mette nell'armadio. Cosi con l'armadio vuoto si riparte
const TASCHE := Carte.MANO_MASSIMA

## I nomi al posto dei ruoli: l'alfabeto delle radio per i nostri, il mestiere per gli altri.
const NOMI := {Unit.Role.SCOUT: "Ancona", Unit.Role.COMMANDER: "Bologna", Unit.Role.MEDIC: "Como", Unit.Role.GRENADIER: "Domodossola", Unit.Role.ENGINEER: "Empoli",
	Unit.Role.HEAVY: "Guardiano", Unit.Role.ASSAULT: "Predone", Unit.Role.SNIPER: "Vedetta", Unit.Role.SHADOW: "Sciacallo", Unit.Role.HANDLER: "Predone", Unit.Role.DOG: "Cane"}

# --- nemici

enum Modo { APPOSTATO, IMBOSCATA, CACCIATORE }
const COLPI := 5                 # di un fucile, portato da casa o trovato: con 3 come nel DeathMatch portarselo conveniva meno della pistola. Anche per i nemici
const NEMICO_VITA := 4
const NEMICO_MIRA := -10          # per cento: sulla prima mappa sparano peggio dei nostri
const GUINZAGLIO := 6            # passi: quanto si allontana dal suo posto chi era appostato
const UDITO := 5                 # passi: uno sparo piu vicino di cosi sveglia chi aspetta. Una porta chiusa ferma il rumore

## gruppo: chi si sveglia insieme. Appostati: fermi nella loro stanza. Imboscata: fermi in corridoio, sparano al primo che passa. Cacciatori: vengono a cercare.
const NEMICI_UFFICI := [
	{gruppo = "archivio", modo = Modo.APPOSTATO, ruolo = Unit.Role.SHADOW, cella = Vector2i(5, 1), verso = Vector2i(-1, 0), arma = "grillo", tasche = []},
	{gruppo = "archivio", modo = Modo.APPOSTATO, ruolo = Unit.Role.ASSAULT, cella = Vector2i(6, 2), verso = Vector2i(0, 1), arma = "grillo", tasche = [Carte.Id.MIRA]},
	{gruppo = "archivio", modo = Modo.APPOSTATO, ruolo = Unit.Role.ASSAULT, cella = Vector2i(10, 1), verso = Vector2i(0, 1), arma = "raganella", tasche = []},
	{gruppo = "riunioni", modo = Modo.APPOSTATO, ruolo = Unit.Role.SHADOW, cella = Vector2i(12, 12), verso = Vector2i(0, -1), arma = "grillo", tasche = []},
	{gruppo = "riunioni", modo = Modo.APPOSTATO, ruolo = Unit.Role.ASSAULT, cella = Vector2i(15, 14), verso = Vector2i(-1, 0), arma = "calabrone", tasche = []},
	{gruppo = "riunioni", modo = Modo.APPOSTATO, ruolo = Unit.Role.ASSAULT, cella = Vector2i(17, 13), verso = Vector2i(0, -1), arma = "grillo", tasche = [Carte.Id.GRANATA]},
	{gruppo = "riunioni", modo = Modo.APPOSTATO, ruolo = Unit.Role.HEAVY, cella = Vector2i(18, 15), verso = Vector2i(0, -1), arma = "tasso", tasche = [Carte.Id.PIASTRA]},
	{gruppo = "corridoio ovest", modo = Modo.IMBOSCATA, ruolo = Unit.Role.SNIPER, cella = Vector2i(9, 5), verso = Vector2i(-1, 0), arma = "grillo", tasche = []},
	{gruppo = "corridoio est", modo = Modo.IMBOSCATA, ruolo = Unit.Role.SNIPER, cella = Vector2i(15, 9), verso = Vector2i(-1, 0), arma = "raganella", tasche = []},
	{gruppo = "ronda nord", modo = Modo.CACCIATORE, ruolo = Unit.Role.ASSAULT, cella = Vector2i(21, 6), verso = Vector2i(-1, 0), arma = "grillo", tasche = [Carte.Id.KIT]},
	{gruppo = "ronda sud", modo = Modo.CACCIATORE, ruolo = Unit.Role.HEAVY, cella = Vector2i(21, 11), verso = Vector2i(-1, 0), arma = "grillo", tasche = []}]
const RONDE_UFFICI := {"ronda nord": [Vector2i(14, 5), Vector2i(8, 6), Vector2i(2, 6)], "ronda sud": [Vector2i(14, 9), Vector2i(8, 10), Vector2i(2, 9)]}

## Porte chiuse da sfondare: [di qua, di la, chi c'e dietro].
const PORTE_UFFICI := [
	[Vector2i(3, 1), Vector2i(4, 1), "archivio"], [Vector2i(5, 4), Vector2i(5, 3), "archivio"], [Vector2i(10, 4), Vector2i(10, 3), "archivio"], [Vector2i(12, 1), Vector2i(11, 1), "archivio"],
	[Vector2i(13, 11), Vector2i(13, 12), "riunioni"], [Vector2i(18, 11), Vector2i(18, 12), "riunioni"], [Vector2i(11, 14), Vector2i(12, 14), "riunioni"], [Vector2i(20, 14), Vector2i(19, 14), "riunioni"]]
const SFONDA := 1                # azioni: sono porte facili

# --- uscite

## Prima mappa, facile: quattro, una per lato. Le mappe piu difficili ne avranno tre o due.
const USCITE_UFFICI := [
	{nome = "INGRESSO OVEST", celle = [Vector2i(0, 5), Vector2i(0, 6)]}, {nome = "FINESTRA NORD", celle = [Vector2i(17, 0), Vector2i(18, 0)]},
	{nome = "INGRESSO EST", celle = [Vector2i(23, 9), Vector2i(23, 10)]}, {nome = "PORTONE SUD", celle = [Vector2i(10, 15), Vector2i(11, 15)]}]

# --- la storia: ogni spedizione ne ha una. cella = il mobile dove si cerca, sempre vicino al centro

const STORIE := [
	{id = "tesserino", titolo = "IL TESSERINO DEL DIRETTORE", cosa = "TESSERINO", codici = false, cella = Vector2i(16, 9),
		testo = "Il palazzo si è chiuso da solo la notte dell'attacco. Il direttore non ce l'ha fatta, ma il suo tesserino apre ancora tutte le uscite: è nella scrivania ribaltata del corridoio est.", trovato = "Tesserino preso: le uscite sono aperte"},
	{id = "codici", titolo = "I CODICI DEL TECNICO", cosa = "CODICI", codici = true, cella = Vector2i(14, 6),
		testo = "Un tecnico ha bloccato le uscite da remoto ed è scappato lasciando il computer acceso. I codici sono ancora sullo schermo, in mezzo all'open space.", trovato = "Codici copiati: le uscite sono aperte"},
	{id = "custode", titolo = "LE CHIAVI DEL CUSTODE", cosa = "MAZZO DI CHIAVI", codici = false, cella = Vector2i(7, 6),
		testo = "Il custode ha chiuso tutto a mano, una porta alla volta, poi si è barricato in corridoio. Lui non c'è più. Le sue chiavi sì: sono dietro la scrivania ribaltata del corridoio ovest.", trovato = "Chiavi prese: le uscite sono aperte"},
	{id = "banca", luogo = "banca", titolo = "IL COLPO IN BANCA", cosa = "COMBINAZIONE", codici = false, cella = Vector2i(19, 4),
		testo = "La rapina è finita male e i soldi sono ancora nel caveau. La combinazione l'ha scritta il direttore: è al primo piano o nel suo ufficio. Al primo sacco suona l'allarme: le uscite si sbloccano e arrivano i rinforzi.", trovato = "Combinazione trovata: adesso il caveau si può aprire"}]

# --- dove si gioca. Le regole leggono sempre questi: usa() mette quelli della mappa giusta

static var luogo := "uffici"
static var NEMICI: Array = NEMICI_UFFICI
static var RONDE: Dictionary = RONDE_UFFICI
static var PORTE: Array = PORTE_UFFICI
static var USCITE: Array = USCITE_UFFICI
static var POSTI: Dictionary = POSTI_UFFICI

static func usa(quale: String) -> void:
	luogo = quale; var b := quale == "banca"
	NEMICI = Banca.NEMICI if b else NEMICI_UFFICI; RONDE = Banca.RONDE if b else RONDE_UFFICI; PORTE = Banca.PORTE if b else PORTE_UFFICI
	USCITE = Banca.USCITE if b else USCITE_UFFICI; POSTI = Banca.POSTI if b else POSTI_UFFICI


static func dove(id: String) -> String: return storia(id).get("luogo", "uffici")
static func mappa(quale: String) -> Mappa: return MappaBanca.new() if quale == "banca" else MappaEstrazione.new()

static func storia(id: String) -> Dictionary:
	for s in STORIE: if s.id == id: return s
	return STORIE[0]

# --- il bottino

enum Genere { ARMA, PISTOLA, MUNIZIONI, CURA, PROTEZIONE, ELETTRONICA, SPUNTINO, SACCO }
const SPUNTINO_VITA := 2         # subito, a chi lo mangia
## pesa: quanto vale una cosa di quel genere. Serve alla prova che la roba sia distribuita bene.
const GENERI := {
	Genere.ARMA: {nome = "RASTRELLIERA", pesa = 3, colore = Color(1.0, 0.42, 0.16), dentro = "un'arma lunga", armi = ["calabrone", "volpe", "mulo", "istrice"]},
	Genere.PISTOLA: {nome = "CASSETTO", pesa = 2, colore = Color(1.0, 0.72, 0.26), dentro = "una pistola", armi = ["civetta", "tasso", "raganella", "cinghiale"]},
	Genere.MUNIZIONI: {nome = "CASSA MILITARE", pesa = 1, colore = Color(0.95, 0.85, 0.35), dentro = "%d colpi di fucile, più colpi speciali o una granata" % Munizioni.CASSA, carte = [Carte.Id.PERFORANTE, Carte.Id.GRANATA, Carte.Id.MIRA]},
	Genere.CURA: {nome = "PRONTO SOCCORSO", pesa = 1, colore = Color(0.30, 1.0, 0.50), dentro = "un kit medico", carte = [Carte.Id.KIT]},
	Genere.PROTEZIONE: {nome = "ARMADIETTO", pesa = 2, colore = Color(0.38, 0.70, 1.0), dentro = "un giubbotto o una piastra", carte = [Carte.Id.GIUBBOTTO, Carte.Id.PIASTRA]},
	Genere.ELETTRONICA: {nome = "ARMADIO SERVER", pesa = 1, colore = Color(0.45, 0.9, 1.0), dentro = "un drone", carte = [Carte.Id.DRONE]},
	Genere.SPUNTINO: {nome = "DISTRIBUTORE", pesa = 1, colore = Color(0.55, 1.0, 0.45), dentro = "merendine: +%d vita subito" % SPUNTINO_VITA},
	Genere.SACCO: {nome = "SACCO DI SOLDI", pesa = 0, colore = Color(0.62, 0.95, 0.42), dentro = "uno a testa. Chi lo porta ha una tasca e un passo in meno"}}   # solo in Banca

## In che mobile puo stare ogni genere: la prova si ferma se qualcuno mette i fucili nel distributore.
const ADATTI := {
	Genere.ARMA: ["p_cassa_armi_m"], Genere.PISTOLA: ["p_scrivania_m", "p_cubicolo_m", "p_banconeA_m"], Genere.MUNIZIONI: ["p_cassa_armi_m"], Genere.CURA: ["p_tavolo_m", "p_divano_m", "p_cubicolo_m"],
	Genere.PROTEZIONE: ["p_cassa_armi_m"], Genere.ELETTRONICA: ["p_server_m"], Genere.SPUNTINO: ["p_distributore_m"], Genere.SACCO: ["banca_sacco"]}

## Dove si fruga. Le due armi lunghe stanno dietro le porte chiuse; tutto il resto e sparso in parti uguali nei quattro quarti della mappa.
const POSTI_UFFICI := {
	Vector2i(7, 3): Genere.ARMA, Vector2i(6, 1): Genere.PISTOLA, Vector2i(11, 4): Genere.MUNIZIONI, Vector2i(8, 0): Genere.MUNIZIONI,
	Vector2i(7, 11): Genere.PISTOLA, Vector2i(3, 15): Genere.PROTEZIONE, Vector2i(10, 11): Genere.CURA, Vector2i(0, 11): Genere.SPUNTINO, Vector2i(8, 15): Genere.MUNIZIONI,
	Vector2i(16, 3): Genere.PISTOLA, Vector2i(20, 0): Genere.PROTEZIONE, Vector2i(13, 4): Genere.CURA, Vector2i(23, 4): Genere.SPUNTINO, Vector2i(22, 0): Genere.ELETTRONICA, Vector2i(15, 0): Genere.MUNIZIONI,
	Vector2i(16, 12): Genere.ARMA, Vector2i(17, 14): Genere.PISTOLA, Vector2i(14, 13): Genere.CURA, Vector2i(12, 11): Genere.MUNIZIONI, Vector2i(15, 15): Genere.MUNIZIONI}

## Tutte le armi che si possono portare a casa.
static func bottino_armi() -> Array[String]:
	var out: Array[String] = []
	for g in GENERI.values(): for n: String in g.get("armi", []): out.append(n)
	return out
