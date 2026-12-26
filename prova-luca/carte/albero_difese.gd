class_name AlberoDifese
## L'ALBERO DELLE DIFESE di DIFENDI O MUORI (Nicholas, 26/12/2026: "un albero di sblocco difese fatto benissimo"). Solo dati e conti; lo si vede in interfaccia/schermata_albero.gd.
##
## Ogni orda respinta vale un PROGETTO. Di giorno si spendono per aprire una difesa nuova: serve quella prima sul suo ramo, e il suo giorno.
## In nove orde si guadagnano nove progetti e aprire tutto ne costa tredici: ogni partita si sceglie una strada. A partita nuova si ricomincia.

const D := Difendi.Difesa
const A_ORDA := 1              # progetti per ogni orda respinta

## I quattro rami, dall'alto in basso.
const RAMI := [
	{nome = "MURA", dice = "chiudono e fanno perdere tempo", colore = Color(1.0, 0.66, 0.26)},
	{nome = "TRAPPOLE", dice = "fanno male a chi ci passa", colore = Color(1.0, 0.33, 0.22)},
	{nome = "CORRENTE", dice = "vivono del generatore", colore = Color(0.36, 0.78, 1.0)},
	{nome = "SQUADRA", dice = "le usano i soldati", colore = Color(0.52, 0.95, 0.40)},
]
const COLONNE := [1, 1, 3, 3, 5, 7]     # il giorno di ogni colonna
const RIGHE := 7

## ramo, giorno da cui si puo aprire, dopo quale (-1: gia aperta), quanti progetti, posto sul pannello (colonna, riga)
const NODI := {
	D.BARRICATA: {ramo = 0, giorno = 1, dopo = -1, costo = 0, posto = Vector2i(0, 0)},
	D.SACCHI: {ramo = 0, giorno = 1, dopo = -1, costo = 0, posto = Vector2i(0, 1)},
	D.CAVALLO: {ramo = 0, giorno = 3, dopo = D.BARRICATA, costo = 1, posto = Vector2i(2, 0)},
	D.RICCIO: {ramo = 0, giorno = 3, dopo = D.CAVALLO, costo = 1, posto = Vector2i(3, 0)},
	D.CANCELLO: {ramo = 0, giorno = 3, dopo = D.SACCHI, costo = 1, posto = Vector2i(2, 1)},
	D.TORRE: {ramo = 0, giorno = 5, dopo = D.CANCELLO, costo = 1, posto = Vector2i(4, 1)},
	D.FILO: {ramo = 1, giorno = 1, dopo = -1, costo = 0, posto = Vector2i(0, 2)},
	D.CHIODI: {ramo = 1, giorno = 1, dopo = -1, costo = 0, posto = Vector2i(1, 2)},
	D.MINA: {ramo = 1, giorno = 1, dopo = -1, costo = 0, posto = Vector2i(0, 3)},
	D.BARILE: {ramo = 1, giorno = 3, dopo = D.MINA, costo = 1, posto = Vector2i(2, 3)},
	D.FOSSA: {ramo = 1, giorno = 5, dopo = D.CHIODI, costo = 1, posto = Vector2i(4, 2)},
	D.CARICA: {ramo = 1, giorno = 5, dopo = D.BARILE, costo = 1, posto = Vector2i(4, 3)},
	D.RIPETITORE: {ramo = 2, giorno = 1, dopo = -1, costo = 0, posto = Vector2i(0, 4)},
	D.FARO: {ramo = 2, giorno = 1, dopo = -1, costo = 0, posto = Vector2i(1, 4)},
	D.RECINZIONE: {ramo = 2, giorno = 1, dopo = -1, costo = 0, posto = Vector2i(0, 5)},
	D.TORRETTA: {ramo = 2, giorno = 1, dopo = -1, costo = 0, posto = Vector2i(1, 5)},
	D.SIRENA: {ramo = 2, giorno = 3, dopo = D.FARO, costo = 1, posto = Vector2i(2, 4)},
	D.LANCIAFIAMME: {ramo = 2, giorno = 7, dopo = D.TORRETTA, costo = 2, posto = Vector2i(5, 5)},
	D.MUNIZIONI: {ramo = 3, giorno = 1, dopo = -1, costo = 0, posto = Vector2i(0, 6)},
	D.BANCO: {ramo = 3, giorno = 5, dopo = D.MUNIZIONI, costo = 1, posto = Vector2i(4, 6)},
	D.MORTAIO: {ramo = 3, giorno = 7, dopo = D.BANCO, costo = 2, posto = Vector2i(5, 6)},
}


static func iniziali() -> Dictionary[int, bool]:
	var out: Dictionary[int, bool] = {}
	for q: int in NODI: if NODI[q].dopo < 0: out[q] = true
	return out


## Perche adesso non si puo aprire. "" = si puo.
static func manca(q: int, aperte: Dictionary, giorno: int, progetti: int) -> String:
	if not NODI.has(q): return "non esiste"
	var n: Dictionary = NODI[q]
	if aperte.has(q): return "già aperta"
	if not aperte.has(n.dopo): return "prima serve: %s" % Difendi.voce(n.dopo).nome
	if giorno < n.giorno: return "si apre dal giorno %d" % n.giorno
	return "" if progetti >= n.costo else ("serve un progetto: respingete un'orda" if n.costo - progetti == 1 else "servono %d progetti" % n.costo)


static func apribili(aperte: Dictionary, giorno: int, progetti: int) -> Array: return NODI.keys().filter(func(q: int) -> bool: return manca(q, aperte, giorno, progetti) == "")
