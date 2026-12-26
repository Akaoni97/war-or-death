class_name Difendi
## DIFENDI O MUORI (Nicholas, 26/12/2026): tower defense all'Avamposto.
## Dieci orde, un generatore da tenere vivo, preparazione tra un'orda e l'altra:
## rottami per le difese di legno e ferro, energia per quelle elettriche.
## Tutti i numeri sono qui; le regole in battaglia_difendi.gd.

enum Difesa { BARRICATA, SACCHI, FILO, MINA, TORRETTA, FARO, RECINZIONE, RIPETITORE }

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
const ELETTRICHE := [Difesa.TORRETTA, Difesa.FARO, Difesa.RECINZIONE]   # senza corrente stanno ferme
const FILO_DANNO := 1              # una volta a turno per morto; ogni morto che ci passa lo consuma
const MINA_DANNO := 4
const MINA_RAGGIO := 1             # esplode 3x3
const RECINZIONE_DANNO := 2
const RECINZIONE_ENERGIA := 2      # a scarica
const FARO_RAGGIO := 5             # rivela i morti e li fa sparare per primi alle torrette
const TORRETTA_COLPI := 24        # resta tra le orde finche ha colpi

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
}

static func voce(q: int) -> Dictionary: return DIFESE[q]
static func premio_orda(n: int) -> int: return ROTTAMI_ORDA + ROTTAMI_ORDA_BONUS * n
