class_name Mana
## IL MANA DI SQUADRA nella Sopravvivenza zombie (Luca, 25/12/2026, sul modello di Demeo): una barra sola per tutti e cinque.
## Parte vuota, sale a ogni round e scartando carte. Ogni ruolo ha un potere: costa mana, 1 azione e una delle sue cariche.
## Le cariche si trovano nei rifornimenti, nelle casse militari e, di rado, frugando: cariche = quante all'inizio, massimo = quante ne porta. Regole in battaglia_mana.gd.

const INIZIO := 0
const A_ROUND := 3
const MASSIMO := 12
const SCARTO := 2              # per ogni carta buttata. Buttare non costa azioni
const NEI_RIFORNIMENTI := 1    # cariche nella cassa della pausa, a ognuno, se ci stanno
const NELLE_MILITARI := 1      # oltre all'arma: a chi apre, o a chi ne ha meno
const TROVA := 10              # su cento cose trovate frugando, quante sono una carica

enum Potere { GRANATA, LANCIA, TORRETTA, CANE, CURA, SPALLATA, TRAPASSO, SPARISCI, ORDINE, RICHIAMO, C4 }
const ELENCO := {
	Potere.GRANATA: {nome = "Granata", corto = "GRANATA", mana = 6, cariche = 2, massimo = 3, dice = "2 danni in 3x3, anche ai tuoi"},
	Potere.LANCIA: {nome = "Lanciagranate", corto = "GRANATA", mana = 4, cariche = 3, massimo = 5, dice = "2 danni in 3x3, da lontano. Anche ai tuoi"},
	Potere.TORRETTA: {nome = "Torretta", corto = "TORRETTA", mana = 6, cariche = 2, massimo = 3, dice = "accanto a te: spara da sola finché ha colpi"},
	Potere.CANE: {nome = "Cane robot", corto = "CANE", mana = 8, cariche = 1, massimo = 2, dice = "accanto a te: a fine turno corre dal morto più vicino e morde"},
	Potere.CURA: {nome = "Cura di gruppo", corto = "CURA", mana = 5, cariche = 3, massimo = 5, dice = "+2 vita a te e ai compagni entro 2 caselle"},
	Potere.SPALLATA: {nome = "Spallata", corto = "SPALLATA", mana = 4, cariche = 3, massimo = 4, dice = "scaraventa di 2 caselle i morti che ha davanti, e li stordisce"},
	Potere.TRAPASSO: {nome = "Perforante", corto = "PERFORA", mana = 4, cariche = 5, massimo = 7, dice = "3 danni a tutti i morti in fila: non sbaglia"},
	Potere.SPARISCI: {nome = "Sparisci", corto = "SPARISCI", mana = 4, cariche = 3, massimo = 4, dice = "i morti non la vedono e non la mordono per 2 round, se non attacca"},
	Potere.ORDINE: {nome = "Ordine", corto = "ORDINE", mana = 4, cariche = 3, massimo = 4, dice = "un compagno entro 5 caselle ha un'azione in più e può sparare di nuovo"},
	Potere.RICHIAMO: {nome = "Radiosveglia", corto = "SVEGLIA", mana = 3, cariche = 3, massimo = 4, dice = "lanciala: per 2 turni i morti vanno da lei"},
	Potere.C4: {nome = "Un'altra carica", corto = "+1 C4", mana = 6, cariche = 2, massimo = 3, dice = "prepara un'altra carica di C4, da attaccare a un muro"}}
const DI_CHI := {
	Unit.Role.ASSAULT: Potere.GRANATA, Unit.Role.GRENADIER: Potere.LANCIA, Unit.Role.ENGINEER: Potere.TORRETTA, Unit.Role.HANDLER: Potere.CANE,
	Unit.Role.MEDIC: Potere.CURA, Unit.Role.HEAVY: Potere.SPALLATA, Unit.Role.SNIPER: Potere.TRAPASSO, Unit.Role.SHADOW: Potere.SPARISCI,
	Unit.Role.COMMANDER: Potere.ORDINE, Unit.Role.SCOUT: Potere.RICHIAMO, Unit.Role.BREACHER: Potere.C4}
const SUBITO: Array[int] = [Potere.CURA, Potere.SPARISCI, Potere.C4]   # non serve scegliere una casella

const LANCIA_GITTATA := Lanciagranate.GITTATA   # a mano si arriva a Carte.LANCIO
const CURA_VITA := 2
const CURA_ENTRO := 2
const SPALLATA_LANCIO := 2     # caselle
const SPALLATA_DANNO := 1
const SPALLATA_URTO := 2       # in piu, se sbatte contro qualcosa
const TRAPASSO_DANNO := 3
const TRAPASSO_GITTATA := 10
const SPARITA := 2             # round
const ORDINE_ENTRO := 5

# --- il cane robot
const CANE_VITA := 4
const CANE_PASSO := 5
const CANE_MORSO := 2
const CANE_ROUND := 5          # quanti morsi dura la batteria


static func di(ruolo: int) -> int: return DI_CHI.get(ruolo, -1)
