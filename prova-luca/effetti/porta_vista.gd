class_name PortaVista
extends Node3D
## La porta dell'Incursione, dal modello di Morpheus (mappe/modelli/prop_incursione/porta_sfondare.gltf): chiusa, aperta piano, buttata giu a calci, saltata con la granata.
## Il telaio del modello non serve: gli stipiti li mette la mappa.

const MODELLO := preload("res://mappe/modelli/prop_incursione/porta_sfondare.gltf")
const TELAIO := ["stipite", "architrave"]
const LARGA := 0.86            # il vano, tra gli stipiti
const ALTA := 1.22             # un po' sopra al muro tagliato: si vede da tutta la stanza
const MISURE := Vector2(1.04, 2.1)
const APRE := 0.45             # secondi

var _cardine := Node3D.new()
var _pezzi: Array[Node3D] = []
var _posti: Array[Transform3D] = []
var _tw: Tween


func prepara(a: Vector3, b: Vector3) -> void:
	position = (a + b) / 2; rotation.y = PI / 2 if is_equal_approx(a.z, b.z) else 0.0
	add_child(_cardine); _cardine.position.x = -LARGA / 2
	var m: Node3D = MODELLO.instantiate(); _cardine.add_child(m); m.position.x = LARGA / 2; m.scale = Vector3(LARGA / MISURE.x, ALTA / MISURE.y, 0.8)
	for n: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
		if TELAIO.any(func(t: String) -> bool: return n.name.begins_with(t)): n.visible = false; continue
		_pezzi.append(n); _posti.append(n.transform)
	chiudi()


func chiudi() -> void:
	if _tw != null: _tw.kill()
	_cardine.rotation = Vector3.ZERO; _cardine.position.y = 0.0
	for i in _pezzi.size(): _pezzi[i].transform = _posti[i]


## da: dove sta chi apre. La porta va dall'altra parte.
func apri(modo: String, da: Vector3, subito := false) -> void:
	chiudi(); var verso := -1.0 if to_local(da).z > 0 else 1.0; var t := 0.0 if subito else 1.0
	_tw = create_tween().set_parallel()
	match modo:
		Incursione.PIANO: _tw.tween_property(_cardine, "rotation:y", -verso * deg_to_rad(96), APRE * 1.8 * t).set_trans(Tween.TRANS_SINE)
		Incursione.CALCIO:   # si stacca dai cardini e finisce per terra
			_tw.tween_property(_cardine, "rotation:x", verso * deg_to_rad(88), APRE * t).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			_tw.tween_property(_cardine, "position:y", 0.05, APRE * t)
		Incursione.SALTA:
			var d := RandomNumberGenerator.new(); d.seed = 7
			for i in _pezzi.size():
				var p := _pezzi[i]; var fine := Vector3(d.randf_range(-1.3, 1.3), 0.06, verso * d.randf_range(0.5, 2.1)); var base := p.get_parent() as Node3D
				var gira := Basis.from_euler(Vector3(PI / 2 + d.randf_range(-0.1, 0.1), 0, d.randf_range(0, TAU))) * _posti[i].basis
				var arrivo := Transform3D(gira, base.transform.affine_inverse() * (fine - _cardine.position))
				# il pezzo gira attorno al suo centro, non all'origine del modello
				var centro := (p as MeshInstance3D).get_aabb().get_center(); arrivo.origin -= gira * centro
				_tw.tween_property(p, "transform", arrivo, d.randf_range(0.25, 0.5) * t).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if subito: _tw.custom_step(1.0)
