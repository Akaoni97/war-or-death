# Proposta: architettura della prima fetta a turni

Autore: Claude, 21/12/2026. Stato: **PROPOSTA, aggiornata con le risposte di Nicholas del 21/12/2026**. Nessun codice di gioco è stato scritto.
Nelle tabelle, "Deciso" viene dalle sue risposte; "Proposto" è ancora da confermare. Le domande rimaste sono in fondo.

## 1. Obiettivo

Una partita 1v1 completa contro la CPU, sulla griglia 14x10 esistente: 5 operatori per parte con movimento e gittata diversi, si muovono, si coprono, sparano, qualcuno vince, si rigioca.

La domanda a cui deve rispondere il playtest: *spostarsi, coprirsi e aggirare è già divertente anche senza abilità speciali?*

**Fuori dalla fetta:** abilità speciali (anche la cura del medico), carte, oggetti, potenziamenti, porte apribili, più piani, reazioni fuori turno, coop, rete, salvataggi, audio, asset esterni.

## 2. Stato del progetto

Provato con Godot 4.8 stable ufficiale su Linux, in una copia della repo.

| Controllo | Esito |
|---|---|
| Import e avvio headless | OK, nessun errore |
| Render Mobile (Vulkan software, senza GPU) | Parte, ma l'immagine è **molto scura**: blu e rosso si distinguono male |
| Stessa scena in Forward+ e Compatibility | Luci e colori corretti |
| FPS e resa su PC con grafica integrata | **NOT VERIFIED / MANUAL TEST REQUIRED** |

La struttura è sana come seed. Da sistemare durante la fetta:

1. **Buio in Mobile.** Può essere un limite del renderer software usato qui: va guardato su un PC vero. Nella prova, aggiungere una luce ambiente (`WorldEnvironment`) ha reso leggibili i colori.
2. **Pezzi fuori griglia.** Gli operatori sono a z = -3.6, -1.8, 0..., mentre i centri cella sono a -4.5, -3.5... Alcuni muri stanno sul bordo tra due celle, altri in mezzo a una cella. Oggi non si può dire quale cella occupano.
3. **Una mesh e un materiale per ogni casella.** Misurate 340 draw call a 14x10 e 2270 a 40x30. Il pavimento va fatto in un pezzo solo.
4. **MSAA 4x attivo.** Primo candidato da abbassare se la grafica integrata fatica.

Per giocare a turni mancano: stato della partita, regole, input, camera controllabile, HUD di gioco, CPU, test.

## 3. Regole

| Tema | Regola | Stato |
|---|---|---|
| Turni | Muove **tutta la squadra**, poi tutta l'altra. Due turni fanno un round | Deciso |
| Punti azione | 2 per operatore a ogni round, massimo un tiro | Deciso |
| Sparo | A **percentuale**. Se colpisce toglie 2, oppure 1 se il bersaglio è in copertura. Vita 4 | Deciso |
| Probabilità | 75% fisso per tutti, mostrato prima di confermare. La copertura riduce il danno, non la probabilità | Proposto |
| Muri | **Sottili**, sul bordo tra due celle. Le casse occupano una cella intera | Deciso (casse: proposto) |
| Visibilità | **Nebbia di guerra**: si vedono solo i nemici in linea di vista di almeno un proprio operatore | Deciso |
| Distanza visiva | Senza limite: nascondono solo i muri, non le casse | Proposto |
| Vittoria | Si vince subito eliminando l'altra squadra. Altrimenti dopo 15 round vince chi ha più vita totale | Deciso |
| Parità di vita dopo 15 round | Pareggio | Proposto |
| Movimento | 4 direzioni, niente diagonali. Non si attraversano muri, casse o operatori | Proposto |
| Linea di vista | Da centro a centro, vale sempre in entrambi i sensi. Se passa esattamente per uno spigolo, basta un lato libero | Proposto |
| Copertura | Muro o cassa sul lato del bersaglio da cui arriva il tiro. Non vale se chi spara è adiacente. Aggirare la annulla | Proposto |
| Nemico nascosto sul percorso | L'operatore si ferma nella cella prima e lo scopre. L'azione è spesa | Proposto |

### Ruoli

| Ruolo | Movimento per azione | Gittata |
|---|---|---|
| Medico | 4 | **da decidere** (proposta: 3) |
| Leggero | 3 | 3 |
| Pesante | 2 | 4 |
| Cecchino | **da decidere** (proposta: 3) | 5 |
| Quinto operatore | **da decidere** (proposta: un secondo leggero) | |

La gittata si misura in celle in linea d'aria. "Equipaggiamento pesante" e "fuoco pesante" sono stati letti come lo stesso ruolo.

### Mappa di prova

È lo scheletro attuale allineato alla griglia, simmetrico per rotazione. Non è la "prima mappa vera", che resta da decidere. Colonne e righe contate da 0.

- Muro centrale: tra le righe 4 e 5, colonne 4-9.
- Muro ovest: tra le colonne 2 e 3, righe 1-3. Muro est: tra le colonne 10 e 11, righe 6-8.
- Casse: (6,1) (7,1) (9,2) (4,7) (6,8) (7,8).
- I blu partono nella colonna 0, i rossi nella 13.

### Prove su queste regole

Prototipo usa e getta, non in repo; 200 partite CPU contro CPU per riga, con i valori proposti dove manca una decisione. La CPU rispetta la nebbia.

| Probabilità | CPU | Vince chi inizia | Vince il secondo | Pareggi | Arrivate al limite | Round medi |
|---|---|---|---|---|---|---|
| 75% | ingenua | 75 | 124 | 1 | 1 | 6,3 |
| 75% | un po' prudente | 85 | 115 | 0 | 2 | 7,5 |
| 75% | prudente | 92 | 105 | 3 | 8 | 9,2 |
| 60% | prudente | 92 | 102 | 6 | 11 | 9,4 |

- La linea di vista è uguale nei due sensi su tutte le coppie di celle. Il 44% delle coppie non si vede: gli angoli ciechi esistono già su questa mappa.
- **I turni a squadra intera reggono.** Nella prima versione, con gittata 8, chi iniziava con una CPU ingenua perdeva sempre. Con gittate da 3 a 5 lo svantaggio c'è ancora ma è molto più piccolo.
- Se si allungano le gittate o si accorcia la mappa, questo equilibrio va riprovato.

Sono bot, non persone: queste prove scartano regole rotte, non dicono se il gioco diverte.

## 4. Architettura

Principio unico: **le regole non sanno che esiste la grafica**. Così si testano senza finestra, e umano e CPU usano la stessa porta.

```
input umano --+
              +--> Battle.apply(azione) --> eventi --> vista 3D e HUD
CPU ----------+
```

`Battle.apply()` controlla l'azione, aggiorna lo stato e restituisce la lista di cosa è successo (mosso, avvistato, colpito, mancato, eliminato, turno passato, fine). Se l'azione non è valida la lista è vuota e non cambia nulla. Ogni squadra riceve solo gli eventi che può vedere. La vista anima gli eventi e non decide mai una regola; durante l'animazione l'input è bloccato.

```
scenes/
  main.tscn          avvio, resta la scena principale
  hud.tscn           turno, PA, vita, anteprima (probabilità e danno), fine turno, rigioca
scripts/
  main.gd            collega i pezzi, nessuna regola
  rules/             nessun nodo, nessuna grafica
    board.gd         celle, muri sui bordi, celle raggiungibili, linea di vista, copertura
    unit.gd          dati operatore: squadra, ruolo, cella, vita, PA
    battle.gd        stato, apply(), turni, tiro, chi vede chi, vittoria
    cpu.gd           legge solo ciò che la sua squadra vede, restituisce un'azione
  view/
    board_view.gd    pavimento, muri, casse, celle evidenziate, nebbia
    unit_view.gd     un operatore: movimento, colpo, eliminazione
    player_input.gd  mouse -> cella -> azione
    camera_rig.gd    sposta, ruota, zoom
tests/
  test_rules.gd      si lancia headless, esce con errore se fallisce
```

Scelte tecniche:

- **Celle raggiungibili**: visita in ampiezza (BFS) scritta da noi, poche righe. `AStarGrid2D` trova un percorso, non l'insieme delle celle raggiungibili.
- **Linea di vista**: calcolo intero sulla griglia, non raycast fisici. È ripetibile, testabile e indipendente dai modelli 3D.
- **Muri sottili**: ogni bordo tra due celle è libero o chiuso. Movimento, vista e copertura passano tutti da `board.gd`. Una porta sarà un bordo che cambia stato.
- **Percentuali**: un solo generatore casuale dentro `Battle`, con seme registrato. Così una partita si può ripetere identica nei test e per capire un bug.
- **Ruoli**: una tabella di numeri in `unit.gd`, non classi separate.
- **Nebbia**: `Battle` risponde alla domanda "cosa vede questa squadra". Vista, HUD e CPU usano quella, mai lo stato completo.
- **Mouse**: intersezione del raggio col piano del pavimento, senza collisioni.
- **Mappa**: costante GDScript con l'elenco di muri e casse. Un file `.txt` non verrebbe incluso nell'export senza configurarlo.
- **Niente autoload** e niente sistema generico di abilità, finché le abilità non sono decise.

### CPU minima

Attiva i suoi operatori uno alla volta. Per ciascuno valuta ogni cella raggiungibile e l'eventuale tiro da lì:

`punteggio = danno atteso + bonus eliminazione - minaccia sulla cella - distanza dal nemico`

La minaccia somma il danno di ogni nemico **visibile** che può muoversi e sparare su quella cella. Se non vede nessuno, avanza verso la zona di partenza avversaria. Sceglie il punteggio più alto; nessuna pianificazione a più turni. Non bara: vede quanto un giocatore. Nel prototipo la scelta di un operatore ha richiesto in media 3-4 ms su questo container.

## 5. Ordine di lavoro

Ogni passo lascia main avviabile.

| Passo | Contenuto | Verifica |
|---|---|---|
| 1 | `rules/` senza CPU, più i test | Test headless |
| 2 | Vista, input, camera, HUD: due persone sullo stesso PC, con schermata "passa il PC" tra i turni | Smoke test, poi **playtest di Nicholas e Luca** |
| 3 | CPU | 100 partite CPU contro CPU senza errori né blocchi |
| 4 | Leggibilità e prestazioni | FPS su PC con grafica integrata |

Il playtest arriva al passo 2 apposta: se muoversi e sparare non diverte, si cambiano le regole prima di scrivere la CPU.

**La fetta è finita quando:** i test passano, una partita contro la CPU arriva in fondo e si rigioca, l'anteprima coincide con le probabilità e i danni usati davvero, nessun nemico nascosto trapela da vista o HUD, si tengono 60 FPS su grafica integrata.

## 6. Rischi, e cosa si rompe per primo crescendo

In ordine di arrivo previsto:

1. **La leggibilità.** Con magazzino e uffici i muri nascondono gli operatori e non si capisce chi vede chi. Per questo camera e anteprima del tiro sono già nella fetta. Con interni veri serviranno muri tagliati o trasparenti.
2. **La nebbia di guerra.** È il sistema più invasivo: un nemico nascosto può trapelare da un'animazione, dall'HUD o da un percorso bloccato. Sullo stesso PC serve nascondere lo schermo tra un turno e l'altro. Per questo è nelle regole dal passo 1, con test dedicati.
3. **`battle.gd` con le abilità.** Con 5 ruoli che fanno cose diverse, `apply()` diventa un elenco di eccezioni. Va riorganizzato quando l'elenco è deciso, non prima.
4. **Draw call.** Il pavimento a caselle separate non regge mappe grandi. Pavimento unico da subito, `MultiMesh` per i pezzi ripetuti.
5. **La CPU.** Il costo cresce con celle, operatori e gittata. A 40x30 andrà distribuita su più frame. Il limite di qualità arriverà prima: senza piani a più turni diventa prevedibile.
6. **Gioco in rete.** Con nebbia e percentuali serve un arbitro unico: se ogni PC conosce tutto lo stato, si può barare. Non è previsto da questa fetta.

Rischi di gioco, da osservare nel playtest:

- **Attesa.** Con la nebbia conviene restare fermi e lasciare che l'altro si scopra. Il limite di 15 round chiude la partita, ma non rende bella l'attesa.
- **Fortuna.** Con vita 4 e danno 2, due tiri fortunati eliminano un operatore. Se pesa troppo, si tocca prima la probabilità e poi la vita.
- **Pesante lento.** Con movimento 2 attraversa la mappa in circa 3-4 round: potrebbe arrivare a scontro finito.

## 7. Cosa manca per partire

| # | Domanda | Proposta |
|---|---|---|
| 1 | Chi è il quinto operatore? | Un secondo leggero |
| 2 | Gittata del medico e movimento del cecchino? | 3 e 3 |
| 3 | Probabilità di colpire? | 75% fisso per tutti |

Le altre righe "Proposto" della sezione 3 valgono come base se Nicholas dà l'ok alla proposta.

Serve anche, da un PC vero: uno screenshot della scena attuale, con modello di grafica integrata e FPS. Non blocca l'inizio.
