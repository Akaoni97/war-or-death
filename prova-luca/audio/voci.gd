class_name VociOperatori
extends Node
## Gli operatori parlano per radio. Ogni ruolo ha la sua voce, sempre quella: si capisce chi parla senza guardare.
## In inglese persone vere registrate, in italiano sei voci create per il gioco (strumenti/voci_crea.py). Frasi in audio/battute.gd, campioni in audio/voci/ (strumenti/voci.py, fonti in docs/CREDITI-AUDIO.md).
## Parla uno alla volta. Chi non si vede non parla: svelerebbe che c'e (lo decide chi chiama).

const DIR := "res://audio/voci/"
const LINGUE := {"it": "Italiano", "en": "Inglese", "no": "Mute"}
## evento -> [quante volte su cento, secondi prima di risentirlo, importanza]. Chi conta di piu interrompe o si mette in coda.
const REGOLE := {
	inizio = [100, 0, 3], vittoria = [100, 0, 5], sconfitta = [100, 0, 5],
	scelto = [60, 7, 1], muove = [45, 9, 1], contatto = [100, 6, 3], contatto_cecchino = [100, 6, 3],
	giu = [100, 1, 4], colpito = [45, 8, 2], mancato = [55, 9, 2], bravo = [50, 9, 2], dall_alto = [100, 12, 2], sotto_tiro = [55, 9, 2],
	ferito = [90, 2, 3], grave = [100, 3, 4], perso = [100, 2, 4],
	granata = [100, 2, 4], attenti = [100, 4, 4], cura = [100, 4, 3], curato = [70, 8, 2], rianima = [100, 2, 4], disinnesca = [100, 5, 2],
	guardia = [100, 4, 2], fuoco = [100, 4, 3], ricarica = [22, 22, 1]}
const RESPIRO := 0.18         # silenzio tra uno che finisce e uno che risponde
const SCADE := 1.6            # una frase in coda da piu di cosi non serve piu
const FORTE := -2.5           # un filo sotto gli spari
const NEMICO := -7.5          # le voci degli altri arrivano da lontano, non dalla nostra radio

var lingua := "it"
var narratore: Narratore       # mentre parla lui si aspetta
var dette: Array[String] = [] # ultime frasi, per le prove
var _voce := AudioStreamPlayer.new()
var _peso := 0
var _ora := 0.0               # tempo vero, anche al rallentatore
var _finita := -9.0
var _quando := {}
var _ultima := {}
var _coda := {}
var _campioni := {}


func _ready() -> void: _voce.bus = "Effetti"; add_child(_voce); _voce.finished.connect(func() -> void: _finita = _ora)


func _process(dt: float) -> void:
	_ora += dt / maxf(Engine.time_scale, 0.001)
	if narratore != null and narratore.parla():
		if not _coda.is_empty(): _coda.scade = _ora + SCADE
		return
	if _coda.is_empty() or _voce.playing or _ora - _finita < RESPIRO: return
	var c := _coda; _coda = {}
	if _ora <= c.scade: _parla(c)


func frasi(ruolo: int, evento: String) -> Array: return Battute.ELENCO.get(lingua, {}).get(SuoniArmi.NOMI[ruolo], {}).get(evento, [])


## Uno dice la sua. id serve a dare un tono suo a chi ha lo stesso ruolo di un altro. aspetta: secondi prima di parlare, se nessuno parla sopra.
func di(evento: String, id: int, ruolo: int, mio := true, aspetta := 0.0) -> bool:
	var n := frasi(ruolo, evento).size(); var r: Array = REGOLE[evento]
	if n == 0 or _ora < float(_quando.get([evento, mio], -99.0)) + r[1] or randi() % 100 >= r[0]: return false
	var c := {evento = evento, id = id, ruolo = ruolo, mio = mio, peso = r[2], scade = _ora + aspetta + SCADE}
	var sopra := narratore != null and narratore.parla()
	if aspetta > 0.0 or sopra or (_voce.playing and r[2] <= _peso):
		if r[2] < 2 or (not _coda.is_empty() and _coda.peso > r[2]): return false
		_coda = c; if not _voce.playing: _finita = _ora + aspetta - RESPIRO
		return true
	_parla(c); return true


func _parla(c: Dictionary) -> void:
	var voce: String = SuoniArmi.NOMI[c.ruolo]; var chi := [voce, c.evento]; var n := frasi(c.ruolo, c.evento).size()
	if n == 0: return   # nel frattempo hanno cambiato lingua
	var prima: int = _ultima.get(chi, 0); var k := randi_range(1, n) if prima == 0 or n == 1 else (prima - 1 + randi_range(1, n - 1)) % n + 1
	_ultima[chi] = k; _quando[[c.evento, c.mio]] = _ora; _peso = c.peso
	# gli avversari hanno le stesse voci: un filo piu gravi, cosi non si confondono con i tuoi
	_suona("%s_%s_%s_%d" % [lingua, voce, c.evento, k], FORTE if c.mio else NEMICO, (1.0 if c.mio else 0.95) + 0.012 * (c.id % 3 - 1))


func _suona(nome: String, db: float, tono: float) -> void:
	if not _campioni.has(nome): _campioni[nome] = load(DIR + nome + ".ogg") if ResourceLoader.exists(DIR + nome + ".ogg") else null
	if _campioni[nome] == null: return
	_voce.stream = _campioni[nome]; _voce.volume_db = db; _voce.pitch_scale = tono; _voce.play()
	dette.append(nome); if dette.size() > 60: dette.pop_front()


## Una frase qualunque, di chiunque: per la radio del menu.
func a_caso(db := 0.0) -> void:
	if lingua == "no": return
	var ruolo: int = SuoniArmi.NOMI.keys().pick_random(); var evento: String = ["contatto", "muove", "guardia", "attenti", "inizio", "fuoco", "ricarica"].pick_random(); var n := frasi(ruolo, evento).size()
	if n > 0: _peso = 0; _suona("%s_%s_%s_%d" % [lingua, SuoniArmi.NOMI[ruolo], evento, randi_range(1, n)], db, 1.0)


func parla() -> bool: return _voce.playing or not _coda.is_empty()
func zitti() -> void: _voce.stop(); _coda = {}; _quando.clear(); _finita = _ora


func scegli(l: String) -> void: lingua = l if LINGUE.has(l) else "it"; if l == "no": zitti()
