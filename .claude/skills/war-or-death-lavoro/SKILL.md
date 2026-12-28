---
name: war-or-death-lavoro
description: Come si comincia, si prova e si carica un lavoro su WAR OR DEATH - prenotazione dei file, branch, prove, unione su main, versione, diario. Usala prima di modificare qualsiasi file della repo e quando l'utente dice "metti online", "carica", "unisci", "pubblica".
---

# Un lavoro, dall'inizio alla fine

## Prima
1. `git fetch origin main` e parti da li. Leggi `AVVISI.md`, `IN-CORSO.md` e le ultime voci di `MODIFICHE.md`.
2. Trova l'area nella tabella di `AGENTS.md`. Se un file e occupato non toccarlo: lavora su altro, oppure dillo a chi ti parla e scrivi in `AVVISI.md`.
3. Aggiungi la tua riga in `IN-CORSO.md` con i file esatti e caricala su `main` da sola. Se la sessione puo caricare solo sul suo branch, usa una PR con la sola prenotazione e uniscila subito.
4. Idee, regole, numeri e mappe li scelgono Nicholas e Luca: se non l'hanno detto, proponi e aspetta. Grafica: mano libera.

## Durante
- Una cosa alla volta. Funzione nuova = file nuovo, con poche righe di aggancio nei file di tutti.
- Se intanto `main` si muove: `git merge origin/main`, tenendo il lavoro di tutti e due.

## Prima di unire
- `GODOT=<eseguibile Godot 4.8> bash .github/crea_build.sh`: tutte OK.
- Se cambia qualcosa che si vede, guarda una schermata. Quello che non hai provato, dillo.
- Se il gioco cambia: voce in cima a `prova-luca/VERSIONI.md`, corta e scritta per chi gioca (il launcher mostra i primi 420 caratteri, e nel gioco la si legge intera nella pagina NOVITA; se hai una bella schermata, mettila in `interfaccia/novita/v0.xxx.jpg`, 1086x272), e stesso numero in `carte/carte.gd`.
- Voce in cima a `MODIFICHE.md`; togli la tua riga da `IN-CORSO.md`; cose da scegliere in `SOSPESI.md`.
- Commit in italiano, con `Per: Luca` o `Per: Nicholas` prima di Co-Authored-By.

## Unire
- Unisci tu su `main`, senza aspettare approvazioni. Mai `push --force`.
- Se il gioco e cambiato, controlla che **Pubblica build** finisca verde e che sia uscita la release. Se fallisce, si sistema subito.

## Rapporto
Cosa cambia per chi gioca, cosa e stato provato e cosa no.
