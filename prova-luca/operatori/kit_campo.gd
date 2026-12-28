class_name KitCampo extends Node3D
## Il kit del Medico tattico aperto a terra davanti a lui (richiesta di Luca, 28/12/2026). E la stessa cassetta che porta sulla schiena:
## si posa, si srotola il telo, si alza il coperchio e viene su la flebo. Modelli: strumenti/medici.py. Solo scena: le regole stanno in carte/battaglia_soccorso.gd.

const DOVE := Vector3(-0.09, 0.048, 0.345)   # sotto le mani di chi ci lavora (la figura e a 0,7), e quasi tutto nella sua casella
const GRANDE := 0.80
const PERNO := Vector3(0, 0.088, 0.140)
const APERTO := 14.0                      # gradi del coperchio, un po' all'indietro
const IN_MANO := 0.30                     # quando la cassetta lascia la schiena
const PRONTO := 1.15                      # quando e tutto aperto
var _parti := {}
var _tw: Tween


func _init(mat: Material) -> void:
	for n: String in ["telo", "base", "coperchio", "flebo"]:
		var m := MeshInstance3D.new(); m.mesh = load("res://mappe/modelli/p_kit_campo%s_m.res" % ("" if n == "base" else "_" + n)); m.material_override = mat; m.lod_bias = 4.0; _parti[n] = m   # pezzi sottili: da lontano la versione leggera li rovinava
		if n == "coperchio": m.position = PERNO; _parti.base.add_child(m)
		else: add_child(m)
	visible = false; scale = Vector3.ONE * GRANDE


var verso := Vector2i.ZERO
## guarda: la casella verso cui lavora. subito: gia aperto, per chi non ha visto il gesto.
func apri(guarda: Vector2i, subito: bool) -> void:
	if _tw != null: _tw.kill()
	verso = guarda; var b := Basis(Vector3.UP, atan2(guarda.x, guarda.y)); position = b * DOVE; basis = b.scaled(Vector3.ONE * GRANDE)
	_metti(1.0 if subito else 0.0); visible = subito
	if subito: return
	_tw = create_tween(); _tw.tween_interval(IN_MANO); _tw.tween_callback(func() -> void: visible = true); _tw.tween_method(_metti, 0.0, 1.0, PRONTO - IN_MANO)


func chiudi(subito := false) -> void:
	if not visible: return
	if _tw != null: _tw.kill()
	if subito or not is_inside_tree(): visible = false; return
	_tw = create_tween(); _tw.tween_method(_metti, 1.0, 0.0, 0.34); _tw.tween_callback(func() -> void: visible = false)


func aperto() -> bool: return visible


## k da 0 (cassetta chiusa in mano) a 1 (tutto a posto).
func _metti(k: float) -> void:
	var giu := smoothstep(0.0, 0.32, k); var telo := smoothstep(0.24, 0.52, k); var su := smoothstep(0.42, 0.78, k); var asta := smoothstep(0.66, 1.0, k)
	var base: Node3D = _parti.base; base.position = Vector3(0.16, 0.62, -0.22).lerp(Vector3.ZERO, giu * giu); base.rotation.x = lerpf(-1.1, 0.0, giu)
	_parti.telo.visible = telo > 0.0; _parti.telo.scale = Vector3(maxf(0.05, telo), 1, 1)
	_parti.coperchio.rotation_degrees.x = lerpf(-90.0, APERTO, su + sin(su * PI) * 0.12)
	_parti.flebo.visible = asta > 0.0; _parti.flebo.scale = Vector3(1, maxf(0.05, asta), 1)
