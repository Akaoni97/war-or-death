class_name Zombie
## SOPRAVVIVENZA ZOMBIE (idea e scelte di Luca, 24/12/2026). Tutti i numeri della modalita stanno qui; le regole in battaglia_zombie.gd.
## I mestieri dei morti (acido, gancio, scoppio...) in bestiario.gd e battaglia_orda.gd.
## In DeathMatch vince chi vede prima. Qui campa chi fa meno rumore e sa quando smettere di sparare.

## I primi tre sono della v0.67, gli altri della v0.71, dal Carrellista della v0.94, dall'Ospite della v0.96 (mosse e numeri in Bestiario). I nuovi si aggiungono in fondo.
enum Tipo { VAGANTE, CORRIDORE, URLATORE, CANE, STRISCIANTE, BESTIONE, VOMITATORE, GONFIO, CORAZZATO, MACELLAIO, VEDOVA, CARRELLISTA, FINTO, BRUCIATO, OSPITE, CIECO, SPOROSO, COLOSSO, BOZZO, MOZZATO }
## passo: caselle per azione. morso: danno. baccano: camminando si fa sentire. mira: punti in meno a chi gli spara (sotto zero: in piu, e grosso). boss: uno alla volta.
const TIPI := {
	Tipo.VAGANTE: {nome = "Vagante", vita = 3, passo = 2, morso = 2, baccano = false, dice = "lento, ma arriva in branco"},
	Tipo.CORRIDORE: {nome = "Corridore", vita = 2, passo = 4, morso = 1, baccano = true, dice = "veloce, cade con un colpo"},
	Tipo.URLATORE: {nome = "Urlatore", vita = 2, passo = 3, morso = 0, baccano = false, dice = "non morde: se ti vede, chiama tutti gli altri"},
	Tipo.CANE: {nome = "Cane", vita = 1, passo = 5, morso = 1, baccano = true, mira = 15, dice = "velocissimo e basso, difficile da centrare. Azzanna le gambe"},
	Tipo.STRISCIANTE: {nome = "Strisciante", vita = 1, passo = 1, morso = 1, baccano = false, mira = 10, dice = "la metà che non ha capito di essere morta. Morde le gambe"},
	Tipo.BESTIONE: {nome = "Bestione", vita = 4, passo = 1, morso = 3, baccano = true, mira = -10, dice = "lento e grosso: ti scaraventa via, e contro un muro rompe le ossa"},
	Tipo.VOMITATORE: {nome = "Vomitatore", vita = 3, passo = 2, morso = 1, baccano = false, dice = "vomita acido fin dove ti vede: scioglie le protezioni e resta a terra"},
	Tipo.GONFIO: {nome = "Gonfio", vita = 2, passo = 2, morso = 0, baccano = false, mira = -10, dice = "scoppia: abbattilo da lontano, meglio se in mezzo agli altri"},
	Tipo.CORAZZATO: {nome = "Corazzato", vita = 3, passo = 2, morso = 2, baccano = true, dice = "davanti lo scudo para 1 danno: prendilo di fianco o col coltello"},
	Tipo.MACELLAIO: {nome = "Macellaio", vita = 6, passo = 2, morso = 3, baccano = true, boss = true, dice = "ti aggancia da lontano e ti tira a sé. Poi mannaia"},
	Tipo.VEDOVA: {nome = "Vedova", vita = 6, passo = 2, morso = 2, baccano = false, boss = true, dice = "rialza i cadaveri che nessuno ha frugato"},
	Tipo.CARRELLISTA: {nome = "Carrellista", vita = 3, passo = 3, morso = 1, baccano = true, dice = "se ti ha in linea prende la rincorsa e al turno dopo ti travolge: spostati di lato. Se sbatte resta stordito"},
	Tipo.FINTO: {nome = "Finto morto", vita = 3, passo = 2, morso = 2, baccano = false, dice = "cade e fa finta: chi lo fruga ci rimette le gambe. Prima una coltellata"},   # finche non si scopre si vede un Vagante (UnitaZombie.aspetto): stessi numeri
	Tipo.BRUCIATO: {nome = "Bruciato", vita = 5, passo = 3, morso = 1, baccano = true, dice = "lascia fuoco dove passa e addosso a chi morde. Perde 1 vita a turno: a volte conviene scappare"},
	Tipo.OSPITE: {nome = "Ospite", vita = 3, passo = 2, morso = 2, baccano = false, dice = "ha qualcosa nel collo: se lo uccidi, esce. Fallo da lontano, o col fuoco"},
	Tipo.CIECO: {nome = "Cieco", vita = 4, passo = 3, morso = 4, baccano = false, dice = "non ti vede, ti sente: chi sta fermo e zitto non viene morso. Usa il coltello"},
	Tipo.SPOROSO: {nome = "Sporoso", vita = 2, passo = 2, morso = 1, baccano = false, dice = "quando cade lascia una nube che fa tossire: abbattilo da lontano, o col fuoco"},
	# il boss della campagna e quello che gli cresce addosso: numeri in Colosso
	Tipo.COLOSSO: {nome = "Colosso", vita = 16, passo = 1, morso = 0, baccano = true, mira = -30, boss = true, dice = "tre mutanti gli crescono addosso e ogni due turni ve li tira: fate scoppiare i bozzi, o puntate a lui"},
	Tipo.BOZZO: {nome = "Bozzo", vita = 1, passo = 0, morso = 0, baccano = false, mira = 5, dice = "cresce addosso al Colosso: se lo fate scoppiare non ve lo tira"},
	Tipo.MOZZATO: {nome = "Mozzato", vita = 2, passo = 1, morso = 1, baccano = false, mira = 5, dice = "nato senza gambe: striscia e morde basso"}}

# --- la notte
const ROUND_USCITA := 15       # round da resistere; poi si apre l'uscita
const USCITA_LARGA := 3        # caselle
const USCITA_PASSI := [10, 15]   # quanto e lontana dal soldato piu vicino, se la mappa lo permette
const ALL_INIZIO := 4          # zombie gia in giro
const ARRIVI := [0, 1, 1, 1, 0, 1, 1, 1, 0, 1, 1, 1, 1, 1, 2, 2]   # quanti ne entrano a ogni round; dopo, sempre l'ultimo numero
const MASSIMI := 16            # in piedi insieme
const FIUTO := 50              # su cento: chi entra va dritto dove sta un soldato, invece che a curiosare
const ALLARME := 10            # rumore che chiama l'orda (nel DeathMatch: Allarme.SOGLIA)
const ORDA := [5, 2]           # allarme pieno: vaganti e corridori che entrano insieme, diretti dove c'e stato rumore
const LONTANI := 6             # a quante caselle dai soldati possono comparire, fuori dalla loro vista
const LONTANI_VISTI := 10      # se tengono d'occhio tutti i bordi, entrano lo stesso ma da piu lontano
## Quanti su cento sono, all'inizio e all'uscita. Sotto zero: arrivano piu tardi. Quello che manca a cento sono vaganti.
const QUANTI := {
	Tipo.CORRIDORE: [10, 16], Tipo.URLATORE: [8, 9], Tipo.CANE: [10, 14], Tipo.GONFIO: [6, 11],
	Tipo.VOMITATORE: [5, 12], Tipo.CORAZZATO: [2, 10], Tipo.BESTIONE: [2, 10]}

# --- rumore: fin dove attira i morti, in caselle
const SENTE_SPARO := 9
const SENTE_SCOPPIO := 14
const SENTE_PASSI := 5         # chi si muove due volte nello stesso turno
const SENTE_URLO := 12
const URLO_ALLARME := 3        # quanto riempie la barra

# --- roba
const COLPI := 5               # a testa, all'inizio
const COLPI_TROVATI := 2
const COLPI_PASSATI := 2       # al compagno accanto, con un'azione
const SANGUE := 99             # un morso non smette mai di sanguinare da solo
const RIALZA := 2              # turni della squadra prima che un caduto si rialzi dalla parte sbagliata

enum Roba { NIENTE, COLPI, BENDA, CURA, CARTA, STECCA, VESTITO, ARMA }
## Il posto dice cosa c'e (Luca, 25/12/2026). Pesi: niente, colpi, benda, cura (un kit medico), carta, stecca, equipaggiamento, arma (Arsenale; con Bottino solo ferri).
## Farmacia, cassa militare, cibo e veicoli hanno regole loro in Bottino: qui i pesi servono solo a BattagliaZombie.
## I posti col simbolo del bottino misto hanno tutti gli stessi pesi: stesso simbolo, stessa roba.
const MISTO := [14, 30, 13, 0, 12, 5, 16, 10]
const POSTI := {
	farmacia = {nome = "FARMACI", pesi = [0, 0, 55, 20, 0, 25, 0, 0]},
	militare = {nome = "CASSA MILITARE", pesi = [0, 0, 0, 0, 0, 0, 0, 100]},
	cassa = {nome = "CASSA DI LEGNO", pesi = MISTO},
	ufficio = {nome = "SCRIVANIA", pesi = MISTO},
	registratore = {nome = "CASSA DEL NEGOZIO", pesi = MISTO},
	scaffale = {nome = "SCAFFALE", pesi = MISTO},
	cibo = {nome = "CIBO", pesi = [40, 0, 54, 0, 0, 3, 3, 0]},
	veicolo = {nome = "VEICOLO", pesi = [8, 34, 8, 0, 8, 8, 12, 22]},
	carrelli = {nome = "CARRELLI", pesi = MISTO},
	rifornimento = {nome = "RIFORNIMENTI", pesi = [0, 50, 50, 0, 0, 0, 0, 0]},   # la cassa delle orde: cosa c'e lo decide Ondate
	corpo = {nome = "CADAVERE", pesi = [46, 32, 12, 0, 0, 2, 8, 0]}}
## Carte che contro i morti non servono: qui non si trovano.
const CARTE_VIA: Array[int] = [Carte.Id.PERFORANTE, Carte.Id.KIT]

## Dove si fruga, mappa per mappa. Gli scaffali e i farmaci stanno sul bordo della casella: si fruga stando li. Le casse militari le sparge BattagliaBottino.
const DOVE := {"Supermercato": {
	Vector2i(5, 0): "ufficio", Vector2i(7, 0): "ufficio", Vector2i(18, 17): "cibo", Vector2i(16, 17): "cibo",
	Vector2i(5, 6): "registratore", Vector2i(5, 11): "registratore", Vector2i(18, 11): "cibo", Vector2i(18, 6): "cibo",
	Vector2i(1, 4): "veicolo", Vector2i(1, 14): "veicolo", Vector2i(22, 13): "veicolo", Vector2i(22, 3): "veicolo",
	Vector2i(2, 12): "carrelli", Vector2i(2, 6): "carrelli",
	Vector2i(9, 5): "farmacia", Vector2i(10, 6): "farmacia", Vector2i(14, 12): "farmacia", Vector2i(13, 11): "farmacia",
	Vector2i(8, 7): "cibo", Vector2i(15, 13): "cibo", Vector2i(15, 2): "cibo",   # i banchi della frutta
	Vector2i(9, 9): "scaffale", Vector2i(9, 12): "scaffale", Vector2i(9, 14): "scaffale", Vector2i(11, 8): "scaffale",
	Vector2i(14, 8): "scaffale", Vector2i(14, 5): "scaffale", Vector2i(14, 3): "scaffale", Vector2i(12, 9): "scaffale"},
	# Presidio (26/12/2026): sulla collina poco e da mangiare; i farmaci a destra, ferri e taniche a sinistra
	"Presidio": {
	Vector2i(10, 3): "cibo", Vector2i(12, 3): "scaffale", Vector2i(13, 5): "ufficio", Vector2i(16, 5): "cibo",
	Vector2i(4, 2): "scaffale", Vector2i(3, 2): "scaffale", Vector2i(4, 9): "veicolo", Vector2i(1, 9): "veicolo", Vector2i(3, 13): "veicolo",
	Vector2i(18, 12): "veicolo", Vector2i(24, 13): "veicolo", Vector2i(24, 2): "veicolo", Vector2i(8, 18): "scaffale", Vector2i(9, 15): "cibo",
	Vector2i(20, 17): "farmacia", Vector2i(20, 18): "farmacia", Vector2i(24, 16): "farmacia", Vector2i(24, 17): "farmacia",
	Vector2i(22, 17): "scaffale", Vector2i(22, 16): "cibo", Vector2i(23, 18): "registratore"},
	# la campagna: in casa medicine in bagno, da mangiare in cucina, ferri in garage
	"Casa": {
	Vector2i(10, 3): "farmacia", Vector2i(12, 3): "farmacia", Vector2i(13, 3): "cibo", Vector2i(13, 6): "cibo", Vector2i(17, 6): "cibo", Vector2i(9, 3): "scaffale", Vector2i(6, 6): "scaffale", Vector2i(9, 7): "ufficio",
	Vector2i(13, 11): "scaffale", Vector2i(17, 7): "veicolo", Vector2i(1, 1): "scaffale", Vector2i(20, 11): "veicolo", Vector2i(9, 15): "veicolo"},
	# sulla strada: le macchine, il bar, la ferramenta, la lavanderia, l'ambulanza
	"Strada": {
	Vector2i(6, 8): "veicolo", Vector2i(8, 5): "veicolo", Vector2i(10, 10): "veicolo", Vector2i(13, 7): "veicolo", Vector2i(19, 5): "veicolo", Vector2i(23, 7): "veicolo",
	Vector2i(17, 9): "farmacia", Vector2i(19, 8): "farmacia", Vector2i(5, 1): "registratore", Vector2i(6, 1): "cibo", Vector2i(4, 0): "cibo", Vector2i(12, 15): "cibo",
	Vector2i(16, 0): "scaffale", Vector2i(18, 0): "scaffale", Vector2i(14, 0): "scaffale", Vector2i(17, 2): "registratore", Vector2i(14, 15): "scaffale", Vector2i(17, 15): "scaffale", Vector2i(26, 0): "carrelli"}}


static func arrivi(giro: int) -> int: return ARRIVI[clampi(giro - 1, 0, ARRIVI.size() - 1)]


## Che zombie entra a questo round. Piu tardi e, piu sono brutti.
static func quale(giro: int, dado: int) -> Tipo:
	var q := clampf(float(giro - 1) / ROUND_USCITA, 0.0, 1.0); var fin_qui := 0.0
	for t: Tipo in QUANTI:
		fin_qui += maxf(0.0, lerpf(QUANTI[t][0], QUANTI[t][1], q))
		if dado <= fin_qui: return t
	return Tipo.VAGANTE


static func pesca(tipo: String, dado: int) -> Roba:
	var p: Array = POSTI[tipo].pesi
	for i in p.size():
		dado -= p[i]
		if dado <= 0: return i as Roba
	return Roba.NIENTE
