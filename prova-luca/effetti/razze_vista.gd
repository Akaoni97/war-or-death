class_name RazzeVista
extends Node3D
## Quello che si vede a terra di Carrellista, Finto morto e Bruciato: la corsia del carrello, la spesa che vola allo schianto, il nero dove e passato il fuoco.
## Regole: BattagliaRazze. Corpi: PedinaRazza.

const COLPO := 0.42              # da pugnala() a quando la lama arriva
const NERI := 64
## La spesa: forma (Rottami), misura, colore.
const SPESA := [["scatola", Vector3(0.17, 0.12, 0.11), Color(0.46, 0.33, 0.18)], ["scatola", Vector3(0.10, 0.15, 0.06), Color(0.58, 0.12, 0.09)], ["scatola", Vector3(0.12, 0.09, 0.08), Color(0.62, 0.52, 0.18)], ["coperchio", Vector3(0.075, 0.10, 0.075), Color(0.60, 0.58, 0.50)],
	["coperchio", Vector3(0.075, 0.10, 0.075), Color(0.20, 0.36, 0.42)], ["sasso", Vector3(0.08, 0.075, 0.08), Color(0.42, 0.55, 0.12)], ["sasso", Vector3(0.075, 0.07, 0.075), Color(0.55, 0.09, 0.06)], ["scatola", Vector3(0.09, 0.05, 0.13), Color(0.16, 0.30, 0.42)]]
var _corsie := {}                # carrellista -> [nodo, caselle]
var _neri: MultiMeshInstance3D
var _bruciate := {}


## Le corsie di adesso: carrellista -> [caselle, verso].
func corsie(quali: Dictionary) -> void:
	for id in _corsie.keys(): if not quali.has(id) or quali[id][0] != _corsie[id][1]: _via(id)
	for id in quali: if not _corsie.has(id) and not quali[id][0].is_empty(): _corsie[id] = [_corsia(quali[id][0], quali[id][1]), quali[id][0]]


func _corsia(celle: Array[Vector2i], dir: Vector2i) -> MeshInstance3D:
	var n := float(celle.size()) + 0.5; var q := PlaneMesh.new(); q.size = Vector2(0.86, n); var m := ShaderMaterial.new(); m.shader = load("res://effetti/corsia.gdshader"); m.set_shader_parameter("tinta", PedinaMorto.ANELLO); m.set_shader_parameter("lungo", n)
	var x := MeshInstance3D.new(); x.mesh = q; x.material_override = m; x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(x); var d := Vector3(dir.x, 0, dir.y)
	x.basis = Basis(d.cross(Vector3.UP), Vector3.UP, -d); x.position = Mappa.at(celle[-1]) + d * 0.5 - d * n / 2.0 + Vector3(0, 0.024, 0)
	if is_inside_tree(): x.create_tween().tween_method(func(k: float) -> void: m.set_shader_parameter("quanto", k), 0.0, 1.0, 0.45)
	return x


## E partito, o lo hanno fermato: la corsia si spegne.
func _via(id: int) -> void:
	var x: MeshInstance3D = _corsie[id][0]; _corsie.erase(id); var m := x.material_override as ShaderMaterial
	var tw := x.create_tween(); tw.tween_method(func(k: float) -> void: m.set_shader_parameter("quanto", k), 1.0, 0.0, 0.25); tw.tween_callback(x.queue_free)


func via(id: int) -> void: if _corsie.has(id): _via(id)
func in_corsia(c: Vector2i) -> bool: return _corsie.values().any(func(q: Array) -> bool: return c in q[1])


func pulisci() -> void:
	for id in _corsie: _corsie[id][0].queue_free()
	_corsie.clear(); _bruciate.clear(); if _neri != null: _neri.multimesh.visible_instance_count = 0


## Lo schianto: quello che c'era nel carrello vola avanti e si sparge.
func spesa(r: Rottami, muso: Vector3, dir: Vector3, quanta := 9) -> void:
	for i in quanta:
		var s: Array = SPESA[(i + randi() % 3) % SPESA.size()]; var lato := dir.cross(Vector3.UP) * randf_range(-1.0, 1.0)
		r.lancia(s[0], s[1], s[2] * randf_range(0.85, 1.1), Transform3D(Basis(Vector3(randf(), randf(), randf()).normalized(), randf() * TAU), muso - dir * randf_range(0.05, 0.35) + lato * 0.16 + Vector3(0, randf_range(0.45, 0.72), 0)), dir * randf_range(0.4, 2.2) + lato * 1.1 + Vector3(0, randf_range(1.2, 3.0), 0), Vector3(randf_range(-9, 9), randf_range(-9, 9), randf_range(-9, 9)))


## Dove e passato resta il pavimento nero.
func bruciatura(c: Vector2i) -> void:
	if _bruciate.has(c): return
	if _neri == null:
		var q := PlaneMesh.new(); q.size = Vector2.ONE; var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.albedo_texture = Effetti.FUMO; m.albedo_color = Color(0.012, 0.010, 0.009, 0.92); q.material = m
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = q; mm.instance_count = NERI; mm.visible_instance_count = 0; _neri = MultiMeshInstance3D.new(); _neri.multimesh = mm; _neri.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(_neri)
	var i := _bruciate.size() % NERI; _bruciate[c] = i; _neri.multimesh.visible_instance_count = mini(NERI, _bruciate.size()); var k := randf_range(1.0, 1.35)
	_neri.multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.UP, randf() * TAU).scaled(Vector3(k, 1, k)), Mappa.at(c) + Vector3(randf_range(-0.1, 0.1), 0.012 + 0.0002 * i, randf_range(-0.1, 0.1))))


## In ginocchio sul cadavere, una coltellata dall'alto in basso.
static func pugnala(a: Pedina) -> void:
	var su := a.ossa.chino(0.0, 0.0); su.mano = Vector3(0.24, 0.46, 0.20); su.chs_q = Scheletro.giro(14, 26, 0); su.head_q = Scheletro.giro(30, -8)
	var giu := a.ossa.chino(1.0, 0.0); giu.mano = Vector3(0.03, -0.12, 0.50); giu.chs_q = Scheletro.giro(56, -6, 0); giu.head_q = Scheletro.giro(20, 0)
	a._fai([[su, 0.30, 0.04], [giu, 0.08, 0.24], [a.ossa.chino(0.4, 0.0), 0.20, 0.05]]); var l := a.ossa.lama(); l.create_tween().tween_callback(l.queue_free).set_delay(0.95)
