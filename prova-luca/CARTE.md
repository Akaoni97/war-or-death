# Il gioco: carte, vita per ruolo e scudo

Dal 22/12/2026 questa è **la** partita (scelta di Luca): si chiama **DeathMatch** (Nicholas) e nel menu e la prima voce. La partita base senza carte resta solo nel codice, sotto a questa. I numeri sono da rivedere dopo averci giocato.

## Regole

| | Partita base | Gioco |
|---|---|---|
| Limite | 15 round | 30 round |
| Vita | 4 per tutti | Medico 7, Pesante 7, Assalto 6, Genio 6, Cecchino 5 |
| Scudo | no | Pesante 3. Si consuma prima della vita e non ricresce |
| Carte | no | ogni operatore ha la sua mano, si trovano nelle casse |
| Medico | come gli altri | 3 dardi curativi, rianima i compagni |

- **Una mano per operatore:** 1 carta a testa all'inizio, massimo 3. Le usa solo lui. A turno non si pesca. Chi cade perde le sue carte.
- **Casse:** 10 oggetti già sulla mappa, segnati in giallo. Un operatore accanto spende 1 azione e trova 1 carta. La carta va a chi apre. Ogni cassa vale una volta sola e poi resta vuota. L'avversario scopre che è vuota solo quando la vede.
- **Rifornimenti:** ogni 5 round (inizio dei round 6, 11, 16...) arrivano 2 casse nuove, annunciate a tutti. Contengono solo equipaggiamento forte: piastra, giubbotto, perforante o granata. Cadono a distanza simile dalle due partenze e non chiudono mai un passaggio. Restano sulla mappa come riparo.
- Eliminare un nemico fa trovare una carta a chi lo elimina.
- Mazzo di squadra di 18 carte, 2 copie per tipo. Quando finisce si rimescolano le usate.
- L'avversario vede quante carte ha la tua squadra, non quali.
- Giocare una carta costa 1 azione dell'operatore che la usa. Scatto è gratis.

**Medico**

- **Dardi:** 3 per partita. Con il medico scelto, click su un compagno ferito entro 5 caselle e in vista: +2 vita, 1 azione.
- **Rianimare:** chi cade resta a terra per 2 turni della sua squadra. Il medico accanto spende 1 azione e lo rialza con 3 vita. Agisce dal turno dopo.
- Se qualcuno sta sopra il corpo non si può rianimare. Se cade il medico non si salva più nessuno.

| Carta | Effetto |
|---|---|
| Mira stabile | il prossimo tiro passa dal 75% al 95% |
| Perforante | il prossimo tiro ignora coperture e giubbotto |
| Granata | 2 danni in 3x3, amici compresi. Lancio 5 caselle, i muri riparano |
| Fumogeno | blocca la vista in 3x3 per 2 round, **4 se lo lancia il Genio**; da vicino ci si vede. Lancio 5 caselle |
| Scatto | prossimo movimento +3 caselle |
| Piastra | +2 scudo |
| Kit medico | +2 vita a sé o a un compagno accanto |
| Drone | scopre i nemici in 5x5 per quel turno, ovunque |
| Giubbotto | per 6 round i tiri fanno 1 danno, come in copertura. La tua squadra vede un simbolo e una barra blu che si accorcia a ogni round. **L'avversario non sa chi lo porta**, nemmeno il computer: contro di lui legge "danno fino a 2" |

## Grafica

- Illustrazione a tutta carta, nome, un numero grande con l'effetto. In alto a destra il costo: una tacca azzurra per azione, o GRATIS. Il colore e il simbolo dicono il tipo: rosso attacco, blu difesa, giallo tattica, verde cura.
- In basso a destra c'è la mano dell'operatore scelto. Sotto il mouse la carta si ingrandisce e mostra la spiegazione. Le carte giocate o trovate compaiono in grande a sinistra.
- Nei riquadri degli operatori i segnalini colorati dicono quante carte ha ognuno e di che tipo.
- Illustrazioni fatte da noi: modelli 3D scritti in `strumenti/carte_arte.py` e resi con Blender, cornice in `strumenti/carte_cornice.py`. Nessun asset esterno. Font Black Ops One e Share Tech Mono (OFL), gli stessi del launcher.

## Cosa hanno scelto Luca e Nicholas, e cosa no

- **Luca:** 30 round, vita diversa per ruolo con più vita a Medico e Pesante, 3 di scudo, giubbotto per 6 round, carte da cercare in giro per la mappa. Medico: 3 dardi da +2 vita da lontano, rianimazione entro 2 turni.
- **Nicholas:** casse che restano vuote, casse nuove dopo un po' con equipaggiamento, una mano per operatore, fumogeno a tutti e migliore per il Genio, carte illustrate. Ha detto sì ai numeri: 1 carta all'inizio, 3 al massimo, rifornimenti ogni 5 round, fumo del Genio 4 round.
- **Proposto da Claude, da confermare:** vita esatta di ogni ruolo, carta per eliminazione, niente pescata a turno, numero e posizione delle casse, gittata dei dardi, 3 vita da rianimato, costi, numeri delle altre carte.

## Da decidere

- Armi nelle casse di rifornimento: quali, con che gittata e danno.
- I numeri qui sopra, dopo averla provata insieme.

## Cosa dicono le prove

199 partite CPU contro CPU: 11,3 round in media, 111 vittorie del blu e 88 del rosso. Si aprono in media meno di 1 rifornimento a partita. Con le regole attuali: 6,8 round, 6 a 18 su 24 partite. Tra persone può andare diversamente.

    godot --headless --path . -s res://tests/prova_carte.gd
    godot --headless --path . -s res://tests/prova_carte_schermo.gd

## Dove si cambia

- `carte/carte.gd`: versione, carte, casse, medico, testi, numeri. le prime righe hanno mano, casse e rifornimenti
- `carte/carta_vista.gd`: disegno della carta
- `carte/unita_carte.gd`: vita e scudo
- `carte/battaglia_carte.gd`: regole
- `partita/partita_carte.gd`: comandi e scritte
- `impostazioni/impostazioni.gd`: pannello impostazioni, autonomo. Per agganciarlo a un altro menu bastano `Impostazioni.new()` e `apri()`
- `carte/cpu_carte.gd`: come la CPU usa le carte
