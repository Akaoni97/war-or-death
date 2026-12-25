# Sopravvivenza a orde (scelte di Luca, 25/12/2026)

Prende il posto dei 15 round della Sopravvivenza zombie. **In costruzione**: esce insieme al roster di armi di Nicholas.

## Deciso da Luca
- **Dieci orde**, sempre più dure, con un numero contato di morti. Finiti tutti, l'orda è respinta.
- **Un round di pausa** tra una e l'altra, senza arrivi.
- **Nessun avviso** su cosa arriva o da dove.
- Finita la decima si apre l'**uscita**: basta che ne esca uno.
- Si comincia **tutti con la pistola**. Le altre armi si trovano: si aspettano quelle di Nicholas (`carte/armeria.gd`).
- **Giubbotti antiproiettile** e **gadget** da trovare in giro.

## Come è costruita (numeri in prova, in `carte/ondate.gd`)
- Pistola: colpi senza fine, danno 2 (1 dietro un riparo), 5 caselle. I colpi che si trovano vanno all'arma trovata.
- A ogni pausa arriva una cassa in un punto a caso: colpi e una benda, più un'arma oppure un giubbotto e un gadget. Dopo un boss, tutto.
- Giubbotto leggero: assorbe 2 danni. Pesante: 4, ma una casella in meno. Finché regge, un morso al busto non apre ferite.
- Gadget: mina, filo, molotov, barricata e granata restano le carte di sempre. Nuovi: radiosveglia (attira i morti), torretta, adrenalina (un'azione in più).
- Un boss alla quinta orda, tutti e due alla decima. Il rumore al massimo fa entrare subito chi manca, più due.

## Per chi lavora sulle armi
Le regole nuove stanno in classi figlie (`BattagliaOndate`, `CpuOndate`, `partita_ondate.gd`): i file occupati non si toccano. Quando il roster è su `main`, la pistola e le armi da trovare si prendono da lì.
