extends "res://partita/partita_vista.gd"
## IL GIOCO, scegliendo da che parte guarda chi si muove (richiesta di Luca, 26/12/2026).
## Clic su una casella: come sempre, arriva guardando dove cammina. Tenendo premuto si apre il ventaglio: si trascina da una parte e si lascia.
## Clic destro o Esc annullano. Il gesto comincia in camera.gd, che qui chiede mira_inizia() e poi passa il mouse a mira_evento().
## Regola: BattagliaTattica.apply, voce `verso` di "move". Disegno: effetti/ventaglio.gd.

const TIENI := 0.18            # secondi col tasto giu prima che il ventaglio si apra da solo
const STACCO := 12.0           # quanti pixel deve fare il mouse prima di scegliere un lato
const FUORI := 0.42            # e quanto lontano dal centro della casella, in caselle
const RESTA := 1.25            # quanto l'altro lato deve vincere per cambiare: sulle diagonali non balla
const LEZIONI := 3             # quante volte si usa prima che il suggerimento sparisca
## Quando una di queste e accesa il clic serve ad altro: chi aggiunge un modo di puntare la mette qui.
const OCCUPATO := ["sopprime", "mette_cane", "ordina", "passa", "mira_potere"]
static var usate := 0

var ventaglio := Ventaglio.new()
var mira_cella := BattagliaTattica.NESSUNA      # dove andra; NESSUNA = nessun gesto in corso
var mira_verso := Vector2i.ZERO                 # il lato scelto; ZERO = quello della strada
var _mira_clic: InputEventMouseButton
var _mira_da := 0.0
var _mira_chi := -1


func _atmosfera() -> void: super(); add_child(ventaglio)
func start(vs_cpu: bool) -> void: mira_via(); super(vs_cpu)
func _mirando() -> bool: return mira_cella != BattagliaTattica.NESSUNA


## Li si puo solo camminare, o almeno anche camminare?
func _si_mira(c: Vector2i) -> bool:
	if not Vista.ATTIVA or _b() == null or not _my_turn() or selected < 0 or cover.visible or in_uso >= 0 or not reach.has(c): return false
	if _scelto().verso == Vector2i.ZERO or _mine(c) >= 0 or _foe(c) != null: return false
	if OCCUPATO.any(func(k: String) -> bool: return get(k) == true): return false
	if int(_o_zero("fase")) != 0 or int(_o_zero("tipo_scelto", -1)) >= 0 or int(_o_zero("in_mano", -1)) >= 0: return false
	var mortaio: Variant = get("mortaio")
	if mortaio is Vector2i and mortaio != BattagliaTattica.NESSUNA: return false
	return not (has_method("_aperta") and call("_aperta"))


func _o_zero(nome: String, se_manca := 0) -> int: var v: Variant = get(nome); return v if v is int else se_manca


func mira_inizia(ev: InputEventMouseButton) -> bool:
	mira_via(); var c := _pick(ev.position)
	if not _si_mira(c): return false
	mira_cella = c; mira_verso = Vector2i.ZERO; _mira_clic = ev.duplicate(); _mira_da = _ora; _mira_chi = selected
	_hover(c); return true


func mira_via() -> void:
	mira_cella = BattagliaTattica.NESSUNA; mira_verso = Vector2i.ZERO; _mira_clic = null; ventaglio.chiudi()


## Finche il gesto dura il mouse e suo. Vero: l'evento e finito qui.
func mira_evento(ev: InputEvent) -> bool:
	if not _mirando(): return false
	if ev is InputEventMouseMotion:
		if not ev.button_mask & MOUSE_BUTTON_MASK_LEFT: mira_via(); _refresh(); return false
		_mira_segue(ev.position); return true
	if ev is InputEventKey and ev.pressed and ev.keycode == KEY_ESCAPE: mira_via(); _refresh(); return true
	if not ev is InputEventMouseButton: return false
	if ev.button_index == MOUSE_BUTTON_RIGHT and ev.pressed: mira_via(); _refresh(); return true
	if ev.button_index != MOUSE_BUTTON_LEFT or ev.pressed: return false
	if ev.canceled: mira_via(); _refresh(); return true
	_mira_segue(ev.position); _mira_lascia(); return true


func _mira_lascia() -> void:
	var c := mira_cella; var v := mira_verso; var buono := _mira_vale(); mira_via()
	if not buono: _refresh(); return
	if v == Vector2i.ZERO: await _click(c); return   # un clic e basta: fa quello che ha sempre fatto
	usate += 1; _ag().ui_click(); await _act({type = "move", unit = selected, to = c, verso = v})


func _mira_vale() -> bool: return _my_turn() and selected == _mira_chi and not cover.visible and reach.has(mira_cella)


## Da che parte del soldato sta il mouse, sul pavimento di quella casella.
func _mira_segue(m: Vector2) -> void:
	var v := Vector2i.ZERO; var centro := Mappa.at(mira_cella)
	if mira_verso != Vector2i.ZERO or m.distance_to(_mira_clic.position) >= STACCO:
		var p: Variant = Plane(Vector3.UP, centro.y).intersects_ray(rig.cam.project_ray_origin(m), rig.cam.project_ray_normal(m))
		if p != null: v = lato(Vector2(p.x - centro.x, p.z - centro.z), mira_verso)
	if v == mira_verso: return
	mira_verso = v; _mira_apre(); ventaglio.punta(v if v != Vector2i.ZERO else _mira_strada(), v != Vector2i.ZERO); _ag().ui_hover(); _refresh()


static func lato(d: Vector2, prima := Vector2i.ZERO) -> Vector2i:
	if d.length() < FUORI: return Vector2i.ZERO
	var x := absf(d.x) * (RESTA if prima.x != 0 else 1.0); var y := absf(d.y) * (RESTA if prima.y != 0 else 1.0)
	return Vector2i(signi(int(signf(d.x))), 0) if x >= y else Vector2i(0, signi(int(signf(d.y))))


## Dove guarderebbe senza scegliere: come l'ultimo passo.
func _mira_strada() -> Vector2i:
	var u := _scelto(); var tutte := reach.duplicate(); tutte[u.cell] = u.cell
	var via := Board.path_to(mira_cella, tutte); var prima: Vector2i = via[-2] if via.size() > 1 else u.cell
	return mira_cella - prima


func _mira_apre() -> void:
	if not ventaglio.aperto: ventaglio.apri(map.board, _scelto(), mira_cella, _mira_strada())


func _process(dt: float) -> void:
	super(dt)
	if not _mirando(): return
	if not _mira_vale(): mira_via(); _refresh(); return
	if not ventaglio.aperto and _ora - _mira_da >= TIENI: _mira_apre(); _refresh()


func _refresh() -> void:
	super()
	if _mirando() and ventaglio.aperto: info.visible = true; info.text = "LASCIA: arriva e guarda da questa parte. Clic destro annulla" if mira_verso != Vector2i.ZERO else "TRASCINA dalla parte in cui deve guardare"
	elif usate < LEZIONI and hover != BattagliaTattica.NESSUNA and not _mirando() and _si_mira(hover) and _azione(hover).is_empty(): info.visible = true; info.text = "CLIC: vai qui. TIENI PREMUTO e trascina: scegli anche da che parte guarda"


# --- cosa si vede

## Arrivato, si gira: prima i passi, poi il verso, poi quello che scopre.
func _play(events: Array[Dictionary]) -> void:
	var i := events.find_custom(func(e: Dictionary) -> bool: return e.type == "volta")
	if i < 0: await super(events); return
	var g := game; await super(events.slice(0, i))
	if g != game: return
	if viewer in events[i].seen_by: await _aspetta(0.16)
	if g == game: await super(events.slice(i + 1))
