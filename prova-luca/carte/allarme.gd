class_name Allarme
## ALLARME (scelta di Luca, 24/12/2026): spari ed esplosioni riempiono una barra comune alle due squadre.
## Quando e piena arriva la prossima cassa speciale, vista da tutti, e la barra riparte da zero (Luca, 27/12/2026: prima ne arrivavano due normali). Quando conta: BattagliaDeathmatch.
## Con le regole di sotto, senza BattagliaDeathmatch, chiama ancora due rifornimenti.

const SOGLIA := 14             # rumore che serve. 0 = regola spenta
const SPARO := 1               # tiri, guardia, reazione, soppressione, colpi a barili e telecamere. Niente se l'arma e silenziata
const SCOPPIO := 3             # granate, barili, claymore


static func rumore(e: Dictionary) -> int:
	match e.type:
		"shot", "suppress", "barrel", "camera_shot", "lancia": return SPARO if not e.get("muto", false) else 0
		"boom", "varco": return SCOPPIO
		"ascia": return Legno.ALLARME
		"card": return SCOPPIO if e.id == Carte.Id.GRANATA else 0
		"trap": return SCOPPIO if e.tipo == Carte.Id.CLAYMORE else 0
	return 0


## Aggiunge il rumore di questa azione. Appena la barra e piena lo dice a tutti.
static func ascolta(b: BattagliaTattica, ev: Array[Dictionary]) -> void:
	if b.soglia < 1 or not b.conta_rumore() or b.is_over or b.allarme >= b.soglia: return
	for e in ev: b.allarme = mini(b.soglia, b.allarme + rumore(e))
	if b.allarme >= b.soglia: ev.append({type = "alarm", seen_by = [0, 1]})
