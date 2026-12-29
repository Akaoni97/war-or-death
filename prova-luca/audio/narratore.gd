class_name Narratore
extends Node
## Il narratore: una voce sola che annuncia la modalita, le orde, l'ultimo uomo e come e finita. Nient'altro: se parla sempre non lo ascolta piu nessuno.
## Parla nella lingua del gioco. Mentre parla lui gli operatori aspettano (audio/voci.gd). Si spegne dalle impostazioni.
## Voce creata per il gioco: strumenti/narratore.py, fonti in docs/CREDITI-AUDIO.md. Frasi: audio/narratore/<lingua>_<nome>.ogg

const DIR := "res://audio/narratore/"
const MODI := {"Sopravvivenza zombie": "zombie", "Difendi o Muori": "difendi", "Incursione": "incursione", "Estrazione": "estrazione", "Bottino": ""}   # tutto il resto e DeathMatch. Il Bottino non ha ancora la sua frase registrata: zitto
const ORDE := 9               # dalla prima alla nona; la decima e "ultima"
const FRASI := ["deathmatch", "zombie", "difendi", "incursione", "estrazione", "respinta", "ultima", "ultimo", "vittoria", "sconfitta", "pareggio",
	"orda_1", "orda_2", "orda_3", "orda_4", "orda_5", "orda_6", "orda_7", "orda_8", "orda_9"]
const FORTE := -1.0
const CODA := 0.7             # la sala che si spegne: qui gli altri possono gia parlare

static var attivo := true

var dette: Array[String] = [] # per le prove
var _voce := AudioStreamPlayer.new()
var _attesa: Array = []       # [nome, secondi che mancano]


func _ready() -> void: _voce.bus = "Effetti"; add_child(_voce)


func _process(dt: float) -> void:
	if _attesa.is_empty(): return
	_attesa[1] -= minf(dt / maxf(Engine.time_scale, 0.001), 0.1)   # il primo fotogramma di una mappa e lungo: non conta tutto
	if _attesa[1] <= 0.0: var n: String = _attesa[0]; _attesa = []; _suona(n)


## Annuncia. L'ultima notizia vince su quella prima: quando arriva la vittoria, l'orda non interessa piu.
func di(nome: String, aspetta := 0.0) -> bool:
	if not attivo or nome not in FRASI: return false
	_voce.stop(); _attesa = [nome, aspetta]; if aspetta <= 0.0: _attesa = []; _suona(nome)
	return true


func modalita(modo: String) -> void: di(MODI.get(modo, "deathmatch"), 0.6)
func orda(numero: int, ultima: bool) -> void: di("ultima" if ultima else "orda_%d" % numero, 0.35)


func _suona(nome: String) -> void:
	if not attivo: return
	_voce.stream = load("%s%s_%s.ogg" % [DIR, "en" if Lingua.inglese() else "it", nome]); _voce.volume_db = FORTE; _voce.play()
	dette.append(nome); if dette.size() > 60: dette.pop_front()


## Sta parlando, o sta per farlo.
func parla() -> bool: return not _attesa.is_empty() or _voce.playing and _voce.stream != null and _voce.get_playback_position() < _voce.stream.get_length() - CODA
func zitto() -> void: _voce.stop(); _attesa = []
static func scegli(si: bool) -> void: attivo = si
