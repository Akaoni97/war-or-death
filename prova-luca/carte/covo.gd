class_name Covo
extends Armadio
## IL COVO del Bottino (Luca, 29/12/2026): la casa dove si portano i soldi. E un armadio come quello dell'Estrazione, ma suo e separato, piu i soldi, i colpi riusciti e i potenziamenti di ogni operatore comprati al mercato nero.
## I soldi si accumulano e non si perdono mai. Chi cade perde sacco e roba addosso, come in Estrazione; i potenziamenti restano (scelte di Luca). Tutti i prezzi sono IN PROVA (SOSPESI.md).

const INIZIO := 300                              # quanto c'e in cassa la prima volta
const VECCHIO_SACCO := 600                       # i sacchi portati al Comando prima che nascesse il Bottino: valgono come quelli della Banca

## I potenziamenti: per operatore, a livelli, per sempre. costi: uno per livello, sempre piu cari. valore: quanto da ogni livello.
const MODIFICHE := {
	"mira": {nome = "Mirino tarato", valore = 5, dice = "+5% a colpire", costi = [250, 450, 700]},
	"vita": {nome = "Pelle dura", valore = 1, dice = "+1 vita", costi = [200, 350, 550]},
	"passo": {nome = "Gambe buone", valore = 1, dice = "una casella in più a ogni mossa", costi = [500]},
	"muto": {nome = "Silenziatore", valore = 1, dice = "i suoi spari non svegliano le guardie", costi = [600]},
	"danno": {nome = "Munizioni pesanti", valore = 1, dice = "+1 danno a ogni colpo", costi = [900]},
	"azione": {nome = "Sangue freddo", valore = 1, dice = "un'azione in più a ogni turno", costi = [2000]}}
## Le armi e la roba in vendita: vanno alla rastrelliera e sugli scaffali del covo.
const ARMI := {"civetta": 80, "tasso": 100, "raganella": 120, "cinghiale": 140, "calabrone": 240, "volpe": 260, "mulo": 280, "istrice": 320}
const ROBA := {Carte.Id.GIUBBOTTO: 90, Carte.Id.PIASTRA: 60, Carte.Id.KIT: 40, Carte.Id.GRANATA: 70, Carte.Id.FUMOGENO: 40, Carte.Id.PERFORANTE: 50, Carte.Id.MIRA: 40, Carte.Id.DRONE: 80}

var dollari := INIZIO
var livelli: Array[Dictionary] = []              # uno per operatore: potenziamento -> livello
var colpi := {}                                  # id del colpo -> quante volte e riuscito
var ultimo_incasso := 0


static func entra(di := "casa") -> Covo:
	var a := Covo.new(); a.proprietario = di; a._leggi(); a._vecchi_sacchi(); return a


func _init() -> void:
	super()
	for i in Estrazione.ASPETTI.size(): livelli.append({})


func percorso() -> String: return cartella + "covo_%s.cfg" % proprietario.validate_filename()


## I sacchi che stavano al Comando passano qui, una volta sola.
func _vecchi_sacchi() -> void:
	var a := Armadio.apri(proprietario)
	if a.soldi < 1: return
	dollari += a.soldi * VECCHIO_SACCO
	if salva(): a.soldi = 0; a.salva()


## Come si scrivono i soldi, dappertutto: $ 1.250
static func scritti(n: int) -> String: var s := str(absi(n)); return ("- " if n < 0 else "") + "$ " + (s if s.length() < 4 else s.left(-3) + "." + s.right(3))


# --- i colpi

func aperto(id: String) -> bool: var i := Rapine.posto(id); return i == 0 or i > 0 and colpi.get(Rapine.FILA[i - 1].id, 0) > 0
## L'ultimo che si e aperto: quello che si propone.
func prossimo() -> String:
	var out: String = Rapine.FILA[0].id
	for r in Rapine.FILA: if aperto(r.id): out = r.id
	return out


func _incassa(sacchi: int) -> void:
	var r := Rapine.quale(Estrazione.luogo); ultimo_incasso = sacchi * int(r.get("valore", 0)); dollari += ultimo_incasso
	if sacchi > 0 and not r.is_empty(): colpi[r.id] = colpi.get(r.id, 0) + 1


# --- il mercato nero

func livello(i: int, quale: String) -> int: return livelli[i].get(quale, 0)
## Quanto costa il prossimo livello. -1 = gia al massimo.
func costo(i: int, quale: String) -> int: var c: Array = MODIFICHE[quale].costi; return c[livello(i, quale)] if livello(i, quale) < c.size() else -1


func potenzia(i: int, quale: String) -> bool:
	var c := costo(i, quale)
	if c < 0 or c > dollari: return false
	dollari -= c; livelli[i][quale] = livello(i, quale) + 1; salva(); return true


func compra_arma(nome: String) -> bool:
	if not ARMI.has(nome) or ARMI[nome] > dollari: return false
	dollari -= ARMI[nome]; _metti(armi, nome); salva(); return true


func compra_roba(id: int) -> bool:
	if not ROBA.has(id) or ROBA[id] > dollari: return false
	dollari -= ROBA[id]; _metti(roba, id); salva(); return true


## Come li leggono le regole (UnitaCarte.doti).
func doti(i: int) -> Dictionary: return _doti(livelli[i])
static func _doti(l: Dictionary) -> Dictionary:
	var out := {}
	for k: String in MODIFICHE: if l.get(k, 0) > 0: out[k] = l[k] * MODIFICHE[k].valore
	return out


## Quelle che arrivano da un altro computer: solo cose che esistono, mai sopra il tetto.
static func doti_pulite(d: Variant) -> Dictionary:
	var out := {}
	if d is Dictionary: for k: String in MODIFICHE: if d.get(k) is int and d[k] > 0: out[k] = mini(d[k], MODIFICHE[k].valore * MODIFICHE[k].costi.size())
	return out


func parte(quali: Array = range(Battle.IN_SQUADRA), quale_partita := 0) -> Array[Dictionary]:
	var out := super(quali, quale_partita)
	for i in out.size(): out[i].doti = doti(i) if i in quali else {}
	return out


# --- il file

func _scrivi_altro(c: ConfigFile) -> void:
	c.set_value("covo", "dollari", dollari); c.set_value("covo", "livelli", livelli); c.set_value("covo", "colpi", colpi)


func _leggi_altro(c: ConfigFile) -> void:
	var d: Variant = c.get_value("covo", "dollari", INIZIO); var l: Variant = c.get_value("covo", "livelli", []); var k: Variant = c.get_value("covo", "colpi", {})
	if d is int: dollari = maxi(d, 0)
	if l is Array: for i in mini(l.size(), livelli.size()): if l[i] is Dictionary: for q: String in MODIFICHE: if l[i].get(q) is int and l[i][q] > 0: livelli[i][q] = mini(l[i][q], MODIFICHE[q].costi.size())
	if k is Dictionary: for r in Rapine.FILA: if k.get(r.id) is int and k[r.id] > 0: colpi[r.id] = k[r.id]
