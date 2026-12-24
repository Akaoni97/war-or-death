class_name Quota
## Piani alti (Nicholas, 24/12/2026). I numeri sono tutti qui. Valgono solo sulle mappe che hanno altezze (oggi la Favela).
##
## Ogni casella ha una quota in mezzi piani: 0 strada, 1 meta scala, 2 primo tetto, 3 meta scala, 4 secondo tetto.
##   SI SALE solo dalle scale: tra due caselle vicine si passa se la differenza e al massimo mezzo piano.
##   SI VEDE con l'altezza vera: dal tetto si guarda oltre i muri e le baracche, ma non sotto la propria grondaia.
##   DALL'ALTO, un piano sopra: un passo di gittata in piu, e casse e sacchi non riparano chi sta sotto. I muri si.
##   DAL BASSO: chi sta sul bordo del tetto e in copertura.
##   Coltello, cure, casse ed esplosioni non passano da un piano all'altro.

const PIANO := 2               # mezzi piani in un piano: da qui in su si e "in alto"
const GITTATA := 1             # caselle in piu sparando dall'alto. 0 = regola spenta
const MEZZO := 0.6             # quanto e alto mezzo piano, per la grafica


static func nome(q: int) -> String: return "SULLA STRADA" if q <= 0 else ("SULLE SCALE" if q % 2 == 1 else "%d° PIANO" % (q / PIANO))
