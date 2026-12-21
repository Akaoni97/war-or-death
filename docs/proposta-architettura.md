# Proposta: architettura della prima fetta a turni

Autore: Claude, 21/12/2026. Stato: **PROPOSTA, in attesa dell'ok di Nicholas**. Nessun codice di gioco è stato scritto.
Regole e numeri qui sotto sono proposte, non decisioni. Le domande per Nicholas sono in fondo.

## 1. Obiettivo

Una partita 1v1 completa contro la CPU, sulla griglia 14x10 esistente: 5 operatori **identici** per parte, si muovono, si coprono, sparano, qualcuno vince, si rigioca.

La domanda a cui deve rispondere il playtest: *spostarsi, coprirsi e aggirare è già divertente senza abilità?*

**Fuori dalla fetta:** specialità, carte, oggetti, potenziamenti, porte apribili, più piani, nebbia di guerra, reazioni fuori turno, coop, rete, salvataggi, audio, asset esterni.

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

## 3. Regole proposte

| Tema | Proposta |
|---|---|
| Griglia | Celle quadrate. Muri e casse occupano **celle intere** |
| Movimento | 4 direzioni, niente diagonali. Non si attraversano muri, casse o operatori |
| Punti azione | 2 per operatore a ogni round. Muovere fino a 4 celle: 1 PA. Sparare: 1 PA, massimo un tiro per round |
| Linea di vista | Da centro a centro. La bloccano solo i muri. Vale sempre in entrambi i sensi |
| Copertura | Cassa o muro nella cella accanto al bersaglio, dal lato da cui arriva il tiro. Non vale se chi spara è adiacente. Aggirare la annulla |
| Sparo | **Senza dadi**: gittata 8 celle in linea d'aria, danno 2, ridotto a 1 in copertura. Vita 4 |
| Turni | **Alternati**: un operatore blu, uno rosso, e così via. Se una parte ha finito, l'altra completa i suoi. Poi nuovo round |
| Vittoria | Eliminazione. Dopo 15 round vince chi ha più vita totale; a parità, pareggio |

**Perché senza dadi:** `design.md` chiede "scacchi avanzati", dove la posizione conta più della mira. Il giocatore vede il danno esatto prima di confermare.

**Se la diagonale tocca uno spigolo:** il tiro passa se è libera almeno una delle due celle accanto allo spigolo, è bloccato se sono entrambe muro.

### Mappa di prova

È lo scheletro attuale riportato su celle intere, simmetrico per rotazione. Non è la "prima mappa vera", che resta da decidere. `#` muro, `o` cassa. I blu partono nella prima colonna, i rossi nell'ultima.

```
..............
..#...oo......
..#......o....
..#...........
....###.......
.......###....
...........#..
....o......#..
......oo...#..
..............
```

### Prove su queste regole

Prototipo usa e getta, non in repo; 100 partite CPU contro CPU per riga.

- Linea di vista: 0 asimmetrie su tutte le 16.384 coppie di celle.
- Tiri possibili alla prima attivazione: 0. Nessuno perde un uomo prima di aver giocato.

| Turni | CPU | Vince chi inizia | Vince il secondo | Limite di 15 round | Round medi |
|---|---|---|---|---|---|
| Squadra intera | ingenua | 0 | **100** | 0 | 3,4 |
| Alternati | ingenua | 42 | 58 | 0 | 4,7 |
| Squadra intera | prudente | 51 | 48 | 1 | 8,0 |
| Alternati | prudente | 48 | 49 | 3 | 8,0 |

"Ingenua" valuta solo chi può colpirla da dove si trova adesso. "Prudente" valuta anche dove il nemico può arrivare e sparare. Con una prudenza minore i risultati cambiano: 63-37 a squadra intera e 39-61 alternati.

Due conclusioni:

- **Turni alternati**: con la squadra intera, chi avanza senza pensarci viene annientato. L'alternanza perdona di più ed è più vicina agli scacchi.
- **La CPU deve essere prudente** fin dalla prima versione.

Sono bot, non persone: queste prove scartano regole rotte, non dicono se il gioco diverte.

## 4. Architettura

Principio unico: **le regole non sanno che esiste la grafica**. Così si testano senza finestra, e umano e CPU usano la stessa porta.

```
input umano --+
              +--> Battle.apply(azione) --> eventi --> vista 3D e HUD
CPU ----------+
```

`Battle.apply()` controlla l'azione, aggiorna lo stato e restituisce la lista di cosa è successo (mosso, colpito, eliminato, turno passato, fine). Se l'azione non è valida la lista è vuota e non cambia nulla. La vista anima gli eventi e non decide mai una regola; durante l'animazione l'input è bloccato.

```
scenes/
  main.tscn          avvio, resta la scena principale
  hud.tscn           turno, PA, vita, anteprima danno, passa, rigioca
scripts/
  main.gd            collega i pezzi, nessuna regola
  rules/             nessun nodo, nessuna grafica
    board.gd         mappa, celle raggiungibili, linea di vista, copertura
    unit.gd          dati operatore: squadra, cella, vita, PA
    battle.gd        stato, apply(), ordine dei turni, vittoria
    cpu.gd           legge lo stato e restituisce un'azione
  view/
    board_view.gd    pavimento, muri, casse, celle evidenziate
    unit_view.gd     un operatore: movimento, colpo, eliminazione
    player_input.gd  mouse -> cella -> azione
    camera_rig.gd    sposta, ruota, zoom
tests/
  test_rules.gd      si lancia headless, esce con errore se fallisce
```

Scelte tecniche:

- **Celle raggiungibili**: visita in ampiezza (BFS) scritta da noi, poche righe. `AStarGrid2D` trova un percorso, non l'insieme delle celle raggiungibili.
- **Linea di vista**: calcolo intero sulla griglia, non raycast fisici. È ripetibile, testabile e indipendente dai modelli 3D.
- **Mouse**: intersezione del raggio col piano del pavimento, senza collisioni.
- **Mappa**: testo in una costante GDScript. Un file `.txt` non verrebbe incluso nell'export senza configurarlo.
- **Niente autoload** e niente sistema generico di abilità, finché le specialità non sono decise.

### CPU minima

Per ogni operatore ancora da attivare, valuta ogni cella raggiungibile e l'eventuale tiro da lì:

`punteggio = danno inflitto + bonus eliminazione - minaccia sulla cella - distanza dal nemico`

La minaccia somma il danno di ogni nemico che può muoversi e sparare su quella cella. Sceglie il punteggio più alto; nessuna pianificazione a più turni. Vede tutto, come il giocatore. Nel prototipo la scelta di un operatore è rimasta in media sotto i 10 ms su questo container.

## 5. Ordine di lavoro

Ogni passo lascia main avviabile.

| Passo | Contenuto | Verifica |
|---|---|---|
| 1 | `rules/` senza CPU, più i test | Test headless |
| 2 | Vista, input, camera, HUD: due persone sullo stesso PC | Smoke test, poi **playtest di Nicholas e Luca** |
| 3 | CPU | 100 partite CPU contro CPU senza errori né blocchi |
| 4 | Leggibilità e prestazioni | FPS su PC con grafica integrata |

Il playtest arriva al passo 2 apposta: se muoversi e sparare non diverte, si cambiano le regole prima di scrivere la CPU.

**La fetta è finita quando:** i test passano, una partita contro la CPU arriva in fondo e si rigioca, l'anteprima coincide sempre col danno reale, si tengono 60 FPS su grafica integrata.

## 6. Rischi, e cosa si rompe per primo crescendo

In ordine di arrivo previsto:

1. **La leggibilità.** Con magazzino e uffici i muri nascondono gli operatori e non si capisce chi vede chi. Per questo camera e anteprima del tiro sono già nella fetta. Con interni veri serviranno muri tagliati o trasparenti.
2. **Muri a cella intera.** Semplici e leggibili, ma mangiano spazio: uffici piccoli avranno muri spessi quanto una stanza stretta. Passare a muri sottili sul bordo cambia mappa, vista e copertura. Tutte le domande passano da `board.gd`, quindi il danno è contenuto, ma **conviene decidere ora**.
3. **`battle.gd` con le specialità.** Con 5 ruoli e abilità diverse, `apply()` diventa un elenco di eccezioni. Va riorganizzato quando l'elenco è deciso, non prima.
4. **Draw call.** Il pavimento a caselle separate non regge mappe grandi. Pavimento unico da subito, `MultiMesh` per i pezzi ripetuti.
5. **La CPU.** Il costo cresce con celle, operatori e gittata. A 40x30 andrà distribuita su più frame. Il limite di qualità arriverà prima: senza piani a più turni diventa prevedibile.
6. **Nebbia di guerra.** Se la vorremo, lo stato visibile sarà diverso per squadra, e toccherà CPU, HUD e modalità sullo stesso PC.
7. **Gioco in rete.** Azioni come dati e regole senza dadi aiutano, ma non è previsto né garantito da questa fetta.

Rischio di gioco: senza dadi e con coperture forti, due giocatori prudenti possono aspettarsi a vicenda. Il limite di 15 round chiude la partita, ma non rende bella l'attesa. Da osservare nel playtest.

## 7. Decisioni per Nicholas

| # | Domanda | Consiglio |
|---|---|---|
| 1 | Turni alternati, o tutta la squadra insieme? | Alternati |
| 2 | Danno certo, o percentuali? | Danno certo |
| 3 | Muri a cella intera, o sottili sul bordo? | Cella intera |
| 4 | Nella fetta si vede tutto, o c'è nebbia di guerra? | Si vede tutto |
| 5 | Vanno bene i numeri di partenza (2 PA, 4 celle, gittata 8, vita 4, limite 15 round)? | Sì, si ritoccano nel playtest |

Serve anche, da un PC vero: uno screenshot della scena attuale, con modello di grafica integrata e FPS.
