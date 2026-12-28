# L'HUD durante la partita

Ogni modalita ha il suo aspetto, approvato da Nicholas il 26/12/2026. Lo schema e uno solo: stato in alto, squadra in basso a sinistra, armi e azioni in mezzo, carte e fine turno a destra.

| Tema | Modalita | Aspetto |
| --- | --- | --- |
| `zombie` | Sopravvivenza Zombie | lamiera, foto col nastro, pennarello |
| `dm` | DeathMatch, da soli e in due | sala operativa |
| `inc` | Incursione | cemento e strisce di pericolo |
| `dif` | Difendi o Muori | quadro elettrico: verde di giorno, rosso di notte |
| `est` | Estrazione (quando arriva su `main`) | uffici: cartellini del personale e insegna d'uscita |

- `tema_hud.gd`: colori, caratteri, pezzi, icone. `vestito_hud.gd`: posti e disegno. `schede_hud.gd`: la squadra. `giorno_hud.gd`: Difendi o Muori. `estrazione_hud.gd`: Estrazione, si accende da solo se c'e la scena `partita_estrazione.tscn`.
- Il vestito non decide niente: prende i comandi che i `partita_*.gd` hanno gia preparato, li sposta e li ridisegna. Tasti, regole e spiegazioni restano la.
- `plancia_hud.gd`: armi, azioni e mossa in un pannello solo, in tutte le modalita (scelta di Nicholas del 27/12/2026). Lo schema e lo stesso, il materiale no: `pezzi/<tema>_plancia.png` (lamiera, cemento, quadro elettrico, uffici; il DeathMatch e disegnato) e i corpi e i grigi in `STILE`. Zombie e Difendi o Muori hanno quattro posti per le armi, le tasche e i rimedi (`_posti()`, `posto_morti()`); di giorno in Difendi la plancia sparisce. I numeri vengono dalla partita; perche un tasto e spento lo dice `motivo()`: una regola nuova che ne spegne uno va aggiunta la.
- **Una modalita nuova**: una riga in `TemaHud.SCENE` (nome della scena -> tema). Senza, tiene l'interfaccia di prima. Le scene che non hanno le carte non possono usarlo.
- **Un comando nuovo**: una riga `_voce(...)` in `VestitoHud._tasti()`, con icona, nome e lettera. Con `false` in fondo compare solo quando serve.
- **Uno striscione**: `vestito.striscione("TITOLO", "sotto", rosso, "icona")`. Dura due secondi e non ferma niente.
- **Scritte nuove**: anche in `interfaccia/lingua_en_altre.gd` (`lingua_en.gd` e pieno).
- `pezzi/*.png` sono al doppio della misura e hanno attorno il margine dell'ombra (`TemaHud.SPORGE`). Nessuna scritta dentro le immagini.
- Pezzi e icone fatti da noi. Caratteri: SIL Open Font License, licenze in `interfaccia/font/OFL-*.txt`.
- **Una finestra importante** (stanza online, regole, chi comanda chi): si estende `LastraHud` (`lastra_hud.gd`), `veste("zombie"|"dm"|"coop"|"inc"|"dif")`, si scrive in `_scrivi()` e i tasti si fanno con `tasto(...)`. Le misure partono dall'angolo in alto a sinistra di una lastra da 1240x810; se lo schermo e piccolo si rimpicciolisce da sola. Le immagini senza scritte sono in `lastre/`.
- **Le regole di una modalita**: `_regole()` nel suo `partita_*.gd` da titolo, tre passi e fino a otto caselle; `prova_hud` controlla che si leggano nelle due lingue.
