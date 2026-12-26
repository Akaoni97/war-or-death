# Incursione

Idea di Luca (25/12/2026). Quattro contro quattro, due stanze crude, una porta chiusa in mezzo. Contro il computer dalla v0.100; anche in due, sullo stesso computer o online, dalla v0.112: due operatori a testa. Online uno contro l'altro dopo, quando regole e numeri convincono.

## Regole
Scelte da Luca:
- **Meglio di tre**: la manche è di chi fa fuori tutta l'altra squadra. Poi si cambia stanza e si riparte con vite e carte intere. Chi vince due manche vince la partita.
- **La porta si apre in tre modi**, da davanti e con 1 azione:

| Modo | Tasto | Cosa succede |
|---|---|---|
| Piano | Z | In silenzio. Se nessun nemico guarda, non lo sanno: per loro resta chiusa finché non la vedono |
| Calcio | X | Lo sentono tutti. Chi sta attaccato dietro ha un'azione in meno nel suo turno |
| Granata | la carta | Se la porta è nello scoppio salta, e ferisce anche chi sta attaccato dietro |

- **Stanze crude**: muri nudi, tre ripari e una cassa per parte.
- **Una granata e un fumogeno a testa**, a ogni manche.

Scelte da Claude, **in prova** (voce 45 di `SOSPESI.md`, numeri in `carte/incursione.gd`):
- Dopo **12 round** la manche va a chi ha più vita. Alla pari è nulla e si rigioca.
- La granata fa **2 danni** anche a chi sta dietro la porta.
- **La cassa** dà la stessa cosa nelle due stanze: Giubbotto, Piastra, Kit o Molotov. Cambia a ogni manche.
- Niente rifornimenti, arma speciale, cassa speciale e carte a caso.
- Prima manche e bella: chi comincia si sorteggia. In mezzo comincia l'altro.
- La squadra da quattro si ricorda a parte da quella da cinque.

Il resto è il DeathMatch: vista, tiro variabile, guardia, armi, fisica.

## Equilibrio
Partite simulate tra computer dello stesso tipo, col tiro variabile:

| | Partite | Vince chi comincia | Vince la stanza di sinistra | Finite a tempo |
|---|---|---|---|---|
| Spetsnaz | 324 | 57% | 50% | 3 |
| SWAT | 143 | 49% | 52% | 17 |

- Con gli Spetsnaz chi apre la porta vince due manche su tre: conviene entrare. Una manche dura 6-8 round.
- Le squadre che difendono restavano ferme anche a porta aperta. Dalla v0.106 tengono il posto finché aspettano, poi avanzano. Con i colpi contati, manche finite a tempo:

| | Prima | v0.106 |
|---|---|---|
| GIS | 62% ±11 (80) | 18% ±8 (94) |
| Delta | 70% ±10 (74) | 8% ±5 (93) |

## Dove sta
- Numeri `carte/incursione.gd`, regole `carte/battaglia_incursione.gd`, computer `carte/cpu_incursione.gd`.
- Pianta `mappe/mappa_incursione.gd`: girata di 180 gradi è uguale, e `tests/prova_incursione.gd` lo controlla. Cemento e muri `mappe/incursione.gdshader`. Arredo e covo attorno, solo immagini: `effetti/dettagli_incursione.gd` e `effetti/ambiente_incursione.gd`.
- Partita `partita/partita_incursione.gd`, porta `effetti/porta_vista.gd` (modello di Morpheus), cartello tra le manche `interfaccia/cartello_manche.gd`.
- **Per portarla online**: comando `porta` in `ONLINE_AZIONI`, punteggio e stanza di partenza decisi da chi ospita.
