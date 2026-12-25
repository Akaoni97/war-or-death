class_name Bestiario
## Cosa sanno fare i morti oltre a mordere (Luca, 25/12/2026: "un bel po' di varieta di zombie"). Vita, passo e morso stanno in Zombie.TIPI.
## I numeri sono tutti qui, le regole in battaglia_orda.gd.

const LAMPI: Array[Zombie.Tipo] = [Zombie.Tipo.CORRIDORE, Zombie.Tipo.CANE]   # passano da una finestra senza fermarsi

# --- cani: arrivano in coppia
const MUTA := 2
# --- striscianti: un vagante abbattuto ogni tanto si spezza e continua
const SPEZZA := 20             # su cento
# --- bestione: al posto del morso, un pugno
const SPINTA := 1              # caselle. Se dietro c'e qualcosa, si rompe un osso
# --- vomitatore
const VOMITO := 4              # caselle di gittata
const VOMITO_DANNO := 1        # subito. Scioglie anche una protezione
const ACIDO := 2               # round che resta a terra
const ACIDO_DANNO := 1         # a chi ci entra o ci comincia il turno. Ai morti non fa niente
const VOMITO_PAUSA := 2        # un turno si e uno no
# --- gonfio: scoppia quando cade, o quando arriva addosso a qualcuno
const SCOPPIO := 2             # danno a tutti nelle caselle attorno, morti compresi
const SCOPPIO_ALLARME := 2
# --- corazzato
const SCUDO := 1               # danno in meno da davanti, mai sotto 1. Il coltello lo aggira
# --- macellaio
const GANCIO := [2, 5]         # caselle, in vista e senza muri o vetri in mezzo
const GANCIO_DANNO := 1
const GANCIO_PAUSA := 2
# --- vedova
const RIALZA := 6              # fin dove arriva, in caselle
const RIALZA_QUANTI := 2
const RIALZA_VITA := 2         # con quanta vita tornano
const RIALZA_PAUSA := 3
# --- carrellista: un turno prende la mira, quello dopo parte
const RINCORSA := 8            # caselle di corsa, al massimo
const RINCORSA_MINIMA := 2     # piu vicino di cosi non ha lo spazio per partire
const TRAVOLTO := 2            # danno a chi sta in mezzo, vivo o morto. Vola di lato; se non c'e posto si rompe una gamba
const STORDITO_MIRA := -15     # dopo lo schianto perde un turno, e chi gli spara ha 15 in piu
# --- finto morto
const FINTO_VITA := 2          # con quanta vita si alza
const FINTO_PRESA := 1         # danno a chi lo fruga, piu il morso alle gambe e il turno finito
const FINTO_TASCHE := {colpi = 4, benda = 1, disinfettante = 0, stecca = 0}   # addosso a chi lo scopre prima col coltello: la roba di chi c'e cascato
# --- bruciato
const CONSUMA := 1             # vita che perde a ogni suo turno
const SCIA := 2                # turni di squadra che brucia dove passa: tutto il vostro prossimo turno
const BRUCIATO_A_TERRA := 4    # lo stesso, dove cade
# --- ospite: ucciso, torna subito in piedi senza testa. Bruciato no
const OSPITE_VITA := 2         # con quanta vita
const FRUSTA := 2              # caselle, senza muri o vetri in mezzo. Al posto del morso
const FRUSTA_DANNO := 1        # e apre un taglio: sanguina, ma non infetta
const OSPITE_DICE := "senza testa, ma frusta a 2 caselle: tenetevi lontani, ha poca vita"
# --- cieco: gli serve un rumore. Quello di chi non sta fermo, e gli spari come tutti
const CIECO_PASSI := 5         # caselle: fin dove sente uno che cammina, anche una volta sola. Con gli stivali buoni no
const CIECO_TENTONI := 3       # senza rumori gira a caso, fin qui da qualcuno
# --- sporoso: la nube che lascia, 3x3. Il fuoco la mangia
const SPORE := 2               # round che resta in aria
const SPORE_MIRA := 20         # punti in meno a chi spara da li dentro
const SENTE_TOSSE := 6         # chi ci finisce il turno tossisce: fin dove lo sentono
const TOSSE_ALLARME := 1
# --- boss: uno prima, uno dopo, in ordine a caso
const BOSS: Array[Zombie.Tipo] = [Zombie.Tipo.MACELLAIO, Zombie.Tipo.VEDOVA]
const BOSS_ROUND: Array[int] = [6, 12]
const BOSS_TASCHE := {colpi = 3, benda = 1, disinfettante = 1, stecca = 0}   # piu un'arma, sempre
## Nell'orda, su cento: corridori che sono cani, vaganti che sono altro (uno di questi, a caso).
const ORDA_CANI := 50
const ORDA_ALTRI := 45
const ORDA_CHI: Array[Zombie.Tipo] = [Zombie.Tipo.GONFIO, Zombie.Tipo.CORAZZATO, Zombie.Tipo.VOMITATORE, Zombie.Tipo.BESTIONE]
