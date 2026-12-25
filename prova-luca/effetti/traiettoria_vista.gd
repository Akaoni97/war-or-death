class_name TraiettoriaVista
extends Node3D
## La scia di un colpo che prosegue oltre il bersaglio: corre lungo la linea, scintilla dove rimbalza e svanisce. Solo scena, la strada la decide Traiettoria.

const VELOCE := 38.0           # caselle al secondo
const RESTA := 0.45            # quanto ci mette a svanire
const CALDO := Color(1, 0.66, 0.28)

signal rimbalza(dove: Vector3, normale: Vector3)


## Da caselle a mondo, tutta alla stessa altezza.
static func mondo(punti: Array, y: float) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for p: Vector2 in punti: out.append(Vector3(p.x, y, p.y))
	return out


## Aspetta che il colpo sia arrivato in fondo. La scia finisce da sola.
func vola(via: Array[Vector3]) -> void:
	for i in range(1, via.size()):
		var a := via[i - 1]; var b := via[i]; var lungo := a.distance_to(b)
		if lungo < 0.02: continue
		var n := MeshInstance3D.new(); var m := BoxMesh.new(); m.size = Vector3(0.035, 0.035, 1); n.mesh = m; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mat := StandardMaterial3D.new(); mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; mat.albedo_color = Color(CALDO, 0.95); n.material_override = mat
		add_child(n); var dir := (b - a) / lungo; var giro := Basis.looking_at(dir)
		var tw := n.create_tween()
		tw.tween_method(func(l: float) -> void: n.transform = Transform3D(giro * Basis.from_scale(Vector3(1, 1, maxf(l, 0.01))), a + dir * l / 2), 0.0, lungo, lungo / VELOCE)
		await tw.finished
		n.create_tween().tween_property(mat, "albedo_color:a", 0.0, RESTA).set_ease(Tween.EASE_OUT)
		if i < via.size() - 1: rimbalza.emit(b, ((via[i + 1] - b).normalized() - dir).normalized())
	create_tween().tween_callback(queue_free).set_delay(RESTA + 0.05)
