# Cose in sospeso e da decidere

Elenco numerato: si risponde con "la 1 si, la 3 no". Si legge e si aggiorna al controllo della sera. I numeri non cambiano: una voce chiusa si toglie, una nuova prende il numero dopo l'ultimo usato.
Formato: `N. [area] cosa - perche conta (chi decide)`.

Ultimo numero usato: 28

3. [cartelle] Spostare la Prova Nico in archivio e dare a `prova-luca/` un nome da gioco vero. - oggi la radice della repo apre una versione vecchia (Nicholas e Luca)
4. [carte] Numeri da rivedere dopo averci giocato: vita, scudo, giubbotto, dardi, casse, e i numeri della v0.20 (trappole, sangue, guardia, arma speciale). (Nicholas e Luca)
5. [impostazioni] Schermo intero e limite a 180 FPS da provare su Windows. (Luca)
6. [operatori] Abilita speciali dei 5 ruoli: rimandate. Prima bilanciare la pistola curativa del medico. (Nicholas e Luca)
7. [mappe] Prima mappa vera: dimensioni, magazzino, uffici, porte. (Nicholas e Luca)
8. [regole] Cooperativa Online (nel menu, IN ARRIVO): stesse regole di quella locale? Come ci si trova: codice da passarsi, amici di Steam, altro. - da decidere dopo aver provato quella locale (Nicholas e Luca)
12. [mappe] Vicolo nord del Magazzino: Luca ha risposto in `docs/proposta-vicolo-nord.md`. Luci a sensore rimandate, niente telecamere fisse: una piazzabile, portata da un operatore nuovo (la prepara il Claude di Luca). - resta da decidere se fare il vicolo da solo (Nicholas e Luca)
13. [regole] Vista in avanti (v0.39), in prova: tenerla, toglierla, o rendere gratis GUARDATI ATTORNO? - cambia il ritmo di ogni turno (Luca, dopo averci giocato)
14. [operatori] Esploratore e telecamera (v0.40), in prova: tenerli o toglierli? Piazzarla a 1 o 2 azioni? - dalla v0.41 si sceglie dalla libreria (Luca, dopo averci giocato)
15. [operatori] Libreria (v0.41): quali operatori nuovi, uno alla volta. Va bene 5 per squadra, senza doppioni, e il computer a caso? - i posti vuoti della griglia aspettano (Luca e Nicholas)
16. [regole] Colpo passante, alle spalle e Medico (v0.42): vanno bene le condizioni scelte da Claude? Passante solo se il primo non e in copertura e non ha il giubbotto; alle spalle vale per tutti i ruoli; Medico +1 vita per azione - cambiano quanto durano gli scontri (Luca, dopo averci giocato)
17. [regole] Allarme, reazione e mosse da sbloccare (v0.49): vanno bene i numeri scelti da Claude? Barra da 14, un soldato alla volta con la reazione, il computer usa solo le mosse che hai sbloccato tu. Quali mosse aggiungere dopo, e a quante vittorie? - (Luca, dopo averci giocato)
18. [audio] Ripassata ai suoni della radio del menu (v0.59): tasti, manopole, levetta, sintonia, microfono. - "non sono male", ma si possono migliorare; lavoro da fare piu avanti, prima ci sono cose piu importanti (Nicholas)
19. [regole] Piani alti (v0.62, Favela), in prova: vanno bene i numeri scelti da Claude? Dall'alto +1 di gittata e niente riparo dalle casse per chi sta sotto; dal basso il bordo del tetto copre; per ora non si salta giu dal tetto. - numeri in `mappe/quota.gd` (Nicholas e Luca, dopo averci giocato)
20. [regole] Trincee (v0.63), in prova: vanno bene le regole scelte da Claude? La trincea copre dal terreno ma non dalla collina; feritoie dove si spara ma non si passa; filo spinato che ferma solo i passi; le casse di munizioni si rompono ma non esplodono. - (Nicholas e Luca, dopo averci giocato)
21. [regole] Gittate della v0.65, in prova: Cecchino 10, Pesante 7, gli altri 6 (Luca aveva detto 10-11 e 6-7). Granate e fumogeni si lanciano ancora a 5, i dardi del Medico a 5: allungare anche quelli? Il cecchino a 10 e troppo forte in Trincee? - numeri in `operatori/unit.gd` e `carte/carte.gd` (Luca e Nicholas, dopo averci giocato)
22. [audio] Voci (v0.66), in prova: quale voce o quale frase non convince, e se parlano troppo. In inglese Medico ed Esploratore sono ancora di una donna: tenerle o farle da uomo? - le frasi italiane stanno in `strumenti/voci_copione.txt`, quanto parlano in `REGOLE` di `audio/voci.gd` (Nicholas e Luca, dopo averci giocato)
23. [regole] Sopravvivenza zombie (v0.67), in prova: vanno bene i numeri scelti da Claude? 15 round, 4 colpi, 2 per ritrovamento, orda da 7, rialzo dopo 2 turni; per vincere basta che ne esca uno. Dopo: cooperativa, altre mappe, partita a oltranza col record. - numeri in `carte/zombie.gd` (Luca, dopo averci giocato)
24. [mappe] Ospedale (v0.68), in prova: vanno bene le scelte di Claude? Partenze nell'atrio e al pronto soccorso, nel tunnel valgono le regole della trincea, dalle vetrate si spara ma non si passa. Da decidere anche la **canzone** di Ospedale e Trincee: per ora suona quella del Magazzino. - pianta in `mappe/mappa_ospedale.gd` (Nicholas e Luca, dopo averci giocato)
25. [regole] Sopravvivenza zombie, vetri ferite e armi (v0.69), in prova: vanno bene i numeri scelti da Claude? 75% di tagliarsi sulle schegge, febbre dopo 4 turni, armi che si rompono o si scaricano, protezioni che reggono 3 morsi. - `carte/finestre.gd`, `ferite.gd`, `arsenale.gd` (Luca, dopo averci giocato)
26. [regole] Mostri della Sopravvivenza zombie (v0.71), in prova: vanno bene i numeri scelti da Claude? Boss ai round 6 e 12, cani in coppia, acido per 2 round, gonfio da 2 danni, 5 colpi a testa. Quali mostri aggiungere, togliere o cambiare? - tabella in `prova-luca/MORTI.md`, numeri in `carte/bestiario.gd` e `carte/zombie.gd` (Luca, dopo averci giocato)
28. [regole] Fisica che conta (idee scelte da Luca, 25/12): colpi mancati che proseguono, onda d'urto, crolli, fuoco che si allarga, acqua e corrente. Vanno bene i numeri di `docs/proposta-fisica.md`? Un colpo mancato puo ferire i compagni? Le corsie del Supermercato possono cadere? - non c'e ancora niente nel gioco, si comincia dopo il roster di armi (Luca e Nicholas)
