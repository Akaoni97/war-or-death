class_name QuadriVista
extends Node3D
## I quadri elettrici sulla mappa e le lampade che spengono. Solo immagini: guarda lo stato della tavola e lo segue. Regole: carte/quadri.gd.

const VERDE := Color(0.15, 1.0, 0.35)
const ROSSO := Color(1.0, 0.16, 0.08)
const ALTO := 0.50             # centro della cassetta, da terra

var _mappa: Mappa
var _spie: Array[StandardMaterial3D] = []
var _luci: Array[Array] = []   # per quadro: le sue lampade
var _leve: Array[Node3D] = []
var _prima := {}


func prepara(m: Mappa) -> void:
	_mappa = m; var lampade := m.find_children("*", "Light3D", true, false)
	for q: Dictionary in m.board.quadri:
		_luci.append(lampade.filter(func(l: Light3D) -> bool: return q.lampade.any(func(p: Vector3) -> bool: return l.position.distance_to(p) < 0.1)))
		_modello(q)
	set_process(not _spie.is_empty())


func _process(_dt: float) -> void:
	var tav := _mappa.board as TavolaCarte
	if tav == null or tav.spenti == _prima: return
	_prima = tav.spenti.duplicate()
	for i in _spie.size(): _accendi(i, not _prima.has(i))


## La lampada resta al suo posto ma non illumina piu niente: forza e guasti li muove gia Ambiente.
func _accendi(i: int, si: bool) -> void:
	for l: Light3D in _luci[i]: l.light_cull_mask = 0xFFFFF if si else 0
	_spie[i].albedo_color = VERDE if si else ROSSO; _spie[i].emission = _spie[i].albedo_color; _leve[i].rotation.x = deg_to_rad(-35 if si else 35)
	if is_inside_tree(): get_tree().call_group("atmosfera", "segui_luci")


func _modello(q: Dictionary) -> void:
	var n := Node3D.new(); add_child(n)
	if q.su == Vector2i.ZERO: n.position = Mappa.at(q.cella) + Vector3(0.42, 0, 0.42); n.rotation.y = PI / 4; _pezzo(n, Vector3(0.05, ALTO, 0.05), Vector3(0, ALTO / 2, -0.07), Color(0.12, 0.12, 0.13))   # su un paletto, accanto al generatore
	else: n.position = Mappa.at(q.cella) + Vector3(q.su.x, 0, q.su.y) * 0.37; n.rotation.y = atan2(-q.su.x, -q.su.y)
	if q.su == Vector2i.ZERO:
		_mappa.impianti.append({tipo="corrente", box=AABB(n.position+Vector3(-0.15,ALTO-0.23,-0.15),Vector3(0.30,0.46,0.30)), verso=n.basis.z})
	else:
		var verso := Vector3(q.su.x,0,q.su.y)
		var ingombro := Vector3(0.36,0.46,0.36) - verso.abs()*0.10
		_mappa.impianti.append({tipo="corrente", box=AABB(n.position+Vector3.UP*ALTO-ingombro/2.0,ingombro), verso=-verso})
	_pezzo(n, Vector3(0.36, 0.46, 0.12), Vector3(0, ALTO, 0), Color(0.30, 0.33, 0.35)); _pezzo(n, Vector3(0.31, 0.41, 0.02), Vector3(0, ALTO, 0.065), Color(0.42, 0.45, 0.46))
	if q.su != Vector2i.ZERO: for x in [-0.09, 0.09]: _pezzo(n, Vector3(0.035, 0.22, 0.035), Vector3(x, ALTO + 0.33, -0.03), Color(0.16, 0.17, 0.18))   # i tubi dei cavi
	# triangolo giallo di pericolo, leva e spia
	var t := MeshInstance3D.new(); var pm := PrismMesh.new(); pm.size = Vector3(0.13, 0.12, 0.012); t.mesh = pm; t.position = Vector3(-0.06, ALTO - 0.09, 0.08); t.material_override = _tinta(Color(0.95, 0.70, 0.05)); n.add_child(t)
	_pezzo(n, Vector3(0.014, 0.05, 0.006), Vector3(-0.06, ALTO - 0.095, 0.089), Color(0.03, 0.03, 0.03))
	var leva := Node3D.new(); leva.position = Vector3(0.09, ALTO - 0.04, 0.075); leva.rotation.x = deg_to_rad(-35); n.add_child(leva); _leve.append(leva)
	_pezzo(leva, Vector3(0.03, 0.03, 0.12), Vector3(0, 0, 0.05), Color(0.75, 0.10, 0.06))
	var s := MeshInstance3D.new(); var sm := SphereMesh.new(); sm.radius = 0.032; sm.height = 0.064; sm.radial_segments = 12; sm.rings = 6; s.mesh = sm; s.position = Vector3(0, ALTO + 0.12, 0.08)
	var m := _tinta(VERDE); m.emission_enabled = true; m.emission = VERDE; m.emission_energy_multiplier = 2.6; s.material_override = m; n.add_child(s); _spie.append(m)


func _pezzo(su: Node3D, misura: Vector3, dove: Vector3, c: Color) -> void:
	var p := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = misura; p.mesh = b; p.position = dove; p.material_override = _tinta(c); su.add_child(p)


static func _tinta(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.albedo_color = c; m.roughness = 0.55; m.metallic = 0.25; return m
