# Operatori nuovi (richiesta di Luca, 25/12/2026)

> "Voglio tipo quelli che ci sono in Demeo, tipo quella che ha Cana: fai un operatore maschio che può evocare un cane robot, più o meno con le stesse. Il mago magari fai uno con il lanciagranate, con i proiettili che si trovano tra le carte. Magari facciamo una cassa apposta che quando un operatore la trova ricarica a tutti questi proiettili speciali. Ed altri così. Vedi tu."

Le idee del cane, del lanciagranate e della cassa sono di Luca. Numeri e dettagli li ha scelti Claude: sono in prova. Di Demeo si prende lo spirito, non nomi, disegni o testi.
Escono uno o due alla volta, ognuno con le sue prove.

## 1. Cinofilo (da chi ha Cana)
- Vita 6, passo 3, mitra o fucile come l'Assalto.
- **CANE**, 1 azione: mette a terra il cane robot su una casella accanto. Uno alla volta.
- Il cane ha vita 4, passo 5, morso da 2 danni a chi ha accanto. Non spara, non usa carte e casse.
- **Si muove da solo** a fine turno della squadra: va dalla preda e morde; senza prede torna vicino al padrone.
- La preda è l'ultimo nemico a cui il Cinofilo ha sparato in quel turno, se no quello in vista più vicino.
- Vede come un soldato, quindi scopre i nemici. Le trappole le prende lui.
- Distrutto, si può rimettere a terra dopo 3 round. Se resta solo il cane, la squadra ha perso.

## 2. Granatiere (dal mago)
- Vita 6, passo 3. Oltre all'arma ha il **LANCIAGRANATE**, al posto del tiro: gittata 7, non serve vedere il bersaglio ma la linea libera sì.
- Tre colpi speciali: **esplosivo** (2 danni, 3x3), **incendiario** (fuoco 3x3 per 2 round), **stordente** (1 azione in meno al prossimo turno, 3x3).
- Parte con uno per tipo. Gli altri si trovano: carta **COLPO SPECIALE** nel mazzo, che ne dà uno a caso.

## 3. Cassa speciale
- Una sulla mappa, riconoscibile da lontano. Chi la apre **ricarica tutta la squadra**: colpi speciali del Granatiere, dardi del Medico, telecamera dell'Esploratore, cane distrutto del Cinofilo.
- Dopo 5 round ne arriva un'altra.

## 4. Altri due (fatti nella v0.80, regole precise in `prova-luca/CARTE.md`)
- **Ombra** (dall'assassino): 1 azione e non lo si vede fino al suo prossimo turno, o finché non attacca. Coltello più cattivo.
- **Comandante** (dal bardo): dà un'azione a un compagno vicino, una volta per turno.

## Per chi lavora sul codice
- Regole in una classe nuova sopra a `BattagliaFisica`, scena sopra a `partita_fisica.gd`: gli altri file si toccano con poche righe.
- Il cane è un'unità vera (`units`), aggiunta a partita iniziata come fanno gli zombie: colpi, granate, trappole e guardie lo prendono senza codice in più.
- Cambia il protocollo online.
