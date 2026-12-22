# WAR OR DEATH

Gioco tattico a turni di guerra a squadre, in Godot 4.8, pensato per PC e per una futura pubblicazione su Steam.

## Idea (decisioni di Nicholas, 21/12/2026)

- Base vagamente in stile Demeo: tavolo/diorama tattico leggibile, ma guerra moderna a squadre.
- Per il momento **1 contro 1**: contro il computer, due giocatori, e coop.
- Ogni giocatore gestisce una **squadra di 5 operatori**, ognuno con una specialita (es. medico, assalto, operatore robusto/corazzato; elenco da decidere).
- In futuro, da decidere insieme: potenziamenti, carte, oggetti trovabili.
- Mappa abbastanza vasta ma non troppo: angoli ciechi, strutture complesse (magazzino con piu porte, uffici), tanto gioco di tecnica. In pratica: **scacchi avanzati** con operatori armati.
- **Godot da subito** (niente HTML): obiettivo futuro Steam, PC con scheda grafica integrata, 60 FPS come vincolo.

## Come si gioca

Dal launcher: `war-or-death-launcher-windows.zip` nell'[ultima release](https://github.com/Akaoni97/war-or-death/releases/latest). Si aggiorna da solo a ogni modifica di `main`.

## Su cosa si lavora

Una versione sola per tutti: `prova-luca/` su `main`. Si apre con Godot 4.8 da `prova-luca/project.godot`. La Prova Nico (`project.godot` alla radice) resta ferma com'e.

| File | A cosa serve |
|---|---|
| `AGENTS.md` | come si lavora e mappa delle aree |
| `REGOLE.md` | regole complete |
| `AVVISI.md` | cose da sapere subito |
| `IN-CORSO.md` | chi sta lavorando su quali file, e decisioni prese |
| `SOSPESI.md` | cose da decidere, numerate |
| `MODIFICHE.md` | diario: cosa e cambiato |
| `prova-luca/VERSIONI.md` | versioni del gioco |
