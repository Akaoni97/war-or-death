# IN-CORSO - WAR OR DEATH

Registro di coordinamento: chi lavora su cosa, in questo momento. **Nessuno pesta i piedi a nessuno** (regola di Nicholas, 21/12/2026).

## Protocollo obbligatorio per TUTTI (Nicholas, Luca e ogni AI)

1. **Pull di main** e leggi questo file + `REGOLE.md` prima di toccare qualsiasi cosa.
2. **Prenota prima di lavorare**: aggiungi la tua riga nella tabella qui sotto (chi sei, area/file esatti, branch) e pushala su main da sola, prima di modificare codice. Se l'area o un file e gia prenotato da un altro, **fermati**: scegli un'altra area o chiedi a Nicholas. Non si lavora mai sullo stesso file nello stesso momento, nemmeno su branch diversi: il branch e una rete di sicurezza, non un permesso di sovrapporsi.
3. **Lavora sul tuo branch** `nome/area` (es. `kael/movimento`, `claude/architettura`, `luca/mappa-magazzino`, `nicholas/design`). Codice mai diretto su main: main resta sempre avviabile e giocabile.
4. **Merge solo dopo verifica**: aggiorna il branch con l'ultimo main, smoke test in Godot, apri PR. Si mergia in main solo dopo verifica e ok di Nicholas; nel merge aggiorna la tua riga qui sotto a "Fatto". Nicholas e Luca lavorano in sincronia: le decisioni prese fuori dalla repo si registrano qui sotto in "Decisioni prese", cosi nessuna AI lavora su informazioni vecchie.
5. **Se trovi conflitti o main si e mosso**: fermati e segnalalo, non sovrascrivere il lavoro altrui. Nei conflitti su questo file si tengono le righe di entrambi.
6. **A lavoro finito o abbandonato**: aggiorna la tua riga (Fatto/Pausa), non lasciare prenotazioni fantasma e non prendere in silenzio l'area di un altro.

| Chi | Area / file | Branch | Stato | Note |
|---|---|---|---|---|
| Kael | Seed repo: scheletro Godot + documenti di partenza | main (seed) | Fatto 21/12/2026 | Griglia/coperture/5v5 segnaposto, nessun gameplay a turni ancora |
| Kael | Regole coordinamento IN-CORSO/branch (IN-CORSO.md, REGOLE.md, AGENTS.md, CLAUDE.md) | main (docs) | Fatto 21/12/2026 | Protocollo anti-pestaggio su richiesta di Nicholas |
| Claude | Architettura prima fetta a turni (solo docs/proposta-architettura.md) | claude/confident-lamport-dcprd3 | Proposta pronta 21/12/2026, attesa ok Nicholas | Nessun codice di gioco; i file di codice si prenotano a parte dopo l'ok |
| Claude | Regole prima fetta, passo 1 (nuovi file in scripts/rules/ e tests/; nessun file esistente) | claude/regole | In corso 21/12/2026 | Solo logica e test headless. Vista, HUD, camera e main.gd NON prenotati |
| Kael | Correzione numerazione REGOLE.md (segnalata da Claude) | main (docs) | Fatto 21/12/2026 | Rinumerazione 1-8, nessun cambio di contenuto |
| Kael | Registrazione specialita approvate (docs/design.md, IN-CORSO.md) | main (docs) | Fatto 21/12/2026 | Decisione Nicholas: 5 base + pistola curativa del medico |

## Decisioni prese

- 21/12/2026 Nicholas: gioco a turni stile Demeo, guerra a squadre 1v1 (CPU / 2 giocatori / coop), 5 operatori con specialita, mappa con angoli ciechi e strutture (magazzino, uffici), Godot, Steam in futuro, repo per lavorare con Luca.
- 21/12/2026 Nicholas: repo **pubblica** (privata dava 404 alle AI della squadra). Lettura libera per tutti, scrittura solo collaboratori invitati.
<<<<<<< HEAD
- 21/12/2026 Nicholas (risposte in chat a Claude), regole della prima fetta: turni a squadra intera; sparo a percentuale; muri sottili sul bordo delle celle; nebbia di guerra; 2 azioni per operatore a round con un solo tiro; vita 4, danno 2, 1 in copertura; vittoria per eliminazione, oppure dopo 15 round a chi ha piu vita totale. Movimento per azione: medico 4, leggero 3, pesante 2. Gittata: leggero 3, pesante 4, cecchino 5.
- 21/12/2026 ok in chat alla proposta di architettura (docs/proposta-architettura.md): squadra con medico, due leggeri, pesante, cecchino; gittata medico 3; movimento cecchino 3; probabilita di colpire 75% fissa, la copertura riduce solo il danno. Nella prima fetta nessuna abilita speciale.

## Da decidere insieme

- Abilita speciali di ogni ruolo.
=======
- 21/12/2026 Nicholas: **5 specialita approvate** - Assalto (Irrruzione), Medico (cura/rianima + **pistola curativa** che spara ai compagni per restituire vita), Pesante corazzato (Copertura mobile/Overwatch), Cecchino/Ricognitore (Marca), Genio/Sabotatore (mine/barricate/fumogeni). Dettaglio in docs/design.md.

## Da decidere insieme

- Bilanciamento abilita: gittata/vita/limiti della pistola curativa del medico e numeri delle altre abilita.
- Sistema turni: punti azione, iniziativa, linea di vista/coperture, obiettivo di vittoria.
>>>>>>> origin/main
- Potenziamenti / carte / oggetti trovabili: se e come.
- Coop: due umani stessa squadra contro CPU, o altro.
- Prima mappa vera: dimensioni, magazzino, uffici, porte.
