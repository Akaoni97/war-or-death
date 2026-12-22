# WAR OR DEATH

Gioco tattico a turni di guerra a squadre, in Godot 4.8, pensato per PC e per una futura pubblicazione su Steam.

## Idea (decisioni di Nicholas, 21/12/2026)

- Base vagamente in stile Demeo: tavolo/diorama tattico leggibile, ma guerra moderna a squadre.
- Per il momento **1 contro 1**: contro il computer, due giocatori, e coop.
- Ogni giocatore gestisce una **squadra di 5 operatori**, ognuno con una specialita (es. medico, assalto, operatore robusto/corazzato; elenco da decidere).
- In futuro, da decidere insieme: potenziamenti, carte, oggetti trovabili.
- Mappa abbastanza vasta ma non troppo: angoli ciechi, strutture complesse (magazzino con piu porte, uffici), tanto gioco di tecnica. In pratica: **scacchi avanzati** con operatori armati.
- **Godot da subito** (niente HTML): obiettivo futuro Steam, PC con scheda grafica integrata, 60 FPS come vincolo.

## Come si avvia

1. Apri la cartella con Godot 4.8.
2. Premi Play: parte `scenes/main.tscn` (scheletro repo: griglia, coperture, segnaposto 5v5).

## Su cosa si lavora

**Si lavora sulla Prova Luca** (decisione di Luca, 21/12/2026). La Prova Nico resta nella repo cosi com'e.

| Bozza | Dove | Come si apre |
|---|---|---|
| **Prova Nico** | cartella base della repo | `project.godot` |
| **Prova Luca** (progetto di lavoro) | `prova-luca/`, progetto Godot separato | `prova-luca/project.godot` |

## Regole di lavoro

Vedi `REGOLE.md`, `IN-CORSO.md` e `MODIFICHE.md`: prima di lavorare si fa pull, si legge IN-CORSO (chi sta facendo cosa) e le ultime voci di MODIFICHE (cosa e cambiato), si prenota la propria area. **Nicholas e Luca hanno pari potere di merge in main, nessuno aspetta l'altro**; a ogni merge si scrive la voce in MODIFICHE.md. Nessuna pubblicazione senza l'ok esplicito del proprio referente (Nicholas o Luca).
