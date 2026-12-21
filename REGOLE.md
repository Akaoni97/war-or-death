# REGOLE - WAR OR DEATH

1. **Nessuno pesta i piedi a nessuno** (Nicholas, 21/12/2026). Prima di lavorare: pull di main, leggi `IN-CORSO.md` e prenota la tua area/file esatti con una riga in IN-CORSO, pushata su main da sola prima di modificare codice. Se un file/area e gia prenotato, fermati: altra area o chiedi a Nicholas. Mai due persone/AI sullo stesso file nello stesso momento, nemmeno su branch diversi.
2. **Branch personali, main pulito**: si lavora su branch `nome/area` (kael/..., claude/..., luca/..., nicholas/...), mai codice diretto su main. Merge in main solo via PR, dopo aggiornamento con l'ultimo main, smoke test in Godot e ok di Nicholas; nel merge la riga IN-CORSO va aggiornata a Fatto. Nicholas e Luca lavorano in sincronia: ogni decisione va registrata in IN-CORSO.
3. **Tutte le IA alla pari**: Nicholas e Luca decidono e giudicano col playtest; le IA costruiscono, integrano e verificano.
4. **Main sempre avviabile**: si mergia solo dopo smoke test in Godot. Mai dichiarare verificato cio che non e stato provato: NOT VERIFIED / MANUAL TEST REQUIRED.
5. **Nessuna pubblicazione** (Steam, itch, link pubblici, social) senza l'ok esplicito di Nicholas, ogni volta.
6. **Asset esterni** solo con ok di Nicholas, licenza e stile verificati prima; i crediti restano nel gioco.
7. **Prestazioni**: PC con grafica integrata, obiettivo 60 FPS. Scene leggibili, oggetti riconoscibili e distanziati, HUD sempre leggibile e contrastata.
8. Push raggruppati il piu possibile: una approvazione a lavoro finito quando si puo.
9. **Il manico ce l'hanno Nicholas e Luca** (Luca, 21/12/2026). Vale per ogni AI:
   - **Idee e gioco** (regole, abilita, numeri, mappe, obiettivi, modalita): decidono Nicholas e Luca. Le AI danno spunti, osservazioni e critiche, poi aspettano la loro scelta prima di costruire.
   - **Grafica** (modelli, luci, materiali, effetti, resa visiva): le AI hanno mano libera e devono dare il massimo, dentro le altre regole.
