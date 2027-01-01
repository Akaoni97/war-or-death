class_name Incursione
## INCURSIONE (idea di Luca, 25/12/2026): quattro contro quattro, due stanze crude e una porta chiusa in mezzo. Qui i numeri e le scelte; le regole sono in battaglia_incursione.gd.
## Si gioca al meglio di tre manche: vince la manche chi fa fuori tutta l'altra squadra, poi si riparte da capo cambiando stanza.
## Scelti da Luca: le manche, i tre modi di aprire la porta, pochi ripari e un solo punto di bottino a testa. I numeri qui sotto sono IN PROVA (SOSPESI.md).

const POSTI := 4               # operatori per squadra. Le regole ne contano cinque: il quinto resta in panchina. In tre giocatori si gioca in sei contro sei e in panchina non c'e nessuno
static func posti() -> int: return mini(POSTI, Battle.IN_SQUADRA) if Battle.IN_SQUADRA < 6 else Battle.IN_SQUADRA
const VITTORIE := 2            # manche da vincere
const ROUND := 12              # a tempo scaduto la manche va a chi ha piu vita; alla pari non va a nessuno
const MANO: Array[int] = [Carte.Id.GRANATA, Carte.Id.FUMOGENO]   # ce l'hanno gia tutti: niente carte a caso
const COSTO := 1               # azioni per aprire la porta, piano o a calci
const SCOPPIO := 2             # danno della granata a chi sta dietro la porta che salta: come a chi sta davanti
## Cosa c'e nella cassa: a ogni manche ne esce una, la stessa nelle due stanze.
const BOTTINO: Array[int] = [Carte.Id.GIUBBOTTO, Carte.Id.PIASTRA, Carte.Id.KIT, Carte.Id.MOLOTOV]

const PIANO := "piano"
const CALCIO := "calcio"
const SALTA := "salta"         # con la granata: non e un comando, succede

const PANCHINA := Vector2i(-9, -9)
