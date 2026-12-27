class_name Punti
## I PUNTI STRATEGICI delle mappe (idea di Luca, 25/12/2026): certe cose stanno sempre nello stesso posto, cosi conviene girare invece di aspettare in un angolo.
## INFERMERIA, ARMERIA e VESTIARIO sono casse della mappa con dentro sempre quel genere di roba. In piu, sparse: le cassette del PRONTO SOCCORSO e un nascondiglio con una pistola d'oro.
## Le regole sono in battaglia_punti.gd, cosa si vede in partita/partita_punti.gd ed effetti/punti_vista.gd. Tutti i numeri sono IN PROVA (SOSPESI.md).
##
## Per rimetterli su una mappa: una voce in DOVE, pensata insieme al disegno. In proporzione al posto: un ospedale ha piu infermerie, un posto militare piu armerie. Le prime mappe sono generose; quelle aride avranno poche righe, o nessuna.
## Un posto si scrive una volta sola: l'altro e il suo specchio. Dove la mappa non e specchiata (il Magazzino) si scrivono tutti e due, [uno, l'altro], a distanze simili.

const INFERMERIA := "infermeria"
const ARMERIA := "armeria"
const VESTIARIO := "vestiario"
const BENDE := "bende"
const NASCOSTO := "nascosto"
# generi con un simbolo ma senza posti fissi: nella Sopravvivenza zombie (Bottino.GENERI); MISTO anche sulle altre casse del DeathMatch
const CIBO := "cibo"
const ATTREZZI := "attrezzi"
const MISTO := "misto"

const BENDE_VITA := 1          # la cassetta del pronto soccorso: cura chi la apre e ferma il sangue
const ORO := "gazza"           # cosa c'e nel nascondiglio
const VESTI: Array[int] = [Carte.Id.GIUBBOTTO, Carte.Id.PIASTRA, Carte.Id.ELMETTO, Carte.Id.SCARPONI]
const CURE: Array[int] = [Carte.Id.KIT, Carte.Id.KIT, Carte.Id.KIT, Carte.Id.CHIRURGICO]   # uno su quattro e quello buono
const ATTACCO: Array[int] = [Carte.Id.PERFORANTE, Carte.Id.GRANATA, Carte.Id.MIRA, Carte.Id.MOLOTOV, Carte.Id.MIRA_FINE, Carte.Id.COLPO_FORTE, Carte.Id.CANNA_LUNGA]   # l'armeria, per chi non puo portare un'altra arma

const VOCI := {
	INFERMERIA: {nome = "INFERMERIA", colore = Color(0.30, 1.0, 0.50), dentro = "un Kit medico, a volte quello chirurgico"},
	ARMERIA: {nome = "ARMERIA", colore = Color(1.0, 0.42, 0.16), dentro = "sempre un'arma lunga, tra quelle sbloccate"},
	VESTIARIO: {nome = "VESTIARIO", colore = Color(0.38, 0.70, 1.0), dentro = "Giubbotto, Piastra, Casco o Scarponi"},
	BENDE: {nome = "PRONTO SOCCORSO", colore = Color(0.30, 1.0, 0.50), dentro = "+%d vita e ferma il sangue" % BENDE_VITA},
	NASCOSTO: {nome = "QUI C'È QUALCOSA", colore = Color(1.0, 0.84, 0.30), dentro = "qualcuno ci ha nascosto qualcosa"},
	CIBO: {nome = "CIBO", colore = Color(1.0, 0.45, 0.42), dentro = "da mangiare e da bere"},
	ATTREZZI: {nome = "ATTREZZI", colore = Color(0.45, 0.88, 0.92), dentro = "ferri, stecche, nastro e qualche colpo"},
	MISTO: {nome = "CASSA", colore = Color(1.0, 0.80, 0.35), dentro = "un po' di tutto, a sorpresa"}}

## nome della mappa -> {casse = {genere: [posti]}, bende = [posti], nascosti = [[posto, frase, frase dall'altra parte]]}.
## Vuota dal 27/12/2026: Luca vuole molte meno scatole nel DeathMatch, e il bottino adesso e quello di CasseDM. I posti di prima sono nella storia del file (fino alla v0.150). La Sopravvivenza zombie ha i suoi (Bottino).
static var DOVE := {}


## I punti di quella mappa: casse {casella: genere}, bende [caselle], nascosti [[casella, casella]...], motivi {casella: frase}. Vuoto = mappa senza punti, si gioca come prima.
static func di(m: Mappa) -> Dictionary:
	if not DOVE.has(m.nome): return {}
	var v: Dictionary = DOVE[m.nome]; var out := {casse = {}, bende = [], nascosti = [], motivi = {}}
	for genere: String in v.casse: for p in v.casse[genere]: for c in _coppia(m, p): out.casse[c] = genere
	for p in v.bende: out.bende.append_array(_coppia(m, p))
	for n: Array in v.nascosti:
		var q := _coppia(m, n.slice(0, 2) if n[1] is Vector2i else n[0]); out.nascosti.append(q); out.motivi[q[0]] = n[-2]; out.motivi[q[1]] = n[-1]
	return out


static func _coppia(m: Mappa, p: Variant) -> Array: return p if p is Array else [p, m.dimensione - Vector2i.ONE - p]


static func colore(genere: String) -> Color: return VOCI[genere].colore if VOCI.has(genere) else Color(1.0, 0.8, 0.35)


# --- i simboli: gli stessi sul pavimento, sulle etichette e sulla pianta. Poligoni in un quadrato da -1 a 1, y verso il basso

static func forme(genere: String) -> Array[PackedVector2Array]:
	match genere:
		INFERMERIA, BENDE: return [_quadro(-0.28, -0.85, 0.28, 0.85), _quadro(-0.85, -0.28, -0.28, 0.28), _quadro(0.28, -0.28, 0.85, 0.28)]
		ARMERIA:   # tre colpi in piedi
			var out: Array[PackedVector2Array] = []
			for x: float in [-0.62, 0.0, 0.62]: out.append(PackedVector2Array([Vector2(x - 0.22, 0.52), Vector2(x - 0.22, -0.30), Vector2(x - 0.13, -0.68), Vector2(x, -0.88), Vector2(x + 0.13, -0.68), Vector2(x + 0.22, -0.30), Vector2(x + 0.22, 0.52)])); out.append(_quadro(x - 0.22, 0.62, x + 0.22, 0.82))
			return out
		VESTIARIO: return [PackedVector2Array([Vector2(-0.68, 0.86), Vector2(-0.68, 0.02), Vector2(-0.46, -0.24), Vector2(-0.60, -0.88), Vector2(-0.26, -0.88), Vector2(-0.20, -0.42), Vector2(0.20, -0.42), Vector2(0.26, -0.88), Vector2(0.60, -0.88), Vector2(0.46, -0.24), Vector2(0.68, 0.02), Vector2(0.68, 0.86)])]
		NASCOSTO: return [PackedVector2Array([Vector2(0, -0.95), Vector2(0.22, -0.22), Vector2(0, 0.0), Vector2(-0.22, -0.22)]), PackedVector2Array([Vector2(0.95, 0), Vector2(0.22, 0.22), Vector2(0, 0), Vector2(0.22, -0.22)]), PackedVector2Array([Vector2(0, 0.95), Vector2(-0.22, 0.22), Vector2(0, 0), Vector2(0.22, 0.22)]), PackedVector2Array([Vector2(-0.95, 0), Vector2(-0.22, -0.22), Vector2(0, 0), Vector2(-0.22, 0.22)])]
	return IconeBottino.forme(genere)


static func _quadro(x0: float, y0: float, x1: float, y1: float) -> PackedVector2Array: return PackedVector2Array([Vector2(x0, y0), Vector2(x1, y0), Vector2(x1, y1), Vector2(x0, y1)])


## Il simbolo su uno schermo o su un foglio, col centro in p e mezzo lato r.
static func disegna(su: CanvasItem, genere: String, p: Vector2, r: float, c: Color) -> void:
	for f in forme(genere): su.draw_colored_polygon(Transform2D(0.0, Vector2(r, r), 0.0, p) * f, c)
