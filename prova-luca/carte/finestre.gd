class_name Finestre
## Le finestre (idea di Luca, 24/12/2026): nate nella SOPRAVVIVENZA ZOMBIE, dalla v0.92 in tutte le modalita. Qui i numeri; dove stanno lo dice la mappa, le regole sono in BattagliaZombie e BattagliaVetri.
## Una finestra copre come un muretto e ci si vede attraverso. Per passarci va rotta: restano le schegge, e chi scavalca lo stesso si taglia le braccia.
## Rotta e aperta anche per i morti: da li entrano, e da li mordono chi ci sta attaccato. Una barricata la chiude.

enum Stato { INTERA, CREPATA, SCHEGGE, PULITA }

const TAGLIO := 75             # su cento: chi scavalca sulle schegge senza guanti si taglia le braccia
const ALLARME := 1             # quanto riempie la barra rompere un vetro col calcio del fucile
const SENTE := 7               # caselle: un vetro che si rompe si sente, chiunque sia stato
const PESO := [2, 1, 1, 0]     # quanto pesa ai morti passare di li, per stato, contro un passo normale


static func aperta(s: int) -> bool: return s >= Stato.SCHEGGE
