class_name Lanciagranate
## L'arma in piu del Granatiere (idea di Luca, 25/12/2026, docs/proposta-operatori.md). I numeri sono IN PROVA (SOSPESI.md).
## Si usa al posto del tiro. I colpi si trovano nelle carte COLPO SPECIALE e nella cassa speciale.

enum Colpo { ESPLOSIVO, INCENDIARIO, STORDENTE }
const NOMI := ["ESPLOSIVO", "INCENDIARIO", "STORDENTE"]
const FA := ["2 danni in 3x3", "fuoco in 3x3 per 2 round", "in 3x3 un'azione in meno al prossimo turno"]
const COLORI := [Color(1.0, 0.62, 0.2), Color(1.0, 0.32, 0.12), Color(0.62, 0.85, 1.0)]
const INIZIO := 1              # colpi di ogni tipo a inizio partita
const MASSIMO := 5             # quanti ne porta in tutto (Luca: tre all'inizio, cinque al massimo)
const GITTATA := 7             # serve la linea libera, non serve vedere chi c'e
const CARTE_NEL_MAZZO := 4     # carte COLPO SPECIALE, solo se in squadra c'e il Granatiere

## La cassa speciale: chi la apre ricarica tutta la squadra. La vedono tutti, vale per chi arriva prima.
const CASSA_ROUND := 3         # quando arriva la prima
const CASSA_OGNI := 5          # round fra quando la aprono e la prossima
const CASSA_COLPI := 1         # colpi di ogni tipo al Granatiere, finche ci stanno


static func ci_sta(u: UnitaCarte) -> bool: return u.colpi[0] + u.colpi[1] + u.colpi[2] < MASSIMO
