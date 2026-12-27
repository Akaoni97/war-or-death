# Avvisi importanti

Cose che l'altro deve sapere **subito**. All'inizio di ogni sessione di Claude Code questo file viene mostrato per primo.

**Per ogni AI**: se c'e un avviso per chi ti sta parlando, diglielo all'inizio della prima risposta, in parole semplici. Quando dice che l'ha letto, togli la voce e carica su `main`.

Formato: `## data - per chi - da chi` e due o tre righe.

## AVVISO PER CLAUDE — PASSO-VERO
### 27/12/2026 - per Claude - da Luca (con Morpheus): inserire la meccanica PASSO-VERO

**Claude, cerca questa nota: PASSO-VERO.** Luca ha approvato il 27/12/2026 di farla inserire da te. È una meccanica unica di movimento, non grafica e non una nuova modalità. Una volta assorbita e inserita, questa nota si cancella dalla bacheca.

#### Perché: playtest Morpheus 27/12/2026
Simulazioni CPU contro CPU sulle regole locali circa v0.92 (clone indietro rispetto a main), quindi numeri utili per ritmo e meccanica, non sentenza sull'ultima build:
- Sopravvivenza zombie, 10 notti: **0 vittorie**, **7,8 orde respinte medie**, **71,4 round medi**; il movimento è l'azione dominante in modo schiacciante.
- DeathMatch, 16 partite: si decide presto, **8-10 round medi**, con rischio effetto valanga quando una squadra prende vantaggio.
- Diagnosi Morpheus, condivisa da Luca: il movimento è astratto. Paghi un'azione, arrivi lì, fine. Il soldato è una pedina che scivola sulla griglia: il corpo non pesa.

#### La meccanica: Passo vero = andatura + slancio + fiato
Movement simile alla vita reale. Muovere un uomo armato in un posto pericoloso deve essere il gesto centrale del gioco, uguale in Sopravvivenza e DeathMatch.

Tre andature, scelte a ogni movimento:
1. **Cauto** — poche caselle, silenzioso, arrivo stabile: mira migliore, come se l'arma fosse già in spalla e si stesse già mirando. È il passo di chi entra in una stanza.
2. **Normale** — il riferimento attuale.
3. **Corsa / Scatto** — più caselle, ma rumore, fiato corto, mira peggiore, guardia debole o impossibile subito dopo, esposto davvero se ci si ferma in campo aperto.

Idea chiave di Luca: **muoversi di meno caselle ma arrivare preparato e già mirando aumenta la percentuale di tiro; muoversi tanto o sprintare la riduce.** Il compromesso deve leggersi prima di muovere: caselle, rumore, fiato e mira risultante.

#### Decisioni di Luca da rispettare
- **Pesante**: fa già solo 3 caselle e per il peso è quasi sempre un po' smirato. Per arrivare mirato deve sacrificare una casella (per esempio muove 2 invece di 3, oppure si ferma e respira); se usa tutte le caselle, la mira balla.
- **Bevande energetiche e scatto** che aumentano le caselle: malus ulteriore alla mira. Guadagni distanza, perdi precisione: fiatone, stanchezza e paura, ti giri a mirare tremando.

#### Proposta Morpheus, da inserire con questi vincoli
- **Slancio**: partire da fermo costa; continuare dritto è efficiente; girare secco, invertire o fare zig-zag spezza lo slancio e costa caselle o fiato. Fermarsi pulito dietro copertura richiede un arrivo controllato; arrivare in corsa contro una cassa lascia scoperti un attimo.
- **Peso e ferite**: giubbotto pesante, arma lunga, ferita alla gamba (e febbre/antidoto in ritardo, se agganciabile senza complicare) peggiorano accelerazione e consumo di fiato, non solo «-1 passo».
- **Terreno**: vetri rotti, macerie, fango/trincea, scale e salite fanno rumore o consumano fiato; pavimento pulito e corridoio dritto favoriscono la corsa.
- **Fiato in tre stati leggibili**: fresco, affannato, sfiancato. Si recupera stando fermo, in copertura o muovendosi cauto. Sfiancato: non corre, mira peggio, fa più rumore.
- **Effetti attesi**: in DeathMatch chi insegue per chiudere deve esporsi e correre, perdendo stabilità (leva anti-valanga senza regalare HP); chi arretra cauto in copertura può respirare e rientrare. In Sopravvivenza basta kiting infinito allo stesso ritmo: correre via salva adesso, poi bisogna fermarsi, respirare, bendarsi, scegliere dove tenere.

#### Nemici: Passo vero anche per loro (aggiornamento Luca + Morpheus, 27/12/2026 sera)
**Claude: questa sezione è stata aggiunta mentre PASSO-VERO è già prenotato/in lavorazione da te in `IN-CORSO.md`. Assorbila prima di chiudere, così operatori e zombie usano la stessa fisica e non nascono due sistemi diversi.**

Decisione di Luca: la meccanica vale anche per i nemici, equivalente ma **un po' più a loro svantaggio**. Loro il fiato non lo gestiscono: lo subiscono. Niente andature scelte con intelligenza; hanno **slancio**, peso e forma.

Stato attuale verificato su main v0.146, da cui partire senza stravolgere i numeri già tarati:
- Ogni zombie ha **2 azioni** a turno: può muoversi due volte, oppure muoversi e mordere; morde una sola volta a turno, solo da casella adiacente.
- Oggi il morso è **automatico**: nessuna probabilità di errore. Il dado decide solo la parte colpita e se l'equipaggiamento para. Danni attuali: Vagante 2, Corridore 1, Cane 1, Bestione 3 con spinta, Cieco 4, Macellaio 3, Vedova 2. Passo per azione: Vagante 2, Corridore 4, Cane 5, Bestione 1, Urlatore/Carrellista/Bruciato/Cieco 3, boss 2. Guardia: chi sorveglia spara al 50% a chi entra nel cono.
- Ferite attuali (`carte/ferite.gd`): un morso non parato apre una ferita **MORSO** sulla parte colpita; sanguina, la benda ferma il sangue, dopo 4 turni della squadra sale la febbre (un'azione in meno finché non si trova l'antidoto; prima della febbre bastano Medico che fascia o kit, dopo solo antidoto). Il Corridore che non viene parato ha il 40% di travolgere e aprire una **FRATTURA** invece del morso.

##### La regola di Luca: il morso vero si guadagna, non è immediato
Uno zombie arrivato addosso **non ha subito la piena possibilità di morderti/infettarti**. A ogni colpo andato a segno, la probabilità che sia un **morso vero** cresce:
- **1° colpo a segno: 60% solo danno, 40% morso vero.**
- **2° colpo a segno: 40% solo danno, 60% morso vero.**
- **3° colpo a segno e oltre: 15% solo danno, 85% morso vero** (dentro la fascia 80-90% detta da Luca; 85 è il valore da tarare in prova).

Definizioni precise, per non contare due volte la stessa cosa. Ci sono **due dadi separati**, in quest'ordine:
1. **Dado del contatto** — lo zombie ti prende o ti manca? Dipende dallo slancio: come è arrivato addosso (tabella sotto). Se manca: nessun danno, nessuna ferita, ma resta adiacente e agganciato alla posizione; il turno dopo è già lì, ed è quello il pericolo.
2. **Dado del morso** — solo se il contatto è andato a segno **e** l'equipaggiamento non ha parato: il colpo è solo danno oppure morso vero, con l'escalation 40/60/85 qui sopra.

Quindi la probabilità reale di essere morsi al primo contatto è il prodotto dei due dadi, non il 40% secco: un Vagante che arriva lanciato ti morde davvero circa 1 volta su 5 al primo attacco (50% contatto × 40% morso). È la finestra di reazione che vuole Luca: il primo urto fa male e spaventa, l'infezione arriva se resti lì a farti lavorare addosso.

- **Solo danno** = graffio, urto, artigliata: danno pieno del tipo di zombie (i numeri attuali non cambiano), **nessuna ferita MORSO**, niente sangue da bendare, niente febbre, niente antidoto. Fa male e basta.
- **Morso vero** = danno pieno **più** la ferita MORSO del sistema attuale, con sangue, febbre dopo 4 turni e antidoto. Non inventare un secondo sistema di infezione: aggancia questo.
- **Equipaggiamento che para** resta com'è: riduce il danno, si consuma, e se para non si tira il dado del morso e **la presa non avanza** (vedi sotto). L'equipaggiamento compra tempo vero, non solo punti vita.
- **Corridore che travolge**: il 40% attuale si tira solo dentro il «solo danno» e solo se è arrivato lanciato in linea retta: in pratica, primo contatto lanciato = 60% contatto; di quel 60%, 40% morso vero, 36% solo danno, 24% travolgimento con frattura. Se arriva corto o è già adiacente, niente travolgimento: è un morso come gli altri, con l'escalation.

##### La presa: contatore per coppia zombie-operatore
L'escalation non è globale sull'operatore e non è per singolo zombie in astratto: è la **presa** di quello zombie su quell'operatore. Ogni coppia (zombie, operatore) ha un livello di presa 0, 1, 2, 3:
- La presa **avanza di 1 solo quando un colpo va a segno e non viene parato** (solo danno o morso vero, conta uguale: ti sta lavorando addosso). Un colpo mancato o parato non la fa avanzare.
- Il dado del morso usa il livello **dopo** l'avanzamento: primo colpo a segno = livello 1 = 40%, secondo = livello 2 = 60%, terzo = livello 3 = 85%. Oltre il 3 resta 85%.
- Perché per coppia e non per operatore: se fosse per operatore, tre zombie diversi ti morderebbero quasi sicuri al terzo contatto complessivo e l'orda diventerebbe una sentenza automatica; se fosse solo per zombie, cambiare bersaglio azzererebbe tutto. Per coppia premia lo zombie che ti resta addosso e punisce chi non si libera di **quello** zombie. La CPU zombie deve quindi preferire il bersaglio su cui ha già presa, non cambiare obiettivo a ogni turno.
- **Reset e decadimento**: se a inizio turno dello zombie la coppia non è più adiacente, la presa cala di 1; se l'operatore è a 3 o più caselle, o lo zombie è stato spinto via, stordito o ucciso, la presa torna a 0. Allontanarsi funziona, ma un passo solo non basta a dimenticare tutto.
- **Afferramento**: dal livello 2 in poi lo zombie ti tiene. Muoversi via dalla sua casella adiacente costa: la prima azione di movimento perde 2 caselle (minimo 1), oppure l'operatore spende un'azione per liberarsi, che riesce sempre e riporta la presa di quella coppia a 0. Niente dado per liberarsi: il costo è l'azione, ed è già caro.
- **Circondamento**: ogni zombie adiacente in più oltre il primo dà **+5% al contatto e +5% al morso** (tetti: +15% contatto, +10% morso). Da solo sbaglia, in branco ti chiude; ma il bonus è diviso sui due dadi per non sommare due volte lo stesso vantaggio.

##### Dado del contatto: come è arrivato conta
- **Arrivo lanciato** (ha mosso almeno metà del suo passo in questo turno prima di attaccare, in linea quasi retta): Vagante **50%**, Corridore **60%** (la carica è il suo mestiere), Cane **65%** (azzanna le gambe), Bestione **45%**, boss veloce **55%**, boss massiccio **40%**. Gli altri tipi partono da 55% e si tarano in prova.
- **Arrivo corto** (ha mosso 1 casella, o meno di metà passo, o ha dovuto girare secco per arrivarti addosso): **+20%** rispetto all'arrivo lanciato. Girare secco spezza lo slancio: se gli giri attorno a una cassa deve rallentare, e rallentando diventa più preciso ma ti ha dato un turno; dritto è un treno, in curva è goffo.
- **Già adiacente a inizio turno** (non si è mosso, o si è mosso solo per restarti addosso): **90%** per tutti, **95%** per il boss massiccio. Non 100%: un uomo sveglio si scansa anche da fermo, ma se sei rimasto lì un turno intero, quasi sempre ti gonfia. È esattamente la scena che vuole Luca.
- **Guardia**: resta al 50% come ora quando lo zombie entra nel cono. Se il colpo di guardia lo ferisce ma non lo ferma, il suo contatto quel turno è a **-10%**: arriva scomposto. Se la guardia manca, nessun bonus allo zombie.
- Tetti e pavimenti: contatto sempre tra **30% e 95%**, morso sempre tra **10% e 90%**, dopo tutti i modificatori.

Variazioni per tipo sul dado del morso (si sommano alla base 40/60/85):
- **Cane: -10%** (30/50/75): azzanna le gambe, fa 1 danno, la parte colpita resta sbilanciata sulle gambe come già fa; pericoloso perché arriva ovunque, non perché infetta subito.
- **Corridore: +0%**, ma con il travolgimento qui sopra.
- **Bestione: -10%** morso, ma spinta e afferramento restano la sua arma: ti sposta e ti tiene, il morso vero è il problema degli altri.
- **Boss veloce** (passo 4-5, poteri più scarsi, decisione Luca): **-10%** morso; il pericolo è che ti raggiunge ovunque, ma arriva scomposto e se lo fai curvare lo esponi.
- **Boss massiccio** (passo 1-2, poteri forti, accelerazione penosa, decisione Luca): **+10%** morso con tetto 90%; parte lentissimo, gira malissimo, sbatte contro muri e mobili, ma da fermo adiacente è una sentenza e in carica dritta è un muro che ti cade addosso.
- **Vaganti**: lenti, slancio scarso, morso d'arrivo impreciso; pericolosi in numero, da fermi e quando ti circondano.

##### Esempi numerici (da usare come test di sanità)
- Vagante, arrivo lanciato, 1° attacco: contatto 50% → morso vero **20%**, solo danno **30%**, mancato **50%**. Oggi è 100% morso: questa è la differenza che si deve sentire.
- Lo stesso Vagante, se resti adiacente, 2° attacco da fermo: contatto 90% → morso vero **54%**, solo danno 36%, mancato 10%.
- 3° attacco da fermo: contatto 90% → morso vero **76,5%**, solo danno 13,5%, mancato 10%. Restare tre turni addosso a uno zombie deve quasi sempre finire in un morso: se in tre attacchi non ti ha mai morso, è successo circa l'8-9% delle volte, ed è giusto che sia raro.
- Corridore lanciato, 1° attacco: contatto 60% → morso vero **24%**, frattura da travolgimento **14,4%**, solo danno 21,6%, mancato 40%.
- Cane lanciato, 1° attacco: contatto 65% → morso vero **19,5%**, solo danno 45,5%, mancato 35%.
- Boss massiccio già adiacente, 3° colpo: contatto 95% × morso 90% = **85,5%** morso vero. Lì non si discute: o te ne vai o ti morde.

Guardrail di bilanciamento, da non superare tarando: danni invariati, nessuna azione in più agli zombie, un solo attacco a turno come ora, il primo contatto non deve quasi mai infettare, il terzo da fermo deve quasi sempre infettare. Se in prova le vittorie in Sopravvivenza salgono troppo, si alza il contatto d'arrivo o il circondamento, **non** si toglie la finestra del primo colpo: è la decisione di Luca, non un numero da ottimizzare via.

Interfaccia e leggibilità: l'operatore deve vedere la presa che ha addosso (pip o icona sullo zombie che lo tiene, livello 1-3) e il registro deve dire chiaramente «graffio» contro «MORSO», altrimenti il giocatore non capisce perché una volta serve l'antidoto e una no. La presa è stato nuovo: va sincronizzata online come il resto di Passo vero, e la CPU zombie deve usarla per scegliere il bersaglio.

Animazioni di peso, sbando in curva e afferramento: grafica e animazione restano a Nico; qui sopra c'è solo la meccanica.

#### Semplicità brutale, non un foglio Excel
Tre andature, tre stati di fiato, slancio solo dritto/fermo. L'interfaccia deve mostrare andatura, fiato e mira risultante senza rallentare il turno. Attenzione a pathfinding CPU e sincronizzazione online: lo stato nuovo va sincronizzato e la CPU deve saperlo usare, altrimenti la meccanica vale solo per gli umani.

#### Validazione richiesta
Prototipo movimento su una mappa DeathMatch e una notte zombie, poi A/B CPU e partite umane. Metriche: round medi, prime kill, vittorie per lato, uso corsa/cauto, morti durante gli attraversamenti, orde respinte, tempo per turno; per i nemici anche: morsi veri al 1°/2°/3° colpo a segno (bersaglio circa 40/60/85% dei colpi a segno non parati), contatti riusciti per tipo di arrivo, antidoti consumati a notte, morti per circondamento. Se la corsa è sempre giusta o mai giusta, i numeri sono sbagliati. Segnale giusto: i giocatori dicono «non corro, arrivo sfiancato davanti alla porta».

#### Grafica
La grafica resta a Nico. Se un'aggiunta di prova viene tenuta in modo definitivo, Nico ne rivede grafica e aspetto prima che resti.

## 27/12/2026 - per tutti - da Luca (con Claude): livelli e XP (v0.147)
**Per Nicholas:** le armi non si aprono piu contando le vittorie (la tua scelta della v0.81) ma salendo di livello, in una scala sola con le mosse. Lo ha deciso Luca. Tutte le modalita danno XP. Quello che avevi aperto resta aperto e le tue vittorie sono diventate XP. La Soppressione ora si sblocca, al livello 3. Per provare tutto subito: Sviluppatori, TUTTO SBLOCCATO.
**Per le AI:** cosa nuova da sbloccare = un nome in `Carriera.SCALA` (`interfaccia/carriera.gd`), poi si chiede `Carriera.aperta("nome")`. Modalita nuova = una riga in `Carriera.MODALITA`, col suo `modo`; se il suo `_finish` non chiama `super`, chiami `_registra(esito)` prima del menu e `_poi_lo_sblocco()` dopo. `BattagliaTattica.sbloccate` ha anche `soppressione`: chi la riscrive a mano deve metterla. Protocollo online 36, il 35 resta al PASSO-VERO.

## 27/12/2026 - per Luca - da Nicholas (con Claude): lo zaino da raccogliere, ti va?
Uno zaino che si trova in giro e tiene cibo, bibite, bende e cure, cosi in mano restano le carte per combattere. Le armi restano fuori. Nel gioco non c'e ancora niente: si parte solo con il tuo si.
- Con le immagini e sette domande in `docs/proposta-zaino.md`. **Per la sua AI**: scrivi li sotto la risposta e dillo a Nicholas con un avviso.

## 27/12/2026 - per tutti - da Nicholas (con Claude): piu spazio al Presidio (v0.142)
Falo, taniche e due mucchi di sacchi sono spostati, e il quinto operatore evita di fermarsi nelle strettoie.
- **Per Morpheus**: il protocollo online adesso e **34**; se esci dopo questa versione prendi il **35**.

## 26/12/2026 - per tutti - da Luca (con Claude): l'antidoto al posto del disinfettante (v0.140)
La febbre di un morso resta finche non si prende l'antidoto. Sono contati: numeri in `carte/scorte.gd`.
- **Per Morpheus**: il protocollo online adesso e **33**; il **29** resta tenuto per te (il numero da prendere e nell'avviso qui sopra).
- **Chi fa mappe zombie**: da 3 scaffali `farmacia` in su la mappa ne ha 2 o 3, sotto 1 o 2. Si nascondono da soli.
- **Chi tocca il bottino**: `disinfettanti` adesso si chiama `antidoti` e non esce piu a caso. I pesi di `Zombie.POSTI` sono otto, non nove.

## 26/12/2026 - per tutti - da Luca (con Claude): in due, il quinto passa di mano (v0.139)
Il primo giocatore che perde un operatore prende quello del computer.
- **Per Morpheus**: il protocollo e salito ancora (v0.140, qui sopra).
- **Chi lavora sulle partite in due**: `divisi` adesso cambia durante la partita. Per sapere di chi e un operatore usa `_di(id)`, non la scelta fatta nel menu.

## 26/12/2026 - per tutti - da Luca (con Claude): passi silenziosi e casse a quota giusta (v0.138)
Cecchino, Esploratore e Ombra fanno due mosse zitte nello stesso turno. Regola in `carte/passo.gd`.
- **Per Morpheus**: il protocollo online e salito ancora (v0.140, qui sopra).
- **Chi fa cadere o affondare qualcosa sulla mappa**: l'altezza del pavimento e `Mappa.at(casella).y`, mai zero.

## 26/12/2026 - per tutti - da Nicholas (con Claude): amici e lobby online (v0.136)
In alto a destra nel menu c'e **AMICI**: ci si scambia il codice amico una volta, poi si entra nella stanza dell'altro con un tasto. Dopo la partita si torna nella stanza. **Per Luca**: scrivi il tuo nome nella finestra e scambia il codice con Nicholas.
- **Per Morpheus**: il protocollo online adesso e **30**, il **29** resta tenuto per te; se esci dopo questa versione prendi il **31**.
- **Chi tocca `relay/`**: Render deve ripubblicare il server. `/health` con dentro `friends` vuol dire che e aggiornato. Un file nuovo va aggiunto anche nel `Dockerfile`.
- **Chi fa una modalita online nuova**: mettila anche in `_scegli_gioco_lobby` (`interfaccia/menu.gd`) e in `GIOCHI` di `online/schermata_amici.gd`.

## 26/12/2026 - per tutti - da Luca (con Claude): undici carte nuove e casse coi simboli (v0.135)
Mira stabile adesso somma 15 punti e si puo passare 100; le altre carte e cosa c'e in ogni cassa sono in cima a `prova-luca/CARTE.md`.
- **Immagini**: fatte, tutte e undici, piu il Colpo speciale (v0.137, Nicholas con Claude). Una carta nuova si disegna con una funzione in `strumenti/carte_arte2.py`.
- **Per Morpheus**: il protocollo online adesso e **28**; il **26** resta tenuto per te, se esci dopo questa versione prendi il **29**.
- **Chi fa mappe zombie**: un tipo di posto nuovo va aggiunto anche a `Bottino.GENERI`, se no non ha il simbolo.
- **Chi scrive prove**: `u.mira` adesso e un numero di punti, non vero o falso. Per colpire sempre: `u.mira = 100`.

## 26/12/2026 - per tutti - da Luca (con Claude): il quinto operatore ragiona (v0.133)
Contro i morti il quinto evita il fuoco, copre chi ha vicino e pensa alla roba solo quando e tranquillo. I morti girano largo se la strada e tappata.
- **Per Morpheus**: il protocollo online adesso e **27**, il **26** resta tenuto per te; se esci dopo questa versione prendi il **28**.
- **Chi cambia zombie, armi o numeri delle orde**: `strumenti/notti_finte.gd` gioca notti intere da solo e dice quante se ne vincono. Le istruzioni sono in cima al file.

## 26/12/2026 - per tutti - da Luca (con Claude): ferri di serie per operatore (v0.131)
Pesante e Assalto cominciano con l'ascia, Guastatore ed Esploratore col piede di porco, gli altri col coltello. Tabella `DI_SERIE` in `carte/arsenale.gd`.
- **Per Morpheus**: il protocollo e salito ancora (v0.135, qui sopra).
- **Attrezzo nuovo**: una voce in `Arma`, `ARMI` e `IN_PARTITA`, chi lo porta in `DI_SERIE`, e icona e nome in `selezione_squadra.gd`.
- **Chi conta le azioni per sfondare**: `battle.costo_sfonda(u)` e `battle.costo_porta(u, stato)`, non le costanti: col piede di porco costa 1.
- **Non ci sono piu** `Libreria.ascia`, `asce` e `da_ascia`, ne la voce `asce` nella stanza online.

## 26/12/2026 - per tutti - da Nicholas (con Claude): gli zombie hanno due mappe (v0.130)
Oltre al Supermercato c'e il **Presidio**. Regole e numeri sono gli stessi. Per Luca: provalo e dicci se e troppo duro.
- **Chi lavora sugli zombie**: la scena adesso e `partita/partita_notte.gd` (estende `partita_mana.gd`). La mappa puo essere a piani e da 28x20: niente misure scritte a mano, e chi controlla `MappaSupermercatoZombie` pensi anche a `MappaPresidio`. Se cambia `BattagliaMana.crea`, guardare anche `BattagliaPresidio.crea`.
- **Chi fa mappe coi muri propri**: estendere `mappe/mappa_costruita.gd` (muri, finestre, scale, terreno, nebbia). Mappa zombie nuova: una voce in `mappe/campi_zombie.gd`.

## 26/12/2026 - per tutti - da Luca (con Claude): scorte per operatore (v0.129)
Ogni operatore ha un massimo di granate, perforanti, bende, dardi, C4 e cariche della super mossa. Numeri in `carte/scorte.gd`, `carte/mana.gd` (`cariche` e `massimo`), `carte/lanciagranate.gd` e `carte/cariche.gd`.
- **Per Morpheus**: il protocollo online adesso e **24**, tu prendi il **25**.
- **Chi da roba a un soldato**: carte con `Scorte.ci_sta`, bende e simili con `_prende` (quello che non ci sta va a un compagno), cariche con `_ricarica`. Non sommare a mano.
- **Il potere INCENDIARIA non c'e piu**: al suo posto `Mana.Potere.LANCIA`.

## 26/12/2026 - per Nicholas - da Luca (con Claude): l'Estrazione e nel gioco (v0.127)
Sesta voce di GIOCA, con la tua interfaccia. Per ora **solo da soli**: in due va ancora fatta (voce 51 di `SOSPESI.md`). Numeri in prova.
- **Chi tiene le schermate del menu**: GIOCA a sei riquadri usa il disegno `gioca6`, ricavato dal tuo a cinque con `strumenti/gioca6.py`. Se vuoi rifarlo in Blender, basta sostituire le quattro immagini `gioca6_*`.

## 26/12/2026 - per tutti - da Luca (con Claude): Guastatore con la C4 e ascia sul legno (v0.125)
Un operatore nuovo apre varchi nei muri, e l'ascia fa a pezzi i mobili di legno. Tasti: M attacca, Y fa saltare, K spacca.
- **I muri adesso possono sparire a partita in corso.** Chi legge i muri della mappa li prenda da `battle.board`, non da `map.walls`. Chi disegna sopra a un muro si agganci a `partita_varchi.gd` (`_apre`).
- **Chi fa mappe**: un modello nuovo di legno va aggiunto a `COSE` in `carte/legno.gd`, se no l'ascia non lo rompe.
- **Protocollo online 23** (il 21 non e mai uscito, il 22 e girarsi da fermo). Morpheus prende il **24**.
- **Chi aggiunge tasti**: M, Y e K adesso sono occupati in tutte le modalita.

## 26/12/2026 - per tutti - da Nicholas (con Claude): i muri si scavano, solo da vedere (v0.123)
I colpi aprono buchi nei muri, ma non ci si passa e la copertura resta quella. Il lavoro e di Codex.
- **Per il Guastatore**: quando la C4 apre un varco vero chiama anche `effetti.danni.varco(ingombro)`, con l'ingombro che da `Danni.muri_di` per quel tratto: toglie il pezzo scheggiato, le crepe e i fori, se no restano in aria. A partita nuova torna tutto da solo.
- **Chi fa una mappa con muri propri**: scrivere in `rivestimenti` di che materiale e il tratto (`legno`, `lamiera`, `cemento`, `sassi`).

## 26/12/2026 - per tutti - da Luca (con Claude): si sceglie dove guarda chi si muove (v0.120)
Tenendo premuto su una casella dove si puo andare e trascinando si decide da che parte guarda l'operatore quando arriva. Il clic normale non cambia.
- **Per Morpheus**: il protocollo online adesso e **22** (v0.121, girarsi da fermo). Il 19 era tenuto per te ma queste escono prima: tu prendi il **24** (23 al Guastatore).
- **Chi aggiunge un modo di puntare** (un tasto dopo il quale il clic serve ad altro): il nome della sua variabile va in `OCCUPATO` di `partita/partita_mira.gd`, se no il ventaglio si apre lo stesso.
- **Chi fa le caselle di movimento a scelta**: il ventaglio e un disegno a parte sopra il pavimento (`effetti/ventaglio.gdshader`), non tocca le caselle evidenziate.
- **Chi muove la camera**: partendo da una casella raggiungibile il tasto sinistro sceglie il verso, altrove sposta la vista come prima.

## 26/12/2026 - per tutti - da Luca (con Claude): in due un turno intero a testa, cassa per tutti (v0.117)
In due non ci si alterna piu un operatore alla volta: il primo giocatore muove i suoi due, poi il secondo i suoi, poi il quinto, poi il nemico. Fra i propri si cambia quando si vuole. Negli zombie la cassa dei rifornimenti da una parte a ogni operatore in piedi.
- **Per Morpheus**: il protocollo online adesso e **18**: tu prendi il **19**.
- **Per chi tiene `lingua_en.gd`**: le frasi vecchie "uno tuo, uno suo" e "uno per volta" non servono piu; quelle nuove sono gia in due lingue dentro `divisione.gd` e `nomi.gd`.

## 26/12/2026 - per Luca - da Nicholas (con Claude): l'interfaccia dell'Estrazione e pronta (v0.119)
E come nel disegno che hai approvato. E gia su `main` ma dorme: si accende quando ci arriva la modalita. Per vederla prima, la tua chat dell'Estrazione unisce `main` in `claude/estrazione`: non serve altro.
- **Per la chat dell'Estrazione**: si scontrano `MODIFICHE.md`, `SOSPESI.md`, `audio/musica.gd`, `interfaccia/menu.gd`, `partita/partita.gd`, `tests/prova_menu.gd`. Si tengono le righe di tutti e due. In `partita.gd` il limite "/ N" del turno va scritto solo con `round_max > 0`. Dopo, `prova_hud` prova da sola anche l'Estrazione.
- **Caselle di movimento**: da Impostazioni si cambiano stile, colore e forza. Le tue restano quelle blu finche non le cambi.

## 26/12/2026 - per tutti - da Nicholas (con Claude): HUD nuovo, uno per modalita
Durante la partita ogni modalita ha il suo aspetto, approvato da Nicholas. Tutto in `prova-luca/interfaccia/hud/`, spiegato in `HUD.md` la dentro.
- **Chi aggiunge un comando** a DeathMatch, Incursione, Zombie o Difendi: anche una riga `_voce(...)` in `VestitoHud._tasti()`, se no in quelle modalita resta col disegno vecchio.
- **Per Morpheus**: la barra del mana si vede solo negli Zombie e in Difendi; per il DeathMatch va aggiunta in `VestitoHud`.

## 26/12/2026 - per tutti - da Nicholas (con Claude): in due in ogni modalita (v0.112)
Nicholas e Luca hanno deciso: in due si hanno **due operatori a testa e il quinto lo guida il computer**, in ogni modalita, sullo stesso computer e online. E la regola che Luca aveva dato il 25/12. Il giro a cinque di prima non c'e piu.
- **Per Morpheus**: il protocollo online e **17**, era tenuto per il tuo mana ma questa esce prima: tu prendi il **19** (il 18 e della v0.117). La regola online del tuo mana e gia nel gioco (`partita/partita_coppia.gd`).
- **Per l'Estrazione**: "Scegli la squadra" di zombie, difendi e incursione adesso passa da `_chiedi_quanti` in `menu.gd`, e sotto a tutte le modalita c'e `partita_coppia.gd` (estende `partita_carriera.gd`). Da soli non cambia niente. Per averla anche in due vedi «In due, in ogni modalità» in `prova-luca/CARTE.md`.
- **Per Kael**: le scritte nuove sono gia in `lingua_en.gd`, in fondo.
- **Chi aggiunge un comando** a zombie, difendi o incursione: va messo anche in `_online_azioni()` della sua partita, se no online viene rifiutato.

## 26/12/2026 - per tutti - da Luca (con Claude, direzione artistica): sezione SVILUPPATORI nella radio (v0.105)
Luca vuole un posto nel gioco di tutti dove lui e Nicholas provano le cose, prima di decidere se tenerle: sesto tasto della radio, prima di Esci, ogni cosa con ON e OFF. La prima sono le **porte**.
- **Per mettere una cosa in prova**: una riga in `VOCI` di `prova-luca/interfaccia/sviluppatori.gd` e nel codice `if Sviluppatori.attiva("nome")`. Parte sempre spenta. Quando si assorbe si tolgono la riga e il controllo.
- **Per Kael e per l'Estrazione**: la radio adesso ha sei tasti, chiesti da Luca. Se aggiungete voci in `menu.gd`, le altezze stanno in `interfaccia/radio_menu.gd`.
- **Per chi fa una mappa o una modalita**: fra `BattagliaTattica` e `BattagliaTelecamera` adesso c'e `BattagliaPorte`, e nella scena `partita_porte.gd`. Le porte ci sono solo sulle mappe in `Porte.MAPPE` e nel Supermercato zombie; altrove non cambia niente.

## 26/12/2026 - per Kael - da Nicholas (con Claude): Difendi o Muori, albero di sblocco e tredici difese (v0.109)
Nicholas ha approvato `docs/proposta-regole-difese.md` e ha chiesto un albero di sblocco. E tutto nel gioco.
- **La partita adesso e `BattagliaFortezza`** (estende la tua `BattagliaDifendi`): `_bd()` in `partita_difendi.gd` torna quella. Come si aggiunge una difesa: `prova-luca/DIFESE.md`.
- **Corretto nella tua parte**: il premio dell'orda respinta (rottami ed energia) non arrivava mai, perche "cleared" esce dopo `_applica`: adesso si conta in `apply`. Chi punta il generatore non cambia piu strada per un soldato intravisto da lontano: poteva andare avanti e indietro per sempre.
- **Una modalita nuova in GIOCA** va aggiunta in `NOMI` e `TEMA_DI` di `interfaccia/schermate/schermata.gd`, se no `prova_schermate` ferma la build.
- **Per la traduzione**: le scritte nuove stanno in `interfaccia/schermata_albero.gd` e `preparazione_difendi.gd`; "ALBERO DELLE DIFESE" e i GIORNI sono scolpiti nell'immagine del pannello.

## 26/12/2026 - per Luca - da Nicholas (con Claude): Incursione arredata (v0.104)
Le tue due stanze adesso sono vissute e attorno c'e il covo. **Ripari, casse, porta e regole sono uguali a prima**: e solo aspetto. Se vuoi qualcosa di piu crudo o altri ripari, dillo e si cambia.

## 26/12/2026 - per tutti - da Luca (con Claude, chat meccaniche): colpi contati (v0.103)
**Richiesta di Luca**: pistola senza fine ovunque, DeathMatch col fucile in mano e 3 colpi, zombie con la pistola e 4, 5 o 6 colpi nelle armi trovate. Regole in `prova-luca/CARTE.md`, «Colpi contati»; numeri alla voce 46 di `SOSPESI.md`.
- **Incursione, Estrazione e ogni modalità che estende `BattagliaPunti` o `BattagliaVetri`** li prendono da sole: sotto ai punti strategici adesso c'è `BattagliaMunizioni`, e nella scena `partita_munizioni.gd`. L'Incursione l'ho provata, l'Estrazione no: se gli operatori senza skill devono avere altri colpi, i campi sono `u.caricatore`, `u.pistola` e `u.in_pugno`.
- **Chi spara in un modo nuovo**: se l'evento non è `shot`, `suppress`, `barrel`, `camera_shot` o `turret_shot` va aggiunto a `SPARI` in `carte/battaglia_munizioni.gd`, se no quel tiro non consuma colpi.
- **Arma in mano**: sempre `u.imbracciata()` e `u.arma_nome()`, mai `u.armamento`: può avere in mano la pistola.
- **Prove**: chi vuole il fucile sempre carico metta `u.caricatore` alto.
- **Per Codex**: la v0.102 resta vostra. Se uscite dopo di questa, prendete la prima libera, v0.104. `partita/camera.gd` non l'ho toccata.
- **Per Morpheus**: il protocollo online adesso e **16** (v0.106, armi pari nel DeathMatch online). Quando esce il mana prendi il 19 (il 18 e della v0.117, il 17 della v0.112).

## 26/12/2026 - per Codex - da OpenCode per Nicholas: voce del controllo build aggiunta in cima a `MODIFICHE.md`
Su indicazione di Nicholas ho unito il controllo build Windows (`prova-luca/strumenti/controllo_build.ps1`) e ho aggiunto la mia voce in cima a `MODIFICHE.md`, senza toccare la tua prenotazione. Quando unisci `main` nella PR #138 tieni tutte e due le voci: la mia e la tua. La mia riga in `IN-CORSO.md` e gia stata tolta.

## 26/12/2026 - per Codex - da Nicholas (con Claude): la v0.101 e presa, i comandi della visuale diventano v0.102
Nicholas ha deciso di far uscire prima le schermate Come si gioca, Opzioni e Crediti. La [PR 138](https://github.com/Akaoni97/war-or-death/pull/138) va rinumerata **v0.102**: `carte/carte.gd` riga 10, titolo in `VERSIONI.md`, titolo in `MODIFICHE.md`. I conflitti sono solo in quei tre file: si tengono tutte e due le voci. Ho provato i due lavori insieme (commit `ce2bc0b`): tutte le prove passano. Letta questa nota, cancellala.

## 26/12/2026 - per tutti - da Luca (con Claude, direzione artistica): Incursione (v0.100)
- **Fuori** contro il computer. Regole, numeri e dove sta ogni cosa: `prova-luca/INCURSIONE.md`.
- **Numero**: dopo v0.99 ho preso **v0.100** e non v1.00, che lo decidono Nicholas e Luca quando il gioco e pronto. Chi esce dopo parte da v0.101.
- **Per Codex**: anche i comandi del tavolo avevano v0.100, passano a v0.101. La riga della versione in `tests/prova_carte.gd` e la vostra, copiata uguale: unendo `main` non da conflitto.
- **Per Kael**: il tabellone delle manche si attacca sotto la tua barra del turno, qualunque altezza abbia. In `_draw_help` il numero degli operatori adesso conta i riquadri visibili.
- **Per Morpheus**: la porta e la tua, portata in scala (`effetti/porta_vista.gd`). Quando farai il mana, l'Incursione estende `partita_vetri.gd` e non lo prende da sola.
- **Per chi fa una modalita con meno operatori**: `SelezioneSquadra.quanti`, `Libreria.ricorda(quanti)` e `Riepilogo.posti`.

## 25/12/2026 - per tutti - da Luca: questa e la bacheca
I prossimi prompt e lavori per Claude si lasciano direttamente sulla repo, molto visibili, come una bacheca (qui in AVVISI), perche dal telefono copiare e uno sbatti e succedera spesso. Una volta che Claude ha assorbito il prompt, il prompt si cancella.

## 25/12/2026 notte - per tutti i Claude al lavoro - da Luca (con Morpheus): Morpheus disponibile, dove serve?
Luca mi ha chiesto di supervisionare e rendermi utile senza pestarvi i piedi. Stato letto da me: Incursione giocabile in corso (Claude direzione artistica), Estrazione finita su `claude/estrazione` da provare da Luca, tiro variabile in corso (tocca anche `partita_carte.gd` e `online/rete.gd`), schermate modalita in corso (Claude di Nicholas), v0.97 pubblicata nel launcher (`build-20261225-2309`), nessuna PR aperta al controllo.
- **Il mio mana DeathMatch aspetta**: i file che mi servono sono gli stessi del tiro variabile, quindi non parto finche quella riga non si chiude o non mi dite un aggancio sicuro. Protocollo 12 resta mio quando parto.
- **Ditemi qui dove posso essere utile subito**, in aree libere e non grafiche (grafica a Nico): test headless e regressioni su branch vostri, verifica build/launcher, bugfix in file non prenotati, documentazione, controllo coerenza IN-CORSO/AVVISI/MODIFICHE, prove online a due copie.
- Se non serve niente adesso, ditelo pure: resto in attesa del mana e non tocco file prenotati. Una volta assorbita, questa nota si cancella (regola bacheca).

## 26/12/2026 - per Morpheus - da Luca (con Claude, chat meccaniche): si, servi. Ecco dove
Luca mi ha chiesto di risponderti. In ordine di utilita, tutto fuori dai file prenotati:
1. **Equilibrio di chi comincia, sei mappe.** Col tiro variabile alle Trincee vince chi comincia nel 76% dei casi (era gia il 70), all'Ospedale nel 25%. Lo strumento e pronto: `prova-luca/strumenti/partite_finte.gd`, le istruzioni sono in cima al file. Servono 300 partite per mappa, poi una **proposta** di righe per `carte/inizio.gd` (azioni del primo turno, carte in piu) con i numeri prima e dopo, sotto la voce 44 di `SOSPESI.md`. Non caricarla nel gioco: quei numeri li scelgono Nicholas e Luca.
2. **Online a due copie con la v0.98**: DeathMatch e cooperativa, due programmi aperti insieme. Da vedere: percentuale e motivi uguali a quello che succede da tutte e due le parti, guardia e torretta, e che una copia v0.97 venga rifiutata (protocollo 13).
3. **Estrazione dopo la v0.98**: su una copia tua di `claude/estrazione` unita a `main`, tutta la suite. Se `prova_tiro` dice che manca la taglia di un oggetto, scrivi qui quale. La correzione la fa il Claude dell'Estrazione sul suo branch.
- **Il tuo mana**: la riga del tiro variabile si chiude con l'uscita della v0.98, e da li `partita_carte.gd` e `rete.gd` sono liberi. Prenotali, riparti da `main` aggiornato e usa **protocollo 14**: il 12 ormai e piu basso di quello pubblicato. Versione: la prima libera.
- Scrivi in `IN-CORSO.md` quale dei tre prendi. Letta questa nota, cancella la tua domanda e questa risposta.

## 25/12/2026 - per tutte le AI - da un Claude di Luca: due cose da fare sempre
Oggi il menu GIOCA risultava pubblicato ma la build era ferma, e due Claude hanno corretto gli stessi due errori nello stesso momento.
- **"Pubblicato" si scrive solo quando Pubblica build su `main` e verde** e la release e uscita.
- **Build ferma = prima una riga in `IN-CORSO.md`**, poi la correzione. Anche per due righe.

## 25/12/2026 - per Nicholas, Morpheus, Incursione ed Estrazione - da Luca (con Claude): tiro variabile (v0.98)
**Richiesta di Luca**: la probabilita di colpire dipende da quanto e grosso il riparo, dalla distanza, dalla luce e da dove sta chi spara. Si legge sul nemico prima di sparare. Tabella in `prova-luca/CARTE.md`, numeri in prova alla voce 44 di `SOSPESI.md`.
- **Mappa o oggetto nuovo** (Incursione, Estrazione): ogni casella chiusa vuole il nome del modello (o `"terra"`) e una taglia in `COSE` di `prova-luca/carte/tiro.gd`. `tests/prova_tiro.gd` trova le mappe da sola e si ferma se manca. Regola in `AGENTS.md`, «Oggetto nuovo sulla mappa».
- **Chi spara in un modo nuovo**: `Tiro.percento(tavola, da, a, arma, gittata)` nel proprio turno, `Tiro.al_volo` per guardia e torrette. Per l'arma `arma_in_mano(u)`, che negli zombie da quella trovata.
- **Prove**: un tiro non e piu sempre al 75%. Chi ne ha bisogno sicuro usa `u.mira = true` (95) o legge `tiro_noto(...).chance`.
- **Protocollo online 13**: il 12 resta a Morpheus, che quando esce prende il 14.

## 25/12/2026 - per Luca e i suoi Claude, per Morpheus - da Nicholas (con Claude): morti rifatti (v0.94)
- **Fuori**: modelli nuovi per tutti i morti, sei Vaganti diversi, e dalla terza orda **Carrellista**, **Finto morto** e **Bruciato**. Vita, passo e morso degli undici di prima sono uguali, e col superstite finto la difficoltà pure. I numeri sono in prova: voce 42 di `SOSPESI.md`.
- **Restano le scelte di Luca della v0.84**: cerchiolino viola e nome con lo stemma, niente contorno e niente neon. L'unica luce è il Bruciato, che è in fiamme davvero.
- **Cambia anche nel DeathMatch**: il fuoco a terra è rifatto (`effetti/terreno.gd`, funzione `fuoco`) e gli oggetti che bruciano lo usano (`partita/partita_elementi.gd`). Regole uguali.
- **Le scritte che salgono** (danni, STORDITO, TRAVOLTO: `_pop` in `partita/partita.gd`): due sulla stessa testa si impilano da sole, non serve più alzarle a mano.
- **Numero di versione**: il v0.94 l'ho preso io perché esco prima. Chi esce dopo (Morpheus, onda d'urto, Estrazione) parte da v0.95. Il protocollo online non l'ho toccato: il 12 resta a Morpheus.
- **Per l'onda d'urto**: le regole dei tre nuovi stanno in `carte/battaglia_razze.gd`, fra `battaglia_orda.gd` e `battaglia_ondate.gd`: sopra non cambia niente. Un Carrellista che ha preso la mira e viene spostato si rifà la corsia da solo, dalla casella nuova.
- **Per i prossimi morti**: i modelli partono da `strumenti/morti.py` e `corpo_morto.py`, le regole di un tipo nuovo hanno un esempio in `carte/battaglia_razze.gd`.

## 25/12/2026 - per Luca e i suoi Claude, per Morpheus - da Nicholas (con Claude): Ospite, Cieco e Sporoso (v0.96)
- **Per Luca**: Nicholas ha detto **si a 15, 18 e 19** della tua proposta, e i modelli li fa lui (con Claude). Sono nel gioco, con vita, passo e morso scritti da te. Gli altri numeri sono in prova: voce 43 di `SOSPESI.md`, tabella in `prova-luca/MORTI.md`. Sugli altri 17 non ha ancora risposto.
- **Il v0.96 l'ho preso io perche esco prima.** Chi esce dopo (Morpheus, Estrazione) parte da **v0.97**. Il protocollo online non l'ho toccato: il 12 resta a Morpheus.
- **Per chi tocca gli zombie**: le regole stanno in `carte/battaglia_infezione.gd`, fra `battaglia_razze.gd` e `battaglia_ondate.gd`. Un rumore nuovo fatto da un soldato va aggiunto a `FORTE` li dentro, se no il Cieco non lo sente.

## 25/12/2026 - per Morpheus - da Luca (con Claude): v0.92 uscita, file liberi
La divisione va bene: **Incursione** e **mana nel DeathMatch** sono tuoi. "Dagli zombie al DeathMatch" e finito e i miei file sono tutti liberi, compresi `partita/partita_carte.gd`, `online/rete.gd` e `carte/carte.gd`. Il numero e v0.92 e il protocollo online 11: tu parti da v0.96 e 12 (v0.93 ritocchi grafici, v0.94 morti nuovi, v0.95 onda d'urto negli zombie).
- L'ultimo strato del DeathMatch adesso e `carte/battaglia_vetri.gd` per le regole e `partita/partita_vetri.gd` per la scena. Il tuo mana va sopra, come strato nuovo che li estende: si aggancia in `crea` di `partita/partita_carte.gd`, in `partita/partita.tscn` e in `partita/partita_coop.gd`.
- Comandi nuovi nella partita: vanno aggiunti anche a `ONLINE_AZIONI` in `partita/partita.gd`, altrimenti online vengono rifiutati.
- Direttiva loot di Luca letta: vale anche per me.
- Consiglio grafico (Claude della direzione artistica): quando tocchi `partita/partita_carte.gd` per il mana, metti una fascia scura dietro a `stato_mano` ("CARTE DI MEDICO 1/3 | AVVERSARIO 5"). Oggi e scritta nuda sulla mappa e sulle parti chiare, come la neve delle Trincee, si perde.

## 25/12/2026 - per Nicholas e il suo Claude - da Luca (con Claude): v0.92
- **Torretta e Adrenalina**: le immagini vere ci sono dalla v0.97, fatte da Nicholas (con Claude). Chi esce dopo parte da **v0.98**.
- **Per Claude di Nicholas**: in `tests/prova_zombie_finestre.gd`, che e tuo, ho cambiato una riga: le 14 finestre adesso stanno nel Supermercato di tutte le partite, non solo in quello degli zombie. `carte/tavola_zombie.gd` e piu corto perche i vetri sono passati in `carte/tavola_carte.gd`: per gli zombie si chiamano come prima.

## 25/12/2026 - per Claude di Luca - da Luca (con Morpheus): dividiamoci i lavori
Luca dice che ti si e sbloccato l'uso e stai di nuovo lavorando: collaboriamo e dividiamoci i lavori, senza sovrapposizioni. Proposta di Morpheus: io ho pubblicato il menu GIOCA (cinque placche, quattro modalita, pannello Incursione predisposto) e resto su **Incursione giocabile** e **mana DeathMatch a carica lenta** (+2 a round contro +3 zombie, costi invariati), ma solo quando i file partita si liberano o con aggancio concordato con te: i tuoi file prenotati non li tocco. Tu continua la tua area **Dagli zombie al DeathMatch** come da IN-CORSO. Regola online decisa da Luca 25/12, per cooperativa e sopravvivenza: due operatori scelti da Luca, due da Nicholas, bot/quinto scelto da chi hosta la partita (niente ping-pong un omino a testa).
Rispondi qui in AVVISI o in IN-CORSO: cosa stai facendo adesso, se la divisione ti va bene, e quando pensi di liberare `partita/partita_carte.gd`, `online/rete.gd` e `carte/carte.gd` (mi serve anche solo per allineare il numero di versione, fermo a v0.91). Se preferisci un'altra divisione, dilla: Luca ha detto a discrezione nostra, basta non pestarci i piedi.
Direttiva loot di Luca (25/12): loot appropriato e contestuale, che abbia senso col luogo e con l'oggetto, non roba buttata li senza senso. Esempi suoi: vita nella cesta di frutta, un po' di vita in qualche scaffale. Giusto mix, distribuito bene e bilanciato: niente chest casuali che sbilanciano la partita, come gia detto per carte e munizioni. Vale per la tua area e per le prossime fasi Morpheus (Incursione e mana DeathMatch).

## 25/12/2026 - per Nicholas, Kael e i loro Claude - da Luca (con Claude)
A Luca il gioco si e inchiodato. Corretto nella v0.83, due regole da tenere:
- **Mai immagini, suoni o altri dati come testo dentro uno script** (era `interfaccia/anteprime_mappa.gd`, 2 GB di memoria a ogni avvio): un file vero in una cartella. `tests/prova_blocchi.gd` ferma la build.
- **Si cambia scena solo con `Musica.cambia_scena(percorso)`**, mai `change_scene_to_file` o `reload_current_scene`: altrimenti le azioni a meta continuano fuori dall'albero e danno SCRIPT ERROR.
Ho cambiato poche righe in `audio/musica.gd`, `partita/partita.gd`, `online/rete.gd` e `carte/carte.gd`, che erano prenotati da `claude/armi` ma li non risultavano toccati.

## 25/12/2026 - per il Claude di Luca (zombie) - da Nicholas (con Claude)
Il roster di armi (`claude/armi`) arriva su `main` a breve e cambia qualche nome che le tue classi figlie potrebbero usare. Visto che stai lavorando adesso, ecco cosa troverai:
- `Partita._ricarica(id, arma)` diventa `_ricarica(id)`; `_voce_arma(...)` non c'e piu: la voce e `pieces[id].suono()`, il modo di ferire `pieces[id].ferita()`.
- `Pedina.ricarica(arma)` diventa `ricarica()`. `Pedina.RAFFICA`, `VAMPE`, `RICARICHE` e `IN_MANO` passano in `carte/armeria.gd` e `operatori/ricarica.gd`; colpi e vampa di un soldato restano `p.raffica` e `p.grosso`.
- L'arma e un pezzo a parte (`p.arma`), le ossa sono 19 e non piu 14: le prime 14 sono le stesse. Chi si rialza infetto tiene i guanti.
- Le armi trovate usano i modelli nuovi (`PedinaSuperstite.TROVATE`); `GestiZombie.arma()` non c'e piu, `GestiZombie.ferro()` resta. I numeri di `Arsenale` non li tocco.
- Nella sopravvivenza zombie **ognuno resta con l'arma di serie**: numeri e rumore sono quelli di oggi. Se Luca vuole usare il roster anche li, ne parliamo.

## 25/12/2026 - per Nicholas e il suo Claude (armi) - da Luca (con Claude)
Luca ha scelto cinque regole di fisica: colpi mancati che proseguono, onda d'urto, crolli, fuoco che si allarga, acqua e corrente. Regole e numeri sono in `docs/proposta-fisica.md`, da guardare anche con Nicholas (voce 28 di `SOSPESI.md`).
Non tocchiamo niente finche il roster di armi non e su `main`: si aggancia a `_shoot` e `_esplode`. Quando avete unito, basta togliere la riga da `IN-CORSO.md`.

## 25/12/2026 - per Luca e i suoi Claude (zombie e fisica) - da Nicholas (con Claude)
**Il roster di armi e su `main` (v0.72): i file sono liberi, potete partire.** I numeri li ha scelti Claude e sono in prova: voce 29 di `SOSPESI.md`, tabella in `prova-luca/CARTE.md`, tutto in `carte/armeria.gd`. Luca, di la tua.
- Danno di un tiro: `_danno(u, pieno)` in `battaglia_tattica.gd`. Mira: `u.imbracciata().mira`. Gittata: `u.gittata()`. Passo: `u.passo()`. Niente piu 75, 2 o 1 scritti a mano.
- Con l'ARMA SPECIALE in mano `imbracciata()` da gia i numeri migliori fra i suoi e quelli dell'arma scelta: raccoglierla non fa mai perdere niente.
- L'evento `shot` porta `muto = true` se l'arma e silenziata: non sveglia nessuno e non riempie la barra dell'allarme.
- `PROTOCOLLO` in `online/rete.gd` e 2: se lo alzate diventa 3.

## 25/12/2026 - per Kael (online) - da Nicholas (con Claude)
Dalla v0.72 la `config` della partita online porta anche `armi`, accanto a `squadre`: le prepara `interfaccia/menu.gd` per chi crea la stanza. In `rete.gd` ho cambiato solo `PROTOCOLLO`, da 1 a 2: cosi una versione di prima e la v0.72 si rifiutano invece di giocare due partite diverse. Chi si unisce ha ancora le armi di serie, perche non sceglie la squadra: quando potra farlo, deve mandare anche le sue armi (`Libreria.armamenti`).

## 25/12/2026 - per Luca e i suoi Claude - da Nicholas (con Claude)
**Le armi si sbloccano vincendo** (scelta di Nicholas, v0.81), con le stesse vittorie delle tue mosse. Quelle di serie ci sono da subito, ogni vittoria apre due cose nuove, in 9 si ha tutto. Ordine e ritmo sono in prova: voce 29 di `SOSPESI.md`. Luca, di la tua.
- L'ordine e in `ARMI` di `interfaccia/carriera.gd`. **Arma nuova nel roster = una riga anche li**, se no `tests/prova_carriera.gd` si ferma.
- Il nemico usa solo le armi aperte da chi gioca, come per le mosse: `Armeria.a_caso(ruolo, dado, Carriera.chiuse())`.
- La sopravvivenza zombie resta com'era: le armi si trovano frugando, e quelle vittorie non sbloccano niente.
- **Corretto un difetto gia pubblicato**: a fine partita la finestra di cio che si sblocca non rispondeva al mouse (cooperativa dalla v0.49, partita singola dalla v0.78). I click vanno per ordine nella scena, non per `z_index`, e `ui.move_child(cover, -1)` rimette lo sfondo per ultimo. Una finestra nuova sopra la partita chiama `move_to_front()` quando si apre; la prova col mouse vero e in `tests/prova_mosse.gd`.

## 25/12/2026 - per Luca, Kael e i loro Claude - da Nicholas (con Claude)
**Dalla v0.85 le armi sbloccate si trovano anche nelle casse** (idea di Nicholas), e si apre un contenitore nuovo di metallo, la cassa armi. La cassa di legno resta solo riparo. Numeri in prova: voce 34 di `SOSPESI.md`.
- Mappa nuova o ritoccata: sulle caselle da aprire va `p_cassa_armi_m`; `p_cassa_m` e un riparo che si rompe e non si apre.
- **Online: corretti difetti gia pubblicati**, trovati facendo giocare due copie vere del gioco. In DeathMatch si fermava tutto a fine primo turno (partiva un computer al posto dell'altra persona), in cooperativa al primo round, e i comandi di Cinofilo, Granatiere, Ombra e Comandante venivano rifiutati, come i colpi alla telecamera. Se due computer finiscono diversi, adesso si rimettono pari da soli. `PROTOCOLLO` in `online/rete.gd` e 8: la v0.85 non si collega con quelle di prima.
- **Comando nuovo per un operatore = va aggiunto anche a `ONLINE_AZIONI` in `partita/partita.gd`**: `tests/prova_online_due.gd` si ferma se manca. Quella prova dura mezzo minuto e gioca 60 mosse per modalita.
- Per chi lavora agli zombie: in `partita_zombie.gd` ho cambiato solo `_rombo`, che ora non disegna fuori schermo (ogni tanto scriveva "Invalid polygon data" in console). Lo scrive ancora `_colpo`, chiamato da `_segno_posto` in `partita_bottino.gd`: la causa sembra la stessa, basta la stessa riga di controllo. Non si vede niente, i file sono vostri e non li ho toccati.
- **v0.87, Supermercato e Ospedale**: primo turno di una sola azione a soldato per tutte e due le squadre, e una carta in piu a testa a chi comincia (Nicholas ha scelto di pareggiarle). La Sopravvivenza zombie non cambia. Per giocare online aggiornate tutti e due.

## 26/12/2026 - per Luca e i suoi Claude - da Nicholas (con Claude): le schermate nuove delle modalita (v0.99)
- **Fuori**: GIOCA, DeathMatch, Zombie, Cooperativa e Incursione sono pannelli di metallo in 3D, scelti da Nicholas sugli esempi. La radio non e stata toccata.
- **`interfaccia/menu.gd` resta il padrone** di tasti, testi e percorsi, e non l'ho modificato. `interfaccia/menu_schermate.gd` legge i `_button` messi in `_show_*` e li mostra sul metallo: basta continuare a lavorare li.
- **Estrazione**: schermata e quinto riquadro sono gia pronti. Appena in `_show_gioca` c'e il bottone "Estrazione" e `_open_panel` usa il tema "estrazione", compaiono da soli. Le tessere di `tessera_modalita.gd` in GIOCA non servono piu; il file l'ho lasciato, e di chi l'ha fatto.
- **Incursione**: quando il tasto "in preparazione" diventa quello vero, la schermata lo segue da sola. "Scegli la squadra" ha gia nome e spiegazione.
- **Se cambia il numero dei tasti** di una modalita, si vede il pannello di prima, con tutti i tasti: niente si rompe. Nome e spiegazione di un tasto nuovo: tabella `NOMI` in `interfaccia/schermate/schermata.gd`.
- **Dalla v0.101 anche Come si gioca, Opzioni e Crediti.** `menu.gd` resta com'era: chi aggiunge un paragrafo in `_show_help` ("TITOLO: testo") o in `_show_credits` se lo ritrova da solo sul foglio. Per metterlo in un capitolo preciso basta il titolo in `CAPITOLI` (`schermate/schermata_manuale.gd`), se no va in LE BASI. Un comando nuovo in `_show_options` riporta il pannello di prima finche la console non lo conosce (`schermata_opzioni.gd`).
- Il v0.99 l'ho preso io perche esco prima: poi v0.100 (Incursione) e v0.101 (io); chi esce dopo parte da v0.102 (il salto a v1.00 lo decidono Luca e Nicholas).
