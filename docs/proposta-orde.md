# Sopravvivenza a orde (scelte di Luca, 25/12/2026)

Prende il posto dei 15 round della Sopravvivenza zombie. **Nel gioco dalla v0.73**, con il roster di armi di Nicholas.

## Deciso da Luca
- **Dieci orde**, sempre più dure, con un numero contato di morti. Finiti tutti, l'orda è respinta.
- **Un round di pausa** tra una e l'altra, senza arrivi.
- **Nessun avviso** su cosa arriva o da dove.
- Finita la decima si apre l'**uscita**: basta che ne esca uno.
- Si comincia **tutti con la pistola**. Le altre armi si trovano: sono quelle di Nicholas (`carte/armeria.gd`).
- **Giubbotti antiproiettile** e **gadget** da trovare in giro.

## Come è costruita (numeri in prova, in `carte/ondate.gd`)
- Pistola: GRILLO, colpi senza fine. Se ne trovano di migliori, senza fine anche quelle. Le altre armi hanno da 5 a 10 colpi e i numeri del roster; i colpi che si trovano vanno a loro.
- Ognuno trova solo armi del suo ruolo. Da quale orda: `DA_ORDA`. Quelle a pompa feriscono anche chi sta attaccato al bersaglio.
- A ogni pausa arriva una cassa in un punto a caso: colpi e una benda, più un'arma oppure un giubbotto e un gadget. Dopo un boss, tutto.
- Giubbotto leggero: assorbe 2 danni. Pesante: 4, ma una casella in meno. Finché regge, un morso al busto non apre ferite.
- Gadget: mina, filo, molotov, barricata e granata restano le carte di sempre. Nuovi: radiosveglia (attira i morti), torretta, adrenalina (un'azione in più).
- Un boss alla quinta orda, tutti e due alla decima. Il rumore al massimo fa entrare subito chi manca, più due.

## Per chi lavora sulle armi
Arma nuova nel roster: basta una riga in `Ondate.DA_ORDA` con l'orda da cui si trova. Se manca, `prova_ondate` lo dice. I colpi per famiglia sono in `Arsenale.COLPI_DI`.
