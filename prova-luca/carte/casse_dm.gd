class_name CasseDM
## IL BOTTINO DEL DEATHMATCH (richiesta di Luca, 27/12/2026): poca roba, in punti strategici che valgono lo stesso per le due squadre. Regole: BattagliaDeathmatch.
## All'inizio due casse normali in tutta la mappa, una per parte (Mappa.casse_carte, Carte.CASSE): alla stessa distanza dalle due partenze, e con dentro la stessa cosa.
## Dal round ROUND cade la CASSA SPECIALE, una alla volta, e nient'altro. L'ARMA SPECIALE resta una sola. I numeri sono IN PROVA (SOSPESI.md 62).

## Cosa puo esserci nelle due casse normali: una carta sola, la stessa in tutte e due. A volte un'arma (BattagliaArmi.TROVA) o un ferro (Carte.FERRO_PERCENTO), anche quelli in tutte e due.
const DENTRO: Array[int] = [Carte.Id.KIT, Carte.Id.PIASTRA, Carte.Id.MIRA, Carte.Id.SCATTO, Carte.Id.FUMOGENO, Carte.Id.GRANATA, Carte.Id.CLAYMORE, Carte.Id.MOLOTOV, Carte.Id.ADRENALINA]

## La cassa speciale: oltre a ricaricare chi ha roba del mestiere (BattagliaOperatori), colpi a ogni fucile della squadra e una carta forte a chi la apre.
const ROUND := 4               # la prima. L'arma speciale arriva il round prima (Carte.ARMA_ROUND)
const PAUSA := 3               # round, almeno, fra quando la aprono e la prossima: a chiamarla e la barra dell'allarme
const COLPI := 2
const FORTI: Array[int] = [Carte.Id.PIASTRA, Carte.Id.GIUBBOTTO, Carte.Id.PERFORANTE, Carte.Id.GRANATA, Carte.Id.MIRA_FINE, Carte.Id.CHIRURGICO]

## Dove cadono cassa e arma speciale: caselle alla pari per le due squadre.
const GIRO := 5                # passi in piu, al massimo, rispetto alla casella alla pari piu comoda: niente angoli sperduti
const VICINO := 3              # mai addosso a qualcuno: caselle dal soldato piu vicino
const LONTANE := 5             # caselle fra la cassa, l'arma speciale e la cassa di prima
