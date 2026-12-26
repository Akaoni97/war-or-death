# WAR OR DEATH - Prova Luca

Apri `project.godot` con Godot 4.8 e premi F5.

| Comando | Cosa fa |
|---|---|
| Click | sceglie un operatore, lo muove su una casella blu, spara a un bersaglio rosso |
| Tab, 1-5 | cambia operatore |
| Spazio | fine turno |
| WASD, tasto centrale | sposta la visuale |
| Q/E, tasto destro | ruota |
| Rotella | zoom |
| Esc | menu |

## Dove mettere le mani

Una cartella per area, con dentro codice, modelli e immagini di quell'area: la mappa completa e in `AGENTS.md`.

- `mappe/mappa.gd`: muri e porte in `_layout()`, oggetti in `_props()`, luci in `_lights()`
- `mappe/mappa_supermercato.gd`: il Supermercato. Si disegna mezza pianta, l'altra meta la fa `_specchio()`. Corsie in `CORSIE`, sui bordi tra le caselle
- `partita/partita.gd`: comandi, turni, interfaccia, partenze (`START`); `partita/partita_carte.gd` ci aggiunge carte, casse e medico; `partita/partita_tattica.gd` trappole, guardia, fuoco e il resto del combattimento; `partita/partita_vista.gd` la vista in avanti
- `regole/cpu.gd`: avversario
- `operatori/unit.gd`: movimento e gittata dei ruoli
- `operatori/libreria.gd`: elenco degli operatori che si possono scegliere, squadra salvata, squadra a caso del computer
- `carte/avversari.gd`: le squadre avversarie, una per livello di difficolta; `interfaccia/selezione_avversario.gd` la schermata per sceglierle
- `interfaccia/selezione_squadra.gd`: schermata per scegliere la squadra
- `regole/battle.gd`: regole (percentuale, danno, round)

`board.gd`, `battle.gd` e `unit.gd` sono copie identiche di quelle in `scripts/rules/` della repo.

## I ruoli

Il corpo e comune (`strumenti/man.py`), l'equipaggiamento sta in `strumenti/ruoli.py`. Ogni ruolo si riconosce dalla sagoma:

| Ruolo | Da cosa si riconosce |
|---|---|
| Assalto | visore notturno a quattro occhi abbassato, mezza maschera balistica |
| Medico | zaino, casco e fasce chiari con croce verde (non rossa: la croce rossa e un emblema protetto) |
| Pesante | casco d'acciaio con feritoia accesa, corazza, mitragliatrice con nastro |
| Cecchino | cappuccio e mantella sfrangiati, monocolo, fucile lungo con ottica |
| Genio | maschera antigas, bretelle gialle, pala, cavo arancione |
| Esploratore | cappello floscio da giungla con cuffie, telecamera sullo zaino |
| Cinofilo | cappellino con cuffie, manica da addestratore, telecomando al petto; accanto ha il cane robot (`strumenti/cane_robot.py`, `operatori/pedina_cane.gd`) |
| Granatiere | bandoliera di colpi da 40, lanciagranate a tamburo sulla schiena |
| Ombra | cappuccio liscio con visore a fessura, mantellina a brandelli, due lame in croce sulla schiena, niente zaino; sparita si disegna con `operatori/ombra.gdshader` |
| Comandante | basco rosso, baffi e sigaro, binocolo, radio con l'antenna e il gagliardetto della squadra |
| Guastatore | elmetto giallo da cantiere con lampada, occhialoni e maschera antipolvere, sei panetti di C4, bobina di cavo e mazza sulla schiena |

La squadra si legge da base, spalle, pannelli (materiale 6) e luci tattiche (materiale 7), su elmetto, spalle, petto e schiena. Le tinte delle divise stanno in `Mappa.make_material`. Tela, cordura, fettucce e graffi sono due immagini (`operatori/texture/`) fatte da `strumenti/tessuti_texture.py` e usate da `mappe/uber.gdshader`. I ritratti si rifanno con `strumenti/ritratti.gd`. Ogni ruolo ha un solo modello con lo scheletro. `operatori/scheletro.gd` contiene le pose (riposo, mira, ginocchio, corsa, caduta): si cambiano li, senza rifare i modelli. `operatori/pedina.gd` passa dall'una all'altra; un operatore fermo non consuma niente. Le ossa nascono in `strumenti/ossa.py`.

Ogni modello contiene versioni piu leggere che Godot usa da solo da lontano.

## Prove

    godot --headless --path . -s res://tests/prova_regole.gd
    godot --headless --path . -s res://tests/prova_partite.gd
    godot --headless --path . -s res://tests/prova_ruoli.gd

## Rifare i modelli

Operatori e oggetti sono generati da codice, nessun asset esterno. Servono Python con `numpy`, `scikit-image` e `fast-simplification`. Da `strumenti/`:

    python man.py tutti 1.8
    python props.py
    godot --headless --path .. -s res://strumenti/bin2res.gd -- <percorso assoluto di strumenti/out>

I morti sono in `strumenti/zombie.py` (le sei persone del Vagante, i Corridori, l'Urlatore) e `strumenti/morti.py` (tutti gli altri): stesso giro, `python morti.py <nome> 1.6` e poi `bin2res.gd`. Le voci di prima in `strumenti/suoni_zombie.py`, sintetizzate da zero:

    python suoni_zombie.py ../audio/effetti

## Avvio e aggiornamenti (Windows)

Si gioca dal launcher radio WAR OR DEATH (cartella `launcher/` nella repo, zip nella GitHub Release): scarica il gioco e aggiorna da solo a ogni nuova build. La vecchia icona desktop `avvio/` e stata rimossa perche superata dal launcher.
