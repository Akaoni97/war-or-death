# BOZZA: carte, vita per ruolo e scudo

**Per Nicholas:** Luca dice di provare la nuova meccanica e di cambiare quello che ti va. È una bozza, niente è deciso. La grafica delle carte è lasciata a te: qui ci sono solo scritte.

Per provarla: apri `prova-luca/project.godot` con Godot 4.8, poi la scena `bozza_carte.tscn`, e premi F6. Il gioco normale (F5) non cambia.

## Regole

| | Adesso | Bozza |
|---|---|---|
| Limite | 15 round | 30 round |
| Vita | 4 per tutti | Medico 7, Pesante 7, Assalto 6, Genio 6, Cecchino 5 |
| Scudo | no | Pesante 3. Si consuma prima della vita e non ricresce |
| Carte | no | mazzo di squadra, si trovano nelle casse |
| Medico | come gli altri | 3 dardi curativi, rianima i compagni |

- Si parte con 3 carte, massimo 5 in mano. A turno non si pesca.
- **Casse:** 10 oggetti già sulla mappa, segnati in giallo. Un operatore accanto spende 1 azione e trova 1 carta. Ogni cassa vale una volta sola. L'avversario scopre che è vuota solo quando la vede.
- Eliminare un nemico fa pescare una carta.
- Mazzo di 18 carte, 2 copie per tipo. Quando finisce si rimescolano le usate.
- L'avversario vede quante carte hai, non quali.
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
| Fumogeno | blocca la vista in 3x3 per 2 round, da vicino ci si vede. Lancio 5 caselle |
| Scatto | prossimo movimento +3 caselle |
| Piastra | +2 scudo |
| Kit medico | +2 vita a sé o a un compagno accanto |
| Drone | scopre i nemici in 5x5 per quel turno, ovunque |
| Giubbotto | per 6 round i tiri fanno 1 danno, come in copertura |

## Cosa ha scelto Luca e cosa no

- **Luca:** 30 round, vita diversa per ruolo con più vita a Medico e Pesante, 3 di scudo, giubbotto per 6 round, 3 carte iniziali, carte da cercare in giro per la mappa, solo scritte. Medico: 3 dardi da +2 vita da lontano, rianimazione entro 2 turni.
- **Proposto da Claude, da confermare:** vita esatta di ogni ruolo, mazzo unico di squadra, limite di 5 carte, carta per eliminazione, niente pescata a turno, numero e posizione delle casse, gittata dei dardi, 3 vita da rianimato, costi, numeri delle altre carte.

## Da decidere

- Le casse restano vuote o si riempiono di nuovo dopo qualche round?
- Mazzo di squadra, oppure una mano per ogni operatore come in Demeo?
- Il fumogeno è anche il mestiere del Genio: resta a tutti, o il suo sarà migliore?

## Cosa dicono le prove

40 partite CPU contro CPU: 10,6 round in media (da 6 a 18), 20 vittorie a testa. A partita si aprono in media 2 casse, con 2 dardi e 2 rianimazioni. Con le regole attuali: 6,8 round, 6 a 18 su 24 partite. Tra persone può andare diversamente.

    godot --headless --path . -s res://tests/prova_carte.gd
    godot --headless --path . -s res://tests/prova_carte_schermo.gd

## Dove si cambia

- `bozza_carte/carte.gd`: versione, carte, casse, medico, testi, numeri. `PESCA_A_TURNO = 1` fa tornare la pescata automatica
- `bozza_carte/unita_carte.gd`: vita e scudo
- `bozza_carte/battaglia_carte.gd`: regole
- `bozza_carte/partita_carte.gd`: comandi e scritte
- `impostazioni/impostazioni.gd`: pannello impostazioni, autonomo. Per agganciarlo a un altro menu bastano `Impostazioni.new()` e `apri()`
- `bozza_carte/cpu_carte.gd`: come la CPU usa le carte
