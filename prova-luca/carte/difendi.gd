class_name Difendi
## DIFENDI O MUORI (Nicholas, 26/12/2026): tower defense all'Avamposto.
## Dieci orde, un generatore da tenere vivo, preparazione tra un'orda e l'altra:
## rottami per le difese di legno e ferro, energia per quelle elettriche.
## Tutti i numeri sono qui; le regole in battaglia_difendi.gd.

enum Difesa { BARRICATA, SACCHI, FILO, MINA, TORRETTA, FARO, RECINZIONE, RIPETITORE,
	SIRENA, CHIODI, FOSSA, CAVALLO, RICCIO, CANCELLO, LANCIAFIAMME, MORTAIO, BARILE, CARICA, TORRE, MUNIZIONI, BANCO }

const ORDE := Ondate.QUANTE
const ROTTAMI_INIZIO := 60
const ENERGIA_MASSIMA := 30
const ENERGIA_INIZIO := 30
const GENERATORE_VITA := 30
const GENERATORE_DANNO := 1        # per morto addosso al generatore, a turno dei morti
const GENERATORE_MASSIMO := 3      # piu di cosi in un turno non gliene tolgono
const ROTTAMI_ORDA := 25           # orda respinta: base piu bonus per numero
const ROTTAMI_ORDA_BONUS := 5
const ROTTAMI_MORTO := 2           # ogni morto abbattuto lascia rottami
const ENERGIA_ORDA := 12           # ricarica tra un'orda e l'altra, generatore vivo
const ELETTRICHE := [Difesa.TORRETTA, Difesa.FARO, Difesa.RECINZIONE, Difesa.SIRENA, Difesa.LANCIAFIAMME]   # senza corrente stanno ferme
const FILO_DANNO := 1              # una volta a turno per morto; ogni morto che ci passa lo consuma
const MINA_DANNO := 4
const MINA_RAGGIO := 1             # esplode 3x3
const RECINZIONE_DANNO := 2
const RECINZIONE_ENERGIA := 2      # a scarica, una volta a turno per morto
const FARO_RAGGIO := 5             # rivela i morti e li fa sparare per primi alle torrette
const TORRETTA_COLPI := 24        # resta tra le orde finche ha colpi
## Le tredici del 26/12/2026 (docs/proposta-regole-difese.md, ok di Nicholas). Numeri in prova: SOSPESI 48.
const CHIODI_DANNO := 1
const FOSSA_DANNO := 3             # e perde il resto del turno
const CAVALLO_DANNO := 1           # a chi lo prende a manate
const SIRENA_TURNI := 2            # turni dei morti
const BARILE_DANNO := 3
const BARILE_RAGGIO := 2
const CARICA_DANNO := 5
const CARICA_RAGGIO := 1
const TORRE_CROLLO := 2            # a chi ci sta sopra
const MUNIZIONI_COLPI := 3         # una volta a notte per soldato
const BANCO_RAGGIO := 6
const FIAMMA_DANNO := 2
const FIAMMA_LUNGA := 3            # caselle in fila
const FIAMMATE := 6
const MORTAIO_DANNO := 3
const MORTAIO_RAGGIO := 1
const MORTAIO_DA := 4
const MORTAIO_A := 12
const BOMBE := 6

const TERRA := [Difesa.FILO, Difesa.MINA, Difesa.CHIODI, Difesa.FOSSA, Difesa.CARICA]   # ci si passa sopra, e non si prendono a manate
const COMANDI := [Difesa.SIRENA, Difesa.CANCELLO, Difesa.MORTAIO, Difesa.CARICA, Difesa.TORRE, Difesa.MUNIZIONI]   # le usa un soldato, 1 azione
const DA_LONTANO := [Difesa.SIRENA, Difesa.CARICA]     # da qualsiasi casella. Le altre da accanto
const SCORTE := {Difesa.TORRETTA: TORRETTA_COLPI, Difesa.LANCIAFIAMME: FIAMMATE, Difesa.MORTAIO: BOMBE}   # non si ricaricano mai

## nome, rottami, energia, vita: le manate dei morti (Assedio). Filo: quanti morti ferisce prima di rompersi. Mina 0: scoppia e basta
const DIFESE := {
	Difesa.BARRICATA: {nome = "Barricata", rottami = 10, energia = 0, vita = 6, dice = "chiude un passaggio, i morti devono buttarla giù"},
	Difesa.SACCHI: {nome = "Sacchi di sabbia", rottami = 8, energia = 0, vita = 8, dice = "copertura bassa per chi ci sta dietro"},
	Difesa.FILO: {nome = "Filo spinato", rottami = 12, energia = 0, vita = 4, dice = "chi ci entra si ferisce e perde un'azione"},
	Difesa.MINA: {nome = "Mina", rottami = 15, energia = 0, vita = 0, dice = "esplode 3x3 sul primo morto che si avvicina"},
	Difesa.TORRETTA: {nome = "Torretta sentinella", rottami = 30, energia = 10, vita = 8, dice = "spara da sola, resta tra le orde finché ha colpi"},
	Difesa.FARO: {nome = "Faro", rottami = 15, energia = 5, vita = 4, dice = "rivela i morti intorno e guida le torrette"},
	Difesa.RECINZIONE: {nome = "Recinzione elettrica", rottami = 20, energia = 8, vita = 6, dice = "scarica chi la tocca, finché le arriva corrente"},
	Difesa.RIPETITORE: {nome = "Ripetitore", rottami = 10, energia = 0, vita = 5, dice = "porta la corrente del generatore a %d caselle" % ReteCorrente.PORTATA},
	Difesa.SIRENA: {nome = "Sirena", rottami = 12, energia = 4, vita = 4, massimo = 1, dice = "una volta a notte, da lontano: per %d turni chi vi dà la caccia va da lei. I grossi no" % SIRENA_TURNI},
	Difesa.CHIODI: {nome = "Chiodi", rottami = 6, energia = 0, vita = 3, dice = "%d danno a chi ci passa. Dopo tre morti sono da buttare" % CHIODI_DANNO},
	Difesa.FOSSA: {nome = "Fossa coi pali", rottami = 22, energia = 0, vita = 3, dice = "%d danni a chi ci cade, e per quel turno non si muove più. Si riempie dopo tre morti. Solo sulla terra" % FOSSA_DANNO},
	Difesa.CAVALLO: {nome = "Cavallo di Frisia", rottami = 14, energia = 0, vita = 6, dice = "chiude il passaggio, e chi lo prende a manate si fa %d danno" % CAVALLO_DANNO},
	Difesa.RICCIO: {nome = "Riccio anticarro", rottami = 16, energia = 0, vita = 10, dice = "lo buttano giù solo i grossi: gli altri devono girarci intorno"},
	Difesa.CANCELLO: {nome = "Cancello rinforzato", rottami = 18, energia = 0, vita = 8, dice = "da accanto si apre e si chiude, 1 azione. Aperto, passa chiunque"},
	Difesa.LANCIAFIAMME: {nome = "Lanciafiamme", rottami = 35, energia = 10, vita = 8, massimo = 2, dice = "da solo, a ogni turno: %d danni a tutti i morti su %d caselle in fila, e resta il fuoco. %d fiammate" % [FIAMMA_DANNO, FIAMMA_LUNGA, FIAMMATE]},
	Difesa.MORTAIO: {nome = "Mortaio", rottami = 40, energia = 0, vita = 5, massimo = 1, dice = "da accanto si sceglie dove, da %d a %d caselle: al turno dopo %d danni in 3x3, anche ai vostri. %d bombe" % [MORTAIO_DA, MORTAIO_A, MORTAIO_DANNO, BOMBE]},
	Difesa.BARILE: {nome = "Barile esplosivo", rottami = 20, energia = 0, vita = 2, dice = "scoppia se gli sparate o se lo rompono: %d danni a %d caselle tutto attorno, anche ai vostri e alle difese" % [BARILE_DANNO, BARILE_RAGGIO]},
	Difesa.CARICA: {nome = "Carica a distanza", rottami = 25, energia = 0, vita = 0, massimo = 2, dice = "la fate saltare voi, da lontano: %d danni in 3x3, anche ai vostri e alle difese" % CARICA_DANNO},
	Difesa.TORRE: {nome = "Torre di guardia", rottami = 35, energia = 0, vita = 10, massimo = 2, dice = "ci sale un soldato: spara più lontano e non lo possono mordere. Se crolla, %d danni" % TORRE_CROLLO},
	Difesa.MUNIZIONI: {nome = "Cassa munizioni", rottami = 20, energia = 0, vita = 4, massimo = 2, dice = "da accanto, una volta a notte per soldato: %d colpi per l'arma lunga" % MUNIZIONI_COLPI},
	Difesa.BANCO: {nome = "Banco riparazioni", rottami = 25, energia = 0, vita = 5, massimo = 1, dice = "all'alba rimette a nuovo le difese entro %d caselle" % BANCO_RAGGIO},
}

static func voce(q: int) -> Dictionary: return DIFESE[q]
static func premio_orda(n: int) -> int: return ROTTAMI_ORDA + ROTTAMI_ORDA_BONUS * n
