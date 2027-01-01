# Il gioco: carte, vita per ruolo e scudo

Dal 22/12/2026 questa è **la** partita (scelta di Luca): si chiama **DeathMatch** (Nicholas) e nel menu e la prima voce. La partita base senza carte resta solo nel codice, sotto a questa. I numeri sono da rivedere dopo averci giocato.

## Estrazione (v0.127, idea di Luca, in prova)

Da soli o in due, negli Uffici di notte. Le rapine stanno nel **Bottino** (più sotto), che usa le stesse regole di base. Regole in `carte/battaglia_estrazione.gd`, tutti i numeri in `carte/estrazione.gd`, armadio in `carte/armadio.gd`.

- **Operatori**: cinque uguali, vita 6, passo 3 più quello dell'arma, nessuna specialità. Portano due armi buone e tre oggetti. La pistola di servizio c'è sempre e non occupa posto.
- **Colpi**: la pistola non finisce mai. Un fucile, portato o trovato, ha 5 colpi; ogni cassa militare ne dà 2, anche a tasche piene o a chi il fucile non ce l'ha ancora. Massimo 6. Con 3, come nel DeathMatch, nelle partite di prova portarsi il fucile da casa rendeva meno della pistola.
- **Giro**: si fruga (1 azione, il mobile dice cosa può dare), si trova la chiave o il codice vicino al centro (tre storie), si aprono quattro uscite, si esce (X, 1 azione). Nessun limite di round.
- **Armadio**: chi esce vivo tiene tutto, chi resta dentro perde tutto. Sta sul computer di chi gioca (`user://armadio_casa.cfg`). A schermo è **il Comando** (`interfaccia/preparazione_estrazione.gd` e `interfaccia/comando/`): armi al muro, roba sugli scaffali, brande in camerata, missione scelta in ufficio (la prima è a caso).
- **Nemici**: undici, vita 4, mira 10 punti sotto. Sette dietro porte chiuse (1 azione per sfondarle), due imboscati, due che cercano. Si sveglia un gruppo alla volta.
- **Partite di prova** (60 per riga, giocate dal computer, che gioca peggio di una persona): dritti all'uscita 100% con quasi 5 usciti su 5; frugando solo le stanze aperte 100% con 4,6; aprendo le porte chiuse 53% con 0,8; con le porte e i fucili portati da casa 70% con 1,1.

## Bottino (v0.187, idea di Luca, in prova)

Settima voce di GIOCA: tre rapine in fila, da soli o in due. Le regole sono quelle dell'Estrazione, più queste. Fila e valori in `carte/rapine.gd`, regole in `carte/battaglia_banca.gd`, un file di dati per colpo (`carte/{negozietto,supercolpo,banca}.gd`), mappe in `mappe/mappa_{negozietto,supercolpo,banca}.gd`.

| Colpo | Cosa apre la porta | Sacchi | Valore di uno | Guardie |
|---|---|---|---|---|
| Negozietto | chiavi | 3 | $ 150 | 6 |
| Supermercato | codice | 4 | $ 300 | 9 |
| Banca | combinazione | 5 | $ 600 | 11 |

- **Fila**: si apre il colpo dopo quando esce almeno un sacco. Quelli già fatti si rifanno e pagano ancora.
- **Porta dei soldi**: quello che la apre è in un posto a caso (1 azione, fa rumore, non apre le uscite). Gli scoppi non la aprono.
- **Breccia**: dalla porta di dietro, 2 azioni, senza cercare niente. L'allarme suona subito e i rinforzi arrivano un turno prima.
- **Sacchi**: uno a testa, 1 azione. Chi lo porta ha un passo e una tasca in meno. Chi cade lo lascia a terra: si riprende passandoci sopra, gratis.
- **Allarme**: al primo sacco. Si aprono le uscite, si svegliano tutti, arrivano i rinforzi a ondate da lati diversi.
- **Covo** (`carte/covo.gd`, `interfaccia/covo/`): rastrelliera, giubbotti e kit, bacheca dei colpi, soldi, mercato nero. È un armadio separato da quello dell'Estrazione. Si parte con $ 300; i sacchi già portati al Comando con la vecchia Banca passano qui a $ 600 l'uno.
- **Chi cade** perde il sacco e la roba addosso. Soldi in cassa e potenziamenti restano.
- **Mercato nero**: potenziamenti per operatore, a livelli, per sempre: mira +5% (250, 450, 700), vita +1 (200, 350, 550), passo +1 (500), silenziatore (600), danno +1 (900), azione in più (2000). In vendita anche armi e roba.
- **In due**: sullo stesso PC il covo è uno. Online ognuno veste i suoi dal proprio, sceglie il colpo chi ospita, i sacchi valgono per tutti e due.
- **Partite di prova** (giocate dal computer, che gioca peggio di una persona): negozietto 100% riuscite puntando a tutti i sacchi, 92% dalla porta di dietro; supermercato 85%, 97% coi potenziamenti; Banca 50%, 83% coi potenziamenti.

## In tre, e in quattro nel DeathMatch (v0.192, scelte di Luca, 29/12/2026)

- **In tre contro il computer, in ogni modalità**: sei operatori, due a testa, niente computer. Ognuno muove i suoi due, poi tocca al prossimo, poi al nemico. Nell'Incursione siete sei contro sei, in Cooperativa anche il nemico è in sei.
- **DeathMatch in quattro**: due contro due. Squadre da cinque: due operatori a testa e il quinto di ogni squadra al computer. **In tre**: uno ha una squadra intera, gli altri due si dividono l'altra allo stesso modo. Armi di serie per tutti.
- **Sullo stesso PC** si danno i nomi, si scelgono le due squadre e chi comanda chi; fra una squadra e l'altra lo schermo si copre. **Online** un codice solo, fino a quattro posti: chi ospita sceglie quanti siete e gira le squadre, e fa muovere i quinti. Se cade uno si fermano tutti, e il suo posto lo può riprendere solo lui.
- Quanti siete, chi comanda chi e da che parte sta: `partita/giocatori.gd`. Nelle divisioni il computer è il 9 (`Giocatori.COMPUTER`), prima della v0.192 era il 2.

## In due, in ogni modalità (v0.112, scelte di Nicholas e Luca, 26/12/2026)

- **Estrazione in due** (v0.163): sullo stesso PC l'armadio è uno; online ognuno veste i suoi dal proprio, chi ospita sceglie la missione e veste anche il quinto. Ognuno si riprende quello che ha vestito, i sacchi di soldi valgono per tutti e due (`partita/partita_spedizione.gd`, `carte/cpu_scorta.gd`).
- **Due operatori a testa e il quinto al computer.** Il primo che perde un operatore prende il quinto (`partita/eredita.gd`, v0.139). Vale in Cooperativa, Sopravvivenza zombie, Difendi o Muori, Estrazione e Incursione, sullo stesso computer e online. Nell'Incursione siete in quattro: due e due, senza computer.
- **Chi comanda chi** si sceglie prima di partire. Online lo sceglie chi ospita, insieme alla squadra. Il nome sta sul ritratto di ogni operatore.
- **L'ordine** (scelto da Luca, v0.117): il primo giocatore muove i suoi due, poi il secondo i suoi due, poi il quinto da solo, poi il nemico. A ogni round ricomincia il primo. Nel proprio turno si cambia fra i propri due quando si vuole. Dalla v0.168 (Nicholas) SPAZIO vuol dire "con questo ho finito" e porta al proprio soldato dopo; il turno passa all'altro solo quando chi gioca lo conferma, e fino ad allora si torna indietro. Chi resta senza operatori lascia andare avanti il compagno.
- **Difendi o Muori, di giorno**: niente turni, costruisce chi vuole con le stesse risorse, e PRONTI lo può dire uno qualunque dei due. Di notte un turno a testa.
- **Il quinto** nelle partite contro i soldati ragiona come il computer nemico; contro i morti ha la sua testa (`carte/cpu_compagno.gd`, v0.133): evita fuoco, acido e spore, soccorre, spara prima a chi sta per mordere, prende la cassa dei rifornimenti se è vicina, fruga un cadavere ogni due round, e per il resto copre il compagno più vicino e fa la guardia. All'Avamposto resta intorno al generatore. Quanto aiuta si misura con `strumenti/notti_finte.gd`.
- **Online**: le regole sono quelle di ogni modalità. I morti non viaggiano sulla rete: i due computer hanno lo stesso seme e li muovono uguali, e a ogni mossa si confrontano. Il quinto operatore e i soldati nemici li muove chi ospita. Le porte in prova online restano spente.
- **Dove**: un soldato alla volta e chiusura in `partita/partita_turni.gd`, fila dei turni, bordo e pulsante in `interfaccia/hud/turni_hud.gd`; turni in `partita/partita_coppia.gd`, sotto a tutte le modalità; finestre `interfaccia/scelta_giocatori.gd` e `interfaccia/divisione.gd`. Una modalità nuova che estende la catena di `partita_carriera.gd` li ha già: le serve solo passare da `Musica.in_due`. Se rifà battaglia e pezzi da sola, `_prepara_da_se()` deve dire di sì.

## Carte che potenziano e simboli del bottino (v0.135, richiesta di Luca, 26/12/2026, in prova)

Dati da Luca: +15 e +30 di mira anche oltre 100, un danno in più, più portata, cure da 1, 2 e 3, simboli al posto dei nomi. Gli altri numeri li ha scelti Claude (`SOSPESI.md` 54).

| Carta | Effetto | Azioni | Nel mazzo di squadra |
|---|---|---|---|
| Mira stabile | +15 al prossimo tiro: 65 diventa 80, 90 diventa 105 | 0 | 2 |
| **Occhio di falco** | +30 al prossimo tiro | 0 | 1, bordo d'oro |
| **Colpo pesante** | +1 danno al prossimo tiro, anche contro chi è al riparo | 0 | 2 |
| **Canna lunga** | +3 caselle di gittata al prossimo tiro | 0 | 2 |
| **Silenziatore** | il prossimo tiro non si sente | 0 | 1 |
| **Antidolorifici** | +1 vita a sé o accanto, non chiude le ferite | 1 | si trovano |
| Kit medico | +2 vita | 1 | come prima |
| **Kit chirurgico** | +3 vita, chiude ogni ferita | 1 | si trova, bordo d'oro |
| **Casco balistico** | +1 scudo | 1 | si trova |
| **Scarponi** | una casella in più a ogni movimento, fino alla fine | 1 | si trovano |
| **Razione** | +1 vita solo per sé. Chi la trova ferito la mangia subito, gratis. Due al massimo in mano | 1 | si trova |
| **Bibita energetica** | +2 caselle al prossimo movimento | 0 | si trova |
| **Nastro e attrezzi** | ferro consumato come nuovo; se no il giubbotto degli zombie; se no +1 scudo | 1 | si trova |

- Mira, danno, portata e silenziatore restano pronti fino al prossimo tiro, anche nei turni dopo. Le due mire non si sommano. Un tiro di guardia non le consuma, tranne il silenziatore. Oltre 100 non si sbaglia.
- **Simboli**: sopra ogni cassa c'è il simbolo di quello che contiene, il nome esce solo col puntatore sopra. Gli stessi in DeathMatch e zombie.

| Simbolo | Zombie | Dentro |
|---|---|---|
| Proiettili | casse militari | un'arma (60%) o 6 colpi; chi non ha armi trovate, sempre un'arma. Una volta su tre anche una carta da tiro |
| Croce | scaffale dei farmaci | 2 bende 34%, antidolorifici 22%, kit 19%, stecca 18%, kit chirurgico 7% |
| Gilet | armadietti | sempre un giubbotto, metà delle volte anche una protezione, un casco o gli scarponi |
| Mela | frutta, frigoriferi | razione 55%, bibita 27%, niente 18% |
| Chiave inglese | veicoli | ferro 32%, nastro 20%, colpi 18%, stecca 14%, silenziatore 12%, niente 4% |
| Cassa | casse di legno, scaffali, carrelli, scrivanie, casse del negozio | un po' di tutto, uguale per tutti: `Zombie.MISTO` |

- **DeathMatch**: infermeria Kit medico, uno su quattro chirurgico; vestiario anche casco e scarponi; armeria e rifornimenti anche le carte da tiro; il 35% delle carte trovate nelle casse miste è roba sparsa (antidolorifici, razione, bibita, nastro, casco).
- Le immagini vere ci sono dalla v0.137 (`strumenti/carte_arte2.py`, stesse luci e materiali di `carte_arte.py`), anche per il Colpo speciale.
- File: `carte/battaglia_potenziata.gd` (regole), `carte/potenziamenti.gd` (il computer), `carte/bottino.gd` (cosa c'è dove), `carte/icone_bottino.gd` e `carte/punti.gd` (simboli). Mappa zombie con un posto nuovo: una voce in `Bottino.GENERI`.

## Passo vero (v0.150, idea di Luca e Morpheus, in prova)

Vale per gli operatori in tutte le modalità, computer compreso. I conti stanno in `carte/andatura.gd`, i segni in `interfaccia/passo_vista.gd`. L'andatura si sceglie cliccando la casella, senza tasti in più.

| Andatura | Dove arriva | Mira | Rumore | Fiato |
|---|---|---|---|---|
| Cauto (tondo verde) | metà passo, per eccesso | +10 | mai | non costa |
| Normale | fino al passo pieno | 0 | come prima, secondo il ruolo | il secondo passo pieno del turno costa 1 |
| Corsa (frecce arancio) | 2 caselle oltre, 1 se la strada ha una curva | -10 | sempre | costa 1 |

- **Slancio**: di corsa si va dritto o con una curva sola, in piano. Con due curve, in salita o in discesa niente corsa. Il Pesante, chi ha un'arma pesante e chi porta il giubbotto prendono 1 casella di slancio in meno.
- **Dopo una corsa**: niente guardia in quel turno, e +10 a chi gli spara fino al suo turno dopo.
- **Fiato**: fresco; affannato (mira -5); sfiancato (mira -15, non corre, si sente a ogni passo che non sia cauto). Un turno fermo lo rimette fresco; un turno solo di mosse caute fa scendere di un gradino.
- **Pesante**: a passo pieno o di corsa altri -10. Una casella in meno e arriva mirato.
- **Scatto e Bibita**: chi usa le caselle che danno in più trema, altri -10.
- **Negli zombie**: gamba ferita, non si corre; busto ferito o febbre, la fatica conta doppio.
- La mira del passo resta fino alla mossa dopo o al turno dopo. I morti e il cane non hanno andatura.

### I morti: contatto, presa e morso

Vale in Sopravvivenza zombie e Difendi o Muori. Numeri e conti in `carte/presa.gd`, prova in `tests/prova_presa.gd`.

1. **Contatto**: il morto ti prende o ti manca (`SCHIVATO`: niente danno, ma resta lì). Chi arriva lanciato (almeno 2 caselle e metà del suo passo, tutte dritte) prende il 50% delle volte se Vagante, 60% Corridore, 65% Cane, 45% Bestione, 55% gli altri. Chi arriva corto o girando +20. Chi ti era già accanto a inizio turno 90%. Ferito arrivando -10. Ogni altro morto addosso allo stesso +5, fino a +15. Mai sotto 30 né sopra 95.
2. **Presa** (0-3, sta sull'operatore): sale di 1 al primo colpo non parato di ogni turno dei morti, chiunque lo dia. Cala di 1 se il turno dei morti comincia senza nessuno addosso; sparisce se il più vicino è a 3 caselle.
3. **Graffio o morso**: con presa 1 è un morso vero il 40% delle volte, con 2 il 60%, con 3 l'85%. Il graffio toglie la stessa vita ma non sanguina e non infetta.

- **Afferrato** (presa 2 o 3 e un morto addosso non stordito): 2 caselle in meno, minimo 1, e niente corsa. Con **C** ci si libera: 1 azione, riesce sempre, presa a zero. Anche abbattere o stordire chi tiene basta per muoversi.
- **Protezioni**: il colpo parato non fa salire la presa e non morde.
- **Corridore**: travolge e rompe un osso (40%) solo arrivando lanciato, e solo se il colpo era un graffio.
- **Bestione e Macellaio**: possono mancare e fanno presa, ma pugno e mannaia non infettano, come prima.
- **Orde**: dalla quarta in poi 2 vaganti in più (`carte/ondate.gd`), perché i morti infettano meno. In Difendi o Muori le orde restano com'erano.
- I danni non cambiano, l'attacco resta uno a turno. Chi muore sotto un morto che morde si rialza come prima. I morti preferiscono chi hanno già in presa.

## Bottino del DeathMatch (v0.152, in prova)

Richiesta di Luca (27/12/2026): molte meno scatole, in punti strategici ed equivalenti per le due squadre. Vale solo per il DeathMatch (da soli, in due, online). Numeri in `carte/casse_dm.gd`, regole in `carte/battaglia_deathmatch.gd`.

- **Due casse normali** in tutta la mappa, una per parte, verso il centro: ogni squadra ha la sua agli stessi passi dalla partenza. Danno la **stessa cosa** a chi le apre: una carta, oppure un'arma (una volta su tre) o un ferro, più 2 colpi e la roba del mestiere.
- **Dal round 4 cade la CASSA SPECIALE**, con la luce verde, una alla volta. Ricarica tutta la squadra come prima, dà **+2 colpi a ogni fucile** e **una carta forte** a chi la apre (Piastra, Giubbotto, Perforante, Granata, Mira fine o Kit chirurgico); a mano piena va al compagno più vicino che ha posto.
- **La prossima la chiama il rumore**: dopo che è stata aperta, quando la barra dell'allarme è piena ne arriva un'altra, almeno 3 round dopo. Finché ce n'è una in campo la barra non conta. Chi gioca zitto non ne vede altre.
- **Arma speciale**: una sola, round 3, al centro.
- Cassa e arma speciale cadono alla stessa distanza dalle due partenze (1 passo di differenza al massimo, 2 nelle Trincee), mai a meno di 3 caselle da un soldato, e **all'inizio del turno di chi va secondo**: cadendo in quello di chi comincia, l'arma la prendeva quasi sempre lui (71 volte su 100).
- Non ci sono più: rifornimenti ogni 5 round, casse dell'allarme, infermeria, armeria, vestiario, cassette e nascondiglio. Gli zaini di chi cade restano.
- Computer contro computer, 352 partite: chi comincia vince il 49% (prima 46%), il blu il 52%, 10 round a partita, metà dei colpi con la pistola (prima il 54%). Per mappa ballano di più: chi comincia vince il 70% nelle Trincee e il 26% in Ospedale, su 45 partite l'una (prima 60% e 33%).

## I pacchetti zombie (v0.181, regole di Luca)

Tre mappe in fila, cinque ondate l'una, il mercato in mezzo. Mappe, storia, ondate, boss e prezzi stanno in `carte/campagna.gd`: un pacchetto nuovo è una voce in `BLOCCHI`.

- **Soldi, a testa**: 3 a chi dà l'ultimo colpo a un morto, 9 per un boss, 3 a tutti quelli in piedi per ogni ondata pulita. A uscita aperta non si guadagna più.
- **Carte forti**: tre in tutto a ogni mercato, una a testa, solo per chi ha ucciso almeno quanto il terzo sulla mappa appena finita. Mirino tarato (+20%) 26, Sangue freddo (+1 azione) 32, Munizioni pesanti (+1 danno) 30, Silenziatore 24. Restano fino alla fine del pacchetto.
- **Base, per tutti**: Pelle dura (+2 vita) 12, Gambe buone (+1 casella) 12, giubbotto 10, carte 8, antidoto 6, colpi 6, benda 3.
- Finito il pacchetto si riparte da zero.

## Punti strategici (v0.89; dalla v0.152 non più nel DeathMatch)

Idea di Luca: certe cose stanno sempre nello stesso posto, così conviene girare. Ogni mappa poteva avere i suoi, in proporzione al luogo. Dalla v0.152 valgono nella Sopravvivenza zombie; nel DeathMatch la regola c'è ancora ma nessuna mappa la usa (`Punti.DOVE` vuota).

| Punto | Cosa dà | Colore |
|---|---|---|
| **Infermeria** | sempre un Kit, uno su quattro chirurgico (v0.135) | verde |
| **Armeria** | sempre un'arma lunga tra quelle sbloccate; chi ne ha già due trova una carta d'attacco | arancione |
| **Vestiario** | Giubbotto, Piastra, Casco o Scarponi (v0.135) | azzurro |
| **Pronto soccorso** | cassetta sopra un mobile: +1 vita e ferma il sangue. Solo a chi serve | verde |
| **Nascondiglio** | la GAZZA, pistola d'oro. Uno a partita, fra due posti possibili | oro, solo quando ci si passa accanto |

- Aprire costa 1 azione, da accanto, una volta sola. Li usa anche il computer, che del nascondiglio non sa niente finché non ci passa.
- Le altre casse armi restano miste, come prima. I simboli sono anche sulla pianta, nella scelta della mappa. Il nascondiglio no.
- **Sopravvivenza zombie**: due casse militari, due armadietti coi giubbotti e la scrivania del capo ogni notte allo stesso posto; le altre due casse militari cambiano. L'infermeria sono gli scaffali dei farmaci.
- File: `carte/punti.gd` (dove e numeri), `carte/battaglia_punti.gd`, `carte/cpu_punti.gd`, `partita/partita_punti.gd`, `effetti/punti_vista.gd`; zombie in `carte/bottino.gd` (`FISSI`).

## Dagli zombie al DeathMatch (v0.92, in prova)

Richiesta di Luca: quello che è nato nella Sopravvivenza zombie ed è neutro vale anche qui, online e in cooperativa. Numeri scelti da Claude, voce 41 di `SOSPESI.md`.

- **Vetrine** (Supermercato, 14, alla pari): ci si vede e ci si spara attraverso, coprono come un muro, fermano i passi. **X** le rompe (1 azione, un po' di rumore: 1 tacca di allarme) o toglie le schegge (1 azione, in silenzio), **Z** le scavalca (1 azione). Sulle schegge 75% di tagliarsi: sangue come per una ferita. Le rompono anche tiri, soppressione, lanci e scoppi. Si possono sbarrare con una Barricata: tolte le assi, la finestra c'è ancora.
- **Ferri**: 15 volte su 100 una cassa mista dà un'arma da mischia al posto della carta, a chi non ne ha. Prende il posto del coltello, stesso tasto **K**.

| Ferro | Danno | Regge | In più |
|---|---|---|---|
| Piede di porco | 3 | sempre | rompe il vetro e toglie le schegge in una volta; porte a chiave e barricate con 1 azione |
| Mazza chiodata | 2 | 4 colpi | toglie un'azione al turno dopo |
| Ascia | 3 (erano 4 fino alla v0.155) | 2 colpi | spacca i mobili di legno |

- Di sorpresa +1, Ombra +1, col giubbotto 1 solo danno, come per il coltello.
- **Pallini**: un colpo a segno col fucile a pompa toglie 1 anche a chi sta attaccato al bersaglio, **amici compresi**, se chi spara lo vede e non è al riparo. Si legge prima di sparare.
- **Carta TORRETTA** (2 per mazzo, 1 azione): su una casella accanto, senza chiudere passaggi. A fine turno di chi l'ha messa spara un colpo al nemico più vicino entro 5 caselle: 60%, danno 2, 1 a chi è al riparo. Dopo 3 colpi se ne va. Vede per la squadra. Il nemico la toglie sparandole al posto del tiro, con uno scoppio, o da accanto con 1 azione (gratis il Genio). La vedono tutti.
- **Carta ADRENALINA** (2 per mazzo, gratis): un'azione in più, finché ne resta almeno una. Mai più di tre.
- **Rimasti solo agli zombie**: bende e ferite, protezioni, febbre, orde, radiosveglia. Sono cose da sopravvivenza.
- L'onda d'urto degli scoppi qui c'è dalla v0.73; nella Sopravvivenza zombie dalla v0.95.
- File: `carte/battaglia_vetri.gd` (regole), `carte/cpu_vetri.gd` (il computer), `partita/partita_vetri.gd` (comandi e scena), numeri in `carte/carte.gd`, `carte/arsenale.gd` (`IN_PARTITA`) e `carte/finestre.gd`.

## Tiro variabile (v0.98, idea di Luca, in prova)

Si parte dalla mira dell'arma e si somma quello che c'è fra chi spara e il bersaglio. La percentuale finale si legge sul nemico prima di sparare, con i motivi. Mai sotto 5 né sopra 96. I numeri sono tutti in `carte/tiro.gd`.

| Bersaglio | Somma | Con l'arma di serie (75) |
|---|---|---|
| Allo scoperto | +15 | 90% |
| Dietro cartone, stoffa o piante: nascondono, non riparano | 0 | 75% |
| Riparo **piccolo** (cassetta, barile, pallet, sacchi) | -5 | 70% |
| Riparo **medio** (cassa, jersey, scrivania, finestra, bordo di un tetto) | -20 | 55% |
| Riparo **grande** (muro, scaffale, furgone, container, trincea) | -35 | 40% |

| Distanza | Allo scoperto |
|---|---|
| A due passi (fino a 2 caselle) | 90% con ogni arma, 95% con pistole, mitra e fucili a pompa. Il riparo conta meno: +5, -5, -10 |
| Fino a due terzi della gittata | non cambia niente |
| Oltre | cala fino al limite della gittata, dove ogni arma sta fra 50 e 65%. Dietro un riparo la distanza pesa la metà |

- **Chi spara appoggiato a un riparo**: +10. Per questo lo stesso scontro non vale uguale per tutti e due.
- **Bersaglio in una zona buia** -15, **fumo** -15, **da un piano sopra** +5.
- **Guardia, reazione e torrette** partono dalla loro percentuale: chi corre allo scoperto non regala il +15, a due passi +20, al limite -15.
- **Fuoco incrociato**: il riparo non conta neanche per la mira. **Mira stabile**: +15 su tutto il conto, anche oltre 100 (v0.135; prima era 95% fisso).
- Il **danno** dietro un riparo resta ridotto (colonna «Riparo» delle armi), deciso da Luca il 26/12.
- Il computer usa gli stessi numeri, per sparare e per scegliere dove mettersi.

## Colpi contati (v0.103, richiesta di Luca, in prova)

La pistola non finisce mai, in nessuna modalità. I fucili sì. Numeri scelti da Claude dove Luca non li ha dati, voce 46 di `SOSPESI.md`.

| | Si comincia | Colpi del fucile | Dove se ne trovano |
|---|---|---|---|
| **DeathMatch**, cooperativa, Incursione | col fucile in mano, pistola nella fondina | **3**, al massimo 6 | ogni cassa armi +2 oltre a quello che c'è già; armeria e rifornimenti +3; un fucile trovato ne porta 3 |
| **Sopravvivenza zombie** | con la pistola | dentro l'arma trovata: **6** Assalto, Pesante, Comandante; **5** Medico, Genio, Esploratore, Cinofilo; **4** Cecchino, Granatiere, Ombra | casse militari, casse di legno, cadaveri: come prima |

- **Cosa consuma un colpo**: ogni tiro col fucile, anche di guardia, di reazione, di soppressione, a barili, telecamere e torrette. Coltello, granate e mettersi di guardia no. L'ARMA SPECIALE ha i suoi colpi.
- **A secco** tira fuori la pistola da solo; se trova colpi riprende il fucile da solo.
- **N** passa da un'arma all'altra, gratis; oppure un clic sull'arma di riserva, sopra alla valigetta chiusa o dentro a quella aperta: sotto c'e scritto quanto costa, o perche adesso non si puo. La pistola quando si vuole, da un fucile all'altro una volta per turno. Il passo resta quello del fucile: lo si porta lo stesso.
- I colpi sono del soldato: chi ha due fucili li usa per tutti e due.
- **Pistola di servizio** (DeathMatch): danno 2, 1 ai ripari, mira 65, gittata 4. A due passi è sicura, da 3 caselle in su è peggio di ogni fucile di serie. Una pistola scelta nell'ARMERIA o trovata prende il suo posto e tiene i numeri del roster.
- **A mano piena** le casse si aprono lo stesso, se mancano colpi: si prendono solo quelli.
- **A schermo**: sopra ogni operatore i proiettili accesi sono quelli rimasti, quelli spenti gli sparati. Il segno dell'infinito è la pistola.
- Il computer segue le stesse regole: spara di pistola quando fa quasi lo stesso, e a secco va a cercare una cassa.
- File: `carte/munizioni.gd` (numeri), `carte/battaglia_munizioni.gd` (regole), `carte/cpu_munizioni.gd`, `partita/partita_munizioni.gd` (targa e scena), `interfaccia/colpi_vista.gd` (i proiettili).

## Regole

| | Partita base | Gioco |
|---|---|---|
| Limite | 15 round | 30 round |
| Vita | 4 per tutti | Medico 7, Pesante 7, Assalto 6, Genio 6, Cecchino 5 |
| Scudo | no | Pesante 3. Si consuma prima della vita e non ricresce |
| Gittata (v0.65) | la stessa del gioco | la dà l'arma (v0.72). Con quella di serie: Cecchino 10, Pesante 7, tutti gli altri 6 caselle in linea d'aria |
| Carte | no | ogni operatore ha la sua mano, si trovano nelle casse |
| Medico | come gli altri | 3 dardi curativi, rianima i compagni |

- **Una mano per operatore:** 1 carta a testa all'inizio, massimo 3. Le usa solo lui. A turno non si pesca. Chi cade le lascia nello zaino.
- **Casse armi** (v0.85, scelta di Nicholas): contenitori di metallo già sulla mappa, segnati in giallo. Un operatore accanto spende 1 azione e trova 1 carta, a volte un'arma (più sotto, «Armi nelle casse»). La carta va a chi apre. Le **casse di legno** non si aprono: sono solo riparo, e si rompono. Ogni cassa vale una volta sola e poi resta vuota. L'avversario scopre che è vuota solo quando la vede.
- **Cassone del camion** (Magazzino, riga Q, 12-16): si attraversa da una testa all'altra. Le sponde fermano vista e colpi come un muro; dalle teste chi è dentro si vede e non ha riparo. Non si rompe.
- **Rifornimenti** (fino alla v0.150, adesso c'è la cassa speciale): ogni 5 round (inizio dei round 6, 11, 16...) arrivano 2 casse nuove, annunciate a tutti. Contengono solo equipaggiamento forte: piastra, giubbotto, perforante o granata. Cadono a distanza simile dalle due partenze e non chiudono mai un passaggio. Restano sulla mappa come riparo.
- **Zaino:** chi cade lascia a terra le sue carte. Chiunque, accanto, ne prende una con 1 azione. Eliminare un nemico non regala più carte.
- Mazzo di squadra di 30 carte, 2 copie per tipo (26 fino alla v0.91). Quando finisce si rimescolano le usate.
- L'avversario vede quante carte ha la tua squadra, non quali.
- **Costo delle carte** (v0.183, scelta di Luca): **mira e danno sono gratis** (Mira stabile, Occhio di falco, Perforante, Colpo pesante). **Granate, vita e protezioni costano 1 azione** all'operatore che le usa, anche Antidolorifici e Casco balistico, che prima erano gratis. Mira, Perforante e Colpo pesante si possono giocare tutte sullo stesso tiro (deciso da Luca il 29/12); le due mire insieme no. Restano gratis Scatto, Bibita, Canna lunga, Silenziatore, Adrenalina e Colpo speciale. Serve sempre almeno un'azione rimasta. Le altre costano 1 azione.

**Cinofilo, Granatiere e cassa speciale** (v0.79, in prova, numeri scelti da Claude: `carte/cane.gd`, `carte/lanciagranate.gd`)

- **Cane robot**: il Cinofilo lo mette a terra accanto con 1 azione. Vita 4. Non si comanda: a fine turno della sua squadra fa 5 caselle verso l'ultimo nemico a cui il Cinofilo ha sparato, se lo si vede ancora, altrimenti verso il più vicino in vista, e morde (75%, 2 danni). Senza nemici segue il Cinofilo. Fa scattare le trappole, non sanguina, non si cura con dardi e kit. Distrutto, ne arriva un altro dopo 3 round. Se resta in piedi solo lui la squadra ha perso.
- **Lanciagranate**: 1 azione al posto del tiro, gittata 7 in linea libera, anche dove non si vede nessuno. Un colpo per tipo all'inizio, al massimo 5 in tutto (v0.129). Esplosivo come la granata; incendiario come la molotov; stordente, 3x3: chi è dentro ha 1 azione in meno e perde guardia e reazione. Colpiscono anche i compagni.
- **Carta COLPO SPECIALE**: gratis, un colpo a caso al Granatiere ovunque sia. Quattro nel mazzo, solo se la squadra ha il Granatiere.
- **Cassa speciale**: quando e dove cade sta in «Bottino del DeathMatch». Con 1 azione ricarica tutta la squadra: un colpo per tipo al Granatiere finché ci stanno, 2 dardi al Medico, una C4 al Guastatore, la telecamera persa all'Esploratore, il cane al Cinofilo (vita piena, o subito uno nuovo).
- Nella Sopravvivenza zombie il cane e il lanciagranate non ci sono ancora.

**Ombra e Comandante** (v0.80, in prova, numeri scelti da Claude: `carte/ombra.gd`, `carte/comando.gd`)

- **Ombra**: vita 5, passo 4. **SPARISCI**, 1 azione: soldati e telecamere nemiche non la vedono fino all'inizio del suo prossimo turno, e quindi non le possono sparare, nemmeno di guardia. Si scopre subito se attacca (tiro, soppressione, coltello, granata, molotov) o se si ferisce. Chi le sta accanto la vede finche resta li, cane compreso; il drone la trova. Non puo sparire se in quel turno ha gia attaccato o se ha accanto un nemico in vista. Mentre e nascosta fa scattare trappole e rumore come tutti.
- **Coltello dell'Ombra**: 3 danni, 4 di sorpresa. Per gli altri sono 2 e 3.
- **Comandante**: vita 6, passo 3. **ORDINE**, 1 azione, una volta per turno: un compagno entro 3 caselle, anche dietro un muro, ha un'azione in piu in quel turno, quindi puo arrivare a tre. Vale anche per chi ha gia finito. Il tiro resta uno per turno. Non vale per il cane.
- Nella Sopravvivenza zombie non sparisce e non da ordini nessuno; il coltello dell'Ombra resta quello.

**Scorte** (v0.129, richiesta di Luca, 26/12/2026; numeri scelti da Claude, in prova: `carte/scorte.gd`)

Si comincia con poco, il resto si trova, e chi è del mestiere ne porta di più. Nel DeathMatch:

| Cosa | All'inizio | Massimo |
|---|---|---|
| Granate del lanciagranate | 3, una per tipo | 5 in tutto |
| Carta Perforante in mano | 1 garantita al Cecchino | Cecchino 3, gli altri 1 |
| Carta Granata in mano | - | Assalto e Granatiere 2, gli altri 1 |
| Carta Molotov in mano | - | 1 |
| Dardi del Medico | 3 | 5 |
| C4 del Guastatore | 2 | 3 |

- **Nelle casse**, oltre a quello che c'è dentro: nel 30% di quelle comuni, e sempre nell'armeria e nei rifornimenti, chi apre trova roba del suo mestiere. Granata al Granatiere, dardo al Medico, C4 al Guastatore, e al Cecchino la carta è un Perforante, finché ce n'è nel mazzo.
- Chi ha già il massimo di una carta pesca quella dopo; nel mazzo quella resta. Se è nel rifornimento, al suo posto c'è una piastra.
- In Estrazione e in Incursione le casse non danno scorte.

**Guastatore e ascia** (v0.125, idee di Luca, 26/12/2026; numeri in `carte/cariche.gd` e `carte/legno.gd`)

- **Guastatore**: vita 7, passo 3, Mulo di serie. **C4** (M), 1 azione: la attacca al muro che ha accanto, in silenzio. Due all'inizio, al massimo 3. **FAI SALTARE** (Y), 1 azione, anche nei turni dopo e da qualunque distanza: il muro sparisce, resta un varco da una casella e chi sta nelle due caselle a ridosso prende 3 danni, amici compresi. Lo sentono tutti.
- La fa saltare solo chi l'ha messa: se cade, resta attaccata e non scoppia più.
- Il nemico che la vede la **stacca** da accanto: 1 azione, gratis per il Genio.
- Non si sfondano i muri esterni, le porte, le vetrine, le barricate, i dislivelli e gli scaffali del Supermercato.
- **Ascia sul legno** (K, o clic sul mobile), 1 azione: tavoli, casse di legno, scrivanie, pallet e simili vanno in pezzi. Si passa, e il riparo non c'è più per nessuno. Riempie l'allarme di 1, negli zombie la sentono entro 6 caselle. Contro il legno non si consuma.
- **Si trova** come prima, oppure ce l'ha di serie chi la porta per mestiere (v0.131, qui sotto).

**Un solo medico per squadra** (Luca, 28/12/2026; in `operatori/libreria.gd`, `RAMI`)

- Soccorritore, Medico tattico e Medico sono i tre livelli dello stesso ramo: in squadra ne entra **uno solo**. Vale in ogni modalità in cui si sceglie la squadra, e anche per il computer.
- Nella scelta squadra, cliccare un altro medico lo **scambia** con quello che c'è. Una squadra salvata con più medici tiene il primo.
- Quanto curano: Soccorritore a mano **+2**, una volta per turno; Medico tattico con l'aura **+1** a turno; Medico **3 dardi da +2**.
- Gli altri rami avranno lo stesso blocco più avanti.

**Soccorritore** (v0.158, idea di Luca, 27/12/2026, in prova; numeri in `carte/soccorso.gd`)

- Primo livello del ramo dei medici (`docs/proposta-rami.md`). Vita 6, passo 3, Furetto di serie e le stesse armi del Medico.
- **Cura a mano** un compagno accanto: **+2 vita**, 1 azione, **una volta per turno**. Ferma il sangue; contro i morti i morsi restano. Il Medico a mano fa +1, senza limite.
- **Rialza** chi è a terra accanto a lui, come il Medico: 1 azione, 3 vita.
- Niente dardi, niente aura, niente scorte da Medico (bende in più, antidoto, morsi puliti), niente super mossa contro i morti.
- Se cade lui nessuno rialza più nessuno, come col Medico.
- Per ora è aperto a tutti: gli sblocchi dei rami arrivano dopo.

**Medico tattico** (v0.153, idea di Luca con Morpheus, 27/12/2026, in prova; numeri in `carte/soccorso.gd`)

- Vita 6, passo 3, Levriero di serie. Spara come tutti. Niente dardi, niente rianimazione, niente antidoto: quelli restano del Medico. Non ha super mossa.
- **Apri il kit** (T), 1 azione: si inginocchia e apre un **punto di stabilizzazione** di 3x3. A ogni inizio di turno della sua squadra, chi sta in una delle otto caselle attorno riprende **1 vita**, fino al suo massimo. Non attraverso i muri, non a se stesso, non al cane robot.
- Chi arriva nel punto aspetta il turno dopo. Il sangue si perde prima: chi sanguina va in pari, e continua a sanguinare. Morso, febbre e ferite restano.
- In ginocchio ha le mani occupate: non si muove, non spara, niente guardia, reazione, coltello o carte. **Rialzarsi** (T) costa 1 azione.
- Arrivato **di corsa** o col fiato corto comincia a curare un turno dopo. Lo dicono il tasto e la scritta sopra la testa.
- Il kit si vede a terra davanti a lui finché resta giù: è la cassetta che di solito ha sulla schiena.
- **Fa rumore** quando apre il kit e ogni volta che cura: entro 6 caselle il nemico sa dov'è, e i morti lo sentono.
- **Si interrompe** se lo spingono, lo afferrano, lo prende uno scoppio o uno stordente, o brucia. Un proiettile no. Per riprendere paga di nuovo l'azione.
- Il computer apre il kit solo senza nemici in vista e con almeno 2 vite da ridare attorno; se spunta un nemico si rialza. Intanto i feriti lo aspettano fermi.

**Ferri di serie** (v0.131, idea di Luca, 26/12/2026; in `carte/arsenale.gd`, `DI_SERIE`)

| Comincia con | Chi | A cosa serve |
|---|---|---|
| Ascia | Pesante, Assalto | danno 3 (5 ai morti), spacca il legno. Si rompe dopo 2 colpi ai nemici, 6 ai morti: poi coltello |
| Piede di porco | Guastatore, Esploratore | danno 3, non si rompe. Porta a chiave e barricata: 1 azione invece di 2. Vetro senza schegge |
| Coltello | tutti gli altri | danno 2, l'Ombra 3 |

- Dipende solo dal ruolo: uguale per tutte e due le squadre, computer e online compresi. Nella Sopravvivenza vale per i vostri.
- Una porta a chiave forzata fa lo stesso rumore dei calci. Le porte sono ancora nella sezione Sviluppatori.
- Nell'Estrazione nessuno ha ferri: si entra senza niente.
- Nella Città distrutta non c'è niente di legno da spaccare.

**Piani alti** (v0.62, scelta di Nicholas, in prova; Favela, Trincee e Ospedale, numeri in `mappe/quota.gd`)

- **Si sale dalle scale.** Tetti e passerelle sono caselle normali: ci si cammina, ci si copre, ci si trovano casse. Dal tetto non si salta giù.
- **Da lassù si vede oltre** muri e baracche, ma non proprio sotto la propria grondaia.
- **Sparare dall'alto** (un piano sopra): **+1 di gittata**, e casse e sacchi non riparano chi sta sotto. I muri sì.
- **Sparare dal basso**: chi sta sul bordo del tetto è in copertura.
- Coltello, cure, casse ed esplosioni non passano da un piano all'altro.

**Trincee, feritoie e filo spinato** (v0.63, mappa Trincee, in prova)

- **In trincea** si vede e si spara, e il bordo copre da chi sta sul terreno. Chi spara dalla cima della collina vale come tiro dall'alto: il bordo non basta. Si entra e si esce solo dalle scalette.
- **Feritoie e finestre**: la vista e i colpi passano, i soldati no. Riparano chi ci sta dietro, da tutte e due le parti. Coltello, cure ed esplosioni non passano.
- **Filo spinato**: non si attraversa, ma non ferma vista e colpi e non ripara.
- Rocce alte, cannone, tronchi, massi e cavalli di frisia non si rompono. Carro e casse di munizioni si; le munizioni non esplodono.

**Ospedale** (v0.68, in prova: nessuna regola nuova, solo quelle qui sopra)

- **Primo piano**: ci si sale dalle scale o dalle macerie di un crollo. Valgono le regole dei piani alti.
- **Tunnel**: è una trincea che passa sotto il cortile. Si entra e si esce dai gradini ai due capi e dal cratere a metà.
- **Vetrate**: sono feritoie. Si vede e si spara, non si passa. Il vetro va in pezzi, ma per le regole non cambia niente.
- Letti, barelle, tavoli operatori, vetrine, scaffali, banconi, monitor e sedie si rompono. Tenda, ambulanza, ascensore e pilastri no.

**Vista in avanti** (v0.39, scelta di Luca, in prova)

- Un soldato vede un cono di 120 gradi nella direzione dell'ultimo passo, senza limite di distanza; muri e fumo fermano la vista come prima. Chi è a una casella lo sente anche alle spalle.
- Camminando vede lungo la strada. Un nemico scoperto resta in vista fino a fine turno, finché qualcuno della squadra ha la linea libera verso di lui.
- **Guardati attorno (V):** 1 azione, vede in tutte le direzioni finché non si muove o finisce il turno. Poi resta girato verso il nemico scoperto più vicino, o com'era.
- Chi spara, lancia, cura o apre si gira verso quello che fa. Per sparare basta che il nemico lo veda un compagno e che ci sia la linea libera.
- La guardia spara solo a chi entra nel cono.
- Uno sparo da chi non è in vista non dice chi è stato: segna con "?" la casella da cui è partito.
- **Ultima posizione vista** (v0.48, richiesta di Luca): un nemico perso di vista lascia una sagoma dove era. Quando comincia il suo turno diventa "?", che si muova o no: il segno non fa la spia. Se la casella torna in vista e lui non c'è, il segno sparisce. Se se ne va da una casella che la squadra vede, il "?" resta fino alla fine del proprio turno.
- Fuoco e barricate si vedono solo se qualcuno li vede; una barricata vista resta segnata.
- Il computer segue le stesse regole. In 120 partite tra computer durata ed equilibrio restano quelli di prima.
- Per toglierla: `ATTIVA = false` in `carte/vista.gd`. Per renderla gratis: `GUARDA_COSTO = 0`.

**Coltellata** (v0.45, richiesta di Luca; numeri in `carte/coltello.gd`)

- A un nemico nella casella accanto, anche in diagonale, senza muri in mezzo. 1 azione, una volta per turno, non sbaglia.
- 2 danni; 3 se il bersaglio guarda da un'altra parte. Con il giubbotto 1. Lo scudo para come sempre.
- Non conta come tiro: sparo e coltello stanno nello stesso turno, in qualsiasi ordine. Si può usare anche senza sparare.
- Chi la prende si volta verso chi l'ha colpito. Non fa rumore e non apre ferite.

**Quadri elettrici e blackout** (v0.44, idea di Luca; numeri, posti e zone in `carte/quadri.gd`)

- Solo nel Magazzino. Capannone: sul muretto al centro, lato nord. Uffici: in corridoio. Piazzale: accanto al generatore, spegne i due fari.
- Da accanto, 1 azione: spegne o riaccende. Resta così finché qualcuno non lo tocca. Lo vedono tutti.
- Chi sta in una zona spenta si vede solo da 2 caselle o meno, anche dalla telecamera. Chi sta al buio vede normalmente chi sta alla luce. Il drone vede lo stesso.
- Il fuoco rischiara 2 caselle attorno.
- Non si spengono: corridoio (emergenza a batteria), server (gruppo di continuità), area di carico (lampione della strada).

**Colpo passante e colpo alle spalle** (v0.42, richiesta di Luca; numeri in `carte/passante.gd`)

- **Passante**: Assalto, Pesante e Cecchino. Se il primo è colpito in pieno (niente copertura, niente giubbotto), il nemico nella casella subito dietro perde 1. I tre devono stare in fila, dritta o in diagonale. Un muro in mezzo ferma il colpo, i compagni non si colpiscono.
- Vale anche con il Perforante, il fuoco incrociato, l'arma speciale e il tiro di guardia.
- Se dietro c'è un nemico nascosto, il gioco non lo dice prima.
- **Alle spalle**: +1 danno se il bersaglio non vede chi gli spara. Chi è attaccato ti sente, e chi si è guardato attorno ti vede. Con il giubbotto resta 1.

**Gli avversari** (v0.50, richiesta di Luca; nomi, testi e numeri in `carte/avversari.gd`)

- Dopo la mappa si sceglie contro chi si gioca. Vale anche in cooperativa. L'ultima scelta resta salvata; la prima volta è la Spetsnaz.
- Nessuno bara: stessa vita, stessa mira, e non sanno dove sono i nemici che non vedono. Cambia come ragionano.

| Livello | Squadra | Come gioca | Carte in più a testa | Vince contro il computer di prima |
|---|---|---|---|---|
| 1 | SWAT | in gruppo, un passo e poi di guardia; quasi metà delle volte un soldato spreca un'azione | 0 | 21% Magazzino, 31% Supermercato |
| 2 | GIS | si piazza al riparo prima di metà strada, con trappole e guardia, e aspetta | 0 | 36%, 41% |
| 3 | SPETSNAZ | corre al contatto con granate e coltello | 0 | 54%, 55% |
| 4 | SAS | trovato il nemico, i due più veloci girano larghi fuori vista | 1 | 55%, 66% |
| 5 | DELTA FORCE | tiene i posti buoni finché non vede, poi attacca tutta insieme lo stesso bersaglio | 2 | 78%, 69% |

80 partite per squadra e per mappa, con le regole della v0.49. Sulla Città, 24 partite: 33, 21, 71, 62, 62%: qui la GIS è la più debole e le altre tre sono alla pari. Sulla Cittadina, 16 partite: SWAT 19%, SAS 88%, Delta 75%; GIS e Spetsnaz non rimisurate dopo l'ultimo ritocco. Sono partite tra computer: contro una persona va provato.
- **Con le gittate della v0.65**, 40 partite per squadra e mappa, Magazzino e Supermercato: SWAT 35 e 32%, GIS 45 e 30%, SPETSNAZ 65 e 48%, SAS 70 e 60%, DELTA 72 e 62%. L'ordine resta lo stesso; su 40 partite il margine è di circa 15 punti.
- Finché GUARDIA e SOPPRESSIONE non sono sbloccate non le usa nemmeno il computer: SWAT e GIS nelle prime partite sono più deboli di così.

**La squadra** (v0.41, richiesta di Luca)

- Dopo la mappa si scelgono 5 operatori dalla libreria (`operatori/libreria.gd`), senza doppioni. L'ordine e quello dei posti in campo.
- Il computer ne pesca 5 a caso dalla stessa libreria.
- Operatore nuovo: le istruzioni sono in cima a `operatori/libreria.gd`. Quanti per squadra: `IN_SQUADRA` in `regole/battle.gd`.

**L'Esploratore e la telecamera** (v0.40, scelta di Luca, in prova)

- Dalla v0.41 si sceglie dalla libreria, come gli altri. Vita 5, movimento 4, gittata 6 con l'arma di serie. Porta una telecamera, una sola.
- **TELECAMERA** (T, 1 azione): si sceglie una casella libera accanto, poi da che parte guarda (otto versi). Vede un cono di 90 gradi fino a 8 caselle; muri e fumo la fermano.
- È come un omino fermo che guarda: apre la nebbia e mostra chi passa. Non spara e non fa scattare la guardia. Per sparare a chi vede lei, un soldato deve avere la sua linea libera e la gittata.
- Resta accesa anche se l'Esploratore cade. Non blocca il passaggio.
- L'Esploratore accanto la riprende con 1 azione e la può rimettere altrove.
- Il nemico la vede solo se qualcuno la guarda. La distrugge con un tiro (con la mira della sua arma, al posto del tiro del turno) o con granate e barili, anche propri. Distrutta è persa per tutta la partita.
- Numeri in `carte/telecamera.gd`. Per togliere soldato e telecamera: via la sua riga da `operatori/libreria.gd`.

**Le armi** (v0.72, richiesta di Nicholas; numeri scelti da Claude, in prova)

- 22 armi in sei famiglie, con nomi di animali dei nostri boschi. **Nessuna copia un'arma vera**: forme disegnate da noi, nessun marchio nelle scritte, suoni da registrazioni libere (`docs/CREDITI-AUDIO.md`).
- Si scelgono in SCEGLI LA SQUADRA: click sull'arma sotto ogni operatore e si apre l'**ARMERIA**. La scelta resta salvata. Chi non sceglie ha l'arma di serie, che vale come prima.
- **Si sbloccano salendo di livello** (v0.147, scelta di Luca; dalla v0.81 si contavano le vittorie): quelle di serie ci sono da subito, le altre 16 stanno sulla scala dei livelli con le mosse. Tutto il resto in **Livelli e XP**, qui sotto. Quelle chiuse hanno il lucchetto: nell'ARMERIA si guardano e si provano, in partita non ci vanno.
- Ogni ruolo porta solo alcune armi: le cinque pistole le portano tutti. Cinofilo e Ombra hanno di serie il LEVRIERO, Granatiere e Comandante il MULO. Ogni arma guadagna qualcosa e paga qualcosa rispetto a quella di serie.
- **Passo**: caselle in più o in meno per ogni movimento. **Mira**: probabilità di colpire prima di contare riparo, distanza e luce (più sopra, «Tiro variabile»). **Riparo**: danno a chi è in copertura.
- **Silenziata**: chi non ti vede non sente lo sparo, e non riempie la barra dell'allarme.
- Guardia e reazione salgono o scendono quanto la mira dell'arma. PERFORANTE usa il suo danno pieno.
- Il computer pesca le sue a caso fra quelle permesse a ogni ruolo e **già sbloccate da chi gioca**, un po' più spesso quella di serie: nelle prime partite ha solo armi di serie. Col mouse su un nemico si legge cosa imbraccia e fin dove arriva.
- Sopravvivenza zombie (dalla v0.75): si parte tutti col GRILLO, che non finisce i colpi. Le altre stanno nelle casse militari (v0.86): ognuno quelle del suo ruolo, coi colpi contati.
- **DeathMatch online alla pari** (v0.106, scelta di Luca): armi di serie per tutti e due, qualunque cosa si sia sbloccata. In cooperativa online valgono quelle di chi crea la stanza.

| Arma | Si apre | Famiglia | Chi la porta | Gittata | Passo | Mira | Danno | Riparo | |
|---|---|---|---|---|---|---|---|---|---|
| **Grillo** | livello 4 | Pistola | tutti | 5 | +1 | 80% | 2 | 1 | |
| **Civetta** | livello 17 | Pistola | tutti | 5 | +1 | 70% | 2 | 1 | silenziata |
| **Tasso** | livello 11 | Pistola | tutti | 4 | +1 | 80% | 2 | 2 | |
| **Cinghiale** | livello 15 | Pistola | tutti | 5 | = | 60% | 3 | 2 | |
| **Raganella** | livello 9 | Pistola | tutti | 4 | +1 | 90% | 2 | 1 | |
| **Furetto** (di serie) | da subito | Mitra | Medico | 6 | = | 75% | 2 | 1 | |
| **Calabrone** | livello 6 | Mitra | Assalto, Medico, Esploratore, Cinofilo, Ombra, Comandante | 6 | +1 | 70% | 2 | 1 | |
| **Locusta** | livello 18 | Mitra | Assalto, Genio, Cinofilo, Ombra | 5 | = | 95% | 2 | 1 | |
| **Falena** | livello 13 | Mitra | Medico, Esploratore, Cinofilo, Ombra, Comandante | 6 | = | 70% | 2 | 1 | silenziata |
| **Mastino** (di serie) | da subito | Fucile d'assalto | Assalto | 6 | = | 75% | 2 | 1 | |
| **Levriero** (di serie) | da subito | Fucile d'assalto | Esploratore, Cinofilo, Ombra | 6 | = | 75% | 2 | 1 | |
| **Mulo** (di serie) | da subito | Fucile d'assalto | Genio, Granatiere, Comandante | 6 | = | 75% | 2 | 1 | |
| **Volpe** | livello 12 | Fucile d'assalto | Assalto, Esploratore, Cinofilo, Ombra, Comandante | 5 | = | 85% | 2 | 1 | |
| **Muflone** | livello 16 | Fucile d'assalto | Assalto | 8 | = | 65% | 2 | 1 | |
| **Istrice** | livello 7 | Fucile a pompa | Assalto, Genio, Granatiere, Comandante | 4 | = | 85% | 3 | 1 | |
| **Talpa** | livello 19 | Fucile a pompa | Genio, Granatiere | 3 | +1 | 90% | 4 | 2 | |
| **Bufalo** | livello 14 | Fucile a pompa | Genio, Pesante, Granatiere, Comandante | 5 | = | 75% | 3 | 1 | |
| **Airone** (di serie) | da subito | Fucile di precisione | Cecchino | 10 | = | 75% | 2 | 1 | |
| **Gheppio** | livello 8 | Fucile di precisione | Cecchino | 8 | +1 | 85% | 2 | 1 | |
| **Nibbio** | livello 20 | Fucile di precisione | Cecchino | 10 | -1 | 55% | 2 | 2 | |
| **Orso** (di serie) | da subito | Mitragliatrice | Pesante | 7 | = | 75% | 2 | 1 | |
| **Molosso** | livello 10 | Mitragliatrice | Pesante | 6 | +1 | 75% | 2 | 1 | |

**Armi nelle casse** (v0.85, idea di Nicholas; numeri scelti da Claude, in prova: `carte/battaglia_armi.gd`)

- Una cassa armi su tre dà un'arma al posto della carta. Escono **solo quelle già sbloccate**, e sempre una che quel ruolo può portare e non ha in mano. Chi non ha ancora sbloccato niente trova solo carte.
- Chi la trova la impugna subito e la sua gli resta **addosso**: le lunghe sulla schiena, le corte nella fondina. Si vede sul soldato, anche sul nemico.
- **N** scambia le due armi: gratis, una volta a turno, anche a zero azioni e anche dopo aver sparato (il tiro resta uno). Non con l'ARMA SPECIALE in mano: un'arma trovata in quel momento va addosso.
- Due armi a testa al massimo, per tutta la partita: chi ne ha già due trova carte. Chi cade non le lascia nello zaino.
- Le armi che possono uscire sono le stesse per le due squadre. Online le decide chi crea la stanza.
- Il nemico che apre una cassa davanti a voi mostra una carta coperta, poi gli si vede l'arma in mano e si legge il nome. Se nessuno lo vede, non si sa niente.
- I rifornimenti danno sempre carte. La Sopravvivenza zombie ha regole sue: casse militari, e cambiare arma costa 1 azione.
- Il computer cambia arma quando l'altra gli dà un tiro migliore.

**Combattimento** (v0.20, scelte di Luca)

| | Come funziona |
|---|---|
| Trappole | la squadra nemica non le vede. Le scopre chi **finisce** il movimento lì accanto: chi passa di corsa no. Chi ci passa sopra si ferma lì. I compagni non le fanno scattare. Disinnescarle: 1 azione da accanto, 0 per il Genio |
| Guardia (G) | 1 azione, al posto del tiro. Nel turno nemico spara al primo che gli **entra** davanti, in vista e a tiro, al 50% (di più o di meno se l'arma prende meglio o peggio di quella di serie). Chi era già sotto tiro non la fa scattare |
| Soppressione (R) | 1 azione, al posto del tiro, nessun danno: il bersaglio comincia il suo turno con 1 azione in meno. Una volta per bersaglio. Il Pesante ne prende 2 vicini |
| Ripari che si distruggono | nel Magazzino e nel Supermercato casse, bancali, scrivanie, scaffali, server, fari, lampioni e banchi della frutta (corsie, casse con il nastro, frigoriferi e carrelli no): 3 attacchi contro chi ci sta dietro (anche mancati, anche guardia e soppressione), o subito con granata e barile. Poi non coprono e ci si passa. La carta della cassa resta tra i rottami |
| Fuoco incrociato | due compagni sparano allo stesso nemico da lati opposti nello stesso turno: il secondo ignora la copertura, nella mira e nel danno. Vale anche se il primo ha mancato |
| Sangue | un tiro che toglie 2 vite o più apre una ferita nel 25% dei casi: -1 vita a inizio turno per 3 turni, anche con lo scudo. La chiudono la benda (B, 1 azione), un kit o un dardo. La prima volta il gioco lo spiega |
| Barili | si colpiscono con la mira dell'arma: 2 danni in 3x3, poi spariscono. Li fanno saltare anche le granate e gli altri barili |
| Rumore | chi si muove 2 volte nello stesso turno (3 per Cecchino, Esploratore e Ombra: `carte/passo.gd`, v0.138) si sente entro 6 caselle: il nemico vede dove si è fermato, segnato con "?" |
| Arma speciale | una sola, al centro, dal round 3, annunciata a tutti. Si prende passandoci sopra. 3 colpi da 3 danni, 2 in copertura, 1 contro il giubbotto. Se la tua arma ha mira o gittata migliori valgono quelle, il danno è sempre questo (v0.106: con la Talpa arrivava a 4). Se chi la porta cade, resta a terra con i colpi rimasti |

**Medico**

- **Dardi:** 3 per partita. Con il medico scelto, click su un compagno ferito entro 5 caselle e in vista: +2 vita, 1 azione.
- **Medicare** (v0.42, richiesta di Luca): click su un compagno accanto che ha perso vita o sanguina. +1 vita e ferma il sangue, 1 azione, senza dardi e quante volte si vuole. Il numero è `MEDICA_VITA` in `carte/carte.gd`.
- **Rianimare:** chi cade resta a terra per 2 turni della sua squadra. Il medico accanto spende 1 azione e lo rialza con 3 vita. Agisce dal turno dopo.
- Se qualcuno sta sopra il corpo non si può rianimare. Se cade il medico non si salva più nessuno.

| Carta | Effetto |
|---|---|
| Mira stabile | +15 di probabilità al prossimo tiro, con qualunque arma (v0.135) |
| Perforante | il prossimo tiro ignora coperture e giubbotto |
| Granata | 2 danni in 3x3, amici compresi. Lancio 5 caselle, i muri riparano |
| Fumogeno | blocca la vista in 3x3 per 2 round, **4 se lo lancia il Genio**; da vicino ci si vede. Lancio 5 caselle |
| Scatto | prossimo movimento +3 caselle |
| Piastra | +2 scudo |
| Kit medico | +2 vita a sé o a un compagno accanto |
| Drone | scopre i nemici in 5x5 per quel turno, ovunque |
| Giubbotto | per 6 round i tiri fanno 1 danno, come in copertura. La tua squadra vede un simbolo e una barra blu che si accorcia a ogni round. **L'avversario non sa chi lo porta**, nemmeno il computer: contro di lui legge "danno fino a 2" |
| Claymore | si piazza accanto: **3 danni** (erano 2 fino alla v0.155) e ferma chi ci passa, lui solo |
| Filo a strappo | fino a 3 caselle di traverso. Chi ci passa si ferma e lo fa **esplodere come una granata** (2 danni, rompe, spinge, fa saltare i barili), una casella attorno a **tutto** il filo: 5x3 se è intero. Amici compresi, anche chi l'ha teso. I muri riparano. Fa rumore e riempie l'allarme come una granata. Non rende visibile chi inciampa (v0.156, richiesta di Luca) |
| Molotov | fuoco in 3x3 per 2 round: 1 danno a chi ci entra o ci comincia il turno, amici compresi. Lancio 5 caselle |
| Barricata | chiude un passaggio largo al massimo 2 caselle: blocca passo e vista. Si sfonda con 2 azioni, una granata o un barile |

## Fisica che conta (v0.73, scelte di Luca, 25/12/2026)

Regole complete e cosa si può aggiungere: `docs/proposta-fisica.md`. Nella Sopravvivenza zombie non c'è.

- **Colpi veri:** un tiro mancato contro chi è allo scoperto prosegue per 4 caselle, anche di guardia o in reazione. Ogni soldato sulla linea lo prende al 50%, 1 danno, compagni compresi; il primo colpito lo ferma. Barili: scoppiano. Ripari che si rompono: contano un attacco dei 3. Quadri elettrici: si staccano. Muri, cemento, sacchi e terra lo fermano.
- **Rimbalzo:** su container, veicoli, server, frigoriferi e generatore rimbalza una volta sola, ad angolo uguale, per altre 3 caselle.
- **Materiali:** scatoloni, divani e fioriere nascondono ma non riparano.
- **Onda d'urto:** granate e barili spingono di 1 casella chi resta vivo nel 3x3, tranne chi sta al centro. Chi si sposta perde guardia e reazione. Contro muro o riparo 1 danno in più; contro un altro soldato 1 a testa e nessuno si sposta; giù di un piano 2. Trappole e fuoco scattano. Al bordo della mappa o del burrone ci si ferma.
- **Crolli (v0.77):** scaffali, librerie, armadi e scaffali dei farmaci, schedari, distributori, server, mattoni, bancarelle, fari e lampioni, quando si rompono, cadono lontano da chi ha dato l'ultimo colpo; quelli lunghi sempre di fianco. Prendono 1 casella, il lampione 2. Chi c'è sotto prende 2 danni (lo scudo assorbe, il giubbotto no), perde guardia e reazione e finisce nella casella libera più vicina. La base si libera; dove cadono resta un mucchio che ripara, chiude il passo e regge 3 attacchi. Se taglierebbe in due la mappa, o seppellirebbe l'arma speciale, ci si cammina sopra. Trappole e telecamere lì sotto sono perse. Contro un muro, il cemento o un salto di un piano si sbriciolano sul posto. Numeri in `carte/crolli.gd`.
- **Domino:** se tocca un'altra cosa alta, cade anche quella dalla stessa parte, tranne quelle lunghe prese di testa.
- **Corsie del Supermercato:** ora sono 18 pezzi da due caselle che si rompono come gli altri ripari e cadono. Tra una e l'altra ci sono 3 caselle: con la caduta di 1 non si toccano mai.
- **Si vede prima:** puntando un nemico si disegna la linea oltre di lui con chi rischia; con una granata o un barile, le frecce. Contano solo i nemici in vista.
- **Fuoco vivo (v0.78):** a ogni fine round legno, cartone e stoffa accanto alle fiamme prendono fuoco al 50%, al massimo due passaggi dalle prime. Bruciano 2 round, fanno fumo sulla loro casella, tolgono 1 a chi comincia il turno attaccato e poi spariscono. Acqua, muri, cemento, terra e lamiera fermano le fiamme. Nel cortile dell'Ospedale piove: niente prende fuoco e la molotov dura 1 round. L'elenco di cosa brucia è in `carte/incendio.gd`.
- **Benzina:** cliccando un barile si sceglie FAI SALTARE, come prima, o BUCALO: stesso tiro, il barile resta e cola una scia di 4 caselle verso chi ha sparato. La accendono tutta insieme uno sparo (stessa mira del barile), una molotov, uno scoppio o una fiamma accanto: 1 danno a chi ci sta sopra, 1 round di fuoco, poi salta il barile. Cliccando una casella di benzina si sceglie se accenderla, andarci o sparare a chi c'è sopra. Un barile schiacciato da un crollo perde benzina da solo.
- **Acqua:** frigoriferi, distributori e serbatoi, al primo colpo o scoppio, bagnano le 5 caselle più vicine, una volta sola. L'acqua resta tutta la partita, non sale di piano, spegne le fiamme e lava la benzina.
- **Corrente:** server, frigoriferi, distributori, respiratori e lampioni, distrutti accanto a una pozza, la mettono sotto tensione per 2 round. Chi c'è dentro, ci entra o ci comincia il turno prende 1 danno e al turno dopo ha 1 azione in meno, una volta per turno. Non si somma alla soppressione. Il quadro staccato toglie la corrente nella sua zona. Numeri in `carte/corrente.gd`.
- **Il computer** cerca la spinta contro il muro ed evita di spingere i suoi. Finisce a colpi un riparo che sta per cadere su un nemico, mette in conto i crolli quando lancia, e non si ferma dietro a qualcosa che sta per cadergli addosso, sull'acqua sotto tensione o accanto a quello che brucia. Accende la benzina con un nemico sopra, e buca un barile se un compagno può accenderla.

## Livelli e XP (v0.147, scelte di Luca; numeri di Claude, in prova)

- **Una scala sola**: ogni livello apre una cosa, mossa o arma, dal 2 al 20. L'ordine è `SCALA` in `interfaccia/carriera.gd`. Finita la scala si continua a salire, pronti per cose nuove.
- **Contano tutte le modalità** contro il computer, da soli o in due, e il DeathMatch online. Non contano l'uno contro l'altro sullo stesso PC e le partite lasciate a metà.
- **XP di una partita**: finita 100, vinta altri 100, ogni uccisione 10 (uno zombie 2), al massimo 150 di uccisioni. In più 100 la prima volta in ogni modalità e 100 la prima vittoria in ognuna.
- **Costo dei livelli**: 120 il primo, 17 in più ogni volta, fino a 500. Con metà partite vinte si apre tutto in circa 26 partite; dopo 6 si è almeno al livello 7. È un conto con partite sorteggiate, non misurato su persone.
- **Vittoria**: Zombie, Difendi o Muori ed Estrazione se ne esce almeno uno; Incursione al meglio di tre.
- **Chi aveva già giocato** non perde niente: le vecchie vittorie diventano 200 XP l'una, e quello che era aperto resta aperto, Soppressione compresa con almeno una vittoria.
- **Dove sta**: `user://carriera.cfg`, fuori dalla cartella del gioco, con una copia di riserva (`.prima`). Gli aggiornamenti non lo toccano.
- **TUTTO SBLOCCATO** in Sviluppatori apre ogni cosa, anche al computer, senza cambiare XP, livello e statistiche.
- **Online** le mosse sono quelle aperte da chi ospita. Ognuno si tiene i suoi XP.

## Chi comincia, allarme, reazione, mosse da sbloccare (v0.49, scelte di Luca)

- **Chi comincia:** intercettazione radio a inizio partita. La lancetta corre, SPAZIO o clic la ferma, un colpo solo. Chi è più vicino alla frequenza sceglie se cominciare o no; il computer, se vince, comincia. In due sullo stesso PC tirano tutti e due. Esc tira a sorte.
- **Primo round corto:** in ogni modalità e su ogni mappa, online e offline, nel primo round ogni soldato ha una sola azione, per tutte e due le squadre, morti compresi (scelta di Luca, 28/12/2026; dalla v0.87 era solo a Supermercato e Ospedale). Chi ha un'azione in più di dote comincia come gli altri. Nell'Incursione vale a ogni manche, nella campagna a ogni mappa. Una scritta fissa sotto la fila dei turni lo ricorda finché dura (`interfaccia/hud/primo_round.gd`).
- **Mappe pareggiate:** a Supermercato e Ospedale (v0.87, scelta di Nicholas) chi comincia ha una carta in più a testa. Si legge prima di scegliere chi comincia. Città distrutta e Cittadina, chi va per secondo ha 5 e 4 carte in più, una a soldato; a Trincee 5 (v0.182, scelta di Luca). Le altre niente. Numeri in `carte/inizio.gd`.
- **Allarme:** barra comune di 14. Ogni sparo, soppressione o colpo a barili e telecamere vale 1; granate, barili e claymore 3. Dalla v0.152 piena chiama la prossima cassa speciale, e conta solo quando in campo non ce n'è una (prima portava due rifornimenti). Numeri in `carte/allarme.gd`.
- **Reazione (F):** 1 azione, il tiro resta. Un soldato per squadra alla volta, non insieme alla guardia. Dura fino al proprio turno dopo e vale una volta. Il nemico non lo sa.
  - RISPONDI: se gli sparano e resta in piedi, spara a sua volta al 35%, se chi ha sparato è in vista e a tiro.
  - RIPARO: se gli sparano allo scoperto, prima del colpo si butta nella casella accanto dove il colpo fa meno danno. Se non ce n'è una, resta pronto. Numeri in `carte/reazione.gd`.
- **Mosse da sbloccare:** GUARDIA al livello 2, SOPPRESSIONE al 3, REAZIONE al 5 (v0.147). Il computer usa solo quelle già aperte da chi gioca. Vedi **Livelli e XP**.

## Sopravvivenza zombie (scelte di Luca, 24/12/2026)

Modalita a parte, sotto DeathMatch nel menu: da solo contro i morti, Supermercato di notte. In DeathMatch vince chi vede prima; qui campa chi fa meno rumore e sa quando smettere di sparare. Movimento, vista, coperture, carte e ferite sono quelli di sempre. DeathMatch non cambia. Tutti i numeri stanno in `carte/zombie.gd`.

- **Come finisce:** si resiste 15 round, poi si apre un'uscita larga 3 caselle sul bordo della mappa. Chi ci arriva e salvo, basta uno per vincere, chi resta indietro e perso. Limite a 30 round.
- **Cosa sparisce:** intercettazione radio, scelta di mappa e avversario, rifornimenti, REAZIONE. GUARDIA e SOPPRESSIONE ci sono sempre, a qualunque livello. Dalla v0.147 anche queste notti danno XP.
- **Guardia (v0.188, richiesta di Luca):** qui spara al primo morto che si avvicina in vista e a tiro, anche se lo si vedeva gia. Un tiro solo, solo davanti. In Difendi o Muori e contro i soldati resta la regola di prima: solo chi entra adesso.
- **Colpi:** 4 a testa. Se ne trovano 2 alla volta, a chi fruga. PASSA (F, 1 azione) ne da 2 al compagno accanto. A secco resta il coltello, muto e senza munizioni.
- **Frugare (C, 1 azione):** casse, scrivanie, casse del negozio, scaffali, cibo, veicoli, carrelli e cadaveri. Il simbolo dice cosa c'e (v0.135). Gli scaffali si frugano stando nella loro casella, il resto da accanto.
- **Bottino (v0.86, richiesta di Luca; numeri scelti da Claude, in prova: `carte/bottino.gd`, pesi in `Zombie.POSTI`):**
  - **casse militari**, basse e verdi: 4 a partita in posti sempre diversi, ad almeno 5 passi dalla partenza. Dentro un'arma da fuoco adatta a chi apre, due orde piu avanti del normale, oppure colpi (v0.135). Sono l'unico posto con armi da fuoco, insieme alla cassa della pausa
  - **scaffale dei farmaci**, uno per meta mappa, croce verde. Mai vuoto. Dalla v0.135 cosa c'e in ogni posto sta nella tabella dei simboli, in cima
  - **equipaggiamento**: pistola, due armi trovate, un ferro. L'arma trovata non va in mano da sola: **cambiarla costa 1 azione**, col clic sul riquadro ARMI o con N. Scarica, si torna alla pistola gratis. A posti pieni la nuova prende il posto della piu debole che non si ha in mano, e ne tiene i colpi
- **Onda d'urto (v0.95, richiesta di Luca):** regole e numeri del DeathMatch (`carte/urto.gd`) per granate, super mossa GRANATA e barili, sui morti e sui nostri. Bestione, Macellaio e Vedova non si spostano, e chi ci sbatte contro fa 1 danno a tutti e due. Il cane robot conta come uno in mezzo. Chi atterra su trappole, fuoco o acido li prende, sull'uscita e salvo; le guardie non sparano a chi vola. Il Carrellista spostato si rifà la corsia dalla casella nuova, il Finto morto ucciso dalla botta non finge. Lo scoppio del Gonfio non spinge. Regole in `carte/battaglia_scossa.gd`, scena in `partita/partita_scossa.gd`.
- **Rumore:** uno sparo si sente a 9 caselle, uno scoppio a 14, chi si muove due volte a 5 (Cecchino, Esploratore e Ombra dalla terza mossa, v0.138). I morti vanno verso l'ultimo rumore. La barra e di 10: piena, a fine turno arriva l'**orda**, 5 vaganti e 2 corridori.
- **Morso:** apre una ferita che sanguina, -1 vita a turno, e non smette da sola, salvo che una protezione lo pari. BENDA (B) su di se o sul compagno accanto, un kit o un dardo del Medico. Si parte con 1 benda, il Medico con 3; al massimo 3 a testa, il Medico 5 (v0.129).
- **Ferite (v0.69):** testa: mira -20. Braccia: mira -25 e 1 danno in meno da vicino. Busto: 2 caselle in meno al secondo movimento del turno. Gambe: 1 casella in meno, 2 se rotte, e con la gamba rotta non si scavalca. Il **taglio** guarisce con una benda. Il **morso** fasciato resta sporco: dopo 4 turni viene la febbre, un'azione in meno finché non si prende l'antidoto. La **frattura** la fa il corridore che travolge (40%) e vuole una stecca. Prima della febbre il Medico che fascia un morso lo pulisce e un kit lo guarisce. Dopo, il kit guarisce tutto il resto ma la febbre rimane.
- **Antidoto (v0.140, idea di Luca):** 1 azione, su di sé o sul compagno accanto: via tutti i morsi e la febbre. Il Medico ne ha 1 all'inizio; nella mappa ce ne sono 2 o 3 se ha almeno 3 scaffali dei farmaci, se no 1 o 2. Il primo è tra i farmaci, gli altri in un posto qualunque dove si fruga, al posto di quello che ci sarebbe stato. In tutto al massimo 4 a partita. Lo usa chiunque lo abbia e sta con le bende, senza togliere posto ad armi e gadget. Si passa col tasto F. Chi muore per un morso si rialza e ce l'ha ancora in tasca. Numeri in `carte/scorte.gd`.
- **Finestre (v0.69):** 14. Coprono come un muretto e ci si vede attraverso. ROMPI (X, 1 azione, rumore a 7 caselle, +1 alla barra), PULISCI (X, 1 azione, muto), SCAVALCA (Z, 1 azione). Con le schegge ci si taglia le braccia 75 volte su 100, coi guanti mai. Un colpo che ci passa le rompe. Da rotte ci entrano e ci mordono i morti; una barricata le chiude.
- **Armi trovate (v0.69):** piede di porco (danno 3, non si rompe, apre un vetro pulito in una volta), mazza chiodata (3, stordisce, 8 colpi), ascia (5, 6 colpi), al posto del coltello con K. Fucile a pompa (4 entro 3 caselle, 2 a chi sta attaccato al bersaglio, 4 colpi) e mitraglietta silenziata (2 entro 5, muta, 6 colpi): si impugnano con N, gratis fino alla v0.85, 1 azione dalla v0.86.
- **Protezioni (v0.69):** elmetto, guanti, giacca, stivali. Su quella parte un morso fa 1 danno in meno e non apre ferite; reggono 3 volte. Con gli stivali chi corre non fa rumore.
- **Infezione:** chi cade per mano dei morti si rialza zombie dopo 2 turni, se il Medico non lo rianima prima.
- **Vagante:** 3 vita, 2 caselle per azione, morso da 2. **Corridore:** 2 vita, 4 caselle, morso da 1, si sente arrivare. **Urlatore:** 2 vita, non morde: se vede un soldato urla, chiama tutti quelli entro 12 caselle e riempie la barra di 3.
- **Quanto e dura:** un giocatore finto, che ragiona poco, si salva tra il 20% e il 33% delle volte secondo quanto spara; dalla v0.69 10 volte su 45. Vince di piu quando spara solo da vicino. Una persona dovrebbe fare meglio.

    godot --headless --path . -s res://tests/prova_zombie.gd
    godot --headless --path . -s res://tests/prova_zombie_scena.gd
    godot --headless --path . -s res://tests/prova_zombie_finestre.gd
    godot --headless --path . -s res://tests/prova_zombie_ferite.gd
    godot --headless --path . -s res://tests/prova_bottino.gd
    godot --headless --path . -s res://tests/prova_bottino_scena.gd
    godot --headless --path . -s res://tests/prova_potenziamenti.gd

## Grafica

- Illustrazione a tutta carta, nome, un numero grande con l'effetto. In alto a destra il costo: una tacca azzurra per azione, o GRATIS. Il colore e il simbolo dicono il tipo: rosso attacco, blu difesa, giallo tattica, verde cura.
- In basso a destra c'è la mano dell'operatore scelto. Sotto il mouse la carta si ingrandisce e mostra la spiegazione. Le carte giocate o trovate compaiono in grande a sinistra.
- Nei riquadri degli operatori i segnalini colorati dicono quante carte ha ognuno e di che tipo.
- Claymore, filo, molotov e barricata hanno illustrazioni **provvisorie**: le definitive sono chieste a Nicholas (640x904, JPG, in `carte/immagini/`).
- Illustrazioni fatte da noi: modelli 3D scritti in `strumenti/carte_arte.py` e resi con Blender, cornice in `strumenti/carte_cornice.py`. Nessun asset esterno. Font Black Ops One e Share Tech Mono (OFL), gli stessi del launcher.

## Cosa hanno scelto Luca e Nicholas, e cosa no

- **Luca:** 30 round, vita diversa per ruolo con più vita a Medico e Pesante, 3 di scudo, giubbotto per 6 round, carte da cercare in giro per la mappa. Medico: 3 dardi da +2 vita da lontano, rianimazione entro 2 turni.
- **Nicholas:** casse che restano vuote, casse nuove dopo un po' con equipaggiamento, una mano per operatore, fumogeno a tutti e migliore per il Genio, carte illustrate. Ha detto sì ai numeri: 1 carta all'inizio, 3 al massimo, rifornimenti ogni 5 round, fumo del Genio 4 round.
- **Luca, v0.20:** le 12 meccaniche di combattimento con i loro numeri. Scartati: elicottero, infetti, coltello.
- **Proposto da Claude, da confermare:** vita esatta di ogni ruolo, niente pescata a turno, numero e posizione delle casse, gittata dei dardi, 3 vita da rianimato, costi, numeri delle altre carte.

## Da decidere

- Armi anche nei rifornimenti? Dalla v0.85 escono dalle casse armi, i rifornimenti danno ancora solo carte.
- I numeri qui sopra, dopo averla provata insieme.

## Cosa dicono le prove

v0.183, primo round corto ovunque, computer contro computer, circa 100 partite a mappa (167 a Trincee), margine 10 punti. Fra parentesi lo stesso gioco con due azioni al primo round.

| Mappa | Vince chi comincia |
|---|---|
| Trincee | 76% con la carta in più a chi va per secondo (288 partite); 85% senza (66%) |
| Favela | 66% (69%) |
| Magazzino | 62% (66%) |
| Uffici | 36% (29%) |
| Supermercato | 46% |
| Ospedale | 29% |

Con le carte di mira e danno gratis (stessa v0.183): Trincee 72% (129 partite), Magazzino 63% (112), Favela 63% (67). Differenze dentro il margine.

v0.87, chi comincia, computer contro computer, con l'inizio vero della partita. Margine: 3 punti con 400 partite, 4 con 200.

| Mappa | Vince chi comincia | Partite |
|---|---|---|
| Supermercato | 49% (prima 66%) | 400 |
| Ospedale | 51% (prima 39%) | 400 |
| Favela | 55% | 200 |
| Trincee | 51% | 200 |
| Magazzino | 47% | 200 |
| Uffici | 46% | 200 |

Col solo primo turno corto, senza la carta in più, chi comincia restava al 42% al Supermercato e al 40% all'Ospedale.

v0.85, armi nelle casse, computer contro computer, tutte le armi sbloccate, 40 partite per mappa: chi comincia vince il 53%, uguale con e senza; 10,7 round (senza: 11). A partita escono 0,8 armi fra le due squadre, da 0,4 in Trincee e Ospedale a 1,2 al Supermercato: il computer apre in media 3 casse, una persona di più. Se le armi le può trovare **una squadra sola**, quella vince il 54% (240 partite, margine 6 punti): una spinta, non decide.

Nelle stesse prove Supermercato e Ospedale non erano pari, e non c'entravano le armi: sistemate nella v0.87.

v0.73, colpi veri e onda d'urto, computer contro computer, 100 partite per mappa con e senza. La fisica fa il 2,5% dei danni e 0,13 eliminazioni a partita: si nota, non decide. Round in media 10,2 (senza: 10,1).

| Mappa | Vince chi comincia | Senza fisica |
|---|---|---|
| Magazzino | 59% | 59% |
| Supermercato | 43% | 48% |
| Uffici | 51% | 52% |
| Favela | 52% | 57% |
| Trincee | 58% | 60% |
| Ospedale | 51% | 55% |
| Tutte | 52% ±4 | 55% ±4 |

Per ogni mappa il margine è di 10 punti. A partita: 7,5 colpi mancati, 0,66 soldati presi da un colpo vagante, 0,14 rimbalzi, 0,9 danni da spinta. Compagni feriti dai propri: 1 ogni 100 partite, il computer non si mette sulla linea; tra persone può succedere di più.

v0.80, stesso confronto (40 partite, margine 15 punti): con l'Ombra al posto dell'Assalto 23 vinte, col Comandante 24, con tutti e due al posto di Assalto e Genio 27.

v0.79, computer contro computer, 40 partite tra Magazzino e Cittadina a parti alterne (margine 15 punti): una squadra con Cinofilo e Granatiere ne vince 25 contro la vecchia squadra di serie. Prima del fuoco vivo erano 23 su 40; provati uno alla volta, Granatiere 24 su 40, Cinofilo 17 su 40. Il cane di solito dura poco: il nemico gli spara volentieri, e sono colpi in meno sugli altri.

v0.106, quattro armi ritoccate col tiro variabile. Danno atteso per tiro allo scoperto: il Nibbio batteva l'Airone a ogni distanza, la Locusta era uguale alla Raganella con un passo in meno, il Muflone era il peggiore. Adesso il Nibbio è il migliore solo contro chi è al riparo. Le percentuali qui sotto sono di prima.

v0.72, roster di armi, computer contro computer, 60-70 partite per misura (margine 12 punti): una squadra di serie contro la stessa squadra con **un soldato** che cambia arma. Quante ne vince chi l'ha cambiata:

| Arma | In mano a | Vince |
|---|---|---|
| Grillo | Assalto, tre mappe | 52% |
| Tasso, Raganella | Assalto, Magazzino | 61, 58% |
| Cinghiale | Assalto, Magazzino | 51% |
| Calabrone | Assalto, Medico, Esploratore | 50, 45, 41% |
| Locusta | Assalto su due mappe, Genio | 45, 55% |
| Falena | Medico | 52% |
| Volpe | Assalto, due mappe | 45% |
| Muflone | Assalto, tre mappe | 52% |
| Istrice | Assalto, Genio | 43, 50% |
| Talpa | Genio, tre mappe | 48% |
| Bufalo | Genio, Pesante | 53, 55% |
| Gheppio | Cecchino, quattro mappe | 53% |
| Nibbio | Cecchino, quattro mappe | 47% |
| Molosso | Pesante | 53% |

Tutta la squadra con la stessa pistola perde quasi sempre (Cinghiale e Tasso 23%, Raganella 31%, Civetta 38%); col Grillo è alla pari (55%). Con armi a caso da tutte e due le parti: 230 partite finite su 230, 115 a 115, round come prima (da 9 a 12). Il computer non sfrutta il silenzio né gli angoli stretti: in mano a una persona le armi corte e quelle silenziate valgono un po' di più di così.

v0.65, gittate allungate, computer contro computer, 100 partite per mappa. Vince chi comincia: Favela 45%, Magazzino 56%, Supermercato 56%, Trincee 47%, Uffici 42%, con margine di 10 punti. Round per partita da 9 a 11, come prima. Si spara in media da 4-5 caselle invece che da 3. Nemici in linea libera ma fuori gittata: Favela da 42 a 15%, Supermercato da 47 a 16%, Uffici da 69 a 53%, Magazzino da 67 a 47%, Trincee da 77 a 65%.

v0.49, computer contro computer con le stesse squadre a parti invertite, 100-120 partite per mappa. Quante ne vince chi comincia, con tutte le mosse aperte: Magazzino 48%, Supermercato 51% (era 36%), Città distrutta 47% (era 60%), tutti con un margine di 9-10 punti. Cittadina 52% su 80 partite, margine 11 (era 62% su 40). L'allarme suona 1,5 volte a partita. Il computer usa la reazione circa una volta a partita, ma gli scatta di rado.

199 partite CPU contro CPU: 11,3 round in media, 111 vittorie del blu e 88 del rosso. Si aprono in media meno di 1 rifornimento a partita. Con le regole della v0.20: 11,4 round, 21 a 19 su 40 partite. Tra persone può andare diversamente.

    godot --headless --path . -s res://tests/prova_carte.gd
    godot --headless --path . -s res://tests/prova_carte_schermo.gd
    godot --headless --path . -s res://tests/prova_tattica.gd
    godot --headless --path . -s res://tests/prova_tattica_schermo.gd

## Dove si cambia

- `carte/carte.gd`: versione, carte, casse, medico, testi, numeri. le prime righe hanno mano, casse e rifornimenti
- `carte/carta_vista.gd`: disegno della carta
- `carte/armeria.gd`: il roster, **tutti i numeri delle armi** e chi le porta; `interfaccia/scelta_arma.gd` la schermata ARMERIA, `operatori/arma.gd` l'arma in mano, `operatori/ricarica.gd` i gesti di ricarica. Modelli in `strumenti/armi.py`, immagini in `strumenti/icone_armi.gd`, suoni in `strumenti/suoni_armi.py`
- `carte/battaglia_armi.gd`: le armi nelle casse, quante volte escono e il cambio arma; `carte/cpu_armi.gd` il computer, `partita/partita_armi.gd` scena, targa e tasto N, `operatori/arma_addosso.gd` l'arma sulla schiena o nella fondina, `effetti/apertura_cassa.gd` e `effetti/cassa_armi.gd` la cassa che si apre
- `carte/traiettoria.gd`, `carte/urto.gd`, `carte/materiali.gd`: **i numeri della fisica**; `carte/battaglia_fisica.gd` le regole, `carte/cpu_fisica.gd` il computer, `partita/partita_fisica.gd` scena e anteprime, `effetti/traiettoria_vista.gd` la scia
- `carte/casse_dm.gd`: i numeri del bottino del DeathMatch; `carte/battaglia_deathmatch.gd` le regole. Le due casse normali di ogni mappa stanno in `casse_carte` (Magazzino: `Carte.CASSE`)
- `carte/unita_carte.gd`: vita e scudo
- `carte/battaglia_carte.gd`: regole
- `carte/battaglia_tattica.gd`: trappole, guardia, barili, barricate, rumore, sangue, zaini, fuoco, arma speciale, fuoco incrociato, soppressione
- `carte/vista.gd`: da che parte guarda un soldato; `partita/partita_vista.gd`: nebbia a cono e GUARDATI ATTORNO
- `partita/partita_mira.gd`: tieni premuto e trascina per scegliere dove guarda chi si muove (regola: `verso` di "move" in `carte/battaglia_tattica.gd`); `effetti/ventaglio.gd` il disegno, `carte/cpu_verso.gd` il computer. **Chi aggiunge un modo di puntare** col clic lo mette in `OCCUPATO`
- `partita/partita_ricordi.gd`: sagome e "?" dei nemici visti (regola: `ricordi` in `carte/battaglia_tattica.gd`)
- `carte/quadri.gd`: posti, zone e numeri dei quadri elettrici; `carte/tavola_carte.gd` il buio, `effetti/quadri_vista.gd` modello e lampade, `partita/partita_quadri.gd` comandi
- `carte/cane.gd`, `carte/lanciagranate.gd`: numeri del cane, dei colpi e della cassa speciale; `carte/battaglia_operatori.gd` le regole, `carte/cpu_operatori.gd` la CPU, `partita/partita_operatori.gd` comandi e scena, `effetti/operatori_vista.gd` cassa e colpi
- `carte/telecamera.gd`: numeri e cono della telecamera; `carte/battaglia_telecamera.gd` le regole, `carte/cpu_telecamera.gd` la CPU, `partita/partita_telecamera.gd` comandi e disegno
- `partita/partita_carte.gd`: comandi e scritte delle carte; `partita/partita_tattica.gd` ci aggiunge tutto il combattimento
- `effetti/terreno.gd`: modelli a terra (trappole, zaini, arma, barricate, fuoco)
- `impostazioni/impostazioni.gd`: pannello impostazioni, autonomo. Per agganciarlo a un altro menu bastano `Impostazioni.new()` e `apri()`
- `carte/avversari.gd`: le cinque squadre avversarie, difficoltà e carattere; `carte/cpu_squadra.gd` come ragionano, `interfaccia/selezione_avversario.gd` la schermata, `interfaccia/schema_tattico.gd` lo schema animato
- `carte/cpu_carte.gd`: come la CPU usa le carte; `carte/cpu_tattica.gd` il resto
- `carte/zombie.gd`: numeri della Sopravvivenza zombie; `carte/battaglia_zombie.gd` le regole, `carte/cpu_zombie.gd` come si muovono i morti, `partita/partita_zombie.gd` la schermata, `operatori/pedina_zombie.gd` i pezzi, `interfaccia/riepilogo_zombie.gd` la fine partita. `carte/cpu_superstite.gd` e il giocatore finto delle prove
- `carte/bottino.gd` e `carte/battaglia_bottino.gd`: casse militari, farmaci ed equipaggiamento nella Sopravvivenza zombie; `partita/partita_bottino.gd` la schermata, `effetti/cassa_militare.gd` la cassa (modello in `strumenti/bottino.py`), `interfaccia/armi_zombie.gd` il riquadro ARMI
- `carte/finestre.gd`, `ferite.gd`, `arsenale.gd`: numeri di vetri, ferite, armi e protezioni; `carte/tavola_carte.gd` e `mappe/mappa_supermercato.gd` dove sono le finestre; `partita/partita_superstiti.gd` comandi e scritte, `interfaccia/zaino_zombie.gd` il riquadro, `effetti/finestre_vista.gd` i vetri, `effetti/gesti_zombie.gd` i movimenti
