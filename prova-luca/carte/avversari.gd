class_name Avversari
## Le squadre avversarie: difficolta crescente, ognuna con il suo modo di combattere (Luca, 24/12/2026).
## Nessuna bara: stessa vita, stessa mira, stessa nebbia di chi gioca. Cambia come ragionano (carte/cpu_squadra.gd);
## le piu forti partono con una carta in piu a testa.
## La schermata e interfaccia/selezione_avversario.gd, che le mostra in quest'ordine.
##
## Carattere, letto da CpuSquadra. Quello che manca vale come nel computer di sempre.
##   esita      quante volte su 1 un soldato spreca la seconda azione del turno
##   mestiere   true = conta anche i colpi alle spalle, i tiri incrociati e il coltello, non solo il tiro semplice
##   concentra  quanto cerca il bersaglio che altri compagni possono colpire in questo turno
##   minaccia   quanto teme le caselle dove il nemico puo colpirlo al prossimo turno
##   gruppo     quanto resta vicino ai compagni
##   passo      true = lontano dal nemico un movimento per volta, poi di guardia
##   addosso    true = accorcia fino al contatto invece di fermarsi a gittata
##   difende    parte della strada verso il nemico dove si piazza e aspetta (0 = non difende)
##   scatta     true = appena vede un nemico lascia il posto e attacca con tutti
##   fianco     quanti soldati, trovato il nemico, passano larghi fuori dalla sua vista
##   largo      passi in piu che chi va di fianco accetta per non attraversare una casella in vista
##   granate    punti che bastano per lanciare granata e molotov (2 = anche su un nemico solo)
##   carte      carte in piu a testa all'inizio: chi gioca lo legge sulla scheda
##   senza      idee di CpuTattica a cui rinuncia
## Misurate contro il computer di prima, 24/12/2026: vedi CARTE.md.

const ELENCO := [
	{id = "swat", nome = "SWAT", paese = "Stati Uniti", stile = "BLOCCO", colore = Color(0.45, 0.68, 0.95),
		motto = "Un passo alla volta",
		fa = "Avanzano in gruppo e si fermano di guardia a ogni passo. Prudenti e lenti: a volte esitano.",
		contro = "Una granata nel mucchio ne prende tre.",
		carattere = {esita = 0.45, gruppo = 0.14, passo = true, senza = ["_barile", "_arma", "_camera"]}},
	{id = "gis", nome = "GIS", paese = "Italia", stile = "DIFESA", colore = Color(0.42, 0.85, 0.55),
		motto = "Venite voi",
		fa = "Si piazzano al riparo sulla vostra strada, con trappole e guardia, e aspettano che passiate.",
		contro = "Fumogeni e fianchi: mai dritti verso di loro.",
		carattere = {mestiere = true, difende = 0.45, minaccia = 0.05, esita = 0.08}},
	{id = "spetsnaz", nome = "SPETSNAZ", paese = "Russia", stile = "ASSALTO", colore = Color(1.0, 0.45, 0.30),
		motto = "Addosso, subito",
		fa = "Corrono dritti al contatto: granate, molotov e coltello. Delle coperture non gli importa.",
		contro = "Di guardia e al riparo prima che arrivino.",
		carattere = {mestiere = true, addosso = true, granate = 2, concentra = 0.6, gruppo = 0.04, senza = ["_casse", "_camera"]}},
	{id = "sas", nome = "SAS", paese = "Regno Unito", stile = "TENAGLIA", colore = Color(0.93, 0.80, 0.42),
		motto = "Guardate davanti, bravi",
		fa = "Si dividono: tre vi tengono occupati, due girano larghi fuori vista e colpiscono di fianco.",
		contro = "Qualcuno guardi sempre le spalle.",
		carattere = {mestiere = true, fianco = 2, largo = 1, gruppo = 0.04, concentra = 0.6, granate = 2, carte = 1}},
	{id = "delta", nome = "DELTA FORCE", paese = "Stati Uniti", stile = "MANOVRA", colore = Color(0.80, 0.56, 1.0),
		motto = "Uno per uno, tutti addosso",
		fa = "Tengono i posti buoni finche non vi vedono, poi scattano insieme sullo stesso bersaglio.",
		contro = "Mai uno da solo allo scoperto: muore quello.",
		carattere = {mestiere = true, difende = 0.42, scatta = true, concentra = 0.6, granate = 2, carte = 2}},
]
const SERIE := "spetsnaz"


static func voce(id: String) -> Dictionary:
	for v in ELENCO: if v.id == id: return v
	return {}


static func livello(id: String) -> int: return ELENCO.find(voce(id)) + 1


## L'ultimo avversario scelto.
static func scelto() -> String:
	var c := ConfigFile.new(); c.load(Libreria.file); var id := str(c.get_value("squadra", "avversario", SERIE))
	return SERIE if voce(id).is_empty() else id


static func scegli(id: String) -> void:
	if voce(id).is_empty(): return
	var c := ConfigFile.new(); c.load(Libreria.file); c.set_value("squadra", "avversario", id); c.save(Libreria.file)   # carica-modifica-salva: il file e di tutti


## Le carte in piu della squadra t, a partita appena creata.
static func equipaggia(b: BattagliaCarte, t: int, id: String) -> void:
	for k in voce(id).carattere.get("carte", 0): for u: UnitaCarte in b.living(t): b._pesca(u)
