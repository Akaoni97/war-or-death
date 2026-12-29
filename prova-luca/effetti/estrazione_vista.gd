class_name EstrazioneVista
extends Node3D
## Le cose dell'Estrazione che non sono della mappa: porte chiuse, segni delle uscite, la chiave o lo schermo coi codici. Solo modelli, fatti qui: nessun asset esterno.

const CHIUSA := Color(1.0, 0.30, 0.20)
const APERTA := Color(0.35, 1.0, 0.55)
const ORO := Color(1.0, 0.78, 0.25)
const SCHERMO := Color(0.35, 1.0, 0.75)
const LEGNO := Color(0.27, 0.17, 0.10)
const FERRO := Color(0.42, 0.44, 0.47)

var _uscite: Array[Node3D] = []       # [spenta, accesa] per ogni uscita, di fila
var _chiave: Node3D
var _gira: Node3D
var _mat := {}


func pulisci() -> void:
	for n in get_children(): n.queue_free()
	_uscite.clear(); _chiave = null; _gira = null


func prepara(storia: Dictionary) -> void:
	pulisci()
	for u in Estrazione.USCITE:
		for aperta in [false, true]:
			var n := Node3D.new(); add_child(n); _uscite.append(n); n.visible = not aperta
			for c: Vector2i in u.celle: _zona(n, c, aperta)
			if aperta: var l := OmniLight3D.new(); l.light_color = APERTA; l.light_energy = 1.8; l.omni_range = 3.2; l.light_specular = 0.05; l.position = (Mappa.at(u.celle[0]) + Mappa.at(u.celle[1])) / 2 + Vector3(0, 1.0, 0); n.add_child(l)
	_chiave = Node3D.new(); _chiave.position = Mappa.at(storia.cella); add_child(_chiave); var c := SCHERMO if storia.codici else ORO
	_cornice(_chiave, c, Vector3.ZERO); _gira = Node3D.new(); _gira.position.y = 1.05; _chiave.add_child(_gira)
	if storia.codici: _monitor(_gira)
	elif storia.id == "tesserino": _tesserino(_gira)
	elif storia.id == "banca": _foglio(_gira)
	else: _mazzo(_gira)
	_colonna(_chiave, c, 1.7, 0.14)
	var luce := OmniLight3D.new(); luce.light_color = c; luce.light_energy = 1.1; luce.omni_range = 2.0; luce.light_specular = 0.05; luce.position.y = 1.1; _chiave.add_child(luce)


func presa() -> void: if _chiave != null: _chiave.visible = false


func apri() -> void:
	presa()
	for i in _uscite.size(): _uscite[i].visible = i % 2 == 1


func _process(dt: float) -> void: if _gira != null and _chiave.visible: _gira.rotation.y += dt * 1.2; _gira.position.y = 1.05 + 0.05 * sin(Time.get_ticks_msec() * 0.003)


# --- pezzi

func _solido(c: Color, metallo := 0.0) -> StandardMaterial3D:
	if not _mat.has(c): var m := StandardMaterial3D.new(); m.albedo_color = c; m.metallic = metallo; m.roughness = 0.7; _mat[c] = m
	return _mat[c]


func _pezzo(su: Node3D, mesh: Mesh, mat: Material, pos: Vector3, rot := Vector3.ZERO, ombra := true) -> MeshInstance3D:
	var m := MeshInstance3D.new(); m.mesh = mesh; m.material_override = mat; m.position = pos; m.rotation = rot; su.add_child(m)
	if not ombra: m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m


static func _cubo(x: float, y: float, z: float) -> BoxMesh: var b := BoxMesh.new(); b.size = Vector3(x, y, z); return b


func _cornice(su: Node3D, c: Color, p: Vector3) -> void:
	var t := TorusMesh.new(); t.inner_radius = 0.64; t.outer_radius = 0.70; t.rings = 4; t.ring_segments = 4; _pezzo(su, t, Pedina.glow(c, 1.1), p + Vector3(0, 0.03, 0), Vector3(0, PI / 4, 0), false)


func _colonna(su: Node3D, c: Color, alta: float, forza: float) -> void:
	var col := CylinderMesh.new(); col.top_radius = 0.30; col.bottom_radius = 0.42; col.height = alta; col.radial_segments = 20; col.cap_top = false; col.cap_bottom = false
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.albedo_color = Color(c, forza); _pezzo(su, col, m, Vector3(0, alta / 2, 0), Vector3.ZERO, false)


## Una casella d'uscita: cornice e, da aperta, tre frecce che portano fuori.
func _larga() -> int: return (get_parent().get("map") as Mappa).dimensione.x - 1 if get_parent() != null and get_parent().get("map") is Mappa else 23
func _zona(su: Node3D, c: Vector2i, aperta: bool) -> void:
	var col := APERTA if aperta else CHIUSA; var n := Node3D.new(); n.position = Mappa.at(c); su.add_child(n); _cornice(n, col, Vector3.ZERO)
	if not aperta:
		for s: float in [-1.0, 1.0]: _pezzo(n, _cubo(0.62, 0.012, 0.07), Pedina.glow(col, 0.7), Vector3(0, 0.03, 0), Vector3(0, PI / 4 * s, 0), false)
		return
	var fuori := Vector2.LEFT if c.x == 0 else (Vector2.RIGHT if c.x == _larga() else (Vector2.UP if c.y == 0 else Vector2.DOWN)); n.rotation.y = -fuori.angle(); _colonna(n, col, 1.8, 0.09)
	for i in 3: for s: float in [-1.0, 1.0]: _pezzo(n, _cubo(0.26, 0.012, 0.06), Pedina.glow(col, 1.2), Vector3(-0.22 + i * 0.2, 0.03, 0.08 * s), Vector3(0, PI / 4 * s, 0), false)


func _tesserino(su: Node3D) -> void:
	_pezzo(su, _cubo(0.34, 0.22, 0.02), _solido(Color(0.88, 0.87, 0.80)), Vector3.ZERO); _pezzo(su, _cubo(0.34, 0.06, 0.024), Pedina.glow(ORO, 1.2), Vector3(0, 0.08, 0), Vector3.ZERO, false)
	_pezzo(su, _cubo(0.09, 0.10, 0.024), _solido(Color(0.20, 0.26, 0.36)), Vector3(-0.10, -0.03, 0)); for i in 2: _pezzo(su, _cubo(0.15, 0.018, 0.024), _solido(Color(0.35, 0.35, 0.34)), Vector3(0.06, -0.01 - i * 0.045, 0))
	_pezzo(su, _cubo(0.05, 0.10, 0.012), _solido(FERRO, 0.7), Vector3(0, 0.155, 0))


## La combinazione: il biglietto del direttore, con la manopola della cassaforte.
func _foglio(su: Node3D) -> void:
	_pezzo(su, _cubo(0.30, 0.38, 0.012), _solido(Color(0.88, 0.85, 0.74)), Vector3.ZERO, Vector3(0, 0, 0.06)); for i in 3: _pezzo(su, _cubo([0.20, 0.16, 0.18][i], 0.034, 0.016), _solido(Color(0.16, 0.15, 0.14)), Vector3(-0.02, 0.11 - i * 0.06, 0), Vector3(0, 0, 0.06))
	var c := CylinderMesh.new(); c.top_radius = 0.085; c.bottom_radius = 0.10; c.height = 0.05; c.radial_segments = 24
	for f: float in [-1.0, 1.0]: _pezzo(su, c, Pedina.glow(ORO, 0.8), Vector3(0.03, -0.10, 0.03 * f), Vector3(PI / 2 * f, 0, 0)); _pezzo(su, _cubo(0.024, 0.08, 0.012), _solido(Color(0.10, 0.09, 0.08)), Vector3(0.03, -0.07, 0.062 * f))


func _mazzo(su: Node3D) -> void:
	var a := TorusMesh.new(); a.inner_radius = 0.085; a.outer_radius = 0.11; a.rings = 20; a.ring_segments = 6; _pezzo(su, a, _solido(FERRO, 0.8), Vector3(0, 0.12, 0), Vector3(PI / 2, 0, 0))
	for i in 3:
		var k := Node3D.new(); k.position = Vector3(0, 0.03, 0); k.rotation.z = -0.55 + i * 0.55; su.add_child(k); var m := Pedina.glow(ORO, 0.9) if i == 1 else _solido(Color(0.62, 0.50, 0.24), 0.8)
		var t := TorusMesh.new(); t.inner_radius = 0.028; t.outer_radius = 0.058; t.rings = 14; t.ring_segments = 5; _pezzo(k, t, m, Vector3(0, -0.02, 0.012 * i), Vector3(PI / 2, 0, 0))
		_pezzo(k, _cubo(0.026, 0.20, 0.016), m, Vector3(0, -0.17, 0.012 * i)); for d in 2: _pezzo(k, _cubo(0.05, 0.024, 0.014), m, Vector3(0.034, -0.21 - d * 0.045, 0.012 * i))


func _monitor(su: Node3D) -> void:
	_pezzo(su, _cubo(0.44, 0.30, 0.04), _solido(Color(0.07, 0.075, 0.085), 0.3), Vector3.ZERO); _pezzo(su, _cubo(0.39, 0.25, 0.044), _solido(Color(0.02, 0.09, 0.07)), Vector3.ZERO)
	for i in 4: _pezzo(su, _cubo([0.28, 0.20, 0.31, 0.14][i], 0.022, 0.05), Pedina.glow(SCHERMO, 1.3), Vector3([-0.03, -0.07, -0.015, -0.10][i], 0.08 - i * 0.05, 0), Vector3.ZERO, false)


## Banca: il varco sul retro del caveau, tappato con mattoni, un tavolato e un cartello.
func breccia(bordi: Array) -> Node3D:
	var n := Node3D.new(); var r := RandomNumberGenerator.new(); r.seed = 5
	for b: Array in bordi:
		var p := Node3D.new(); var a := Mappa.at(b[0]); var z := Mappa.at(b[1]); p.position = Vector3((a.x + z.x) / 2, maxf(a.y, z.y), (a.z + z.z) / 2); p.rotation.y = PI / 2 if a.z == z.z else 0.0; n.add_child(p)
		for y in 7: for x in 5:
			if y > 4 and r.randf() < 0.35: continue
			_pezzo(p, _cubo(0.19, 0.115, 0.17), _solido([Color(0.30, 0.135, 0.095), Color(0.36, 0.17, 0.12), Color(0.25, 0.115, 0.085)][r.randi() % 3]), Vector3(-0.40 + x * 0.20 + (0.05 if y % 2 else -0.05), 0.06 + y * 0.125, r.randf_range(-0.03, 0.03)), Vector3(r.randf_range(-0.05, 0.05), r.randf_range(-0.12, 0.12), 0))
		for i in 12: var g := r.randf_range(0.10, 0.24); _pezzo(p, _cubo(g * 1.3, g * 0.8, g), _solido([Color(0.27, 0.26, 0.24), Color(0.33, 0.155, 0.11)][i % 2]), Vector3(r.randf_range(-0.42, 0.42), -0.5 + g * 0.35, r.randf_range(0.16, 0.45)), Vector3(r.randf(), r.randf() * PI, r.randf()))
		for i in 2: _pezzo(p, _cubo(1.02, 0.11, 0.035), _solido(LEGNO.lightened(0.18)), Vector3(0, 0.34 + 0.30 * i, 0.12), Vector3(0, 0, [0.14, -0.10][i]))
	return n


## Una porta di legno chiusa, con la maniglia e due assi inchiodate: si capisce che si butta giu a spallate.
func porta(bordi: Array) -> Node3D:
	var n := Node3D.new()
	for b: Array in bordi:
		var a := Mappa.at(b[0]); var z := Mappa.at(b[1]); var p := Node3D.new(); p.position = (a + z) / 2; p.rotation.y = PI / 2 if a.z == z.z else 0.0; n.add_child(p)
		_pezzo(p, _cubo(0.90, 0.90, 0.07), _solido(LEGNO), Vector3(0, 0.45, 0))
		for lato: float in [-1.0, 1.0]:
			for k in 2: _pezzo(p, _cubo(0.62, 0.30, 0.012), _solido(LEGNO.lightened(0.06)), Vector3(0, 0.25 + k * 0.40, 0.040 * lato))
			_pezzo(p, _cubo(0.10, 0.03, 0.03), _solido(FERRO, 0.7), Vector3(0.34, 0.46, 0.06 * lato))
			for k in 2: _pezzo(p, _cubo(0.98, 0.09, 0.03), _solido(LEGNO.lightened(0.16)), Vector3(0, 0.36 + k * 0.26, 0.06 * lato), Vector3(0, 0, [0.16, -0.12][k] * lato))
	return n
