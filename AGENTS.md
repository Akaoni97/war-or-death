# AGENTS.md - WAR OR DEATH

- **Nessuno pesta i piedi a nessuno.** Leggi `REGOLE.md`, `IN-CORSO.md` e le ultime voci di `MODIFICHE.md` prima di qualsiasi lavoro: pull di main, prenota area/file esatti in IN-CORSO e pusha la prenotazione su main prima di toccare codice. Se e gia prenotato, fermati. Lavora sul tuo branch `nome/area`, mai codice diretto su main; merge via PR dopo smoke test e ok del tuo referente. **Nicholas e Luca hanno pari potere di merge in main, nessuno aspetta l'altro**: le AI di Luca non aspettano check/ok di Nicholas e viceversa. A ogni merge aggiungi la voce in cima a `MODIFICHE.md` e aggiorna la riga IN-CORSO a Fatto.
- Progetto Godot 4.8, scena principale `scenes/main.tscn`, script in `scripts/`.
- Vincoli: PC grafica integrata, 60 FPS, HUD leggibile, oggetti riconoscibili e distanziati.
- Nessuna pubblicazione senza ok esplicito del tuo referente (Nicholas o Luca). Asset esterni solo con ok del referente e licenza verificata.
- Verifica in Godot (import/smoke) prima di dichiarare fatto; il giudizio vero e il playtest di Nicholas/Luca.
- **Idee e gioco li decidono Nicholas e Luca**: proponi e osserva, ma non costruire regole, abilita, numeri o mappe senza la loro scelta. Sulla grafica mano libera, al massimo livello. Vedi regola 9 in `REGOLE.md`.
