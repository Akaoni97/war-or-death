# REGOLE - WAR OR DEATH

1. **Nessuno pesta i piedi a nessuno.** Prima di lavorare: ultimo `main`, `AVVISI.md`, `IN-CORSO.md` e le ultime voci di `MODIFICHE.md`. Poi prenota area e file esatti con una riga in IN-CORSO, caricata su `main` da sola. File occupato = non si tocca, nemmeno su un altro branch. A lavoro finito la riga si toglie.
2. **Una versione sola, `main`.** Nicholas e Luca hanno gli stessi poteri: nessuno approva il lavoro dell'altro e nessuno aspetta. Si lavora su un branch `nome/area` e lo unisce subito chi l'ha fatto, dopo aver preso l'ultimo `main` e provato in Godot. Quello che non piace si cambia dopo. Mai `push --force` e mai riscrivere la storia di `main`; nei conflitti si tiene il lavoro di tutti e due e lo si dice.
3. **Tutte le IA alla pari**: Nicholas e Luca decidono e giudicano col playtest; le IA costruiscono, integrano e verificano.
4. **Main sempre avviabile**: le prove devono passare prima di unire. Se falliscono su GitHub, si sistema prima di tutto il resto. Mai dichiarare verificato cio che non e stato provato: NOT VERIFIED / MANUAL TEST REQUIRED.
5. **Main e launcher sono la stessa versione** (Luca, 22/12/2026): ogni caricamento su `main` che cambia il gioco fa partire prove, build e release da soli (`.github/workflows/pubblica-build.yml`). Fuori dal launcher (Steam, itch, social) si pubblica solo con l'ok esplicito di Nicholas o Luca, ogni volta.
6. **Asset esterni** solo con ok del proprio referente (Nicholas o Luca), licenza e stile verificati prima; i crediti restano nel gioco.
7. **Prestazioni**: PC con grafica integrata, obiettivo 60 FPS. Scene leggibili, oggetti riconoscibili e distanziati, HUD sempre leggibile e contrastata.
8. **Un lavoro alla volta, piccolo e intero**: si carica quando funziona, non a meta. Ogni caricamento su `main` arriva a chi gioca.
9. **Il manico ce l'hanno Nicholas e Luca** (Luca, 21/12/2026). Vale per ogni AI:
   - **Idee e gioco** (regole, abilita, numeri, mappe, obiettivi, modalita): decidono Nicholas e Luca. Le AI danno spunti, osservazioni e critiche, poi aspettano la loro scelta prima di costruire.
   - **Grafica** (modelli, luci, materiali, effetti, resa visiva): le AI hanno mano libera e devono dare il massimo, dentro le altre regole.

10. **Tracciare tutto**: a ogni lavoro una voce in cima a `MODIFICHE.md` e, se cambia il gioco, un passo in `prova-luca/VERSIONI.md` (stesso numero in `bozza_carte/carte.gd`): le sue righe sono le novita che mostra il launcher. Ogni commit finisce con `Per: Luca` o `Per: Nicholas`, prima delle righe Co-Authored-By.
11. **Cose da decidere** in `SOSPESI.md`, in elenco numerato. Cose che l'altro deve sapere subito in `AVVISI.md`.
12. **Controllo della sera**: quando Nicholas o Luca dicono "check", `bash .github/controllo_sera.sh` e rapporto (skill `war-or-death-sera`).
