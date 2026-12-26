# Difendi o Muori: proposta di regole per le tredici difese nuove

**Stato: APPROVATA da Nicholas il 26/12/2026 e nel gioco dalla v0.109**, con in piu l'albero di sblocco (qui sotto). I numeri sono provati solo dal computer: si cambiano in `prova-luca/carte/difendi.gd`.

## L'albero di sblocco (numeri di Claude, da provare)

- Ogni orda respinta vale **1 progetto**: nove in tutto prima dell'ultima notte. Aprire tutto ne costa tredici, quindi ogni partita si sceglie una strada. A partita nuova si ricomincia.
- Per aprire una difesa servono il suo giorno, quella prima sul ramo e i progetti: 1, oppure 2 per quelle del giorno 7.
- **Mura**: barricata > cavallo di Frisia > riccio; sacchi > cancello > torre. **Trappole**: chiodi > fossa; mina > barile > carica. **Corrente**: faro > sirena; torretta > lanciafiamme. **Squadra**: cassa munizioni > banco > mortaio.
- I dati stanno in `prova-luca/carte/albero_difese.gd`. Se si spostano le difese va rifatto anche il pannello: `strumenti/schermate_menu.py CARTELLA albero`.

Precisazioni fatte costruendole: filo, chiodi e fossa scattano anche su chi ci passa senza fermarsi; dalla torre si ha anche il +5 di mira di chi sta in alto; il lanciafiamme si gira da solo e non spara dove c'e uno dei vostri; la bomba del mortaio non rovina le difese, barile e carica si.

## Da dove vengono i prezzi

| | Giorno 1 | Giorno 3 | Giorno 5 | Giorno 7 | Giorno 10 |
|---|---|---|---|---|---|
| Rottami avuti in tutto fin li | 60 | 139 | 254 | 389 | 652 |
| Zombie della notte che arriva | 3 | 7 | 7 | 10 | 13 |
| La loro vita, sommata | 9 | 15 | 19 | 25 | 44 |

- Gli zombie sono pochi e quasi tutti hanno da 1 a 5 di vita: 3 danni in un'area ne stendono piu della meta. Per questo le difese ad area costano tanto e sono contate.
- Metro di paragone: la torretta costa 30 rottami e 10 energia, ha 24 colpi da 2 danni.
- L'energia e poca: 30 all'inizio, 12 a ogni orda respinta. Solo due difese nuove la chiedono.

## Si sbloccano col passare dei giorni

Ventuno difese tutte insieme non si leggono. Ne arrivano poche alla volta, quando ci si puo permettere di comprarle.

### Giorno 1, con le otto di adesso

| Difesa | Rottami | Vita | Cosa fa |
|---|---|---|---|
| **Chiodi** | 6 | - | A terra. Chi ci passa prende 1 danno. Dopo 3 zombie si rompono. Non rallentano: quello lo fa il filo |
| **Cassa munizioni** | 20 | 4 | Una volta a notte per soldato, 1 azione da accanto: 3 colpi all'arma lunga. Al massimo 2 |

### Giorno 3

| Difesa | Rottami | Vita | Cosa fa |
|---|---|---|---|
| **Cavallo di Frisia** | 14 | 6 | Chiude come la barricata, ma chi lo prende a manate si fa 1 danno ogni volta |
| **Riccio anticarro** | 16 | 10 | Lo buttano giu solo i grossi: gli altri devono girarci intorno. Ci si spara attraverso |
| **Cancello rinforzato** | 18 | 8 | I vostri ci passano, gli zombie no. Aprirlo o chiuderlo costa 1 azione, e aperto passa chiunque |
| **Sirena** | 12 + 4 energia | 4 | Una volta a notte, 1 azione da qualsiasi casella: per 2 turni chi vi da la caccia va da lei. I grossi no. Vuole la corrente. Al massimo 1 |
| **Barile esplosivo** | 20 | 2 | Scoppia se gli sparate o se lo rompono: 3 danni a due caselle tutto attorno, **anche ai vostri e alle difese** |

### Giorno 5

| Difesa | Rottami | Vita | Cosa fa |
|---|---|---|---|
| **Fossa coi pali** | 22 | - | Solo all'aperto. Chi ci cade prende 3 danni e perde il resto del turno. Piena dopo 3 zombie |
| **Carica a distanza** | 25 | - | La fate saltare voi, 1 azione da qualsiasi casella: 5 danni in 3x3, anche ai vostri e alle difese. Gli zombie non la vedono. Al massimo 2 |
| **Torre di guardia** | 35 | 10 | Ci sale un soldato: tira una casella piu lontano e non lo possono mordere. Se crolla, prende 2 danni. Al massimo 2 |
| **Banco riparazioni** | 25 | 5 | All'alba rimette a nuovo gratis tutte le difese entro 6 caselle. Al massimo 1 |

### Giorno 7

| Difesa | Rottami | Vita | Cosa fa |
|---|---|---|---|
| **Lanciafiamme** | 35 + 10 energia | 8 | Da solo, a ogni turno: 2 danni a tutti gli zombie nelle 3 caselle davanti, e lascia fuoco a terra. 6 fiammate. Vuole la corrente. Al massimo 2 |
| **Mortaio** | 40 | 5 | Un soldato accanto spende 1 azione e sceglie una casella vista, lontana da 4 a 12. La bomba cade al turno dopo: 3 danni in 3x3, anche ai vostri. 6 bombe. Al massimo 1 |

## Una correzione alla recinzione

Oggi scarica a **ogni mossa di chiunque**: con tre zombie accanto puo finire l'energia in un turno. Proposta: una volta a turno per zombie, come il filo. Danno (2) ed energia (2) restano uguali.

## Regole uguali per tutte

- Si costruisce solo di giorno, dove si vuole, e resta sempre una strada libera per gli zombie (e gia cosi).
- Le difese a terra (chiodi, fossa, carica) non si prendono a manate.
- Colpi, bombe e fiammate restano da una notte all'altra e non si ricaricano: finiti, la difesa va ricomprata.

## Dubbi da sciogliere giocando

1. **Mortaio e carica** possono svuotare un'orda da soli: sono i primi da guardare.
2. **Riccio**: se con pochi si allunga troppo la strada, serve un massimo.
3. **Banco**: gratis puo essere troppo. In alternativa ripara a meta prezzo.

## Ordine di lavoro, se va bene

1. Recinzione corretta, sblocco a giorni, chiodi, cavallo, riccio, fossa: somigliano a quello che c'e gia.
2. Barile, carica, sirena, cassa munizioni, banco.
3. Cancello, lanciafiamme, mortaio, torre: chiedono comandi nuovi, e la torre anche un soldato in alto.
Dopo ogni gruppo: partite del computer con e senza le difese nuove, per vedere se una vince da sola.
