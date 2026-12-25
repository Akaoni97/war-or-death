# La fisica che conta: cinque regole

Idee scelte da Luca il 25/12/2026, scritte con Claude. **Nel gioco: colpi veri e onda d'urto (regole 1 e 2, v0.73), crolli (regola 3, v0.77), fuoco, benzina, acqua e corrente (regole 4 e 5, v0.78).** Regole e numeri confermati da Luca il 25/12/2026; Nicholas può ancora dire la sua.
Scartate da Luca: ripari da spingere, corpi da trascinare o usare come scudo, turni di un soldato a testa.

## Perché

Oggi si spara molto e la mappa conta poco. In 40 partite tra computer nel Magazzino: 33 tiri a partita, 0,2 colpi ai barili, 0,1 quadri elettrici toccati. Pezzi e calcinacci volano solo per bellezza.
Obiettivo: ogni azione può avere una conseguenza sulla mappa, e chi gioca la può prevedere.
Da evitare: morti a caso, partite che si allungano, dieci numeri da ricordare.

## Regole di tutte e cinque

- **Decidono le regole, la fisica mette in scena.** Dadi e risultati stanno in `carte/`. I pezzi che volano seguono il risultato già deciso, così online i due PC vedono la stessa cosa. Scartato: far decidere al motore fisico, perché due PC darebbero due risultati.
- **Si vede prima.** Puntando un bersaglio si disegnano linea del colpo, rimbalzo, spinta e lato del crollo. L'anteprima non rivela mai nemici nascosti.
- **Ordine fisso:** tiro, traiettoria, scoppio, spinta, crollo, fuoco, corrente. Un oggetto reagisce una volta sola per azione, quindi le catene finiscono sempre.
- **Scudo e giubbotto:** lo scudo assorbe anche questi danni. Il giubbotto vale solo per i proiettili.
- **Ogni regola si spegne da sola** con un numero, come quelle di adesso.
- Nella Sopravvivenza zombie restano spente finché Luca non le vuole anche lì.

## 1. Colpi veri

| | Regola |
|---|---|
| Quando | un tiro **mancato** prosegue dritto oltre il bersaglio, fino a **4 caselle**. Vale anche per guardia e reazione, non per la soppressione |
| Un soldato sulla linea | **50%** di prenderlo, **1 danno**. Vale per tutti, compagni compresi |
| Barile | scoppia |
| Riparo che si rompe | conta come un attacco dei 3 che regge, e il colpo si ferma |
| Muro, cemento, sacchi, terra | il colpo si ferma |
| Lamiera (container, veicoli, server, frigoriferi, generatore) | **rimbalza una volta**, ad angolo uguale, per altre **3 caselle**. Poi si ferma |
| Quadro elettrico | si stacca: la zona resta al buio finché qualcuno non lo riaccende |

- **Materiali dei ripari:** cartone, stoffa, piante e vetro (scatoloni, divano, vasi, vetrine) nascondono ma **non riparano**: danno pieno. Legno, lamiera e cemento riparano come oggi. Il cemento non azzera il danno: chi ci sta dietro diventerebbe intoccabile.
- Se il bersaglio è al riparo, il colpo mancato si ferma nel riparo, come oggi.
- Nelle mappe a più piani il colpo resta sul piano della linea di tiro.
- **Quanto pesa:** in 120 partite, 20 per mappa, i tiri mancati sono 8 a partita. Entro 6 caselle, 1,35 troverebbero un altro nemico, 0,2 un barile e 0,01 un compagno. Entro 4 saranno un po' meno.

## 2. Onda d'urto

- Granate e barili, dopo il danno, spingono di **1 casella** verso l'esterno chi è ancora vivo nel 3x3. Chi sta al centro esatto non si muove. Amici compresi.

| Dove finisce | Cosa succede |
|---|---|
| Casella libera | si sposta e perde guardia e reazione |
| Muro o riparo | resta lì, **1 danno in più**; un riparo che si rompe prende un colpo |
| Un altro soldato | nessuno si sposta, **1 danno a testa** |
| Giù di un piano | cade, **2 danni**, e continua da sotto. In trincea finisce dentro senza danno |
| Trappola o fuoco | scattano come se ci fosse entrato |
| Bordo della mappa o burrone | si ferma, nessun danno |

- **Quanto pesa:** oggi ci sono 0,9 scoppi e 1,3 soldati spinti a partita, un terzo contro qualcosa.

## 3. Crolli

- **Cosa cade:** gli oggetti alti che si rompono: scaffali, librerie, armadi, schedari, distributori, server, pile di mattoni, bancarelle, fari e lampioni.
- **Quando:** al terzo attacco, o subito con uno scoppio, come oggi.
- **Da che parte:** lontano da chi ha dato l'ultimo colpo. Gli oggetti lunghi cadono sempre di fianco.
- **Dove:** 1 casella oltre la base, 2 per i lampioni.
- **Chi c'è sotto:** **2 danni**, e si sposta nella casella libera più vicina.
- **Dopo:** la base si libera. Dove è caduto resta un mucchio che ripara e chiude il passo; regge 3 attacchi e non cade di nuovo. Se chiuderebbe l'unica strada, ci si cammina sopra.
- **Domino:** se cade su un altro oggetto alto, cade anche quello, dalla stessa parte.
- **Barile schiacciato:** perde benzina (regola 4).
- **Cambia una scelta di oggi:** al Supermercato le corsie non si rompono. Per il domino devono diventare rompibili anche loro.
- **Quanto pesa:** oggi si distrugge 0,6 ripari a partita. Con i colpi veri saranno di più.

## 4. Fuoco vivo

- **Si allarga:** a ogni fine round, un oggetto di legno, cartone o stoffa accanto alle fiamme prende fuoco al **50%**.
- **Oggetto in fiamme:** brucia **2 round**, fa fumo sulla sua casella e toglie **1** a chi comincia il turno attaccato. Poi è distrutto.
- **Limite:** dal primo fuoco si allarga al massimo di **2 passaggi**. Cemento, terra e lamiera lo fermano. Acqua e pioggia lo spengono.
- **Benzina:** quando si spara a un barile si sceglie **FAI SALTARE**, come oggi, o **BUCA**. Bucato, lascia una scia di **4 caselle** verso chi ha sparato.
- **Accendere la scia:** con un tiro (75%, al posto del tiro del turno), una molotov, uno scoppio o fiamme vicine. Prende fuoco tutta insieme per 1 round, 1 danno a chi ci sta sopra, e poi salta il barile.

## 5. Acqua e corrente

- **Acqua:** frigoriferi, distributori e serbatoi colpiti o distrutti allagano fino a **5 caselle** attorno. La pozza resta tutta la partita e spegne il fuoco.
- **Corrente:** server, frigoriferi, distributori, monitor, quadri e lampioni distrutti accanto a una pozza la elettrizzano per **2 round**.
- **Chi è nell'acqua o ci entra:** **1 danno** e **1 azione in meno** nel turno dopo. Una volta per turno.
- **Si toglie** staccando il quadro della zona, dove c'è.
- **Dove funziona già con gli oggetti di oggi:** Supermercato, Uffici e Ospedale. In Favela c'è l'acqua ma non la corrente. Magazzino e Trincee non hanno acqua.
- **Più avanti** (idea di Luca): situazioni create apposta, per esempio un corridoio allagato con il quadro in fondo.

## Come si costruisce

Si comincia quando il roster di armi di Nicholas è su `main`: tocca gli stessi file del tiro. Tre versioni, ognuna provata e pubblicata da sola:

1. **Colpi veri e onda d'urto**: fatta, v0.73
2. **Crolli e corsie del Supermercato**: fatta, v0.77
3. **Fuoco vivo, acqua e corrente**: fatta, v0.78

- File nuovi: `carte/materiali.gd`, `traiettoria.gd`, `urto.gd`, `crolli.gd`, `incendio.gd`, `corrente.gd`, `partita/partita_fisica.gd` per le anteprime, `tests/prova_fisica.gd`.
- Agganci di poche righe in `carte/battaglia_tattica.gd`: `_shoot`, `_colpo_di_guardia`, `_esplode`, `_cede`, `_end_turn`. La copertura per materiale va in `carte/tavola_carte.gd`.
- Il computer deve usarle e temerle: non lancia se spinge un compagno nel fuoco, e cerca la spinta contro il muro.
- Online: sale il numero `PROTOCOLLO`, in accordo con Kael.

**Si pubblica solo se**, su almeno 100 partite tra computer per mappa: la quota di vittorie di chi comincia non si allontana dal 50% più di oggi, i round restano tra 9 e 12, e i danni della fisica stanno sotto il 20% del totale. Poi lo provano Luca e Nicholas, che è la prova che conta.

## Scelte fatte

1. **Compagni:** un colpo mancato può ferire anche i propri. Sì (Luca, 25/12/2026).
2. **Corsie del Supermercato:** possono cadere. Sì (Luca, 25/12/2026).

## Più avanti

- **Tiro di sponda:** mirare apposta alla lamiera per colpire dietro l'angolo, 50%, 1 danno. Se ne riparla dopo aver visto i rimbalzi in partita.
- **Situazioni apposta** per acqua e corrente (idea di Luca).
